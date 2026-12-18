@echo off
setlocal EnableExtensions
title CCBoingBallScreensaver

rem ===========================================================================
rem  CCBoingBallScreensaver.cmd  -  install / uninstall / start / settings
rem  Place this file next to CCBoingBallScreensaver.scr and run it.
rem  https://github.com/citrocom/CCBoingBallScreensaver
rem  Based on the original BoingBallSaver by Sinphaltimus (MIT);
rem  helper by Markus Debus, CITRO Computer.
rem
rem  Usage:  CCBoingBallScreensaver.cmd [install | uninstall | start | settings]
rem          (no argument -> interactive menu)
rem  install / uninstall copy to / remove from System32 and need admin rights;
rem  the script elevates itself automatically. start runs a full-screen test;
rem  settings opens the configuration dialog.
rem ===========================================================================

rem --- Name used in System32 (clean name shown in the Screen Saver list) ---
set "DEST=%SystemRoot%\System32\CCBoingBallScreensaver.scr"
rem --- Name used up to v2.5.x (removed on install / uninstall) ---
set "OLDDEST=%SystemRoot%\System32\BoingBallSaver.scr"

rem --- Detect Windows architecture (64-bit if AMD64/ARM64 or running under WOW64) ---
set "ARCH=x86"
if /i "%PROCESSOR_ARCHITECTURE%"=="AMD64" set "ARCH=x64"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "ARCH=x64"
if defined PROCESSOR_ARCHITEW6432 set "ARCH=x64"

rem --- Pick the .scr matching this Windows; fall back to any .scr next to the script ---
set "SRC="
if exist "%~dp0CCBoingBallScreensaver_%ARCH%.scr" set "SRC=%~dp0CCBoingBallScreensaver_%ARCH%.scr"
if not defined SRC for %%F in ("%~dp0*.scr") do if not defined SRC set "SRC=%%~fF"

set "ACTION=%~1"
if not defined ACTION goto menu
goto dispatch

:menu
cls
echo ============================================
echo    CCBoingBallScreensaver
echo ============================================
echo.
echo    [1]  Install      (to System32, admin rights)
echo    [2]  Uninstall    (from System32, admin rights)
echo    [3]  Start        (full-screen test)
echo    [4]  Settings     (configuration dialog)
echo    [5]  Exit
echo.
set "ACTION="
set /p "CH=Choice [1-5]: "
if "%CH%"=="1" set "ACTION=install"
if "%CH%"=="2" set "ACTION=uninstall"
if "%CH%"=="3" set "ACTION=start"
if "%CH%"=="4" set "ACTION=settings"
if "%CH%"=="5" goto :eof
if not defined ACTION goto menu

:dispatch
if /i "%ACTION%"=="install"   goto needadmin
if /i "%ACTION%"=="uninstall" goto needadmin
if /i "%ACTION%"=="start"     goto do_start
if /i "%ACTION%"=="settings"  goto do_settings
if /i "%ACTION%"=="config"    goto do_settings
echo Unknown action: %ACTION%
goto end

:needadmin
net session >nul 2>&1
if not errorlevel 1 goto admin_ok
echo This action requires administrator rights - relaunching elevated...
powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath '%~f0' -ArgumentList '%ACTION%'"
goto :eof

:admin_ok
if /i "%ACTION%"=="install"   goto do_install
if /i "%ACTION%"=="uninstall" goto do_uninstall
goto end

:do_install
if not defined SRC (
  echo ERROR: no .scr file found next to this script.
  goto end
)
echo Installing:
echo    from "%SRC%"
echo    to   "%DEST%"
copy /y "%SRC%" "%DEST%" >nul
if errorlevel 1 (
  echo ERROR while copying.
  goto end
)
call :remove_old
call :switch_active
echo.
echo Done. Select "CCBoingBallScreensaver" in the Screen Saver settings.
echo Settings: run this script and choose [4], or right-click the .scr and choose Configure.
goto end

:do_uninstall
call :remove_old
if not exist "%DEST%" (
  echo Not installed (no file in System32).
  goto end
)
echo Removing "%DEST%" ...
del /f /q "%DEST%" >nul 2>&1
if exist "%DEST%" (
  echo ERROR: could not delete the file (is the screensaver still running?).
  goto end
)
echo Uninstalled.
goto end

:do_start
call :resolve_run || goto end
echo Starting full-screen test - move the mouse or press a key to exit ...
"%RUN%" /s
goto end

:do_settings
call :resolve_run || goto end
echo Opening settings ...
"%RUN%" /c
goto end

rem --- remove a copy installed under the old name (v2.5.x and earlier) ---
:remove_old
if not exist "%OLDDEST%" exit /b 0
echo Removing old version "%OLDDEST%" ...
del /f /q "%OLDDEST%" >nul 2>&1
if exist "%OLDDEST%" echo WARNING: could not delete the old file (is the screensaver still running?).
exit /b 0

rem --- if the old file was the active screen saver, switch to the new one ---
rem     (HKCU of the account running this script, i.e. the elevated account)
:switch_active
reg query "HKCU\Control Panel\Desktop" /v SCRNSAVE.EXE 2>nul | findstr /i /c:"BoingBallSaver.scr" /c:"BOINGB~" >nul
if errorlevel 1 exit /b 0
reg add "HKCU\Control Panel\Desktop" /v SCRNSAVE.EXE /t REG_SZ /d "%DEST%" /f >nul
echo Active screen saver switched to the new version.
exit /b 0

rem --- pick the installed copy if present, else the local .scr ---
:resolve_run
set "RUN=%DEST%"
if not exist "%RUN%" set "RUN=%SRC%"
if not defined RUN (
  echo No .scr found.
  exit /b 1
)
if not exist "%RUN%" (
  echo No .scr found.
  exit /b 1
)
exit /b 0

:end
echo.
pause
endlocal
