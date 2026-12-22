unit HDFindUnit.View.FormSearch;

interface

uses
  HDFindUnit.Controller.EnvironmentController,
  HDFindUnit.Model.FileEditor,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.Interf.Translation,
  HDFindUnit.Model.Translation,
  HDFindUnit.View.FormSettings,
  Classes,
  Buttons,
  Controls,
  ExtCtrls,
  Forms,
  StdCtrls
{$IFDEF FPC}
  ,LCLType
{$ELSE}
  ,Vcl.AppEvnts
  ,Vcl.ImgList
  ,Winapi.Windows, System.ImageList
{$ENDIF};

type
  TFuncBoolean = function: Boolean of object;
  TFuncString = function: string of object;

  TfrmFindUnit = class(TForm)
    grpOptions: TGroupBox;
    chkSearchLibraryPath: TCheckBox;
    chkSearchProjectFiles: TCheckBox;
    grpResult: TGroupBox;
    lstResult: TListBox;
    grpSearch: TGroupBox;
    edtSearch: TEdit;
    lblWhere: TLabel;
    rbInterface: TRadioButton;
    rbImplementation: TRadioButton;
{$IFNDEF FPC}
    aevKeys: TApplicationEvents;
{$ENDIF}
    tmrLoadedItens: TTimer;
    lblProjectUnitsStatus: TLabel;
    lblLibraryUnitsStatus: TLabel;
    btnRefreshProject: TSpeedButton;
    btnRefreshLibraryPath: TSpeedButton;
    btnAdd: TButton;
{$IFDEF FPC}
    // Delphi: the settings button is created in code (FBtnSettings).
    btnConfig: TButton;
{$ENDIF}
    pnlMsg: TPanel;
    lblMessage: TLabel;
    procedure FormShow(Sender: TObject);
    procedure edtSearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btnAddClick(Sender: TObject);
    procedure edtSearchChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure lstResultDblClick(Sender: TObject);
    procedure edtSearchClick(Sender: TObject);
{$IFDEF FPC}
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
{$ELSE}
    procedure aevKeysMessage(var Msg: tagMSG; var Handled: Boolean);
{$ENDIF}
    procedure tmrLoadedItensTimer(Sender: TObject);
    procedure chkSearchProjectFilesClick(Sender: TObject);
    procedure chkSearchLibraryPathClick(Sender: TObject);
    procedure btnRefreshProjectClick(Sender: TObject);
    procedure btnRefreshLibraryPathClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btnConfigClick(Sender: TObject);
    procedure lstResultClick(Sender: TObject);
  private
    FEnvControl: TEnvironmentController;
    FFileEditor: TSourceFileEditor;
{$IFNDEF FPC}
    FfrmConfig: TfrmSettings;
    // Settings button with the SVG gear (Resources\settings.svg), created in
    // code: the VCL button cannot draw SVG.
    FBtnSettings: TSpeedButton;
    FSettingsImages: TImageList;
    procedure CreateSettingsButton;
{$ENDIF}

    procedure AddUnit;

{$IFDEF FPC}
    procedure ProcessKeyCommand(Key: Word; Shift: TShiftState; var Handled: Boolean);
{$ELSE}
    procedure ProcessKeyCommand(var Msg: tagMSG; var Handled: Boolean);
{$ENDIF}

    procedure CheckLoadingStatus(
        Func: TFuncBoolean;
        FuncStatus: TFuncString;
        LabelDesc: TLabel;
        RefreshButton: TSpeedButton;
        var BecameReady: Boolean
    );
    procedure CheckLibraryStatus;
    procedure FilterItemFromSearchString;

    procedure SaveConfigs;
    procedure LoadConfigs;

    procedure SelectTheMostSelectableItem;
    procedure DisplayMessageToMuchResults(Show: Boolean);

    procedure LoadCurrentFile;
    procedure GetSelectedItem(out UnitName, ClassName: string);
    procedure SaveFormSettings;
    procedure ConfigureForm;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure SetEnvControl(EnvControl: TEnvironmentController);
    procedure SetSearch(Filter: TStringPosition);

    procedure FilterItem(const SearchString: string);

    procedure ShowTextOnScreen(Text: string);
{$IFNDEF FPC}
  protected
    procedure DoShow; override;
{$ENDIF}
  end;

var
  frmFindUnit: TfrmFindUnit;

implementation

uses
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.ResultsImportanceCalculator,
  HDFindUnit.Model.Settings,
  HDFindUnit.Utils,
  HDFindUnit.View.FormMessage,
  Dialogs,
  Graphics,
  SysUtils
{$IFNDEF FPC}
  ,ToolsAPI
  ,HDFindUnit.Model.ImageRepository
  ,Winapi.Messages
{$ENDIF};

{$IFDEF FPC}
{$R *.lfm}
{$ELSE}
{$R *.dfm}
{$ENDIF}

const
  IDCONT = '1';

var
  CONFIG_SearchOnProjectUnits: Boolean;
  CONFIG_SearchOnLibraryPath: Boolean;

procedure TfrmFindUnit.SaveFormSettings;
var
  Settings: TSettings;
begin
  Settings := TSettings.Create;
  try
    Settings.SettingFormWidth := Self.Width;
    Settings.SettingFormHeight := Self.Height;
    Settings.SettingFormStartPosX := Self.Left;
    Settings.SettingFormStartPosY := Self.Top;
  finally
    Settings.Free;
  end;
end;

procedure TfrmFindUnit.ConfigureForm;
var
  Settings: TSettings;
begin
  Settings := TSettings.Create;
  try
    if Settings.SettingFormWidth > 0 then
      Self.Width := Settings.SettingFormWidth;

    if Settings.SettingFormHeight > 0 then
      Self.Height := Settings.SettingFormHeight;

    // Integer (not Cardinal): a monitor on the left has negative X. The
    // saved point is used only if it is still on the virtual desktop
    // (a monitor may have been removed).
    if ((Settings.SettingFormStartPosX <> 0) or (Settings.SettingFormStartPosY <> 0))
      and (Settings.SettingFormStartPosX >= Screen.DesktopLeft)
      and (Settings.SettingFormStartPosY >= Screen.DesktopTop)
      and (Settings.SettingFormStartPosX < Screen.DesktopLeft + Screen.DesktopWidth - 50)
      and (Settings.SettingFormStartPosY < Screen.DesktopTop + Screen.DesktopHeight - 50) then
    begin
      Self.Left := Settings.SettingFormStartPosX;
      Self.Top := Settings.SettingFormStartPosY;
    end;
  finally
    Settings.Free;
  end;
end;

procedure TfrmFindUnit.ShowTextOnScreen(Text: string);
var
  aText: string;
begin
  if rbInterface.Checked then
    aText := Translation.GetUnitAddedToInterface(Text)
  else
    aText := Translation.GetUnitAddedToImplementation(Text);
  TfrmMessage.ShowInfoToUser(aText);
  SetFocus;
end;

procedure TfrmFindUnit.AddUnit;
var
  SelectedUnit: string;
  SelectedClass: string;
begin
  GetSelectedItem(SelectedUnit, SelectedClass);
  // No source editor (e.g. the form designer was focused when the search
  // was opened): there is no file to add the unit to.
  if (SelectedUnit = '') or (FFileEditor = nil) then
    Exit;

  ShowTextOnScreen(SelectedUnit);

  if rbInterface.Checked then
    FFileEditor.AddUsesToInterface(SelectedUnit)
  else
    FFileEditor.AddUsesToImplementation(SelectedUnit);

  if GlobalSettings.StoreChoices then
  begin
    FEnvControl.AutoImport.SetMemorizedUnit(SelectedClass, SelectedUnit);
    TSettings.RegisterUnitUse(SelectedUnit);
  end;

  Close;
end;

{$IFDEF FPC}
procedure TfrmFindUnit.ProcessKeyCommand(Key: Word; Shift: TShiftState; var Handled: Boolean);
begin
  Handled := False;

  if Key = VK_RETURN then
  begin
    AddUnit;
    Handled := True;
  end
  else if Key = VK_ESCAPE then
  begin
    Close;
    Handled := True;
  end
  else if (Key in [VK_UP, VK_DOWN]) and (ActiveControl <> lstResult) then
  begin
    // From the search box: move the selection and go to the list. Inside
    // the list the key is left alone, so the list navigates normally.
    if lstResult.Items.Count > 0 then
    begin
      if lstResult.ItemIndex < 0 then
        lstResult.ItemIndex := 0
      else if (Key = VK_DOWN) and (lstResult.ItemIndex < lstResult.Items.Count - 1) then
        lstResult.ItemIndex := lstResult.ItemIndex + 1
      else if (Key = VK_UP) and (lstResult.ItemIndex > 0) then
        lstResult.ItemIndex := lstResult.ItemIndex - 1;
      lstResult.Selected[lstResult.ItemIndex] := True;
    end;
    if lstResult.CanFocus then
      lstResult.SetFocus;
    Handled := True;
  end
  else if (ssCtrl in Shift) and (Key = Ord('A')) and (ActiveControl = edtSearch) then
  begin
    edtSearch.SelectAll;
    Handled := True;
  end;
end;

procedure TfrmFindUnit.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Handled: Boolean;
begin
  ProcessKeyCommand(Key, Shift, Handled);
  if Handled then
    Key := 0;
end;
{$ELSE}
procedure TfrmFindUnit.aevKeysMessage(var Msg: tagMSG; var Handled: Boolean);
begin
  // TApplicationEvents.OnMessage sees every message of the IDE and this form
  // is not modal: only keys sent to this form (or its controls) are ours,
  // otherwise typing in the code editor would go to the search box.
  if (Msg.message = WM_KEYDOWN) and HandleAllocated
    and ((Msg.hwnd = Handle) or IsChild(Handle, Msg.hwnd)) then
    ProcessKeyCommand(Msg, Handled);
end;

procedure TfrmFindUnit.ProcessKeyCommand(var Msg: tagMSG; var Handled: Boolean);
const
  MOVE_COMMANDS = [VK_UP, VK_DOWN];

  function IsCtrlA: Boolean;
  begin
    Result := (GetKeyState(VK_CONTROL) < 0) and (Char(Msg.wParam) = 'A');
  end;
begin
  if FfrmConfig <> nil then begin
    Handled := False;
    Exit;
  end;

  if (Msg.wParam in MOVE_COMMANDS) then begin
    Msg.hwnd := lstResult.Handle;
    lstResult.SetFocus;
  end
  else begin
    Msg.hwnd := edtSearch.Handle;
    edtSearch.SetFocus;

    if IsCtrlA then
      edtSearch.SelectAll;
  end;
end;
{$ENDIF}

procedure TfrmFindUnit.btnAddClick(Sender: TObject);
begin
  AddUnit;
end;

procedure TfrmFindUnit.btnConfigClick(Sender: TObject);
{$IFNDEF FPC}
begin
  FfrmConfig := TfrmSettings.Create(Self);
  FfrmConfig.ShowModal;
  FfrmConfig := nil;
end;

{$ELSE}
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
{$ENDIF}

procedure TfrmFindUnit.btnRefreshLibraryPathClick(Sender: TObject);
begin
  try
    FEnvControl.LoadLibraryPath;
    tmrLoadedItens.Enabled := True;
    CheckLibraryStatus;
  except
    on E: exception do begin
      MessageDlg(Translation.GetErrorRefreshLibraryPath(e.Message), mtError, [mbOK], 0);
{$IFDEF RAISEMAD}
      raise;
{$ENDIF}
    end;
  end;
end;

procedure TfrmFindUnit.btnRefreshProjectClick(Sender: TObject);
begin
  try
    FEnvControl.LoadProjectPath;
    tmrLoadedItens.Enabled := True;
    CheckLibraryStatus;
  except
    on E: exception do begin
      MessageDlg(Translation.GetErrorRefreshProject(e.Message), mtError, [mbOK], 0);
{$IFDEF RAISEMAD}
      raise;
{$ENDIF}
    end;
  end;
end;

procedure TfrmFindUnit.CheckLoadingStatus(
    Func: TFuncBoolean;
    FuncStatus: TFuncString;
    LabelDesc: TLabel;
    RefreshButton: TSpeedButton;
    var BecameReady: Boolean
);
var
  NewCaption: string;
begin
  NewCaption := '';
  if Func then begin
    if LabelDesc.Visible then
      BecameReady := True;
    RefreshButton.Visible := True;
    LabelDesc.Visible := False;
  end
  else begin
    RefreshButton.Visible := False;
    LabelDesc.Visible := True;
    NewCaption := FuncStatus;
    LabelDesc.Font.Color := $000069D2;
    LabelDesc.Font.Style := [fsItalic];
  end;

  LabelDesc.Caption := NewCaption;
end;

procedure TfrmFindUnit.chkSearchLibraryPathClick(Sender: TObject);
begin
  FilterItemFromSearchString;
end;

procedure TfrmFindUnit.chkSearchProjectFilesClick(Sender: TObject);
begin
  FilterItemFromSearchString;
end;

constructor TfrmFindUnit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  LoadCurrentFile;
end;

destructor TfrmFindUnit.Destroy;
begin
  FFileEditor.Free;
  inherited;
end;

procedure TfrmFindUnit.edtSearchChange(Sender: TObject);
begin
  FilterItemFromSearchString;
end;

procedure TfrmFindUnit.edtSearchClick(Sender: TObject);
begin
  if edtSearch.Text = Translation.GetFormSearchSearchHint then
    edtSearch.SelectAll;
end;

procedure TfrmFindUnit.edtSearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) then
    AddUnit
  else if (Key = VK_ESCAPE) then
    Close;
end;

procedure TfrmFindUnit.DisplayMessageToMuchResults(Show: Boolean);
begin
  pnlMsg.Visible := Show;
  lblMessage.Caption :=
' ' + Translation.GetFormSearchTooManyResults + #13#10
+ Translation.GetFormSearchTooManyResultsHint;
end;

procedure TfrmFindUnit.FilterItem(const SearchString: string);
var
  Return: TStringList;
  ResultSearch: TStringList;
  ToMuchResults: Boolean;

  procedure IsThereToMuchResults;
  begin
    if Return.Count >= MaxSearchResults then
      ToMuchResults := True;
  end;
begin
  ToMuchResults := False;
  lstResult.Items.BeginUpdate;
  ResultSearch := TStringList.Create;
  try
    lstResult.Clear;
    if (SearchString = '') or (FEnvControl = nil) or (SearchString = Translation.GetFormSearchSearchHint) then
      Exit;

    if chkSearchProjectFiles.Checked then begin
      Return := FEnvControl.GetProjectUnits(SearchString);
      ResultSearch.Text := ResultSearch.Text + Return.Text;
      IsThereToMuchResults;
      Return.Free;
    end;

    if chkSearchLibraryPath.Checked then begin
      Return := FEnvControl.GetLibraryPathUnits(SearchString);
      ResultSearch.Text := ResultSearch.Text + Return.Text;
      IsThereToMuchResults;
      Return.Free;
    end;

    ResultSearch.Sorted := True;
    lstResult.Items.Text := ResultSearch.Text;

    SelectTheMostSelectableItem;
    DisplayMessageToMuchResults(ToMuchResults);
  finally
    ResultSearch.Free;
    lstResult.Items.EndUpdate;
  end;
end;

procedure TfrmFindUnit.FilterItemFromSearchString;
begin
  try
    FilterItem(edtSearch.Text);
  except
    raise
  end;
end;

procedure TfrmFindUnit.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  SaveFormSettings;
  SaveConfigs;
  Action := caFree;
  frmFindUnit := nil;
end;

{$IFNDEF FPC}
procedure TfrmFindUnit.CreateSettingsButton;
var
  IconSize: Integer;
  ButtonSize: Integer;
  Icon: TIcon;
begin
  IconSize := MulDiv(30, CurrentPPI, 96);
  // Button and icon have the same size; the glyph is centered (Margin -1).
  ButtonSize := IconSize;
  FSettingsImages := TImageList.Create(Self);
  FSettingsImages.ColorDepth := cd32Bit;
  FSettingsImages.SetSize(IconSize, IconSize);
  Icon := TIcon.Create;
  try
    Icon.Handle := TFindUnitImageRepository.CreateSettingsIcon(IconSize);
    if Icon.Handle <> 0 then
      FSettingsImages.AddIcon(Icon);
  finally
    Icon.Free;
  end;

  FBtnSettings := TSpeedButton.Create(Self);
  FBtnSettings.Parent := grpOptions;
  // Bottom-right corner of grpOptions, with the margins of the old 22x22
  // button (14 from the right, 8 from the bottom), measured on the real
  // size of the group: fixed coordinates break with the form DPI.
  FBtnSettings.SetBounds(
    grpOptions.ClientWidth - MulDiv(14, CurrentPPI, 96) - ButtonSize,
    grpOptions.ClientHeight - MulDiv(8, CurrentPPI, 96) - ButtonSize,
    ButtonSize, ButtonSize);
  FBtnSettings.Anchors := [akRight, akBottom];
  FBtnSettings.Images := FSettingsImages;
  FBtnSettings.ImageIndex := 0;
  // Margin -1 + Layout centers the glyph in the whole button: a TButton
  // gives the image only what is left after its frame and margins (cut).
  FBtnSettings.Margin := -1;
  FBtnSettings.Spacing := 0;
  FBtnSettings.Flat := True;
  FBtnSettings.Cursor := crHandPoint;
  FBtnSettings.Hint := Translation.GetSettingsTitle;
  FBtnSettings.ShowHint := True;
  FBtnSettings.OnClick := btnConfigClick;
end;
{$ENDIF}

{$IFNDEF FPC}
procedure TfrmFindUnit.DoShow;
begin
  inherited;
  FixIDEThemeOnShow(Self);
end;
{$ENDIF}

procedure TfrmFindUnit.FormCreate(Sender: TObject);
begin
  Caption := Translation.GetFormSearchTitle + ' - ' + VERSION_STR;
  grpOptions.Caption := Translation.GetFormSearchOptions;
  grpResult.Caption := Translation.GetFormSearchResult;
  grpSearch.Caption := Translation.GetFormSearchSearch;
  lblWhere.Caption := Translation.GetFormSearchAddTo + ':';
  edtSearch.Text := Translation.GetFormSearchSearchHint;
  btnAdd.Caption := Translation.GetFormSearchAdd;
  btnRefreshProject.Caption := Translation.GetFormSearchRefresh;
  btnRefreshLibraryPath.Caption := Translation.GetFormSearchRefresh;
{$IFDEF FPC}
  btnConfig.Caption := Translation.GetSettingsTitle;
{$ENDIF}
  chkSearchLibraryPath.Caption := Translation.GetFormSearchSearchLibraryPath;
  chkSearchProjectFiles.Caption := Translation.GetFormSearchSearchProject;
  ConfigureForm;
{$IFNDEF FPC}
  CreateSettingsButton;
  ApplyIDETheme(Self);
{$ENDIF}
end;

procedure TfrmFindUnit.FormShow(Sender: TObject);
begin
  edtSearch.SelectAll;
  edtSearch.SetFocus;
  LoadConfigs;

  if FEnvControl <> nil then
  begin
    CheckLibraryStatus;
  end;
end;

procedure TfrmFindUnit.GetSelectedItem(out UnitName, ClassName: string);
var
  I: Integer;
begin
  UnitName := '';
  if lstResult.Count = 0 then
    Exit;

  for I := 0 to lstResult.Items.Count - 1 do begin
    if lstResult.Selected[I] then begin
      GetUnitFromSearchSelection(lstResult.Items[I], UnitName, ClassName);
      Exit;
    end;
  end;

  GetUnitFromSearchSelection(lstResult.Items[0], UnitName, ClassName);
end;

procedure TfrmFindUnit.LoadConfigs;
begin
  chkSearchLibraryPath.Checked := CONFIG_SearchOnLibraryPath;
  chkSearchProjectFiles.Checked := CONFIG_SearchOnProjectUnits;
end;

procedure TfrmFindUnit.LoadCurrentFile;
var
  CurEditor: IOTASourceEditor;
begin
  FreeAndNil(FFileEditor);
  CurEditor := OtaGetCurrentSourceEditor;
  if CurEditor = nil then
    Exit;
  FFileEditor := TSourceFileEditor.Create(CurEditor);
  FFileEditor.Prepare;
end;

procedure TfrmFindUnit.lstResultClick(Sender: TObject);
begin
{$IFDEF DEBUG}
{$ENDIF}
end;

procedure TfrmFindUnit.lstResultDblClick(Sender: TObject);
begin
  AddUnit; // AddUnit already closes the form
end;

procedure TfrmFindUnit.SaveConfigs;
begin
  CONFIG_SearchOnProjectUnits := chkSearchProjectFiles.Checked;
  CONFIG_SearchOnLibraryPath := chkSearchLibraryPath.Checked;
end;

procedure TfrmFindUnit.SelectTheMostSelectableItem;
var
  Calculator: TResultImportanceCalculator;
begin
  Calculator := TResultImportanceCalculator.Create;
  try
    Calculator.Config(lstResult.Items, Trim(edtSearch.Text));
    Calculator.Process;

    if Calculator.MostRelevantIdx > -1 then
      lstResult.Selected[Calculator.MostRelevantIdx] := True;
  finally
    Calculator.Free;
  end;
end;

procedure TfrmFindUnit.SetEnvControl(EnvControl: TEnvironmentController);
begin
  FEnvControl := EnvControl;
  CheckLibraryStatus;
end;

procedure TfrmFindUnit.SetSearch(Filter: TStringPosition);
begin
  if GlobalSettings.AlwaysUseInterfaceSection or (FFileEditor = nil) then begin
    rbImplementation.Checked := False;
    rbInterface.Checked := True;
  end
  else begin
    rbInterface.Checked := not FFileEditor.IsLineOnImplementationSection(Filter.Line);
    rbImplementation.Checked := FFileEditor.IsLineOnImplementationSection(Filter.Line);
  end;

  if (Filter.Value = '') or (Pos(#13#10, Filter.Value) > 0) then
    Exit;

  edtSearch.Text := Filter.Value;
end;

procedure TfrmFindUnit.CheckLibraryStatus;
var
  BecameReady: Boolean;
begin
  BecameReady := False;
  CheckLoadingStatus(
      FEnvControl.IsProjectsUnitReady,
      FEnvControl.GetProjectPathStatus,
      lblProjectUnitsStatus,
      btnRefreshProject,
      BecameReady
  );
  CheckLoadingStatus(
      FEnvControl.IsLibraryPathsUnitReady,
      FEnvControl.GetLibraryPathStatus,
      lblLibraryUnitsStatus,
      btnRefreshLibraryPath,
      BecameReady
  );

  if FEnvControl.IsProjectsUnitReady and FEnvControl.IsLibraryPathsUnitReady then
    tmrLoadedItens.Enabled := False
  else
    tmrLoadedItens.Enabled := True;

  if BecameReady then
    FilterItemFromSearchString;
end;

procedure TfrmFindUnit.tmrLoadedItensTimer(Sender: TObject);
begin
  CheckLibraryStatus;
end;

procedure LoadInitialConfigs;
begin
  CONFIG_SearchOnProjectUnits := True;
  CONFIG_SearchOnLibraryPath := True;
end;

initialization
  LoadInitialConfigs;
{$IFNDEF FPC}
  RegisterIDEThemeForm(TfrmFindUnit);
{$ENDIF}

end.