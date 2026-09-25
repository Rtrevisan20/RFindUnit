unit HDFindUnit.Controller.Lazarus;

interface

uses
  Classes,
  IDECommands,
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
    FEnvControl: TEnvironmentController;
    procedure OpenFindUnit(Sender: TObject);
    procedure OpenSettings(Sender: TObject);
    procedure RunOrganizeUses(Sender: TObject);
    procedure RunAutoImport(Sender: TObject);
    procedure RunUnusedUses(Sender: TObject);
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
begin
  RFindUnitLazarusMain := TRFindUnitLazarusMain.Create;

  Category := RegisterIDECommandCategory(nil, 'HDFindUnit', 'RFindUnit');
  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.FindUnit',
    Translation.GetMenuTitle,
    VK_A,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.OpenFindUnit
  );

  RegisterIDEMenuCommand(itmCustomTools, 'HDFindUnitFindUnit', Translation.GetMenuTitle,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.Settings',
    Translation.GetSettingsTitle,
    0,
    [],
    RFindUnitLazarusMain.OpenSettings
  );

  RegisterIDEMenuCommand(itmCustomTools, 'HDFindUnitSettings', Translation.GetSettingsTitle,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.OrganizeUses',
    Translation.GetSettingsOrganizeUses,
    VK_U,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunOrganizeUses
  );

  RegisterIDEMenuCommand(itmCustomTools, 'HDFindUnitOrganizeUses', Translation.GetSettingsOrganizeUses,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.AutoImport',
    Translation.GetSettingsEnabled,
    VK_I,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunAutoImport
  );

  RegisterIDEMenuCommand(itmCustomTools, 'HDFindUnitAutoImport', Translation.GetSettingsEnabled,
    nil, nil, Command);

  Command := RegisterIDECommand(
    Category,
    'HDFindUnit.UnusedUses',
    Translation.GetSettingsUnusedUses,
    VK_L,
    [ssCtrl, ssShift],
    RFindUnitLazarusMain.RunUnusedUses
  );

  RegisterIDEMenuCommand(itmCustomTools, 'HDFindUnitUnusedUses', Translation.GetSettingsUnusedUses,
    nil, nil, Command);
end;

constructor TRFindUnitLazarusMain.Create;
begin
  inherited Create;
  FEnvControl := nil;
  TSettings.ReloadSettings;
end;

destructor TRFindUnitLazarusMain.Destroy;
begin
  FEnvControl.Free;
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

  if FEnvControl = nil then
    FEnvControl := TEnvironmentController.Create;

  FEnvControl.OrganizeUses;
  TfrmMessage.ShowInfoToUser(Translation.GetOrganizeUsesDone + ' ' + Translation.GetOrganizeUsesWarning);
end;

procedure TRFindUnitLazarusMain.RunAutoImport(Sender: TObject);
begin
  if FEnvControl = nil then
    FEnvControl := TEnvironmentController.Create;

  FEnvControl.ImportMissingUnits;
  FEnvControl.ForceLoadProjectPath;
end;

procedure TRFindUnitLazarusMain.RunUnusedUses(Sender: TObject);
var
  ActiveEdit: TSourceEditorInterface;
  FilePath: string;
  EnvControl: IRFUEnvironmentController;
  UnusedUses: TUnsedUsesProcessor;
  ResultMsg: string;
begin
  if FEnvControl = nil then
    FEnvControl := TEnvironmentController.Create;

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

      if not UnusedUses.HasUnusedUses then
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
  if FEnvControl = nil then
    FEnvControl := TEnvironmentController.Create;

  FEnvControl.ForceLoadProjectPath;

  SelectedText.Value := '';
  SelectedText.Line := -1;
  if SourceEditorManagerIntf <> nil then begin
    ActiveEdit := SourceEditorManagerIntf.ActiveEditor;
    if (ActiveEdit <> nil) and ActiveEdit.SelectionAvailable then
      SelectedText.Value := Trim(ActiveEdit.Selection);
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