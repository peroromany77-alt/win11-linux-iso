@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0iso-parts"
echo Checking parts...
set MISSING=0
for /l %%i in (0,1,24) do (
  set "n=0%%i"
  set "n=!n:~-2!"
  if not exist "part.!n!" ( echo MISSING: part.!n! & set MISSING=1 )
)
if "%MISSING%"=="1" (
  echo.
  echo Some parts are missing. Download the whole repository as ZIP and try again.
  pause & exit /b 1
)
echo Joining into one ISO (about a minute)...
copy /b part.00+part.01+part.02+part.03+part.04+part.05+part.06+part.07+part.08+part.09+part.10+part.11+part.12+part.13+part.14+part.15+part.16+part.17+part.18+part.19+part.20+part.21+part.22+part.23+part.24 "%~dp0Win11-Linux-24.04-amd64.iso" >nul
if errorlevel 1 ( echo Join failed. & pause & exit /b 1 )
echo Verifying...
for /f "skip=1 tokens=* delims=" %%h in ('certutil -hashfile "%~dp0Win11-Linux-24.04-amd64.iso" SHA256') do ( set "H=%%h" & goto :got )
:got
set "H=%H: =%"
if /i "%H%"=="c7509357d73a7015c23fc4557e51f5f1a576b5bd9cd593b1fd013bb89604f243" (
  echo.
  echo DONE. ISO is OK: %~dp0Win11-Linux-24.04-amd64.iso
) else (
  echo.
  echo WARNING: file is damaged. Download the repository again.
)
pause
