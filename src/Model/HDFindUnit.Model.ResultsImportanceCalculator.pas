unit HDFindUnit.Model.ResultsImportanceCalculator;

interface

uses
  HDFindUnit.Model.Settings,

  Classes;

type
  TResultImportanceCalculator = class(TObject)
  private
    FResult: TStrings;
    FBaseSearchString: string;
    FCurClass: string;
    FMostRelevantIdx: integer;

    function GetCurClass(ClassName: string): string;
    function GetPointsForItem(Item: string): Integer;

    function RodrigoDistanceCalculator(Item1, Item2: string): Integer;
  public
    procedure Config(Results: TStrings; BaseSearchString: string);

    procedure Process;

    property MostRelevantIdx: integer read FMostRelevantIdx write FMostRelevantIdx;
  end;

implementation

uses
  HDFindUnit.Utils,

  StrUtils,
  SysUtils;

{ TResultImportanceCalculator }


procedure TResultImportanceCalculator.Config(Results: TStrings; BaseSearchString: string);
begin
  FBaseSearchString := Trim(BaseSearchString);
  FResult := Results;
end;

function TResultImportanceCalculator.GetCurClass(ClassName: string): string;
var
  DashPos: Integer;
  DotPos: Integer;
begin
  // "Unit.TClass.* - Class" / "Unit.Element - Type" / "TClass" -> element name.
  // (It used to ignore the parameter and always return the search string.)
  Result := ClassName;
  DashPos := Pos(' - ', Result);
  if DashPos > 0 then
    Result := Copy(Result, 1, DashPos - 1);
  Result := Trim(Result);
  if (Length(Result) >= 2) and (Copy(Result, Length(Result) - 1, 2) = '.*') then
    Result := Copy(Result, 1, Length(Result) - 2);
  DotPos := LastDelimiter('.', Result);
  if DotPos > 0 then
    Result := Copy(Result, DotPos + 1, MaxInt);
end;

function TResultImportanceCalculator.GetPointsForItem(Item: string): Integer;
begin
  Result := RodrigoDistanceCalculator(Item, FBaseSearchString);
end;

function UsageBonus(const Item: string; MaxBonus, PerUse: Integer): Integer;
var
  UnitName, ClassName: string;
begin
  // Units the user picked before win ties (and close calls) in the ranking.
  GetUnitFromSearchSelection(Item, UnitName, ClassName);
  Result := TSettings.RecentUnitScore(UnitName) * PerUse;
  if Result > MaxBonus then
    Result := MaxBonus;
end;

procedure TResultImportanceCalculator.Process;
var
  iItem: Integer;
  MostImportantItemPoints: Integer;
  CurPoints: Integer;
begin
  FMostRelevantIdx := -1;
  FCurClass := GetCurClass(FBaseSearchString);

  MostImportantItemPoints := -100000;
  for iItem := 0 to FResult.Count -1 do
  begin
    CurPoints := GetPointsForItem(FResult[iItem]);
    // Tiers are 1000/100 apart, so up to 90 points only reorders items of
    // the same tier.
    Inc(CurPoints, UsageBonus(FResult[iItem], 90, 15));
    if CurPoints > MostImportantItemPoints then
    begin
      MostImportantItemPoints := CurPoints;
      FMostRelevantIdx := iItem;
    end;
  end;
end;

function TResultImportanceCalculator.RodrigoDistanceCalculator(Item1,
  Item2: string): Integer;
var
  FullClass: string;
  ElementLength: Integer;

  function MatchesFullName: Boolean;
  begin
    // The result's element name is exactly the searched name.
    Result := AnsiUpperCase(FCurClass) = AnsiUpperCase(GetCurClass(Item1));
  end;

  function MatchesPlusSpace: Boolean;
  begin
    Result := Pos(AnsiUpperCase(FCurClass) + ' ', AnsiUpperCase(Item1) + ' ') > 0;
  end;

begin
  // Ties are broken by the element name length only: counting the whole
  // text made short unit names win ("Data.DB.TStringField" over
  // "System.Classes.TStrings" when searching "TStrin").
  ElementLength := Length(GetCurClass(Item1));
  FullClass := '.' + Item2;
  if TextExists(FullClass, Item1, True) then
  begin
    Result := 1000 + (1000 - ElementLength);

    if MatchesFullName then
       Inc(Result, 100);

    if MatchesPlusSpace then
       Inc(Result, 100);
  end
  else if TextExists(FullClass, Item1, False) then
  begin
    Result := 100 + (100 - ElementLength);

    if MatchesFullName then
       Inc(Result, 50);

    if MatchesPlusSpace then
       Inc(Result, 50);
  end
  else
  begin
    Result := 0 - ElementLength;

    if MatchesFullName then
       Inc(Result, 5);

    if MatchesPlusSpace then
       Inc(Result, 5);
  end
end;

end.
