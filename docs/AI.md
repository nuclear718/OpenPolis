# 日光港的 NPC

遊戲預設離線執行，不需安裝模型或申請金鑰。靠近珊瑚咖啡的阿芸，按 **Q** 接「燈塔早班」，或按 **G** 邀她搭車。按 **F** 輸入「有工作嗎？」或「跟我上車」也能觸發同一組動作。

| 事件 | 離線決策 | 連線時可選的工具 |
| --- | --- | --- |
| `chat` | 依中英文關鍵字選擇動作，其餘回覆角色的招呼語 | `say`、`follow`、`offer_quest`、`flee`、`report` |
| `ask_job` | 提供該角色的委託 | `offer_quest` |
| `ask_ride` | 跟隨玩家搭車 | `follow` |
| `danger` | 立即逃離 | 本機處理 |
| `witness` | 在遊戲內報警 | 本機處理 |

要聽到角色說話，可用 `OPENPOLIS_TTS=1 godot --path .` 啟動。這項功能與模型連線分開運作。[音效模組](../game/core/sound.gd) 使用系統提供的中文語音。裝置缺少相容語音時，對白仍會顯示在畫面上。

## 用 Ollama 在自己的電腦試跑

先安裝 [Ollama](https://ollama.com/download)，啟動桌面程式，或在另一個終端機執行 `ollama serve`。範例使用支援工具呼叫的 [Qwen 2.5 7B](https://ollama.com/library/qwen2.5:7b) 和 Ollama 的 [OpenAI 相容端點](https://docs.ollama.com/api/openai-compatibility)。

在專案根目錄執行以下指令。若 Godot 未加入 PATH，請把 `godot` 換成執行檔的完整路徑。macOS 通常是 `/Applications/Godot.app/Contents/MacOS/Godot`。

```sh
ollama pull qwen2.5:7b
ollama run qwen2.5:7b '請只回覆「就緒」'
export OPENPOLIS_AI_URL=http://127.0.0.1:11434/v1/chat/completions
export OPENPOLIS_AI_MODEL=qwen2.5:7b
unset OPENPOLIS_AI_KEY
godot --path .
```

先執行一次 `ollama run` 可讓模型預先載入。進入遊戲後按 **F**，問阿芸「今天店裡有什麼咖啡？」。若顯示「AI 備援」，請檢查模型是否仍在載入、網址是否完整，以及模型是否支援工具呼叫。下一次交談會再試。

## 改接遠端服務

執行檔只讀取啟動時的環境變數。請從同一個終端機啟動遊戲。專案不會自動讀取 `.env`。

| 變數 | 用途 |
| --- | --- |
| `OPENPOLIS_AI_URL` | 填入完整的 Chat Completions 網址，例如 `https://gateway.example.com/v1/chat/completions`。外部服務需用 HTTPS。HTTP 僅允許 `127.0.0.1` 或 `localhost`。 |
| `OPENPOLIS_AI_MODEL` | 服務提供的模型名稱，需支援 `tools`、`tool_choice: required` 與非串流回應。 |
| `OPENPOLIS_AI_KEY` | 選填。透過環境變數或密鑰管理工具提供，僅放在 HTTP Bearer 標頭。請勿寫入 JSON、場景檔或提交紀錄。 |

啟用後，交談、委託與搭車請求會將模型名稱、角色名稱與人設、委託描述、事件、回覆語言與當次玩家訊息（最多 240 字元）送給你指定的服務。遠端供應商可能依使用量收費或記錄訊息。請勿輸入個資或機密。發佈遊戲時，請讓玩家自行設定服務，不要內嵌共用金鑰。

回到離線模式時，清除三個變數再重新啟動。

```sh
unset OPENPOLIS_AI_URL OPENPOLIS_AI_MODEL OPENPOLIS_AI_KEY
godot --path .
```

## 從工具呼叫到遊戲動作

[tool_protocol.gd](../game/ai/tool_protocol.gd) 只接受 `choices[0].message.tool_calls` 中的一次函式呼叫。以下為 `tool_calls` 陣列內的一筆資料。

```json
{
  "id": "call_01",
  "type": "function",
  "function": {
    "name": "offer_quest",
    "arguments": "{\"say\":\"這壺還熱著，替我送到燈塔好嗎？\"}"
  }
}
```

- 參數只允許一個非空的 `say` 字串，最多 80 字元。額外欄位、未知動作與同時呼叫多個工具都會觸發離線備援。
- [director.gd](../game/ai/director.gd) 用 [npcs.json](../data/npcs.json) 的 `quest_id` 查找 [quests.json](../data/quests.json)。模型可以即興說出台詞，目的地、完成條件與獎勵由遊戲資料決定。
- 預設使用繁體中文。呼叫 `request` 時傳入 `{"locale": "en"}` 可切換 NPC 回覆語言。遊戲介面和任務名稱仍使用繁體中文。
- 每位 NPC 同時只能有一個待回覆的請求。新事件會取消舊請求，避免逃跑中的角色因延遲的回覆突然改成搭車。
- 請求逾時 8 秒、回應超過 16 KiB、服務錯誤或格式不符時，使用本機決策。客戶端不跟隨重新導向。

## 驗證

在專案根目錄執行測試。測試會先清除該測試程序中的連線設定，僅在 `127.0.0.1` 隨機連接埠運行模擬服務。

```sh
godot --headless --path . --script tests/decisions.gd
godot --headless --path . --script tests/content.gd
```
