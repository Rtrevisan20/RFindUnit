unit HDFindUnit.View.PaintUnusedUses;

interface

uses
  Log4Pascal,
  ToolsAPI,
  HDFindUnit.Model.ImageRepository,
  HDFindUnit.Model.UnusedUses,
  HDFindUnit.Controller.Interf.EnvironmentController,
  System.Classes,
  System.DateUtils,
  System.Diagnostics,
  System.Generics.Collections,
  System.IOUtils,
  System.RegularExpressions,
  HDFindUnit.Utils,
  System.SyncObjs,
  System.SysUtils,
  System.Threading,
  System.Types,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  Winapi.GDIPAPI;

type
  TRfUnusedProcessStatus = (uspRunning, uspPending, uspComplete);

  TRfPaintUnsuedUses = class(TInterfacedObject, IOTANotifier, INTAEditViewNotifier)
  private
    FUsesStartLine: Integer;
  protected
    var HourGlass: TPngImage;

    FNeedRepaint: Boolean;
    FProcessed: TRfUnusedProcessStatus;
    FNotIndexed: Boolean;
    FLastCheck: TDateTime;
    FUnusedUses: TList<TUsesUnit>;
    FRcDir: TCriticalSection;
    FLowestLine: Integer;
    FEditView: IOTAEditView;
    FNotifierIndex: Integer;

    //File control
    FFileName: string;
    FFileLastModification: TDateTime;

    procedure RemoveNotifier;
  public
    class var EnvControl: IRFUEnvironmentController;

    constructor Create(FileName: string; AEditView: IOTAEditView);
    destructor Destroy; override;

    { IOTANotifier }
    procedure Destroyed;

    { INTAEditViewNotifier }
    procedure EditorIdle(const View: IOTAEditView);
    procedure BeginPaint(const View: IOTAEditView; var FullRepaint: Boolean);
    procedure PaintLine(const View: IOTAEditView; LineNumber: Integer;
      const LineText: PAnsiChar; const TextWidth: Word; const LineAttributes: TOTAAttributeArray;
      const Canvas: TCanvas; const TextRect: TRect; const LineRect: TRect; const CellSize: TSize);
    procedure EndPaint(const View: IOTAEditView);

    procedure SetUnsuedUses(List: TDictionary<string, TUsesUnit>);
    procedure SetUsesStartLine(Line: Integer);
    procedure ProcessFileInformation;

    //IOTANotifier
    procedure AfterSave;
    procedure BeforeSave;
    procedure Modified;
  end;

  TRfEditorNotifier = class(TNotifierObject, IOTANotifier, IOTAEditorNotifier)
  private
    FSourceEditor: IOTASourceEditor;
    FEditViewNotifiers: TList<INTAEditViewNotifier>;
    FNotifierIndex: Integer;
    procedure RemoveNotifiers;
  public
    constructor Create(ASourceEditor: IOTASourceEditor);
    destructor Destroy; override;

    { IOTANotifier }
    procedure Destroyed;
    { IOTAEditorNotifier }
    procedure ViewNotification(const View: IOTAEditView; Operation: TOperation);
    procedure ViewActivated(const View: IOTAEditView);
  end;

  TRfIDENotifier = class(TNotifierObject, IOTAIDENotifier)
  private
    FEditorNotifiers: TList<IOTAEditorNotifier>;
  public
    constructor Create;
    destructor Destroy; override;

    { IOTAIDENotifier }
    procedure FileNotification(NotifyCode: TOTAFileNotification; const FileName: string; var Cancel: Boolean);
    procedure BeforeCompile(const Project: IOTAProject; var Cancel: Boolean); overload;
    procedure AfterCompile(Succeeded: Boolean); overload;
  end;

implementation

uses
  HDFindUnit.Model.Settings,
  Vcl.Forms,
  Winapi.Windows;

type
  TGetDpiForWindow = function(hwnd: HWND): UINT; stdcall;

var
  GGetDpiForWindow: TGetDpiForWindow = nil;
  GGetDpiLoaded: Boolean = False;

// Size of the status icon (24 px at 96 DPI) for the monitor of the editor
// window: GetDpiForWindow (Windows 10 1607+) loaded dynamically, the screen
// DPI otherwise.
function StatusIconSize(DC: HDC): Single;
var
  Dpi: Integer;
  Wnd: HWND;
begin
  if not GGetDpiLoaded then
  begin
    GGetDpiLoaded := True;
    @GGetDpiForWindow := GetProcAddress(GetModuleHandle(user32), 'GetDpiForWindow');
  end;
  Dpi := 0;
  Wnd := WindowFromDC(DC);
  if Assigned(GGetDpiForWindow) and (Wnd <> 0) then
    Dpi := GGetDpiForWindow(Wnd);
  if Dpi <= 0 then
    Dpi := Screen.PixelsPerInch;
  Result := 24 * Dpi / 96;
end;

{ TRfPaintUnsuedUses }

procedure TRfPaintUnsuedUses.AfterSave;
begin

end;

procedure TRfPaintUnsuedUses.BeforeSave;
begin

end;

procedure TRfPaintUnsuedUses.BeginPaint(const View: IOTAEditView; var FullRepaint: Boolean);
begin
  if not GlobalSettings.EnableUnusedUsesHighlight then
    Exit;

  if FNeedRepaint then
  begin
    FNeedRepaint := False;
    FullRepaint := True;
  end;

  if FProcessed <> uspRunning then
  begin
    try
      ProcessFileInformation;
    except
      on E: exception do
        Logger.Error('TRfPaintUnsuedUses.BeginPaint: ' + E.Message);
    end;
  end;
end;

constructor TRfPaintUnsuedUses.Create(FileName: string; AEditView: IOTAEditView);
begin
  inherited Create;
  FFileName := FileName;
  FEditView := AEditView;
  FNotifierIndex := FEditView.AddNotifier(Self);
  FRcDir := TCriticalSection.Create;
  FProcessed := uspPending;
  FNotIndexed := False;
  FLastCheck := 0;
  FUnusedUses := TList<TUsesUnit>.Create;
  FUsesStartLine := -1;

  if HourGlass = nil then
    HourGlass := TFindUnitImageRepository.GetImage(girHourGlass);
end;

destructor TRfPaintUnsuedUses.Destroy;
begin
  RemoveNotifier;
  FRcDir.Free;
  // HourGlass is NOT freed here: it is the shared image cached by
  // TFindUnitImageRepository (freeing it gave a double free on close).
  inherited;
end;

procedure TRfPaintUnsuedUses.Destroyed;
begin
  RemoveNotifier;
end;

procedure TRfPaintUnsuedUses.EditorIdle(const View: IOTAEditView);
begin

end;

procedure TRfPaintUnsuedUses.EndPaint(const View: IOTAEditView);
begin

end;

procedure TRfPaintUnsuedUses.Modified;
begin
  if not (FProcessed = uspRunning)  then
    FProcessed := uspPending;
end;

procedure TRfPaintUnsuedUses.PaintLine(const View: IOTAEditView; LineNumber: Integer; const LineText: PAnsiChar;
  const TextWidth: Word; const LineAttributes: TOTAAttributeArray; const Canvas: TCanvas; const TextRect,
  LineRect: TRect; const CellSize: TSize);
var
  I: Integer;
  FBackgroundColor: TColor;
  Line: string;
  MaskedLine: string;
  MaskState: Integer;
  RegReturn: TMatchCollection;
  Match: TMatch;

  procedure DrawColor(Value: string; Color: TColor; Item: TUsesUnit; Match: TMatch);
  var
    StartPoint: Integer;
    LeftText: string;
    OutValue: TSize;
    OutRect: TRect;
  begin
    LeftText := Copy(Line, 1, Match.Index -1);
    StartPoint := Canvas.TextExtent(LeftText).Width + TextRect.Left;

    OutValue := Canvas.TextExtent(Value);

    OutRect := TextRect;
    OutRect.Left := StartPoint;
    OutRect.Size := OutValue;
    OutRect.Bottom := TextRect.Bottom;
    OutRect.Top := OutRect.Bottom - 2;

    Canvas.Brush.Color := FBackgroundColor;
    Canvas.FillRect(OutRect);
  end;

  function HasRealUnused: Boolean;
  var
    K: Integer;
  begin
    Result := False;
    if FUnusedUses = nil then
      Exit;
    for K := 0 to FUnusedUses.Count - 1 do
      if FUnusedUses[K].UnusedType = uetUnused then
        Exit(True);
  end;

begin
  if not GlobalSettings.EnableUnusedUsesHighlight then
    Exit;

  // File outside the indexed project/library: nothing was analysed, so no
  // status icon (a green check would claim all units are used).
  if FNotIndexed then
    Exit;

  {$Region 'Paint the left status'}
  if (FUsesStartLine = LineNumber) or ((FUsesStartLine = -1) and (LineNumber = 1)) then
  begin
    if ((FProcessed in [uspRunning, uspPending]) or (not Assigned(FUnusedUses))) then
    begin
      if TFindUnitImageRepository.GetHourGlassSVG <> nil then
        TFindUnitImageRepository.GetHourGlassSVG.PaintTo(Canvas.Handle,
          MakeRect(Single(LineRect.Left), Single(LineRect.Top), StatusIconSize(Canvas.Handle), StatusIconSize(Canvas.Handle)), nil, 0)
      else
        Canvas.Draw(LineRect.Left, LineRect.Top, HourGlass);
      Exit;
    end
    else if (FProcessed = uspComplete) and (not HasRealUnused) then
    begin
      TFindUnitImageRepository.GetCheckOkSVG.PaintTo(Canvas.Handle,
        MakeRect(Single(LineRect.Left), Single(LineRect.Top), StatusIconSize(Canvas.Handle), StatusIconSize(Canvas.Handle)), nil, 0);
      Exit;
    end;
  end;
  {$endregion}

  if LineNumber > FLowestLine then
  begin
    Exit;
  end;

  FRcDir.Acquire;
  try
    if (FUsesStartLine = LineNumber) then
    begin
      // Only units really unused (not the grey/yellow "cannot verify" ones)
      // make the warning icon, the same rule as the Ctrl+Shift+L message.
      if (FProcessed = uspComplete) and HasRealUnused then
        TFindUnitImageRepository.GetCheckWarningsSVG.PaintTo(Canvas.Handle,
          MakeRect(Single(LineRect.Left), Single(LineRect.Top), StatusIconSize(Canvas.Handle), StatusIconSize(Canvas.Handle)), nil, 0)
    end;

    Line := string(LineText);
    MaskState := 0;
    MaskedLine := MaskPascalLine(Line, MaskState);
    for I := 0 to FUnusedUses.Count -1 do
    begin
      case FUnusedUses[I].UnusedType of
        uetNoPasFile: FBackgroundColor := clLtGray;
        uetDcp: FBackgroundColor := RFUWarningColor;
      else
        FBackgroundColor := clWebOrange;
      end;

      // Whole qualified name only (not "Forms" inside "Vcl.Forms"), dots
      // escaped, and searched in the line with comments/strings masked so
      // a name inside a comment is not painted.
      RegReturn := TRegEx.Matches(MaskedLine,
        '(?<![\w.])' + TRegEx.Escape(FUnusedUses[I].Name) + '(?![\w.])', [roIgnoreCase]);
      if RegReturn.Count > 0 then
        for Match in RegReturn do
          DrawColor(FUnusedUses[I].Name, clRed, FUnusedUses[I], Match);
    end;
  finally
    FRcDir.Release;
  end;
end;

procedure TRfPaintUnsuedUses.ProcessFileInformation;
var
  Task: ITask;
  PaintSelf: TRfPaintUnsuedUses;
  KeepAlive: IInterface;
  TaskEnv: IRFUEnvironmentController;
  TaskFileName: string;
  CurModification: TDateTime;
begin
  if EnvControl = nil then
    Exit;

  if not FileExists(FFileName) then
  begin
    FProcessed := uspPending;
    Exit;
  end;

  CurModification := TFile.GetLastWriteTime(FFileName);
  if FProcessed = uspComplete then
  begin
    if (FNotIndexed) and (SecondsBetween(Now, FLastCheck) >= 2) then
    begin
      FLastCheck := Now;
      if EnvControl.IsFileIndexed(FFileName) then
        FNotIndexed := False
      else
      begin
        FFileLastModification := CurModification;
        Exit;
      end;
    end
    else if SecondsBetween(CurModification, FFileLastModification) = 0 then
      Exit;
  end;

  if not EnvControl.AreDependenciasReady then
  begin
    EnvControl.ForceRunDependencies;
    Exit;
  end;

  if not EnvControl.IsFileIndexed(FFileName) then
  begin
    Logger.Debug('Unused : file not indexed, skipping paint: ' + FFileName);
    FNotIndexed := True;
    FLastCheck := Now;
    FFileLastModification := CurModification;
    FProcessed := uspComplete;
    Exit;
  end;

  FFileLastModification := CurModification;
  FProcessed := uspRunning;

  Logger.Debug('Unused : CAll the thread ' + FFileName);
  PaintSelf := Self;
  // Interface references captured by the task: they keep this notifier and
  // the controller alive even if the editor is closed (or the package
  // unloaded) while the analysis is running.
  KeepAlive := Self;
  TaskEnv := EnvControl;
  TaskFileName := FFileName;

  Task := TTask.Create(
    procedure ()
    var
      UnusedUnit: TUnsedUsesProcessor;
      TimeSpent: TStopWatch;
    begin
      UnusedUnit := nil;
      try
        try
          PaintSelf.SetUnsuedUses(nil);
          TimeSpent := TStopwatch.StartNew;
          Logger.Debug('Unused Process file: ' + TaskFileName);
          UnusedUnit := TUnsedUsesProcessor.Create(TaskFileName);
          UnusedUnit.SetEnvControl(TaskEnv);
          UnusedUnit.Process;
          PaintSelf.SetUnsuedUses(UnusedUnit.UnusedUses);
          PaintSelf.SetUsesStartLine(UnusedUnit.UsesStartLine);
          TimeSpent.Stop;
          if TimeSpent.ElapsedMilliseconds > 1000 then
            Logger.Debug('Time spent on file ' + TaskFileName + '. Secs ' + IntToStr(TimeSpent.ElapsedMilliseconds div 1000));
        except
          on e: exception do
            Logger.Error('Unused process error: ' + e.Message);
        end;
      finally
        UnusedUnit.Free;
        // Always leave the running state, also on errors (no eternal
        // hourglass). A new modification of the file triggers a new run.
        PaintSelf.FProcessed := uspComplete;
        PaintSelf.FNeedRepaint := True;
        KeepAlive := nil;
        TaskEnv := nil;
      end;
    end
  );
  Task.Start;
end;

procedure TRfPaintUnsuedUses.RemoveNotifier;
begin
  if Assigned(FEditView) and (FNotifierIndex >= 0) then
  begin
    FEditView.RemoveNotifier(FNotifierIndex);
    FNotifierIndex := -1;
    FEditView := nil;
  end;
end;

procedure TRfPaintUnsuedUses.SetUnsuedUses(List: TDictionary<string, TUsesUnit>);
var
  UsesInfo: TUsesUnit;
begin
  FRcDir.Acquire;
  try
    FNeedRepaint := True;
    Logger.Debug('Unsed log set');

    FUnusedUses.Clear;

    FLowestLine := -1;
    if List = nil then
      Exit;

    Logger.Debug('unused list has ' + IntToStr(List.Count));
    for UsesInfo in List.Values do
    begin
      FUnusedUses.Add(UsesInfo);

      if UsesInfo.Line > FLowestLine then
        FLowestLine := UsesInfo.Line;
    end;

    Logger.Debug('unused lowest :'  + IntToStr(FLowestLine));
  finally
    FRcDir.Release;
  end;
end;

procedure TRfPaintUnsuedUses.SetUsesStartLine(Line: Integer);
begin
  FUsesStartLine := Line;
end;

{ TRfIDENotifier }

procedure TRfIDENotifier.AfterCompile(Succeeded: Boolean);
begin

end;

procedure TRfIDENotifier.BeforeCompile(const Project: IOTAProject; var Cancel: Boolean);
begin

end;

constructor TRfIDENotifier.Create;
var
  ModuleServices: IOTAModuleServices;
  i, j: Integer;
  Module: IOTAModule;
  Editor: IOTASourceEditor;
  Ext: string;
begin
  inherited;
  FEditorNotifiers := TList<IOTAEditorNotifier>.Create;

  Logger.Debug('Unsued: TRfIDENotifier.Create');

  ModuleServices := BorlandIDEServices as IOTAModuleServices;
  for i := 0 to ModuleServices.ModuleCount-1 do
  begin
    Module := ModuleServices.Modules[i];

    for j := 0 to Module.ModuleFileCount-1 do
      if Supports(Module.ModuleFileEditors[j], IOTASourceEditor, Editor) then
      begin
        Ext := ExtractFileExt(Editor.FileName).ToUpper;
        if Ext.Equals('.PAS') then
          FEditorNotifiers.Add(TRfEditorNotifier.Create(Editor));
      end;
  end;
end;

destructor TRfIDENotifier.Destroy;
var
  i: Integer;
begin
  for i := 0 to FEditorNotifiers.Count-1 do
    FEditorNotifiers[i].Destroyed;
  FEditorNotifiers.Free;
  inherited;
end;

procedure TRfIDENotifier.FileNotification(NotifyCode: TOTAFileNotification; const FileName: string;
  var Cancel: Boolean);
var
  Module: IOTAModule;
  i: Integer;
  Editor: IOTASourceEditor;
  Ext: string;
begin
  if NotifyCode = ofnFileOpened then
  begin
    Module := (BorlandIDEServices as IOTAModuleServices).FindModule(FileName);
    if not Assigned(Module) then Exit;
    for i := 0 to Module.ModuleFileCount -1 do
      if Supports(Module.ModuleFileEditors[i], IOTASourceEditor, Editor) then
      begin
        Ext := ExtractFileExt(Editor.FileName).ToUpper;
        if Ext.Equals('.PAS') then
          FEditorNotifiers.Add(TRfEditorNotifier.Create(Editor));
      end;
  end;
end;

{ TRfEditorNotifier }

constructor TRfEditorNotifier.Create(ASourceEditor: IOTASourceEditor);
var
  i: Integer;
begin
  inherited Create;
  FEditViewNotifiers := TList<INTAEditViewNotifier>.Create;
  FSourceEditor := ASourceEditor;

  FNotifierIndex := FSourceEditor.AddNotifier(Self);
  for i := 0 to FSourceEditor.EditViewCount -1 do
  begin
    Logger.Debug('TRfIDENotifier.FileNotification ' + FSourceEditor.FileName);
    FEditViewNotifiers.Add(TRfPaintUnsuedUses.Create(FSourceEditor.FileName, FSourceEditor.EditViews[i]));
  end;
end;

destructor TRfEditorNotifier.Destroy;
begin
  RemoveNotifiers;
  FEditViewNotifiers.Free;

  inherited;
end;

procedure TRfEditorNotifier.Destroyed;
begin
  RemoveNotifiers;
end;

procedure TRfEditorNotifier.RemoveNotifiers;
var
  i: Integer;
begin
  for i := 0 to FEditViewNotifiers.Count-1 do
    FEditViewNotifiers[i].Destroyed;
  FEditViewNotifiers.Clear;

  if Assigned(FSourceEditor) and (FNotifierIndex >= 0) then
  begin
    FSourceEditor.RemoveNotifier(FNotifierIndex);
    FNotifierIndex := -1;
    FSourceEditor := nil;
  end;
end;

procedure TRfEditorNotifier.ViewActivated(const View: IOTAEditView);
begin

end;

procedure TRfEditorNotifier.ViewNotification(const View: IOTAEditView; Operation: TOperation);
begin
  if Operation = opInsert then
  begin
    FEditViewNotifiers.Add(TRfPaintUnsuedUses.Create(FSourceEditor.FileName, View));
    Logger.Debug('Unused : TRfEditorNotifier.ViewNotification ' + FSourceEditor.FileName);
  end;
end;

end.
