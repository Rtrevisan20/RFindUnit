unit HDFindUnit.Model.AutoImport;

interface

uses
  HDFindUnit.Model.Header,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.StringPositionList,
  HDFindUnit.Utils,
  IniFiles;

type
  TAutoImport = class(TObject)
  private
    FIniFilePath: string;
    // The same INI file is also written by TSettings. A TIniFile kept open
    // holds a stale copy (FPC caches the whole file) and UpdateFile wrote it
    // back, reverting the settings: the file is opened for each operation.
    function OpenIni: TIniFile;

    procedure LoadIniFile;

    function LoadClassesToImport: TStringPositionList;
  public
    constructor Create(const IniFilePath: string);
    destructor Destroy; override;

    procedure Load;

    function GetMemorizedUnit(Search: string; out MemUnit: string): Boolean;
    procedure SetMemorizedUnit(NameClass, MemUnit: string);

    function LoadUnitListToImport: TStringPositionList;
  end;

implementation

uses
{$IFNDEF FPC}
  ToolsAPI,
{$ENDIF}
  SysUtils,
  Classes,
  Log4Pascal;

const
  SECTION = 'MEMORIZEDUNIT';

constructor TAutoImport.Create(const IniFilePath: string);
begin
  inherited Create;
  FIniFilePath := IniFilePath;
end;

destructor TAutoImport.Destroy;
begin
  inherited;
end;

function TAutoImport.OpenIni: TIniFile;
begin
  Result := TIniFile.Create(FIniFilePath);
end;

function TAutoImport.GetMemorizedUnit(Search: string; out MemUnit: string): Boolean;
var
  Ini: TIniFile;
begin
  Search := UpperCase(Search);
  Ini := OpenIni;
  try
    MemUnit := Ini.ReadString(SECTION, Search, '');
  finally
    Ini.Free;
  end;
  Result := MemUnit <> '';
end;

function TAutoImport.LoadUnitListToImport: TStringPositionList;
var
  ClassesList: TStringPositionList;
  ClassItem: TStringPosition;
  UnitItem: string;
  ItemReturn: TStringPosition;
  Ini: TIniFile;
begin
  Result := TStringPositionList.Create;
  Result.Duplicates := dupIgnore;

  Ini := nil;
  ClassesList := LoadClassesToImport;
  try
    Ini := OpenIni;
    for ClassItem in ClassesList do
    begin
      UnitItem := Ini.ReadString(SECTION, ClassItem.Value, '');
      if UnitItem <> '' then
      begin
        ItemReturn.Value := UnitItem;
        ItemReturn.Line := ClassItem.Line;
        Result.Add(ItemReturn);
      end;
    end;
  finally
    Ini.Free;
    ClassesList.Free;
  end;
end;

procedure TAutoImport.Load;
begin
  LoadIniFile;
end;

procedure TAutoImport.LoadIniFile;
var
  DirPath: string;
begin
  Logger.Debug('TAutoImport.LoadIniFile: %s', [FIniFilePath]);
  DirPath := ExtractFilePath(FIniFilePath);
  ForceDirectories(DirPath);
end;

function TAutoImport.LoadClassesToImport: TStringPositionList;
{$IFDEF FPC}
begin
  // Auto-import from IDE errors is not available on Lazarus yet.
  Result := TStringPositionList.Create;
end;
{$ELSE}
var
  Errors: TOTAErrors;
  ErrorItem: TOTAError;
  Item: TStringPosition;

  function GetUndeclaredIdentifier(Text: string): string;
  const
    ERROR_CODE = 'Undeclared identifier';
  begin
    Result := '';
    if Pos(ERROR_CODE, Text) = 0 then
      Exit;

    Fetch(Text, #39);
    Result := Fetch(Text, #39);
  end;
begin
  Result := TStringPositionList.Create;
  try
    Errors := GetErrorListFromActiveModule;
    if Errors = nil then
      Exit;

    for ErrorItem in Errors do
    begin
      Item.Value := UpperCase(GetUndeclaredIdentifier(ErrorItem.Text));
      if Item.Value = '' then
        Continue;

      Item.Line := ErrorItem.Start.Line;
      Result.Add(Item);
    end;
  except
    on E: Exception do
      Logger.Error('TAutoImport.LoadClassesToImport: %s', [E.Message]);
  end;
end;
{$ENDIF}

procedure TAutoImport.SetMemorizedUnit(NameClass, MemUnit: string);
var
  Ini: TIniFile;
begin
  NameClass := UpperCase(NameClass);
  Ini := OpenIni;
  try
    Ini.WriteString(SECTION, NameClass, MemUnit);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

end.
