unit HDFindUnit.Model.ResultsImportanceCalculator;

interface

uses
  HDFindUnit.Model.Settings,

  Classes,
  Math;

type
  TResultImportanceCalculator = class(TObject)
  private
    FResult: TStrings;
    FBaseSearchString: string;
    FCurClass: string;
    FMostRelevantIdx: integer;

    function GetCurClass(ClassName: string): string;
    function GetPointsForItem(Item: string): Integer;

    function LevenshteinDistance(Item1, Item2: string): integer;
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


function TResultImportanceCalculator.LevenshteinDistance(Item1, Item2: string): integer;
var
  d : array of array of integer;
  i,j,cost : integer;
begin
  {
  Compute the edit-distance between two strings.
  Algorithm and description may be found at either of these two links:
  http://en.wikipedia.org/wiki/Levenshtein_distance
  http://www.google.com/search?q=Levenshtein+distance
  }

  //initialize our cost array
  SetLength(d,Length(Item1)+1);
  for i := Low(d) to High(d) do begin
    SetLength(d[i],Length(Item2)+1);
  end;

  for i := Low(d) to High(d) do begin
    d[i,0] := i;
    for j := Low(d[i]) to High(d[i]) do begin
      d[0,j] := j;
    end;
  end;

  //store our costs in a 2-d grid
  for i := Low(d)+1 to High(d) do begin
    for j := Low(d[i])+1 to High(d[i]) do begin
      if Item1[i] = Item2[j] then begin
        cost := 0;
      end
      else begin
        cost := 1;
      end;

      //to use "Min", add "Math" to your uses clause!
      d[i,j] := Min(Min(
                 d[i-1,j]+1,      //deletion
                 d[i,j-1]+1),     //insertion
                 d[i-1,j-1]+cost  //substitution
                 );
    end;  //for j
  end;  //for i

  //now that we've stored the costs, return the final one
  Result := d[Length(Item1),Length(Item2)];

  //dynamic arrays are reference counted.
  //no need to deallocate them
end;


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
var
  ElementName: string;
  P: Integer;
begin
  if GlobalSettings.UseDefaultSearchMatch then
    Result := RodrigoDistanceCalculator(Item, FBaseSearchString)
  else
  begin
    // "Unit.Element - Type": compare only the element name. Levenshtein is
    // a distance (smaller = better) while Process keeps the HIGHEST points,
    // so the distance is negated.
    ElementName := Item;
    P := Pos(' - ', ElementName);
    if P > 0 then
      ElementName := Copy(ElementName, 1, P - 1);
    ElementName := StringReplace(ElementName, '.*', '', [rfReplaceAll]);
    P := LastDelimiter('.', ElementName);
    if P > 0 then
      ElementName := Copy(ElementName, P + 1, MaxInt);
    Result := -LevenshteinDistance(UpperCase(ElementName), UpperCase(FBaseSearchString));
  end;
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
    // Default match: tiers are 1000/100 apart, so up to 90 points only
    // reorders items of the same tier. Levenshtein: up to 2 edits.
    if GlobalSettings.UseDefaultSearchMatch then
      Inc(CurPoints, UsageBonus(FResult[iItem], 90, 15))
    else
      Inc(CurPoints, UsageBonus(FResult[iItem], 2, 1));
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
  FullClass := '.' + Item2;
  if TextExists(FullClass, Item1, True) then
  begin
    Result := 1000 + (1000 - Length(Item1));

    if MatchesFullName then
       Inc(Result, 100);

    if MatchesPlusSpace then
       Inc(Result, 100);
  end
  else if TextExists(FullClass, Item1, False) then
  begin
    Result := 100 + (100 - Length(Item1));

    if MatchesFullName then
       Inc(Result, 50);

    if MatchesPlusSpace then
       Inc(Result, 50);
  end
  else
  begin
    Result := 0 - Length(Item1);

    if MatchesFullName then
       Inc(Result, 5);

    if MatchesPlusSpace then
       Inc(Result, 5);
  end
end;

end.
