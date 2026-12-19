@echo off
setlocal
:menu
echo.
echo    AFTERGLOW / ACID
echo    1  Next wallpaper and palette
echo    2  Shuffle palette and Start only
echo    3  Saturn-only mode on/off
echo    4  Static mode on/off
echo    5  Popup artwork on/off
echo    6  Pin current palette and animation
echo    7  Resume automatic rotation
echo    8  Status
echo    9  Exit
choice /c 123456789 /n /m "Select [1-9] "
set "idx=%errorlevel%"
if "%idx%"=="9" exit /b
set "mode=Check"
if "%idx%"=="1" set "mode=Next"
if "%idx%"=="2" set "mode=Shuffle"
if "%idx%"=="3" set "mode=Saturn"
if "%idx%"=="4" set "mode=Switch"
if "%idx%"=="5" set "mode=Popups"
if "%idx%"=="6" set "mode=Pin"
if "%idx%"=="7" set "mode=Resume"
powershell.exe -NoProfile -File "%~dp0Afterglow.ps1" %mode%
goto menu
