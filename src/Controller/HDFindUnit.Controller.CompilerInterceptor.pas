unit HDFindUnit.Controller.CompilerInterceptor;

interface

uses
  ToolsAPI,
  HDFindUnit.Controller.EnvironmentController,
  HDFindUnit.Model.Settings,
  Log4Pascal,
  System.Classes,
  System.SysUtils,
  Winapi.Windows;

type
  TCompilerInterceptor = class(TNotifierObject, IOTANotifier, IOTAIDENotifier, IOTAIDENotifier50)
  protected
    class var FNotifierIndex: Integer;
    FEnvControl: TEnvironmentController;

    procedure FileNotification(NotifyCode: TOTAFileNotification; const FileName: string; var Cancel: Boolean);
    procedure BeforeCompile(const Project: IOTAProject; IsCodeInsight: Boolean; var Cancel: Boolean); overload;
    procedure AfterCompile(Succeeded: Boolean; IsCodeInsight: Boolean); overload;
    procedure BeforeCompile(const Project: IOTAProject; var Cancel: Boolean); overload;
    procedure AfterCompile(Succeeded: Boolean); overload;
  public
    constructor Create;

    procedure SetEnvControl(Env: TEnvironmentController);
  end;

  var
    CompilerInterceptor: TCompilerInterceptor;

  procedure Register;
  procedure CompilerInterceptorUnRegister;

implementation

procedure Register;
var
  Services: IOTAServices;
begin
  // Called by the IDE and by TRFindUnitMain: registered only once.
  if CompilerInterceptor <> nil then
    Exit;
  if not Supports(BorlandIDEServices, IOTAServices, Services) then
    Exit;

  CompilerInterceptor := TCompilerInterceptor.Create;
  CompilerInterceptor.FNotifierIndex := Services.AddNotifier(CompilerInterceptor);
end;

{ TCompilerInterceptor }

constructor TCompilerInterceptor.Create;
begin
  inherited;
  FNotifierIndex := -1;
end;

procedure TCompilerInterceptor.SetEnvControl(Env: TEnvironmentController);
begin
  FEnvControl := Env;
end;

procedure TCompilerInterceptor.AfterCompile(Succeeded, IsCodeInsight: Boolean);
begin
  // Auto Import: after a real build that failed (never on Code Insight,
  // which runs on every pause while typing - issue #73), import the units of
  // the undeclared identifiers already memorized. The build is not started
  // again: the user recompiles.
  Logger.Info('TCompilerInterceptor.AfterCompile: Succeeded=%s CodeInsight=%s Env=%s AutoImport=%s',
    [BoolToStr(Succeeded, True), BoolToStr(IsCodeInsight, True), BoolToStr(FEnvControl <> nil, True),
     BoolToStr(GlobalSettings.AutoImportEnabled, True)]);
  if Succeeded or IsCodeInsight then
    Exit;
  if (FEnvControl = nil) or not GlobalSettings.AutoImportEnabled then
    Exit;

  // Runs after the IDE finishes the compile notification (the editor must
  // not be changed from inside it).
  TThread.ForceQueue(nil,
    procedure
    begin
      if (CompilerInterceptor <> nil) and (CompilerInterceptor.FEnvControl <> nil) then
        CompilerInterceptor.FEnvControl.ImportMissingUnits(False);
    end);
end;

procedure TCompilerInterceptor.AfterCompile(Succeeded: Boolean);
begin
end;

procedure TCompilerInterceptor.BeforeCompile(const Project: IOTAProject; var Cancel: Boolean);
begin
  Cancel := False;
end;

procedure TCompilerInterceptor.BeforeCompile(const Project: IOTAProject; IsCodeInsight: Boolean; var Cancel: Boolean);
begin
  Cancel := False;
end;

procedure TCompilerInterceptor.FileNotification(NotifyCode: TOTAFileNotification; const FileName: string;
  var Cancel: Boolean);
begin
  Cancel := False;
end;

procedure CompilerInterceptorUnRegister;
var
  Services: IOTAServices;
begin
  if (CompilerInterceptor <> nil) and
     (CompilerInterceptor.FNotifierIndex > -1) and
     Supports(BorlandIDEServices, IOTAServices, Services) then
    Services.RemoveNotifier(CompilerInterceptor.FNotifierIndex);
  // The IDE held the last reference: the object is gone now.
  CompilerInterceptor := nil;
end;

initialization

finalization
  CompilerInterceptorUnRegister;

end.
