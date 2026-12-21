@echo off
rem RFindUnit - instala o pacote no Lazarus (reconstroi a IDE).
rem Uso: install-lazarus.cmd [pasta-do-lazarus] [opcoes extras do lazbuild, ex.: --pcp=C:\minhaconfig]
rem Feche o Lazarus antes de executar.
setlocal

set "LAZDIR=%~1"
if "%LAZDIR%"=="" set "LAZDIR=C:\lazarus"
set "LAZBUILD=%LAZDIR%\lazbuild.exe"
set "PKG=%~dp0..\Packages\Lazarus\HDFindUnit.Lazarus.lpk"

if not exist "%LAZBUILD%" (
  echo lazbuild.exe nao encontrado em "%LAZDIR%".
  echo Informe a pasta do Lazarus: install-lazarus.cmd C:\caminho\lazarus
  exit /b 1
)

tasklist /fi "imagename eq lazarus.exe" | find /i "lazarus.exe" >nul
if not errorlevel 1 (
  echo Feche o Lazarus antes de instalar.
  exit /b 1
)

echo [1/2] Compilando o pacote...
"%LAZBUILD%" %2 %3 "%PKG%"
if errorlevel 1 (
  echo Falha ao compilar o pacote.
  exit /b 1
)

echo [2/2] Registrando o pacote e reconstruindo a IDE (pode levar alguns minutos)...
"%LAZBUILD%" %2 %3 --add-package "%PKG%" --build-ide=
if errorlevel 1 (
  echo Falha ao reconstruir a IDE.
  exit /b 1
)

echo.
echo Pronto. Abra o Lazarus: os comandos ficam em Tools - RFindUnit.
exit /b 0
