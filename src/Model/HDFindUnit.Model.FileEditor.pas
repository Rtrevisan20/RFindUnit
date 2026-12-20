unit HDFindUnit.Model.FileEditor;

interface

uses
{$IFNDEF FPC}
  ToolsAPI,
{$ENDIF}
  HDFindUnit.Model.Header,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.Settings,
  HDFindUnit.Model.Translation,
  HDFindUnit.Utils,
  HDFindUnit.Model.Interf.Translation,
  Classes,
  StrUtils,
  SysUtils;

type
  TCharPosition = record
    StartLine: Integer;
    StartPos: Integer;
    EndLine: Integer;
    EndPos: Integer;
  end;

  TFileRegion = class(TObject)
  strict private
    FSource: IOTASourceEditor;
    FUsesNormalized: TStringList;
    FUses: TStringList;
    FUsesPosition: TCharPosition;
    FRegionPosition: TCharPosition;
    FFullFileText: TStringList;
    FMaskedText: TStringList;
    // Where RemoveAllSection removed the old uses block (-1 = none) and
    // whether a blank line before it was removed too. Used to put the
    // rewritten block back exactly in place.
    FInsertLine: Integer;
    FBlankBefore: Boolean;

    procedure ResetUsesPosition;
    procedure DeleteInformationFrom(FromLine, ToLine: integer{; var Writer: IOTAEditWriter});
    procedure WriteInformationAtPostion(Line, Position: Integer; const Information: string{; var Writer: IOTAEditWriter});
    function AddUsesInternal(UseUnit: string{; var Writer: IOTAEditWriter}): Boolean; overload;
    function AddUsesInternal(UseUnit: TStringList{; var Writer: IOTAEditWriter}): Boolean; overload;
    function FindCommentedUses(const UnitName: string; out LineIndex: Integer; out NewLine: string): Boolean;
    function CanRewriteSection: Boolean;
  public
    constructor Create(SourceEditor: IOTASourceEditor);
    destructor Destroy; override;
    function HaveUses: Boolean;
    function IsUsesBroken: Boolean;
    function IsRegionValid: Boolean;
    property RegionPosition: TCharPosition read FRegionPosition write FRegionPosition;
    property UsesPosition: TCharPosition read FUsesPosition write FUsesPosition;
    procedure SetUsesPosition(NewUsesPosition: TCharPosition);
    procedure GetUsesFromText(FullFileText, MaskedText: TStringList);
    function UsesExists(UseUnit: string): Boolean;
    procedure RemoveUses(UseUnit: string{; var Writer: IOTAEditWriter});
    procedure RemoveAllSection({; var Writer: IOTAEditWriter});
    function AddUses(UseUnit: string{; var Writer: IOTAEditWriter}): Boolean;
    procedure OrganizeUses(var Writer: IOTAEditWriter);
    function GetUsesList: TStringList;
    function AreThereUnparsableCharsInSection: Boolean;
  end;

  TSourceFileEditor = class(TObject)
  private
    FSource: IOTASourceEditor;
    FFileContent: TStringList;
    FMaskedContent: TStringList;
    FInterfaceRegion: TFileRegion;
    FImplementationRegion: TFileRegion;

    procedure ParseInformations;
    function GetInformationsFor(Token: string; SearchForEnd: Boolean; StartLine, EndLine: Integer): TCharPosition;
    procedure GetInfos;

    function AddUsesToRegion(Region: TFileRegion; UseUnit: string{; var Writer: IOTAEditWriter}): Boolean;
  public
    constructor Create(SourceEditor: IOTASourceEditor);
    destructor Destroy; override;

    function Prepare: Boolean;

    function AddUsesToInterface(const UseUnit: string): Boolean;
    function AddUsesToImplementation(const UseUnit: string): Boolean;

    procedure OrganizeUsesInterface;
    procedure OrganizeUsesImplementation;

    procedure RemoveUsesFromInterface(const UseUnit: string);
    procedure RemoveUsesFromImplementation(const UseUnit: string);

    function IsLineOnImplementationSection(Line: Integer): Boolean;

    procedure AddUnit(UnitInfo: TStringPosition; DisplayMessageOnAdd: Boolean = True);
  end;

implementation

uses
  HDFindUnit.View.FormMessage;

const
  IDENT_CHARS = ['A'..'Z', 'a'..'z', '0'..'9', '_'];
  QUALIFIED_IDENT_CHARS = ['A'..'Z', 'a'..'z', '0'..'9', '_', '.'];
  BLANK_CHARS = [' ', #9, #13, #10];

function InvalidPosition: TCharPosition;
begin
  Result.StartLine := -1;
  Result.StartPos := 0;
  Result.EndLine := -1;
  Result.EndPos := 0;
end;

{ TSourceFileEditor }

procedure TSourceFileEditor.AddUnit(UnitInfo: TStringPosition; DisplayMessageOnAdd: Boolean);
var
  MessageText: string;
begin
  MessageText := '';
  if (not GlobalSettings.AlwaysUseInterfaceSection) and IsLineOnImplementationSection(UnitInfo.Line) then
  begin
    if AddUsesToImplementation(UnitInfo.Value) then
      MessageText := Translation.GetUnitAddedToImplementation(UnitInfo.Value);
  end
  else
  begin
    if AddUsesToInterface(UnitInfo.Value) then
      MessageText := Translation.GetUnitAddedToInterface(UnitInfo.Value);
  end;

  if (MessageText <> '') and DisplayMessageOnAdd then
    TfrmMessage.ShowInfoToUser(MessageText);
end;

function TSourceFileEditor.AddUsesToImplementation(const UseUnit: string): Boolean;
begin
  Prepare;
  Result := AddUsesToRegion(FImplementationRegion, UseUnit);
  // Only take the unit out of the interface when it really lives in the
  // implementation now - otherwise the unit would simply be lost.
  // The implementation comes after the interface, so the interface
  // positions are still valid after the edit above.
  if Result or FImplementationRegion.UsesExists(UseUnit) then
    FInterfaceRegion.RemoveUses(UseUnit);
end;

function TSourceFileEditor.AddUsesToInterface(const UseUnit: string): Boolean;
begin
  // Fresh positions before touching the file (the editor may have changed
  // since the last Prepare, e.g. while the search form was open).
  Prepare;
  FImplementationRegion.RemoveUses(UseUnit);
  Prepare;
  Result := AddUsesToRegion(FInterfaceRegion, UseUnit);
end;

function TSourceFileEditor.AddUsesToRegion(Region: TFileRegion; UseUnit: string{; var Writer: IOTAEditWriter} ): Boolean;
begin
  Result := Region.AddUses(UseUnit{, Writer});
end;

constructor TSourceFileEditor.Create(SourceEditor: IOTASourceEditor);
begin
  FInterfaceRegion := TFileRegion.Create(SourceEditor);
  FImplementationRegion := TFileRegion.Create(SourceEditor);
  FFileContent := TStringList.Create;
  FMaskedContent := TStringList.Create;
  FSource := SourceEditor;
end;

destructor TSourceFileEditor.Destroy;
begin
  FInterfaceRegion.Free;
  FImplementationRegion.Free;
  FFileContent.Free;
  FMaskedContent.Free;
  inherited;
end;

function TSourceFileEditor.GetInformationsFor(Token: string; SearchForEnd: Boolean; StartLine, EndLine: Integer): TCharPosition;
var
  OutPosition: Integer;
  OutLine: Integer;

  // Searches on the MASKED content (comments and strings replaced by spaces),
  // so keywords inside comments/strings are never matched. Every occurrence
  // of the line is checked (not only the first one).
  function GetPositionOfString(const SearchString: string; iStart, IEnd: Integer; out FoundLine, FoundPosition: Integer): Boolean;
  var
    I: Integer;
    Line: string;
    Position: Integer;
    Offset: Integer;
    BeforeOk: Boolean;
    AfterOk: Boolean;
  begin
    Result := False;
    if iStart < 0 then
      iStart := 0;
    if IEnd > FMaskedContent.Count - 1 then
      IEnd := FMaskedContent.Count - 1;

    for I := iStart to IEnd do
    begin
      Line := UpperCase(FMaskedContent[I]);
      Offset := 1;
      repeat
        Position := PosEx(SearchString, Line, Offset);
        if Position = 0 then
          Break;

        if SearchString = ';' then
        begin
          BeforeOk := True;
          AfterOk := True;
        end
        else
        begin
          BeforeOk := (Position = 1) or (not CharInSet(Line[Position - 1], QUALIFIED_IDENT_CHARS));
          AfterOk := (Position + Length(SearchString) > Length(Line)) or
                     (not CharInSet(Line[Position + Length(SearchString)], IDENT_CHARS));
        end;

        if BeforeOk and AfterOk then
        begin
          FoundLine := I;
          FoundPosition := Position;
          Exit(True);
        end;

        Offset := Position + 1;
      until False;
    end;
  end;
begin
  Result := InvalidPosition;
  if (StartLine < 0) or (FMaskedContent.Count = 0) then
    Exit;

  Token := UpperCase(Token);
  if not GetPositionOfString(Token, StartLine, EndLine, OutLine, OutPosition) then
    Exit;

  Result.StartLine := OutLine;
  Result.StartPos := OutPosition;

  // Without the ending ';' EndLine stays -1: the uses clause is treated as
  // broken and is never rewritten.
  if SearchForEnd and GetPositionOfString(';', OutLine, EndLine, OutLine, OutPosition) then
  begin
    Result.EndLine := OutLine;
    Result.EndPos := OutPosition;
  end;
end;

procedure TSourceFileEditor.GetInfos;
var
  InterfaceEnd: Integer;
  LastLine: Integer;
  InterfacePos: TCharPosition;
  HeaderPos: TCharPosition;
begin
  LastLine := FFileContent.Count - 1;

  InterfacePos := GetInformationsFor('interface', False, 0, LastLine);

  // program / library (.dpr/.lpr): there is no interface section, the
  // header ("program X;") plays its role. Packages (.dpk) have no uses.
  HeaderPos := GetInformationsFor('program', True, 0, LastLine);
  if HeaderPos.StartLine = -1 then
    HeaderPos := GetInformationsFor('library', True, 0, LastLine);

  if (HeaderPos.StartLine > -1) and (HeaderPos.EndLine > -1)
    and ((InterfacePos.StartLine = -1) or (HeaderPos.StartLine < InterfacePos.StartLine)) then
  begin
    HeaderPos.StartLine := HeaderPos.EndLine;
    FInterfaceRegion.RegionPosition := HeaderPos;
    FImplementationRegion.RegionPosition := InvalidPosition;
    InterfaceEnd := LastLine;
  end
  else
  begin
    FInterfaceRegion.RegionPosition := InterfacePos;
    FImplementationRegion.RegionPosition := GetInformationsFor('implementation', False, 0, LastLine);

    if FImplementationRegion.RegionPosition.StartLine > -1 then
      InterfaceEnd := FImplementationRegion.RegionPosition.StartLine
    else
      InterfaceEnd := LastLine;
  end;

  FInterfaceRegion.UsesPosition := GetInformationsFor('uses', True, FInterfaceRegion.RegionPosition.StartLine, InterfaceEnd);

  if FImplementationRegion.RegionPosition.StartLine > -1 then
    FImplementationRegion.UsesPosition := GetInformationsFor('uses', True, FImplementationRegion.RegionPosition.StartLine, LastLine)
  else
    FImplementationRegion.UsesPosition := InvalidPosition;

  FImplementationRegion.GetUsesFromText(FFileContent, FMaskedContent);
  FInterfaceRegion.GetUsesFromText(FFileContent, FMaskedContent);
end;

function TSourceFileEditor.IsLineOnImplementationSection(Line: Integer): Boolean;
begin
  Result := (FImplementationRegion.RegionPosition.StartLine > -1)
    and (Line > FImplementationRegion.RegionPosition.StartLine);
end;

procedure TSourceFileEditor.OrganizeUsesImplementation;
var
  Writer: IOTAEditWriter;
begin
  Writer :=  nil;
  FImplementationRegion.OrganizeUses(Writer);
end;

procedure TSourceFileEditor.OrganizeUsesInterface;
var
  Writer: IOTAEditWriter;
begin
  Writer :=  nil;
  FInterfaceRegion.OrganizeUses(Writer);
end;

procedure TSourceFileEditor.ParseInformations;
begin
  GetInfos;
end;

function TSourceFileEditor.Prepare: Boolean;
var
  I: Integer;
  State: Integer;
begin
  try
    Result := True;
    FFileContent.Text := EditorAsString(FSource);

    FMaskedContent.Clear;
    State := 0;
    for I := 0 to FFileContent.Count - 1 do
      FMaskedContent.Add(MaskPascalLine(FFileContent[I], State));

    ParseInformations;
  except
    Result := False;
  end;
end;

procedure TSourceFileEditor.RemoveUsesFromImplementation(const UseUnit: string);
begin
  FImplementationRegion.RemoveUses(UseUnit);
end;

procedure TSourceFileEditor.RemoveUsesFromInterface(const UseUnit: string);
begin
  FInterfaceRegion.RemoveUses(UseUnit);
end;

{ TFileRegion }

procedure TFileRegion.DeleteInformationFrom(FromLine, ToLine: integer{; var Writer: IOTAEditWriter});
var
  StartPosition, EndPosition: TOTACharPos;
  StartPos: Integer;
  EndPos: Integer;
  Writer: IOTAEditWriter;
{$IFDEF FPC}
  I: Integer;
{$ENDIF}
begin
  // Deletes the lines [FromLine..ToLine] (0-based, inclusive).
{$IFDEF FPC}
  if FromLine < 0 then
    FromLine := 0;
  if ToLine >= FSource.Lines.Count then
    ToLine := FSource.Lines.Count - 1;
  for I := ToLine downto FromLine do
    FSource.Lines.Delete(I);
{$ELSE}
  Inc(FromLine);
  StartPosition.Line := FromLine;
  StartPosition.CharIndex := 0;

  Inc(ToLine, 2);
  EndPosition.Line := ToLine;
  EndPosition.CharIndex := 0;

  StartPos := FSource.EditViews[0].CharPosToPos(StartPosition);
  EndPos := FSource.EditViews[0].CharPosToPos(EndPosition);

  Writer := FSource.CreateUndoableWriter;

  Writer.CopyTo(StartPos);
  Writer.DeleteTo(EndPos);
{$ENDIF}
end;

function TFileRegion.AddUses(UseUnit: string{; var Writer: IOTAEditWriter}): Boolean;
var
  NewUses: TStringList;
  CommentLineIdx: Integer;
  Uncommented: string;
  Writer: IOTAEditWriter;
  StartCharPos, EndCharPos: TOTACharPos;
  AbsStart, AbsEnd: Integer;
begin
  Result := False;
  UseUnit := Trim(UseUnit);
  if UsesExists(UseUnit) then
    Exit;

  if (not IsRegionValid) or IsUsesBroken then
    Exit;

  if FindCommentedUses(UseUnit, CommentLineIdx, Uncommented) then
  begin
    if (CommentLineIdx <> FUsesPosition.EndLine)
      and (not AnsiEndsStr(',', Uncommented)) and (not AnsiEndsStr(';', Uncommented)) then
      Uncommented := Uncommented + ',';

{$IFDEF FPC}
    if (CommentLineIdx >= 0) and (CommentLineIdx < FSource.Lines.Count) then
      FSource.Lines[CommentLineIdx] := Uncommented;
{$ELSE}
    StartCharPos.Line := CommentLineIdx + 1;
    StartCharPos.CharIndex := 0;
    EndCharPos.Line := CommentLineIdx + 2;
    EndCharPos.CharIndex := 0;

    AbsStart := FSource.EditViews[0].CharPosToPos(StartCharPos);
    AbsEnd := FSource.EditViews[0].CharPosToPos(EndCharPos);

    Writer := FSource.CreateUndoableWriter;
    Writer.CopyTo(AbsStart);
    Writer.DeleteTo(AbsEnd);
    Writer.Insert(PAnsiChar(AnsiToUtf8(Uncommented + #13#10)));
{$ENDIF}
    Exit(True);
  end;

  if GlobalSettings.OrganizeUsesAfterAddingNewUses and GlobalSettings.SortUsesAfterAdding and CanRewriteSection then
  begin
    NewUses := GetUsesList;
    try
      RemoveAllSection;
      FFullFileText.Text := EditorAsString(FSource);
      NewUses.Add(UseUnit);
      Result := AddUsesInternal(NewUses);
    finally
      NewUses.Free;
    end;
  end
  else
    Result := AddUsesInternal(UseUnit{Writer});
end;

function TFileRegion.AddUsesInternal(UseUnit: string{; var Writer: IOTAEditWriter}): Boolean;
var
  Line: Integer;
  PosChar: Integer;
  NewUsesPosition: TCharPosition;
  UnitContent: string;
begin
  Result := False;

  UseUnit := Trim(UseUnit);
  if (UseUnit = '') or SameText(UseUnit, 'uses') or (not IsQualifiedIdentifier(UseUnit)) then
    Exit;

  if (not IsRegionValid) or IsUsesBroken then
    Exit;

  Line := UsesPosition.EndLine;
  PosChar := UsesPosition.EndPos -1;
  if not HaveUses then
  begin
    Line := RegionPosition.StartLine + 1;
    PosChar := 0;

    UnitContent := '  ' + UseUnit + ';';
    if (RegionPosition.StartLine + 1 < FFullFileText.Count) and (Trim(FFullFileText[RegionPosition.StartLine + 1]) = '') then
      UseUnit := #13#10 + 'uses' + #13#10 + UnitContent + #13#10
    else
      UseUnit := #13#10 + 'uses' + #13#10 + UnitContent + #13#10 + #13#10;

    NewUsesPosition.StartLine := Line;
    NewUsesPosition.StartPos := PosChar;
    NewUsesPosition.EndLine := NewUsesPosition.StartLine + 2;
    NewUsesPosition.EndPos := Length(UnitContent);

    SetUsesPosition(NewUsesPosition);
  end
  else
  begin
    if (PosChar > Integer(GlobalSettings.BreakUsesLineAt)) or (GlobalSettings.BreakLine)  then
      UseUnit := ',' + #13#10 + '  ' + UseUnit
    else
      UseUnit := ', ' + UseUnit;
  end;

  WriteInformationAtPostion(Line, PosChar, UseUnit{, Writer});
  Result := True;
end;

function CompareNamespaces(List: TStringList; Index1, Index2: Integer): Integer;
var
  ItemOne: string;
  ItemTwo: string;
  ItemOneHasDot: Boolean;
  ItemTwoHasDot: Boolean;
begin
  ItemOne := List[Index1];
  ItemTwo := List[Index2];

  ItemOneHasDot := Pos('.', ItemOne) > 0;
  ItemTwoHasDot := Pos('.', ItemTwo) > 0;

  if (ItemOneHasDot = ItemTwoHasDot) then
    Result := CompareText(ItemOne, ItemTwo)
  else if ItemOneHasDot then
    Result := 1
  else
    Result := -1;
end;

const
  // RTL units without namespace (Delphi short names and FPC units).
  RTL_UNITS: array[0..27] of string = (
    'CLASSES', 'SYSUTILS', 'STRUTILS', 'TYPES', 'VARIANTS', 'MATH',
    'DATEUTILS', 'IOUTILS', 'REGISTRY', 'INIFILES', 'REGEX', 'TYPINFO',
    'RTTI', 'SYNCOBJS', 'THREADS', 'DIAGNOSTICS', 'WINDOWS', 'MESSAGES',
    'ACTIVEX', 'SHELLAPI', 'CONTNRS', 'BASE64', 'DOM', 'XMLREAD',
    'FPJSON', 'JSONPARSER', 'FILEUTIL', 'LAZFILEUTILS');
  // LCL units: same level as the VCL.
  LCL_UNITS: array[0..19] of string = (
    'FORMS', 'CONTROLS', 'GRAPHICS', 'DIALOGS', 'STDCTRLS', 'EXTCTRLS',
    'COMCTRLS', 'BUTTONS', 'MENUS', 'LCLTYPE', 'LCLINTF', 'LCLPROC',
    'INTERFACES', 'GRIDS', 'SPIN', 'MASKEDIT', 'CHECKLST', 'ACTNLIST',
    'IMGLIST', 'CLIPBRD');

function IsInList(const Value: string; const List: array of string): Boolean;
var
  I: Integer;
begin
  for I := Low(List) to High(List) do
    if List[I] = Value then
      Exit(True);
  Result := False;
end;

function GetUsesLevel(const AUnit: string): Integer;
var
  UnitUpper: string;
begin
  UnitUpper := UpperCase(AUnit);

  // Level 0: RTL (System.*, Data.*, WinApi.*, etc.)
  if (Pos('SYSTEM.', UnitUpper) = 1) or
     (Pos('DATA.', UnitUpper) = 1) or
     (Pos('WINAPI.', UnitUpper) = 1) or
     (Pos('GENERICS.', UnitUpper) = 1) or
     IsInList(UnitUpper, RTL_UNITS) then
    Result := 0
  // Level 1: VCL (Vcl.*) and LCL
  else if (Pos('VCL.', UnitUpper) = 1) or IsInList(UnitUpper, LCL_UNITS) then
    Result := 1
  // Level 2: FMX (FMX.*)
  else if Pos('FMX.', UnitUpper) = 1 then
    Result := 2
  // Level 3: Third-party (has namespace)
  else if Pos('.', UnitUpper) > 0 then
    Result := 3
  // Level 4: Project units (no namespace)
  else
    Result := 4;
end;

function CompareUsesByLevel(List: TStringList; Index1, Index2: Integer): Integer;
var
  Level1: Integer;
  Level2: Integer;
begin
  Level1 := GetUsesLevel(List[Index1]);
  Level2 := GetUsesLevel(List[Index2]);

  if Level1 = Level2 then
    Result := CompareText(List[Index1], List[Index2])
  else
    Result := Level1 - Level2;
end;

function TFileRegion.AddUsesInternal(UseUnit: TStringList{; var Writer: IOTAEditWriter}): Boolean;
var
  Line: Integer;
  PosChar: Integer;
  NewUsesPosition: TCharPosition;
  NewUses: string;
  UseCur: string;
  CurDomain: string;
  LastDomain: string;
  MustAddBlankLine: Boolean;
  CharCount: Integer;
  UseCurLength: Integer;
  FinalUseCur: string;
  HasNamespace: Boolean;
begin
  MustAddBlankLine := False;
  Result := False;

  if not IsRegionValid then
    Exit;

  if GlobalSettings.SortUsesAfterAdding then
  begin
    if GlobalSettings.SortUsesByLevel then
      UseUnit.CustomSort(CompareUsesByLevel)
    else if GlobalSettings.GroupNonNamespaceUnits then
      UseUnit.CustomSort(CompareNamespaces)
    else
      UseUnit.Sort;
  end;

  LastDomain := '';
  NewUses := '';
  CharCount := 0;
  for UseCur in UseUnit do
  begin
    HasNamespace := Pos('.', UseCur) > 0;
    if (UpperCase(Trim(UseCur)) = 'USES')
      or (Trim(UseCur) = '') then
      Continue;

    if NewUses = '' then
    begin
      NewUses := '  ' + UseCur;

      CharCount := Length(NewUses);

      LastDomain := UseCur;
      LastDomain := Fetch(LastDomain, '.', False);
    end
    else if ((not HasNamespace) and GlobalSettings.BreakLineForNonDomainUses and GlobalSettings.BreakLine)
        or (HasNamespace and GlobalSettings.BreakLine) then
    begin

      if GlobalSettings.BlankLineBtwNamespaces then
      begin
        CurDomain := UseCur;
        CurDomain := Fetch(CurDomain, '.', False);

        if GlobalSettings.GroupNonNamespaceUnits and (not HasNamespace) then
          MustAddBlankLine := False
        else if not (LastDomain = '') then
          MustAddBlankLine := not (AnsiCompareText(CurDomain, LastDomain) = 0);
        LastDomain := CurDomain;
      end;

      if MustAddBlankLine then
        NewUses := NewUses + ',' + #13#10 + #13#10 + '  ' + UseCur
      else
        NewUses := NewUses + ',' + #13#10 + '  ' + UseCur;

      MustAddBlankLine := False;
    end
    else
    begin
      UseCurLength := Length(UseCur);
      if (CharCount + UseCurLength) >= Integer(GlobalSettings.BreakUsesLineAt) then
      begin
        NewUses := NewUses + ',' + #13#10 + '  ' + UseCur;
        CharCount := UseCurLength + 2 {padding};
      end
      else
      begin
        FinalUseCur := ', ' + UseCur;
        NewUses := NewUses + FinalUseCur;
        CharCount := CharCount + Length(FinalUseCur);
      end;
    end;
  end;

  if NewUses = '' then
    Exit;

  NewUses := NewUses + ';';

  Line := UsesPosition.EndLine;
  PosChar := UsesPosition.EndPos -1;
  if not HaveUses then
  begin
    PosChar := 0;
    if FInsertLine >= 0 then
    begin
      // Rewriting a block removed by RemoveAllSection: put it back in the
      // very same place, keeping the blank line before it only if the
      // original had one.
      Line := FInsertLine;
      if FBlankBefore then
        NewUses := #13#10 + 'uses' + #13#10 + NewUses + #13#10
      else
        NewUses := 'uses' + #13#10 + NewUses + #13#10;
      FInsertLine := -1;
    end
    else
    begin
      Line := RegionPosition.StartLine + 1;
      NewUses := #13#10 + 'uses' + #13#10 + NewUses + #13#10;
    end;

    NewUsesPosition.StartLine := Line;
    NewUsesPosition.StartPos := PosChar;
    NewUsesPosition.EndLine := NewUsesPosition.StartLine + 2;
    NewUsesPosition.EndPos := Length(NewUses);

    SetUsesPosition(NewUsesPosition);
  end
  else
    NewUses := #13#10 + 'uses' + #13#10 + NewUses + #13#10;
  WriteInformationAtPostion(Line, PosChar, NewUses{, Writer});
  Result := True;
end;

function TFileRegion.AreThereUnparsableCharsInSection: Boolean;
var
  I: Integer;
  UsesText: string;
begin
  Result := False;
  if not HaveUses then
    Exit;

  // Comments, compiler directives and "in 'path'" clauses cannot be kept by
  // the rewrite, so a section with any of them is never rewritten.
  UsesText := '';
  for I := FUsesPosition.StartLine to FUsesPosition.EndLine do
    UsesText := UsesText + FFullFileText[I] + #13#10;

  Result := (Pos('/', UsesText) > 0)
    or (Pos('{', UsesText) > 0)
    or (Pos('(*', UsesText) > 0)
    or (Pos('''', UsesText) > 0);
end;

function TFileRegion.CanRewriteSection: Boolean;
var
  LineText: string;
begin
  Result := False;
  if (not HaveUses) or (not IsRegionValid) or (FFullFileText = nil) then
    Exit;

  if FUsesPosition.EndLine >= FFullFileText.Count then
    Exit;

  // "interface uses X;" on one line: deleting the block would delete the
  // section keyword too.
  if FUsesPosition.StartLine <= FRegionPosition.StartLine then
    Exit;

  // The "uses" keyword must start its line...
  LineText := UpperCase(Trim(FFullFileText[FUsesPosition.StartLine]));
  if Copy(LineText, 1, 4) <> 'USES' then
    Exit;
  if (Length(LineText) > 4) and CharInSet(LineText[5], IDENT_CHARS) then
    Exit;

  // ...and nothing may follow the final ';' on its line.
  if Trim(Copy(FFullFileText[FUsesPosition.EndLine], FUsesPosition.EndPos + 1, MaxInt)) <> '' then
    Exit;

  if AreThereUnparsableCharsInSection then
    Exit;

  Result := True;
end;

constructor TFileRegion.Create(SourceEditor: IOTASourceEditor);
begin
  FUsesNormalized := TStringList.Create;
  FUsesNormalized.Duplicates := dupIgnore;
  FUsesNormalized.Sorted := True;

  FUses := TStringList.Create;
  FUses.Duplicates := dupIgnore;
  FUses.Sorted := True;

  FSource := SourceEditor;
  FRegionPosition := InvalidPosition;
  FUsesPosition := InvalidPosition;
  FInsertLine := -1;
end;

destructor TFileRegion.Destroy;
begin
  FUsesNormalized.Free;
  FUses.Free;
  inherited;
end;

procedure TFileRegion.GetUsesFromText(FullFileText, MaskedText: TStringList);
var
  I: Integer;
  Body: string;
  Item: string;
  SemicolonPos: Integer;
  SpacePos: Integer;
begin
  FFullFileText := FullFileText;
  FMaskedText := MaskedText;
  FInsertLine := -1;
  FBlankBefore := False;
  FUses.Clear;
  FUsesNormalized.Clear;

  if not HaveUses then
    Exit;

  // Works on the masked text: comments (also multi-line and in the middle of
  // a line) and "in 'path'" strings never leak into the list.
  Body := Copy(MaskedText[FUsesPosition.StartLine], FUsesPosition.StartPos + 4, MaxInt);
  for I := FUsesPosition.StartLine + 1 to FUsesPosition.EndLine do
    Body := Body + ' ' + MaskedText[I];

  SemicolonPos := Pos(';', Body);
  if SemicolonPos > 0 then
    Body := Copy(Body, 1, SemicolonPos - 1);

  Body := StringReplace(Body, #9, ' ', [rfReplaceAll]);
  while Body <> '' do
  begin
    Item := Trim(Fetch(Body, ','));
    // "X in 'path\x.pas'" -> X
    SpacePos := Pos(' ', Item);
    if SpacePos > 0 then
      Item := Copy(Item, 1, SpacePos - 1);

    if not IsQualifiedIdentifier(Item) then
      Continue;

    FUsesNormalized.Add(UpperCase(Item));
    FUses.Add(Item);
  end;
end;

function TFileRegion.GetUsesList: TStringList;
begin
  Result := TStringList.Create;
  Result.Text := FUses.Text;
end;

function TFileRegion.HaveUses: Boolean;
begin
  Result := (FUsesPosition.StartLine >= 0) and (FUsesPosition.EndLine >= FUsesPosition.StartLine);
end;

function TFileRegion.IsUsesBroken: Boolean;
begin
  // "uses" found but no ending ';'
  Result := (FUsesPosition.StartLine >= 0) and (FUsesPosition.EndLine < FUsesPosition.StartLine);
end;

function TFileRegion.IsRegionValid: Boolean;
begin
  Result := FRegionPosition.StartLine >= 0;
end;

procedure TFileRegion.OrganizeUses(var Writer: IOTAEditWriter);
var
  NewUses: TStringList;
begin
  if not GlobalSettings.SortUsesAfterAdding then
    Exit;

  if not CanRewriteSection then
    Exit;

  NewUses := GetUsesList;
  try
    if NewUses.Count = 0 then
      Exit;

    RemoveAllSection;
    FFullFileText.Text := EditorAsString(FSource);
    AddUsesInternal(NewUses);
  finally
    NewUses.Free;
  end;
end;

procedure TFileRegion.RemoveAllSection({; var Writer: IOTAEditWriter});
var
  FromLine: Integer;
begin
  if not HaveUses then
    Exit;

  // Removes the uses block and, only when it is blank, the line just above
  // it. The line above may be the section keyword itself ("interface" or
  // "implementation" followed directly by "uses") or a comment, which must
  // be kept.
  FromLine := FUsesPosition.StartLine;
  FBlankBefore := (FromLine - 1 > FRegionPosition.StartLine)
    and (FromLine - 1 < FFullFileText.Count)
    and (Trim(FFullFileText[FromLine - 1]) = '');
  if FBlankBefore then
    Dec(FromLine);

  DeleteInformationFrom(FromLine, FUsesPosition.EndLine{, Writer});
  FInsertLine := FromLine;

  ResetUsesPosition;
  FUsesNormalized.Clear;
  FUses.Clear;
end;

procedure TFileRegion.RemoveUses(UseUnit: string{; var Writer: IOTAEditWriter});
var
  I: Integer;
  State: Integer;
  Text: string;
  UText: string;
  UUnit: string;
  P, K: Integer;
  TokStart, TokEnd: Integer;
  PrevPos, NextPos: Integer;
  PrevIsComma, PrevIsUses: Boolean;
  Found: Boolean;
  DelStart, DelEnd: Integer;
  NewText: string;
  NewLines: TStringList;
  LineIdx: Integer;
begin
  UseUnit := Trim(UseUnit);
  if (not UsesExists(UseUnit)) or (not HaveUses) then
    Exit;

  FFullFileText.Text := EditorAsString(FSource);
  if FUsesPosition.EndLine >= FFullFileText.Count then
    Exit;

  // Original text and masked text (comments/strings -> spaces) of the
  // block, joined with the same line breaks, so positions match.
  Text := '';
  UText := '';
  State := 0;
  for I := FUsesPosition.StartLine to FUsesPosition.EndLine do
  begin
    if I > FUsesPosition.StartLine then
    begin
      Text := Text + #13#10;
      UText := UText + #13#10;
    end;
    Text := Text + FFullFileText[I];
    UText := UText + MaskPascalLine(FFullFileText[I], State);
  end;
  UText := UpperCase(UText);
  UUnit := UpperCase(UseUnit);

  // Find the unit as a list item: whole word, preceded by "," or "uses" and
  // followed by "," or ";" (an "in 'path'" clause may be in between).
  Found := False;
  PrevPos := 0;
  NextPos := 0;
  PrevIsUses := False;
  TokStart := 0;
  P := 1;
  while not Found do
  begin
    P := PosEx(UUnit, UText, P);
    if P = 0 then
      Exit;

    TokStart := P;
    TokEnd := P + Length(UUnit) - 1;
    Inc(P);

    if (TokStart > 1) and CharInSet(UText[TokStart - 1], QUALIFIED_IDENT_CHARS) then
      Continue;
    if (TokEnd < Length(UText)) and CharInSet(UText[TokEnd + 1], QUALIFIED_IDENT_CHARS) then
      Continue;

    K := TokStart - 1;
    while (K >= 1) and CharInSet(UText[K], BLANK_CHARS) do
      Dec(K);
    PrevPos := K;
    PrevIsComma := (K >= 1) and (UText[K] = ',');
    PrevIsUses := (K >= 4) and (Copy(UText, K - 3, 4) = 'USES')
      and ((K - 4 < 1) or (not CharInSet(UText[K - 4], IDENT_CHARS)));

    K := TokEnd + 1;
    while (K <= Length(UText)) and CharInSet(UText[K], BLANK_CHARS) do
      Inc(K);
    if (Copy(UText, K, 2) = 'IN') and ((K + 2 > Length(UText)) or (not CharInSet(UText[K + 2], IDENT_CHARS))) then
    begin
      Inc(K, 2);
      while (K <= Length(UText)) and CharInSet(UText[K], BLANK_CHARS) do
        Inc(K);
    end;
    NextPos := K;

    Found := (PrevIsComma or PrevIsUses)
      and (NextPos <= Length(UText)) and CharInSet(UText[NextPos], [',', ';']);
  end;

  if (UText[NextPos] = ';') and PrevIsUses then
  begin
    // It was the only unit: remove the whole clause.
    RemoveAllSection;
    FInsertLine := -1;
    Exit;
  end;

  if UText[NextPos] = ',' then
  begin
    // "A, X, B" -> "A, B"
    DelStart := TokStart;
    DelEnd := NextPos;
    while (DelEnd < Length(Text)) and CharInSet(Text[DelEnd + 1], [' ', #9]) do
      Inc(DelEnd);
  end
  else
  begin
    // last item: "A, X;" -> "A;"
    DelStart := PrevPos;
    DelEnd := NextPos - 1;
  end;

  NewText := Copy(Text, 1, DelStart - 1) + Copy(Text, DelEnd + 1, MaxInt);

  NewLines := TStringList.Create;
  try
    NewLines.Text := NewText;

    // The line that held the unit may now be empty: drop it.
    LineIdx := 0;
    for I := 1 to DelStart - 1 do
      if NewText[I] = #10 then
        Inc(LineIdx);
    if (LineIdx < NewLines.Count) and (Trim(NewLines[LineIdx]) = '') then
      NewLines.Delete(LineIdx);

    DeleteInformationFrom(FUsesPosition.StartLine, FUsesPosition.EndLine{, Writer});
    WriteInformationAtPostion(FUsesPosition.StartLine, 0, NewLines.Text{, Writer});
  finally
    NewLines.Free;
  end;

  ResetUsesPosition;
  FUsesNormalized.Clear;
  FUses.Clear;
end;

procedure TFileRegion.ResetUsesPosition;
begin
  FUsesPosition := InvalidPosition;
end;

procedure TFileRegion.SetUsesPosition(NewUsesPosition: TCharPosition);
begin
  FUsesPosition := NewUsesPosition;
end;

function TFileRegion.UsesExists(UseUnit: string): Boolean;
begin
  Result := FUsesNormalized.IndexOf(UpperCase(Trim(UseUnit))) > -1;
end;

procedure TFileRegion.WriteInformationAtPostion(Line, Position: Integer; const Information: string{; var Writer: IOTAEditWriter});
var
  InfoPosition: TOTACharPos;
  SetPosition: Integer;
  Writer: IOTAEditWriter;
{$IFDEF FPC}
  L: string;
  LineText: string;
{$ENDIF}
begin
  if Information = '' then
    Exit;

  Line := Line + 1;
{$IFDEF FPC}
  // FPC port: insert Information inside the line at column Position using
  // ReplaceLines (1-based line index, accepts multi-line NewText).
  if (Line < 1) or (Line > FSource.Lines.Count) then
    Exit;
  if Position < 0 then
    Position := 0;
  LineText := FSource.Lines[Line - 1];
  L := Copy(LineText, 1, Position) + Information + Copy(LineText, Position + 1, MaxInt);
  FSource.ReplaceLines(Line, Line, L);
{$ELSE}
  InfoPosition.Line := Line;
  InfoPosition.CharIndex := Position;

  SetPosition := FSource.EditViews[0].CharPosToPos(InfoPosition);

  Writer := FSource.CreateUndoableWriter;

  Writer.CopyTo(SetPosition);
  Writer.Insert(PAnsiChar(AnsiToUtf8(Information)));
{$ENDIF}
end;

function TFileRegion.FindCommentedUses(const UnitName: string; out LineIndex: Integer; out NewLine: string): Boolean;
var
  I: Integer;
  MaxCol: Integer;
begin
  Result := False;
  LineIndex := -1;
  NewLine := '';
  if not HaveUses then
    Exit;

  for I := FUsesPosition.StartLine to FUsesPosition.EndLine do
  begin
    // comments after the final ';' are not part of the uses list
    if I = FUsesPosition.EndLine then
      MaxCol := FUsesPosition.EndPos
    else
      MaxCol := 0;

    if UncommentUnitInLine(FFullFileText[I], UnitName, MaxCol, NewLine) then
    begin
      LineIndex := I;
      Exit(True);
    end;
  end;
end;

end.
