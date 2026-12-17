@echo off
chcp 65001 >nul
setlocal
set "APP_DIR=%~dp0app"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%APP_DIR%\server.ps1"
exit
