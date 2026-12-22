unit HDFindUnit.Controller.OTAUtils;

interface

uses
  HDFindUnit.Model.Header,
  HDFindUnit.Utils,
  Generics.Collections,
  Classes,
{$IFDEF FPC}
  SysUtils,
  SrcEditorIntf,
  LazIDEIntf,
  ProjectIntf,
  MacroIntf;
{$ELSE}
  ToolsAPI,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.StdCtrls,
  Winapi.ActiveX,
  Winapi.ShellAPI,
  Winapi.ShlObj;
{$ENDIF}

{$IFDEF FPC}
type
  // On Lazarus there is no IOTASourceEditor (ToolsAPI). TSourceEditorInterface
  // (SrcEditorIntf) is the closest match and is used as a drop-in alias.
  IOTASourceEditor = TSourceEditorInterface;
  // IOTAEditWriter / TOTACharPos are only declared (not used) in the FPC port:
  // all write operations go through TSourceEditorInterface.Lines/ReplaceLines.
  IOTAEditWriter = TObject;
  TOTACharPos = record
    CharIndex: Integer;
    Line: Integer;
  end;
{$ENDIF}

function GetVolumeLabel(const DriveChar: string): string;
function BrowseURL(const URL: string): boolean;
{$IFNDEF FPC}
function GetEditView(var ASourceEditor: IOTASourceEditor; var AEditView: IOTAEditView): boolean;
{$ENDIF}
function EditorAsString(SourceEditor: IOTASourceEditor): string;
function ActiveSourceEditor: IOTASourceEditor;
{$IFNDEF FPC}
function SourceEditor(Module: IOTAMOdule): IOTASourceEditor;
{$ENDIF}

// GeExperts
{$IFNDEF FPC}
function GxOtaGetCurrentModule: IOTAMOdule;
function GxOtaGetFileEditorForModule(Module: IOTAMOdule; Index: Integer): IOTAEditor;
function GxOtaGetSourceEditorFromModule(Module: IOTAMOdule; const FileName: string = ''): IOTASourceEditor;
function GetCurrentProject: IOTAProject;
function GetSelectedTextFromContext(Context: IOTAKeyContext): TStringPosition;
function GetErrorListFromActiveModule: TOTAErrors;
// IDE theme (light/dark style) for plugin forms. The class must be
// registered BEFORE any instance is created (unit initialization): that is
// what styles the controls; ApplyIDETheme then goes at the end of FormCreate.
procedure RegisterIDEThemeForm(AClass: TCustomFormClass);
procedure ApplyIDETheme(AForm: TForm);
// Call from the form's DoShow: the IDE re-styles registered forms when shown.
procedure FixIDEThemeOnShow(AForm: TForm);
{$ENDIF}
function OtaGetCurrentSourceEditor: IOTASourceEditor;
procedure GetLibraryPath(Paths: TStrings; PlatformName: string);

function GetAllFilesFromProjectGroup: TDictionary<string, TFileInfo>;
function GetProjectSearchPathsFromDproj: TStringList;
// "<project>.rfindunit.ini" next to the open project ('' = no project).
function GetProjectConfigFilePath: string;

function GetWordAtCursor(DeltaCharPosition: Integer = 0): TStringPosition;

{$IFDEF FPC}
function IsProjectOpened: Boolean;
{$ENDIF}

var
  PathUserDir: string;

implementation

uses
{$IFDEF FPC}
  Windows,
  Types,
  LCLIntf,
  PackageIntf,
  CompOptsIntf,
  Log4Pascal;
{$ELSE}
  System.SysUtils,
  System.IOUtils,
  System.Variants,
  System.Win.Registry,
  Winapi.Windows,
  Xml.XMLDoc,
  Xml.XMLIntf,
  Log4Pascal;
{$ENDIF}

{$IFNDEF FPC}
function SourceEditor(Module: IOTAMOdule): IOTASourceEditor;
var
  iFileCount: Integer;
  i: Integer;
begin
  Result := nil;
  if Module = nil then
    Exit;
  with Module do begin
    iFileCount := GetModuleFileCount;
    for i := 0 To iFileCount - 1 do
      if GetModuleFileEditor(i).QueryInterface(IOTASourceEditor, Result) = S_OK then
        Break;
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
function ActiveSourceEditor: IOTASourceEditor;
var
  CM: IOTAMOdule;
begin
  Result := Nil;
  if BorlandIDEServices = nil then
    Exit;
  CM := (BorlandIDEServices as IOTAModuleServices).CurrentModule;
  Result := SourceEditor(CM);
end;
{$ELSE}
function ActiveSourceEditor: IOTASourceEditor;
begin
  Result := nil;
  if SourceEditorManagerIntf <> nil then
    Result := SourceEditorManagerIntf.ActiveEditor;
end;
{$ENDIF}

{$IFNDEF FPC}
function GetErrorListFromActiveModule: TOTAErrors;
var
  ModuleErrors: IOTAModuleErrors;
  CurModule: IOTAModule;
  ActiveEditor: IOTASourceEditor;
begin
  Result := nil;
  try
    ActiveEditor := ActiveSourceEditor;
    if ActiveEditor = nil then
      Exit;

    CurModule := GxOtaGetCurrentModule;
    if CurModule = nil then
      Exit;

    if not Supports(CurModule, IOTAModuleErrors, ModuleErrors) then
      Exit;

    Result := ModuleErrors.GetErrors(ActiveEditor.FileName);
  except
    on E: Exception do
      Result := nil;
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
function GetAllFilesFromProjectGroup: TDictionary<string, TFileInfo>;
var
  ModServices: IOTAModuleServices;
  Module: IOTAMOdule;
  ProjectGroup: IOTAProjectGroup;
  iMod: Integer;
  FileDesc: string;
  iProj: Integer;
  CurProject: IOTAProject;
  iFile: Integer;
  FileInfo: TFileInfo;
begin
  Result := TDictionary<string, TFileInfo>.Create;

  ModServices := BorlandIDEServices as IOTAModuleServices;

  if ModServices = nil then
    Exit;
  if ModServices.ModuleCount = 0 then
    Exit;

  for iMod := 0 to ModServices.ModuleCount - 1 do begin
    Module := ModServices.Modules[iMod];
    if Supports(Module, IOTAProjectGroup, ProjectGroup) then begin
      for iProj := 0 to ProjectGroup.ProjectCount - 1 do begin
        CurProject := ProjectGroup.Projects[iProj];
        for iFile := 0 to CurProject.GetModuleCount - 1 do begin
          FileDesc := CurProject.GetModule(iFile).FileName;
          if FileDesc = '' then
            Continue;

          FileInfo.Path := FileDesc;
          if FileExists(FileDesc) then
            FileInfo.LastAccess := System.IOUtils.TFile.GetLastWriteTime(FileDesc)
          else
            FileInfo.LastAccess := 0;
          Result.AddOrSetValue(FileInfo.Path, FileInfo);
        end;
      end;
    end;
  end;
end;
{$ELSE}
function GetAllFilesFromProjectGroup: TDictionary<string, TFileInfo>;
var
  CurProject: TLazProject;
  iFile: Integer;
  FileName: string;
  FileInfo: TFileInfo;
begin
  Result := TDictionary<string, TFileInfo>.Create;
  if LazarusIDE = nil then
    Exit;
  CurProject := LazarusIDE.ActiveProject;
  if CurProject = nil then
    Exit;
  for iFile := 0 to CurProject.FileCount - 1 do begin
    if CurProject.Files[iFile] = nil then
      Continue;
    FileName := CurProject.Files[iFile].Filename;
    if FileName = '' then
      Continue;

    if not ((FileName[1] = '\')
        or ((Length(FileName) >= 2) and (UpCase(FileName[1]) in ['A'..'Z']) and (FileName[2] = ':'))) then
      FileName := ExpandFileName(IncludeTrailingPathDelimiter(CurProject.Directory) + FileName);

    if not FileExists(FileName) then begin
      Logger.Debug('GetAllFilesFromProjectGroup: skipping non-existent %s (unsaved project file?)', [FileName]);
      Continue;
    end;

    FileInfo.Path := FileName;
    FileInfo.LastAccess := FileAge(FileName);
    Result.AddOrSetValue(FileInfo.Path, FileInfo);
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
function GetProjectSearchPathsFromDproj: TStringList;
var
  Project: IOTAProject;
  DprojFile: string;
  ProjDir: string;
  XMLDoc: IXMLDocument;
  Node: IXMLNode;
  SearchPath: string;
  I: Integer;
  PathValue: string;
begin
  Result := TStringList.Create;
  Result.Delimiter := ';';
  Result.StrictDelimiter := True;
  Result.Duplicates := dupIgnore;

  Project := GetCurrentProject;
  if Project = nil then
    Exit;

  DprojFile := Project.FileName;
  if not FileExists(DprojFile) then
    Exit;

  ProjDir := ExtractFilePath(DprojFile);

  try
    XMLDoc := LoadXMLDocument(DprojFile);
    Node := XMLDoc.DocumentElement;
    if Node = nil then
      Exit;

    Node := Node.ChildNodes.First;
    while Node <> nil do
    begin
      if SameText(Node.NodeName, 'PropertyGroup') then
      begin
        SearchPath := '';
        if Node.ChildNodes.FindNode('DCC_UnitSearchPath') <> nil then
          SearchPath := VarToStr(Node.ChildNodes.FindNode('DCC_UnitSearchPath').NodeValue);

        if SearchPath <> '' then
        begin
          Result.DelimitedText := SearchPath;
          for I := Result.Count - 1 downto 0 do
          begin
            PathValue := Trim(Result[I]);
            if PathValue = '' then
              Result.Delete(I)
            else if Pos('$(DCC_UnitSearchPath)', PathValue) = 1 then
              Result.Delete(I)
            else
            begin
              PathValue := TPathConverter.ConvertPathsToFullPath(PathValue);

              if not TPath.IsPathRooted(PathValue) then
                PathValue := TPath.Combine(ProjDir, PathValue);

              PathValue := TPath.GetFullPath(PathValue);

              if DirectoryExists(PathValue) then
                Result[I] := PathValue
              else
                Result.Delete(I);
            end;
          end;
          Break;
        end;
      end;
      Node := Node.NextSibling;
    end;
  except
    on E: Exception do
      Logger.Error('GetProjectSearchPathsFromDproj: ' + E.Message);
  end;
end;
{$ELSE}
function GetProjectSearchPathsFromDproj: TStringList;
// Lazarus: the project "Other unit files" (recursive, like the Delphi
// DCC_UnitSearchPath) and the folders of the units of every package the
// project requires (non-recursive: only the package's own units). The LCL
// packages are skipped: the LCL is already indexed as library.
var
  Proj: TLazProject;
  UnitPath, Dir, LCLDir: string;
  Parts: TStringList;
  PkgList: TFPList;
  Pkg: TIDEPackage;
  I, J: Integer;
begin
  Result := TStringList.Create;
  Result.Delimiter := ';';
  Result.StrictDelimiter := True;
  Result.Duplicates := dupIgnore;
  Result.Sorted := True;
  try
    if (LazarusIDE = nil) or (LazarusIDE.ActiveProject = nil) then
      Exit;
    Proj := LazarusIDE.ActiveProject;

    Parts := TStringList.Create;
    try
      Parts.Delimiter := ';';
      Parts.StrictDelimiter := True;
      UnitPath := Proj.LazCompilerOptions.GetUnitPath(False, coptParsed, False);
      Parts.DelimitedText := UnitPath;
      for I := 0 to Parts.Count - 1 do
      begin
        Dir := ExcludeTrailingPathDelimiter(Trim(Parts[I]));
        if (Dir <> '') and DirectoryExists(Dir) then
          Result.Add(Dir);
      end;
    finally
      Parts.Free;
    end;

    if PackageEditingInterface = nil then
      Exit;
    LCLDir := '$(LazarusDir)';
    if (IDEMacros = nil) or (not IDEMacros.SubstituteMacros(LCLDir)) or (Pos('$(', LCLDir) > 0) then
      LCLDir := ExtractFilePath(ParamStr(0));
    LCLDir := UpperCase(IncludeTrailingPathDelimiter(LCLDir) + 'lcl' + PathDelim);

    PkgList := nil;
    PackageEditingInterface.GetRequiredPackages(Proj, PkgList, []);
    if PkgList = nil then
      Exit;
    try
      for I := 0 to PkgList.Count - 1 do
      begin
        Pkg := TIDEPackage(PkgList[I]);
        for J := 0 to Pkg.FileCount - 1 do
        begin
          if not (Pkg.Files[J].FileType in PkgFileUnitTypes) then
            Continue;
          Dir := ExtractFilePath(Pkg.Files[J].GetFullFilename);
          if (Dir = '') or (Pos(LCLDir, UpperCase(IncludeTrailingPathDelimiter(Dir))) = 1) then
            Continue;
          Dir := ExcludeTrailingPathDelimiter(Dir);
          if DirectoryExists(Dir) then
            Result.Add(NON_RECURSIVE_PATH_MARK + Dir);
        end;
      end;
    finally
      PkgList.Free;
    end;
  except
    on E: Exception do
      Logger.Error('GetProjectSearchPathsFromDproj (Lazarus): ' + E.Message);
  end;
end;
{$ENDIF}

function GetProjectConfigFilePath: string;
var
  ProjectFile: string;
begin
  Result := '';
  ProjectFile := '';
  try
{$IFDEF FPC}
    if (LazarusIDE <> nil) and (LazarusIDE.ActiveProject <> nil) then
      ProjectFile := LazarusIDE.ActiveProject.ProjectInfoFile;
{$ELSE}
    if GetCurrentProject <> nil then
      ProjectFile := GetCurrentProject.FileName;
{$ENDIF}
  except
    ProjectFile := '';
  end;
  // A project never saved has no folder yet.
  if (ProjectFile <> '') and (ExtractFilePath(ProjectFile) <> '') then
    Result := ChangeFileExt(ProjectFile, '.rfindunit.ini');
end;

{$IFNDEF FPC}
procedure GetLibraryPath(Paths: TStrings; PlatformName: string);
var
  Svcs: IOTAServices;
  Options: IOTAEnvironmentOptions;
  Text: string;
  List: TStrings;
  ValueCompiler: string;
  RegRead: TRegistry;
begin
  Svcs := BorlandIDEServices as IOTAServices;
  if not Assigned(Svcs) then
    Exit;
  Options := Svcs.GetEnvironmentOptions;
  if not Assigned(Options) then
    Exit;

  ValueCompiler := Svcs.GetBaseRegistryKey;

  RegRead := TRegistry.Create;
  List := TStringList.Create;
  try
    if PlatformName = '' then
      Text := Options.GetOptionValue('LibraryPath')
    else begin
      RegRead.RootKey := HKEY_CURRENT_USER;
      Text := '';
      if RegRead.OpenKey(ValueCompiler + '\Library\' + PlatformName, False) then
      try
        if RegRead.ValueExists('Search Path') then
          Text := RegRead.GetDataAsString('Search Path');
      finally
        RegRead.CloseKey;
      end;
    end;

    List.Text := StringReplace(Text, ';', #13#10, [rfReplaceAll]);
    Paths.AddStrings(List);

    if PlatformName = '' then
      Text := Options.GetOptionValue('BrowsingPath')
    else begin
      RegRead.RootKey := HKEY_CURRENT_USER;
      Text := '';
      if RegRead.OpenKey(ValueCompiler + '\Library\' + PlatformName, False) then
      try
        if RegRead.ValueExists('Browsing Path') then
          Text := RegRead.GetDataAsString('Browsing Path');
      finally
        RegRead.CloseKey;
      end;
    end;

    List.Text := StringReplace(Text, ';', #13#10, [rfReplaceAll]);
    Paths.AddStrings(List);
  finally
    RegRead.Free;
    List.Free;
  end;
end;
{$ELSE}
procedure GetLibraryPath(Paths: TStrings; PlatformName: string);
const
  // FPC source folders indexed by the Find Unit (recursive). The whole
  // source\packages tree has ~150 packages for every platform: only the
  // commonly used ones are indexed.
  RtlDirs: array[0..2] of string = ('rtl\objpas', 'rtl\inc', 'rtl\win');
  PackageDirs: array[0..17] of string = (
    'rtl-generics', 'rtl-objpas', 'rtl-extra', 'rtl-console',
    'fcl-base', 'fcl-xml', 'fcl-json', 'fcl-process', 'fcl-registry',
    'fcl-db', 'fcl-image', 'fcl-net', 'fcl-web', 'fcl-res',
    'winunits-base', 'regexpr', 'paszlib', 'hash');
var
  IDEDir: string;
  LCLDir: string;
  FPCSrcDir: string;
  SR: TSearchRec;
  Dir: string;
  I: Integer;

  procedure AddDir(const ADir: string; Recursive: Boolean = True);
  begin
    if not DirectoryExists(ADir) then
      Exit;
    if Recursive then
      Paths.Add(ADir)
    else
      Paths.Add(NON_RECURSIVE_PATH_MARK + ADir);
  end;
begin
  IDEDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));

  // LCL: the top folder alone (non-recursive), its subfolders except the
  // widgetsets, and only the widgetset of this platform. The IDE macro
  // $(LazarusDir) first (secondary configs, moved installs), then the folder
  // of the running IDE.
  LCLDir := '$(LazarusDir)';
  if (IDEMacros = nil) or (not IDEMacros.SubstituteMacros(LCLDir))
    or (Pos('$(', LCLDir) > 0) or (LCLDir = '') then
    LCLDir := IDEDir;
  LCLDir := IncludeTrailingPathDelimiter(LCLDir) + 'lcl';
  if not DirectoryExists(LCLDir) then
    LCLDir := IDEDir + 'lcl';
  if DirectoryExists(LCLDir) then
  begin
    AddDir(LCLDir, False);
    if SysUtils.FindFirst(IncludeTrailingPathDelimiter(LCLDir) + '*', faDirectory, SR) = 0 then
    try
      repeat
        if ((SR.Attr and faDirectory) <> 0) and (SR.Name <> '.') and (SR.Name <> '..')
          and (not SameText(SR.Name, 'interfaces')) then
          AddDir(IncludeTrailingPathDelimiter(LCLDir) + SR.Name);
      until SysUtils.FindNext(SR) <> 0;
    finally
      SysUtils.FindClose(SR);
    end;
    AddDir(IncludeTrailingPathDelimiter(LCLDir) + 'interfaces', False);
    AddDir(IncludeTrailingPathDelimiter(LCLDir) + 'interfaces\win32');
  end;

  // FPC sources: the IDE macro first (Tools > Options > FPC source
  // directory), then the folder shipped with the Lazarus installer.
  FPCSrcDir := '$(FPCSrcDir)';
  if (IDEMacros = nil) or (not IDEMacros.SubstituteMacros(FPCSrcDir))
    or (Pos('$(', FPCSrcDir) > 0) or (not DirectoryExists(FPCSrcDir)) then
  begin
    FPCSrcDir := '';
    if SysUtils.FindFirst(IDEDir + 'fpc\*', faDirectory, SR) = 0 then
    try
      repeat
        Dir := IDEDir + 'fpc\' + SR.Name + '\source';
        if (SR.Name <> '.') and (SR.Name <> '..') and DirectoryExists(Dir) then
          FPCSrcDir := Dir;
      until SysUtils.FindNext(SR) <> 0;
    finally
      SysUtils.FindClose(SR);
    end;
  end;

  if FPCSrcDir = '' then
    Exit;
  FPCSrcDir := IncludeTrailingPathDelimiter(FPCSrcDir);

  for I := Low(RtlDirs) to High(RtlDirs) do
    AddDir(FPCSrcDir + RtlDirs[I]);
  {$IFDEF CPU64}
  AddDir(FPCSrcDir + 'rtl\win64');
  {$ELSE}
  AddDir(FPCSrcDir + 'rtl\win32');
  {$ENDIF}
  for I := Low(PackageDirs) to High(PackageDirs) do
    AddDir(FPCSrcDir + 'packages\' + PackageDirs[I] + '\src');
end;
{$ENDIF}

{$IFNDEF FPC}
function GetWordAtCursor(DeltaCharPosition: Integer): TStringPosition;
const
  strIdentChars = ['a'..'z', 'A'..'Z', '_', '0'..'9'];
var
  SourceEditor: IOTASourceEditor;
  EditPos: TOTAEditPos;
  iPosition: Integer;
  Content: TStringList;
  ContentTxt: string;
begin
  try
    ContentTxt := '';
    SourceEditor := ActiveSourceEditor;
    EditPos := SourceEditor.EditViews[0].CursorPos;
    Content := TStringList.Create;
    try
      Content.Text := EditorAsString(SourceEditor);
      ContentTxt := Content[Pred(EditPos.Line)];
      iPosition := EditPos.Col + DeltaCharPosition;
      if (iPosition > 0) And (Length(ContentTxt) >= iPosition) and CharInSet(ContentTxt[iPosition], strIdentChars) then
      begin
        while (iPosition > 1) And (CharInSet(ContentTxt[Pred(iPosition)], strIdentChars)) do
          Dec(iPosition);
        Delete(ContentTxt, 1, Pred(iPosition));
        iPosition := 1;
        while CharInSet(ContentTxt[iPosition], strIdentChars) do
          Inc(iPosition);
        Delete(ContentTxt, iPosition, Length(ContentTxt) - iPosition + 1);
        if CharInSet(ContentTxt[1], ['0'..'9']) then
          ContentTxt := '';
      end
      else
        ContentTxt := '';

      Result.Value := ContentTxt;
      Result.Line := EditPos.Line;
    finally
      Content.Free;
    end;
  except
    on E: exception do begin
      Result.Value := '';
      Result.Line := -1;
    end;
  end;

  if (DeltaCharPosition = 0) and (Result.Value = '') then
    Result := GetWordAtCursor(-1);
end;
{$ELSE}
function GetWordAtCursor(DeltaCharPosition: Integer): TStringPosition;
const
  strIdentChars = ['a'..'z', 'A'..'Z', '_', '0'..'9'];
var
  SourceEditor: IOTASourceEditor;
  CurPos: TPoint;
  iPosition: Integer;
  ContentTxt: string;
begin
  Result.Value := '';
  Result.Line := -1;
  try
    SourceEditor := ActiveSourceEditor;
    if SourceEditor = nil then
      Exit;
    CurPos := SourceEditor.CursorTextXY;
    if (CurPos.Y < 1) or (CurPos.Y > SourceEditor.Lines.Count) then
      Exit;
    ContentTxt := SourceEditor.Lines[CurPos.Y - 1];
    Result.Line := CurPos.Y;
    iPosition := CurPos.X + DeltaCharPosition;
    if (iPosition > 0) and (Length(ContentTxt) >= iPosition) and CharInSet(ContentTxt[iPosition], strIdentChars) then
    begin
      while (iPosition > 1) and (CharInSet(ContentTxt[Pred(iPosition)], strIdentChars)) do
        Dec(iPosition);
      Delete(ContentTxt, 1, Pred(iPosition));
      iPosition := 1;
      while (iPosition <= Length(ContentTxt)) and (CharInSet(ContentTxt[iPosition], strIdentChars)) do
        Inc(iPosition);
      Delete(ContentTxt, iPosition, Length(ContentTxt) - iPosition + 1);
      if CharInSet(ContentTxt[1], ['0'..'9']) then
        ContentTxt := '';
    end
    else
      ContentTxt := '';

    Result.Value := ContentTxt;
  except
    on E: exception do begin
      Result.Value := '';
      Result.Line := -1;
    end;
  end;

  if (DeltaCharPosition = 0) and (Result.Value = '') then
    Result := GetWordAtCursor(-1);
end;
{$ENDIF}

{$IFNDEF FPC}
function GetSelectedTextFromContext(Context: IOTAKeyContext): TStringPosition;
var
  Editor: IOTAEditBuffer;
  CurSourceEditor: IOTASourceEditor;
begin
  CurSourceEditor := ActiveSourceEditor;
  Result.Line := CurSourceEditor.EditViews[0].CursorPos.Line;
  Result.Value := '';
  if Context = nil then
    Exit;

  Editor := Context.EditBuffer;
  if Editor = nil then
    Exit;

  Result.Value := Trim(Editor.EditBlock.Text);
end;
{$ENDIF}

{$IFNDEF FPC}
function GetCurrentProject: IOTAProject;
var
  ModServices: IOTAModuleServices;
  Module: IOTAMOdule;
  Project: IOTAProject;
  ProjectGroup: IOTAProjectGroup;
  i: Integer;
begin
  Result := nil;
  ModServices := BorlandIDEServices as IOTAModuleServices;
  for i := 0 to ModServices.ModuleCount - 1 do begin
    Module := ModServices.Modules[i];
    if Supports(Module, IOTAProjectGroup, ProjectGroup) then begin
      Result := ProjectGroup.ActiveProject;
      Exit;
    end
    else if Supports(Module, IOTAProject, Project) then begin // In the case of unbound packages, return the 1st
      if Result = nil then
        Result := Project;
    end;
  end;
end;

// Credits to GXExperts
function GxOtaGetCurrentModule: IOTAMOdule;
var
  ModuleServices: IOTAModuleServices;
begin
  ModuleServices := BorlandIDEServices as IOTAModuleServices;
  Assert(Assigned(ModuleServices));
  Result := ModuleServices.CurrentModule;
end;

// Credits to GXExperts
function GxOtaGetFileEditorForModule(Module: IOTAMOdule; Index: Integer): IOTAEditor;
begin
  Assert(Assigned(Module));
  Result := Module.GetModuleFileEditor(Index);
end;

// Credits to GXExperts
function GxOtaGetSourceEditorFromModule(Module: IOTAMOdule; const FileName: string = ''): IOTASourceEditor;
var
  i: Integer;
  IEditor: IOTAEditor;
  ISourceEditor: IOTASourceEditor;
begin
  Result := nil;
  if not Assigned(Module) then
    Exit;

  for i := 0 to Module.GetModuleFileCount - 1 do begin
    IEditor := GxOtaGetFileEditorForModule(Module, i);

    if Supports(IEditor, IOTASourceEditor, ISourceEditor) then begin
      if Assigned(ISourceEditor) then begin
        if (FileName = '') or SameFileName(ISourceEditor.FileName, FileName) then begin
          Result := ISourceEditor;
          Break;
        end;
      end;
    end;
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
function OtaGetCurrentSourceEditor: IOTASourceEditor;
var
  LEditorServices: IOTAEditorServices;
  LEditBuffer: IOTAEditBuffer;
begin
  Result := nil;

  LEditorServices := (BorlandIDEServices as IOTAEditorServices);
  LEditBuffer := LEditorServices.TopBuffer;

  if Assigned(LEditBuffer) and (LEditBuffer.FileName <> '') then
    Result := GxOtaGetSourceEditorFromModule(GxOtaGetCurrentModule, LEditBuffer.FileName);

  if Result = nil then
    Result := GxOtaGetSourceEditorFromModule(GxOtaGetCurrentModule);

end;
{$ELSE}
function OtaGetCurrentSourceEditor: IOTASourceEditor;
begin
  Result := nil;
  if SourceEditorManagerIntf <> nil then
    Result := SourceEditorManagerIntf.ActiveEditor;
end;
{$ENDIF}

{$IFNDEF FPC}
function GetEditView(var ASourceEditor: IOTASourceEditor; var AEditView: IOTAEditView): boolean;
begin
  Result := False;
  ASourceEditor := OtaGetCurrentSourceEditor;
  if not Assigned(ASourceEditor) then
    Exit;
  AEditView := ASourceEditor.GetEditView(0);
  Result := Assigned(AEditView);
end;
{$ENDIF}

{$IFDEF FPC}
function IsProjectOpened: Boolean;
begin
  Result := (LazarusIDE <> nil) and (LazarusIDE.ActiveProject <> nil);
end;
{$ENDIF}

{$IFNDEF FPC}
type
  TBrowserInformation = record
    Name: String;
    Path: String;
    Version: String;
  end;

function GetDefaultBrowser: TBrowserInformation;
var
  tmp: PChar;
  res: PChar;

begin
  tmp := StrAlloc(255);
  res := StrAlloc(255);
  try
    GetTempPath(255, tmp);
    FileClose(FileCreate(tmp + 'htmpl.htm'));
    FindExecutable('htmpl.htm', tmp, res);
    Result.Name := ExtractFileName(res);
    Result.Path := ExtractFilePath(res);
    System.SysUtils.DeleteFile(tmp + 'htmpl.htm');
  finally
    StrDispose(tmp);
    StrDispose(res);
  end;
end;
{$ENDIF}

{$IFNDEF FPC}
function EditorAsString(SourceEditor: IOTASourceEditor): string;
const
  iBufferSize: Integer = 1024;
Var
  Reader: IOTAEditReader;
  iRead: Integer;
  iPosition: Integer;
  strBuffer: AnsiString;
  RawText: RawByteString;
begin
  Result := '';
  RawText := '';

  Reader := SourceEditor.CreateReader;
  try
    iPosition := 0;
    repeat
      SetLength(strBuffer, iBufferSize);
      iRead := Reader.GetText(iPosition, PAnsiChar(strBuffer), iBufferSize);
      SetLength(strBuffer, iRead);
      // The editor buffer is UTF-8: keep the raw bytes and convert once at
      // the end (a multi-byte char may be cut between two blocks).
      RawText := RawText + RawByteString(strBuffer);
      Inc(iPosition, iRead);
    until iRead < iBufferSize;
  finally
    Reader := Nil;
  end;
  Result := UTF8ToString(RawText);
end;
{$ELSE}
function EditorAsString(SourceEditor: IOTASourceEditor): string;
begin
  if SourceEditor = nil then
    Result := ''
  else
    Result := SourceEditor.Lines.Text;
end;
{$ENDIF}

{$IFNDEF FPC}
function LongPathName(const ShortPathName: string): string;
var
  PIDL: PItemIDList;
  Desktop: IShellFolder;
  WidePathName: WideString;
  PathBuffer: string;
begin
  Result := ShortPathName;
  if Succeeded(SHGetDesktopFolder(Desktop)) then begin
    WidePathName := ShortPathName;
    if Succeeded(Desktop.ParseDisplayName(0, nil, PWideChar(WidePathName), ULONG(nil^), PIDL, ULONG(nil^))) then

      try
        SetLength(PathBuffer, MAX_PATH);
        SHGetPathFromIDList(PIDL, PChar(PathBuffer));
        Result := PChar(PathBuffer);

      finally
        CoTaskMemFree(PIDL);
      end;
  end;
end;
{$ENDIF}

function GetEnvVarValue(const AVarName: string): string;
var
  LBufSize: Integer;
begin
  LBufSize := GetEnvironmentVariable(PChar(AVarName), nil, 0);
  if LBufSize > 0 then begin
    SetLength(Result, LBufSize - 1);
    GetEnvironmentVariable(PChar(AVarName), PChar(Result), LBufSize);
  end
  else
    Result := '';
end;

function GetVolumeLabel(const DriveChar: string): string;
var
  NotUsed: DWORD;
  VolumeFlags: DWORD;
  VolumeSerialNumber: DWORD;
  Buf: array[0..MAX_PATH] of Char;
begin
  GetVolumeInformation(PChar(DriveChar), Buf, MAX_PATH, @VolumeSerialNumber, NotUsed, VolumeFlags, nil, 0);

  SetString(Result, Buf, StrLen(Buf)); { Set return result }
  Result := AnsiUpperCase(Result);
end;

{$IFDEF FPC}
function BrowseURL(const URL: string): boolean;
begin
  OpenURL(URL);
  Result := True;
end;
{$ELSE}
function BrowseURL(const URL: string): boolean;
var
  LBrowserInformation: TBrowserInformation;
begin
  LBrowserInformation := GetDefaultBrowser;
  Result :=
      ShellExecute(0, 'open', PChar(LBrowserInformation.Path + LBrowserInformation.Name), PChar(URL), nil, SW_SHOW)
          > 32;
end;
{$ENDIF}

{$IFNDEF FPC}
procedure RegisterIDEThemeForm(AClass: TCustomFormClass);
var
  Theming: IOTAIDEThemingServices;
begin
  try
    if Supports(BorlandIDEServices, IOTAIDEThemingServices, Theming) then
    begin
      Theming.RegisterFormClass(AClass);
      Logger.Info('RegisterIDEThemeForm: %s registered', [AClass.ClassName]);
    end
    else
      Logger.Info('RegisterIDEThemeForm: theming services unavailable (%s)', [AClass.ClassName]);
  except
    on E: Exception do
      Logger.Error('RegisterIDEThemeForm(%s): %s', [AClass.ClassName, E.Message]);
  end;
end;

type
  TControlFontAccess = class(TControl);

procedure RestoreIDEThemeFonts(AForm: TForm);
var
  I: Integer;
  Box: TCustomGroupBox;
begin
  // The IDE theme gives every group box a larger "header" font, and it is
  // (re)applied when the registered form is shown. The caption then covers
  // the first control of the group: put back the form font on them.
  for I := 0 to AForm.ComponentCount - 1 do
    if AForm.Components[I] is TCustomGroupBox then
    begin
      Box := TCustomGroupBox(AForm.Components[I]);
      if not TControlFontAccess(Box).ParentFont then
      begin
        Logger.Debug('RestoreIDEThemeFonts: %s.%s font %s %d -> parent',
          [AForm.ClassName, Box.Name, TControlFontAccess(Box).Font.Name,
           TControlFontAccess(Box).Font.Size]);
        TControlFontAccess(Box).ParentFont := True;
      end;
    end;
end;

procedure ApplyIDETheme(AForm: TForm);
var
  Theming: IOTAIDEThemingServices;
  DesignFont: TFont;
begin
  try
    if not (Supports(BorlandIDEServices, IOTAIDEThemingServices, Theming) and
      Theming.IDEThemingEnabled) then
      Exit;
    // ApplyTheme also swaps in the IDE font: keep the colors, restore the
    // font the layout was designed with.
    DesignFont := TFont.Create;
    try
      DesignFont.Assign(AForm.Font);
      Theming.ApplyTheme(AForm);
      AForm.Font.Assign(DesignFont);
    finally
      DesignFont.Free;
    end;
    RestoreIDEThemeFonts(AForm);
  except
    on E: Exception do
      Logger.Error('ApplyIDETheme(%s): %s', [AForm.ClassName, E.Message]);
  end;
end;

procedure FixIDEThemeOnShow(AForm: TForm);
begin
  RestoreIDEThemeFonts(AForm);
  // Once more after the IDE finishes styling the form being shown.
  TThread.ForceQueue(nil,
    procedure
    var
      I: Integer;
    begin
      // The form may be gone by then.
      for I := 0 to Screen.FormCount - 1 do
        if Screen.Forms[I] = AForm then
        begin
          RestoreIDEThemeFonts(AForm);
          Exit;
        end;
    end);
end;
{$ENDIF}

initialization

  PathUserDir := GetEnvVarValue('APPDATA') + '\RfUtils';
  CreateDir(PathUserDir);

end.