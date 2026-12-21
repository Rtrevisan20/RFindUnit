program RFindUnitTests;

// RFindUnit unit tests on Delphi (DUnit, console): build and run with
// run-tests-delphi.cmd. Exit code 0 = all passed.

{$APPTYPE CONSOLE}

uses
  TextTestRunner,
  TestHDFindUnit in 'TestHDFindUnit.pas';

begin
  TextTestRunner.RunRegisteredTests(rxbHaltOnFailures);
end.
