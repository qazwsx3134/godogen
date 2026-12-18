# Cozy Isle 開發進度與交接狀態

## 2026-12-18｜master｜Blender 5.3 舊城建築與 Gaussian Splat 展示（未提交）

- **已完成**：研究 Blender 5.3 的 splat 支援（能匯入與渲染，不能生成或匯出），結論見 [docs/GAUSSIAN-SPLAT-OLDTOWN.md](docs/GAUSSIAN-SPLAT-OLDTOWN.md)。在 Blender 中用 Python 建了兩棟原創中歐舊城建築（木骨民宅、石砌鐘樓）並匯出 GLB，再從同一份表面取樣成 3DGS PLY；Blender 5.3 原生匯入後辨識為 `GAUSSIAN_SPLAT`。Godot 端把 PLY 烘焙成 MultiMesh surfel，建造卡新增木骨民宅、石砌鐘樓、點雲鐘樓三種 2×2 建築。
- **重要檔案**：`tools/blender/build_oldtown.py`、`tools/blender/showcase_splats.py`、`tools/build_oldtown_scenes.gd`、`tools/capture_oldtown.gd`、`shaders/splat_surfel.gdshader`、`assets/models/old-town/`、`scenes/buildings/{timber_house,bell_tower,splat_bell_tower}.tscn`、`scripts/building_catalog.gd`、`scripts/hud.gd`（分類）、`scripts/building_item.gd`（預覽半透明改抓 `GeometryInstance3D`，讓 MultiMesh 也會變淡）、`tests/test_oldtown.gd`。
- **驗證（本次新跑）**：headless 匯入 exit 0、無 error；`xvfb-run -a godot --path . --script res://tests/test_oldtown.gd` → `OLDTOWN PASSED`；`godot --headless --fixed-fps 60 --path . --script res://tests/test_island_poc.gd` → `COZY ISLE POC PASSED`，`test_collection.gd`（同參數）→ PASSED。（不帶 `--fixed-fps 60` 時，落地動畫測試只等 24 幀會等不完 0.3 秒動畫而失敗，README 指令已補上參數。）截圖 [docs/previews/old-town-blender.png](docs/previews/old-town-blender.png) 與 [docs/previews/old-town-island.png](docs/previews/old-town-island.png) 已目視檢查。
- **未驗證**：手機真機效能（點雲鐘樓為 2.6 萬片 quad）；拖曳放置與提起的實際手感；真正照片掃描或 AI 生成的 splat（本機無 torch 訓練環境）。
- **已知限制**：surfel 用 alpha scissor，邊緣偏硬；`tools/blender/out/`（PLY、.blend）有 `.gdignore`，Godot 不掃描。`set_origin_ghost` 仍只處理 MeshInstance3D，提起點雲鐘樓時原位不會顯示半透明殘影。
- **下一步**：作者在桌機試放三種建築，決定點雲鐘樓要保留為展示品，還是改走真照片 splat 加第三方 addon。工作區未 commit、未 push。

## 2026-12-14｜master｜景觀收藏與首次擴島（未提交）

[收藏冊](docs/previews/album.png) 已接入島嶼選單。三種景觀永久記錄，暖燈迎客獎勵 4 點，足夠擴島一次。見 [實作計畫](docs/plans/2026-12-14-collection.md)、`scripts/collection_book.gd`、`scripts/main.gd` 和 `scenes/album.tscn`。

Godot 4.7 L2 在專案內用 `godot --headless --fixed-fps 60 -s tests/test_collection.gd` 和相同參數的 `tests/test_island_poc.gd` 均通過。新增三種條件、擴島後外圈建造與重讀不重獎檢查。已檢視桌面截圖，尚待真人依提示試玩及手機驗證。第二座島待試玩後決定，未 push。

## 2026-12-13｜master｜細粒子與分層建造抽屜（未提交）

- **專案與分支**：`prototypes/cozy-isle/`（`master`，未 commit／未 push；保留本工作區其他未提交內容）。
- **已完成**：建造抽屜改為分類列 → 可捲動卡片格的多層瀏覽（全部／居所／自然／設施／地標）；分類列只在抽屜開啟時出現，滑鼠／觸控點按與拖曳、鍵盤／手把焦點及 A／Enter 確認保留，Esc 先退回分類焦點再返回島面。日夜浮塵與建築落地塵土改成更小方形像素粒子，提高密度並降低速度，減少廉價的大顆粒感。
- **重要檔案**：`scripts/hud.gd`、`scenes/hud.tscn`、`scenes/main.tscn`、`scripts/island_controller.gd`、`README.md`。
- **驗證**：`HOME=/tmp godot --headless --path prototypes/cozy-isle --editor --quit` exit 0（環境的 editor socket listen 警告）；`HOME=/tmp godot --headless --path prototypes/cozy-isle --script res://tests/test_island_poc.gd` → `COZY ISLE POC PASSED`。尚未做 Android／iOS 真機與人工畫面驗收。
- **下一步**：作者實玩分類抽屜與細粒子尺寸；若確認方向，與其他 Cozy Isle 未提交修改一起整理 commit。工作區仍有多個既有未提交檔案，未自動 commit／push。

## 2026-12-11｜master｜階段性收斂與交接總結（未提交）

- **專案與分支**：`prototypes/cozy-isle/`（分支 `master`，尚未 commit，亦未 push）。
- **目標平台與方向**：Godot 4.7 原生手機橫式（`Mobile` Vulkan/Metal 渲染器，**不做 Web 版**）。

### 已完成（可直接開 Godot 試玩）
1. **規格與流程文件**：
   - [`docs/SPEC.md`](docs/SPEC.md)（Rev 2：技術路線研究、Low-Poly＋像素貼圖規範、效能預算、Pending 狀態機、5 人試玩門檻）。
   - [`docs/M2-ROADMAP.md`](docs/M2-ROADMAP.md)（M2-A → M2-A2 → M2-B → M2-C 正式三階段路線）。
   - 同步更新全 repo：[`AGENTS.md`](../../AGENTS.md)（第三方 Addon 索引與「Blockout → Medium Polish → 改善 Loop」開發順序）、[`prototypes/GAME_DEV_FLOW.md`](../GAME_DEV_FLOW.md)、[`prototypes/godot-kit/docs/THIRD-PARTY-ADDONS.md`](../godot-kit/docs/THIRD-PARTY-ADDONS.md)（4 個開源專案選型備忘與四層管理原則）與 [`prototypes/LESSONS.md`](../LESSONS.md)（新增 5 條實戰踩坑紀錄）。
2. **微縮世界、平滑有機地形與可擴張大島（M2-B + 進階地形）**：
   - `scripts/island_terrain.gd` + `scripts/island_controller.gd`：以 Godot 內建 `FastNoiseLite` 生成初始地形，並以 `SurfaceTool` 建立每格 `2×2` 細分的**平滑連續有機高度場網格（`SmoothTerrainMesh`）** 與**不透明細環清澈水塘面（`ContinuousWaterPlane`）**（僅 2 個 Draw Call，告別 Voxel 方塊階梯，同時保留建築 `1×1` 格子吸附）。
   - **島嶼擴張（`12×12 → 16×16 → 20×20`）**：點左上 **`＋擴島`** 向四周隨機生成新丘陵、水塘與花草，原建築與地形平移保留在中央，整體縮放 `IslandTerrain` 無舊邊界線。
   - **玩家地形雕刻（`⛰ 抬高` / `⛏ 降低` / `💧 水塘`）**：即時改變地表高度與水塘，並**即時連動既有建築高度與地形自適應**（例如燈塔腳下抬高立刻展開懸崖包覆石基）。
   - **自動避讓裝飾植披**：空草地隨機生成小花／碎草／鵝卵石，蓋建築或鋪參道自動隱藏讓位，拆除後長回。
3. **Kenney Retro Fantasy + Urban 積木組裝管線與 9 款建築**：
   - 透過 [`data/building_recipes.json`](data/building_recipes.json) + [`tools/assemble_kit_buildings.gd`](tools/assemble_kit_buildings.gd) 自動組裝 GLB、強制 `Nearest` 像素濾鏡與統一暖色調。
   - **9 款建築**：暖木小舍（GLB）、石磚望樓（GLB）、翠綠松木（GLB，支援 `0.6×～2.2×` 調高）、復古小店（Urban GLB，含遮雨棚與二樓陽台）、木造圍籬（四向自動連段＋漂浮綠色 `[＋]` 連點延長）、庭院暖燈（3D 火焰粒子＋無陰影 `OmniLight3D` 上限 16 盞）、懸崖燈塔（臨崖自動展開石砌基座＋夜間旋轉暖光）、微縮神社與朱紅鳥居（插下自動鋪設白砂石板參道與石砌台基）。
4. **核心操作手感、極簡抽屜 UI 與 `/game-feel` 回饋（M2-A + M2-A2）**：
   - **Q 彈互動縮放抽屜 UI**：所有按鈕掛載 [`scripts/cozy_button.gd`](scripts/cozy_button.gd)（繼承 `JuicyButton`）；平常螢幕 95% 淨空，底部只留 **`[🏠 建造]`** 與 **`[⛰ 地形]`** 兩顆按鈕，點擊才以 `TRANS_BACK` 彈跳展開清單抽屜，選取／拖曳建築後自動收合。
   - **防誤觸與精準點選**：支援按住卡片／物件直接拖曳滑格、編輯暫停自轉、雙指 Pinch Guard、3D AABB 精準點中高台／邊角屋頂、挪動原物件呈現真正 `TRANSPARENCY_ALPHA` 半透明、點島外空白天空關閉泡泡、10 步 Undo 與清空二次確認。
   - **`/game-feel` 與附圖風格畫質**：建築從 `+2.15m` 重力落下 → 觸地彈性壓扁回彈 → 腳下噴出 3D 塵土飛揚粒子環 → Camera `trauma^2` 微震 → 木質「咚！」合成落地音＋手機輕震；搭配《歧路旅人》移軸奶油景深、電影暖暗角、星夜螢火蟲／晴晝浮塵、`cozy_grass.gdshader`（苔蘚格紋＋坡度露岩＋泥沙岸緣）與 Mobile 兼容純疊加細描邊 `pixel_diorama_post.gdshader`。
   - **本機原子存檔**：`user://cozy_isle_save_v1.json`（`atomic_file.gd`），保存 `grid_size`、`terrain_seed`、`terrain_cells`、建築位置／朝向／樹高與日夜／自轉偏好，嚴格隔離 Pending 未確認狀態並向下相容舊檔。

### 部分完成／尚未完成（下一步清單）
1. **實玩檢驗核心 Loop（對應新開發順序：關卡 1）**：
   - 目前全系統 Blockout＋核心 Medium Polish 已可完整實玩；**尚未進行真人實玩評估「核心 Loop 好不好玩、什麼會讓玩家明天還想回來改島」**（若覺得缺遊玩動機，應優先補強 Loop 再投入正式美術）。
2. **M2-C 暖系微縮風格正式美術與貼圖重繪（尚未開始）**：
   - 依附圖進一步精緻化樹木（如櫻花樹／多層手繪葉團）、岸邊蘆葦碎石、建築細節與自繪 `32px/m` Blockbench `.glb` 替換。
3. **手機真機 15 分鐘效能基準測試（尚未開始）**：
   - 尚未在目標中階 Android（Snapdragon 778G 級）／iPhone 11 實機上量測「白天庭院、夜間 16 盞燈群、滿格轉島」15 分鐘熱穩態 `p95 ≤ 16.7 ms` 幀時間，以及 DoF／描邊後製各自的實機耗時。
4. **首輪 5 人手機玩家無協助試玩（尚未開始）**：
   - 依 `SPEC.md §4.4` 門檻（≥4/5 完成找回、≥3/5 說出視覺微調理由）。
5. **第二階段功能（使用者明確延期至 Gate 1 通過後）**：
   - 真實天氣與日夜 API（Open-Meteo HTTPS 串接＋雨雪 `GPUParticles3D` 粒子與環境白噪音）。
   - 多款預設 Terrain 主題（秋楓、冬雪、淺灘沙洲等）。
   - 網頁版（使用者明確決定不做 Web Export）。

### 驗證命令與結果／未驗證範圍
- **最新驗證層級**：**L2（場景建置＋Headless 匯入＋16 項整合回歸＋Repo 規則檢查）**。
- `Godot_v4.7-stable_win64_console.exe --headless --path D:\repo\godot\godogen\prototypes\cozy-isle --script res://tools/build_scenes.gd` → **`BUILD SCENES PASSED`**。
- `Godot_v4.7-stable_win64_console.exe --headless --path D:\repo\godot\godogen\prototypes\cozy-isle --script res://tools/assemble_kit_buildings.gd` → **`ASSEMBLE KIT BUILDINGS PASSED (4 buildings)`**。
- `Godot_v4.7-stable_win64_console.exe --headless --path D:\repo\godot\godogen\prototypes\cozy-isle --editor --quit` → exit 0，**0 SCRIPT / SHADER ERROR**。
- `Godot_v4.7-stable_win64_console.exe --headless --path D:\repo\godot\godogen\prototypes\cozy-isle --script res://tests/test_island_poc.gd` → **`COZY ISLE POC PASSED`**（全 16 大項通過）。
- `C:\Users\qazws\.local\bin\python3.13.exe -m unittest tests.test_repo_rules -v` → `prototypes/cozy-isle/` 0 違規（僅工作區既有 `levi-strongest` 7 檔在 ratchet 清單）。
- **未驗證範圍**：Android/iOS 真機觸控手感與 15 分鐘熱穩態幀時間、5 人盲測、以及最終美術精緻度人工驗收。

### 重要檔案
- 文件：[`docs/SPEC.md`](docs/SPEC.md)、[`docs/M2-ROADMAP.md`](docs/M2-ROADMAP.md)、[`README.md`](README.md)
- 場景：[`scenes/main.tscn`](scenes/main.tscn)、[`scenes/hud.tscn`](scenes/hud.tscn)、[`scenes/island_12x12.tscn`](scenes/island_12x12.tscn)、`scenes/buildings/*.tscn`
- 腳本：[`scripts/main.gd`](scripts/main.gd)、[`scripts/island_controller.gd`](scripts/island_controller.gd)、[`scripts/island_terrain.gd`](scripts/island_terrain.gd)、[`scripts/island_grid.gd`](scripts/island_grid.gd)、[`scripts/island_save.gd`](scripts/island_save.gd)、[`scripts/hud.gd`](scripts/hud.gd)、[`scripts/cozy_button.gd`](scripts/cozy_button.gd)、[`scripts/diorama_camera.gd`](scripts/diorama_camera.gd)
- Shader：`shaders/{pixel_diorama_post,cozy_grass,cozy_water,shrine_sand,hd2d_vignette,grid_overlay,footprint_box}.gdshader`
- 工具與測試：[`data/building_recipes.json`](data/building_recipes.json)、[`tools/assemble_kit_buildings.gd`](tools/assemble_kit_buildings.gd)、[`tools/build_scenes.gd`](tools/build_scenes.gd)、[`tests/test_island_poc.gd`](tests/test_island_poc.gd)

### 工作區未提交狀態與下一步
- **工作區狀態**：`prototypes/cozy-isle/` 為新建未提交目錄；另更新了 `AGENTS.md`、`Progress.md`、`prototypes/GAME_DEV_FLOW.md`、`prototypes/LESSONS.md`、`prototypes/godot-kit/docs/THIRD-PARTY-ADDONS.md`；未觸碰其他原型既有修改，未自動 commit 或 push。
- **下一步**：作者實玩檢驗「擴島＋雕刻地形＋擺放建築＋日夜光影」的核心 Loop 好不好玩；決定要優先補 Loop 玩法動機、調視覺精緻度（M2-C 櫻花／水岸／Blockbench 換皮）、或是先匯出 Android/iOS 真機量測效能。
