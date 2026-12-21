unit uInstaller;

interface

uses
  ShellAPI, Windows, SysUtils, uDelphiInstallationCheck, Registry,
  System.IOUtils, System.Types;

type
  TRetProcedure = procedure(Desc: string) of object;

  TInstaller = class(TObject)
  private
    const
      // The package uses LIBSUFFIX/version: RFindUnit290.1.0.bpl, etc.
      BPL_MASK = 'RFindUnit*.bpl';
      RSVARS_FILENAME = 'rsvars.bat';
    var
      FCallBackProc: TRetProcedure;
      FDelphiBplOutPut, FDelphiBinPath, FCurPath, FOutPutDir, FDelphiDesc,
      FUserAppDirFindUnit: string;
      FReg, FRegPacks: string;
      FDelphiVersion: TDelphiVersions;
      FPackagePath: string;
      FBuiltBpl: string;

    procedure LoadPaths(DelphiDesc, DelphiPath: string);
    procedure CheckDelphiRunning;
    procedure CheckDpkExists;
    procedure RemoveCurCompiledBpl;
    procedure CompileProject;
    procedure RemoveOldDelphiBpl;
    procedure InstallBpl;
    procedure RegisterBpl;
    function FindBpl(const Dir: string): string;
  public
    constructor Create(DelphiDesc, DelphiPath: string);
    destructor Destroy; override;

    procedure Install(CallBackProc: TRetProcedure);
  end;

implementation

uses
  TlHelp32;

{ TInstaller }

function IsProcessRunning(const AExeFileName: string): Boolean;
var
  Continuar: BOOL;
  SnapshotHandle: THandle;
  Entry: TProcessEntry32;
begin
  Result := False;
  try
    SnapshotHandle := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    Entry.dwSize := SizeOf(Entry);
    Continuar := Process32First(SnapshotHandle, Entry);
    while Integer(Continuar) <> 0 do
    begin
      if ((UpperCase(ExtractFileName(Entry.szExeFile)) = UpperCase(AExeFileName)) or
        (UpperCase(Entry.szExeFile) = UpperCase(AExeFileName))) then
        Result := True;
      Continuar := Process32Next(SnapshotHandle, Entry);
    end;
    CloseHandle(SnapshotHandle);
  except
    Result := False;
  end;
end;

// Runs a command line and waits for it (no window). Returns the exit code.
function RunAndWait(const CmdLine, WorkDir: string): Cardinal;
var
  SI: TStartupInfo;
  PI: TProcessInformation;
  Cmd: string;
begin
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  SI.dwFlags := STARTF_USESHOWWINDOW;
  SI.wShowWindow := SW_HIDE;
  Cmd := CmdLine;
  UniqueString(Cmd);
  if not CreateProcess(nil, PChar(Cmd), nil, nil, False, CREATE_NO_WINDOW, nil,
    PChar(WorkDir), SI, PI) then
    RaiseLastOSError;
  try
    WaitForSingleObject(PI.hProcess, INFINITE);
    if not GetExitCodeProcess(PI.hProcess, Result) then
      Result := Cardinal(-1);
  finally
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
  end;
end;

procedure TInstaller.CheckDelphiRunning;
begin
  FCallBackProc('Checking if there is a Delphi instance running...');
  if IsProcessRunning('bds.exe') then
    raise Exception.Create('Close all your Delphi instances before installing.');
end;

procedure TInstaller.CheckDpkExists;
begin
  FCallBackProc('Checking if the package project exists...');
  if not FileExists(FPackagePath) then
    raise Exception.Create('The package project was not found: ' + FPackagePath);
end;

function TInstaller.FindBpl(const Dir: string): string;
var
  Files: TStringDynArray;
begin
  Result := '';
  if not TDirectory.Exists(Dir) then
    Exit;
  Files := TDirectory.GetFiles(Dir, BPL_MASK);
  if Length(Files) > 0 then
    Result := Files[0];
end;

procedure TInstaller.CompileProject;
const
  BUILD_CMDLINE = 'cmd.exe /c call "%s" && msbuild "%s" /t:Build /p:Config=Release /p:Platform=Win32 ' +
    '/p:DCC_BplOutput="%s" /p:DCC_DcpOutput="%s" /p:DCC_DcuOutput="%s" > "%s" 2>&1';
var
  Cmd, LogFile, OutDir: string;
  ExitCode: Cardinal;
begin
  FCallBackProc('Compiling project (this may take a minute)...');
  OutDir := ExcludeTrailingPathDelimiter(FOutPutDir);
  LogFile := FOutPutDir + 'build.log';
  ForceDirectories(FOutPutDir + 'dcu');
  Cmd := Format(BUILD_CMDLINE, [
    FDelphiBinPath + RSVARS_FILENAME,
    FPackagePath,
    OutDir, OutDir, OutDir + '\dcu',
    LogFile]);

  ExitCode := RunAndWait(Cmd, ExtractFilePath(FPackagePath));
  FBuiltBpl := FindBpl(FOutPutDir);
  if (ExitCode <> 0) or (FBuiltBpl = '') then
    raise Exception.Create('Could not compile the package. See the build log: ' + LogFile);
end;

constructor TInstaller.Create(DelphiDesc, DelphiPath: string);
begin
  FDelphiDesc := DelphiDesc;
  FDelphiVersion := TDelphiInstallationCheck.GetDelphiVersionByName(FDelphiDesc);
  LoadPaths(DelphiDesc, DelphiPath);
end;

destructor TInstaller.Destroy;
begin
  inherited;
end;

procedure TInstaller.Install(CallBackProc: TRetProcedure);
begin
  FCallBackProc := CallBackProc;

  CheckDelphiRunning;
  CheckDpkExists;
  RemoveCurCompiledBpl;
  CompileProject;
  RemoveOldDelphiBpl;
  InstallBpl;
  RegisterBpl;
  FCallBackProc('Done. Start Delphi: the plugin is in Tools > RFindUnit.');
end;

procedure TInstaller.InstallBpl;
var
  Target: string;
begin
  FCallBackProc('Installing new version...');
  Target := FDelphiBplOutPut + ExtractFileName(FBuiltBpl);
  if not Windows.CopyFile(PChar(FBuiltBpl), PChar(Target), False) then
    raise Exception.Create('Could not install: ' + Target + '. ' + SysErrorMessage(GetLastError));
end;

procedure TInstaller.LoadPaths(DelphiDesc, DelphiPath: string);
begin
  FDelphiBinPath := ExtractFilePath(DelphiPath);
  FCurPath := ExtractFilePath(ParamStr(0));

  FDelphiBplOutPut := GetEnvironmentVariable('public') + '\Documents\RAD Studio\RFindUnit\' + DelphiDesc + '\bpl\';
  FUserAppDirFindUnit := GetEnvironmentVariable('appdata') + '\DelphiFindUnit\';
  FOutPutDir := FCurPath + 'build\' + TDelphiInstallationCheck.GetDelphiNameByVersion(FDelphiVersion) + '\';
  // Installer.exe may run from <repo>\Installer or from the repo root.
  FPackagePath := FCurPath + 'Packages\' + TDelphiInstallationCheck.GetDelphiDpkFromVersion(FDelphiVersion);
  if not FileExists(FPackagePath) then
    FPackagePath := TDirectory.GetParent(ExcludeTrailingPathDelimiter(FCurPath)) + '\Packages\' +
      TDelphiInstallationCheck.GetDelphiDpkFromVersion(FDelphiVersion);

  ForceDirectories(FUserAppDirFindUnit);
  ForceDirectories(FDelphiBplOutPut);
  ForceDirectories(FOutPutDir);

  FReg := TDelphiInstallationCheck.GetDelphiRegPathFromVersion(FDelphiVersion);
  FRegPacks := FReg + '\Known Packages';
end;

procedure TInstaller.RegisterBpl;
var
  Reg: TRegistry;
begin
  FCallBackProc('Registering package...');

  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if not Reg.OpenKey(FRegPacks, True) then
      raise Exception.Create('Could not open the registry key: ' + FRegPacks);
    Reg.WriteString(FDelphiBplOutPut + ExtractFileName(FBuiltBpl), 'RFindUnit');
    Reg.CloseKey;
  finally
    Reg.Free;
  end;
end;

procedure TInstaller.RemoveCurCompiledBpl;
var
  Old: string;
begin
  FCallBackProc('Removing old build...');
  for Old in TDirectory.GetFiles(FOutPutDir, BPL_MASK) do
    if not DeleteFile(Old) then
      raise Exception.Create('Could not remove file: ' + Old);
end;

procedure TInstaller.RemoveOldDelphiBpl;
var
  Old: string;
  Reg: TRegistry;
begin
  FCallBackProc('Uninstalling old version...');
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    for Old in TDirectory.GetFiles(FDelphiBplOutPut, BPL_MASK) do
    begin
      if Reg.OpenKey(FRegPacks, False) then
      begin
        if Reg.ValueExists(Old) then
          Reg.DeleteValue(Old);
        Reg.CloseKey;
      end;
      if not DeleteFile(Old) then
        raise Exception.Create('Could not uninstall old version: ' + Old);
    end;
  finally
    Reg.Free;
  end;
end;

end.
