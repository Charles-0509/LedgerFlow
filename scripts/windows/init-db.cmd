@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0init-db.ps1"
exit /b %ERRORLEVEL%
