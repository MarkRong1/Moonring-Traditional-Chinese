@echo off
chcp 65001 >nul
setlocal

set "SCRIPT_DIR=%~dp0"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%restore_to_english.ps1"
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [還原失敗] 請查看上方錯誤訊息。
    pause
    exit /b %EXIT_CODE%
)

endlocal

