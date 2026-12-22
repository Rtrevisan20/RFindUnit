unit TestHDFindUnit;

// RFindUnit unit tests. The same source runs on Delphi (DUnit) and on FPC
// (fpcunit): run-tests-delphi.cmd / run-tests-fpc.cmd.

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}

interface

uses
{$IFDEF FPC}
  fpcunit,
  testregistry,
{$ELSE}
  TestFramework,
{$ENDIF}
  Classes,
  SysUtils;

type
  // Asserts with the same names on both frameworks.
  TRFUTestCase = class(TTestCase)
  protected
    procedure Ok(Condition: Boolean; const Msg: string);
    procedure Eq(const Expected, Actual: string; const Msg: string); overload;
    procedure Eq(Expected, Actual: Integer; const Msg: string); overload;
    function DataDir: string;
    function ListHas(List: TStrings; const Text: string): Boolean;
  end;

  TTestUtils = class(TRFUTestCase)
  published
    procedure UnitFromSearchSelectionClass;
    procedure UnitFromSearchSelectionFunction;
    procedure UnitFromSearchSelectionEnumItem;
    procedure MaskPascalLineHidesCommentsAndStrings;
    procedure MaskPascalLineKeepsBlockCommentState;
  end;

  TTestPasParser = class(TRFUTestCase)
  published
    procedure ParsesEveryDeclarationKind;
    procedure ParsesHelperMethods;
    procedure ResolvesIncludeInTheFileFolder;
  end;

  TTestSearch = class(TRFUTestCase)
  published
    procedure GetMatchFindsFunction;
    procedure GetMatchWithTwoWords;
    procedure ImportanceCalculatorPrefersExactName;
    procedure MaxSearchResultsIsClamped;
  end;

  TTestIndexCache = class(TRFUTestCase)
  published
    procedure SaveAndLoadKeepsTheIndex;
    procedure CorruptFileIsIgnored;
  end;

  TTestTranslation = class(TRFUTestCase)
  published
    procedure TextsAndTemplates;
  end;

  TTestUsesRules = class(TRFUTestCase)
  published
    procedure CleanLineRemovesCommentsAndStrings;
    procedure CleanLineKeepsBlockCommentAcrossLines;
    procedure FormInfraAndNonTypeWords;
    procedure UsesLevels;
    procedure FormatSortedByLevelWithBreaks;
    procedure FormatOnOneLineWrapsAtLimit;
    procedure FormReferencesTextAndBinary;
  end;

implementation

uses
  HDFindUnit.Utils,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.PasParser,
  HDFindUnit.Model.FileCache,
  HDFindUnit.Model.SearchString,
  HDFindUnit.Model.Settings,
  HDFindUnit.Model.IncluderHandlerInc,
  HDFindUnit.Model.Translation,
  HDFindUnit.Model.UnusedUsesRules,
  HDFindUnit.Model.UsesFormatter,
  HDFindUnit.Model.ResultsImportanceCalculator;

function ParseSample: TPasFile;
var
  Parser: TPasFileParser;
  Includer: TIncludeHandlerInc;
  Dir: string;
begin
  Dir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'data' + PathDelim;
  if not DirectoryExists(Dir) then
    Dir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + '..' + PathDelim + 'data' + PathDelim;
  Includer := TIncludeHandlerInc.Create('');
  Includer.Process;
  Parser := TPasFileParser.Create(Dir + 'RFUSample.pas');
  try
    Parser.SetIncluder(Includer);
    Result := Parser.Process;
  finally
    Parser.Free;
  end;
end;

{ TRFUTestCase }

procedure TRFUTestCase.Ok(Condition: Boolean; const Msg: string);
begin
{$IFDEF FPC}
  AssertTrue(Msg, Condition);
{$ELSE}
  Check(Condition, Msg);
{$ENDIF}
end;

procedure TRFUTestCase.Eq(const Expected, Actual: string; const Msg: string);
begin
{$IFDEF FPC}
  AssertEquals(Msg, Expected, Actual);
{$ELSE}
  CheckEquals(Expected, Actual, Msg);
{$ENDIF}
end;

procedure TRFUTestCase.Eq(Expected, Actual: Integer; const Msg: string);
begin
{$IFDEF FPC}
  AssertEquals(Msg, Expected, Actual);
{$ELSE}
  CheckEquals(Expected, Actual, Msg);
{$ENDIF}
end;

function TRFUTestCase.DataDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'data' + PathDelim;
end;

function TRFUTestCase.ListHas(List: TStrings; const Text: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if List = nil then
    Exit;
  for I := 0 to List.Count - 1 do
    if Pos(UpperCase(Text), UpperCase(List[I])) > 0 then
      Exit(True);
end;

{ TTestUtils }

procedure TTestUtils.UnitFromSearchSelectionClass;
var
  UnitName, ClassName: string;
begin
  GetUnitFromSearchSelection('System.Classes.TStringList.* - Class', UnitName, ClassName);
  Eq('System.Classes', UnitName, 'unit');
  Eq('TStringList', ClassName, 'class');
end;

procedure TTestUtils.UnitFromSearchSelectionFunction;
var
  UnitName, ClassName: string;
begin
  GetUnitFromSearchSelection('System.DateUtils.IncMinute - Function', UnitName, ClassName);
  Eq('System.DateUtils', UnitName, 'unit');
  Eq('IncMinute', ClassName, 'element');
end;

procedure TTestUtils.UnitFromSearchSelectionEnumItem;
var
  UnitName, ClassName: string;
begin
  GetUnitFromSearchSelection('System.UITypes.TColor.clRed - Enum item', UnitName, ClassName);
  Eq('System.UITypes', UnitName, 'unit');
  Eq('TColor', ClassName, 'enum type');
end;

procedure TTestUtils.MaskPascalLineHidesCommentsAndStrings;
var
  State: Integer;
  Masked: string;
const
  Line = 'uses A, {B,} C; // D';
begin
  State := 0;
  Masked := MaskPascalLine(Line, State);
  Eq(Length(Line), Length(Masked), 'same length (positions kept)');
  Ok(Pos('B', Masked) = 0, 'block comment masked');
  Ok(Pos('D', Masked) = 0, 'line comment masked');
  Ok(Pos('C', Masked) > 0, 'code kept');
  Eq(0, State, 'no open comment');

  State := 0;
  Masked := MaskPascalLine('X := ''SysUtils'';', State);
  Ok(Pos('SysUtils', Masked) = 0, 'string masked');
end;

procedure TTestUtils.MaskPascalLineKeepsBlockCommentState;
var
  State: Integer;
  Masked: string;
begin
  State := 0;
  MaskPascalLine('A, { start', State);
  Ok(State <> 0, 'comment still open');
  Masked := MaskPascalLine('Hidden } B;', State);
  Ok(Pos('Hidden', Masked) = 0, 'continuation masked');
  Ok(Pos('B', Masked) > 0, 'code after the comment kept');
  Eq(0, State, 'comment closed');
end;

{ TTestPasParser }

procedure TTestPasParser.ParsesEveryDeclarationKind;
var
  Item: TPasFile;
begin
  Item := ParseSample;
  try
    Ok(Item <> nil, 'parsed');
    Eq('RFUSample', Item.OriginUnitName, 'unit name');
    Ok(ListHas(Item.Classes, 'TRFUWorker'), 'class');
    Ok(ListHas(Item.Functions, 'RFUSum'), 'function');
    Ok(ListHas(Item.Procedures, 'RFUReset'), 'procedure');
    Ok(ListHas(Item.Constants, 'RFU_MAX'), 'const');
    Ok(ListHas(Item.Constants, 'RFU_MSG'), 'resourcestring (issue #80)');
    Ok(ListHas(Item.Variables, 'RFUGlobal'), 'var');
    Ok(ListHas(Item.Enumerators, 'rcGreen'), 'enum item');
    Ok(ListHas(Item.Interfaces, 'IRFUService'), 'interface');
    Ok(ListHas(Item.Records, 'TRFUPoint'), 'record');
    Ok(ListHas(Item.ClassFunctions, 'Build'), 'class function');
  finally
    Item.Free;
  end;
end;

procedure TTestPasParser.ParsesHelperMethods;
var
  Item: TPasFile;
begin
  Item := ParseSample;
  try
    Ok(ListHas(Item.ClassFunctions, 'JoinAll'), 'class helper instance method (Session 11)');
  finally
    Item.Free;
  end;
end;

procedure TTestPasParser.ResolvesIncludeInTheFileFolder;
var
  Item: TPasFile;
begin
  Item := ParseSample;
  try
    Ok(ListHas(Item.Functions, 'RFUFromInclude'), 'function declared in {$I rfusample.inc}');
  finally
    Item.Free;
  end;
end;

{ TTestSearch }

function SearchFor(const Text: string): TStringList;
var
  Units: TUnits;
  Search: TSearchString;
  Item: TPasFile;
begin
  Units := TUnits.Create;
  try
    Item := ParseSample;
    Units.Add(Item.FilePath, Item);
    Search := TSearchString.Create(Units);
    try
      Result := Search.GetMatch(Text);
    finally
      Search.Free;
    end;
  finally
    Units.Free;
  end;
end;

procedure TTestSearch.GetMatchFindsFunction;
var
  Found: TStringList;
begin
  Found := SearchFor('RFUSum');
  try
    Ok(ListHas(Found, 'RFUSample.RFUSum'), 'RFUSample.RFUSum found: ' + Found.Text);
  finally
    Found.Free;
  end;
end;

procedure TTestSearch.GetMatchWithTwoWords;
var
  Found: TStringList;
begin
  Found := SearchFor('worker build');
  try
    Ok(ListHas(Found, 'Build'), 'two words narrow to Build: ' + Found.Text);
    Ok(not ListHas(Found, 'RFUSum'), 'unrelated item filtered out');
  finally
    Found.Free;
  end;
end;

procedure TTestSearch.ImportanceCalculatorPrefersExactName;
var
  Results: TStringList;
  Calc: TResultImportanceCalculator;
begin
  Results := TStringList.Create;
  Calc := TResultImportanceCalculator.Create;
  try
    Results.Add('Vcl.Forms.TFormBorderStyle - Enum');
    Results.Add('Vcl.Forms.TForm.* - Class');
    Results.Add('Vcl.Forms.TFormStyle - Enum');
    Calc.Config(Results, 'TForm');
    Calc.Process;
    Eq(1, Calc.MostRelevantIdx, 'exact element name wins');

    // Partial name: the unit name length must not decide the tie.
    Results.Clear;
    Results.Add('Data.DB.TStringField.* - Class');
    Results.Add('System.Classes.TStrings.* - Class');
    Results.Add('System.Classes.TStringList.* - Class');
    Calc.Config(Results, 'TStrin');
    Calc.Process;
    Eq(1, Calc.MostRelevantIdx, 'shortest element name wins');
  finally
    Calc.Free;
    Results.Free;
  end;
end;

procedure TTestSearch.MaxSearchResultsIsClamped;
begin
  GlobalSettings.MaxResults := 0;
  Eq(MAX_RETURN_ITEMS, MaxSearchResults, 'default');
  GlobalSettings.MaxResults := 5;
  Eq(20, MaxSearchResults, 'minimum');
  GlobalSettings.MaxResults := 99999;
  Eq(5000, MaxSearchResults, 'maximum');
  GlobalSettings.MaxResults := 300;
  Eq(300, MaxSearchResults, 'value in range');
end;

{ TTestIndexCache }

procedure TTestIndexCache.SaveAndLoadKeepsTheIndex;
var
  Units, Loaded: TUnits;
  Item, Back: TPasFile;
  ListType: TListType;
  FileName: string;
begin
  FileName := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) + 'rfu_index_test.cache';
  Item := ParseSample;
  Ok(Item <> nil, 'sample parsed');
  Item.FilePath := 'C:\Fake\RFUSample.pas';
  Item.LastModification := EncodeDate(2026, 12, 21) + 0.5;
  Units := TUnits.Create;
  try
    Units.Add(Item.FilePath, Item);
    Units.SaveToFile(FileName);
  finally
    Units.Free;
  end;

  Item := ParseSample;
  Loaded := TUnits.LoadFromFile(FileName);
  try
    Ok(Loaded <> nil, 'cache loaded');
    Eq(1, Loaded.Count, 'unit count');
    Ok(Loaded.TryGetValue('C:\Fake\RFUSample.pas', Back), 'found by path');
    Eq(Item.OriginUnitName, Back.OriginUnitName, 'unit name');
    Ok(Abs(Back.LastModification - (EncodeDate(2026, 12, 21) + 0.5)) < 1e-9, 'date kept');
    for ListType := Low(TListType) to High(TListType) do
      Eq(Item.GetListFromType(ListType).Text, Back.GetListFromType(ListType).Text,
        'list ' + IntToStr(Ord(ListType)));
    Ok(Loaded.FileExists('RFUSample.pas'), 'unit name index rebuilt');
  finally
    Loaded.Free;
    Item.Free;
    DeleteFile(FileName);
  end;
end;

procedure TTestIndexCache.CorruptFileIsIgnored;
var
  FileName: string;
  List: TStringList;
  Loaded: TUnits;
begin
  FileName := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) + 'rfu_index_bad.cache';
  List := TStringList.Create;
  try
    List.Text := 'not a cache';
    List.SaveToFile(FileName);
  finally
    List.Free;
  end;
  Loaded := TUnits.LoadFromFile(FileName);
  try
    Ok(Loaded = nil, 'corrupt cache returns nil');
    Ok(TUnits.LoadFromFile(FileName + '.missing') = nil, 'missing file returns nil');
  finally
    Loaded.Free;
    DeleteFile(FileName);
  end;
end;

{ TTestTranslation }

procedure TTestTranslation.TextsAndTemplates;
begin
  Eq('English', CreateTranslation(1).GetName, 'EN name');
  Eq('Unit X added to interface uses.', CreateTranslation(1).GetUnitAddedToInterface('X'), 'EN template %s');
  Eq('3/10 Processing...', CreateTranslation(1).GetStatusProcessing(3, 10), 'EN template %d');
  Eq('2 unit(s) removed from the uses clause.', CreateTranslation(1).GetRemoveUnusedDone(2), 'EN count');
  Ok(Pos('100%', CreateTranslation(0).GetUnusedUsesError('100%')) > 0, 'argument with % is kept');
  Ok(CreateTranslation(0).GetName <> CreateTranslation(1).GetName, 'PT and EN differ');
  Ok(CreateTranslation(5).GetName = CreateTranslation(0).GetName, 'unknown index falls back to PT-BR');
end;

{ TTestUsesRules }

procedure TTestUsesRules.CleanLineRemovesCommentsAndStrings;
var
  State: TCodeScanState;
begin
  State := csCode;
  Eq('X := ;  ', CleanPascalCodeLine('X := ''TFoo'';  // TBar', State), 'string and // removed');
  Eq('A   B', CleanPascalCodeLine('A {TX} (*TY*) B', State), 'block comments removed');
  Ok(State = csCode, 'state back to code');
end;

procedure TTestUsesRules.CleanLineKeepsBlockCommentAcrossLines;
var
  State: TCodeScanState;
begin
  State := csCode;
  Eq('A ', CleanPascalCodeLine('A { start', State), 'opens brace comment');
  Ok(State = csBraceComment, 'inside comment');
  Eq('', CleanPascalCodeLine('TInsideComment', State), 'whole line is comment');
  Eq(' B', CleanPascalCodeLine('end } B', State), 'comment closed');
end;

procedure TTestUsesRules.FormInfraAndNonTypeWords;
begin
  Ok(IsFormInfraUnit('FMX.STDCTRLS'), 'FMX is form infra');
  Ok(IsFormInfraUnit('DATA.DB'), 'Data.DB is form infra');
  Ok(not IsFormInfraUnit('SYSTEM.SYSUTILS'), 'SysUtils is not');
  Ok(IsCommonNonTypeWord('create'), 'Create is not a type');
  Ok(not IsCommonNonTypeWord('TStringList'), 'TStringList may be a type');
end;

procedure TTestUsesRules.UsesLevels;
begin
  Eq(0, GetUsesLevel('System.SysUtils'), 'RTL');
  Eq(0, GetUsesLevel('Classes'), 'RTL short name');
  Eq(1, GetUsesLevel('Vcl.Forms'), 'VCL');
  Eq(1, GetUsesLevel('Forms'), 'LCL');
  Eq(2, GetUsesLevel('FMX.Types'), 'FMX');
  Eq(3, GetUsesLevel('Horse.Core'), 'third-party');
  Eq(4, GetUsesLevel('uMain'), 'project');
end;

procedure TTestUsesRules.FormatSortedByLevelWithBreaks;
var
  List: TStringList;
begin
  GlobalSettings.SortUsesAfterAdding := True;
  GlobalSettings.SortUsesByLevel := True;
  GlobalSettings.GroupNonNamespaceUnits := False;
  GlobalSettings.BreakLine := True;
  GlobalSettings.BreakLineForNonDomainUses := True;
  GlobalSettings.BlankLineBtwNamespaces := False;
  List := TStringList.Create;
  try
    List.CommaText := 'uMain,Vcl.Forms,System.SysUtils';
    Eq('  System.SysUtils,'#13#10'  Vcl.Forms,'#13#10'  uMain;', FormatUsesItems(List), 'one per line, by level');
    List.Clear;
    Eq('', FormatUsesItems(List), 'empty list');
  finally
    List.Free;
  end;
end;

procedure TTestUsesRules.FormatOnOneLineWrapsAtLimit;
var
  List: TStringList;
begin
  GlobalSettings.SortUsesAfterAdding := True;
  GlobalSettings.SortUsesByLevel := False;
  GlobalSettings.GroupNonNamespaceUnits := False;
  GlobalSettings.BreakLine := False;
  GlobalSettings.BreakLineForNonDomainUses := False;
  GlobalSettings.BreakUsesLineAt := 20;
  List := TStringList.Create;
  try
    List.CommaText := 'Windows,Classes,SysUtils';
    Eq('  Classes, SysUtils,'#13#10'  Windows;', FormatUsesItems(List), 'alphabetical, wrapped at 20');
  finally
    List.Free;
  end;
end;

procedure TTestUsesRules.FormReferencesTextAndBinary;
const
  FORM_TEXT =
    'object ViewSenha: TViewSenha'#13#10 +
    '  Caption = ''Mudar.Senha'''#13#10 +
    '  StyleBook = ViewMain.Style'#13#10 +
    '  Align = Client'#13#10 +
    '  object Grid: TGrid'#13#10 +
    '    DataSource = DM.Source'#13#10 +
    '    Font.Style = [fsBold]'#13#10 +
    '  end'#13#10 +
    'end'#13#10;
var
  Dir, TextFile, BinFile: string;
  Src, Bin: TMemoryStream;
  Names: TStringList;
  Text: {$IFDEF FPC}string{$ELSE}AnsiString{$ENDIF};
begin
  Dir := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP'));
  TextFile := Dir + 'rfu_form_text.fmx';
  BinFile := Dir + 'rfu_form_bin.fmx';
  Text := FORM_TEXT;
  Src := TMemoryStream.Create;
  Bin := TMemoryStream.Create;
  Names := TStringList.Create;
  try
    Src.WriteBuffer(Text[1], Length(Text));
    Src.SaveToFile(TextFile);
    Src.Position := 0;
    ObjectTextToResource(Src, Bin);
    Bin.SaveToFile(BinFile);

    ExtractFormReferences(TextFile, Names);
    Eq('ViewMain,DM', Names.CommaText, 'text form');
    Names.Clear;
    ExtractFormReferences(BinFile, Names);
    Eq('ViewMain,DM', Names.CommaText, 'binary form');
    Names.Clear;
    ExtractFormReferences(Dir + 'rfu_missing.fmx', Names);
    Eq(0, Names.Count, 'missing file');
  finally
    Names.Free;
    Bin.Free;
    Src.Free;
    DeleteFile(TextFile);
    DeleteFile(BinFile);
  end;
end;

initialization
{$IFDEF FPC}
  RegisterTest(TTestUtils);
  RegisterTest(TTestPasParser);
  RegisterTest(TTestSearch);
  RegisterTest(TTestIndexCache);
  RegisterTest(TTestTranslation);
  RegisterTest(TTestUsesRules);
{$ELSE}
  RegisterTest(TTestUtils.Suite);
  RegisterTest(TTestPasParser.Suite);
  RegisterTest(TTestSearch.Suite);
  RegisterTest(TTestIndexCache.Suite);
  RegisterTest(TTestTranslation.Suite);
  RegisterTest(TTestUsesRules.Suite);
{$ENDIF}

end.
