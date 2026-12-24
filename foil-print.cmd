@echo off
setlocal
title Foil Print - Canon iX6850
if "%~1"=="" (
  echo Drag a PDF or image file (PNG/TIFF/JPG) onto foil-print.cmd
  echo to print it to the "Foil Print" queue with the foil settings.
  echo It prints silently with that queue's defaults - no settings dialog.
  pause
  exit /b
)
powershell -NoProfile -Command "Start-Process -FilePath '%~f1' -Verb PrintTo -ArgumentList 'Foil Print'"
exit /b
