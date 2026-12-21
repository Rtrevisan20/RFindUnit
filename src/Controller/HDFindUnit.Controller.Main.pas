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
    // The whole "Tools > RFindUnit" submenu belongs to the plugin and is
    // freed on unload (items left behind would point to unloaded code).
    FRfMenu: TMenuItem;
    FEnvControl: TEnvironmentController;
    FProjectServiceIndex: Integer;

    procedure AutoImport(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure OrganizeUses(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure OpenForm(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);
    procedure CodeInsightWithImport(const Context: IOTAKeyContext; KeyCode: TShortCut; var BindingResult: TKeyBindingResult);

    procedure CreateMenus;
    procedure AddMenuItem(const Caption, ShortCutText: string; Handler: TNotifyEvent);
    procedure ForceRegisterKeys(Sender: TObject);
    procedure RegisterKeys;
    procedure RebindKeyboard;

    // The actions themselves: shared by the shortcuts and the menu.
    procedure DoOpenForm(const Context: IOTAKeyContext);
    procedure DoOrganizeUses;
    procedure DoUnusedUses;
    procedure DoImportMissingUnits;

    procedure MenuOpenForm(Sender: TObject);
    procedure MenuOrganizeUses(Sender: TObject);
    procedure MenuUnusedUses(Sender: TObject);
    procedure MenuRemoveUnusedUses(Sender: TObject);
    procedure MenuSettings(Sender: TObject);
    procedure MenuImportMissingUnits(Sender: TObject);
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
  HDFindUnit.View.FormSettings,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.Settings,
  System.SysUtils,
  System.Threading,
  System.UITypes,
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

// The shortcut configured in Settings > Shortcuts, or Default when the text
// is empty or invalid.
function SettingShortCut(const Text: string; Default: TShortCut): TShortCut;
begin
  Result := 0;
  if Trim(Text) <> '' then
    Result := TextToShortCut(Text);
  if Result = 0 then
    Result := Default;
end;

function ShortCutSearch: TShortCut;
begin
  Result := SettingShortCut(GlobalSettings.ShortcutSearch, ShortCut(Ord('A'), [ssCtrl, ssShift]));
end;

function ShortCutOrganize: TShortCut;
begin
  Result := SettingShortCut(GlobalSettings.ShortcutOrganize, ShortCut(Ord('U'), [ssCtrl, ssShift]));
end;

function ShortCutUnused: TShortCut;
begin
  Result := SettingShortCut(GlobalSettings.ShortcutUnused, ShortCut(Ord('L'), [ssCtrl, ssShift]));
end;

function ShortCutImport: TShortCut;
begin
  Result := SettingShortCut(GlobalSettings.ShortcutImport, ShortCut(Ord('I'), [ssCtrl, ssShift]));
end;

{ TFormLauncher }

procedure TRFindUnitMain.AddMenuItem(const Caption, ShortCutText: string; Handler: TNotifyEvent);
var
  NewItem: TMenuItem;
begin
  NewItem := TMenuItem.Create(FRfMenu);
  // The shortcut is only shown in the caption (the IDE action menus do not
  // render #9): setting TMenuItem.ShortCut would make the IDE menu catch the
  // key before the keyboard binding.
  if ShortCutText <> '' then
    NewItem.Caption := Caption + '  (' + ShortCutText + ')'
  else
    NewItem.Caption := Caption;
  NewItem.OnClick := Handler;
  FRfMenu.Add(NewItem);
end;

procedure TRFindUnitMain.CreateMenus;
var
  MainMenu: TMainMenu;
  ToolItem: TMenuItem;
  FirstBreak: TMenuItem;
  OldMenu: TMenuItem;
  IndexFirstBreak: Integer;
  Separator: TMenuItem;
begin
  if not (Supports(BorlandIDEServices, INTAServices)) then
    Exit;

  if FMenusCreated then
    Exit;

  MainMenu := (BorlandIDEServices as INTAServices).MainMenu;
  ToolItem := MainMenu.Items.Find('Tools');
  if ToolItem = nil then
    Exit;

  FMenusCreated := True;

  // A submenu left by an older load of the package: replaced.
  OldMenu := ToolItem.Find('RFindUnit');
  if OldMenu <> nil then
    OldMenu.Free;

  FirstBreak := ToolItem.Find('-');
  if Assigned(FirstBreak) then
    IndexFirstBreak := ToolItem.IndexOf(FirstBreak) + 1
  else
    IndexFirstBreak := ToolItem.Count;

  FRfMenu := TMenuItem.Create(nil);
  FRfMenu.Caption := 'RFindUnit';
  ToolItem.Insert(IndexFirstBreak, FRfMenu);

  // Same items and order as the Lazarus "Tools > RFindUnit" submenu.
  AddMenuItem(Translation.GetMenuSearchUnit, ShortCutToText(ShortCutSearch), MenuOpenForm);
  AddMenuItem(Translation.GetMenuOrganizeUses, ShortCutToText(ShortCutOrganize), MenuOrganizeUses);
  AddMenuItem(Translation.GetMenuUnusedUses, ShortCutToText(ShortCutUnused), MenuUnusedUses);
  AddMenuItem(Translation.GetMenuRemoveUnusedUses, '', MenuRemoveUnusedUses);
  AddMenuItem(Translation.GetSettingsTitle, '', MenuSettings);
  AddMenuItem(Translation.GetMenuImportMissingUnits, ShortCutToText(ShortCutImport), MenuImportMissingUnits);

  Separator := TMenuItem.Create(FRfMenu);
  Separator.Caption := '-';
  FRfMenu.Add(Separator);
  AddMenuItem(Translation.GetMenuForceRegister, '', ForceRegisterKeys);
end;

procedure TRFindUnitMain.MenuOpenForm(Sender: TObject);
begin
  DoOpenForm(nil);
end;

procedure TRFindUnitMain.MenuOrganizeUses(Sender: TObject);
begin
  DoOrganizeUses;
end;

procedure TRFindUnitMain.MenuUnusedUses(Sender: TObject);
begin
  DoUnusedUses;
end;

procedure TRFindUnitMain.MenuRemoveUnusedUses(Sender: TObject);
begin
  if FEnvControl <> nil then
    FEnvControl.RemoveUnusedUses;
end;

procedure TRFindUnitMain.MenuImportMissingUnits(Sender: TObject);
begin
  DoImportMissingUnits;
end;

procedure TRFindUnitMain.MenuSettings(Sender: TObject);
var
  SettingsForm: TfrmSettings;
begin
  SettingsForm := TfrmSettings.Create(nil);
  try
    if SettingsForm.ShowModal <> mrOk then
      Exit;
  finally
    SettingsForm.Free;
  end;
  // Saved: the shortcuts may have changed. Queued, the menu item that
  // opened the settings belongs to the menu being rebuilt.
  TThread.ForceQueue(nil, RebindKeyboard);
end;

procedure TRFindUnitMain.RegisterKeys;
begin
  vBindingServices.AddKeyBinding([ShortCutOrganize], OrganizeUses, nil);
  vBindingServices.AddKeyBinding([ShortCutSearch], OpenForm, nil);
  vBindingServices.AddKeyBinding([ShortCutImport], AutoImport, nil);
  vBindingServices.AddKeyBinding([ShortCutUnused], GetUnusedUses, nil);
  vBindingServices.AddKeyBinding([ShortCut(VK_SPACE, [ssCtrl])], CodeInsightWithImport, nil);
end;

procedure TRFindUnitMain.ForceRegisterKeys(Sender: TObject);
begin
  RegisterKeys;
end;

procedure TRFindUnitMain.RebindKeyboard;
var
  OtaKey: IOTAKeyboardBinding;
begin
  // The IDE calls BindKeyboard again when the binding is added back: the new
  // shortcuts replace the old ones, and the menu captions are rebuilt.
  if vKbIndex < 0 then
    Exit;
  try
    OtaKey := VFindUnit as IOTAKeyboardBinding;
    with (BorlandIDEServices as IOTAKeyboardServices) do
    begin
      RemoveKeyboardBinding(vKbIndex);
      vKbIndex := AddKeyboardBinding(OtaKey);
    end;
  except
    on E: Exception do
      Logger.Error('TRFindUnitMain.RebindKeyboard: %s', [E.Message]);
  end;
end;

procedure TRFindUnitMain.BindKeyboard(const BindingServices: IOTAKeyBindingServices);
begin
  vBindingServices := BindingServices;
  RegisterKeys;
  if FMenusCreated then
  begin
    FreeAndNil(FRfMenu);
    FMenusCreated := False;
  end;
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

  // The IDE calls the Register of each unit in package order, and this one
  // runs before the CompilerInterceptor's: the interceptor did not exist yet,
  // never got the controller and the Auto Import after a build never ran.
  HDFindUnit.Controller.CompilerInterceptor.Register;
  if CompilerInterceptor <> nil then
    CompilerInterceptor.SetEnvControl(FEnvControl);

  Logger.Debug('Version ' + VERSION_STR);

  TSettings.ReloadSettings;
end;

destructor TRFindUnitMain.Destroy;
var
  ProjectFileStorageService: IOTAProjectFileStorage;
begin
  // Frees the submenu and its items (owned by it).
  FreeAndNil(FRfMenu);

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
  DoImportMissingUnits;
end;

procedure TRFindUnitMain.DoImportMissingUnits;
begin
  if FEnvControl = nil then
    Exit;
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
begin
  if (FEnvControl = nil) or (OtaGetCurrentSourceEditor = nil) then
    Exit;
  BindingResult := krHandled;
  DoUnusedUses;
end;

procedure TRFindUnitMain.DoUnusedUses;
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
  begin
    if not EnvControl.WaitDependenciasReady(10000) then
    begin
      TThread.Synchronize(nil, procedure
      begin
        TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesIndexing);
      end);
      Exit;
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
begin
  BindingResult := krHandled;
  DoOpenForm(Context);
end;

procedure TRFindUnitMain.DoOpenForm(const Context: IOTAKeyContext);
var
  SelectedText: TStringPosition;
begin
  if FEnvControl = nil then
    Exit;
  FEnvControl.ForceLoadProjectPath;
  SelectedText.Value := '';
  // From the menu there is no key context: only the word at the cursor.
  if Context <> nil then
    SelectedText := GetSelectedTextFromContext(Context);
  if SelectedText.Value = '' then
    SelectedText := GetWordAtCursor;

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
  DoOrganizeUses;
end;

procedure TRFindUnitMain.DoOrganizeUses;
begin
  if (FEnvControl = nil) or not GlobalSettings.OrganizeUses then
    Exit;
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
