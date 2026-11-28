@echo off
setlocal
cd /d "%~dp0"

:: Request Administrator privileges cleanly (handles spaces/parentheses in paths)
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath \"%~f0\" -Verb RunAs"
    exit /b 0
)

powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -LiteralPath '%~dp0' -Recurse -File | Unblock-File -ErrorAction SilentlyContinue; & '%~dp0scripts\windows\BraveClean-GUI.ps1'"
if %errorlevel% neq 0 (
    echo.
    echo [ERROR] BraveClean GUI exited with code %errorlevel%.
    pause
)
