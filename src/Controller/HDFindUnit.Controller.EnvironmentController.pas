unit HDFindUnit.Controller.EnvironmentController;

interface

uses
  Log4Pascal,
{$IFNDEF FPC}
  ToolsAPI,
  Xml.XMLIntf,
{$ENDIF}
  HDFindUnit.Model.AutoImport,
  HDFindUnit.Model.FileCache,
  HDFindUnit.Model.FileEditor,
  HDFindUnit.View.FormMessage,
  HDFindUnit.Model.Header,
  HDFindUnit.Controller.OTAUtils,
  HDFindUnit.Model.PasParser,
  HDFindUnit.Model.StringPositionList,
  HDFindUnit.Model.Translation,
  HDFindUnit.Utils,
  HDFindUnit.Model.Worker,
  HDFindUnit.Controller.Interf.EnvironmentController,
  HDFindUnit.Model.Interf.Translation,
  Classes,
  Generics.Collections,
  SyncObjs,
  SysUtils
{$IFNDEF FPC}
  ,
  Winapi.ActiveX,
  Winapi.Windows
{$ENDIF}
  ;

type
  TEnvironmentController = class(TInterfacedObject,
{$IFNDEF FPC}
    IOTAProjectFileStorageNotifier,
{$ENDIF}
    IRFUEnvironmentController)
  private
    FAutoImport: TAutoImport;

    FProjectUnits: TUnitsController;
    FLibraryPath: TUnitsController;

    FProjectPathWorker: TParserWorker;
    FLibraryPathWorker: TParserWorker;

    FLibraryPathLoading: Boolean;
    FProjectPathLoading: Boolean;
    FDestroying: Boolean;
    // Signaled when a scan finishes (or on destroy): wakes the threads that
    // wait for the indexes (WaitDependenciasReady).
    FScanFinished: TEvent;
{$IFDEF FPC}
    // Library paths computed on the main thread (they use IDE macros) and
    // handed to the background scan.
    FFPCLibraryPaths: TStringList;
{$ENDIF}

{$IFNDEF FPC}
    function CreateBackgroundThread(const AProc: TThreadProcedure): TThread;
{$ENDIF}

    procedure CreateLibraryPathUnits(OldItems: TUnits);
    procedure OnFinishedLibraryPathScan(FindUnits: TUnits);

    procedure CreateProjectPathUnits(NewFiles: TDictionary<string, TFileInfo>; OldFiles: TUnits);
    procedure AddFilesFromProjectSearchPaths(Files: TDictionary<string, TFileInfo>; SearchPaths: TStringList);
    procedure OnFinishedProjectPathScan(FindUnits: TUnits);

{$IFNDEF FPC}
    procedure CreatingProject(const ProjectOrGroup: IOTAModule);
    //Dummy
    procedure ProjectLoaded(const ProjectOrGroup: IOTAModule; const Node: IXMLNode);
    procedure ProjectSaving(const ProjectOrGroup: IOTAModule; const Node: IXMLNode);
    procedure ProjectClosing(const ProjectOrGroup: IOTAModule);
{$ENDIF}

  public
    function GetName: string;

    constructor Create;
    destructor Destroy; override;

    procedure ForceRunDependencies;

    procedure LoadLibraryPath;
    procedure LoadProjectPath(AWaitForProject: Boolean = False);
    procedure ForceLoadProjectPath;

    function GetProjectUnits(const SearchString: string): TStringList;
    function GetLibraryPathUnits(const SearchString: string): TStringList;

    function PasExists(PasName: string): Boolean;
    function IsFileIndexed(FilePath: string): Boolean;

    function GetFullMatch(const SearchString: string): TStringList;
    function GetElementMatches(const ElementName: string): TStringList;
    function ResolveUniqueUnit(const Identifier: string): string;

    function IsProjectsUnitReady: Boolean;
    function IsLibraryPathsUnitReady: Boolean;

    function GetLibraryPathStatus: string;
    function GetProjectPathStatus: string;

    property AutoImport: TAutoImport read FAutoImport;

    procedure ImportMissingUnits(ShowNoImport: Boolean = true);
    procedure OrganizeUses;
    // Analyses the active editor and, after confirmation, removes the units
    // really unused (orange) from both uses clauses. Main thread only.
    procedure RemoveUnusedUses;

    function AreDependenciasReady: Boolean;
    function WaitDependenciasReady(TimeoutMs: Cardinal): Boolean;
  end;

implementation
{ TEnvUpdateControl }

uses
  HDFindUnit.Model.UnusedUses,
  HDFindUnit.Model.Settings,
{$IFDEF FPC}
  Windows,
  Dialogs,
  Controls;
{$ELSE}
  System.UITypes,
  Vcl.Dialogs;
{$ENDIF}

{$IFDEF FPC}

type
  // FPC 3.2.2 has no anonymous methods: the background scans run in this
  // TThread subclass, so the Lazarus IDE does not freeze while indexing.
  // Everything that talks to the IDE is done on the main thread before.
  TRFULoadKind = (lkLibrary, lkProject);

  TRFULoadThread = class(TThread)
  private
    FOwner: TEnvironmentController;
    FKind: TRFULoadKind;
    FOldUnits: TUnits;
    FFiles: TDictionary<string, TFileInfo>;
    FSearchPaths: TStringList;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwner: TEnvironmentController; AKind: TRFULoadKind; AOldUnits: TUnits;
      AFiles: TDictionary<string, TFileInfo>; ASearchPaths: TStringList);
  end;

constructor TRFULoadThread.Create(AOwner: TEnvironmentController; AKind: TRFULoadKind; AOldUnits: TUnits;
  AFiles: TDictionary<string, TFileInfo>; ASearchPaths: TStringList);
begin
  FOwner := AOwner;
  FKind := AKind;
  FOldUnits := AOldUnits;
  FFiles := AFiles;
  FSearchPaths := ASearchPaths;
  inherited Create(True);
  FreeOnTerminate := True;
end;

procedure TRFULoadThread.Execute;
begin
  try
    try
      if FKind = lkLibrary then
        FOwner.CreateLibraryPathUnits(FOldUnits)
      else
      begin
        FOwner.AddFilesFromProjectSearchPaths(FFiles, FSearchPaths);
        FOwner.CreateProjectPathUnits(FFiles, FOldUnits);
      end;
    except
      on E: Exception do
        Logger.Error('TRFULoadThread.Execute: %s', [E.Message]);
    end;
  finally
    FSearchPaths.Free;
    if FKind = lkLibrary then
      FOwner.FLibraryPathLoading := False
    else
      FOwner.FProjectPathLoading := False;
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
type
  TAnonymousThreadMethod = class(TThread)
  private
    FProc: TThreadProcedure;
  protected
    procedure Execute; override;
  public
    constructor Create(const AProc: TThreadProcedure);
  end;

constructor TAnonymousThreadMethod.Create(const AProc: TThreadProcedure);
begin
  FProc := AProc;
  inherited Create(True);
end;

procedure TAnonymousThreadMethod.Execute;
begin
  if Assigned(FProc) then
    FProc;
end;

function TEnvironmentController.CreateBackgroundThread(const AProc: TThreadProcedure): TThread;
begin
  Result := TAnonymousThreadMethod.Create(AProc);
end;
{$ENDIF}

constructor TEnvironmentController.Create;
begin
  FScanFinished := TEvent.Create(nil, True, False, '');
  FAutoImport := TAutoImport.Create(FindUnitDir + AUTO_IMPORT_FILE);
  FAutoImport.Resolver := ResolveUniqueUnit;
  FAutoImport.Load;
  LoadLibraryPath;
  LoadProjectPath;
end;

function LibraryIndexCacheFile: string;
begin
  // One file per IDE: Delphi versions and Lazarus index different sources.
  Result := FindUnitDir + 'IndexCache\library_'
    + {$IFDEF FPC}'lazarus'{$ELSE}'d' + IntToStr(Trunc(CompilerVersion)){$ENDIF} + '.cache';
end;

procedure TEnvironmentController.CreateLibraryPathUnits(OldItems: TUnits);
var
  Paths: TStringList;
  Files: TDictionary<string, TFileInfo>;
  WaitCount: Integer;
begin
  try
    FreeAndNil(FLibraryPathWorker);
  except
    on e: exception do
    begin
      Logger.Error('TEnvironmentController.CreateLibraryPathUnits: ' + e.Message);
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;

{$IFDEF FPC}
  // On Lazarus the library paths come from the FPC/LCL installation
  // (GetLibraryPath, see OTAUtils). There is no IDE services wait loop.
  try
    Files := nil;
    Paths := TStringList.Create;
    Paths.Delimiter := ';';
    Paths.StrictDelimiter := True;
    Paths.Duplicates := dupIgnore;

    // Computed on the main thread by LoadLibraryPath (IDE macros).
    if FFPCLibraryPaths <> nil then
      Paths.AddStrings(FFPCLibraryPaths);

    if FLibraryPath = nil then
      FLibraryPath := TUnitsController.Create;
    // First load after the IDE starts: reuse the index saved on disk, only
    // files changed since then are parsed again (M02).
    if OldItems = nil then
      OldItems := TUnits.LoadFromFile(LibraryIndexCacheFile);
    FLibraryPathWorker := TParserWorker.Create(Paths, Files, OldItems);
    FLibraryPathWorker.Start(OnFinishedLibraryPathScan);
  except
    on E: exception do
    begin
      Logger.Error('TEnvironmentController.CreateLibraryPathUnits: %s', [e.Message]);
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;
{$ELSE}
  WaitCount := 0;
  while (BorlandIDEServices as IOTAServices) = nil do
  begin
    Logger.Debug('TEnvironmentController.CreateLibraryPathUnits: waiting for IOTAServices');
    Sleep(1000);
    if FDestroying then
      Exit;
    Inc(WaitCount);
    if WaitCount >= 30 then
    begin
      Logger.Error('TEnvironmentController.CreateLibraryPathUnits: IOTAServices not available after 30s');
      Exit;
    end;
  end;

  try
    Files := nil;
    Paths := TStringList.Create;
    Paths.Delimiter := ';';
    Paths.StrictDelimiter := True;
    Paths.Duplicates := dupIgnore;

    GetLibraryPath(Paths, 'Win32');
    // The whole Delphi source tree, with subfolders: the units of the RTL,
    // VCL, FMX, FireDAC, DataSnap... are found even when the IDE Browsing
    // Path is incomplete. The few units shipped only as .dcu/.dcp (TeeChart,
    // DockForm...) have no source and are not indexed.
    Paths.Add(RECURSIVE_PATH_MARK + '$(BDS)\source');

    if FLibraryPath = nil then
      FLibraryPath := TUnitsController.Create;
    if FDestroying then
      Exit;
    // First load after the IDE starts: reuse the index saved on disk, only
    // files changed since then are parsed again (M02).
    if OldItems = nil then
      OldItems := TUnits.LoadFromFile(LibraryIndexCacheFile);
    FLibraryPathWorker := TParserWorker.Create(Paths, Files, OldItems);
    FLibraryPathWorker.Start(OnFinishedLibraryPathScan);
  except
    on E: exception do
    begin
      Logger.Error('TEnvironmentController.CreateLibraryPathUnits: %s', [e.Message]);
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;
{$ENDIF}
end;

procedure TEnvironmentController.CreateProjectPathUnits(NewFiles: TDictionary<string, TFileInfo>;
 OldFiles: TUnits);
var
  Paths: TStringList;
begin
  try
    FreeAndNil(FProjectPathWorker);
  except
    on E: exception do
    begin
      Logger.Debug('TEnvironmentController.CreateProjectPathUnits: Error removing object');
      {$IFDEF RAISEMAD} raise; {$ENDIF}
    end;
  end;

  {$IFNDEF FPC}
  // (FPC: runs in a background thread, LoadProjectPath already checked it
  // on the main thread - the IDE must not be called from here.)
  if GetCurrentProject = nil then
    Exit;
  {$ENDIF}

  Paths := nil;

  if FProjectUnits = nil then
    FProjectUnits := TUnitsController.Create;
  if FDestroying then
    Exit;
  FProjectPathWorker  := TParserWorker.Create(Paths, NewFiles, OldFiles);
  FProjectPathWorker.Start(OnFinishedProjectPathScan);
end;

{$IFNDEF FPC}
procedure TEnvironmentController.CreatingProject(const ProjectOrGroup: IOTAModule);
begin
  LoadProjectPath(True);
end;
{$ENDIF}

destructor TEnvironmentController.Destroy;
var
  WaitCount: Integer;
begin
  // The indexing threads use this object (and the units controllers): stop
  // them and wait for them before freeing anything.
  FDestroying := True;
  FScanFinished.SetEvent;
  WaitCount := 0;
  repeat
    if FProjectPathWorker <> nil then FProjectPathWorker.RemoveCallBack;
    if FLibraryPathWorker <> nil then FLibraryPathWorker.RemoveCallBack;
    if not (FLibraryPathLoading or FProjectPathLoading) then
      Break;
    Sleep(50);
    Inc(WaitCount);
  until WaitCount >= 200; // 10s
  if WaitCount >= 200 then
    Logger.Error('TEnvironmentController.Destroy: indexing threads still running');

  if WaitCount < 200 then
  begin
    FreeAndNil(FProjectPathWorker);
    FreeAndNil(FLibraryPathWorker);
  end;

  FAutoImport.Free;
  {$IFDEF FPC}
  FFPCLibraryPaths.Free;
  {$ENDIF}
  FProjectUnits.Free;
  FLibraryPath.Free;
  FScanFinished.Free;
  inherited;
end;

procedure TEnvironmentController.ForceLoadProjectPath;
begin
  LoadProjectPath;
end;

procedure TEnvironmentController.ForceRunDependencies;
begin
  // Only what is not ready. Reloading a part that was already ready made a
  // loop with the paint (called on every repaint): the library finished while
  // the project reloaded, the next paint restarted the library, and so on -
  // both were never ready together (eternal hourglass on Unused Uses).
  if not IsLibraryPathsUnitReady then
    LoadLibraryPath;
  if not IsProjectsUnitReady then
    LoadProjectPath;
end;

function TEnvironmentController.GetFullMatch(const SearchString: string): TStringList;
var
  ProjectUnits: TStringList;
  LibraryUnits: TStringList;
begin
  ProjectUnits := nil;
  LibraryUnits := nil;
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;

  try
    if IsProjectsUnitReady then
    begin
      ProjectUnits := FProjectUnits.GetFindInfoFullMatch(SearchString);
      Result.AddStrings(ProjectUnits);
    end;

    if IsLibraryPathsUnitReady then
    begin
      LibraryUnits := FLibraryPath.GetFindInfoFullMatch(SearchString);
      Result.AddStrings(LibraryUnits);
    end;
  finally
    LibraryUnits.Free;
    ProjectUnits.Free;
  end;
end;

function TEnvironmentController.GetElementMatches(const ElementName: string): TStringList;
var
  ProjectUnits: TStringList;
  LibraryUnits: TStringList;
begin
  ProjectUnits := nil;
  LibraryUnits := nil;
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;

  try
    if IsProjectsUnitReady then
    begin
      ProjectUnits := FProjectUnits.GetElementMatches(ElementName);
      Result.AddStrings(ProjectUnits);
    end;

    if IsLibraryPathsUnitReady then
    begin
      LibraryUnits := FLibraryPath.GetElementMatches(ElementName);
      Result.AddStrings(LibraryUnits);
    end;
  finally
    LibraryUnits.Free;
    ProjectUnits.Free;
  end;
end;

function TEnvironmentController.ResolveUniqueUnit(const Identifier: string): string;
var
  Matches: TStringList;
  Match: string;
  UnitNameEx: string;
  ClassNameEx: string;
  I: Integer;
begin
  Result := '';
  Matches := GetElementMatches(Identifier);
  try
    for I := 0 to Matches.Count - 1 do
    begin
      Match := Matches[I];
      HDFindUnit.Utils.GetUnitFromSearchSelection(Match, UnitNameEx, ClassNameEx);
      // Members (TClass.Method) give "Unit.TClass", which is not a unit file:
      // only identifiers declared at unit level are accepted.
      if (UnitNameEx = '') or not PasExists(UnitNameEx + '.pas') then
        Continue;
      if Result = '' then
        Result := UnitNameEx
      else if not SameText(Result, UnitNameEx) then
      begin
        // Declared in more than one unit: the user must choose (Ctrl+Shift+A).
        Result := '';
        Exit;
      end;
    end;
  finally
    Matches.Free;
  end;
end;

function TEnvironmentController.GetLibraryPathStatus: string;
begin
  Result := Translation.GetStatusReady;
  // The worker is kept after the scan (it holds the cache for the next
  // one), so "ready" must come from the units, not from the worker.
  if IsLibraryPathsUnitReady then
    Exit;
  if FLibraryPathWorker <> nil then
    Result := Translation.GetStatusProcessing(FLibraryPathWorker.ParsedItems, FLibraryPathWorker.ItemsToParse);
end;

function TEnvironmentController.GetLibraryPathUnits(const SearchString: string): TStringList;
begin
  if IsLibraryPathsUnitReady then
    Result := FLibraryPath.GetFindInfo(SearchString)
  else
    Result := TStringList.Create;
end;

function TEnvironmentController.GetName: string;
begin
  Result := 'RfUtils - Replace FindUnit';
end;

function TEnvironmentController.GetProjectPathStatus: string;
begin
  Result := Translation.GetStatusPreparing;
  if FProjectPathWorker <> nil then
    Result := Translation.GetStatusFilesProcessed(FProjectPathWorker.ParsedItems, FProjectPathWorker.ItemsToParse);
end;

function TEnvironmentController.GetProjectUnits(const SearchString: string): TStringList;
begin
  if IsProjectsUnitReady then
    Result := FProjectUnits.GetFindInfo(SearchString)
  else
    Result := TStringList.Create;
end;

procedure TEnvironmentController.ImportMissingUnits(ShowNoImport: Boolean);
var
  CurEditor: IOTASourceEditor;
  FileEditor: TSourceFileEditor;
  ListToImport: TStringPositionList;
  Item: TStringPosition;
{$IFDEF FPC}
  OldFocus: HWND;
{$ELSE}
  OldFocus: Cardinal;
{$ENDIF}
begin
  if FAutoImport = nil then
    Exit;

  CurEditor := OtaGetCurrentSourceEditor;
  if CurEditor = nil then
    Exit;

  OldFocus := {$IFDEF FPC}Windows.{$ENDIF}GetFocus;

  ListToImport := FAutoImport.LoadUnitListToImport;

  if ListToImport.Count = 0 then
  begin
    if ShowNoImport then
      TfrmMessage.ShowInfoToUser(Translation.GetAutoImportNoUnitsToImport);
    ListToImport.Free;
    {$IFDEF FPC}Windows.{$ENDIF}SetFocus(OldFocus);
    Exit;
  end;

  FileEditor := TSourceFileEditor.Create(CurEditor);
  try
    FileEditor.Prepare;
    for Item in ListToImport do
      FileEditor.AddUnit(Item);
  finally
    FileEditor.Free;
  end;
  ListToImport.Free;
  {$IFDEF FPC}Windows.{$ENDIF}SetFocus(OldFocus);
end;

function TEnvironmentController.IsLibraryPathsUnitReady: Boolean;
begin
  Result := (FLibraryPath <> nil) and (FLibraryPath.Ready);
end;

function TEnvironmentController.IsProjectsUnitReady: Boolean;
begin
  Result := (FProjectUnits <> nil) and (FProjectUnits.Ready);
end;

procedure TEnvironmentController.LoadLibraryPath;
var
  LocalThread: TThread;
  OldLibraryPath: TUnits;
begin
  Logger.Debug('TEnvironmentController.LoadLibraryPath');
  if FLibraryPathLoading then
  begin
    Logger.Debug('TEnvironmentController.LoadLibraryPath: already loading');
    Exit;
  end;
  // No "not Ready -> Exit" guard here: FLibraryPathLoading already stops
  // concurrent loads, and a load that failed (exception, timeout) left Ready
  // False forever - the library stayed "processing" until the IDE restarted.
  Logger.Debug('TEnvironmentController.LoadLibraryPath: yes');

  FLibraryPathLoading := True;

  OldLibraryPath := nil;
  if FLibraryPath <> nil then
  begin
    // Ready first: readers check it before touching the units.
    FLibraryPath.Ready := False;
    OldLibraryPath := FLibraryPath.Units;
    FLibraryPath.Units := nil;
  end;

{$IFDEF FPC}
  if FFPCLibraryPaths = nil then
  begin
    FFPCLibraryPaths := TStringList.Create;
    FFPCLibraryPaths.Duplicates := dupIgnore;
  end;
  FFPCLibraryPaths.Clear;
  GetLibraryPath(FFPCLibraryPaths, '');
  TRFULoadThread.Create(Self, lkLibrary, OldLibraryPath, nil, nil).Start;
{$ELSE}
  LocalThread := CreateBackgroundThread(
    procedure
    begin
      try
        CreateLibraryPathUnits(OldLibraryPath);
      finally
        FLibraryPathLoading := False;
      end;
    end
    );
  LocalThread.FreeOnTerminate := True;
  LocalThread.Start;
{$ENDIF}
end;

procedure TEnvironmentController.AddFilesFromProjectSearchPaths(
  Files: TDictionary<string, TFileInfo>;
  SearchPaths: TStringList
);
var
  I: Integer;
  DirFiles: TDictionary<string, TFileInfo>;
  FileInfo: TFileInfo;
  Dir: string;
  Recursive: Boolean;
begin
  try
    for I := 0 to SearchPaths.Count - 1 do
    begin
      // "|dir" = only that folder (Lazarus package units).
      Dir := SearchPaths[I];
      Recursive := Copy(Dir, 1, Length(NON_RECURSIVE_PATH_MARK)) <> NON_RECURSIVE_PATH_MARK;
      if not Recursive then
        Dir := Copy(Dir, Length(NON_RECURSIVE_PATH_MARK) + 1, MaxInt);
      if not DirectoryExists(Dir) then
        Continue;

      if Recursive then
        DirFiles := GetAllPasFilesFromPathRecursive(Dir)
      else
        DirFiles := GetAllPasFilesFromPath(Dir);
      try
        for FileInfo in DirFiles.Values do
          Files.AddOrSetValue(FileInfo.Path, FileInfo);
      finally
        DirFiles.Free;
      end;
    end;
  except
    on E: Exception do
      Logger.Error('TEnvironmentController.AddFilesFromProjectSearchPaths: ' + E.Message);
  end;
end;

procedure TEnvironmentController.LoadProjectPath(AWaitForProject: Boolean);
var
  LocalThread: TThread;
  OldFiles: TUnits;
  Files: TDictionary<string, TFileInfo>;
  DprojPaths: TStringList;
  WaitCount: Integer;
begin
  Logger.Debug('TEnvironmentController.LoadProjectPath');
  if FProjectPathLoading then
  begin
    Logger.Debug('TEnvironmentController.LoadProjectPath: already loading');
    Exit;
  end;

  if {$IFDEF FPC}not IsProjectOpened{$ELSE}GetCurrentProject = nil{$ENDIF} then
  begin
    if AWaitForProject then
    begin
      WaitCount := 0;
      while ({$IFDEF FPC}not IsProjectOpened{$ELSE}GetCurrentProject = nil{$ENDIF}) and (WaitCount < 20) do
      begin
        Sleep(100);
        Inc(WaitCount);
      end;
    end;
    if {$IFDEF FPC}not IsProjectOpened{$ELSE}GetCurrentProject = nil{$ENDIF} then
      Exit;
  end;

  Logger.Debug('TEnvironmentController.LoadProjectPath: yes');
  ProjectConfigFile := GetProjectConfigFilePath;

  FProjectPathLoading := True;

  OldFiles := nil;
  if FProjectUnits <> nil then
  begin
    FProjectUnits.Ready := False;
    OldFiles := FProjectUnits.Units;
    FProjectUnits.Units := nil;
  end;

  Files := GetAllFilesFromProjectGroup;
  DprojPaths := GetProjectSearchPathsFromDproj;

{$IFDEF FPC}
  // Files and search paths were read from the IDE above (main thread);
  // the scan itself runs in background. The thread frees DprojPaths.
  TRFULoadThread.Create(Self, lkProject, OldFiles, Files, DprojPaths).Start;
{$ELSE}
  LocalThread := CreateBackgroundThread(
    procedure
    begin
      CoInitialize(nil);
      try
        AddFilesFromProjectSearchPaths(Files, DprojPaths);
        CreateProjectPathUnits(Files, OldFiles);
      finally
        DprojPaths.Free;
        CoUninitialize;
        FProjectPathLoading := False;
      end;
    end
    );
  LocalThread.FreeOnTerminate := True;
  LocalThread.Start;
{$ENDIF}
end;

procedure TEnvironmentController.OnFinishedLibraryPathScan(FindUnits: TUnits);
begin
  if FDestroying or (FLibraryPath = nil) then
  begin
    FindUnits.Free;
    Exit;
  end;
  // Saved before publishing: once published, a new load may take these
  // units as its cache and change them.
  if (FLibraryPathWorker <> nil) and FLibraryPathWorker.Changed then
    try
      FindUnits.SaveToFile(LibraryIndexCacheFile);
    except
      on E: Exception do
        Logger.Error('TEnvironmentController.OnFinishedLibraryPathScan: %s', [E.Message]);
    end;
  FLibraryPath.Units := FindUnits;
  FLibraryPath.Ready := True;
  FScanFinished.SetEvent;
end;

procedure TEnvironmentController.OnFinishedProjectPathScan(FindUnits: TUnits);
begin
  if FDestroying or (FProjectUnits = nil) then
  begin
    FindUnits.Free;
    Exit;
  end;

  FProjectUnits.Units := FindUnits;
  FProjectUnits.Ready := True;
  FScanFinished.SetEvent;
end;

procedure TEnvironmentController.OrganizeUses;
var
  FileEditor: TSourceFileEditor;
  CurEditor: IOTASourceEditor;
begin
  CurEditor := OtaGetCurrentSourceEditor;
  if CurEditor = nil then Exit;

  FileEditor := TSourceFileEditor.Create(CurEditor);
  try
    FileEditor.Prepare;
    FileEditor.OrganizeUsesImplementation;
    FileEditor.Prepare;
    FileEditor.OrganizeUsesInterface;
  finally
    FileEditor.Free;
  end;
end;

procedure TEnvironmentController.RemoveUnusedUses;
var
  CurEditor: IOTASourceEditor;
  FilePath: string;
  Processor: TUnsedUsesProcessor;
  Units: TStringList;
  FileEditor: TSourceFileEditor;
  I: Integer;
begin
  CurEditor := OtaGetCurrentSourceEditor;
  if CurEditor = nil then
    Exit;
  FilePath := CurEditor.FileName;
  if Trim(FilePath) = '' then
    Exit;

  // The analysis reads the saved file: with unsaved changes it could
  // remove a unit the new code uses.
  if CurEditor.Modified then
  begin
    TfrmMessage.ShowInfoToUser(Translation.GetRemoveUnusedSaveFirst);
    Exit;
  end;

  if not AreDependenciasReady then
  begin
    ForceRunDependencies;
    TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesIndexing);
    Exit;
  end;
  if not IsFileIndexed(FilePath) then
  begin
    TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesNotIndexed);
    Exit;
  end;

  Units := TStringList.Create;
  try
    Processor := TUnsedUsesProcessor.Create(FilePath);
    try
      Processor.SetEnvControl(Self);
      Processor.Process;
      if not Processor.Processed then
      begin
        TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesError(Processor.ErrorMessage));
        Exit;
      end;
      Processor.GetRealUnusedNames(Units);
    finally
      Processor.Free;
    end;

    if Units.Count = 0 then
    begin
      TfrmMessage.ShowInfoToUser(Translation.GetUnusedUsesAllUsed);
      Exit;
    end;

    Units.Sort;
    if MessageDlg(Translation.GetRemoveUnusedConfirm(Units.CommaText), mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes then
      Exit;

    // The analysis reads the file on disk; the editor is the source of truth
    // for the removal, re-parsed before each unit (positions change).
    FileEditor := TSourceFileEditor.Create(CurEditor);
    try
      for I := 0 to Units.Count - 1 do
      begin
        FileEditor.Prepare;
        FileEditor.RemoveUsesFromImplementation(Units[I]);
        FileEditor.Prepare;
        FileEditor.RemoveUsesFromInterface(Units[I]);
      end;
    finally
      FileEditor.Free;
    end;
    TfrmMessage.ShowInfoToUser(Translation.GetRemoveUnusedDone(Units.Count));
  finally
    Units.Free;
  end;
end;

function TEnvironmentController.PasExists(PasName: string): Boolean;
begin
  Result := False;
  if Assigned(FProjectUnits) and (FProjectUnits.Ready) then
    if FProjectUnits.UnitFileExists(PasName) then
      Exit(True);

  if Assigned(FLibraryPath) and (FLibraryPath.Ready) then
    if FLibraryPath.UnitFileExists(PasName) then
      Exit(True);
end;

function TEnvironmentController.IsFileIndexed(FilePath: string): Boolean;
begin
  Result := False;
  if Assigned(FProjectUnits) and FProjectUnits.Ready then
    if FProjectUnits.ContainsFilePath(FilePath) then
      Exit(True);

  if Assigned(FLibraryPath) and FLibraryPath.Ready then
    if FLibraryPath.ContainsFilePath(FilePath) then
      Exit(True);
end;

function TEnvironmentController.AreDependenciasReady: Boolean;
begin
  Result := IsProjectsUnitReady and IsLibraryPathsUnitReady;
end;

function TEnvironmentController.WaitDependenciasReady(TimeoutMs: Cardinal): Boolean;
var
  Start, Elapsed: UInt64;
begin
  Start := GetTickCount64;
  repeat
    Result := AreDependenciasReady;
    if Result or FDestroying then
      Exit;
    Elapsed := GetTickCount64 - Start;
    if Elapsed >= TimeoutMs then
      Exit;
    // Woken as soon as a scan finishes; the event is reset before each
    // wait, so a scan that ends while one part is still loading does not
    // turn this into a busy loop.
    FScanFinished.ResetEvent;
    if AreDependenciasReady then
      Exit(True);
    // At most 500 ms per wait: another waiter may reset the event between
    // our check and our wait.
    if TimeoutMs - Elapsed > 500 then
      FScanFinished.WaitFor(500)
    else
      FScanFinished.WaitFor(TimeoutMs - Elapsed);
  until False;
end;

{$IFNDEF FPC}
procedure TEnvironmentController.ProjectClosing(const ProjectOrGroup: IOTAModule);
var
  OldUnits: TUnits;
begin
  Logger.Debug('TEnvironmentController.ProjectClosing');
  ProjectConfigFile := '';
  if FProjectUnits <> nil then
  begin
    FProjectUnits.Ready := False;
    // SetUnits(nil) takes the lock, so no search is using the old units
    // after it: they can be freed (they used to leak on every close).
    OldUnits := FProjectUnits.Units;
    FProjectUnits.Units := nil;
    OldUnits.Free;
  end;
end;

procedure TEnvironmentController.ProjectLoaded(const ProjectOrGroup: IOTAModule; const Node: IXMLNode);
begin
  Logger.Debug('TEnvironmentController.ProjectLoaded');
  if FProjectUnits = nil then
    Exit;
  if not FProjectUnits.Ready then
    LoadProjectPath;
end;

procedure TEnvironmentController.ProjectSaving(const ProjectOrGroup: IOTAModule; const Node: IXMLNode);
begin
  Logger.Debug('TEnvironmentController.ProjectSaving');
end;
{$ENDIF}

end.

