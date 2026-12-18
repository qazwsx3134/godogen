# Cozy Isle · 微縮浮空島（首版可玩 PoC）

## 溪谷庭園

放置時只有 Visual 子節點短距離落下，保留模型比例。物件大小決定落地音高，地形升降和挖水各有提示音。設定中的「減少動態」會略過放置回彈、預覽縮放、落地粒子與放置鏡頭震動。

[島體全景](docs/previews/island-body.png) · [大島](docs/previews/valley.png) · [旅店近景](docs/previews/inn.png) · [橫向實機畫面](docs/previews/river-garden.png) · [直向實機畫面](docs/previews/river-garden-portrait.png)

拉遠鏡頭可看見逐層收窄的岩壁與島底，擴島時厚度跟著島寬增加。可在 `scenes/main.tscn` 的 IslandPivot/IslandBody 調整 `depth_ratio`（預設 0.34）。旅店與山坡住宅使用 `shaders/miniature_facade.gdshader` 呈現屋瓦、石牆和木紋。

手動平移會停下自轉，點選建築卡會在目前視野中央建立預覽。舊島可用「島嶼」逐次向外擴張，每次增加四格邊長。地形工具會在游標下標示落點。

新島的參道沿著北坡往下延伸，中央保留 8×8 建築用地。讀檔沿用已有的地形與建築。初始配置由 `scripts/island_terrain.gd` 的 `plant_river_garden()`、`grow_valley()` 和 `scripts/main.gd` 的新島清單決定。水格北側若有兩階以上的落差，會依高度放置 `scenes/cascade.tscn`。花草大小與密度在 `scenes/main.tscn` 的 IslandPivot/Meadow 調整。

## 舊城建築與 Gaussian Splat

建造抽屜新增三種 2×2 建築：「居所」的**木骨民宅**，「地標」的**石砌鐘樓**與**點雲鐘樓**。三者都用 Blender 5.3 以 Python 建模，造型為原創的中歐舊城風格。點雲鐘樓和石砌鐘樓用同一份幾何，只是改由 2.6 萬顆 Gaussian Splat 組成，在 Godot 中以 MultiMesh surfel 呈現（`shaders/splat_surfel.gdshader`）。研究結論、管線與重建指令見 [docs/GAUSSIAN-SPLAT-OLDTOWN.md](docs/GAUSSIAN-SPLAT-OLDTOWN.md)。

[Blender 5.3 網格與 splat 並排](docs/previews/old-town-blender.png) · [島上實機畫面](docs/previews/old-town-island.png)

## 觀景光照

在右上「島嶼」選「欣賞模式」進入觀景，鏡頭拉近第一座神社前方，沒有神社時取景島中央。退出時恢復原本的視野。晴晝、黃昏、夜間依序輪替，每段預設 32 秒，轉場 6 秒。退出時回到原先時段，觀景中存檔也保留原設定。在 `scenes/main.tscn` 的 Main 調整 `zen_phase_seconds`。草地雲影與水塘波紋分別由 `shaders/cozy_grass.gdshader` 和 `shaders/cozy_water.gdshader` 控制。

- **詳細研究與首版規格書（Rev 2）**：[docs/SPEC.md](docs/SPEC.md)
- **M2 正式三階段路線（A → B → C）**：[docs/M2-ROADMAP.md](docs/M2-ROADMAP.md)
- **目前進度與驗證紀錄**：[PROGRESS.md](PROGRESS.md)

## 一句話概念與目前進度

橫式療癒系原生手機小遊戲（Godot 4.7 `Mobile` Vulkan/Metal 渲染器，不做 Web 版）：從一座有古樹、溪畔涼亭、緩坡與水塘的 `40×40` 微縮浮空島開始，在中央留白上自在建造；之後可擴張至 `48×48`。極簡介面和拖曳手勢讓玩家專心安排建築、花草與光影。

目前包含 **M2-A（極簡 HUD、拖曳滑格、圍籬 `[＋]` 延長、松木調高）**、**M2-A2（移軸景深、暗角、火炬火焰＋螢火蟲 VFX）**、**M2-B（有機水塘／緩坡與高台、地表裝飾、可雕刻地形）**，以及新增的 40×40 起始島、8×8 中央建造空地、自然植披、古樹林地與五種 Quaternius 村落建築。建築卡已收錄 14 種可選物件；新島四周可再擴到 48×48。下一步仍是實玩驗證核心 Loop，再決定 M2-C 正式美術或真機效能。

## 操作方式

| 動作 | 桌機滑鼠／鍵盤 | 手機橫式觸控 |
| :--- | :--- | :--- |
| 平移視角 | 左鍵拖曳空地，Home 回到中央 | 單指拖曳空地 |
| 轉動島嶼 | 按住右鍵拖曳 | 雙指扭轉 |
| 拉近看像素／拉遠看全島 | 滑鼠滾輪 | 雙指 Pinch 縮放（放開後吞掉殘留單指） |
| 拖曳放新建築 | **按住下方建築卡直接拖到島上**，或點卡片後在島面拖曳／點擊定位 → 點物件上方 `✓`（`Enter`/`Space`） | 同左 |
| 挪一格／旋轉／拆除 | 點島上既有建築提起 → **按住該物件直接拖曳滑格** → 點物件上方迷你泡泡 `✓`、`↻`（`R`）、`🗑`、`✕`（`Esc`） | 同左 |
| 圍籬快速延長 | 選中任一格木造圍籬 → 點擊四周相鄰空位浮出的綠色 **`[＋]`** 圓鈕即可連續延長 | 同左 |
| 調整樹木高度 | 選中松木 → 點物件上方泡泡內的 **`−` / `＋`**（`0.6×～2.2×`）即時伸縮並隨確認存檔 | 同左 |
| 反悔與清空 | 點右上「復原」（最多 10 步）；在「島嶼」選「清空建築」 會彈二次確認且可撤銷 | 同左 |
| 收藏與擴島 | 在「島嶼」開啟收藏冊，依局部提示完成景觀。首筆獎勵支付一次擴島，擴島後可在新增土地建造 | 同左 |
| 開發與樣板調參 | 按 `F1` 開啟共用開發面板（調 FOV/Pitch/DoF、逐項開關陰影/燈光、一鍵載入兩組構圖樣板與壓測盤面） | debug + `developer` 匯出可用 |

建造入口維持底部單一按鈕；展開後先進入分類列（全部／居所／自然／設施／地標），再在可捲動卡片格選擇建築。鍵盤／手把可用方向鍵在分類與卡片間移動，`Esc` 先退回分類焦點、再退回島面；滑鼠與觸控仍可直接點卡片或按住拖到島上。分類列只在建造抽屜開啟時出現，不增加常駐按鈕。

落地塵土與日夜浮塵使用更細的方形像素粒子：縮小單粒尺寸、提高粒子數並降低初速，保留像素輪廓但讓密度與消散更柔和。

## 執行與測試指令

```powershell
# Headless 匯入檢查
Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --editor --quit

# 開啟試玩（編輯器內按 F1 可調微縮鏡頭、開關景深/陰影、切換樣板 A/B）
Godot_v4.7-stable_win64.exe --path prototypes/cozy-isle

# 執行 L2 自動化測試（含旋轉換算、手勢不變性、挪位/Undo、存檔隔離與 16 盞真光源上限）
Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path prototypes/cozy-isle --script res://tests/test_island_poc.gd

# 舊城建築與 splat 資料（需真渲染器；WSL 用 xvfb-run）
xvfb-run -a godot --path prototypes/cozy-isle --script res://tests/test_oldtown.gd

# 收藏、舊存檔、Album 可見提示、擴島交易與 AtomicFile 重試
Godot_v4.7-stable_win64_console.exe --headless --fixed-fps 60 --path prototypes/cozy-isle --script res://tests/test_collection.gd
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
| `scenes/buildings/hillside_home.tscn`、`island_inn.tscn`、`windmill.tscn` | Quaternius 村屋、旅店與風車模型；可在 Godot 編輯器直接移動模型與調整材質 |
| `scenes/buildings/timber_house.tscn`、`bell_tower.tscn` | Blender 匯出的 `assets/models/old-town/*.glb`，調整 `Visual/Model` 縮放與 `ContactShadow` 大小 |
| `scenes/buildings/splat_bell_tower.tscn` | `Visual/Splats`（MultiMesh `*_splat.res`）；`splat_surfel.gdshader` 的 `cutoff` 控制點的大小與硬度 |
| `scenes/buildings/garden_pavilion.tscn` | 溪畔涼亭，組合涼亭、石井與木椅 |
| `scenes/buildings/ancient_grove.tscn` | Tree_1／Tree_5 雙層樹冠地標 |
| `scenes/hud.tscn`、`scenes/album.tscn`、`scenes/collection_entry.tscn`、`scenes/building_card.tscn` | TopLeftBar 的自轉與時段、IslandMenu 的島嶼操作與收藏冊入口、Album／Entry 的收藏提示、BottomActionBar 的建造與地形、清空二次確認 `ClearModal` |

> 註：`tools/build_scenes.gd` 與 `tools/assemble_kit_buildings.gd`（讀取 `data/building_recipes.json`）僅為製作工具；所有 `.tscn` 產出後即為標準可編輯來源檔，可直接於 Godot 3D 編輯器拖拉零件微調，遊戲執行與測試不會覆寫它們。

## 如何組裝新建築（積木組裝管線）

1. 在 `data/building_recipes.json` 的 `buildings` 陣列新增配方，可混用 `assets/models/retro/*.glb`、`assets/models/urban/*.glb` 與 `assets/models/medieval-village/*.fbx` 的模型座標／旋轉／縮放，以及 `night_windows` 夜間發光窗位置。
2. 執行組裝工具，自動套用 `Nearest` 像素濾鏡、柔和暖色調、接觸暗影與高台石砌台基並驗證 reload：
   ```powershell
   Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tools/assemble_kit_buildings.gd
   ```
3. 在 `scripts/building_catalog.gd` 的 `ITEMS` 登記場景與佔地格數，遊戲內拖曳、旋轉、存檔、Undo 與高台自適應即可使用。

## 素材來源與授權

- **Kenney Retro Textures Fantasy**（v1.0，CC0 1.0）：`assets/textures/retro/`（附 `License-kenney-retro-textures-fantasy.txt`）。
- **Kenney Retro Fantasy Kit**（v2.0，CC0 1.0）：`assets/models/retro/`（19 件建築／塔樓／樹叢／道具 GLB 與貼圖，附 `License-kenney-retro-fantasy-kit.txt`）。
- **Kenney Retro Urban Kit**（v2.0，CC0 1.0）：`assets/models/urban/`（14 件都市牆／屋頂／遮雨棚／陽台／長椅／像素松樹 GLB 與貼圖，附 `License-kenney-retro-urban-kit.txt`）。
- **Kenney Mini Forest**（v1.0，CC0 1.0）：`assets/models/forest/`（附 `License-kenney-mini-forest.txt`）。
- **Quaternius Medieval Village Pack**（CC0 1.0）：`assets/models/medieval-village/`（House_2、Inn、Mill、Gazebo、Well、Bench_1 FBX 與 `License.txt`）。
- **Quaternius Stylized Tree Pack**（CC0 1.0）：`assets/models/trees/`（Tree_1、Tree_5、共用樹皮／葉片貼圖、材質與 `License.txt`）。
- **Noto Sans TC**（OFL 1.1）：`assets/fonts/NotoSansTC.ttf`（附 `OFL.txt`）。
- 共用模組：`addons/proto_kit/`（自 `prototypes/godot-kit` 同步乾淨子集）與 `addons/godot_dev_panel/`（自 `prototypes/godot-dev-panel` 同步）。

## 地表花草

編輯 IslandPivot/Meadow 的 plant_size、scatter、plants_per_cell。新島保留池塘、北岸旅店、石木屋和庭燈，既有存檔沿用原配置。詳見[共用花草與測試](../godot-assets/flora/README.md)。

`scenes/island_theme.tres` 定義暖色工具與 ActiveTool 樣式。建造、地形及島嶼選單展開時使用綠色實底。清空確認只允許對話框內的按鈕取得焦點。Esc 可取消，並回到島嶼入口。

在 `scenes/hud.tscn` 的 BuildDrawer 可調整分類列及卡片格。全部、居所、自然、設施、地標由 `scripts/hud.gd` 的 BUILD_CATEGORY_ITEMS 分組。卡片格按 B 或 Esc 會回到當前分類，再按一次收起抽屜。

第一次按方向鍵會選取「建造」。按 Enter 或手把 A 展開建築卡，再次確認進入預覽。用方向鍵逐格移動，手把 X 旋轉，A 確認，B 或 Esc 取消。島嶼選單的「減少動態」讓建造和地形抽屜直接展開，設定在本次執行期間有效。

落地塵土使用 `scenes/landing_dust.tscn`。在 Process Material 調整擴散與淡出，Draw Pass 1 控制顆粒尺寸。日間浮塵和夜間螢火分別在 `scenes/main.tscn` 的 DayMotesVFX 和 FirefliesVFX。
