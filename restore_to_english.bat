@echo off
chcp 65001 >nul
setlocal

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore_to_english.ps1"
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [Deletion failed] Review the message above.
    pause
    exit /b %EXIT_CODE%
)

echo.
pause
endlocal
