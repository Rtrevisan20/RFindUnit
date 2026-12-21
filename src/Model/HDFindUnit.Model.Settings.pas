unit HDFindUnit.Model.Settings;

interface

uses
  Classes,

  IniFiles;

type
  TCacheSettings = record
    AutoImportEnabled               : Boolean;
    AlwaysUseInterfaceSection       : Boolean;
    StoreChoices                    : Boolean;
    BreakLine                       : Boolean;
    SortUsesAfterAdding             : Boolean;
    SortUsesByLevel                 : Boolean;
    UseDefaultSearchMatch           : Boolean;
    BlankLineBtwNamespaces          : Boolean;
    OrganizeUses                    : Boolean;
    OrganizeUsesAfterAddingNewUses  : Boolean;
    BreakUsesLineAt                 : Cardinal;
    GroupNonNamespaceUnits          : Boolean;
    SettingFormWidth                : Cardinal;
    SettingFormHeight               : Cardinal;
    SettingFormStartPosX            : Integer;
    SettingFormStartPosY            : Integer;
    IgnoreUsesUnused                : string;
    EnableUnusedUsesHighlight       : Boolean;
    BreakLineForNonDomainUses       : Boolean;
    Language                        : Integer;
    ShortcutImport : string;
    ShortcutUnused : string;
    ShortcutOrganize : string;
    ShortcutSearch : string;
    UnusedRules                     : string; // "text=Unit" lines
    VerboseLog : Boolean;
    MaxResults : Integer;
  end;

  TSettings = class(TObject)
  private
    FIni: TIniFile;
    function  GetAutoImportEnabled                  : Boolean;
    function  GetAutoImportValue                    : TStrings;
    function  GetAlwaysUseInterfaceSection          : Boolean;
    function  GetStoreChoices                       : Boolean;
    function  GetBreakLine                          : Boolean;
    function  GetSortUsesAfterAdding                : Boolean;
    function  GetSortUsesByLevel                    : Boolean;
    function  GetUseDefaultSearchMatch              : Boolean;
    function  GetBlankLineBtwNameScapes             : Boolean;
    function  GetOrganizeUses                       : Boolean;
    function  GetBreakUsesLineAtPosition            : Cardinal;
    function  GetOrganizeUsesAfterAddingNewUsesUnit : Boolean;
    function  GetGroupNonNamespaceUnits             : Boolean;
    function  GetSettingFormHeight                  : Cardinal;
    function  GetSettingFormStartPosX               : Integer;
    function  GetSettingFormStartPosY               : Integer;
    function  GetSettingFormWidth                   : Cardinal;
    function  GetIgnoreUsesUnused                   : string;
    function  GetEnableUnusedUsesHighlight          : Boolean;
    function  GetBreakLineForNonDomainUses          : Boolean;
    function  GetLanguage                           : Integer;
    function  GetShortcutImport: string;
    function  GetShortcutUnused: string;
    function  GetShortcutOrganize: string;
    function  GetShortcutSearch: string;
    function  GetUnusedRules: string;
    function  GetVerboseLog: Boolean;
    function  GetMaxResults: Integer;
    procedure SetAutoImportEnabled                  (const Value: Boolean);
    procedure SetAutoImportValue                    (const Value: TStrings);
    procedure SetAlwaysUseInterfaceSection          (const Value: Boolean);
    procedure SetStoreChoices                       (const Value: Boolean);
    procedure SetBreakLine                          (const Value: Boolean);
    procedure SetSortUsesAfterAdding                (const Value: Boolean);
    procedure SetSortUsesByLevel                    (const Value: Boolean);
    procedure SetUseDefaultSearchMatch              (const Value: Boolean);
    procedure SetBlankLineBtwNameScapes             (const Value: Boolean);
    procedure SetOrganizeUses                       (const Value: Boolean);
    procedure SetBreakUsesLineAtPosition            (const Value: Cardinal);
    procedure SetOrganizeUsesAfterAddingNewUsesUnit (const Value: Boolean);
    procedure SetGroupNonNamespaceUnits             (const Value: Boolean);
    procedure SetSettingFormHeight                  (const Value: Cardinal);
    procedure SetSettingFormStartPosX               (const Value: Integer);
    procedure SetSettingFormStartPosY               (const Value: Integer);
    procedure SetSettingFormWidth                   (const Value: Cardinal);
    procedure SetUsesUnused                         (const Value: string);
    procedure SetEnableUnusedUsesHighlight          (const Value: Boolean);
    procedure SetBreakLineForNonDomainUses          (const Value: Boolean);
    procedure SetLanguage                           (const Value: Integer);
    procedure SetShortcutImport(const Value: string);
    procedure SetShortcutUnused(const Value: string);
    procedure SetShortcutOrganize(const Value: string);
    procedure SetShortcutSearch(const Value: string);
    procedure SetUnusedRules(const Value: string);
    procedure SetVerboseLog(const Value: Boolean);
    procedure SetMaxResults(const Value: Integer);
  public
    constructor Create;
    destructor Destroy; override;

    property AutoImportEnabled        : Boolean   read GetAutoImportEnabled         write SetAutoImportEnabled;
    property AutoImportValue          : TStrings  read GetAutoImportValue           write SetAutoImportValue;
    property AlwaysUseInterfaceSection: Boolean   read GetAlwaysUseInterfaceSection write SetAlwaysUseInterfaceSection;
    property StoreChoices             : Boolean   read GetStoreChoices              write SetStoreChoices;
    property BreakLine                : Boolean   read GetBreakLine                 write SetBreakLine;
    property SortUsesAfterAdding      : Boolean   read GetSortUsesAfterAdding       write SetSortUsesAfterAdding;
    property SortUsesByLevel          : Boolean   read GetSortUsesByLevel           write SetSortUsesByLevel;
    property UseDefaultSearchMatch    : Boolean   read GetUseDefaultSearchMatch     write SetUseDefaultSearchMatch;
    property BlankLineBtwNameScapes   : Boolean   read GetBlankLineBtwNameScapes    write SetBlankLineBtwNameScapes;
    property OrganizeUses             : Boolean   read GetOrganizeUses              write SetOrganizeUses;
    property BreakUsesLineAtPosition  : Cardinal  read GetBreakUsesLineAtPosition   write SetBreakUsesLineAtPosition;
    property GroupNonNamespaceUnits   : Boolean   read GetGroupNonNamespaceUnits    write SetGroupNonNamespaceUnits;
    property SettingFormWidth         : Cardinal  read GetSettingFormWidth          write SetSettingFormWidth;
    property SettingFormHeight        : Cardinal  read GetSettingFormHeight         write SetSettingFormHeight;
    property SettingFormStartPosX     : Integer    read GetSettingFormStartPosX      write SetSettingFormStartPosX;
    property SettingFormStartPosY     : Integer    read GetSettingFormStartPosY      write SetSettingFormStartPosY;
    property IgnoreUsesUnused         : string    read GetIgnoreUsesUnused          write SetUsesUnused;
    property BreakLineForNonDomainUses: Boolean   read GetBreakLineForNonDomainUses write SetBreakLineForNonDomainUses;
    property OrganizeUsesAfterAddingNewUsesUnit : Boolean read GetOrganizeUsesAfterAddingNewUsesUnit  write SetOrganizeUsesAfterAddingNewUsesUnit;
    property EnableUnusedUsesHighlight          : Boolean read GetEnableUnusedUsesHighlight           write SetEnableUnusedUsesHighlight;
    property Language                           : Integer read GetLanguage                            write SetLanguage;
    property ShortcutImport: string read GetShortcutImport write SetShortcutImport;
    property ShortcutUnused: string read GetShortcutUnused write SetShortcutUnused;
    property ShortcutOrganize: string read GetShortcutOrganize write SetShortcutOrganize;
    property ShortcutSearch: string read GetShortcutSearch write SetShortcutSearch;
    // Unused Uses extra rules, one "text=Unit" per line: when the text is in
    // the code, the unit counts as used.
    property UnusedRules: string read GetUnusedRules write SetUnusedRules;
    property VerboseLog: Boolean read GetVerboseLog write SetVerboseLog;
    property MaxResults: Integer read GetMaxResults write SetMaxResults;
    class function GetCacheSettings: TCacheSettings;
    class procedure ReloadSettings;
    class function SettingsFilePath: string;
    // Units chosen in the Find Unit: each choice counts, and the most used
    // ones win ties in the result ranking (separated by IDE).
    class function RecentUnitScore(const UnitName: string): Integer;
    class procedure RegisterUnitUse(const UnitName: string);
  end;

var
  GlobalSettings: TCacheSettings;
  // "<project>.rfindunit.ini" of the open project ('' = none). Set on the
  // main thread when the project is (re)loaded; read by the analysis.
  ProjectConfigFile: string;

// Project configuration (adds to the global one): ignored units (comma
// separated) and extra Unused Uses rules ("text=Unit" lines).
procedure ReadProjectOverrides(out IgnoredUses: string; Rules: TStrings);
// Creates the project configuration file with a commented template.
procedure CreateProjectConfigFile(const FileName: string);

// Max items in the Find Unit result list (setting, clamped to 20..5000).
function MaxSearchResults: Integer;

implementation

uses
  Log4Pascal,
  HDFindUnit.Model.Header,
  HDFindUnit.Utils,
  SysUtils;

const
  SETTINGS_SECTION                  = 'SETTINGS';
  SEARCHFORM_SETTINGS_SECTION       = 'SEARCHFORMSETTINGS';
  AUTO_IMPORT_SECTION               = MEMORIZED_UNIT_SECTION;
  CONF_AUTOIMPORT_ENABLED           = 'AUTOIMPORT_ENABLED';
  CONF_STORE_CHOICES_ENABLED        = 'STORE_CHOICES_ENABLED';
  CONF_BREAK_LINE                   = 'BREAK_LINE';
  CONF_SORT_AFTER_ADDING            = 'SORT_AFTER_ADDING';
  CONF_SORT_BY_LEVEL                = 'SORT_BY_LEVEL';
  CONF_DEFAULT_SORT_MATCH           = 'DEFAULT_SORT_MATCH';
  CONF_BLANKLINE_BTW_NAMESCAPE      = 'BLANKLINE_BTW_NAMESCAPE';
  CONF_ORGANIZE_USES                = 'ORGANIZE_USES';
  CONF_BREAK_USES_LINE_AT_POSITION  = 'BREAK_USES_LINE_AT_POSITION';
  CONF_GROUP_NONNAMESPACE_UNITS     = 'GROUP_NONNAMESPACE_UNITS';
  CONF_FORM_SETTINGS_WIDTH          = 'FORM_SETTINGS_WIDTH';
  CONF_FORM_SETTINGS_HEIGHT         = 'FORM_SETTINGS_HEIGHT';
  CONF_FORM_SETTINGS_START_X        = 'FORM_SETTINGS_START_X';
  CONF_FORM_SETTINGS_START_Y        = 'FORM_SETTINGS_START_Y';
  CONF_IGNORED_USES                 = 'IGNORED_USES';
  CONF_UNUSED_HIGHLIGHT             = 'UNUSED_HIGHLIGHT';
  CONF_BREAK_LINE_NON_DOMAIN_USES   = 'BREAK_LINE_NON_DOMAIN_USES';
  CONF_ALWAYSUSEINTERFACESECTION_ENABLED = 'ALWAYSUSEINTERFACESECTION_ENABLED';
  CONF_ORGANIZE_USES_AFTER_ADDING_NEW_USES_UNIT = 'ORGANIZE_USES_AFTER_ADDING_NEW_USES_UNIT';
  CONF_LANGUAGE = 'LANGUAGE';
  CONF_SHORTCUT_IMPORT = 'SHORTCUT_IMPORT';
  CONF_SHORTCUT_UNUSED = 'SHORTCUT_UNUSED';
  CONF_SHORTCUT_ORGANIZE = 'SHORTCUT_ORGANIZE';
  CONF_SHORTCUT_SEARCH = 'SHORTCUT_SEARCH';
  CONF_VERBOSE_LOG = 'VERBOSE_LOG';
  CONF_MAX_RESULTS = 'MAX_RESULTS';
  RECENT_UNITS_SECTION = {$IFDEF FPC}'RECENTUNITS_LAZARUS'{$ELSE}'RECENTUNITS'{$ENDIF};
  RECENT_UNITS_MAX = 300;
  UNUSED_RULES_SECTION = 'UNUSEDRULES';

var
  GRecentUnits: TStringList = nil; // UNITNAME=count, loaded on first use

procedure LoadRecentUnits;
var
  Ini: TIniFile;
begin
  if GRecentUnits <> nil then
    Exit;
  GRecentUnits := TStringList.Create;
  Ini := TIniFile.Create(TSettings.SettingsFilePath);
  try
    Ini.ReadSectionValues(RECENT_UNITS_SECTION, GRecentUnits);
  finally
    Ini.Free;
  end;
end;

class function TSettings.RecentUnitScore(const UnitName: string): Integer;
begin
  LoadRecentUnits;
  Result := StrToIntDef(GRecentUnits.Values[UpperCase(UnitName)], 0);
end;

class procedure TSettings.RegisterUnitUse(const UnitName: string);
var
  Ini: TIniFile;
  Key: string;
  I, Lowest, LowestIdx, Count: Integer;
begin
  if Trim(UnitName) = '' then
    Exit;
  LoadRecentUnits;
  Key := UpperCase(Trim(UnitName));
  Count := StrToIntDef(GRecentUnits.Values[Key], 0) + 1;
  GRecentUnits.Values[Key] := IntToStr(Count);

  Ini := TIniFile.Create(SettingsFilePath);
  try
    // Keep the list small: drop the least used entry.
    if GRecentUnits.Count > RECENT_UNITS_MAX then
    begin
      LowestIdx := -1;
      Lowest := MaxInt;
      for I := 0 to GRecentUnits.Count - 1 do
        if (GRecentUnits.Names[I] <> Key)
          and (StrToIntDef(GRecentUnits.ValueFromIndex[I], 0) < Lowest) then
        begin
          Lowest := StrToIntDef(GRecentUnits.ValueFromIndex[I], 0);
          LowestIdx := I;
        end;
      if LowestIdx >= 0 then
      begin
        Ini.DeleteKey(RECENT_UNITS_SECTION, GRecentUnits.Names[LowestIdx]);
        GRecentUnits.Delete(LowestIdx);
      end;
    end;
    Ini.WriteInteger(RECENT_UNITS_SECTION, Key, Count);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

class function TSettings.GetCacheSettings: TCacheSettings;
var
  Settings: TSettings;
begin
  Settings := TSettings.Create;
  try
    Result.AutoImportEnabled                := Settings.AutoImportEnabled;
    Result.AlwaysUseInterfaceSection        := Settings.AlwaysUseInterfaceSection;
    Result.StoreChoices                     := Settings.StoreChoices;
    Result.BreakLine                        := Settings.BreakLine;
    Result.SortUsesAfterAdding              := Settings.SortUsesAfterAdding;
    Result.SortUsesByLevel                  := Settings.SortUsesByLevel;
    Result.UseDefaultSearchMatch            := Settings.UseDefaultSearchMatch;
    Result.BlankLineBtwNamespaces           := Settings.BlankLineBtwNameScapes;
    Result.OrganizeUses                     := Settings.OrganizeUses;
    Result.BreakUsesLineAt                  := Settings.BreakUsesLineAtPosition;
    Result.OrganizeUsesAfterAddingNewUses   := Settings.OrganizeUsesAfterAddingNewUsesUnit;
    Result.GroupNonNamespaceUnits           := Settings.GroupNonNamespaceUnits;
    Result.SettingFormWidth                 := Settings.SettingFormWidth;
    Result.SettingFormHeight                := Settings.SettingFormHeight;
    Result.SettingFormStartPosX             := Settings.SettingFormStartPosX;
    Result.SettingFormStartPosY             := Settings.SettingFormStartPosY;
    Result.IgnoreUsesUnused                 := Settings.IgnoreUsesUnused;
    Result.EnableUnusedUsesHighlight        := Settings.EnableUnusedUsesHighlight;
    Result.BreakLineForNonDomainUses        := Settings.BreakLineForNonDomainUses;
    Result.Language                         := Settings.Language;
    Result.ShortcutImport := Settings.ShortcutImport;
    Result.ShortcutUnused := Settings.ShortcutUnused;
    Result.ShortcutOrganize := Settings.ShortcutOrganize;
    Result.ShortcutSearch := Settings.ShortcutSearch;
    Result.UnusedRules := Settings.UnusedRules;
    Result.VerboseLog := Settings.VerboseLog;
    Result.MaxResults := Settings.MaxResults;
  finally
    Settings.Free;
  end;
end;

function TSettings.GetEnableUnusedUsesHighlight: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_UNUSED_HIGHLIGHT, False);
end;

function TSettings.GetGroupNonNamespaceUnits: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_GROUP_NONNAMESPACE_UNITS, True);
end;

function TSettings.GetIgnoreUsesUnused: string;
var
  DefaultUnits: string;
begin
  DefaultUnits := 'Windows,Messages,SysUtils,Variants,Classes,Graphics,Controls,Forms,Dialogs,Types,WinApi.Windows,Winapi.Messages,'
          + 'System.SysUtils,System.Variants,System.Classes,System.Types,Vcl.Graphics,Vcl.Controls,Vcl.Forms,Vcl.Dialogs,FMX.Types,'
          + 'FMX.Controls,FMX.Forms,FMX.Dialogs,QTypes,QGraphics,QControls,QForms,QDialogs,QStdCtrls,System.ImageList';

  Result := FIni.ReadString(SETTINGS_SECTION, CONF_IGNORED_USES, DefaultUnits);
end;

function TSettings.GetOrganizeUses: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_ORGANIZE_USES, True);
end;

function TSettings.GetOrganizeUsesAfterAddingNewUsesUnit: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_ORGANIZE_USES_AFTER_ADDING_NEW_USES_UNIT, False);
end;

function TSettings.GetLanguage: Integer;
begin
  Result := FIni.ReadInteger(SETTINGS_SECTION, CONF_LANGUAGE, 0);
end;

constructor TSettings.Create;
begin
  FIni := TIniFile.Create(SettingsFilePath);
end;

destructor TSettings.Destroy;
begin
  FIni.Free;
  inherited;
end;

function TSettings.GetAlwaysUseInterfaceSection: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_ALWAYSUSEINTERFACESECTION_ENABLED, False);
end;

function TSettings.GetAutoImportEnabled: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_AUTOIMPORT_ENABLED, True);
end;

function TSettings.GetAutoImportValue: TStrings;
begin
  Result := TStringList.Create;
  FIni.ReadSectionValues(AUTO_IMPORT_SECTION, Result);
end;

function TSettings.GetBlankLineBtwNameScapes: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_BLANKLINE_BTW_NAMESCAPE, False);
end;

function TSettings.GetBreakLine: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_BREAK_LINE, False);
end;

function TSettings.GetBreakLineForNonDomainUses: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_BREAK_LINE_NON_DOMAIN_USES, True);
end;

function TSettings.GetBreakUsesLineAtPosition: Cardinal;
begin
  Result := FIni.ReadInteger(SETTINGS_SECTION, CONF_BREAK_USES_LINE_AT_POSITION, 120);
end;

function TSettings.GetSettingFormHeight: Cardinal;
begin
  Result := FIni.ReadInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_HEIGHT, 0);
end;

function TSettings.GetSettingFormStartPosX: Integer;
begin
  Result := FIni.ReadInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_START_X, 0);
end;

function TSettings.GetSettingFormStartPosY: Integer;
begin
  Result := FIni.ReadInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_START_Y, 0);
end;

function TSettings.GetSettingFormWidth: Cardinal;
begin
  Result := FIni.ReadInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_WIDTH, 0);
end;

function TSettings.GetSortUsesAfterAdding: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_SORT_AFTER_ADDING, False);
end;

function TSettings.GetSortUsesByLevel: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_SORT_BY_LEVEL, False);
end;

function TSettings.GetStoreChoices: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_STORE_CHOICES_ENABLED, True);
end;

function TSettings.GetUseDefaultSearchMatch: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_DEFAULT_SORT_MATCH, True);
end;

procedure ReadProjectOverrides(out IgnoredUses: string; Rules: TStrings);
var
  Ini: TIniFile;
  FileName: string;
begin
  IgnoredUses := '';
  FileName := ProjectConfigFile;
  if (FileName = '') or (not FileExists(FileName)) then
    Exit;
  Ini := TIniFile.Create(FileName);
  try
    IgnoredUses := Ini.ReadString(SETTINGS_SECTION, CONF_IGNORED_USES, '');
    if Rules <> nil then
      Ini.ReadSectionValues(UNUSED_RULES_SECTION, Rules);
  finally
    Ini.Free;
  end;
end;

procedure CreateProjectConfigFile(const FileName: string);
var
  Lines: TStringList;
begin
  if FileExists(FileName) then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.Add('; RFindUnit - configuracao deste projeto (soma-se a configuracao global)');
    Lines.Add('; RFindUnit - settings of this project (added to the global settings)');
    Lines.Add('');
    Lines.Add('[' + SETTINGS_SECTION + ']');
    Lines.Add('; Units nunca marcadas como nao utilizadas, separadas por virgula');
    Lines.Add('; Units never reported as unused, comma separated');
    Lines.Add(CONF_IGNORED_USES + '=');
    Lines.Add('');
    Lines.Add('[' + UNUSED_RULES_SECTION + ']');
    Lines.Add('; texto no codigo=Unit considerada usada / text in the code=Unit counted as used');
    Lines.Add('; .ToJSONObject=DataSet.Serialize');
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

function MaxSearchResults: Integer;
begin
  Result := GlobalSettings.MaxResults;
  if Result <= 0 then
    Result := MAX_RETURN_ITEMS
  else if Result < 20 then
    Result := 20
  else if Result > 5000 then
    Result := 5000;
end;

class procedure TSettings.ReloadSettings;
begin
  GlobalSettings := GetCacheSettings;
  if Logger <> nil then
    Logger.Verbose := GlobalSettings.VerboseLog;
end;

procedure TSettings.SetAlwaysUseInterfaceSection(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_ALWAYSUSEINTERFACESECTION_ENABLED, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetAutoImportEnabled(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_AUTOIMPORT_ENABLED, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetAutoImportValue(const Value: TStrings);
var
  I: Integer;
begin
  FIni.EraseSection(AUTO_IMPORT_SECTION);
  for I := 0 to Value.Count -1 do
    FIni.WriteString(AUTO_IMPORT_SECTION, Value.Names[i], Value.ValueFromIndex[i]);

  FIni.UpdateFile;
end;

procedure TSettings.SetBlankLineBtwNameScapes(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_BLANKLINE_BTW_NAMESCAPE, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetBreakLine(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_BREAK_LINE, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetBreakLineForNonDomainUses(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_BREAK_LINE_NON_DOMAIN_USES, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetOrganizeUses(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_ORGANIZE_USES, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetOrganizeUsesAfterAddingNewUsesUnit(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_ORGANIZE_USES_AFTER_ADDING_NEW_USES_UNIT, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSettingFormHeight(const Value: Cardinal);
begin
  FIni.WriteInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_HEIGHT, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSettingFormStartPosX(const Value: Integer);
begin
  FIni.WriteInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_START_X, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSettingFormStartPosY(const Value: Integer);
begin
  FIni.WriteInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_START_Y, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSettingFormWidth(const Value: Cardinal);
begin
  FIni.WriteInteger(SEARCHFORM_SETTINGS_SECTION, CONF_FORM_SETTINGS_WIDTH, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSortUsesAfterAdding(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_SORT_AFTER_ADDING, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetSortUsesByLevel(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_SORT_BY_LEVEL, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetStoreChoices(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_STORE_CHOICES_ENABLED, Value);
  FIni.UpdateFile;
end;

class function TSettings.SettingsFilePath: string;
begin
  Result := FindUnitDir + AUTO_IMPORT_FILE;
end;

procedure TSettings.SetUseDefaultSearchMatch(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_DEFAULT_SORT_MATCH, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetUsesUnused(const Value: string);
begin
  FIni.WriteString(SETTINGS_SECTION, CONF_IGNORED_USES, Value);
  FIni.UpdateFile;
end;

function TSettings.GetMaxResults: Integer;
begin
  Result := FIni.ReadInteger(SETTINGS_SECTION, CONF_MAX_RESULTS, 200);
end;

procedure TSettings.SetMaxResults(const Value: Integer);
begin
  FIni.WriteInteger(SETTINGS_SECTION, CONF_MAX_RESULTS, Value);
  FIni.UpdateFile;
end;

function TSettings.GetVerboseLog: Boolean;
begin
  Result := FIni.ReadBool(SETTINGS_SECTION, CONF_VERBOSE_LOG, False);
end;

procedure TSettings.SetVerboseLog(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_VERBOSE_LOG, Value);
  FIni.UpdateFile;
end;

function TSettings.GetUnusedRules: string;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    FIni.ReadSectionValues(UNUSED_RULES_SECTION, List);
    Result := List.Text;
  finally
    List.Free;
  end;
end;

procedure TSettings.SetUnusedRules(const Value: string);
var
  List: TStringList;
  I: Integer;
  Key, Unit_: string;
begin
  List := TStringList.Create;
  try
    List.Text := Value;
    FIni.EraseSection(UNUSED_RULES_SECTION);
    for I := 0 to List.Count - 1 do
    begin
      if Pos('=', List[I]) < 2 then
        Continue;
      Key := Trim(Copy(List[I], 1, Pos('=', List[I]) - 1));
      Unit_ := Trim(Copy(List[I], Pos('=', List[I]) + 1, MaxInt));
      if (Key <> '') and (Unit_ <> '') then
        FIni.WriteString(UNUSED_RULES_SECTION, Key, Unit_);
    end;
    FIni.UpdateFile;
  finally
    List.Free;
  end;
end;

function TSettings.GetShortcutSearch: string;
begin
  Result := FIni.ReadString(SETTINGS_SECTION, CONF_SHORTCUT_SEARCH, 'Ctrl+Shift+A');
end;

procedure TSettings.SetShortcutSearch(const Value: string);
begin
  FIni.WriteString(SETTINGS_SECTION, CONF_SHORTCUT_SEARCH, Value);
  FIni.UpdateFile;
end;

function TSettings.GetShortcutOrganize: string;
begin
  Result := FIni.ReadString(SETTINGS_SECTION, CONF_SHORTCUT_ORGANIZE, 'Ctrl+Shift+U');
end;

procedure TSettings.SetShortcutOrganize(const Value: string);
begin
  FIni.WriteString(SETTINGS_SECTION, CONF_SHORTCUT_ORGANIZE, Value);
  FIni.UpdateFile;
end;

function TSettings.GetShortcutUnused: string;
begin
  Result := FIni.ReadString(SETTINGS_SECTION, CONF_SHORTCUT_UNUSED, 'Ctrl+Shift+L');
end;

procedure TSettings.SetShortcutUnused(const Value: string);
begin
  FIni.WriteString(SETTINGS_SECTION, CONF_SHORTCUT_UNUSED, Value);
  FIni.UpdateFile;
end;

function TSettings.GetShortcutImport: string;
begin
  Result := FIni.ReadString(SETTINGS_SECTION, CONF_SHORTCUT_IMPORT, 'Ctrl+Shift+I');
end;

procedure TSettings.SetShortcutImport(const Value: string);
begin
  FIni.WriteString(SETTINGS_SECTION, CONF_SHORTCUT_IMPORT, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetLanguage(const Value: Integer);
begin
  FIni.WriteInteger(SETTINGS_SECTION, CONF_LANGUAGE, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetBreakUsesLineAtPosition(const Value: Cardinal);
begin
  FIni.WriteInteger(SETTINGS_SECTION, CONF_BREAK_USES_LINE_AT_POSITION, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetEnableUnusedUsesHighlight(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_UNUSED_HIGHLIGHT, Value);
  FIni.UpdateFile;
end;

procedure TSettings.SetGroupNonNamespaceUnits(const Value: Boolean);
begin
  FIni.WriteBool(SETTINGS_SECTION, CONF_GROUP_NONNAMESPACE_UNITS, Value);
  FIni.UpdateFile;
end;

initialization

finalization
  GRecentUnits.Free;

end.
