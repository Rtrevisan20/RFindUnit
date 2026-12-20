unit HDFindUnit.Controller.Main;

interface

uses
  ToolsAPI,
  HDFindUnit.Controller.CompilerInterceptor,
  HDFindUnit.Controller.EnvironmentController,
  HDFindUnit.View.FormMessage,
  HDFindUnit.Model.Header,
  HDFindUnit.View.PaintUnusedUses,
  HDFindUnit.Model.Translation,
  HDFindUnit.Model.UnusedUses,
  HDFindUnit.Utils,
  HDFindUnit.Controller.Interf.EnvironmentController,
  HDFindUnit.Model.Interf.Translation,
  System.Classes,
  Vcl.Graphics,
  Vcl.Menus;

{$R RFindUnitSplash.res}
type
  TRFindUnitMain = class(TNotifierObject, IOTAKeyboardBinding)
  private
    FMenusCreated: Boolean;
    FMenuItem: TMenuItem;
    FEnvControl: TEnvironmentController;
    FProjectServiceIndex: Integer;

    procedure AutoImport(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure OrganizeUses(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure OpenForm(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure CodeInsightWithImport(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);

    procedure CreateMenus;
    procedure ForceRegisterKeys(Sender: TObject);
    procedure GetUnusedUses(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
  public
    constructor Create;
    destructor Destroy; override;

    function GetBindingType: TBindingType;
    procedure BindKeyboard(const BindingServices: IOTAKeyBindingServices);

    function GetDisplayName: string;
    function GetName: string;
  end;

procedure Register;

implementation

uses
  Log4PAscal,
  HDFindUnit.View.FormSearch,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.Settings,
  System.SysUtils,
  System.Threading,
  Vcl.Dialogs,
  Winapi.Windows;

var
  vKbIndex: Integer = -1;
  VFindUnit: IInterface;
  AboutBoxServices: IOTAAboutBoxServices = nil;
  AboutBoxIndex: Integer = -1;
  vBindingServices: IOTAKeyBindingServices;
  vIDENotifierIndex: Integer = -1;

  resourcestring
  resPackageName      = 'RFindUnit - Import Usages';
  resLicense          = 'OpenSource (MIT)';
  resAboutCopyright   = 'Copyright Rodrigo Farias Rezino';
  resAboutTitle       = 'RFindUnit - Import Usages';
  resAboutDescription = 'Help us on GitHub https://github.com/rfrezino/RFindUnit';

procedure Register;
var
  OtaKey: IOTAKeyboardBinding;
begin
  Logger :=
      TLogger.Create(
          FindUnitDirLogger + Format('rfindunitlog_%s_%d.txt', [FormatDateTime('yyyy-mm-dd', Now), GetCurrentProcessId])
      );

  VFindUnit := TRFindUnitMain.Create;
  OtaKey := VFindUnit as IOTAKeyboardBinding;
  with (BorlandIDEServices as IOTAKeyboardServices) do
    vKbIndex := AddKeyboardBinding(OtaKey);

  vIDENotifierIndex := (BorlandIDEServices as IOTAServices).AddNotifier(TRfIDENotifier.Create);
  Logger.Debug('Registering ide notifier ' + IntToStr(vIDENotifierIndex));
end;

procedure RegisterSplashScreen;
var
  LBmp: Vcl.Graphics.TBitmap;
begin
  LBmp := Vcl.Graphics.TBitmap.Create;
  LBmp.LoadFromResourceName(HInstance, 'SPLASH');
  SplashScreenServices.AddPluginBitmap(resPackageName, LBmp.Handle, False, resLicense, '');
  LBmp.Free;
end;

procedure RegisterAboutBox;
var
  LProductImage: HBITMAP;
begin
  Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutBoxServices);
  LProductImage := LoadBitmap(FindResourceHInstance(HInstance), 'SPLASH');
  AboutBoxIndex :=
      AboutBoxServices.AddPluginInfo(resPackageName, resAboutDescription, LProductImage, False, resLicense);
end;

procedure UnregisterAboutBox;
begin
  if vIDENotifierIndex >= 0 then
  begin
    (BorlandIDEServices as IOTAServices).RemoveNotifier(vIDENotifierIndex);
    vIDENotifierIndex := -1;
  end;

  if (AboutBoxIndex >= 0) and Assigned(AboutBoxServices) then
    AboutBoxServices.RemovePluginInfo(AboutBoxIndex);
  AboutBoxIndex := -1;
  AboutBoxServices := nil;
end;

{ TFormLauncher }

procedure TRFindUnitMain.CreateMenus;
var
  MainMenu: TMainMenu;
  NewItem: TMenuItem;
  RfItemMenu: TMenuItem;
  ToolItem: TMenuItem;
  FirstBreak: TMenuItem;
  IndexFirstBreak: Integer;
begin
  if not (Supports(BorlandIDEServices, INTAServices)) then
    Exit;

  if FMenusCreated then
    Exit;

  FMenusCreated := True;

  MainMenu := (BorlandIDEServices as INTAServices).MainMenu;
  ToolItem := MainMenu.Items.Find('Tools');

  FirstBreak := ToolItem.Find('-');
  if Assigned(FirstBreak) then
    IndexFirstBreak := ToolItem.IndexOf(FirstBreak) + 1
  else
    IndexFirstBreak := ToolItem.Count - 1;

  RfItemMenu := ToolItem.Find('RFindUnit');
  if RfItemMenu = nil then begin
    RfItemMenu := TMenuItem.Create(nil);
    RfItemMenu.Caption := 'RFindUnit';
    ToolItem.Insert(IndexFirstBreak, RfItemMenu);
  end;

  NewItem := TMenuItem.Create(nil);
  NewItem.Caption := Translation.GetMenuForceRegister;
  NewItem.OnClick := ForceRegisterKeys;
  RfItemMenu.Add(NewItem);
  // Kept to be removed on unload: a menu item left behind would point to
  // code of an unloaded package.
  FMenuItem := NewItem;
end;

procedure TRFindUnitMain.ForceRegisterKeys(Sender: TObject);
begin
  vBindingServices.AddKeyBinding([ShortCut(Ord('U'), [ssCtrl, ssShift])], OrganizeUses, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('A'), [ssCtrl, ssShift])], OpenForm, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('I'), [ssCtrl, ssShift])], AutoImport, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('L'), [ssCtrl, ssShift])], GetUnusedUses, nil);
  vBindingServices.AddKeyBinding([ShortCut(VK_SPACE, [ssCtrl])], CodeInsightWithImport, nil);
end;

procedure TRFindUnitMain.BindKeyboard(const BindingServices: IOTAKeyBindingServices);
begin
  vBindingServices := BindingServices;
  vBindingServices.AddKeyBinding([ShortCut(Ord('U'), [ssCtrl, ssShift])], OrganizeUses, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('A'), [ssCtrl, ssShift])], OpenForm, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('I'), [ssCtrl, ssShift])], AutoImport, nil);
  vBindingServices.AddKeyBinding([ShortCut(Ord('L'), [ssCtrl, ssShift])], GetUnusedUses, nil);
  vBindingServices.AddKeyBinding([ShortCut(VK_SPACE, [ssCtrl])], CodeInsightWithImport, nil);
  CreateMenus;
end;

constructor TRFindUnitMain.Create;
var
  ProjectFileStorageService: IOTAProjectFileStorage;
begin
  inherited;
  FProjectServiceIndex := -1;
  ProjectFileStorageService := BorlandIDEServices.GetService(IOTAProjectFileStorage) as IOTAProjectFileStorage;
  FEnvControl := TEnvironmentController.Create;
  FProjectServiceIndex := ProjectFileStorageService.AddNotifier(FEnvControl);
  TRfPaintUnsuedUses.EnvControl := FEnvControl;

  if CompilerInterceptor <> nil then
    CompilerInterceptor.SetEnvControl(FEnvControl);

  Logger.Debug('Version ' + VERSION_STR);

  TSettings.ReloadSettings;
end;

destructor TRFindUnitMain.Destroy;
var
  ProjectFileStorageService: IOTAProjectFileStorage;
  RfItemMenu: TMenuItem;
begin
  if FMenuItem <> nil then
  begin
    RfItemMenu := FMenuItem.Parent;
    FreeAndNil(FMenuItem);
    if (RfItemMenu <> nil) and (RfItemMenu.Count = 0) then
      RfItemMenu.Free;
  end;

  TRfPaintUnsuedUses.EnvControl := nil;
  if CompilerInterceptor <> nil then
    CompilerInterceptor.SetEnvControl(nil);

  ProjectFileStorageService := BorlandIDEServices.GetService(IOTAProjectFileStorage) as IOTAProjectFileStorage;
  // The storage notifier holds the last interface reference to FEnvControl:
  // removing it frees the controller.
  if (ProjectFileStorageService <> nil) and (FProjectServiceIndex >= 0) then
    ProjectFileStorageService.RemoveNotifier(FProjectServiceIndex);
  FEnvControl := nil;
  inherited;
end;

function TRFindUnitMain.GetBindingType: TBindingType;
begin
  Result := btPartial;
end;

function TRFindUnitMain.GetDisplayName: string;
begin
  Result := 'RFindUnit';
end;

function TRFindUnitMain.GetName: string;
begin
  Result := 'RFindUnit';
end;

procedure TRFindUnitMain.AutoImport(
    const Context: IOTAKeyContext;
    KeyCode: TShortCut;
    var BindingResult: TKeyBindingResult
);
begin
  BindingResult := krHandled;
  FEnvControl.ImportMissingUnits;
  FEnvControl.ForceLoadProjectPath;
end;

procedure TRFindUnitMain.CodeInsightWithImport(
    const Context: IOTAKeyContext;
    KeyCode: TShortCut;
    var BindingResult: TKeyBindingResult
);
begin
  if GlobalSettings.AutoImportEnabled then
    FEnvControl.ImportMissingUnits(False);
  BindingResult := krNextProc;
end;

procedure TRFindUnitMain.GetUnusedUses(
    const Context: IOTAKeyContext;
    KeyCode: TShortCut;
    var BindingResult: TKeyBindingResult
);
var
  CurEditor: IOTASourceEditor;
  FilePath: string;
  EnvControl: IRFUEnvironmentController;
begin
  Logger.Debug('TRFindUnitMain.GetUnusedUses: Fase 1');
  if FEnvControl = nil then
    Exit;

  Logger.Debug('TRFindUnitMain.GetUnusedUses: Fase 2');
  CurEditor := OtaGetCurrentSourceEditor;
  if CurEditor = nil then
    Exit;

  BindingResult := krHandled;

  Logger.Debug('TRFindUnitMain.GetUnusedUses: Fase 3');
  FilePath := CurEditor.FileName;
  EnvControl := FEnvControl;

  TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesAnalyzing);

  // OTA is not thread-safe: start the indexing here, on the main thread.
  // The task below only waits for it.
  if not EnvControl.AreDependenciasReady then
    EnvControl.ForceRunDependencies;

  TTask.Run(procedure
  var
    UnusedUses: TUnsedUsesProcessor;
    ResultMsg: string;
    WaitCount: Integer;
  begin
    if not EnvControl.AreDependenciasReady then
    begin
      WaitCount := 0;
      while not EnvControl.AreDependenciasReady do
      begin
        Sleep(200);
        Inc(WaitCount);
        if WaitCount >= 50 then
        begin
          TThread.Synchronize(nil, procedure
          begin
            TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesIndexing);
          end);
          Exit;
        end;
      end;
    end;

    if not EnvControl.IsFileIndexed(FilePath) then
    begin
      Logger.Debug('GetUnusedUses: file not indexed, skipping: %s', [FilePath]);
      TThread.Synchronize(nil, procedure
      begin
        TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesNotIndexed);
      end);
      Exit;
    end;

    try
      UnusedUses := TUnsedUsesProcessor.Create(FilePath);
      try
        UnusedUses.SetEnvControl(EnvControl);
        UnusedUses.Process;

        if not UnusedUses.Processed then
          ResultMsg := Translation.GetUnusedUsesError(UnusedUses.ErrorMessage)
        else if not UnusedUses.HasUnusedUses then
          ResultMsg := Translation.GetUnusedUsesAllUsed
        else
          ResultMsg := Translation.GetUnusedUsesUnused(UnusedUses.GetUnusedUsesAsString);
      finally
        UnusedUses.Free;
      end;

      TThread.Synchronize(nil, procedure
      begin
        TfrmMessage.ShowInfoToUser(ResultMsg);
      end);
    except
      on E: Exception do
      begin
        Logger.Error('GetUnusedUses error: %s', [E.Message]);
        try
          TThread.Synchronize(nil, procedure
          begin
            TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesError(E.Message));
          end);
        except
        end;
      end;
    end;
  end);
end;

procedure TRFindUnitMain.OpenForm(
    const Context: IOTAKeyContext;
    KeyCode: TShortCut;
    var BindingResult: TKeyBindingResult
);
var
  SelectedText: TStringPosition;
begin
  FEnvControl.ForceLoadProjectPath;
  SelectedText := GetSelectedTextFromContext(Context);
  if SelectedText.Value = '' then
    SelectedText := GetWordAtCursor;

  BindingResult := krHandled;
  if frmFindUnit = nil then begin
    frmFindUnit := TfrmFindUnit.Create(nil);
    frmFindUnit.SetEnvControl(FEnvControl);
    frmFindUnit.SetSearch(SelectedText);
    frmFindUnit.Show;
  end;
end;

procedure TRFindUnitMain.OrganizeUses(
    const Context: IOTAKeyContext;
    KeyCode: TShortCut;
    var BindingResult: TKeyBindingResult
);
begin
  if not GlobalSettings.OrganizeUses then
    Exit;

  BindingResult := krHandled;
  FEnvControl.OrganizeUses;
  TfrmMessage.ShowInfoToUser(Translation.GetOrganizeUsesDone + ' ' + Translation.GetOrganizeUsesWarning);
end;

procedure Clear;
begin
  if (vKbIndex >= 0) and Assigned(BorlandIDEServices) then
    (BorlandIDEServices as IOTAKeyboardServices).RemoveKeyboardBinding(vKbIndex);
  vKbIndex := -1;
  vBindingServices := nil;
  // Releases TRFindUnitMain (and, through its destructor, the controller).
  VFindUnit := nil;
end;

initialization
  RegisterAboutBox;
  RegisterSplashScreen;

finalization
  Clear;
  UnregisterAboutBox;

end.
