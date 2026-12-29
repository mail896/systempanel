@echo off
title Systempanel
echo.
if not exist "%~dp0dateien\start.ps1" goto packen
echo %date% %time% INSTALLIEREN gestartet >>"%~dp0protokoll-start.txt" 2>nul
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0dateien\start.ps1" -Was einrichten
if not errorlevel 1 goto ende
echo.
echo   Es hat nicht geklappt. Bitte ein Foto oder den Text dieses Fensters schicken,
echo   dazu die Dateien "protokoll-start.txt" und "Systempanel-Diagnose.txt", falls vorhanden.
goto ende
:packen
echo   Bitte zuerst die ZIP-Datei ganz entpacken: Rechtsklick auf die ZIP, "Alle extrahieren".
echo   Danach INSTALLIEREN aus dem entpackten Ordner starten.
:ende
echo.
pause
