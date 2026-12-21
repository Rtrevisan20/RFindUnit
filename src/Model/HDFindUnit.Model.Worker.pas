unit HDFindUnit.Model.Worker;

interface

uses
  Log4Pascal,
{$IFNDEF FPC}
{$ENDIF}
  HDFindUnit.Model.FileCache,
  HDFindUnit.Model.Header,
  HDFindUnit.Model.IncluderHandlerInc,
  HDFindUnit.Model.PasParser,
  HDFindUnit.Utils,
  SimpleParser.Lexer.Types,
  Classes,
  DateUtils,
  Generics.Collections,
  SysUtils,
{$IFNDEF FPC}
  System.Threading;
{$ELSE}
  SyncObjs;
{$ENDIF}

type
  TOnFinished = procedure(FindUnits: TUnits) of object;

  TParserWorker = class(TObject)
  private
    FDirectoriesPath: TStringList;
    FNonRecursivePaths: TStringList;
    FRecursivePaths: TStringList;
    FPasFiles: TDictionary<string, TFileInfo>;
    FFindUnits: TUnits;
    FIncluder: IIncludeHandler;
    FParsedItems: Integer;
    FCacheFiles: TUnits;
    FChanged: Boolean;

    FCallBack: TOnFinished;

    procedure ListPasFiles;

    procedure ListPasFilesFromDir(const Index: Integer; const ResultList: TThreadList<TFileInfo>);
    procedure ParseFileFromList(const Index: Integer; const ItemsToParser: TList<TFileInfo>; const ResultList: TThreadList<TPasFile>);

    procedure ParseFilesParallel;
    function GetItemsToParse: Integer;
    procedure RunTasks;
    procedure FreeGeneratedPas;

    function MustContinue: Boolean;
  public
    constructor Create(var DirectoriesPath: TStringList; var Files: TDictionary<string, TFileInfo>; Chache: TUnits);
    destructor Destroy; override;

    procedure Start(CallBack: TOnFinished); overload;
    function Start: TUnits; overload;

    property ItemsToParse: Integer read GetItemsToParse;
    property ParsedItems: Integer read FParsedItems;
    // True when the result differs from the cache it started from (files
    // parsed again, new or removed): only then the disk cache is rewritten.
    property Changed: Boolean read FChanged;


    procedure RemoveCallBack;
  end;

implementation

uses
{$IFNDEF FPC}
  Winapi.Windows;
{$ELSE}
  Windows;
{$ENDIF}

{ TParserWorker }

constructor TParserWorker.Create(
    var DirectoriesPath: TStringList;
    var Files: TDictionary<string, TFileInfo>;
    Chache: TUnits
);
var
  InfoFiles: TFileInfo;
  I: Integer;
begin
  FCacheFiles := Chache;
  FDirectoriesPath := TStringList.Create;
  if DirectoriesPath <> nil then
    FDirectoriesPath.Text := TPathConverter.ConvertPathsToFullPath(DirectoriesPath.Text);
  FreeAndNil(DirectoriesPath);

  FNonRecursivePaths := TStringList.Create;
  FNonRecursivePaths.Sorted := True;
  FNonRecursivePaths.Duplicates := dupIgnore;
  FNonRecursivePaths.CaseSensitive := False;
  FRecursivePaths := TStringList.Create;
  FRecursivePaths.Sorted := True;
  FRecursivePaths.Duplicates := dupIgnore;
  FRecursivePaths.CaseSensitive := False;
  for I := 0 to FDirectoriesPath.Count - 1 do
    if Copy(FDirectoriesPath[I], 1, Length(NON_RECURSIVE_PATH_MARK)) = NON_RECURSIVE_PATH_MARK then
    begin
      FDirectoriesPath[I] := Copy(FDirectoriesPath[I], Length(NON_RECURSIVE_PATH_MARK) + 1, MaxInt);
      FNonRecursivePaths.Add(FDirectoriesPath[I]);
    end
    else if Copy(FDirectoriesPath[I], 1, Length(RECURSIVE_PATH_MARK)) = RECURSIVE_PATH_MARK then
    begin
      FDirectoriesPath[I] := Copy(FDirectoriesPath[I], Length(RECURSIVE_PATH_MARK) + 1, MaxInt);
      FRecursivePaths.Add(FDirectoriesPath[I]);
    end;

  FPasFiles := TDictionary<string, TFileInfo>.Create;
  if Files <> nil then
    for InfoFiles in Files.Values do
      FPasFiles.Add(InfoFiles.Path, InfoFiles);
  Files.Free;


  FFindUnits := TUnits.Create;

  FIncluder := TIncludeHandlerInc.Create(FDirectoriesPath.Text) as IIncludeHandler;
end;

destructor TParserWorker.Destroy;
var
  Step: string;
begin
  try
    Step := 'FPasFiles';
    FPasFiles.Free;
    Step := 'FDirectoriesPath';
    FDirectoriesPath.Free;
    FNonRecursivePaths.Free;
    FRecursivePaths.Free;
    Step := 'FOldItems';

    // TUnits frees the cached items that were not reused.
    FCacheFiles.Free;
    //  FIncluder.Free; //Weak reference
  except
    on E: exception do begin
      Logger.Error('TParserWorker.Destroy ' + Step);
    end;
  end;
  inherited;
end;

procedure TParserWorker.FreeGeneratedPas;
begin
  // Nobody took the result (callback removed): TUnits frees its items.
  FreeAndNil(FFindUnits);
end;

function TParserWorker.GetItemsToParse: Integer;
begin
  Result := 0;
  if (FPasFiles <> nil) then
    Result := FPasFiles.Count;
end;

procedure TParserWorker.ListPasFilesFromDir(const Index: Integer;
    const ResultList: TThreadList<TFileInfo>);
var
  PasFiles: TDictionary<string, TFileInfo>;
  PasFile: TFileInfo;
begin
  try
    if not DirectoryExists(FDirectoriesPath[Index]) then
      Exit;

    {$IFDEF FPC}
    if FNonRecursivePaths.IndexOf(FDirectoriesPath[Index]) > -1 then
      PasFiles := GetAllPasFilesFromPath(FDirectoriesPath[Index])
    else
      PasFiles := GetAllPasFilesFromPathRecursive(FDirectoriesPath[Index]);
    {$ELSE}
    if FRecursivePaths.IndexOf(FDirectoriesPath[Index]) > -1 then
      PasFiles := GetAllPasFilesFromPathRecursive(FDirectoriesPath[Index])
    else
      PasFiles := GetAllPasFilesFromPath(FDirectoriesPath[Index]);
    {$ENDIF}
    try
      for PasFile in PasFiles.Values do
        ResultList.Add(PasFile);
    finally
      PasFiles.Free;
    end;
  except
    on E: exception do begin
      Logger.Error('TParserWorker.ListPasFiles: ' + e.Message);
{$IFDEF RAISEMAD}
      raise;
{$ENDIF}
    end;
  end;
end;

procedure TParserWorker.ListPasFiles;
var
  ResultList: TThreadList<TFileInfo>;
  PasValue: TFileInfo;
{$IFDEF FPC}
  I: Integer;
{$ENDIF}
begin
  if FPasFiles.Count > 0 then
    Exit;

  ResultList := TThreadList<TFileInfo>.Create;

{$IFDEF FPC}
  for I := 0 to FDirectoriesPath.Count - 1 do
    ListPasFilesFromDir(I, ResultList);
{$ELSE}
  TParallel.&For(
      0,
      FDirectoriesPath.Count - 1,
      procedure(index: Integer)
      begin
        ListPasFilesFromDir(index, ResultList);
      end
  );
{$ENDIF}

  // Case-insensitive key: the same file may come from a recursive path and
  // from a Browsing Path entry written in another case ($(BDS)\SOURCE\VCL).
  for PasValue in ResultList.LockList do
    FPasFiles.AddOrSetValue(UpperCase(PasValue.Path), PasValue);
  ResultList.Free;

  Logger.Debug('TParserWorker.ListPasFiles: %d .pas files found in %d paths', [FPasFiles.Count, FDirectoriesPath.Count]);
end;

function TParserWorker.MustContinue: Boolean;
begin
  Result := Assigned(FCallBack);
end;

procedure TParserWorker.ParseFileFromList(const Index: Integer;
    const ItemsToParser: TList<TFileInfo>; const ResultList: TThreadList<TPasFile>);
var
  Parser: TPasFileParser;
  Item: TPasFile;
  Step: string;
begin
  try
    if (not vSystemRunning) or (not MustContinue) then
      Exit;

    Step := 'InterlockedIncrement(FParsedItems);';
    InterlockedIncrement(FParsedItems);
    Step := 'Create';
    Parser := TPasFileParser.Create(ItemsToParser[Index].Path);
    try
      Step := 'Parser.SetIncluder(FIncluder)';
      Parser.SetIncluder(FIncluder);
      Step := 'Parser.Process';
      Item := Parser.Process;
    finally
      Parser.Free;
    end;

    if Item <> nil then begin
      Item.LastModification := ItemsToParser[Index].LastAccess;
      Item.FilePath := ItemsToParser[Index].Path;
      ResultList.Add(Item);
    end
{$IFDEF FPC}
    else
      Logger.Debug('TParserWorker.ParseFiles[no result]: %s', [ItemsToParser[Index].Path]);
{$ENDIF}
  except
    on e: exception do begin
      Logger.Error('TParserWorker.ParseFiles[%s]: %s', [Step, e.Message]);
{$IFDEF RAISEMAD}
      raise;
{$ENDIF}
    end;
  end;
end;

procedure TParserWorker.ParseFilesParallel;
var
  ResultList: TThreadList<TPasFile>;
  PasValue: TPasFile;
  ItemsToParser: TList<TFileInfo>;
  CurFileInfo: TFileInfo;
  MilliBtw: Int64;
  OldParsedFile: TPasFile;
  Item: TPasFile;
{$IFDEF FPC}
  I: Integer;
{$ENDIF}
begin
  ResultList := TThreadList<TPasFile>.Create;
  FParsedItems := 0;

  Logger.Debug('TParserWorker.ParseFiles: Starting parseing files.');

  if FCacheFiles = nil then
    Logger.Debug('TParserWorker.ParseFiles: no cache files')
  else
    Logger.Debug('TParserWorker.ParseFiles: found cache files');

  ItemsToParser := TList<TFileInfo>.Create;
  try
    if FCacheFiles <> nil then begin
      for CurFileInfo in FPasFiles.Values do begin

        if FCacheFiles.TryGetValue(CurFileInfo.Path, OldParsedFile) then begin
          MilliBtw := MilliSecondsBetween(CurFileInfo.LastAccess, OldParsedFile.LastModification);
          if MilliBtw <= 1000 then begin
            InterlockedIncrement(FParsedItems);
            Item := FCacheFiles.ExtractPair(CurFileInfo.Path).Value;
            FFindUnits.Add(Item.FilePath, Item);
            Continue;
          end
          else begin
            Logger.Debug('TParserWorker.ParseFiles[Out of date]: %d millis btw | %s', [MilliBtw, CurFileInfo.Path]);
            ItemsToParser.Add(CurFileInfo);
          end;
        end
        else begin
          Logger.Debug('TParserWorker.ParseFiles[New file]: %s', [CurFileInfo.Path]);
          ItemsToParser.Add(CurFileInfo);
        end;
      end;
    end
    else begin
      for CurFileInfo in FPasFiles.Values do
        ItemsToParser.Add(CurFileInfo);
    end;

    Logger.Debug('TParserWorker.ParseFiles: total to parse = %d', [ItemsToParser.Count]);
    // Items left in the cache are files that no longer exist.
    FChanged := (FCacheFiles = nil) or (ItemsToParser.Count > 0) or (FCacheFiles.Count > 0);

    {$IFDEF FPC}
    for I := 0 to ItemsToParser.Count - 1 do
      ParseFileFromList(I, ItemsToParser, ResultList);
{$ELSE}
    TParallel.&For(
        0,
        ItemsToParser.Count - 1,
        procedure(index: Integer)
        begin
          ParseFileFromList(index, ItemsToParser, ResultList);
        end
    );
{$ENDIF}

    Logger.Debug('TParserWorker.ParseFiles: Put results together.');
    for PasValue in ResultList.LockList do begin
      FFindUnits.Add(PasValue.FilePath, PasValue);
    end;

    Logger.Debug('TParserWorker.ParseFiles: Finished. total units parsed = %d', [FFindUnits.Count]);

    ResultList.Free;
  finally
    ItemsToParser.Free;
  end;
end;

procedure TParserWorker.RemoveCallBack;
begin
  FCallBack := nil;
end;

function TParserWorker.Start: TUnits;
begin
  RunTasks;
  Result := FFindUnits;
end;

procedure TParserWorker.RunTasks;
var
  Step: string;

  procedure OutPutStep(CurStep: string);
  begin
    Step := CurStep;
    Logger.Debug('TParserWorker.RunTasks: ' + CurStep);
  end;
begin
  try
OutPutStep('FIncluder.Process');
    FIncluder.Process;
    OutPutStep('ListPasFiles');
    ListPasFiles;
    OutPutStep('ParseFiles');
    ParseFilesParallel;
    OutPutStep('Finished');
  except
    on E: exception do begin
      Logger.Error('TParserWorker.RunTasks[%s]: %s ', [Step, e.Message]);
{$IFDEF RAISEMAD}
      raise;
{$ENDIF}
    end;
  end;
end;

procedure TParserWorker.Start(CallBack: TOnFinished);
begin
  FCallBack := CallBack;
  RunTasks;

  //Must check because of threads
  if Assigned(FCallBack) then
    FCallBack(FFindUnits)
  else
    FreeGeneratedPas;

end;

end.
