@echo off
rem Builds and runs the RFindUnit tests with Delphi (DUnit).
rem Uso: run-tests-delphi.cmd [pasta-bin-do-delphi]
setlocal
cd /d "%~dp0"
set "BIN=%~1"
if "%BIN%"=="" set "BIN=C:\Program Files (x86)\Embarcadero\Studio\23.0\bin"
call "%BIN%\rsvars.bat"
if not exist lib\dcc mkdir lib\dcc
set "T=..\Thirdy"
dcc32 -Q -B -NSSystem;Xml;Data;Vcl;Winapi;System.Win -NUlib\dcc -E. -U..\src\Model;..\src\Utils;%T%\DelphiAST;%T%\DelphiAST\SimpleParser;%T%\Log4pascal;"%BDS%\source\DUnit\src" -I%T%\DelphiAST\SimpleParser;%T%\DelphiAST;"%BDS%\source\DUnit\src" RFindUnitTests.dpr
if errorlevel 1 exit /b 1
.\RFindUnitTests.exe
