# levi-strongest 進度

## 2026-12-10：迴旋斬大絕、撞牆裂痕、巨人慢轉身與後頸爆擊、鋼索追擊、傷害數字彈跳（未提交）

分支 master。這次只改戰鬥手感與表現，沒碰美術流程（12-09 的 Hunyuan3D 工作照舊等使用者）。

### 使用者要求
1. 迴旋斬要有絕招表現：橫幅或大絕演出、高速迴旋、沿目前路徑加速、破壞力加強。
2. 撞到樹、牆也要有裂痕，但不要太耗效能。
3. 巨人追擊能力強一點、轉身慢一點；砍背後脖子算爆擊。
4. 追擊：殺了巨人之後射勾爪、加速、攻擊下一個最近的目標。
5. （中途追加）傷害數字參考 `prototypes/godot-ui`：由下往上的漸層、越下越亮、白邊、多個數字重疊且新的蓋在上面、往上淡出、出場由小彈到大。

### 做了什麼
- **迴旋斬大絕**：
  - `player_controller.gd`：`activate_spin()` 沿目前方向加速（×1.35、至少 1100、上限 1400）；迴旋中不減速、傷害 ×1.6；範圍 28 → 36；旋轉速度 26 → 42 rad/s。
  - 新 `scenes/spin_cut_in.tscn`＋`scripts/spin_cut_in.gd`＋`shaders/speed_lines.gdshader`：暗幕、白閃、斜向速度線橫幅、技能圖示、「迴旋斬」彈入。場景由 `tools/build_cut_in.gd` 用 SceneBuilder 存一次（10 個 node），之後以 `.tscn` 為準。`hud.play_cut_in()` 由 `main.gd` 接 `spin_started`。
  - `combat_clock.gd` 新增 `slow_motion()`：橫幅期間戰鬥 ×0.12、0.6 秒。
  - 表現：2.5D overlay 畫三層投影刀環（龍捲風狀，帶殘影）；2D 地上三把刀＋殘影；軌跡變粗變藍；沿路每 0.06 秒留風圈。
- **裂痕**：
  - 兵長新增 `surface_hit(at, normal, speed, tree)`，撞牆、撞樹時發出（巨人與 Boss 身體不算，用碰撞層 4 判斷）。
  - `scripts/crack.gd`：程式畫一張 96 px 的裂痕貼圖，只畫一次、所有裂痕共用。
  - `combat_feedback.gd`：地上裂痕 Sprite2D，10 個循環重複使用，4 秒淡出。
  - `view3d.gd`：Sprite3D 貼在牆面或樹幹上，也是 10 個循環。樹幹半徑從 GLB 量出來（tree-high 0.2、tree 0.125 模型單位）。
  - 速度 < 250 不留裂痕。
- **巨人**：
  - `titan.gd` 讓一般與硬質化巨人沿 `facing` 走，限速轉身（一般 1.3、硬質化 0.9 rad/s），還沒轉過來時走得慢，只攻擊前方 ±70° 的兵長；出怪保護期內直接面向兵長。
  - 移速：一般 22 → 38，硬質化 15 → 22。
  - 2.5D 與 iso 畫面的巨人改朝 `facing`，不再永遠看著兵長。
- **後頸爆擊**：刀從背後 ±55° 進入算後頸，傷害 ×2.5，兵長發出 `nape_struck`；`combat_feedback` 跳「後頸！」（在數字上方）、停頓、小震屏。地上在巨人背後畫紅弧；2.5D 裡巨人背對鏡頭時，頸後有閃動紅點。
- **鋼索追擊**（天賦／局內技能，條件不變）：
  - 範圍 140 → 320 px，任何方向都算，只取最近的目標，仍不能隔著樹或牆。
  - 速度至少 950 再 ×1.3；`hook_target` 持續追蹤目標最多 0.6 秒、不減速，砍到、撞牆或目標死掉就放開。
  - 鋼索改成一條持續的線，0.07 秒射出去，勾住期間跟著兩端；2.5D 從兵長手部連到巨人胸口。
  - F1 新增「本局開啟追擊」。說明文字同步更新。
- **傷害數字**：
  - `damage_number.gd`：每個字由 0.2 倍以 back ease 彈到約 1.2 倍再回到 1，0.2 秒，`pop_time`／`pop_from`／`pop_overshoot` 可調；爆擊星也會彈。
  - 漸層加強下方亮度：一般 `ff5a00` → `fff7b8`；爆擊 `d4062b` → `ffd9e6`。
  - 彈完才上飄 40 px，邊飄邊淡出。
  - 連續命中的疊放間距 30 → 18 px，新的數字和舊的重疊並蓋在上面（後加入的節點後畫）。

### 驗證
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest`：PASS play、PASS rules、PASS run（最後一次在全部修改之後）。
- 新增與改寫的測試：
  - `test_run`：追擊勾最近的巨人（含後方）、鋼索加速並拉進目標再放開；迴旋沿原方向加速、播橫幅並慢動作、保持速度；`_test_nape_critical`；`_test_titan_turning`；`_test_surface_cracks`；`_test_view_3d` 的牆面裂痕朝向。
  - `test_play`：數字重疊且新的在上面、彈出曲線由小到超過 1.15 再回 1。
- 離屏截圖（xvfb，2.5D 預設畫面，`--fixed-fps 60`）已看過：橫幅停留、旋風刀環、上牆牆面與牆腳的裂痕、130 的後頸爆擊、背對鏡頭巨人的頸後紅點、數字漸層與白邊。截圖在 scratchpad，沒有放進專案。

### 未做／限制
- 沒有人工試玩：手感數值（巨人 38 的移速、轉身速度、×2.5 後頸、迴旋不減速 3 秒）還沒人實際玩過，可能太強或太難。
- 2.5D 側牆內面從鏡頭只看得到細邊，側牆裂痕主要靠地上那塊。
- 橫幅期間畫面中央被蓋住約 0.9 秒（戰鬥同時放慢）。
- 迴旋音效仍是原本的合成佔位音，沒有專門的大絕音效。
- 沒驗手機效能，也沒做網頁匯出。

### 下一步
- 使用者試玩手感，再調 `combat_config.tres` 的 Spin skill、Pursuit、Enemies 組。

## 2026-12-09：大廳 UI 訂為 TODO；戰場回到 3D，用 Hunyuan3D 流程生新模型（進行中，未提交）

### 使用者要求
- 大廳（主畫面）UI 訂為 TODO。
- Isometric 風格不如原本的 mini，但 mini 太卡通，色調和模型要調。
- 依 `docs/hunyuan3d/GUIDE.md` 生成素材：
  - 角色在 Hunyuan3D 之後用 Mixamo 綁骨、挑動作。
  - 參考圖用 Codex 生成與微調。
  - 風格選「稍寫實的低多邊形」。

### 做了什麼
- README 新增「TODO」段：大廳 UI、戰場美術。
- `main.gd` 的 `view_3d` 預設改回 true，2.5D 是預設畫面。測試仍然明確指定 2D，不受影響。
- 參考圖 27 張，全部用 agent-sprite-forge 走本機 Codex 生成：
  - 角色 5 個 × 正、左、背。兵長多一張重生的正面：第 1 版披風墨綠，太像調查兵團。
  - 場景與掉落物 10 張：牆、城門、塔、樹、岩石、木桶堆、瓦斯罐、刀刃箱、裝備寶箱、刀刃。岩石和刀刃各多一張：第 1 版灰底配灰色物件，去背時被吃掉。
- Prompt 與 `gen.sh` 在 `art_src/h3d/`，原圖在 `art_src/gen/h3d/`（已加進 .gitignore）。
- 用 `hunyuan3d-colab/tools/prepare_multiview.py --rembg --zip` 去背、補成 1024 方形並打包，放在 `D:\repo\godot\hunyuan3d-colab\inputs\`，共 15 組。
  - QA：同一角色三個視角的頭頂、腳底高度差都在 10 px 以內（1024 畫布）；用洋紅底檢查過，沒有殘留背景，也沒被吃掉的部分。
- 交接清單在 `art_src/h3d/README.md`：Colab 每個素材的設定與遊戲內高度、Mixamo 每個角色要挑的動作，以及回來後的匯入步驟。

- **後來改成先只做兵長**：
  - 使用者給了公仔照片、要求高度還原。這等於照搬既有角色，所以 Claude 沒有照做，改成原創的「最強兵士」：炭灰披風、深藍灰外套、黃銅鋼瓶、大腿刀鞘。
  - 照片加進 `.gitignore`。
  - 正、左、背三視圖重生並整理到 `inputs/levi`，舊的那組改名 `levi_v1`。細節見 `art_src/h3d/README.md`。

### 等使用者
- 先在 Colab 只跑 `levi`（2mv-turbo、multiview）。其他 14 組暫緩。原本寫的：在 Colab 跑 15 個素材，把 `<名稱>_textured.glb` 放進 `hunyuan3d-colab/outputs/`。
- 角色 GLB 回來後，我先轉成 OBJ zip，再由使用者上傳 Mixamo。

## 2026-12-08（晚上）：戰場改回 2D，用 Isometric Miniature 素材（未提交）

### 使用者要求
- 回報 `wave_director.gd:60`「previously freed」報錯。
- 覺得用 Isometric Miniature 搭配 sprite 圖做比較好。
- 選擇：改回純 2D 斜視角；人物用 Isometric 的 Male。

### 做了什麼
- **報錯**：巨人死後會在自己的 `_process` 裡釋放。暫停或在選技能畫面時 `wave.tick` 停了，那段時間不會把它移出清單，恢復後就讀到已釋放的節點。
  - `tick` 先用 `is_instance_valid` 篩掉，而且是在原陣列上直接刪，因為兵長拿著同一個陣列。
  - `cleared()`、`alive()` 也改成碰到已釋放的巨人不會出錯。
  - 回歸測試：殺一隻巨人、暫停、等它釋放、再恢復。舊程式重現同一行錯誤。
- **新畫面**：`scenes/iso_view.tscn`、`scripts/iso_view.gd`，是預設的戰鬥畫面。
  - `tools/build_iso.gd` 產生 `iso_view.tscn` 與 `assets/art/iso/floor_tileset.tres`，並在 `main.tscn` 的 Levi 後面加上 IsoView，Fx／HitFx 的 z 設 2。
  - 地板：泥地，中間一條石板路通往城門，中央一塊石板廣場。
  - 牆：上方城牆＋開著的城門，左右兩側也有牆。場邊放道具；每棵「樹」放一根石柱。
  - 角色都是 Male：8 方向 × 待機／跑步／撿東西，用大小和 `shaders/iso_sprite.gdshader` 的重新上色區分。
  - 血條、「!」、Boss 弱點畫在 Overlay。
- `main.gd` 的 `view_3d` 預設改成 false，2.5D 畫面保留但不用。
- `look.gd` 新增 `in_3d`：只有 3D 畫面時，掉落物才縮成地面光圈。
- `export_iso.py` 加上地板條、城牆、石柱，以及 Male 的圖集與 json。

### 驗證
- `run_tests.sh prototypes/levi-strongest`：PASS play、PASS rules、PASS run。
- 新增 `_test_iso_view`：每隻巨人一個 sprite、每棵樹一根石柱、按兵長上半身能瞄準、往上發射後 sprite 面向上。
- 離屏截圖：一般關卡 `dbg/i_stage.png`、Boss 關 `dbg/i_boss.png`。戰鬥場景跑 600 格，沒有錯誤。

### 未做／限制
- 素材限制：只有一個人類角色，所以巨人只是放大加換色；沒有攻擊動作，用「撿東西」的蹲起代替預備攻擊；也沒有樹。
- `main.tscn` 仍掛著 View3D。雖然一開局就釋放，但 3D 模型還是會被載入、也會被匯出。等使用者決定要不要刪掉 2.5D 這條路。
- 上方城牆大半被 HUD 蓋住。
- 沒有人工試玩、沒驗手機效能，也沒做網頁匯出。

## 2026-12-08（傍晚）：戰場地圖與角色改用 Kenney mini／Isometric Miniature（未提交）

### 使用者要求
- 用 `D:\repo\godot\model-assets` 的 Kenney mini 系列與 isometric-miniature 系列製作地圖；人物也先用裡面的代替。

### 做了什麼
- **地圖**（`tools/build_scenes.gd` 的 `_view3d`，`view3d.tscn` 刪掉重產；它之前沒被手動改過）：
  - 兩側和上方的牆換成 mini-dungeon `wall`，側牆內面掛 `banner`，上方中間是 `wall-opening`＋`gate`，兩旁各一根 `column`。
  - 場內放不擋路的 `patch-grass`、`patch-dirt`、`plant`、`stones`。
  - 牆外放 mini-forest 的帳篷、旗、箭靶、岩石、樹林、柵欄，再加 12 個 Isometric Miniature Farm／Dungeon 立牌：乾草、木箱、木桶、麻袋、矮柵欄、寶箱。立牌由 `art_src/export_iso.py` 裁切，放在 `assets/art/iso/`。
  - Castle Kit 模型刪除。
- **樹**：用 2D 的樹位置放 mini-forest `tree-high`／`tree`，高 3.8 m。被撞時閃白、壓扁。
- **角色**：新增 `scenes/actors/{levi,normal,abnormal,armored,boss}.tscn` 與 `scripts/mini_actor.gd`。
  - 對照：兵長是 human 雙手持劍；一般巨人是 orc；奇行種是 employee；硬質化是藍灰的 orc；Boss 是放大、偏紅的 orc。
  - 動作照狀態切換，對照寫在 README。
  - 受擊閃白用 `shaders/flash_overlay.gdshader`。
  - 身高調成兵長 1.7、一般 2.5、奇行種 2.9、硬質化 2.7、Boss 5.2 m，`look.gd` 的 `HEIGHT` 同步。
- **掉落物**：瓦斯是 `potion`、刀刃是 `weapon-sword`、裝備是 `chest`，會旋轉、上下浮動。
- **光線**：環境光 0.3 改成 0.12，Kenney 的淺色調才不會過曝。
- 先前生成的角色立繪留在 `assets/art/chars/`，戰場暫不使用。

### 驗證
- `test_run` 的 2.5D 案例加了兩項：兵長模型在播 `idle`、牆超過 30 塊。`run_tests.sh prototypes/levi-strongest`：PASS play、PASS rules、PASS run。
- 用 xvfb 離屏截圖看過一般關卡與 Boss 關（scratchpad `dbg/m_stage.png`、`m_boss.png`）。

### 修正：「Trying to assign invalid previously freed instance」（使用者回報，`view3d.gd:158`）
- **原因**：`for t: Node2D in main.wave.titans` 帶了型別。巨人被釋放後，到下一次清理前還留在清單裡，迴圈一拿到它就在賦值時報錯，裡面的 `is_instance_valid` 擋不到。
- **修正**：`_sync_titans` 和 `_draw_overlay` 的迴圈變數拿掉型別，`key` 改成明確寫 `int`。
- **回歸測試**：`_test_view_3d` 先 `free()` 一隻巨人、留在清單裡，再跑一幀畫面。用舊程式跑會因為 SCRIPT ERROR 判 FAIL；修好後 PASS play、PASS rules、PASS run。

### 未做／限制
- 沒有人工試玩手感，網頁版、手機效能都沒驗。這次每隻角色都是帶骨架的模型，而且開了方向光陰影。
- 動作只是對應到現有的片段：沒有真正的迴旋動作，是 `attack-melee-right` 加上整個身體旋轉。

## 2026-12-08（下午）：2.5D 畫面、生成美術、弓箭傳說風格介面（未提交）

### 使用者要求
- UI 還不像弓箭傳說，素材一併補上；畫面改成 2.5D；素材用另開 pane 的 GPT 或 agent-sprite-forge 的 flow 做。

### 做了什麼
- 素材：用 agent-sprite-forge 的 flow，路線 `local:codex-cli`（本機 Codex `image_gen`），在本 session 直接跑，沒有另開 pane。角色 6 張（兵長站姿／衝刺、三種巨人、Boss）＋巨木，圖示 42 個（4 張圖示表切格），章節卡 2 張、草地貼圖。紀錄、選用的 take 與重新匯出方法在 `art_src/README.md`；`art_src/.gitignore` 排除 takes 與中間檔（約 63 MB）。兵長第 1 版太像動畫角色，已改成原創造型重生。
- 2.5D：`view3d.tscn`／`view3d.gd`。2D 模擬不變，3D 鏡頭俯角 60°；2D 世界用共用 World2D 的 SubViewport 畫到 3D 地面（預警圈、瞄準箭頭等照舊），角色、巨木、掉落物是看板（`billboard.tscn`、`shaders/billboard.gdshader`），城牆／塔／城門用 Kenney Castle Kit（CC0）。血條、「!」、Boss 弱點、傷害數字、連斬字、刀光改畫在螢幕座標。輸入用鏡頭射線換回地面座標；按兵長用螢幕上的身體線段判定。
- 介面：專案主題 `assets/ui/theme.tres`（`tools/build_theme.gd`）：圓角厚底按鈕、白字深色描邊、深藍金框面板、黃色主按鈕、深色分頁列；字型換成 jf open 粉圓（OFL）。主畫面改成整面章節插畫、星章等級、體力膠囊、圖示分頁列、黃色「開始」鈕；三選一改成橫排圖示卡；天賦格、技能鈕、愛心、背包都換上圖示；裝備畫面改成中間兵長、左右裝備欄、稀有度底色的方塊背包。
- 重產 hud／main／hub／inventory／item_card／talent_node／talent_tree／choice_card，新增 billboard／view3d（都是今天自己產生、沒被手動改過）。刪掉 `chapter_art.gd`、`look_preview.gd` 與用不到的 Kenney 模型。
- 又踩到 `script = null`（推斷成 Variant 的警告被當錯誤），LESSONS 該條記為 ×3；另記 3 條新坑（看板被俯角壓扁、Compatibility 亮度、測試裡殘留的手動 UI 吃掉點擊）。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`。測試照舊跑純 2D（`view_3d = false`）；`test_run` 新增 2.5D 案例：螢幕↔地面來回誤差 < 1 px、每隻巨人一個看板、在螢幕上按兵長身體開始瞄準、往下拖讓兵長往場地上方飛、離開戰鬥後還原 2D。
- 匯入、主畫面 300 幀與戰鬥 400 幀冒煙（xvfb）沒有錯誤；所有 `.tscn` 的 `script = null` 為 0。
- xvfb 截圖（scratchpad `dbg/`）：主畫面戰役／天賦／裝備分頁、第 5 關 2.5D 戰場、Boss 戰、三選一、閘門、結算。
- **未驗證**：真人手感（2.5D 下瞄準與拖曳的感覺、樹擋住兵長時看不看得到）、手機效能（多一個 SubViewport 與 3D）、網頁版匯出（圖片已設無損匯入）、在編輯器裡改 HUD 後執行。

### 已知限制
- 角色只有單張靜態圖，動作靠 shader 彈跳／壓扁／旋轉；沒有走路或揮刀動畫（要影片路線）。
- 裝備不會改變 2.5D 戰場上的兵長外觀。
- 主畫面商店、設定仍是「尚未開放」；沒有金幣與寶石。

## 2026-12-08：弓箭傳說式章節流程、Boss、空中轉向天賦（未提交）

### 使用者要求
- 繼續做：空中轉向做成天賦、Boss；裝備平衡／掉落率等試玩、手機實機測試。
- 通關模式像弓箭傳說：一章裡有好幾個小關，最後是 Boss，結束後回主畫面升級或整理裝備。先研究弓箭傳說的 UI／UX flow，做一個一模一樣的，使用者再改。

### 研究
- `docs/chapter-flow.md`：弓箭傳說的流程圖與對照表。來源是網路攻略（體力 5／局、12 分鐘回 1、上限 20；天使二選一；惡魔換血；天賦花金幣隨機；三件合成），主畫面分頁位置、關卡門、清關才吸經驗是憑記憶，文件裡有標。
- 只照搬流程與版面結構，名稱、圖、配色都是原創。

### 做了什麼
- 主畫面 `hub.tscn`／`hub.gd`（現在是 `run/main_scene`）：上方帳號等級、經驗條、體力與回復倒數；下方五分頁 商店｜裝備｜戰役｜天賦｜設定（商店、設定是「尚未開放」）；戰役分頁有章節卡（`chapter_art.gd`）、左右切章、最佳紀錄、「開始　體力 5」。裝備與天賦分頁直接用原本的 `inventory.tscn`、`talent_tree.tscn`，隱藏關閉鈕。
- `profile.gd`：帳號等級／經驗（每升 1 級天賦點 +1，取代每清一波 +1）、體力（存時間戳）、各章最佳關數、解鎖章節，存 `user://levi_profile.json`。
- `chapters.gd`：兩章各 10 關，第 5 關精英、第 10 關 Boss；第 2 章每關多 2 隻、血量 ×1.4。刪掉 `data/waves/wave_1..3.tres`；`WaveDefinition` 加 `hp_scale`。
- `main.gd` 改成章節 RunDirector：關卡不回血；清關時這關的局內經驗入帳，升級就三選一局內技能（`run_skills.gd`，用 kit 的 `card_draft.gd`）；第 2、7 關後天使（治癒 2 心／一個技能）；上方閘門（`gate.gd`）打開，射進去才進下一關；歸零先問復活（每局一次免費）；結算顯示章節、到達關數與新紀錄、斬殺、連斬、時間、帳號經驗與升級、本局裝備，「繼續」回主畫面。暫停改成「繼續／放棄這局」並列出本局技能。
- Boss（`boss.gd`、`boss.tscn`、`titan.gd` 加 `weak`／`nape` 兩種）：實體身體、左右手與眼睛三弱點（80 HP）、全破後跪下露後頸、一刀討伐；每 3.6 秒在兵長位置預警 1.1 秒後砸地，站著或慢速飛行會中。討伐必掉 1 件裝備。
- 空中轉向天賦（氣分支第 5 格，2 級）：飛行中按畫面任何地方 → 停在空中、世界變慢 → 拖曳放開重新出發；取消恢復原速度、不扣次數；飛行時間照算。`player_controller.gd` 新增 `REAIM` 狀態。
- `build_stats.gd` 加上局內技能那一層。HUD 重產：上緣局內經驗條、等級、關卡字、三選一（`choice_card.tscn`）、復活、結算；拿掉標題、天賦樹與裝備（移到主畫面）。`talent_node` 高度 112 → 92，讓五格的氣分支放得下。
- F1 面板：戰鬥多「局內經驗 +10」「跳到 Boss 關」「Boss 弱點血量」「清掉這一關」；主畫面有補體力、帳號經驗 +50、解鎖全部章節、天賦全滿、給裝備。
- 重產 `hud.tscn`、`main.tscn`，新增 `hub.tscn`、`boss.tscn`、`choice_card.tscn`。重產前在 scratchpad 複本重跑產生器比對（只差 unique_id），確認沒被手動改過。
- 踩到新坑：實例化的全螢幕子 scene 放在一般 Control 底下，`pack()` 存出 `layout_mode = 0`，執行時尺寸 0×0。已修產生器並記進 `LESSONS.md`。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`，連跑兩次都過；改版面後再跑一次也全過。`test_run.gd` 改寫流程部分並新增 Boss、空中轉向、帳號存檔、主畫面案例（見 README 測試表）。測試存檔都用 `user://test_*`；確認真實存檔路徑只剩 logs／objectdb_snapshots／shader_cache。
- 匯入、主畫面與戰鬥各 120 幀冒煙沒有錯誤；所有 `.tscn` 的 `script = null` 為 0。
- xvfb 截圖（scratchpad `dbg/`）：主畫面戰役／天賦／裝備分頁、第 1 關 HUD、升級三選一、閘門、Boss 戰、暫停（本局技能）、結算。修了：三選一背後透出清關字、天賦分頁「重置」壓到下方分頁、經驗條沒有底色。
- 一次跑測試時 `test_run` 的技能鈕案例失敗過一次（按下時鈕還是 disabled），之後三次都過，沒查出原因，可能是時序。
- **未驗證**：真人手感與難度（一章 10 關的長度、Boss 好不好打、空中轉向手感）、機器人整局沒有重跑、裝備數值與掉落率、手機。

### 下一步
1. 使用者試玩整個流程，告訴我要改哪些（例如要不要體力、商店／金幣要不要做、天使與惡魔、關卡數）。
2. 尚待確認的舊預設：平砍穿刺減速 12%。天賦點來源已改成帳號升級。
3. 手機實機測試（使用者自己做）。

## 2026-12-08：裝備系統——掉落、背包、裝備欄、稀有度、三合一、造型（未提交）

- 使用者要求：除了天賦還會掉裝備，要有背包和裝備欄；裝備分頭、身體、武器、腳，會改變兵長的造型；三件同性質合成一件；分 N／R／SR／UR；裝備有不同能力。
- 我的預設、還沒問使用者：
  - 裝備永久保留、有存檔，比照天賦。
  - 「同性質」解讀為同一件裝備、同一個稀有度。
  - 造型全部是原創的士兵佔位造型，不畫動畫裡的李維。
- 新增：
  - `armory.gd`：12 件裝備、四個欄位、稀有度倍率 1／2／3.5／6、掉落機率 75／20／4.5／0.5%、三合一、存讀檔（存檔在 `user://levi_armory.json`）。
  - `build_stats.gd`：匯總天賦與裝備，取代兵長直接讀天賦。
  - `soldier_look.gd`：依裝備畫兵長；兵長身體改用它來畫。
  - `inventory.gd`、`item_card.gd`、`look_preview.gd` 和 `inventory.tscn`、`item_card.tscn`。
  - 掉落物新增 gear 種類（依稀有度上色的箱子）；撿到後跳出稀有度顏色的字並播放音效 `gear`。
  - 傷害改用 `Rules.damage(..., damage_multiplier)`。最大血量是設定值加上 `max_hp_bonus()`。巨木借力會加上鐵靴的加成。
  - F1 面板：每種裝備各給 3 件 N。
- 重產 `talent_tree.tscn`（加「裝備」鈕）和 `hud.tscn`（標題與結算加「裝備」鈕、加入 `%Inventory`）。重產前確認從上次產生後沒被手動改過，也沒有編輯器開著；之後把 `inventory.tscn` 的底色直接改成不透明，產生器也同步改了。
- 修了兩個時機敏感的測試：數字堆疊改成連續直接命中兩次；按技能鈕前多等一個畫面幀。
- 驗證：
  - `run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`。新增的檢查見 README 測試表。
  - 測試的存檔都用 `user://test_*`，跑完刪掉；確認真實存檔路徑裡只剩 Godot 自己的 logs／shader_cache。
  - xvfb 截圖：裝備畫面（四欄依稀有度上色、說明含合成後能力、背包）、戰場上穿裝備的造型、依稀有度上色的裝備箱。
- 未驗證：掉落率是否讓人想繼續刷、裝備數值平衡、手機上裝備畫面的觸控大小。

## 2026-12-08：刀光殘影改成命中時出現（未提交）

- 使用者要求：刀的軌跡要在砍到巨人的那一下出現，像刀的殘影。
- 新增 `scripts/slash_trail.gd`、`scenes/slash_trail.tscn`（由 `tools/build_scenes.gd` 產生，其他 scene 沒有重產）。命中時由 `combat_feedback.gd` 在巨人位置生成：彎月刀身 0.1 秒掃過巨人，後面拖 6 道漸淡殘影（斬殺 9 道、加粗），掃過處留白色刀痕再淡出 0.22 秒；連續命中左右交替；刀鈍到底時變灰。
- 拿掉飛行中一直揮的新月軌跡（`player_controller.gd`），也拿掉 `kill_fx` 的直線刀光，只留蒸氣。
- 驗證：`run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`（`test_play` 新增：一次命中一道刀光、斬殺是加粗版）。xvfb 連拍放大圖確認刀身、殘影與刀痕；第一版太細太淡，已加粗、提高殘影不透明度，並讓弧線正面穿過巨人。
- 未驗證：實際手感。

## 2026-12-08（凌晨）：資源與成長重做——迴旋技能、刀刃與瓦斯靠掉落、三種巨人定位、永久天賦樹（未提交）

### 使用者要求與確認
- 旋轉改成技能：累積氣力後點擊觸發 → 確認用右下角技能鈕，飛行中按下迴旋約 3 秒。
- 一般平砍要有揮刀軌跡（動畫之後再補）。
- 敵人定位表：一般巨人＝貫穿型（迴旋穿過維持速度與連殺）；奇行種＝移動型彈板（快速移動、改變碰撞位置、擊殺回瓦斯與加速）；硬質化巨人＝反彈型（正面反彈，需要角度或速度才能斬）；巨木＝加速彈板（快速變向、恢復速度）。
- 刀會鈍、氣瓶會空，要靠巨人掉落補 → 確認：瓦斯用完還能弱發射；刀刃用備用刀組數制。
- 強化做成天賦樹 → 確認：**永久保留、跨局累積**（要存檔）。點數來源是我的預設（每清一波 +1、勝利 +1），使用者還沒確認。
- 我的預設、待確認：沒迴旋時平砍一般巨人仍可穿刺，但每刀 -12% 速度。

### 做了什麼
- `talents.gd`（取代 `ability_runtime.gd`）：刃／氣／迴旋三條，各 4 格，要照順序點，可重置。存在 `user://levi_talents.json`，透過 kit 的 `atomic_file.gd` 寫入，舊檔留 `.bak`；讀檔時會夾住等級、忽略不認得的 id。`talent_tree.tscn`／`talent_node.tscn`：從標題、清波、結算都能打開，清波時的按鈕是「下一波」。
- 刪除 `upgrade_panel`／`upgrade_option` 的 scene 與腳本，以及 `ability_runtime.gd`。
- `player_controller.gd` 的改動：
  - 瓦斯跨發保留，沒瓦斯時固定最小力道發射。
  - 刀刃每刀耗損，鈍了自動換備用刀，沒備用刀時傷害剩 40%。
  - 命中與斬殺累積氣力，`activate_spin()` 觸發迴旋。
  - 平砍穿過一般巨人時減速；巨木借力；奇行種當彈板並在碰撞時受傷。
  - 硬質化巨人用 collision exception 切換能不能砍。
  - 新增新月形揮刀軌跡，以及 `blocked`／`blade_swapped`／`spin_started` 三個 signal。
- `titan.gd`：新增 armored 種類（轉身、正面甲殼弧）；奇行種改成亂竄；`titan.tscn` 加 `%Body`（EnemySolid），碰撞圓每個實例各自複製。
- 掉落：`pickup.gd`／`pickup.tscn`，由 `main.gd` 決定掉不掉、處理撿取；清波時自動收掉落。
- HUD 新增瓦斯／刀刃量表 `gear_gauge.gd` 和技能鈕 `skill_button.gd`；結算顯示得到的天賦點。
- 震屏多了「發動迴旋」這一項。新增音效 clang／blade／spin／pickup。
- 波次：第 2 波 20 一般＋4 奇行種；第 3 波 20 一般＋6 奇行種＋2 硬質化。
- F1 面板：天賦全滿、天賦點 +5（兩者都會存檔）、補滿瓦斯與刀刃、氣力全滿。
- 重產 `titan`／`hud`／`main`，新增 `pickup`／`talent_node`／`talent_tree`。重產前確認舊檔沒被手動改過；產生後所有 `.tscn` 的 `script = null` 都是 0。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`。測試的天賦存檔各自用 `user://test_*_talents.json`，跑完刪掉。
- 匯入與主場景 120 幀冒煙測試沒有錯誤。
- 機器人整局（scratchpad `runbot.gd`，`--fixed-fps 60`，種子 11／22／33，不點天賦，氣力滿就迴旋）：三局都勝利，戰鬥時間 371～392 秒，51～55 發殺 64 隻，最高連斬 6～8；備用刀用完、瓦斯剩 3～4.3 罐，滿血，各得 4 點。
- 確認真實存檔路徑（`~/.local/share/godot/app_userdata/Levi — Humanity's Strongest/`）裡沒有 `levi_talents.json`；機器人用的 `bot_talents.json` 已刪除。
- xvfb 截圖：技能鈕集滿、迴旋中、硬質化與奇行種外觀、地上的掉落、左上量表、天賦樹。
- **未驗證**：真人手感與難度、平砍減速 12% 是否太重、點數給法、手機。

### 下一步
1. 使用者試玩並確認兩個預設：平砍穿刺減速、天賦點數的給法。
2. 空中轉向做成天賦（M4 剩下的部分）、Boss（M5）。

## 2026-12-08：M3 完成——三波＋升級、巨人移動與預警攻擊、血量、旋轉斬與追擊（未提交）

### 使用者要求（2026-12-07 深夜）
- 傷害數字每個字要有白色邊框，漸層上橘下黃；然後繼續把遊戲做下去。

### 做了什麼
- 傷害數字：白色描邊，填色改成真正的垂直漸層（`shaders/damage_number.gdshader`：填字畫成標記色，shader 依區域 y 換成漸層）。一般是上橘下黃，爆擊是上紅下粉。字的彈出改成用字級放大，不再用 draw transform，因為 transform 會讓 shader 的 y 不準。
- **M3**：
  - `main.gd` 改成 RunDirector：標題 → 3 波 → 結算。狀態有 TITLE／WAVE_ACTIVE／WAVE_CLEAR／UPGRADE_SELECTION／PAUSED／VICTORY／DEFEAT；同一 tick 裡陣亡優先於清波；結果只決定一次。
  - 新增 `wave_director.gd` 與 `data/waves/wave_1..3.tres`（12／24／24＋6 奇行種）：先在出怪點加隨機偏移生成，其餘陸續補，同時在場有上限；出怪避開樹、兵長和其他巨人；還有待生成的巨人時波次不會結束。
  - 巨人走向兵長，貼近時紅圈＋「!」預警 0.6 秒後攻擊，冷卻 2.5 秒，出場後 1 秒內不動也不攻擊。
  - 左上角 5 顆心；受傷扣 1、無敵 1.5 秒（閃爍）、畫面紅閃＋震屏；瞄準與飛行中不受傷；清波回 1 血。
  - 新增 `ability_runtime.gd`：第 1 波後解鎖旋轉斬（速度 ≥ 450 時範圍 28＋旋轉刀光）、第 2 波後解鎖追擊（錐形 65°、140 px、不能隔著樹或牆、每發最多 5 次、鋼索線）。四種強化各 3 級，清波後三選一，不重複。
  - `upgrade_panel.tscn`／`upgrade_option.tscn`、標題、結算（斬殺、最高連斬、時間、再來一次、回標題）。
  - 回饋拆成 `combat_feedback.gd`。新增佔位音效 pursuit／hurt／clear／unlock／defeat。
  - F1 面板：解鎖全部能力、補滿血、巨人靜止、清掉這一波、一般巨人移速、狀態／剩餘／待生成讀數。
- 重產 `main.tscn`、`hud.tscn`（先確認從 12-07 產生後沒被手動改過，也沒有編輯器開著）。新增 `upgrade_panel.tscn`、`upgrade_option.tscn`。
- 又踩到「產生 scene 時腳本 parse 失敗就存出 `script = null`」，這次是子 scene 實例（Levi），`LESSONS.md` 該條記為 ×2。

### 與規格的差異（README 也有記）
- 第 3 波沒有鎧之巨人，奇行種沒有衝刺：這兩項是 M4。第 3 波清除後直接勝利結算，`air_redirect` 選項等 M4。
- 奇行種 HP 60（照規格比例應是 90）。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`、`PASS run`。`test_run.gd` 是新的，涵蓋 README 測試表那一列。`test_play.gd` 改成每個案例先開局、把巨人凍住，並留一個待生成的巨人。
- 匯入與主場景 120 幀冒煙測試沒有錯誤；所有 `.tscn` 的 `script = null` 都是 0。
- 機器人整局（scratchpad `runbot.gd`，`--fixed-fps 60`，種子 11／22／33）：三局都勝利，戰鬥時間 125～134 秒，21 發殺 66 隻，最高連斬 9／9／19，最後都滿血。
- xvfb 截圖：標題、第 1 波（左上 3／5 顆心）、第 1 波清除的升級畫面（解鎖旋轉斬＋三選一）、傷害數字放大圖（白邊、上橘下黃、爆擊上紅下粉）。
- **未驗證**：真人手感與難度（機器人從不站著，所以從沒被打到）、一局長度（規格目標 3～8 分鐘）、手機。

### 下一步
1. 使用者手動試玩 M3。
2. M4：空中轉向（第 3 波後提供）、奇行種預警衝刺、鎧之巨人（正面反彈、背面可斬）、拆出 `launch_input.gd`。
3. M5：Boss。

## 2026-12-07（晚上）：震屏只留給擊殺、楓之谷式傷害數字（未提交）

- 使用者要求：震屏留給比較有感覺的動作；傷害數字照楓之谷的呈現方式與字型。
- 震屏：一般命中、撞樹不再震。擊殺 0.3，第 5／10／20 連斬 0.5／0.65／0.8。
- 傷害數字：新增 `scripts/damage_number.gd`、`scenes/damage_number.tscn`（由 `tools/build_scenes.gd` 產生，其他 scene 沒有重產）。效果：逐字彈出、一高一低交錯、略微重疊、黃頂橘底雙色、深咖啡粗描邊、緩慢上飄後淡出；同一隻巨人 0.45 秒內的連續命中往上疊；傷害 ≥ 30（`main.gd` 的 `is_critical`）是爆擊：粉紅紅色、較大、左邊有爆炸星。
- 字型：楓之谷的數字圖與字型是遊戲素材，不能複製，所以改用相似的免費粗圓體 Lilita One（OFL 1.1）。檔案在 `assets/fonts/LilitaOne-Regular.ttf`，授權檔 `LilitaOne-OFL.txt`。
- 驗證：`run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`。新檢查：數字等於傷害、連續命中往上疊、爆擊判定、一般命中 trauma 為 0、擊殺時 trauma 大於 0。匯入與 120 幀冒煙測試沒有錯誤。xvfb 放大截圖確認堆疊、交錯、雙色、描邊與爆擊星。
- 未驗證：實際手感、在手機上的大小是否好讀。

## 2026-12-07（下午）：使用者回饋——拿掉 HUD、加大畫面、飄字、打擊感、巨人多刀（未提交）

### 使用者要求
1. 拿掉巨人數量之類的 UI，遊戲畫面大一點。
2. 「N 連斬」在斬巨人時從擊殺點跳出來。
3. 砍到巨人要有 game juice，並且跳傷害數字。
4. 不能每隻都一刀砍死。

### 做了什麼
- 戰場改成整個畫面（540×960，牆在畫面外），視窗預設 540×960。HUD 只剩右上角半透明暫停鈕；最高連斬移到暫停選單；瓦斯改成兵長身邊的一圈。重產 `main.tscn`、`hud.tscn`，新增 `float_text.tscn`。12 隻巨人、5 棵樹重新排版。
- 巨人 HP 30，基礎傷害 20（15～37 依速度）。一般要兩刀；樹或擊殺加速過的刀可以一刀斬。受傷顯示血條（有殘血拖尾）。
- 每一刀：傷害數字飄字（強擊放大、變黃）、巨人閃白／擠壓／往刀的方向震開（只是畫面）、像素火花與星芒（kit `pixel_vfx.gd`）、命中停頓 0.03 秒、小震屏（kit `camera_shake.gd`）、合成音效。擊殺：刀光、蒸氣、衝擊環、0.07 秒停頓、較大震屏、斬擊音、巨人縮小淡出，連斬 ≥ 2 時在擊殺點跳「N 連斬！」，5／10／20 換色。撞樹與撞牆也有火花和音效。
- 修正 godot-kit 的 `camera_shake.gd`：兩個有 setter 的屬性宣告少了結尾冒號，在 Godot 4.7 parse error。已同步到本專案；erwin-run、survivor-series 的副本沒有同步。LESSONS 加 1 條。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`。新增的檢查：一刀不會斬殺、HP 扣量等於飄字、連斬字在每次連殺都跳出。
- 匯入與主場景 120 幀冒煙測試，沒有錯誤。
- `run_tests.sh godot-kit proto_kit` → 3 項 FAIL，都在 music 播放器測試（play／looping／fade），不是 camera shake。沒有查是不是本來就失敗。
- xvfb 截圖：全螢幕戰場、傷害數字「26」、血條、瓦斯圈都正常。
- 機器人量測（scratchpad 的 `bot.gd`，`--fixed-fps 60`，種子 7，30 發隨機方向 70～100% 力道，每發都從全新的 12 隻開始）：HP 30 → 每發殺 0.93、命中 3.7、飛 5.8 秒；HP 40 → 殺 0.30、命中 5.0。規格目標早期每發殺 2～3，但實際遊玩時巨人保留之前的傷害，連續幾發後會比這個高。
- **未驗證**：手感（停頓、震屏的強度）、音效好不好聽、手機。

## 2026-12-07（上午）：M1＋M2 完成（未提交）

- 專案：`prototypes/levi-strongest`，分支 `master`。全部檔案尚未提交，使用者沒有要求 commit。
- 規格：`docs/LEVI_FAN_GAME_SPEC.md` v0.1.0。

### 使用者確認的決定
- 範圍：做到 M2 再停，等手動驗收。
- 「一開始不可以轉」：旋轉斬和空中轉向都鎖住（規格 §1.2 的保守解讀）。
- 美術：使用者原本選了沿用 erwin-run 的角色圖，但那批是動畫角色的同人圖，而規格 §0.5 要求原創佔位，所以改成程式畫的原創圖形。

### 已完成
- **M1**：固定 2D 競技場（540×760 戰場，上下各 100 px HUD），4 面牆＋4 棵樹，拖曳發射（死區 10、最大 150、速度 420～1050），瞄準時戰鬥時間 ×0.08，指數減速，撞牆反彈（0.92），落地 0.12 秒後可再瞄準，暫停，重來。滑鼠與觸控都可以，不會被模擬滑鼠重複觸發。開局能力 `spin_slash`／`chain_pursuit`／`air_redirect` 全部關閉。
- **M2**：12 隻靜止的巨人（HP 1）。斬擊沿路徑掃掠，命中照路徑順序，同分時比 id。穿刺不停下，碰到實體就停止往後查。樹會反彈加速（1.08，有冷卻，速度上限 1400）並回瓦斯。瓦斯每發重填。連斬與最高連斬；擊殺回瓦斯、加速 ×1.05。軌跡預覽最多畫兩次反彈，和實際飛行共用碰撞與公式。回饋有 hit-stop（真實時間、多殺合併、有冷卻）、刀光、蒸氣粒子、連斬字跳動、飛行殘影。
- F1 開發面板：可調發射速度、減速、反彈、瓦斯消耗與瞄準倍率；可讀狀態、速度和飛行秒數。

### 驗證（本次實跑）
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest` → `PASS play`、`PASS rules`。
- `godot --headless --path . --editor --quit` 匯入沒有錯誤。`--quit-after 120` 跑主場景沒有錯誤或警告。
- 在 xvfb 虛擬螢幕截了瞄準與飛行兩張圖，在 scratchpad，沒有放進 repo。看得到箭頭、虛線預覽穿過巨人並在樹上反彈；擊殺後出現刀光蒸氣和「1 連斬」。
- **未驗證**：實際手感與試玩指標（§12）、手機觸控（沒有真機）、編輯器裡改 HUD 後執行是否保留、效能。

### 下一步
1. 使用者手動試玩 M2：`godot --path prototypes/levi-strongest`，回報手感（力道、減速、瞄準變慢的感覺、預覽是否可信）。
2. 驗收後開始 M3：巨人移動與預警攻擊、玩家 HP、3 波＋升級、第 1 波後解鎖旋轉斬、第 2 波後解鎖追擊、RunDirector／WaveDirector。
