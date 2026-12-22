@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -File "%~dp0Setup.ps1"
if errorlevel 1 (
  echo Setup stopped. Check the message above or use README.md.
  pause
  exit /b 1
)
exit /b 0
