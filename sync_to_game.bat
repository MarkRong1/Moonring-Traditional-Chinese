@echo off
chcp 65001 >nul
setlocal

:: 設定來源（目前 batch 檔所在資料夾）與目標（遊戲覆蓋目錄）
set "SRC=%~dp0"
set "DST=%AppData%\moonring"

echo ==========================================
echo  正在同步 Moonring 繁體中文化測試檔...
echo  來源: %SRC%
echo  目標: %DST%
echo ==========================================
echo.

:: 1. 複製根目錄下所有修改過的 .lua 與 .csv 檔案
robocopy "%SRC%." "%DST%" *.lua *.csv /XO /NJH /NJS /NDL

:: 2. 複製 assets 資料夾（字型檔等），排除未變動的舊檔
if exist "%SRC%assets" (
    robocopy "%SRC%assets" "%DST%\assets" /E /XO /NJH /NJS /NDL
)

:: 3. 複製 data 資料夾（對話與文本資料，複製 .lua 與 .csv 檔案）
if exist "%SRC%data" (
    robocopy "%SRC%data" "%DST%\data" *.lua *.csv /E /XO /NJH /NJS /NDL
)

echo.
echo [完成] 已將有修改的檔案同步至遊戲目錄！

:: 透過 Steam 協定啟動 Moonring (AppID: 2373630)
start "" "steam://rungameid/2373630"
