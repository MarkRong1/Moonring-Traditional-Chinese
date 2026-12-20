# Moonring 繁體中文化補丁 (Traditional Chinese Localization)

本專案為獨立復古角色扮演遊戲 **《Moonring》**（Steam 版）的非官方繁體中文化補丁。
透過 LÖVE (Love2D) 引擎內建的存檔目錄優先讀取（Override）機制，無需修改或重新打包遊戲主程式 `Moonring.exe` 即可載入繁體中文介面與文本。

> [!WARNING]
> **翻譯品質聲明 / Translation Disclaimer**
> - 本補丁目前處於早期開發階段，**絕大部分文本皆透過 Google 翻譯與 AI 工具輔助生成，僅供參考**，可能存在語意不通、專有名詞未完全統一或語氣偏差之情況。
> - 若在遊玩過程中遇到嚴重影響理解的錯譯或顯示異常，歡迎透過 GitHub Issues 回報或協助修正。
> - *This patch is currently in early development. Most translated texts are machine-translated (via Google Translate / AI) for reference only and may contain inaccuracies.*

**適用遊戲版本**：`v0.0.958`（其他版本若更新了核心 `.lua` 腳本，可能導致部分選單或對話出現相容性問題）
**目前進度**：
  - [x] 繁體中文字型替換與 UI 垂直置中微調
  - [ ] 標題畫面與基礎系統選單翻譯
  - [ ] 遊戲內介面、狀態欄與道具說明翻譯
  - [ ] NPC 對話、神祇教義與任務文本翻譯

## 安裝方式 (Windows)
本補丁採用安全無侵入的覆蓋方式，不會更動 Steam 資料夾內的原始遊戲檔案：
1. 前往本專案的 [Releases](../../releases) 頁面下載最新版本的補丁壓縮檔並解壓縮。
2. 按下鍵盤 `Win + R` 開啟「執行」視窗，輸入%AppData%\moonring並按 Enter：(實際路徑通常為 C:\Users\<你的使用者名稱>\AppData\Roaming\moonring)
3. 將解壓縮後資料夾裡面的所有檔案與子資料夾（例如 main.lua、multi_choice_box.lua、assets/、data/ 等）直接複製貼上到上述開啟的 moonring 資料夾中。
4. 確認檔案結構如下（注意不要多包一層 patch 資料夾）：
```text
C:\Users\<你的使用者名稱>\AppData\Roaming\moonring\
├── main.lua
├── multi_choice_box.lua
├── assets\
│   └── Cubic_11.ttf
├── data\
└── (原有的遊戲存檔與設定檔)
```
5. 透過 Steam 正常啟動《Moonring》即可套用繁體中文。

## 移除與還原英文版
若想恢復原版英文介面，或因遊戲版本更新導致報錯：
1. 開啟 %AppData%\moonring 資料夾。(實際路徑通常為 C:\Users\<你的使用者名稱>\AppData\Roaming\moonring)
2. 刪除你先前複製進去的 .lua或是.csv 檔案與 assets、data資料夾裡新增的檔案也記得刪除（[!WARNING]請勿刪除原本就存在的存檔檔案，如 save 或 options 相關檔案）。
3. 重新啟動遊戲即會自動載入內建的原始英文檔案。

## 版權與授權聲明 (Copyright & License)

### 遊戲本體版權 (Original Game Copyright)
- 《Moonring》之遊戲程式碼、美術、音樂與世界觀設定均歸原作者 Fluttermind / Dene Carter 所有。本儲存庫僅收錄在地化修改之腳本差異與字型，不包含任何原版商業素材與執行檔。
- The original game code, artwork, music, and world-building of Moonring are the sole property of Fluttermind / Dene Carter. This repository only contains modified localization scripts and fonts, and does not include any original commercial assets or executable files.

### 字型授權宣告 (Font License)
- 本補丁內含之繁體中文點陣字型為 俐方體11號 (Cubic 11)，由 ACh-K 基於 M+ BITMAP FONTS 衍生製作。
- The Traditional Chinese pixel font included in this patch is Cubic 11 (俐方體11號), created by ACh-K based on M+ BITMAP FONTS.
- 該字型採用 SIL Open Font License 1.1 (OFL-1.1) 開源授權釋出，允許自由使用、修改與隨專案再散布。
- This font is licensed under the SIL Open Font License 1.1 (OFL-1.1), permitting free use, modification, and redistribution with this project.

### 補丁腳本授權 (Patch Script License)
- 本專案新增之翻譯與 UI 排版調整程式碼採用 MIT License 授權分享，歡迎社群共同協作完善翻譯。
- The newly added translation strings and UI layout adjustment scripts in this project are shared under the MIT License. Community contributions to improve the translation are welcome.
