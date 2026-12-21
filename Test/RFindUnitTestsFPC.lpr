program RFindUnitTestsFPC;

// RFindUnit unit tests on FPC: build and run with run-tests-fpc.cmd.
// Exit code 0 = all passed.

{$MODE DELPHI}

uses
  Classes,
  SysUtils,
  fpcunit,
  testregistry,
  TestHDFindUnit;

var
  Results: TTestResult;
  I: Integer;
  F: TTestFailure;
begin
  Results := TTestResult.Create;
  try
    GetTestRegistry.Run(Results);
    for I := 0 to Results.Failures.Count - 1 do
    begin
      F := TTestFailure(Results.Failures[I]);
      WriteLn('FAIL  ', F.AsString, ': ', F.ExceptionMessage);
    end;
    for I := 0 to Results.Errors.Count - 1 do
    begin
      F := TTestFailure(Results.Errors[I]);
      WriteLn('ERROR ', F.AsString, ': ', F.ExceptionClassName, ' ', F.ExceptionMessage);
    end;
    WriteLn(Format('%d tests, %d failures, %d errors',
      [Results.RunTests, Results.NumberOfFailures, Results.NumberOfErrors]));
    if (Results.NumberOfFailures > 0) or (Results.NumberOfErrors > 0) then
      ExitCode := 1;
  finally
    Results.Free;
  end;
end.
