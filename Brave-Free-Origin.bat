@echo off
setlocal
cd /d "%~dp0"

:: Request Administrator privileges cleanly so Apply/Restore work in 1 click
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)

powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\windows\Brave-Free-Origin-GUI.ps1"
if %errorlevel% neq 0 pause
