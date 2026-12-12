# OpenPolis 開放城邦

[![Verify and package](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml/badge.svg)](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml)
[![Godot 4.6.3](https://img.shields.io/badge/Godot-4.6.3-346c93)](https://godotengine.org/download/archive/4.6.3-stable/)

在日光港替咖啡店送一壺早班咖啡。可以沿著海岸慢慢開，也可以對準跳台，從十字路口上空飛過去。

**OpenPolis** is an open-source driving sandbox built with Godot 4 and Jolt. Drive, drift, explore on foot, and take deliveries from four locals. The game runs offline. Optional tool calling lets a local or remote language model play the residents.

![日光港的珊瑚咖啡、Sol 07 和北岸燈塔](docs/screenshots/sunport.png)

## 開始遊戲

**下載試玩版**　前往 [GitHub Actions](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml)，選最新成功的 main 執行紀錄，登入 GitHub 後下載頁面底部的 **OpenPolis-desktop**。解壓縮後選擇對應平台的壓縮檔，完整解開後啟動遊戲。試玩包保留 14 天。macOS 使用臨時簽署，Windows 未簽署，系統可能限制執行。可改用以下原始碼方式啟動。

**從原始碼執行**　使用 Python 3.9 或更新版本。首次執行會從 Godot 官方 GitHub 下載固定版本、核對 SHA-256 並快取在使用者目錄的 `.cache/openpolis`。後續執行不需要連網。

```sh
git clone https://github.com/nuclear718/OpenPolis.git
cd OpenPolis
python3 tools/run.py
```

Windows 可改用 `py -3 tools/run.py`。支援 macOS 通用架構、Windows x64、Linux x86_64 和 arm64。已安裝 [Godot 4.6.3 Standard](https://godotengine.org/download/archive/4.6.3-stable/) 時可直接在專案管理員匯入根目錄的 `project.godot`，按 **F5**。也可用 `GODOT` 環境變數指定執行檔。遊戲介面使用繁體中文。

## 第一次上路

1. 在出生點按 **Q** 接下阿芸的「燈塔早班」。想載她同行就按 **G**，等右上角出現「已上車」。
2. 按住 **W** 往北開。正對黃色箭頭就能飛越跳台。看見燈塔前的金色圓環時減速，進入範圍可得 120。
3. 按 **Tab** 找下一個居民。四份委託每局各能領一次，總報酬 440。**R** 可救援翻覆或卡住的車，保留這局進度。離開遊戲後進度重置。

![實際遊戲畫面，左下為地圖，右下為車速，底部顯示附近可用的互動](docs/screenshots/drive.png)

| 操作 | 鍵盤與滑鼠 |
| --- | --- |
| 開車或步行 | WASD 或方向鍵，S 煞停後繼續按可倒車 |
| 甩尾 | 進彎轉向時短按 Space，放開後修正方向 |
| 上下車、奔跑 | 停穩後 E，徒步按住 Shift |
| 環顧、後視 | 滑鼠右鍵拖曳、按住 C |
| 跟居民交談 | 靠近按 F，Enter 送出，Esc 取消 |
| 接單、邀乘或結束同行 | Q、G |
| 地圖、操作說明、隱藏介面 | Tab、H、F2 |
| 暫停、重置 | Esc、R |

## 改一筆資料試試

- 想試更滑的後輪，調低 [vehicle.json](data/vehicle.json) 的 `steering.slide_grip`，再用相同車速進彎。
- 想改一個街角，編輯 [district.json](data/district.json) 的 `sign`、`floors`、`wall` 或 `accent`。
- 想加一位居民，在 [npcs.json](data/npcs.json) 加一筆人設、出生位置與唯一 ID，再用 `quest_id` 指向 [quests.json](data/quests.json) 的委託。門檻與出生點在 [session.json](data/session.json)。

重啟即可讀取變更。啟動時會檢查格式與參照。測試若涉及調校基準或出生點，也要一併檢視。

## 居民與 AI

離線模式支援中英文關鍵字。例如輸入「有工作嗎？」、「跟我上車」、「快跑」或「報警」。快速接近與撞擊也會引發反應。通報只改變遊戲內警戒狀態，目前沒有追逐系統。

[AI 設定指南](docs/AI.md) 說明如何使用 Ollama、OpenAI 相容服務或選用系統中文語音。未設定模型時，對話留在本機。連線時模型可選動作並即興回話，任務地點與報酬由本機定義。

## 參與開發

這個版本把範圍固定在 500 × 500 公尺、16 個街區、一輛車和四名居民。下一步見[試玩與開發計畫](docs/PLAYTEST.md)。目前為單機版，採用程序生成場景，未內建真實地圖匯入或多人伺服器。

- 先看[架構與資料規格](ARCHITECTURE.md)和[貢獻規則](CONTRIBUTING.md)。**新功能須先開 Issue，取得維護者的設計同意後再動工。**
- `python3 tools/check.py` 會驗證素材來源、匯入專案、跑五組測試，再匯出並載入 PCK。自動測試不需真實模型金鑰。
- [通報錯誤](https://github.com/nuclear718/OpenPolis/issues/new?template=02-bug.yml) · [提新功能](https://github.com/nuclear718/OpenPolis/issues/new?template=01-feature.yml) · [提交素材](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml)

程式與文件採 [MIT](LICENSE)。原創內容與遊戲素材採 [CC0 1.0](LICENSE-ASSETS)。字型與引擎另見[第三方授權](THIRD_PARTY.md)。
