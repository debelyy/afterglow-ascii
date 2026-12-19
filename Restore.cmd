@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Afterglow.ps1" Restore
set "result=%errorlevel%"
if not "%result%"=="0" echo Failed. Read the message above and see README.md.
pause
exit /b %result%
