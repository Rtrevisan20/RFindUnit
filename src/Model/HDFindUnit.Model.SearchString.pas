unit HDFindUnit.Model.SearchString;

interface

uses
  Log4Pascal,
  HDFindUnit.Model.FileCache,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.PasParser,
  HDFindUnit.Model.Interf.SearchStringCache,
  Classes,
  Generics.Collections,
  SyncObjs;

type
  TSearchString = class(TObject)
  private
    FRcSearch: TCriticalSection;
    FCandidates: TUnits;
    FSearchStringCache: ISearchStringCache;
    FMatchCache: ISearchStringCache;

    function FoundAllEntries(Entries: TStringList; const Text: string): Boolean;

    procedure GetMatcherOnItemListType(Item: TPasFile; SearchString: TStringList; List: TStringList; const Sufix: string; var ItensFound: integer; Output: TStrings);
    procedure GetMatchesOnItem(Item: TPasFile; SearchString: TStringList; var ItensFound: integer; Output: TStrings);
  public
    constructor Create(Candidates: TUnits);
    destructor Destroy; override;

    function GetMatch(const SearchString: string): TStringList;
    function GetFullMatch(const SearchString: string): TStringList;

    property FullMatchCache: ISearchStringCache read FSearchStringCache write FSearchStringCache;
    property MatchCache: ISearchStringCache read FMatchCache write FMatchCache;
  end;

implementation

uses
  HDFindUnit.Model.Settings,
  SysUtils;

{ TSearchString }

constructor TSearchString.Create(Candidates: TUnits);
begin
  FCandidates := Candidates;
  FRcSearch := TCriticalSection.Create;
end;

destructor TSearchString.Destroy;
begin
  FRcSearch.Destroy;
  inherited;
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

function TSearchString.GetFullMatch(const SearchString: string): TStringList;
var
  I: Integer;
  Line: string;
  UpSS: string;
  Local: TStringList;
begin
  if SearchString = '' then
  begin
    Result := TStringList.Create;
    Exit;
  end;

  if Assigned(FSearchStringCache) and FSearchStringCache.GetMatch(SearchString, Result) then
    Exit;

  UpSS := AnsiUpperCase(SearchString);
  Result := GetMatch('.' + SearchString + '.');
  if Result.Count = 0 then
    Result := GetMatch(SearchString);

  for I := Result.Count - 1 downto 0 do
  begin
    Line := AnsiUpperCase(Result[I]);

    if (Pos(UpSS + '.', Line) = 1)
      or (Pos('.' + UpSS + '.', Line) > 0)
      or (Pos('.' + UpSS + ' -', Line) > 0)
      or ((Length(Line) >= Length(UpSS) + 1) and (Copy(Line, Length(Line) - Length(UpSS) + 1, Length(UpSS)) = UpSS) and (Line[Length(Line) - Length(UpSS)] = '.')) then
      Continue;

    Result.Delete(I);
  end;

  if FSearchStringCache <> nil then
  begin
    Local := TStringList.Create;
    Local.Text := Result.Text;
    FSearchStringCache.AddItemOnCache(SearchString, Local);
  end;
end;

function TSearchString.GetMatch(const SearchString: string): TStringList;
var
  Item: TPasFile;
  ItensFound: Integer;
  SearchList: TStringList;
  SearchKey: string;
begin
  Result := TStringList.Create;
  if SearchString = '' then
    Exit;

  SearchKey := UpperCase(SearchString);
  if Assigned(FMatchCache) and (FMatchCache.GetMatch(SearchKey, Result)) then
    Exit;

  FRcSearch.Acquire;
  try
    ItensFound := 0;

    SearchList := TStringList.Create;
    try
      SearchList.Delimiter := ' ';
      SearchList.DelimitedText := UpperCase(SearchString);

      for Item in FCandidates.Values do
      begin
        if FoundAllEntries(SearchList, UpperCase(Item.OriginUnitName) + '.') then
        begin
          // Added straight to the list: rebuilding Result.Text for every
          // candidate was quadratic, and the missing line break glued this
          // line to the first match of the unit.
          Result.Add(Item.OriginUnitName + '.* - Unit');
          Inc(ItensFound);
        end;

        GetMatchesOnItem(Item, SearchList, ItensFound, Result);
        if ItensFound >= MaxSearchResults then
          Exit;
      end;
    finally
      SearchList.Free;
    end;
  finally
    FRcSearch.Release;
  end;
end;

procedure TSearchString.GetMatcherOnItemListType(Item: TPasFile; SearchString: TStringList; List: TStringList; const Sufix: string; var ItensFound: integer; Output: TStrings);
var
  iString: Integer;
  UnitPrefix: string;
begin
  if List = nil then
    Exit;

  UnitPrefix := UpperCase(Item.OriginUnitName) + '.';
  for iString := 0 to List.Count - 1 do
  begin
    if FoundAllEntries(SearchString, UnitPrefix + UpperCase(List[iString])) then
    begin
      Output.Add(Item.OriginUnitName + '.' + List[iString] + Sufix);
      Inc(ItensFound);
      if ItensFound > MaxSearchResults then
        Exit;
    end;
  end;
end;

procedure TSearchString.GetMatchesOnItem(Item: TPasFile; SearchString: TStringList; var ItensFound: integer; Output: TStrings);
var
  ListType: TListType;
begin
  for ListType := Low(TListType) to High(TListType) do
  begin
    GetMatcherOnItemListType(Item, SearchString, Item.GetListFromType(ListType), strListTypeDescription[ListType], ItensFound, Output);
    if ItensFound >= MaxSearchResults then
      Exit;
  end;
end;



end.

