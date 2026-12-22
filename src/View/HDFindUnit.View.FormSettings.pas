unit HDFindUnit.View.FormSettings;

interface

uses
{$IFDEF FPC}
  Classes,
  SysUtils,
  IniFiles,
  SyncObjs,
  Forms,
  Controls,
  StdCtrls,
  ExtCtrls,
  ComCtrls,
  Grids,
  MaskEdit,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.Settings,
  HDFindUnit.Model.Translation,
  HDFindUnit.Model.Interf.Translation;
{$ELSE}
  ToolsAPI,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.ImageRepository,
  HDFindUnit.Model.Settings,
  HDFindUnit.Model.Translation,
  HDFindUnit.Model.Interf.Translation,
  System.Classes,
  System.IniFiles,
  System.SyncObjs,
  System.SysUtils,
  Vcl.Buttons,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.ExtCtrls,
  Vcl.Forms,
  Vcl.Grids,
  Vcl.Mask,
  Vcl.StdCtrls,
  Winapi.ShellAPI;
{$ENDIF}

type
  TfrmSettings = class(TForm)
    pgcMain: TPageControl;
    tsAutoImport: TTabSheet;
    chkAutoEnabled: TCheckBox;
    grpAutoSettings: TGroupBox;
    // Same plain grid on Delphi and Lazarus (the Delphi TClientDataSet raised
    // "Invalid parameter" and then the empty list erased the memory).
    grdAutoImport: TStringGrid;
    btnAddAutoImport: TButton;
    btnDeleteAutoImport: TButton;
    tsGeneral: TTabSheet;
    grpGeneralSettings: TGroupBox;
    btn1: TButton;
    grpShotCuts: TGroupBox;
    chkMemorize: TCheckBox;
    chkOrganizeUses: TCheckBox;
    grpUsesOrganization: TGroupBox;
    chkAlwaysImportToInterfaceSection: TCheckBox;
    chkSortAfterAdding: TCheckBox;
    chkBreakline: TCheckBox;
    chkBlankLineBtwNamespace: TCheckBox;
    lblLinkRepoOriginal: TLabel;
    chbOrganizeUsesAfterInsertingNewUsesUnit: TCheckBox;
    medtBreakUsesLineAtPosition: TMaskEdit;
    lblBreakLineAt: TLabel;
    chbGroupNonNameSpaceUnits: TCheckBox;
    btnCreateProjectConfiguration: TButton;
    tsUnusedUses: TTabSheet;
    mmoIgnoreUses: TMemo;
    lblUnusedRules: TLabel;
    mmoUnusedRules: TMemo;
    lblIgnoredUses: TLabel;
    chbDontBreakLineForNonNameSpaceUnits: TCheckBox;
    chkSortUsesByLevel: TCheckBox;
    shpUnused: TShape;
    Shape2: TShape;
    Shape3: TShape;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    chbEnableHighlight: TCheckBox;
    lblLanguage: TLabel;
    cbbLanguage: TComboBox;
    chkVerboseLog: TCheckBox;
    lblMaxResults: TLabel;
    edtMaxResults: TEdit;
    pnlButtons: TPanel;
    btnSave: TButton;
    btnCancel: TButton;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    Label10: TLabel;
    lblLinkRepoFork: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure btn1Click(Sender: TObject);
    procedure chkBreaklineClick(Sender: TObject);
    procedure chkSortAfterAddingClick(Sender: TObject);
    procedure lblLinkRepoOriginalClick(Sender: TObject);
    procedure pgcMainChange(Sender: TObject);
    procedure btnCreateProjectConfigurationClick(Sender: TObject);
    procedure cbbLanguageChange(Sender: TObject);
    procedure btnAddAutoImportClick(Sender: TObject);
    procedure btnDeleteAutoImportClick(Sender: TObject);
  private
    FSettings: TSettings;
    FMemorizedOpened: Boolean;

    procedure InsertAutoImportInDataSet;
    procedure InsertDataSetInAutoImport;
    procedure CreateIniFile;

    procedure SaveSettings;

    procedure ConfigureAutoImportPage;
    procedure ConfigurePages;
    procedure ToggleEnableItems;
{$IFNDEF FPC}
  private
    // Delphi only (Lazarus: Tools > Options > Editor > Key Mappings).
    FHotKeys: array[0..3] of THotKey;
    procedure CreateShortcutsPage;
    procedure SaveShortcuts;
{$ENDIF}
{$IFNDEF FPC}
  protected
    procedure DoShow; override;
{$ENDIF}
  end;

implementation

uses
  Log4Pascal,
{$IFDEF FPC}
  Dialogs,
  LazIDEIntf,
  LCLIntf;
{$ELSE}
  Vcl.Dialogs,
  Vcl.Menus,
  Winapi.Windows;
{$ENDIF}

{$IFDEF FPC}
{$R *.lfm}
{$ELSE}
{$R *.dfm}
{$ENDIF}

procedure TfrmSettings.SaveSettings;
var
  BreakAt: Integer;
begin
  FSettings.AutoImportEnabled := chkAutoEnabled.Checked;
  FSettings.AlwaysUseInterfaceSection := chkAlwaysImportToInterfaceSection.Checked;
  FSettings.OrganizeUses := chkOrganizeUses.Checked;
  FSettings.StoreChoices := chkMemorize.Checked;
  FSettings.BreakLine := chkBreakline.Checked;
  FSettings.SortUsesAfterAdding := chkSortAfterAdding.Checked;
  FSettings.SortUsesByLevel := chkSortUsesByLevel.Checked;
  FSettings.BlankLineBtwNameScapes := chkBlankLineBtwNamespace.Checked;
  FSettings.OrganizeUsesAfterAddingNewUsesUnit := chbOrganizeUsesAfterInsertingNewUsesUnit.Checked;
  // Invalid or too small values keep the previous setting (StrToInt raised
  // inside FormDestroy).
  BreakAt := StrToIntDef(Trim(medtBreakUsesLineAtPosition.Text), -1);
  if BreakAt >= 20 then
    FSettings.BreakUsesLineAtPosition := BreakAt;
  FSettings.GroupNonNamespaceUnits := chbGroupNonNameSpaceUnits.Checked;
  FSettings.IgnoreUsesUnused := mmoIgnoreUses.Lines.CommaText;
  FSettings.UnusedRules := mmoUnusedRules.Lines.Text;
  FSettings.EnableUnusedUsesHighlight := chbEnableHighlight.Checked;
  FSettings.BreakLineForNonDomainUses := not chbDontBreakLineForNonNameSpaceUnits.Checked;
  FSettings.Language := cbbLanguage.ItemIndex;
  FSettings.VerboseLog := chkVerboseLog.Checked;
  BreakAt := StrToIntDef(Trim(edtMaxResults.Text), -1);
  if (BreakAt >= 20) and (BreakAt <= 5000) then
    FSettings.MaxResults := BreakAt;

  InsertDataSetInAutoImport;
{$IFNDEF FPC}
  SaveShortcuts;
{$ENDIF}
end;

{$IFNDEF FPC}
procedure TfrmSettings.CreateShortcutsPage;
var
  Page: TTabSheet;
  Caps: array[0..3] of string;
  Values: array[0..3] of string;
  Lbl: TLabel;
  I: Integer;

  // Runtime controls are not scaled with the form (HiDPI).
  function S(Value: Integer): Integer;
  begin
{$IF CompilerVersion >= 34}
    Result := ScaleValue(Value);
{$ELSE}
    Result := MulDiv(Value, Screen.PixelsPerInch, 96);
{$IFEND}
  end;

begin
  Caps[0] := Translation.GetMenuSearchUnit;
  Caps[1] := Translation.GetMenuOrganizeUses;
  Caps[2] := Translation.GetMenuUnusedUses;
  Caps[3] := Translation.GetMenuImportMissingUnits;
  Values[0] := FSettings.ShortcutSearch;
  Values[1] := FSettings.ShortcutOrganize;
  Values[2] := FSettings.ShortcutUnused;
  Values[3] := FSettings.ShortcutImport;

  Page := TTabSheet.Create(Self);
  Page.PageControl := pgcMain;
  Page.Caption := Translation.GetSettingsShortcuts;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Page;
  Lbl.SetBounds(S(16), S(12), S(400), S(15));
  Lbl.Caption := Translation.GetSettingsShortcutsDelphi;

  for I := 0 to 3 do
  begin
    Lbl := TLabel.Create(Self);
    Lbl.Parent := Page;
    Lbl.SetBounds(S(16), S(44 + I * 34), S(200), S(15));
    Lbl.Caption := Caps[I];

    FHotKeys[I] := THotKey.Create(Self);
    FHotKeys[I].Parent := Page;
    FHotKeys[I].SetBounds(S(230), S(40 + I * 34), S(160), S(22));
    FHotKeys[I].Modifiers := [hkCtrl, hkShift];
    FHotKeys[I].HotKey := TextToShortCut(Values[I]);
  end;
end;

procedure TfrmSettings.SaveShortcuts;

  function Text(Index: Integer): string;
  begin
    // A key without modifiers would steal normal typing: kept as before.
    if (FHotKeys[Index].HotKey and (scCtrl or scAlt)) = 0 then
      Result := ''
    else
      Result := ShortCutToText(FHotKeys[Index].HotKey);
  end;

begin
  if FHotKeys[0] = nil then
    Exit;
  if Text(0) <> '' then FSettings.ShortcutSearch := Text(0);
  if Text(1) <> '' then FSettings.ShortcutOrganize := Text(1);
  if Text(2) <> '' then FSettings.ShortcutUnused := Text(2);
  if Text(3) <> '' then FSettings.ShortcutImport := Text(3);
end;
{$ENDIF}

procedure TfrmSettings.btn1Click(Sender: TObject);
begin
{$IFDEF FPC}
  OpenDocument(TSettings.SettingsFilePath);
{$ELSE}
  ShellExecute(Handle, nil, PChar(TSettings.SettingsFilePath), nil, nil, SW_SHOWNORMAL)
{$ENDIF}
end;

procedure TfrmSettings.btnCreateProjectConfigurationClick(Sender: TObject);
var
  FileName: string;
begin
  FileName := GetProjectConfigFilePath;
  if FileName = '' then
  begin
    ShowMessage(Translation.GetSettingsNoProjectOpen);
    Exit;
  end;
  CreateProjectConfigFile(FileName);
  ProjectConfigFile := FileName;
{$IFDEF FPC}
  OpenDocument(FileName);
{$ELSE}
  ShellExecute(Handle, nil, PChar(FileName), nil, nil, SW_SHOWNORMAL);
{$ENDIF}
end;

procedure TfrmSettings.cbbLanguageChange(Sender: TObject);
begin
  CreateTranslation(cbbLanguage.ItemIndex);
end;

procedure TfrmSettings.chkBreaklineClick(Sender: TObject);
begin
  ToggleEnableItems;
end;

procedure TfrmSettings.chkSortAfterAddingClick(Sender: TObject);
begin
  ToggleEnableItems;
end;

procedure TfrmSettings.ToggleEnableItems;
begin
  chkBlankLineBtwNamespace.Enabled := chkBreakline.Checked and chkSortAfterAdding.Checked;
  chbGroupNonNameSpaceUnits.Enabled := chkBreakline.Checked and chkSortAfterAdding.Checked;
  chkSortUsesByLevel.Enabled := chkSortAfterAdding.Checked;
end;

procedure TfrmSettings.ConfigureAutoImportPage;
begin
  chkAutoEnabled.Checked := FSettings.AutoImportEnabled;
  chkAlwaysImportToInterfaceSection.Checked := FSettings.AlwaysUseInterfaceSection;
  chkMemorize.Checked := FSettings.StoreChoices;
  chkBreakline.Checked := FSettings.BreakLine;
  chkSortAfterAdding.Checked := FSettings.SortUsesAfterAdding;
  chkSortUsesByLevel.Checked := FSettings.SortUsesByLevel;
  chkBlankLineBtwNamespace.Checked := FSettings.BlankLineBtwNameScapes;
  chkOrganizeUses.Checked := FSettings.OrganizeUses;
  medtBreakUsesLineAtPosition.Text := IntToStr(FSettings.BreakUsesLineAtPosition);
  chbOrganizeUsesAfterInsertingNewUsesUnit.Checked := FSettings.OrganizeUsesAfterAddingNewUsesUnit;
  chbGroupNonNameSpaceUnits.Checked := FSettings.GroupNonNamespaceUnits;
  mmoIgnoreUses.Lines.CommaText := FSettings.IgnoreUsesUnused;
  mmoUnusedRules.Lines.Text := FSettings.UnusedRules;
  chbEnableHighlight.Checked := FSettings.EnableUnusedUsesHighlight;
  chbDontBreakLineForNonNameSpaceUnits.Checked := not FSettings.BreakLineForNonDomainUses;
  cbbLanguage.ItemIndex := FSettings.Language;
  chkVerboseLog.Checked := FSettings.VerboseLog;
  edtMaxResults.Text := IntToStr(FSettings.MaxResults);

  ToggleEnableItems;
end;

procedure TfrmSettings.ConfigurePages;
begin
  ConfigureAutoImportPage;
end;

procedure TfrmSettings.CreateIniFile;
begin
  FSettings := TSettings.Create;
end;

procedure TfrmSettings.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := caFree;
end;

{$IFNDEF FPC}
procedure TfrmSettings.DoShow;
begin
  inherited;
  FixIDEThemeOnShow(Self);
end;
{$ENDIF}

procedure TfrmSettings.FormCreate(Sender: TObject);
begin
  cbbLanguage.Items.Add('Portugues (BR)');
  cbbLanguage.Items.Add('English');
  CreateIniFile;

  CreateTranslation(FSettings.Language);

  Caption := Translation.GetSettingsTitle;
  grpGeneralSettings.Caption := Translation.GetSettingsTitle;
  grpAutoSettings.Caption := Translation.GetSettingsTitle;
  tsGeneral.Caption := Translation.GetSettingsGeneral;
  tsAutoImport.Caption := Translation.GetSettingsAutoImport;
  tsUnusedUses.Caption := Translation.GetSettingsUnusedUses;
  grpShotCuts.Caption := Translation.GetSettingsShortcuts;
  grpUsesOrganization.Caption := Translation.GetSettingsSortHint;
  lblLanguage.Caption := Translation.GetSettingsLanguage + ':';
  chkAutoEnabled.Caption := Translation.GetSettingsEnabled;
  btn1.Caption := Translation.GetSettingsOpenConfigFile;
  chkAlwaysImportToInterfaceSection.Caption := Translation.GetSettingsAlwaysInterface;
  chkSortUsesByLevel.Caption := Translation.GetSettingsSortByLevel;
  chkSortUsesByLevel.Hint := Translation.GetSettingsSortByLevelHint;
  chkSortAfterAdding.Caption := Translation.GetSettingsSortAlphabetic;
  chkBreakline.Caption := Translation.GetSettingsBreakLine;
  chkBlankLineBtwNamespace.Caption := Translation.GetSettingsBlankLineNamespace;
  chkBlankLineBtwNamespace.Hint := Translation.GetSettingsBlankLineNamespaceHint;
  chbOrganizeUsesAfterInsertingNewUsesUnit.Caption := Translation.GetSettingsOrganizeAfterInsert;
  chbGroupNonNameSpaceUnits.Caption := Translation.GetSettingsGroupNonNamespace;
  chbGroupNonNameSpaceUnits.Hint := Translation.GetSettingsGroupNonNamespaceHint;
  chbDontBreakLineForNonNameSpaceUnits.Caption := Translation.GetSettingsDontBreakNonNamespace;
  chbDontBreakLineForNonNameSpaceUnits.Hint := Translation.GetSettingsDontBreakNonNamespaceHint;
  lblBreakLineAt.Caption := Translation.GetSettingsBreakLineAt;
  btnCreateProjectConfiguration.Caption := Translation.GetSettingsCreateProjectConfig;
  chbEnableHighlight.Caption := Translation.GetSettingsEnableHighlight;
  Label3.Caption := Translation.GetSettingsUnderlineMeaning;
  Label2.Caption := Translation.GetSettingsImportNotUsed;
  Label4.Caption := Translation.GetSettingsDCUNoAccess;
  Label5.Caption := Translation.GetSettingsDCPDistributed;
{$IFDEF FPC}
  Shape3.Brush.Color := $0099E9FF;
{$ELSE}
  Shape3.Brush.Color := RFUWarningColor;
{$ENDIF}
  chkMemorize.Caption := Translation.GetSettingsRememberChoices;
  chkOrganizeUses.Caption := Translation.GetSettingsOrganizeUses;
  btnSave.Caption := Translation.GetSettingsSave;
  lblUnusedRules.Caption := Translation.GetSettingsUnusedRules;
  lblIgnoredUses.Caption := Translation.GetSettingsIgnoredUses;
  chkVerboseLog.Caption := Translation.GetSettingsVerboseLog;
  lblMaxResults.Caption := Translation.GetSettingsMaxResults;
  GroupBox1.Caption := Translation.GetSettingsUnusedUses;
  GroupBox2.Caption := Translation.GetSettingsMoreOptions;
  Label1.Caption := Translation.GetSettingsRepoOriginal;
  Label10.Caption := Translation.GetSettingsRepoFork;
  btnCancel.Caption := Translation.GetSettingsCancel;

  ConfigurePages;
{$IFNDEF FPC}
  CreateShortcutsPage;
  ApplyIDETheme(Self);
{$ENDIF}
end;

procedure TfrmSettings.FormDestroy(Sender: TObject);
begin
  try
    // Only "Save" (ModalResult = mrOk) writes the settings; Cancel, Esc and
    // the X discard the changes. The translation is always restored from the
    // global settings (the language combo previews it while open).
    if ModalResult = mrOk then
    begin
      SaveSettings;
      TSettings.ReloadSettings;
    end;
    CreateTranslation(GlobalSettings.Language);
  except
    on E: Exception do
      Logger.Error('TfrmSettings.FormDestroy: %s', [E.Message]);
  end;
  FSettings.Free;
end;

procedure TfrmSettings.InsertAutoImportInDataSet;
var
  Values: TStrings;
  I: Integer;
begin
  FMemorizedOpened := True;
  Values := FSettings.AutoImportValue;
  try
    if Values = nil then
      Exit;

    // At least one data row: the VCL grid refuses RowCount = FixedRows.
    if Values.Count > 0 then
      grdAutoImport.RowCount := Values.Count + 1
    else
    begin
      grdAutoImport.RowCount := 2;
      grdAutoImport.Rows[1].Clear;
    end;
    grdAutoImport.Cells[0, 0] := 'IDENTIFIER';
    grdAutoImport.Cells[1, 0] := 'UNIT';
    for I := 0 to Values.Count - 1 do begin
      grdAutoImport.Cells[0, I + 1] := Values.Names[I];
      grdAutoImport.Cells[1, I + 1] := Values.ValueFromIndex[I];
    end;
  finally
    Values.Free;
  end;
end;

procedure TfrmSettings.InsertDataSetInAutoImport;
var
  Values: TStrings;
  I: Integer;
begin
  if not FMemorizedOpened then
    Exit;

  Values := TStringList.Create;
  try
    for I := 1 to grdAutoImport.RowCount - 1 do
      if grdAutoImport.Cells[0, I] <> '' then
        Values.Values[UpperCase(grdAutoImport.Cells[0, I])] := grdAutoImport.Cells[1, I];
    FSettings.AutoImportValue := Values;
  finally
    Values.Free;
  end;
end;

procedure TfrmSettings.btnAddAutoImportClick(Sender: TObject);
begin
  if not FMemorizedOpened then
    InsertAutoImportInDataSet;
  grdAutoImport.RowCount := grdAutoImport.RowCount + 1;
end;

procedure TfrmSettings.btnDeleteAutoImportClick(Sender: TObject);
var
  I: Integer;
begin
  if (grdAutoImport.Row <= 0) or (grdAutoImport.RowCount <= 1) then
    Exit;
  // DeleteRow is protected in the VCL grid: rows are shifted up by hand.
  for I := grdAutoImport.Row to grdAutoImport.RowCount - 2 do
    grdAutoImport.Rows[I].Assign(grdAutoImport.Rows[I + 1]);
  if grdAutoImport.RowCount > 2 then
    grdAutoImport.RowCount := grdAutoImport.RowCount - 1
  else
    grdAutoImport.Rows[1].Clear;
end;


procedure TfrmSettings.lblLinkRepoOriginalClick(Sender: TObject);
var
  Link: string;
begin
  // Shared by both repository links: each label shows its own URL.
  Link := (Sender as TLabel).Caption;
{$IFDEF FPC}
  OpenDocument(Link);
{$ELSE}
  ShellExecute(Application.Handle, PChar('open'), PChar(Link), nil, nil, SW_SHOW);
{$ENDIF}
end;

procedure TfrmSettings.pgcMainChange(Sender: TObject);
begin
  if not FMemorizedOpened then
    InsertAutoImportInDataSet;
end;

{$IFNDEF FPC}
initialization
  RegisterIDEThemeForm(TfrmSettings);
{$ENDIF}

end.