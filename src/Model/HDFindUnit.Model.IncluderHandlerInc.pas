unit HDFindUnit.Model.IncluderHandlerInc;

interface

uses
  Classes,
  SyncObjs,

  Generics.Collections,

  SimpleParser.Lexer.Types;

type
  TIncItem = record
    Loaded: Boolean;
    Content: string;
    FilePath: string;
  end;

  TIncludeHandlerInc = class(TInterfacedObject, IIncludeHandler)
  private
    FIncList: TObjectDictionary<string, TIncItem>;
    FPossiblePaths: TStringList;
    // GetIncludeFileContent is called by the parallel parser threads.
    FLock: TCriticalSection;

    procedure GenerateIncList;
  public
    constructor Create(const PossiblePaths: string);
    destructor Destroy; override;

    procedure Process;

    function GetIncludeFileContent(const ParentFileName, IncludeName: string;
      out Content: string; out FileName: string): Boolean;
  end;


implementation

uses
  Log4Pascal,
  SysUtils,

  HDFindUnit.Utils;

{ TIncludeHandlerInc }

constructor TIncludeHandlerInc.Create(const PossiblePaths: string);
begin
  FIncList := TObjectDictionary<string, TIncItem>.Create{([doOwnsValues])};
  FPossiblePaths := TStringList.Create;
  FPossiblePaths.Text := PossiblePaths;
  FLock := TCriticalSection.Create;
end;

destructor TIncludeHandlerInc.Destroy;
begin
  FPossiblePaths.Free;
  FIncList.Free;
  FLock.Free;
  inherited;
end;

procedure TIncludeHandlerInc.GenerateIncList;
var
  I: Integer;
  ItemPath: string;
  Return: TDictionary<string, TFileInfo>;
  iRet: TFileInfo;
  FileName: string;
  FilePath: string;
  IncItem: TIncItem;
begin
  for I := 0 to FPossiblePaths.Count -1 do
  begin
    ItemPath := IncludeTrailingPathDelimiter(FPossiblePaths[i]);
    try
      if not DirectoryExists(ItemPath) then
        Continue;

      Return := GetAllFilesFromPath(ItemPath, '*.inc');
      for iRet in Return.Values do
      begin
        FilePath := iRet.Path;
        FileName := UpperCase(ExtractFileName(FilePath));

        IncItem.Loaded := False;
        IncItem.Content := '';
        IncItem.FilePath := FilePath;

        FLock.Acquire;
        try
          FIncList.AddOrSetValue(FileName, IncItem);
        finally
          FLock.Release;
        end;
      end;
      Return.Free
    except
      on e: exception do
      begin
        Logger.Error('TIncludeHandlerInc.GenerateIncList[%s]: %s', [ItemPath, e.Message]);
        {$IFDEF RAISEMAD} raise; {$ENDIF}
      end;
    end;
  end;
end;

function TIncludeHandlerInc.GetIncludeFileContent(const ParentFileName, IncludeName: string;
  out Content: string; out FileName: string): Boolean;
var
  ItemInc: TIncItem;
  FileInc: TStringList;
  Found: Boolean;
  LocalPath: string;
begin
  Content := '';
  FileName := '';
  Result := False;

  FLock.Acquire;
  try
    Found := FIncList.TryGetValue(UpperCase(IncludeName), ItemInc);
  finally
    FLock.Release;
  end;

  // The list only has the .inc files of the search paths (top folder). An
  // include is first looked up next to the file that includes it: FPC units
  // such as DateUtils are a single "{$I dateutil.inc}" with the whole unit
  // inside, and were indexed empty.
  if not Found then
  begin
    LocalPath := ExtractFilePath(ParentFileName) + IncludeName;
    if (not FileExists(LocalPath)) and (ExtractFileExt(IncludeName) = '') then
      LocalPath := LocalPath + '.inc';
    if (ExtractFilePath(ParentFileName) = '') or not FileExists(LocalPath) then
      Exit;
    ItemInc.Loaded := False;
    ItemInc.Content := '';
    ItemInc.FilePath := LocalPath;
  end;

  if ItemInc.Loaded then
  begin
    Content := ItemInc.Content;
    FileName := ItemInc.FilePath;
    Result := True;
    Exit;
  end;

  FileInc := TStringList.Create;
  try
    try
      FileInc.LoadFromFile(ItemInc.FilePath);
      ItemInc.Content := FileInc.Text;
      ItemInc.Loaded := True;
      // A local include is not cached by name: another folder may have a
      // different file with the same name.
      if Found then
      begin
        FLock.Acquire;
        try
          FIncList.AddOrSetValue(UpperCase(IncludeName), ItemInc);
        finally
          FLock.Release;
        end;
      end;
    except
      Exit;
    end;
    Content := ItemInc.Content;
    FileName := ItemInc.FilePath;
    Result := True;
  finally
    FileInc.Free;
  end;
end;

procedure TIncludeHandlerInc.Process;
begin
  GenerateIncList;
end;

end.
