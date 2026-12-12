# Cozy Isle · 微縮浮空島（首版可玩 PoC）

## 觀景光照

點右上眼睛進入觀景，晴晝、黃昏、夜間依序輪替，每段預設 32 秒，轉場 6 秒。退出時回到原先時段，觀景中存檔也保留原設定。在 `scenes/main.tscn` 的 Main 調整 `zen_phase_seconds`。草地雲影與水塘波紋分別由 `shaders/cozy_grass.gdshader` 和 `shaders/cozy_water.gdshader` 控制。

- **詳細研究與首版規格書（Rev 2）**：[docs/SPEC.md](docs/SPEC.md)
- **M2 正式三階段路線（A → B → C）**：[docs/M2-ROADMAP.md](docs/M2-ROADMAP.md)
- **目前進度與驗證紀錄**：[PROGRESS.md](PROGRESS.md)

## 一句話概念與目前進度

橫式療癒系原生手機小遊戲（Godot 4.7 `Mobile` Vulkan/Metal 渲染器，不做 Web 版）：在可開關自轉的 `12×12` 微縮浮空島上，以極簡介面與拖曳手勢輕鬆擺放並微調建築，欣賞具有真實世界光影、拉近看帶有銳利 `Nearest` 像素貼圖質感的袖珍模型盒（Diorama）。

目前已完成 **M2-A（極簡 HUD、拖曳滑格、圍籬 `[＋]` 延長、松木調高）**、**M2-A2（《歧路旅人》HD-2D 移軸景深、暗角、火炬火焰＋螢火蟲 VFX）** 與 **M2-B（`FastNoiseLite` 隨機水塘／高低懸崖地形／自動避讓裝飾植披、懸崖燈塔自適應基座＋旋轉暖光、神社／鳥居自動鋪設白砂參道與補地）**。下一階段為 **M2-C（暖系微縮風格色盤重調與自繪像素貼圖／Blockbench 模型替換）**。

## 操作方式

| 動作 | 桌機滑鼠／鍵盤 | 手機橫式觸控 |
| :--- | :--- | :--- |
| 轉動島嶼 | 在空地或背景按住左鍵拖曳 | 在空地或背景單指拖曳 |
| 拉近看像素／拉遠看全島 | 滑鼠滾輪 | 雙指 Pinch 縮放（放開後吞掉殘留單指） |
| 拖曳放新建築 | **按住下方建築卡直接拖到島上**，或點卡片後在島面拖曳／點擊定位 → 點物件上方 `✓`（`Enter`/`Space`） | 同左 |
| 挪一格／旋轉／拆除 | 點島上既有建築提起 → **按住該物件直接拖曳滑格** → 點物件上方迷你泡泡 `✓`、`↻`（`R`）、`🗑`、`✕`（`Esc`） | 同左 |
| 圍籬快速延長 | 選中任一格木造圍籬 → 點擊四周相鄰空位浮出的綠色 **`[＋]`** 圓鈕即可連續延長 | 同左 |
| 調整樹木高度 | 選中松木 → 點物件上方泡泡內的 **`−` / `＋`**（`0.6×～2.2×`）即時伸縮並隨確認存檔 | 同左 |
| 反悔與清空 | 點右上 `↶`（最多 10 步）；點 `清空` 會彈二次確認且可撤銷 | 同左 |
| 開發與樣板調參 | 按 `F1` 開啟共用開發面板（調 FOV/Pitch/DoF、逐項開關陰影/燈光、一鍵載入兩組構圖樣板與壓測盤面） | debug + `developer` 匯出可用 |

## 執行與測試指令

```powershell
# Headless 匯入檢查
Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --editor --quit

# 開啟試玩（編輯器內按 F1 可調微縮鏡頭、開關景深/陰影、切換樣板 A/B）
Godot_v4.7-stable_win64.exe --path prototypes/cozy-isle

# 執行 L2 自動化測試（含旋轉換算、手勢不變性、挪位/Undo、存檔隔離與 16 盞真光源上限）
Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tests/test_island_poc.gd
```

## 可編輯場景與調整入口

| 場景 | 在 Godot 編輯器可直接調整的節點與 `@export` 欄位 |
| :--- | :--- |
| `scenes/main.tscn` | `WorldEnvironment`、`SunLight` / `FillLight`、`CameraRig`（`fov_degrees`、`pitch_degrees`、`distance`、`dof_enabled`、`dof_amount`）、`IslandPivot`（`auto_rotate_enabled`、`auto_rotate_speed_deg`、`always_show_grid`） |
| `scenes/island_12x12.tscn` | `GrassTop`、`RimN/S/E/W` 木質外框、`DirtLayer`、`RockUnderside`、`GridOverlay` 格線材質 |
| `scenes/buildings/cottage.tscn` | 紅瓦屋頂、木框牆、正面木門與踏石、`Win*` 夜間發光窗（`night_glow` metadata） |
| `scenes/buildings/watchtower.tscn` | 石磚塔身、木造瞭望台、尖頂與四面高窗 |
| `scenes/buildings/pine_grove.tscn` | 雙松樹造型與樹冠色調（掛 `is_pine = true` 自動依格微調高低） |
| `scenes/buildings/wood_fence.tscn` | `CenterPost`、`PostCap` 圓柱帽與 `RailN/E/S/W` 自動連段橫欄 |
| `scenes/buildings/lantern_post.tscn` | 燈柱、`LanternCore`、`LampLight`（無陰影 `OmniLight3D`）與 `LampHalo` 地面暖暈 |
| `scenes/hud.tscn`、`scenes/building_card.tscn` | 橫式 TopBar、靈感提示膠囊、Pending 確認列、BottomDock 卡片大小間距、清空二次確認 `ClearModal` |

> 註：`tools/build_scenes.gd` 與 `tools/assemble_kit_buildings.gd`（讀取 `data/building_recipes.json`）僅為製作工具；所有 `.tscn` 產出後即為標準可編輯來源檔，可直接於 Godot 3D 編輯器拖拉零件微調，遊戲執行與測試不會覆寫它們。

## 如何用 Kenney 零件拼出新建築（積木組裝管線）

1. 在 `data/building_recipes.json` 的 `buildings` 陣列照格式新增一筆配方（列出要拼的 `assets/models/retro/*.glb` 或 `assets/models/urban/*.glb` 零件座標／旋轉／縮放，以及 `night_windows` 夜間發光窗位置）。
2. 執行組裝工具，自動套用 `Nearest` 像素濾鏡、柔和暖色調、接觸暗影與高台石砌台基並驗證 reload：
   ```powershell
   Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tools/assemble_kit_buildings.gd
   ```
3. 在 `scripts/building_catalog.gd` 的 `ITEMS` 加上 5 行登記，遊戲內拖曳、旋轉、存檔、Undo 與高台自適應立即自動生效。

## 素材來源與授權

- **Kenney Retro Textures Fantasy**（v1.0，CC0 1.0）：`assets/textures/retro/`（附 `License-kenney-retro-textures-fantasy.txt`）。
- **Kenney Retro Fantasy Kit**（v2.0，CC0 1.0）：`assets/models/retro/`（19 件建築／塔樓／樹叢／道具 GLB 與貼圖，附 `License-kenney-retro-fantasy-kit.txt`）。
- **Kenney Retro Urban Kit**（v2.0，CC0 1.0）：`assets/models/urban/`（14 件都市牆／屋頂／遮雨棚／陽台／長椅／像素松樹 GLB 與貼圖，附 `License-kenney-retro-urban-kit.txt`）。
- **Kenney Mini Forest**（v1.0，CC0 1.0）：`assets/models/forest/`（附 `License-kenney-mini-forest.txt`）。
- **Noto Sans TC**（OFL 1.1）：`assets/fonts/NotoSansTC.ttf`（附 `OFL.txt`）。
- 共用模組：`addons/proto_kit/`（自 `prototypes/godot-kit` 同步乾淨子集）與 `addons/godot_dev_panel/`（自 `prototypes/godot-dev-panel` 同步）。
