unit HDFindUnit.Model.SearchString;

interface

uses
  Log4Pascal,
  HDFindUnit.Model.FileCache,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.PasParser,
  Classes,
  Generics.Collections;

type
  TSearchString = class(TObject)
  private
    FCandidates: TUnits;

    function FoundAllEntries(Entries: TStringList; const Text: string): Boolean;
    function FoundAllEntriesIn(Entries: TStringList; const UpperPrefix, Entry: string): Boolean;

    procedure GetMatcherOnItemListType(Item: TPasFile; const UnitPrefix: string; SearchString: TStringList; List: TStringList; const Sufix: string; var ItensFound: integer; Output: TStrings);
    procedure GetMatchesOnItem(Item: TPasFile; const UnitPrefix: string; SearchString: TStringList; var ItensFound: integer; Output: TStrings);
  public
    // Not thread-safe by itself: the caller (TUnitsController) holds its lock.
    constructor Create(Candidates: TUnits);

    function GetMatch(const SearchString: string): TStringList;
  end;

implementation

uses
  HDFindUnit.Model.Settings,
  SysUtils;

{ TSearchString }

constructor TSearchString.Create(Candidates: TUnits);
begin
  FCandidates := Candidates;
end;

// True when the upper-case Token occurs in UpperPrefix + Entry. Entry is
// compared as if upper-cased (ASCII, like UpperCase), without building any
// string: the search runs for every entry of the index at each key press.
function ContainsUpper(const Token, UpperPrefix, Entry: string): Boolean;
var
  LT, LP, Total, I, J, K: Integer;
  C: Char;
begin
  LT := Length(Token);
  if LT = 0 then
    Exit(True);
  LP := Length(UpperPrefix);
  Total := LP + Length(Entry);
  for I := 0 to Total - LT do
  begin
    J := 1;
    while J <= LT do
    begin
      K := I + J;
      if K <= LP then
        C := UpperPrefix[K]
      else
      begin
        C := Entry[K - LP];
        if (C >= 'a') and (C <= 'z') then
          C := Char(Ord(C) - 32);
      end;
      if C <> Token[J] then
        Break;
      Inc(J);
    end;
    if J > LT then
      Exit(True);
  end;
  Result := False;
end;

function TSearchString.FoundAllEntriesIn(Entries: TStringList; const UpperPrefix, Entry: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to Entries.Count - 1 do
    if not ContainsUpper(Entries[I], UpperPrefix, Entry) then
      Exit(False);
  Result := True;
end;

function TSearchString.FoundAllEntries(Entries: TStringList; const Text: string): Boolean;
var
  I: Integer;
  Entry: string;
begin
  Result := True;
  for I := 0 to Entries.Count -1 do
  begin
    Entry := Entries[i];
    Result := Pos(Entry, Text) <> 0;
    if not Result then
      Exit;
  end;
end;

function TSearchString.GetMatch(const SearchString: string): TStringList;
var
  Item: TPasFile;
  ItensFound: Integer;
  SearchList: TStringList;
  UnitPrefix: string;
begin
  Result := TStringList.Create;
  if SearchString = '' then
    Exit;

  ItensFound := 0;
  SearchList := TStringList.Create;
  try
    SearchList.Delimiter := ' ';
    SearchList.DelimitedText := UpperCase(SearchString);

    for Item in FCandidates.Values do
    begin
      // Upper-cased once per unit; the entries are compared without copies.
      UnitPrefix := UpperCase(Item.OriginUnitName) + '.';
      if FoundAllEntries(SearchList, UnitPrefix) then
      begin
        Result.Add(Item.OriginUnitName + '.* - Unit');
        Inc(ItensFound);
      end;

      GetMatchesOnItem(Item, UnitPrefix, SearchList, ItensFound, Result);
      if ItensFound >= MaxSearchResults then
        Exit;
    end;
  finally
    SearchList.Free;
  end;
end;

procedure TSearchString.GetMatcherOnItemListType(Item: TPasFile; const UnitPrefix: string; SearchString: TStringList; List: TStringList; const Sufix: string; var ItensFound: integer; Output: TStrings);
var
  iString: Integer;
begin
  if List = nil then
    Exit;

  for iString := 0 to List.Count - 1 do
  begin
    if FoundAllEntriesIn(SearchString, UnitPrefix, List[iString]) then
    begin
      Output.Add(Item.OriginUnitName + '.' + List[iString] + Sufix);
      Inc(ItensFound);
      if ItensFound > MaxSearchResults then
        Exit;
    end;
  end;
end;

procedure TSearchString.GetMatchesOnItem(Item: TPasFile; const UnitPrefix: string; SearchString: TStringList; var ItensFound: integer; Output: TStrings);
var
  ListType: TListType;
begin
  for ListType := Low(TListType) to High(TListType) do
  begin
    GetMatcherOnItemListType(Item, UnitPrefix, SearchString, Item.GetListFromType(ListType), strListTypeDescription[ListType], ItensFound, Output);
    if ItensFound >= MaxSearchResults then
      Exit;
  end;
end;

end.

