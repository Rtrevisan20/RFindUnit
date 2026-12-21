unit HDFindUnit.Model.UsesFormatter;

// Builds the text of a uses clause from a list of units, following the
// settings (sort order, line breaks, blank line between namespaces). Has no
// editor dependency, so it can be tested on its own.

interface

uses
  Classes;

// Level of a unit for the "low to high level" order: 0 RTL, 1 VCL/LCL,
// 2 FMX, 3 third-party (with namespace), 4 project units.
function GetUsesLevel(const AUnit: string): Integer;

// Sorts the list as the settings ask (only when SortUsesAfterAdding).
procedure SortUsesList(UseUnit: TStringList);

// Returns the units of the clause, indented and separated as the settings
// ask, ending with ';' - without the "uses" keyword. Empty when there is no
// unit. Sorts UseUnit first (SortUsesList).
function FormatUsesItems(UseUnit: TStringList): string;

implementation

uses
  HDFindUnit.Model.Settings,
  HDFindUnit.Utils,
  SysUtils;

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

procedure SortUsesList(UseUnit: TStringList);
begin
  if GlobalSettings.SortUsesAfterAdding then
  begin
    if GlobalSettings.SortUsesByLevel then
      UseUnit.CustomSort(CompareUsesByLevel)
    else if GlobalSettings.GroupNonNamespaceUnits then
      UseUnit.CustomSort(CompareNamespaces)
    else
      UseUnit.Sort;
  end;
end;

function FormatUsesItems(UseUnit: TStringList): string;
var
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
  Result := '';
  MustAddBlankLine := False;
  SortUsesList(UseUnit);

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

  Result := NewUses + ';';
end;

end.
