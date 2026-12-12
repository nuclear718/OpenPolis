# 參與 OpenPolis

第一次貢獻可以從重現駕駛問題、補測試或調整一筆任務資料開始。請先閱讀[行為準則](CODE_OF_CONDUCT.md)和[架構說明](ARCHITECTURE.md)。

## 先對齊範圍

- **新功能**請先搜尋已有的 Issue，找不到就開[功能提案](https://github.com/nuclear718/OpenPolis/issues/new?template=01-feature.yml)。寫清楚要解決的問題、最小改動和驗收方式。等維護者在 Issue 明確同意設計後再寫程式。PR 須附該留言連結，缺少事前共識的功能 PR 會退回討論。
- **錯誤修正**請列出最短重現步驟和修正前後的結果，並盡量加入可重現原問題的測試。文件勘誤可直接提 PR。
- **素材**可先開[素材提案](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml)確認來源。若同時引入新玩法，仍須完成設計討論。

## 潔淨室與授權

獨立實作並保留來源紀錄。程式、素材、檔名及文件不得挪用商業遊戲的名稱、標誌、角色或其他受保護內容。拒收解包素材、外洩或反編譯程式碼、未獲授權的貼圖與音訊，以及由這些內容加工或生成的衍生品。來源不明或侵權的提交一律不合併。

| 貢獻類型 | 提交條件 |
| --- | --- |
| 原創程式碼與文件 | 以 [MIT](https://opensource.org/license/mit) 提交 |
| 原創 `data/` 內容、美術、模型、貼圖及聲音 | 採 [CC0-1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.zh-hant) |
| 第三方遊戲素材 | 僅接受 CC0-1.0 或 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.zh-hant)。保留原條款並標示作者、來源、授權連結與修改內容 |
| 第三方字型 | 僅接受 [OFL-1.1](https://openfontlicense.org/open-font-license-official-text/)，隨附原版權聲明和授權全文 |

新增或替換素材時，依 [assets/manifest.json](assets/manifest.json) 的現有格式逐項登錄檔案、作者、來源、授權與修改紀錄。自製也要註明製作方式。包含可識別人像或聲音時請先取得當事人同意，勿公開其私人文件。

## 驗證與送審

每個 PR 聚焦一項改動。從專案根目錄執行與 CI 相同的檢查。若 Godot 不在 PATH，先設定 `GODOT` 指向執行檔。

```sh
# macOS 範例，已在 PATH 時可省略這一行
export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
python3 tools/check.py
```

1. 親自審查全部差異，附上檢查結果、測試環境與未涵蓋項目。涉及遊戲行為時請親自試玩，寫出操作與實際結果。手感或畫面變更請附前後對照錄影、截圖或量測值。
2. 揭露 AI 工具、產出範圍及人工修正和驗證方式，未使用則填「無」。請勿提交無法解釋、未經人工審查或未測試的生成內容。
3. 確認沒有金鑰、私人對話、快取或匯出包。維護者會檢查範圍、實作、測試與授權，通過人工審查及 CI 後才合併。
