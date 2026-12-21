unit HDFindUnit.Controller.Lazarus;

interface

uses
  Classes,
  Controls,
  ExtCtrls,
  ProjectIntf,
  Forms,
  IDECommands,
  LazIDEIntf,
  Log4Pascal,
  MenuIntf,
  LCLType,
  SrcEditorIntf,
  SysUtils,
  HDFindUnit.Controller.EnvironmentController,
  HDFindUnit.Controller.Interf.EnvironmentController,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.Interf.Translation,
  HDFindUnit.Model.Settings,
  HDFindUnit.Model.Translation,
  HDFindUnit.Model.UnusedUses,
  HDFindUnit.View.FormMessage,
  HDFindUnit.View.FormSearch,
  HDFindUnit.View.FormSettings,
  HDFindUnit.Utils;

procedure Register;

implementation

type
  TRFindUnitLazarusMain = class
  private
    // TEnvironmentController is a TInterfacedObject: FEnvIntf holds the
    // reference that keeps it alive. Without it the first interface
    // reference taken elsewhere (e.g. TUnsedUsesProcessor.SetEnvControl)
    // would drop the refcount back to 0 and free the controller.
    FEnvControl: TEnvironmentController;
    FEnvIntf: IRFUEnvironmentController;
    procedure EnsureEnvControl;
    procedure OpenFindUnit(Sender: TObject);
    procedure OpenSettings(Sender: TObject);
    procedure RunOrganizeUses(Sender: TObject);
    procedure RunAutoImport(Sender: TObject);
    procedure RunUnusedUses(Sender: TObject);
    procedure RunRemoveUnusedUses(Sender: TObject);
    procedure OnProjectBuildingFinished(Sender: TObject; BuildSuccessful: Boolean);
    function OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
    procedure OnPendingImportTimer(Sender: TObject);
  private
    // Build failed before the index was ready (it is created on first use):
    // the import waits for it instead of finding nothing.
    FPendingTimer: TTimer;
    FPendingTicks: Integer;
  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  RFindUnitLazarusMain: TRFindUnitLazarusMain = nil;

procedure Register;
var
  Category: TIDECommandCategory;
  Command: TIDECommand;
  RFUMenu: TIDEMenuSection;
begin
  RFindUnitLazarusMain := TRFindUnitLazarusMain.Create;

  // Auto Import after a failed build (same behaviour as the Delphi side).
  if LazarusIDE <> nil then
  begin
    LazarusIDE.AddHandlerOnProjectBuildingFinished(RFindUnitLazarusMain.OnProjectBuildingFinished);
    // Index while the user works, so the first Auto Import already has it.
    LazarusIDE.AddHandlerOnProjectOpened(RFindUnitLazarusMain.OnProjectOpened);
  end;

  Category := RegisterIDECommandCategory(nil, 'HDFindUnit', 'RFindUnit');

  RFUMenu := RegisterIDESubMenu(itmCustomTools, 'HDFindUnitMenu', 'RFindUnit');

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.FindUnit',
    Translation.GetMenuSearchUnit,
    VK_A,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.OpenFindUnit
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitFindUnit', Translation.GetMenuSearchUnit,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.OrganizeUses',
    Translation.GetMenuOrganizeUses,
    VK_U,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunOrganizeUses
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitOrganizeUses', Translation.GetMenuOrganizeUses,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.UnusedUses',
    Translation.GetMenuUnusedUses,
    VK_N,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunUnusedUses
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitUnusedUses', Translation.GetMenuUnusedUses,
    nil, nil, Command);

  // No default shortcut (destructive): assign one in Key Mappings if wanted.
  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.RemoveUnusedUses',
    Translation.GetMenuRemoveUnusedUses,
    VK_UNKNOWN,
    [],
    RFindUnitLazarusMain.RunRemoveUnusedUses
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitRemoveUnusedUses', Translation.GetMenuRemoveUnusedUses,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.Settings',
    Translation.GetSettingsTitle,
    VK_K,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.OpenSettings
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitSettings', Translation.GetSettingsTitle,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.AutoImport',
    Translation.GetMenuImportMissingUnits,
    VK_I,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunAutoImport
  );

  RegisterIDEMenuCommand(RFUMenu, 'HDFindUnitAutoImport', Translation.GetMenuImportMissingUnits,
    nil, nil, Command);
end;

constructor TRFindUnitLazarusMain.Create;
begin
  inherited Create;
  FEnvControl := nil;
  TSettings.ReloadSettings;
end;

procedure TRFindUnitLazarusMain.EnsureEnvControl;
begin
  if FEnvControl <> nil then
    Exit;
  FEnvControl := TEnvironmentController.Create;
  FEnvIntf := FEnvControl;
end;

destructor TRFindUnitLazarusMain.Destroy;
begin
  if LazarusIDE <> nil then
  begin
    LazarusIDE.RemoveHandlerOnProjectBuildingFinished(OnProjectBuildingFinished);
    LazarusIDE.RemoveHandlerOnProjectOpened(OnProjectOpened);
  end;
  FreeAndNil(FPendingTimer);
  FEnvControl := nil;
  FEnvIntf := nil;
  inherited Destroy;
end;

procedure TRFindUnitLazarusMain.OpenSettings(Sender: TObject);
var
  SettingsForm: TfrmSettings;
begin
  SettingsForm := TfrmSettings.Create(nil);
  try
    SettingsForm.ShowModal;
  finally
    SettingsForm.Free;
  end;
end;

procedure TRFindUnitLazarusMain.RunOrganizeUses(Sender: TObject);
begin
  if not GlobalSettings.OrganizeUses then
    Exit;

  EnsureEnvControl;

  FEnvControl.OrganizeUses;
  TfrmMessage.ShowInfoToUser(Translation.GetOrganizeUsesDone + ' ' + Translation.GetOrganizeUsesWarning);
end;

procedure TRFindUnitLazarusMain.RunAutoImport(Sender: TObject);
begin
  EnsureEnvControl;

  FEnvControl.ImportMissingUnits;
  FEnvControl.ForceLoadProjectPath;
end;

procedure TRFindUnitLazarusMain.OnProjectBuildingFinished(Sender: TObject; BuildSuccessful: Boolean);
begin
  // Only after a build that failed, and only if enabled in the settings.
  // The build is not started again: the user recompiles.
  if BuildSuccessful or not GlobalSettings.AutoImportEnabled then
    Exit;
  try
    EnsureEnvControl;
    if FEnvControl.IsLibraryPathsUnitReady then
    begin
      FEnvControl.ImportMissingUnits(False);
      Exit;
    end;
    if FPendingTimer = nil then
    begin
      FPendingTimer := TTimer.Create(nil);
      FPendingTimer.Interval := 500;
      FPendingTimer.OnTimer := OnPendingImportTimer;
    end;
    FPendingTicks := 0;
    FPendingTimer.Enabled := True;
  except
    on E: Exception do
      Logger.Error('OnProjectBuildingFinished: %s', [E.Message]);
  end;
end;

procedure TRFindUnitLazarusMain.OnPendingImportTimer(Sender: TObject);
begin
  Inc(FPendingTicks);
  if (FEnvControl = nil) or (FPendingTicks > 120) then // gives up after 60 s
  begin
    FPendingTimer.Enabled := False;
    Exit;
  end;
  if not FEnvControl.IsLibraryPathsUnitReady then
    Exit;
  FPendingTimer.Enabled := False;
  try
    FEnvControl.ImportMissingUnits(False);
  except
    on E: Exception do
      Logger.Error('OnPendingImportTimer: %s', [E.Message]);
  end;
end;

function TRFindUnitLazarusMain.OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
begin
  Result := mrOk;
  try
    EnsureEnvControl;
  except
    on E: Exception do
      Logger.Error('OnProjectOpened: %s', [E.Message]);
  end;
end;

procedure TRFindUnitLazarusMain.RunRemoveUnusedUses(Sender: TObject);
begin
  EnsureEnvControl;
  FEnvControl.RemoveUnusedUses;
end;

procedure TRFindUnitLazarusMain.RunUnusedUses(Sender: TObject);
var
  ActiveEdit: TSourceEditorInterface;
  FilePath: string;
  EnvControl: IRFUEnvironmentController;
  UnusedUses: TUnsedUsesProcessor;
  ResultMsg: string;
begin
  EnsureEnvControl;

  ActiveEdit := nil;
  if SourceEditorManagerIntf <> nil then
    ActiveEdit := SourceEditorManagerIntf.ActiveEditor;
  if (ActiveEdit = nil) or (Length(Trim(ActiveEdit.FileName)) = 0) then
    Exit;

  FilePath := ActiveEdit.FileName;
  EnvControl := FEnvControl;

  TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesAnalyzing);

  if not EnvControl.AreDependenciasReady then
  begin
    EnvControl.ForceRunDependencies;
    if not EnvControl.AreDependenciasReady then
    begin
      TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesIndexing);
      Exit;
    end;
  end;

  if not EnvControl.IsFileIndexed(FilePath) then
  begin
    Logger.Debug('RunUnusedUses: file not indexed, skipping: %s', [FilePath]);
    TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesNotIndexed);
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

    TfrmMessage.ShowInfoToUser(ResultMsg);
  except
    on E: Exception do
    begin
      Logger.Error('RunUnusedUses error: %s', [E.Message]);
      TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesError(E.Message));
    end;
  end;
end;

procedure TRFindUnitLazarusMain.OpenFindUnit(Sender: TObject);
var
  SelectedText: TStringPosition;
  ActiveEdit: TSourceEditorInterface;
begin
  EnsureEnvControl;

  FEnvControl.ForceLoadProjectPath;

  SelectedText.Value := '';
  SelectedText.Line := -1;
  if SourceEditorManagerIntf <> nil then begin
    ActiveEdit := SourceEditorManagerIntf.ActiveEditor;
    if (ActiveEdit <> nil) and ActiveEdit.SelectionAvailable then
    begin
      SelectedText.Value := Trim(ActiveEdit.Selection);
      // 1-based line, the same as GetWordAtCursor: decides interface x
      // implementation for the new unit.
      SelectedText.Line := ActiveEdit.BlockBegin.Y;
    end;
  end;

  if SelectedText.Value = '' then
    SelectedText := GetWordAtCursor;

  if frmFindUnit = nil then begin
    frmFindUnit := TfrmFindUnit.Create(nil);
    frmFindUnit.SetEnvControl(FEnvControl);
    frmFindUnit.SetSearch(SelectedText);
    frmFindUnit.Show;
  end;
end;

end.