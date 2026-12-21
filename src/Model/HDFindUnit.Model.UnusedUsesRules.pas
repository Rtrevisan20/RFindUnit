unit HDFindUnit.Model.UnusedUsesRules;

// Rules of the Unused Uses analysis that do not depend on the processor
// state: masking comments/strings in a code line, words that are never
// types, units the form designer injects and whether a unit not indexed
// still exists in the Delphi installation (.dcu or source).

interface

uses
  Classes;

type
  TCodeScanState = (csCode, csBraceComment, csParenComment);

// Returns the line without comments and string literals. State carries
// block comments across lines.
function CleanPascalCodeLine(const Line: string; var State: TCodeScanState): string;
// Common method/property names (Create, Free, Text...): never a type.
function IsCommonNonTypeWord(const Word: string): Boolean;
// Units managed by the form designer (FMX., FIREDAC., DATA.DB...).
function IsFormInfraUnit(const UpperUnitName: string): Boolean;
// True when a unit that is not indexed has a .dcu in $(BDS)\lib or a .pas
// in $(BDS)\source (also True on Lazarus, where there is no .dcp). False
// means the unit ships only inside an IDE .dcp (DockForm, DeskUtil).
function UnitExistsInIDE(const UnitName: string): Boolean;
// Reads a .dfm/.fmx (text or binary) and adds to Names the first identifier
// of every value that points to another object: "StyleBook = ViewMain.Style"
// adds ViewMain, "DataSet = DM.Query" adds DM. Those links to other forms are
// the only use of the unit in many forms, and they are not in the .pas.
procedure ExtractFormReferences(const FormFile: string; Names: TStrings);

implementation

uses
{$IFDEF FPC}
  SyncObjs,
{$ELSE}
  System.IOUtils,
  System.SyncObjs,
{$ENDIF}
  Generics.Collections,
  Log4Pascal,
  StrUtils,
  SysUtils;

var
  GExistsCache: TDictionary<string, Boolean>;
  GIdesourcePasNames: TDictionary<string, Boolean>;
  GIdesourceScanDone: Boolean;
  GExistsCacheLock: {$IFDEF FPC}SyncObjs.{$ENDIF}TCriticalSection;


const
  CommonNonTypeWords: array[0..81] of string = (
    'CREATE', 'DESTROY', 'FREE', 'GET', 'SET', 'ADD', 'REMOVE', 'CLEAR',
    'ASSIGN', 'COPY', 'MOVE', 'SETLENGTH',
    'OPEN', 'CLOSE', 'SHOW', 'SHOWMODAL', 'HIDE', 'EXECUTE', 'UPDATE',
    'INSERT', 'DELETE', 'READ', 'WRITE', 'SEEK', 'LOAD', 'SAVE', 'REFRESH',
    'START', 'STOP', 'PAUSE', 'RESUME', 'INIT', 'REGISTER', 'DRAW', 'PAINT',
    'CLICK', 'SETFOCUS', 'BRINGTOFRONT', 'SENDTOBACK', 'INVALIDATE', 'REPAINT',
    'CLASSNAME', 'TOSTRING', 'EQUALS', 'GETHASHCODE', 'GETTYPE', 'INHERITED',
    'CAPTION', 'TEXT', 'WIDTH', 'HEIGHT', 'TOP', 'LEFT', 'COLOR', 'FONT',
    'PARENT', 'OWNER', 'NAME', 'ENABLED', 'VISIBLE', 'READONLY', 'CHECKED',
    'ITEMS', 'COUNT', 'POSITION', 'SIZE', 'VALUE', 'TAG', 'HINT', 'ALIGN',
    'ALIGNMENT', 'ANCHORS', 'AUTOSIZE', 'TITLE', 'DATA', 'KEY', 'INDEX',
    'NEXT', 'PREVIOUS', 'FIRST', 'LAST', 'FIND'
  );

  // Namespaces of units managed by the IDE form designer. Forms (.dfm/.fmx)
  // stream their controls and live bindings at runtime; the units that
  // provide the streamed property types (e.g. Data.DB T*Field), the
  // presentation layer, the LiveBindings engine and the FireDAC runtime are
  // injected and re-added by the IDE whenever the form is saved. They are
  // rarely referenced by type in the .pas, so they must be protected for
  // form units. All entries are uppercase to match the FUses keys.
  // (Vcl.* and Winapi.* are not here: the VCL/RTL sources are indexed, so
  // their real use is checked like any other unit.)
  FormInfraPrefixes: array[0..10] of string = (
    'FMX.',
    'FIREDAC.',
    'DATA.BIND.',
    'SYSTEM.BINDINGS.',
    'SYSTEM.RTTI',
    'SYSTEM.SKIA',
    'SYSTEM.UITYPES',
    'SYSTEM.ACTIONS',
    'SYSTEM.IMAGELIST',
    'DATA.DB',
    'DATA.WIN.'
  );

function IsCommonNonTypeWord(const Word: string): Boolean;
var
  I: Integer;
  UpperWord: string;
begin
  Result := False;
  UpperWord := UpperCase(Word);
  for I := Low(CommonNonTypeWords) to High(CommonNonTypeWords) do
    if CommonNonTypeWords[I] = UpperWord then
      Exit(True);
end;

function IsFormInfraUnit(const UpperUnitName: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := Low(FormInfraPrefixes) to High(FormInfraPrefixes) do
    if AnsiStartsStr(FormInfraPrefixes[I], UpperUnitName) then
      Exit(True);
end;

function CleanPascalCodeLine(const Line: string; var State: TCodeScanState): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Line) do
  begin
    case State of
      csBraceComment:
        if Line[I] = '}' then
          State := csCode;

      csParenComment:
        if (Line[I] = '*') and (I < Length(Line)) and (Line[I + 1] = ')') then
        begin
          State := csCode;
          Inc(I);
        end;

      csCode:
        begin
          if Line[I] = '''' then
          begin
            repeat
              Inc(I);
              if I > Length(Line) then
                Break;
              if Line[I] = '''' then
              begin
                if (I < Length(Line)) and (Line[I + 1] = '''') then
                  Inc(I)
                else
                  Break;
              end;
            until False;
          end
          else if Line[I] = '{' then
            State := csBraceComment
          else if (Line[I] = '(') and (I < Length(Line)) and (Line[I + 1] = '*') then
          begin
            State := csParenComment;
            Inc(I);
          end
          else if (Line[I] = '/') and (I < Length(Line)) and (Line[I + 1] = '/') then
            Exit
          else
            Result := Result + Line[I];
        end;
    end;
    Inc(I);
  end;
end;

function UnitExistsInIDE(const UnitName: string): Boolean;
var
  UpperName: string;
  BDSDir: string;
  DcuDir: string;
{$IFNDEF FPC}
  SourceFile: string;
{$ENDIF}
begin
  UpperName := UpperCase(UnitName);

  GExistsCacheLock.Acquire;
  try
    if GExistsCache.TryGetValue(UpperName, Result) then
      Exit;
  finally
    GExistsCacheLock.Release;
  end;

  Result := False;
  BDSDir := SysUtils.GetEnvironmentVariable('BDS');
  if BDSDir = '' then
    // No Delphi IDE (Lazarus): there is no .dcp, the unit is just not
    // indexed.
    Result := True
  else
  begin
    for DcuDir in [BDSDir + '\lib\win32\release', BDSDir + '\lib\win32\debug'] do
      if FileExists(DcuDir + '\' + UpperName + '.dcu') then
      begin
        Result := True;
        Break;
      end;

    if (not Result) and DirectoryExists(BDSDir + '\source') then
    begin
      GExistsCacheLock.Acquire;
      try
        if not GIdesourceScanDone then
        begin
          // Scans the IDE sources once (lazy): the BDS source tree may have
          // units that are not in the indexed library.
{$IFNDEF FPC}
          for SourceFile in TDirectory.GetFiles(BDSDir + '\source', '*.pas', TSearchOption.soAllDirectories) do
            GIdesourcePasNames.AddOrSetValue(ExtractFileName(SourceFile).ToUpper, True);
          Logger.Debug('UnitExistsInIDE: IDE source scanned, %d files', [GIdesourcePasNames.Count]);
{$ENDIF}
          GIdesourceScanDone := True;
        end;
        Result := GIdesourcePasNames.ContainsKey(UpperName + '.PAS');
      finally
        GExistsCacheLock.Release;
      end;
    end;
  end;

  GExistsCacheLock.Acquire;
  try
    GExistsCache.AddOrSetValue(UpperName, Result);
  finally
    GExistsCacheLock.Release;
  end;
end;

function ReadFormText(const FormFile: string): string;
const
  VA_IDENT = 7; // TValueType.vaIdent: identifiers and object references
var
  Input: TMemoryStream;
  Data: PByte;
  I, Len, K: Integer;
  Raw: AnsiString;
  Valid, HasDot: Boolean;
begin
  Result := '';
  Input := TMemoryStream.Create;
  try
    Input.LoadFromFile(FormFile);
    if Input.Size = 0 then
      Exit;
    Data := PByte(Input.Memory);
    if (Data[0] <> $FF) and not ((Input.Size >= 4) and (Data[0] = Ord('T'))
      and (Data[1] = Ord('P')) and (Data[2] = Ord('F')) and (Data[3] = Ord('0'))) then
    begin
      // Text form.
      SetString(Raw, PAnsiChar(Input.Memory), Input.Size);
      Result := string(Raw);
      Exit;
    end;

    // Binary form: the RTL converters stop at value types they do not know
    // (FPC fails on FMX forms), so the identifier values are read directly:
    // vaIdent, length byte, text. Each becomes a "Value = <ident>" line.
    I := 0;
    while I < Input.Size - 2 do
    begin
      if Data[I] = VA_IDENT then
      begin
        Len := Data[I + 1];
        if (Len > 2) and (I + 2 + Len <= Input.Size) then
        begin
          Valid := CharInSet(Char(Data[I + 2]), ['A'..'Z', 'a'..'z', '_']);
          HasDot := False;
          K := 0;
          while Valid and (K < Len) do
          begin
            if Data[I + 2 + K] = Ord('.') then
              HasDot := True
            else if not CharInSet(Char(Data[I + 2 + K]), ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
              Valid := False;
            Inc(K);
          end;
          if Valid and HasDot then
          begin
            SetString(Raw, PAnsiChar(@Data[I + 2]), Len);
            Result := Result + 'Value = ' + string(Raw) + sLineBreak;
            Inc(I, 1 + Len);
          end;
        end;
      end;
      Inc(I);
    end;
  finally
    Input.Free;
  end;
end;

procedure ExtractFormReferences(const FormFile: string; Names: TStrings);
var
  Lines: TStringList;
  Line: string;
  EqPos, I, Start: Integer;
  Ident: string;
begin
  if not FileExists(FormFile) then
    Exit;
  Lines := TStringList.Create;
  try
    try
      Lines.Text := ReadFormText(FormFile);
    except
      on E: Exception do
      begin
        Logger.Error('ExtractFormReferences(%s): %s', [FormFile, E.Message]);
        Exit;
      end;
    end;
    for Line in Lines do
    begin
      // "  Name = Value": only values that start with an identifier followed
      // by a dot (strings, numbers, sets and plain enum values are skipped).
      EqPos := Pos(' = ', Line);
      if EqPos = 0 then
        Continue;
      I := EqPos + 3;
      if (I > Length(Line)) or not CharInSet(Line[I], ['A'..'Z', 'a'..'z', '_']) then
        Continue;
      Start := I;
      while (I <= Length(Line)) and CharInSet(Line[I], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
        Inc(I);
      if (I > Length(Line)) or (Line[I] <> '.') then
        Continue;
      Ident := Copy(Line, Start, I - Start);
      if Names.IndexOf(Ident) < 0 then
        Names.Add(Ident);
    end;
  finally
    Lines.Free;
  end;
end;

initialization
  GExistsCacheLock := {$IFDEF FPC}SyncObjs.{$ENDIF}TCriticalSection.Create;
  GExistsCache := TDictionary<string, Boolean>.Create;
  GIdesourcePasNames := TDictionary<string, Boolean>.Create;
  GIdesourceScanDone := False;

finalization
  GExistsCache.Free;
  GIdesourcePasNames.Free;
  GExistsCacheLock.Free;

end.
