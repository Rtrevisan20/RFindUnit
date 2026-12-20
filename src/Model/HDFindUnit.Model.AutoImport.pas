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
{$IFDEF FPC}
  IDEMsgIntf,
  IDEExternToolIntf,
  SrcEditorIntf,
  FileUtil,
  LazFileUtils,
{$ELSE}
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

// Text between the first pair of Quote chars, if it is an identifier.
function ExtractQuotedIdentifier(const Text: string; Quote: Char): string;
var
  P1: Integer;
  P2: Integer;
begin
  Result := '';
  P1 := Pos(Quote, Text);
  if P1 = 0 then
    Exit;
  P2 := Pos(Quote, Copy(Text, P1 + 1, MaxInt));
  if P2 = 0 then
    Exit;
  Result := Trim(Copy(Text, P1 + 1, P2 - 1));
  if not IsQualifiedIdentifier(Result) then
    Result := '';
end;

function TAutoImport.LoadClassesToImport: TStringPositionList;
{$IFDEF FPC}
const
  // FPC message 5000: Identifier not found "$1". The id does not depend on
  // the language of the messages.
  FPC_MSG_IDENTIFIER_NOT_FOUND = 5000;
var
  ActiveFile: string;
  View: TExtToolView;
  MsgLine: TMessageLine;
  I: Integer;
  J: Integer;
  Item: TStringPosition;
begin
  Result := TStringPositionList.Create;
  try
    if (IDEMessagesWindow = nil) or (SourceEditorManagerIntf = nil)
      or (SourceEditorManagerIntf.ActiveEditor = nil) then
      Exit;
    ActiveFile := SourceEditorManagerIntf.ActiveEditor.FileName;

    for I := 0 to IDEMessagesWindow.ViewCount - 1 do
    begin
      View := IDEMessagesWindow.Views[I];
      if (View = nil) or (View.Lines = nil) then
        Continue;
      for J := 0 to View.Lines.Count - 1 do
      begin
        MsgLine := View.Lines[J];
        if (MsgLine.MsgID <> FPC_MSG_IDENTIFIER_NOT_FOUND)
          and not ((MsgLine.MsgID = 0) and (Pos('Identifier not found', MsgLine.Msg) > 0)) then
          Continue;
        if CompareFileNames(ExpandFileName(MsgLine.Filename), ExpandFileName(ActiveFile)) <> 0 then
          Continue;

        Item.Value := UpperCase(ExtractQuotedIdentifier(MsgLine.Msg, '"'));
        if Item.Value = '' then
          Continue;
        Item.Line := MsgLine.Line;
        Result.Add(Item);
      end;
    end;
  except
    on E: Exception do
      Logger.Error('TAutoImport.LoadClassesToImport: %s', [E.Message]);
  end;
end;
{$ELSE}
var
  Errors: TOTAErrors;
  ErrorItem: TOTAError;
  Item: TStringPosition;
begin
  Result := TStringPositionList.Create;
  try
    Errors := GetErrorListFromActiveModule;
    if Errors = nil then
      Exit;

    // The error text is translated by the IDE language (the old check for
    // "Undeclared identifier" failed on localized IDEs). Any error naming an
    // identifier between quotes is a candidate: LoadUnitListToImport only
    // imports identifiers the user already resolved once (memorized), so an
    // unrelated error never adds a unit.
    for ErrorItem in Errors do
    begin
      Item.Value := UpperCase(ExtractQuotedIdentifier(ErrorItem.Text, #39));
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
