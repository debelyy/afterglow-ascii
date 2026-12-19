@echo off
setlocal
cd /d "%~dp0"
where cl.exe >nul 2>nul || (echo Run from an x64 Developer Command Prompt with the MSVC C++ tools. & exit /b 1)
cl.exe /nologo /std:c++17 /EHsc /O2 /MT /utf-8 CpuRam.cpp /Fe:CpuRam.exe /link /SUBSYSTEM:WINDOWS /OPT:REF /OPT:ICF
exit /b %errorlevel%
