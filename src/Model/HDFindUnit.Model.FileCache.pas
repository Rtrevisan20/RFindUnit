unit HDFindUnit.Model.FileCache;

interface

uses
  HDFindUnit.Model.PasParser,
  HDFindUnit.Model.SearchStringCache,

  HDFindUnit.Model.Interf.SearchStringCache,

  Classes,
  Generics.Collections,
  SyncObjs;

type
  TUnits = class(TObject)
  strict private
    FUnitsPath: TDictionary<string, TPasFile>;
    FUniqueUnitNames: TDictionary<string, string>;
  private
    function GetItem(const Key: string): TPasFile;
    function GetCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;

    function ExtractPair(const Key: string): TPair<string, TPasFile>;
    function TryGetValue(const Key: string; out Value: TPasFile): Boolean;
    function Values: TDictionary<string,TPasFile>.TValueCollection;

    procedure Add(const Key: string; const Value: TPasFile);
    function FileExists(Key: string): Boolean;
    function ContainsPath(const Path: string): Boolean;

    // Disk cache of the index (M02). The worker reuses an item only when the
    // file date still matches, so a stale cache costs a re-parse, never a
    // wrong result. LoadFromFile returns nil if the file is missing, belongs
    // to another plugin version or is corrupt.
    procedure SaveToFile(const FileName: string);
    class function LoadFromFile(const FileName: string): TUnits;

    property Items[const Key: string]: TPasFile read GetItem; default;
    property Count: Integer read GetCount;
  end;

  TUnitsController = class(TObject)
  private
    FFullMatchSearchCache: ISearchStringCache;
    FMatchSearchCache: ISearchStringCache;

    FUnits: TUnits;

    FElementIndex: TDictionary<string, TStringList>;
    FReady: Boolean;
    FRc: TCriticalSection;

    procedure SetUnits(const Value: TUnits);
    procedure BuildElementIndex;
  public
    constructor Create;
    destructor Destroy; override;

    function GetFindInfo(const SearchString: string): TStringList;
    function GetFindInfoFullMatch(const SearchString: string): TStringList;
    function GetElementMatches(const ElementName: string): TStringList;

    function GetPasFile(FilePath: string): TPasFile;
    function ExtractPasFile(FilePath: string): TPasFile;
    function ContainsFilePath(FilePath: string): Boolean;
    function UnitFileExists(const PasName: string): Boolean;

    property Units: TUnits read FUnits write SetUnits;
    property Ready: Boolean read FReady write FReady;
  end;

implementation

uses
  HDFindUnit.Model.SearchString,
  HDFindUnit.Model.Header,
  Log4Pascal,
  SysUtils,
  StrUtils
  {$IFDEF FPC}, Windows{$ELSE}, System.Diagnostics{$ENDIF};

{$IFDEF FPC}
type
  TStopwatch = record
  strict private
    FElapsed: Int64;
  public
    class function StartNew: TStopwatch; static;
    class function GetTickCount64Safe: Int64; static;
    function ElapsedMilliseconds: Int64;
  end;

class function TStopwatch.GetTickCount64Safe: Int64;
begin
  Result := GetTickCount64;
end;

class function TStopwatch.StartNew: TStopwatch;
begin
  Result.FElapsed := GetTickCount64Safe;
end;

function TStopwatch.ElapsedMilliseconds: Int64;
begin
  Result := GetTickCount64Safe - FElapsed;
end;
{$ENDIF}

{ TUnitUpdateController }
constructor TUnitsController.Create;
begin
  FFullMatchSearchCache := TSearchStringCache.Create;
  FElementIndex := TDictionary<string, TStringList>.Create;
  FRc := SyncObjs.TCriticalSection.Create;
  inherited;
end;

destructor TUnitsController.Destroy;
var
  Bucket: TStringList;
begin
  for Bucket in FElementIndex.Values do
    Bucket.Free;
  FElementIndex.Free;
  FRc.Free;
  FUnits.Free;
  inherited;
end;

function TUnitsController.ExtractPasFile(FilePath: string): TPasFile;
var
  Item: TPair<string, TPasFile>;
begin
  FRc.Acquire;
  try
    Result := nil;
    if FUnits <> nil then
    begin
      Item := FUnits.ExtractPair(FilePath);
      Result := Item.Value;
    end;
  finally
    FRc.Release;
  end;
end;

function TUnitsController.GetFindInfo(const SearchString: string): TStringList;
var
  Search: TSearchString;
begin
  // Locked: a background scan may replace FUnits (SetUnits) while the UI
  // thread searches, and the old TUnits is reused/freed by the worker.
  FRc.Acquire;
  try
    if FUnits = nil then
      Exit(TStringList.Create);
    Search := TSearchString.Create(FUnits);
    try
      Search.MatchCache := FMatchSearchCache;
      Result := Search.GetMatch(SearchString);
    finally
      Search.Free;
    end;
  finally
    FRc.Release;
  end;
end;

function TUnitsController.GetFindInfoFullMatch(const SearchString: string): TStringList;
var
  Search: TSearchString;
begin
  // Locked: a background scan may replace FUnits (SetUnits) while the UI
  // thread searches, and the old TUnits is reused/freed by the worker.
  FRc.Acquire;
  try
    if FUnits = nil then
      Exit(TStringList.Create);
    Search := TSearchString.Create(FUnits);
    try
      Search.FullMatchCache := FFullMatchSearchCache;
      Result := Search.GetFullMatch(SearchString);
    finally
      Search.Free;
    end;
  finally
    FRc.Release;
  end;
end;

function TUnitsController.GetElementMatches(const ElementName: string): TStringList;
var
  Bucket: TStringList;
begin
  Result := TStringList.Create;
  FRc.Acquire;
  try
    if FElementIndex.TryGetValue(UpperCase(ElementName), Bucket) then
      Result.AddStrings(Bucket);
  finally
    FRc.Release;
  end;
end;

procedure TUnitsController.BuildElementIndex;
var
  Stopwatch: TStopwatch;
  Item: TPasFile;
  ListType: TListType;
  List: TStringList;
  Entry: string;
  Key: string;
  Bucket: TStringList;
  MatchText: string;
  PathPart: string;
  ElementName: string;
  DashPos: Integer;
  DotPos: Integer;
  IndexedItems: Integer;
begin
  IndexedItems := 0;
  Stopwatch := TStopwatch.StartNew;

  FRc.Acquire;
  try
    for Bucket in FElementIndex.Values do
      Bucket.Free;
    FElementIndex.Clear;

    if FUnits = nil then
      Exit;

    for Item in FUnits.Values do
      for ListType := Low(TListType) to High(TListType) do
      begin
        List := Item.GetListFromType(ListType);
        if List = nil then
          Continue;

        for Entry in List do
        begin
          MatchText := Item.OriginUnitName + '.' + Entry + strListTypeDescription[ListType];

          PathPart := MatchText;
          DashPos := Pos(' -', PathPart);
          if DashPos > 0 then
            PathPart := Copy(PathPart, 1, DashPos - 1);
          PathPart := StringReplace(PathPart, '.*', '', [rfReplaceAll]);

          // Index only the ELEMENT NAME (last path segment). The consumer
          // (GetFullMatchsForUses) only accepts matches whose element name
          // exactly equals the search type, so mid-path segments are always
          // filtered out - indexing them only wastes memory (~4x).
          DotPos := Pos('.', ReverseString(PathPart));
          if DotPos > 0 then
            ElementName := ReverseString(Copy(ReverseString(PathPart), 1, DotPos - 1))
          else
            ElementName := PathPart;

          if ElementName = '' then
            Continue;

          Key := UpperCase(ElementName);
          if not FElementIndex.TryGetValue(Key, Bucket) then
          begin
            Bucket := TStringList.Create;
            FElementIndex.Add(Key, Bucket);
          end;
          Bucket.Add(MatchText);
          Inc(IndexedItems);
        end;
      end;
  finally
    FRc.Release;
  end;

  Logger.Debug('BuildElementIndex: %d element names indexed in %d keys in %d ms',
    [IndexedItems, FElementIndex.Count, Stopwatch.ElapsedMilliseconds]);
end;

function TUnitsController.GetPasFile(FilePath: string): TPasFile;
begin
  FRc.Acquire;
  try
    Result := nil;
    if FUnits <> nil then
      FUnits.TryGetValue(FilePath, Result);
  finally
    FRc.Release;
  end;
end;

function TUnitsController.ContainsFilePath(FilePath: string): Boolean;
begin
  FRc.Acquire;
  try
    Result := (FUnits <> nil) and FUnits.ContainsPath(FilePath);
  finally
    FRc.Release;
  end;
end;

function TUnitsController.UnitFileExists(const PasName: string): Boolean;
begin
  FRc.Acquire;
  try
    Result := (FUnits <> nil) and FUnits.FileExists(PasName);
  finally
    FRc.Release;
  end;
end;

procedure TUnitsController.SetUnits(const Value: TUnits);
begin
  FRc.Acquire;
  try
    FUnits := Value;
    FMatchSearchCache := TSearchStringCache.Create;
    FFullMatchSearchCache := TSearchStringCache.Create;
    BuildElementIndex;
  finally
    FRc.Release;
  end;
end;

{ TUnits }

procedure TUnits.Add(const Key: string; const Value: TPasFile);
var
  CurUnitName: string;
begin
  FUnitsPath.AddOrSetValue(Key, Value);
  CurUnitName := UpperCase(ExtractFileName(Key));
  FUniqueUnitNames.AddOrSetValue(CurUnitName, Key);
end;

constructor TUnits.Create;
begin
  FUnitsPath := TDictionary<string, TPasFile>.Create;
  FUniqueUnitNames := TDictionary<string, string>.Create;
end;

destructor TUnits.Destroy;
var
  PasFile: TPasFile;
begin
  // TUnits owns its TPasFile items (an item taken out with ExtractPair is
  // no longer owned).
  for PasFile in FUnitsPath.Values do
    PasFile.Free;
  FUnitsPath.Free;
  FUniqueUnitNames.Free;
  inherited;
end;

function TUnits.ExtractPair(const Key: string): TPair<string, TPasFile>;
var
  CurUnitName: string;
begin
  Result := FUnitsPath.ExtractPair(Key);
  CurUnitName := UpperCase(ExtractFileName(Key));
  FUniqueUnitNames.Remove(CurUnitName);
end;

function TUnits.FileExists(Key: string): Boolean;
var
  CurUnitName: string;
  ShortName: string;
  DotPos: Integer;
  OutputValue: string;
begin
  CurUnitName := UpperCase(ExtractFileName(Key));
  Result := FUniqueUnitNames.TryGetValue(CurUnitName, OutputValue);
  // FPC units may be .pp files.
  if (not Result) and (ExtractFileExt(CurUnitName) = '.PAS') then
  begin
    Result := FUniqueUnitNames.TryGetValue(ChangeFileExt(CurUnitName, '.PP'), OutputValue);
    if Result then
      Exit;
  end;
  if not Result then
  begin
    DotPos := Pos('.', CurUnitName);
    if DotPos > 0 then
    begin
      ShortName := Copy(CurUnitName, DotPos + 1, MaxInt);
      Result := FUniqueUnitNames.TryGetValue(ShortName, OutputValue);
    end;
  end;
end;

function TUnits.GetCount: Integer;
begin
  Result := FUnitsPath.Count;
end;

function TUnits.ContainsPath(const Path: string): Boolean;
var
  UpPath: string;
  Pair: TPair<string, TPasFile>;
begin
  UpPath := UpperCase(Path);
  for Pair in FUnitsPath do
    if UpperCase(Pair.Key) = UpPath then
      Exit(True);
  Result := False;
end;

function TUnits.GetItem(const Key: string): TPasFile;
begin
  Result := FUnitsPath.Items[Key];
end;

function TUnits.TryGetValue(const Key: string; out Value: TPasFile): Boolean;
begin
  Result := FUnitsPath.TryGetValue(Key, Value);
end;

function TUnits.Values: TDictionary<string,TPasFile>.TValueCollection;
begin
  Result := FUnitsPath.Values;
end;

const
  INDEX_CACHE_MAGIC: Integer = $58444652; // 'RFDX'
  // Bump when TPasFileParser changes what it extracts: files whose date did
  // not change would otherwise keep the old parse result.
  INDEX_CACHE_FORMAT: Integer = 1;

procedure CacheWriteInt(Stream: TStream; Value: Integer);
begin
  Stream.WriteBuffer(Value, SizeOf(Value));
end;

function CacheReadInt(Stream: TStream): Integer;
begin
  Stream.ReadBuffer(Result, SizeOf(Result));
end;

procedure CacheWriteStr(Stream: TStream; const Value: string);
var
  Bytes: {$IFDEF FPC}string{$ELSE}UTF8String{$ENDIF};
  Len: Integer;
begin
  Bytes := {$IFDEF FPC}Value{$ELSE}UTF8Encode(Value){$ENDIF};
  Len := Length(Bytes);
  CacheWriteInt(Stream, Len);
  if Len > 0 then
    Stream.WriteBuffer(Bytes[1], Len);
end;

function CacheReadStr(Stream: TStream): string;
var
  Bytes: {$IFDEF FPC}string{$ELSE}UTF8String{$ENDIF};
  Len: Integer;
begin
  Len := CacheReadInt(Stream);
  if (Len < 0) or (Len > Stream.Size - Stream.Position) then
    raise EReadError.Create('Invalid index cache string');
  SetLength(Bytes, Len);
  if Len > 0 then
    Stream.ReadBuffer(Bytes[1], Len);
  Result := {$IFDEF FPC}Bytes{$ELSE}UTF8ToString(Bytes){$ENDIF};
end;

procedure TUnits.SaveToFile(const FileName: string);
var
  Stream: TMemoryStream;
  PasFile: TPasFile;
  ListType: TListType;
  List: TStringList;
  I: Integer;
  TmpName: string;
  Watch: TStopwatch;
begin
  Watch := TStopwatch.StartNew;
  Stream := TMemoryStream.Create;
  try
    CacheWriteInt(Stream, INDEX_CACHE_MAGIC);
    CacheWriteInt(Stream, INDEX_CACHE_FORMAT);
    CacheWriteStr(Stream, VERSION_STR);
    CacheWriteInt(Stream, FUnitsPath.Count);
    for PasFile in FUnitsPath.Values do
    begin
      CacheWriteStr(Stream, PasFile.FilePath);
      CacheWriteStr(Stream, PasFile.OriginUnitName);
      Stream.WriteBuffer(PasFile.LastModification, SizeOf(TDateTime));
      for ListType := Low(TListType) to High(TListType) do
      begin
        List := PasFile.GetListFromType(ListType);
        CacheWriteInt(Stream, List.Count);
        for I := 0 to List.Count - 1 do
          CacheWriteStr(Stream, List[I]);
      end;
    end;

    // Write to a temp file first: a crash in the middle never leaves a
    // truncated cache behind.
    ForceDirectories(ExtractFilePath(FileName));
    TmpName := FileName + '.tmp';
    Stream.SaveToFile(TmpName);
    if SysUtils.FileExists(FileName) then
      SysUtils.DeleteFile(FileName);
    if not RenameFile(TmpName, FileName) then
      Logger.Error('TUnits.SaveToFile: could not rename %s', [TmpName])
    else
      Logger.Info('TUnits.SaveToFile: %d units, %d KB in %d ms -> %s',
        [FUnitsPath.Count, Stream.Size div 1024, Watch.ElapsedMilliseconds, FileName]);
  finally
    Stream.Free;
  end;
end;

class function TUnits.LoadFromFile(const FileName: string): TUnits;
var
  Stream: TMemoryStream;
  PasFile: TPasFile;
  ListType: TListType;
  List: TStringList;
  Count, ItemCount, I, J: Integer;
  Modified: TDateTime;
  Watch: TStopwatch;
begin
  Result := nil;
  if not SysUtils.FileExists(FileName) then
    Exit;

  Watch := TStopwatch.StartNew;
  Stream := TMemoryStream.Create;
  try
    try
      Stream.LoadFromFile(FileName);
      if (CacheReadInt(Stream) <> INDEX_CACHE_MAGIC)
        or (CacheReadInt(Stream) <> INDEX_CACHE_FORMAT)
        or (CacheReadStr(Stream) <> VERSION_STR) then
      begin
        Logger.Info('TUnits.LoadFromFile: cache from another version ignored: %s', [FileName]);
        Exit;
      end;

      Count := CacheReadInt(Stream);
      Result := TUnits.Create;
      for I := 0 to Count - 1 do
      begin
        PasFile := TPasFile.Create;
        try
          PasFile.FilePath := CacheReadStr(Stream);
          PasFile.OriginUnitName := CacheReadStr(Stream);
          Stream.ReadBuffer(Modified, SizeOf(TDateTime));
          PasFile.LastModification := Modified;
          for ListType := Low(TListType) to High(TListType) do
          begin
            List := PasFile.GetListFromType(ListType);
            ItemCount := CacheReadInt(Stream);
            if (ItemCount < 0) or (ItemCount > Stream.Size - Stream.Position) then
              raise EReadError.Create('Invalid index cache list');
            // Saved already sorted: append without the binary search.
            List.Sorted := False;
            List.Capacity := ItemCount;
            for J := 0 to ItemCount - 1 do
              List.Add(CacheReadStr(Stream));
            List.Sorted := True;
          end;
        except
          PasFile.Free;
          raise;
        end;
        Result.Add(PasFile.FilePath, PasFile);
      end;
      Logger.Info('TUnits.LoadFromFile: %d units in %d ms <- %s',
        [Result.Count, Watch.ElapsedMilliseconds, FileName]);
    except
      on E: Exception do
      begin
        Logger.Error('TUnits.LoadFromFile: corrupt cache ignored (%s): %s', [E.Message, FileName]);
        FreeAndNil(Result);
      end;
    end;
  finally
    Stream.Free;
  end;
end;

end.
