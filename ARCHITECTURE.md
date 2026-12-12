# OpenPolis 架構

這一版用 Godot 4.6.3 Standard、GDScript 與內建 [Jolt Physics](https://docs.godotengine.org/en/4.6/tutorials/physics/using_jolt_physics.html)。一單位為一公尺，Y 朝上、北方為 −Z、東方為 +X。物理更新固定每秒 60 次。專案入口為 [main.tscn](game/main.tscn)。

## 一次遊戲更新

```text
data/*.json → Content.load_all → main._ready → District / Car / Person / Director / Deliveries
                                      ↓
Input → Commands.sample → main._physics_process → car.set_command → Jolt
                                  │                 ↓ impact
                                  ├─ 人物移動與危險事件 → director.request
                                  │                         ↓ decided
                                  ├─ _apply_decision ← 通過驗證的動作
                                  ├─ traffic.advance → 車流、路口通行權與號誌
                                  ├─ deliveries.check → completed
                                  └─ snapshot → HUD
```

| 模組 | 負責 | 邊界 |
| --- | --- | --- |
| [main.gd](game/main.gd) | 建立節點、排程互動、座位、警戒及鏡頭跟隨 | 只有這裡可以把 NPC 意圖轉成世界狀態變更 |
| [core](game/core/) | 資料檢查、語言設定、輸入指令、交付計分、鏡頭、程序音效 | 不解析供應商回應，不從 UI 讀取獎勵 |
| [world](game/world/) | 分區靜態碰撞體、實例化建物、道路、岸線及日照 | 只消費地圖資料，不依賴玩家或 NPC |
| [vehicle](game/vehicle/) | Jolt 剛體、四輪接地、懸吊、輪胎側向力、車體與胎痕 | 不讀鍵盤，不控制鏡頭，不直接發派任務 |
| [traffic](game/traffic/) | 車道、交岔路口、跟車、停讓、NPC 車體、碰撞與音效 | 讀取車輛與行人的位置，透過訊號回報撞擊及鳴笛。號誌外觀由街區繪製 |
| [actors](game/actors/) | CharacterBody3D 的步行、跟隨、逃離、[角色外觀與坐姿](docs/CHARACTERS.md) | 不發網路請求，不修改金錢 |
| [ai](game/ai/) | 離線意圖、非同步模型請求與工具白名單 | 僅發送 `decided` 訊號。不可執行模型提供的腳本、路徑或座標 |
| [ui](game/ui/) | 儀表、地圖、輸入框與操作說明 | 讀取快照，送出文字訊號。遊戲規則不依賴 HUD 繪製 |

## 道路交通

[Routes](game/traffic/routes.gd) 把各條封閉路線的 `corners` 解析成路口。每個座標都是 `district.axes` 的 X、Z 索引。相鄰點只能改變一軸，中間經過的路口會自動補齊。行進方向由陣列順序決定。右側通行，轉彎沿四分之一圓弧行駛。預設路線避開北向跳台，編輯自訂路線時也要保留跳台的空間。

[Traffic](game/traffic/traffic.gd) 先取得所有車輛的實際位置，再依停止線距離分配路口通行權。號誌時鐘同時驅動車流與 [燈面材質](game/world/signal.gdshader)。駕駛依前車速度與車身投影估計煞停距離，並預測行人過街位置。按 B 可請同向前車讓路。公車沿途會靠邊停靠。車輛損毀後仍占用原處，其他車在直路上有足夠空間時可以從同側繞行。

[Driver](game/traffic/driver.gd) 使用受限於路面平面的 Jolt 剛體。碰撞時暫停循跡，保留推移與偏轉。每次接觸以碰撞前一幀的相對速度、法線、質量和接觸中心計算一次撞擊，並轉到車體局部座標。[Damage](game/traffic/damage.gd) 分別累積左、右前角、兩側車門與左、右後角的損傷。擦傷、凹陷、重損、停駛四階段共用同一組數值。車殼和玻璃使用[同一套頂點位移](game/traffic/crush.gdshaderinc)，碰撞體維持原尺寸。玩家的 Sol 07 保留獨立的懸吊、翻滾與復位機制。

修改交通行為後執行 `python3 tools/check.py`。其中 [traffic.gd](tests/traffic.gd) 驗證號誌、排隊、行人、鳴笛、停靠和繞行。[traffic_collisions.gd](tests/traffic_collisions.gd) 用真實剛體檢查各方向的碰撞、不同速度下的損傷及接觸去重。

## 街道路人

[Footpaths](game/world/footpaths.gd) 依道路中心線、路寬及斑馬線位置建立轉角路網，排除跳台占用的過街路線。[Crowd](game/world/crowd.gd) 以固定數量的角色維持玩家附近的人流。健康且超出 115 公尺的路人可以移到其他街道。受傷與死亡狀態保留到這一局結束。這些路人沒有任務、座位、地圖標記或模型請求。

[Bystander](game/actors/bystander.gd) 查詢第 2 層的實際車體碰撞形狀，依相對速度判定受傷。同一次接觸只計一次傷害，分開再撞會累積。未致命時依序倒下、休息、起身、跛行。致命時關閉站立碰撞層，保留側頭、閉眼及四肢不對稱的倒地姿勢。這些判定數值用於遊戲平衡。

## 商店與交易

[街區生成器](game/world/district.gd) 依店家的街區格與角落，將原本的實心建物切成後段、兩翼與上層，在一樓留出寬 14 m、深 12 m、高 4.2 m 的空間。[店面](game/world/store.gd) 以門口地面中央為原點，局部 −Z 通往室內。櫥窗同時在第 1 層和第 5 層，第 5 層專供車身預測接觸。一般商店門寬 1.6 m，改裝廠的中央車道寬 4.9 m。模型與碰撞體共用入口尺寸。

車輛用下一個物理步的車身形狀檢查玻璃。預計撞碎時先移除玻璃碰撞並消耗部分法向速度，使車輛能沿原方向進入。其餘接觸由 Jolt 回報，按撞擊前的法向速度計算。每店獨立從完好開始，1.8、5、9、14、20 m/s 分別增加 1 至 5 級，最高 5 級。每次取最強接觸，同一次衝入店內撞到櫃檯只計一次。

[室內陳列](game/world/shop.gd) 依序顯示裂痕、碎玻璃、掉落的遮棚、傾倒貨架與停業狀態。碎片屬於視覺效果，保留通道。櫃檯和下櫃維持碰撞。第 5 級停業後仍可進出。

主場景會在開啟選單及每次買賣時重新確認玩家在該店內且店家仍營業。十間店都可步行進入，改裝廠也允許駕駛停穩後留在車內操作。[交易系統](game/core/trade.gd) 只接受店家 ID、品項 ID 與買賣方向，按店內定價同步更新庫存、共用背包與委託錢包。按 R 保留本局狀態，重新啟動時重設。測試見 [交易](tests/trade.gd) 和 [實際進店及撞擊](tests/shops.gd)。

改裝廠獨家販售的零件各有一份。交易成功後才更新本局唯一的 Sol 07。渦輪與輪胎透過[車輛](game/vehicle/car.gd)的加速及抓地係數生效。烤漆使用單車的著色器參數，保留飾條及燈具。詳見[改裝測試](tests/tuning.gd)。

[酒吧](game/world/shop_venues.gd)和[各店商品](game/world/shop_goods.gd)使用街區共用的材質與網格。[點唱機](game/core/jukebox.gd)產生兩首循環樂曲，按 J 切換曲目或停止，離開酒吧或停業時同步停止音樂和燈光。

### 極速汽車改裝廠

- [廠房](game/world/garage_room.gd)和[設備](game/world/garage_equipment.gd)共用店面座標。雙柱升降機、櫃檯、工具櫃等固定設備保留碰撞。第 4 級換上散落的輪圈、抽屜與漆罐。第 5 級關燈、停業並退出廠內鏡頭。
- [牆面與地坪](game/world/garage_surface.gdshader)依公尺座標產生板縫、胎痕與油漬。車身、玻璃和輪圈沿[局部反射光線](game/world/garage_ray.gdshaderinc)計算燈帶與廠房的近似倒影，進出門檻時與街景反射混合。
- [車廠互動](game/core/garage.gd)管理[老闆凱哥](game/actors/garage_owner.gd)和[獨立鏡頭](game/core/garage_camera.gd)。前 3 個視角跟隨實際停車朝向，其餘 4 個以工位及人物為主體。保留原有追車鏡頭的環繞與縮放狀態。
- [改裝選單](game/ui/garage_panel.gd)處理快捷鍵、滑鼠及拍照構圖。諮詢時依已安裝項目、可用現金及商店庫存產生本地回答。諮詢與隱藏介面期間都禁止交易。回歸測試見[車廠操作](tests/garage.gd)。

## 內容介面

首次開啟使用英文。按 **L** 或點擊右上角語言名稱可即時切換英文、繁中與日文。文字欄位使用 `en`、`zh_TW`、`ja` 三個鍵，詳見[翻譯指南](docs/LOCALIZATION.md)。

修改 JSON 後重啟遊戲。[content.gd](game/core/content.gd) 在生成世界前檢查資料結構、數值、重複 ID 與跨檔引用，出錯時輸出檔名及欄位。新增欄位時要同步修改範圍、失敗案例及範例資料。

| 檔案 | 常改的欄位及單位 |
| --- | --- |
| [strings.json](data/strings.json) | 介面、提示及控制說明。三語版須保留相同的格式參數 |
| [session.json](data/session.json) | `spawn` 為地面位置，`heading_degrees` 為繞 Y 軸角度。步行速度 m/s，危險車速 km/h，撞擊速度變化 m/s，距離 m，警戒時間 s |
| [district.json](data/district.json) | `axes` 是兩個方向共用的路網中心線，預設相隔 120 m。每個 `cell` 恰出現一次。建物沿東南、東北、西北、西南排序，`corner` 指招牌位置，`floors` 指基座樓層。選填的 `tower_floors` 依同樣順序指定四個 0 到 32 的整數，填 0 或省略欄位即不加塔樓。跳台由南往北升高 |
| [vehicle.json](data/vehicle.json) | 車重 kg，速度上限 km/h，加減速及抓地 m/s²，轉向角度 °，離地高度 m，彈簧 N/m，阻尼 N·s/m。車身幾何與輪距要一起檢查 |
| [crowd.json](data/crowd.json) | 路人人數 `count`（0–40）、`seed`、衣物色票、步行與跑步速度（m/s）、跑步機率（0–1）、碰撞強度與三語通知 |
| [traffic.json](data/traffic.json) | `models` 設定車身尺寸（m）、車重（kg）、加速（m/s²）與色票。`signals` 單位為秒。`routes[].vehicles` 各筆為 `[車型, 起始里程（m）, 巡航速度（km/h）]`。上限 48 輛，設 `routes: []` 可停用車流 |
| [npcs.json](data/npcs.json) | 唯一 `id`、`position`、`name`、`color`、`persona`、`greeting` 與 `quest_id`。預設人行道高度 0.14 m。選填的 `appearance` 可指定既有居民外觀，省略時按 ID 配對 |
| [quests.json](data/quests.json) | `trigger` 目前支援 `arrive`。距離 `target` 不超過 `radius` 時結算一次 `reward`。每局只允許一個進行中的委託 |
| [shops.json](data/shops.json) | `cell`、`corner` 選擇店址，`accent` 可自訂配色。每店 1 至 3 個品項。相同商品共用 ID 和三語名稱，各店自訂玩家買價 `buy`、賣價 `sell` 和庫存 `stock`。標有 `starter` 的商品開局持有一件 |

增加街區需維持軸線順序、對稱的外圍與完整方格。建物使用固定種子按街區生成，以 MultiMesh 合批。擴圖後仍須檢查燈塔、海岸、地圖標記及攝影機遠裁切。實際街道資料匯入留給獨立工具，第一版沒有使用外部地圖資料。

## 指令、物理與狀態

- 連續指令含 `throttle`、`steer`（−1 到 1，正值向前、向右）、`handbrake`、`run`、`occupied`。單次指令由 `perform` 處理。模擬測試可直接供應指令，不需滑鼠或顯示裝置。
- 車輛以四條射線讀取地面，依壓縮量與接地點速度估計法向力，在輪胎抓地範圍內套用縱向與側向衝量。手煞車暫降後輪抓地。失去接地時停用偏航輔助，保留空中轉動。
- 層 1 是街區，層 2 是玩家車輛，層 3 是行人，層 4 是 NPC 車輛。玩家懸吊只查詢街區，車身可以與車流碰撞。行人移動也會檢查交通車體。下車前會檢查兩側地面和膠囊空間。車速超過 3 km/h 時鎖定上下車。
- `snapshot()` 為顯示資料，包含位置、車速、委託、乘客、警戒與地圖標記。多人版本須另定權威狀態、序號和插值，不能假設各平台 Jolt 逐幀完全相同。現階段沒有連線同步。
- NPC 遇到危險會取消待處理的聊天請求。聊天可回應 `say`、`report`、`flee`、`follow` 或 `offer_quest`。委託和座位仍經遊戲狀態檢查。見 [AI 介面](docs/AI.md)。

## 光影與材質

[Daylight](game/world/daylight.gd) 用同一個太陽方向控制 HDR 天空、平行光和反射，搭配 ACES 色調映射與遠景大氣霧。桌面預設 Forward+，使用 TAA 與螢幕空間環境遮蔽。高畫質另開啟 SDFGI 全域光照、螢幕空間反射與間接光、體積霧和柔和陰影。動態車輛和行人不寫入靜態全域光照。F3 在本次遊戲切換畫質，暫停時更新顯示狀態並保留物理狀態。使用 `--graphics=performance` 或 Mobile 時，保留天空反射、近距離陰影與材質貼圖。Mobile 使用 FXAA。

- [塔樓與空橋](game/world/urban_form.gd) 依街角基座位置生成。日光港有 30 座塔樓和 5 座景觀空橋，保留原有商店、行人路徑與跳台的碰撞設定。空橋兩側的指標和街角直招共用街區名稱，按 L 同步切換語言。
- [街區反射](game/world/street_reflections.gd) 在建築生成時記錄外牆包圍盒、基座高度和招牌色。每棟塔樓與基座共用一個包圍盒。焦點每移動 5 公尺，選取 74 公尺內最近的 12 棟，提供給車身、車窗、輪圈、街邊玻璃、柏油與標線共同使用。變更數量時需一起更新 [shader 陣列](game/world/street_ray.gdshaderinc)。
- 著色器沿反射方向求最近交點，以樓層和窗格近似鏡頭外的立面。落空時沿用天空。這條路徑只算一次反射，沒有逐三角形追蹤或多次反彈。螢幕空間效果在遮擋和畫面邊緣仍會受限。
- [道路](game/world/road.gdshader) 使用世界座標，讓柏油補縫、磨耗和輪跡跨過標線。骨材、封層與輪跡共同控制路面的粗糙度。車漆的金屬度、粗糙度與透明保護層存於頂點 UV 通道。燈殼自發光、煞車燈投光與底盤接觸陰影跟隨車輛，不改變碰撞體。
- [輪圈](game/vehicle/wheels.gd) 以局部 +X 為外側，四輪共用網格和[金屬著色器](game/vehicle/alloy.gdshader)。轉向與懸吊作用於輪心，輪圈和碟盤一起轉動，卡鉗固定在輪心支架上。遠景使用簡化索引，保留胎徑和輪輻輪廓。
- 建物以街區為單位合批。地圖標記的十間商店有實體室內空間，其餘店面以視差模擬內部陳列。外海船隻、山脊和天際線在原有通行範圍之外。

## 外部美術的提交規格

內建車體、行人、建物與 PCM 音效都由原創程式生成。引進外部 3D 素材時使用 **glTF 2.0**，優先使用單檔 GLB。模型匯入 Godot 後採實際公尺尺寸、單位縮放、Y 朝上、−Z 為前方。不要在素材中夾帶腳本。首次接入模型需先提設計 Issue，並在分離的視覺節點驗證，保留碰撞及控制介面。

| 類別 | 首版建議預算 | 驗收 |
| --- | --- | --- |
| 車輛 | 全車 20,000 三角面、4 種材質以內 | 車體獨立，四輪各有輪心樞紐，標清 FL、FR、RL、RR，可單獨轉向與旋轉 |
| 角色 | 每人 12,000 三角面、2 種材質以內 | 人形骨架對應 Godot SkeletonProfileHumanoid，腳底為原點，每頂點至多 4 個權重。提供待機、行走、奔跑範例 |
| 建物 | 單棟 8,000 三角面以內 | 分離視覺與簡化碰撞，路緣及出入口保持通行 |

授權、來源與加工方式須登錄在 [manifest](assets/manifest.json)。音效建議採用短 WAV 或循環 Ogg Vorbis。資料夾、來源檔及未使用素材也要符合[貢獻規則](CONTRIBUTING.md)。

## 測試與匯出

```sh
python3 tools/check.py
python3 tools/package.py
```

檢查涵蓋資料錯誤、模擬 HTTP 工具呼叫、街區表面與邊界、反射範圍與畫質切換、載具操作和實際接單到送達。腳本會攔截退出碼為零的 Godot 腳本錯誤。若要本機打包，請先在 Godot 的匯出範本管理員安裝 4.6.3 的標準範本，並讓 `GODOT` 指向同版引擎。三個桌面壓縮檔寫到 `build/`。

[GitHub Actions](.github/workflows/verify.yml) 在 PR 執行測試和 PCK 匯出，在 main 或手動觸發時另建桌面包並啟動 Linux 版本。CI 不讀模型金鑰，也不會發布正式 Release。正式發行前需確認簽署、公證、平台試玩與授權檔。
