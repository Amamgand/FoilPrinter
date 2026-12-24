@echo off
setlocal
title Foil Print - Canon iX6850 setup
cd /d "%~dp0"

REM --- self-elevate to admin (creating a printer queue needs it) ---
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo Requesting administrator rights (UAC)...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

:menu
cls
echo ==============================================
echo    Foil Print  -  Canon iX6850 (network queue)
echo ==============================================
echo   1. Create the "Foil Print" printer queue
echo   2. Open Foil Print settings  (one-time setup)
echo   3. Remove the Foil Print queue
echo   4. Exit
echo ==============================================
set /p choice="Choose: "
if "%choice%"=="1" goto create
if "%choice%"=="2" goto settings
if "%choice%"=="3" goto remove
if "%choice%"=="4" exit /b
goto menu

:create
echo.
echo Creating queue "Foil Print"  ^(driver: Canon iX6800 series, port: CNBJNP_A4F01F3F662A^)...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-Printer -Name 'Foil Print' -DriverName 'Canon iX6800 series' -PortName 'CNBJNP_A4F01F3F662A'"
if %errorlevel% neq 0 (
  echo.
  echo FAILED to create the queue - see message above.
) else (
  echo.
  echo Queue created. Now choose option 2 and apply the foil settings once.
)
pause
goto menu

:settings
echo.
echo Applying foil settings to "Foil Print" (opens Canon dialog, verifies, saves)...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0set-foil-settings.ps1"
echo.
echo In the dialog set ONCE, then OK:
echo   [Main]  Media Type   : Photo Paper Pro  (or Glossy Photo Paper)
echo   [Main]  Print Quality: High  (or Custom, slider dragged fully to the slow/high end)
echo   [Main]  Grayscale Printing : ON (check box)
echo   [Color Options]  ICM / color matching : OFF  (keep pure black)
echo   [Page Setup]  Scaling 100%% ; mirror OFF (mirror in your app, not the driver)
echo   Extra if banding persists: Custom Settings -^> "Prevent paper abrasion" ON
pause
goto menu

:remove
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Remove-Printer -Name 'Foil Print' -ErrorAction SilentlyContinue"
echo Removed (if it existed).
pause
goto menu
