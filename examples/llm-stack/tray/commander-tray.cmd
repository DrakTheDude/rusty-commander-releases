@echo off
REM Launch Commander LLM tray without leaving a console window open.
start "" /b powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0commander-tray.ps1"
