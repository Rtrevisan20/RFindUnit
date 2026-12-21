@echo off
rem Builds and runs the RFindUnit tests with FPC.
rem Uso: run-tests-fpc.cmd [caminho-do-fpc.exe]
setlocal
cd /d "%~dp0"
set "FPC=%~1"
if "%FPC%"=="" set "FPC=C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe"
if not exist lib\fpc mkdir lib\fpc
set "T=..\Thirdy"
"%FPC%" -Mdelphi -vew -FUlib\fpc -FE. -Fu..\src\Model -Fu..\src\Utils -Fu%T%\DelphiAST -Fu%T%\DelphiAST\SimpleParser -Fu%T%\Log4pascal -Fu%T%\DelphiAST\FreePascalSupport\FPC_StringBuilder\Src -Fi%T%\DelphiAST\SimpleParser -Fi%T%\DelphiAST RFindUnitTestsFPC.lpr
if errorlevel 1 exit /b 1
.\RFindUnitTestsFPC.exe
