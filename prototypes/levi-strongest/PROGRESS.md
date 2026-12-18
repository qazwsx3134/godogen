# levi-strongest 進度

## 2026-12-18｜master｜左手斬擊關鍵幀平滑連接（未提交）

- 已完成。頭尾都有關鍵幀的斬擊改在整個姿勢之間走平滑曲線（`scripts/flight_arms.gd` 的 `_key_poses`、`flight_keys.gd` 的 `is_posed`），關鍵幀上的姿勢不變，雙腿沿用原步伐。左肘最大轉速由每 10 毫秒 48 度降到 4 度。編輯器在這種斬擊中加幀、刪幀都以全身姿勢為單位（`scripts/pose_editor.gd`）。
- 使用者本機的 `flight_poses_v1.json` 已整理：0.184 秒的重複幀併入 0.201 秒，三幀補齊上半身關節。原檔備份在 `~/.claude/backups/2026-12-18-flight_poses_v1.json.bak`。專案預設 `data/flight_poses_v1.json` 沒有左手斬擊，尚未同步。
- L2：`tests/test_pose_editor.gd`（新增關鍵幀不變、無抽動、加刪幀與復原）、`tests/test_model_preview.gd`、`test_run.gd` 的 `_test_levi_h3d` 與 `_test_view_3d` 通過。Xvfb 檢視正面與斜面 10 個時間點。桌機每幀約 0.25 毫秒，未測手機。未提交，保留其他修改。

## 2026-12-17｜master｜依試聽意見改音效（未提交）

- 已改 5 個：`catch_body` 疊上降低音高的金屬聲，`jet` 降 6 dB，`turn` 與 `launch` 同一聲瓦斯，`reel` 改用第 14 段的釣魚捲線聲，`hook_fire` 尾端疊上繃繩聲（都在 `tools/cut_sfx.py`）。
- 未完成 2 個，等使用者生成 `docs/sfx-prompts.md` 第 15 段（重寫）與第 16 段：`slash` 砍肉噴濺、`pursuit` 快速拔刀。目前仍是舊音檔。
- L2：`godot --headless --import` 無錯誤，`test_run.gd` 的音效、掉落、Boss、敵人攻擊子集通過。未實聽。未提交，保留其他修改。

## 2026-12-17｜master｜預覽頁加入音效庫（未提交）

- 已完成。`scenes/model_preview.tscn` 按 M 或右下「音效庫」，右欄換成 49 個遊戲音效的分組清單，點一下播放，左欄動作清單照常可用。面板是 `scenes/sfx_library.tscn`＋`scripts/sfx_library.gd`，直接用遊戲的 `scripts/sfx.gd` 播放。動作本身不會自動配音。
- L2：`godot --headless --import` 無錯誤；`godot --headless --fixed-fps 60 -s` 執行 `tests/test_model_preview.gd`（新增音效庫檢查：每個事件都有名稱、各播一次、關閉時停掉噴氣循環）與 `tests/test_pose_editor.gd`，通過。Xvfb 以滑鼠與鍵盤事件實際操作並檢視畫面。未在 Windows 實聽。未提交，保留其他修改。

## 2026-12-17｜master｜戰鬥音效換成 Flow 影片音檔（未提交）

- 已完成接入，待實玩試聽。49 個事件中 41 個改用 Google Flow 影片裁出的音檔（`assets/sfx/*.ogg`），裁切點、濾波與目標音量在 `tools/cut_sfx.py`，`jet` 做成 2 秒無縫循環。影片在 `assets/video_vfx/`，加了 `.gdignore` 不匯入不打包。其餘 8 個有音高的提示音（`combo`、`relay`、`gear`、`collected`、`clear`、`unlock`、`revive`、`defeat`）刻意留合成音。
- `slash`、`spin`、`swipe`、`warn`、`boss_phase` 取自重做的第 12、13 段。`slash` 原音很小（放大 28 dB），`spin` 是頻帶很窄的繩子呼呼聲，這兩個優先試聽。
- L2：`godot --headless --import` 無錯誤；載入 `scripts/sfx.gd` 確認 41 個來自檔案、8 個合成；`godot --headless --fixed-fps 60 -s <暫存腳本>` 只跑 `tests/test_run.gd` 的 `_test_combat_audio`、`_test_drops`、`_test_boss`、`_test_enemy_attack`，通過。音量只用數值對齊，未實聽，未跑其他測試。下一步：實玩試聽，不合的改裁切點或重做。未提交，保留其他修改。

## 2026-12-16｜master｜起飛與四姿勢擺盪（未提交）

- 已完成。Windows 使用者姿勢原檔經 cmp 確認與專案預設 data/flight_poses_v1.json 相同。本機儲存優先。flight_keys 依起飛兩幀平滑取樣並維持尾幀，levi_h3d 與 view3d 接起飛和換索事件，flight_arms 混合骨架與擺盪，model_preview 單拍暫停可調整。
- L2 通過。HOME=/tmp godot --headless --fixed-fps 60 -s 分別執行 tests/test_pose_editor.gd、tests/test_model_preview.gd、/tmp/check_levi_jump.gd（test_run 的 _test_view_3d 和 _test_levi_h3d）。Xvfb 取樣預覽 docs/previews/gust/flight-poses.mp4 為本機忽略檔。尚未在 Windows 實玩，下一步確認追尾視角擺幅。無延期，未提交。

## 2026-12-16｜master｜飛行姿勢關鍵幀編輯（未提交）

- 完成。預覽按 E 編輯，Ctrl+S 儲存至 user://flight_poses_v1.json。scenes/pose_editor.tscn、scripts/pose_editor.gd、flight_keys.gd、flight_arms.gd、levi_h3d.gd 共用時間點與局部偏移。README 有操作與還原方法。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_pose_editor.gd、tests/test_model_preview.gd 和 /tmp/check_levi_jump.gd（3D 飛行子集）。驗證關節插值、復原重做、獨立檔案覆寫、重載至角色實測 20°。godot --headless --import 無錯誤。Xvfb 檢視 docs/previews/gust/pose-editor.png。尚未於 Windows 手動驗收，下一步用實際角色調整。資料僅存本機，未延期或提交，保留其他修改。

## 2026-12-16｜master｜空中姿勢角度（未提交）

- scripts/flight_arms.gd 以腰部為軸後調 10°，離地後漸入。L2 使用 godot --headless -s /tmp/levi_pitch.gd 比對四拍髖到頭部角度，各減少 10°。godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 和 /tmp/check_levi_jump.gd 通過。前次四拍截圖為原角度，尚未重拍。未延期或提交，保留其他未提交修改。

## 2026-12-16｜master｜四段空中疾跑（未提交）

- 完成。scripts/levi_h3d.gd、flight_arms.gd、view3d.gd 以發射、接索與追擊切換左右提膝、擺臂與蹬伸，保留斬擊和蹬牆優先權。model_preview.gd 可單獨查看四個姿勢及完整過渡。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 及同命令搭配 /tmp/check_levi_jump.gd（tests/test_run.gd 的 _test_view_3d 與 _test_levi_h3d）。首次發射使用拖曳，接索和追擊以信號驗證。Xvfb 渲染 8 張姿勢，合併於 docs/previews/gust/air-stride-four.jpg。未跑完整關卡，下一步實玩確認密集接索節奏。未延期，保留其他未提交變更，未推送。

## 2026-12-16｜master｜空中疾跑與全身斬擊（未提交）

- 完成 scripts/flight_arms.gd、levi_h3d.gd 與 model_preview.gd 的飛行循環、雙側骨盆轉向、腳步和揮刀銜接。未更改飛行物理與傷害。預覽見 docs/previews/gust/air-run.jpg。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 和相同命令搭配 /tmp/check_levi_jump.gd（test_run.gd 的 _test_view_3d 與 _test_levi_h3d）。測試同步現有 GAS 16% 文字後重跑通過。Xvfb 已檢查側面與背面 12 個姿勢。未跑完整關卡，下一步實玩確認高速連擊時的步幅。未延期，保留其他未提交變更，未推送。

## 2026-12-15｜master｜巨人外觀、身高與行動（未提交）

- 完成。wave_director.gd 為每三隻野外巨人分別抽外觀和身高，titan.gd 加入交替側切衝刺，view3d.gd 與 combat_feedback.gd 依個體高度定位。硬質化使用 shaders/ice_shell.gdshader。預覽選巨人後按 1–3 切換外觀。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 及 tests/test_run.gd，含九種組合、身高、奇行種移動。godot --headless --import 無錯誤。Xvfb 渲染見 docs/previews/gust/giant-variants.jpg。下一步實玩確認追擊節奏，未驗證手機效能。未延期，保留先前未提交修改，未推送。

## 2026-12-15｜master｜起飛蹬地與左右手斬擊（未提交）

- scripts/levi_h3d.gd、flight_arms.gd、model_preview.gd 完成沉髖、伸腿、收腿及左右手分離。實戰預設右手先攻，逐次命中換手。預覽可分開播放，參見 docs/previews/gust/takeoff-slashes.jpg。
- L2 使用 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 通過。廣泛的 tests/test_run.gd 於 130 秒逾時且沒有錯誤輸出，改用相同命令加 -s /tmp/check_levi_jump.gd 單獨執行其 _test_view_3d 與 _test_levi_h3d，3D FLIGHT PASSED。Xvfb 檢查 12 個姿勢。未驗證全部關卡，下一步實玩確認連續換手節奏。無新增延期，保留未提交工作，未推送。

## 2026-12-15｜master｜巨人步態、直接前倒與空中動作（未提交）

- 完成。scripts/mini_actor.gd 按種類選 UAL1 步行與 UAL2 奇行步態。tools/bake_forward_fall.gd 從 UAL1 Idle 烘焙兩套前倒，一般巨人膝角固定、手在身側。scripts/view3d.gd 讓死亡模型離開尋敵後仍保留至落地。scripts/levi_h3d.gd 與 flight_arms.gd 調整飛行前傾、手臂下擺和斬擊左手。
- L2 在專案目錄各執行 godot --headless --fixed-fps 60 -s tests/test_{run,play,model_preview}.gd，皆通過。Xvfb 檢視正側背動作，截圖 docs/previews/gust/pose-review.jpg 為最後固定膝角前的版本。固定膝角後重烘焙並重跑 model_preview，驗證手的位置、膝角、落地方向及空中姿態。
- 未逐台裝置測試。下一步由玩家確認實戰斬擊手感。無新增延期。保留先前未提交修改，未提交或推送。

## 2026-12-15｜master｜橫向模型預覽（未提交）

- scenes/model_preview.tscn 與 scripts/model_preview.gd 依桌面調整橫向視窗，直式限制下另開原生視窗。Tab 收合兩側面板，初始滑翔取景包含裝備。遊戲維持直式。
- L2 通過 godot --headless --import 和 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd。Xvfb 實測 1920×1080 與模擬 540×960 限制，確認七模型載入，更新本機截圖。Windows 編輯器嵌入模式待實機確認，無延期或提交。

## 2026-12-15｜master｜自動過關、勾索與模型預覽（未提交）

- 完成。清關收取掉落並完成選擇後 0.45 秒自動轉場，暫停凍結倒數。scripts/main.gd、player_controller.gd、combat_rules.gd、combat_config.gd 負責轉場與前方選敵。直線優先，偏移輔助與追擊分開調整。
- scenes/model_preview.tscn 按 F6 可查看七個戰鬥模型與動作，scripts/model_preview.gd 使用 proto_kit。缺本機素材時使用替代模型。文件見 README 和 docs/chapter-flow.md。
- 本次 L2 在專案目錄執行 godot --headless --fixed-fps 60 -s tests/test_{rules,play,run,model_preview}.gd（各別執行）皆通過。godot --headless --import 重跑無錯誤。Xvfb 實際檢視里維及奇行種，截圖 docs/previews/gust/model-preview.png 僅在本機。
- 無新增延期。下一步由玩家實機確認森林密集反彈時的輔助角度，尚未逐一目視全部招式。工作區包含先前未提交變更，未提交或推送。

## 2026-12-15｜master｜七個角色、斗篷與三種攻擊（未提交）

- 新角色來源、對應關係和手動烘焙流程見 README。七個 GLB、烘焙後網格及預覽依本機角色慣例留在 Git 之外。重建入口為 `tools/bake_gust.gd`。保留原 Mixamo 動作，斗篷四通道與 UAL1、UAL2 招式已接入。滿蓄力發射速度降到 960 px/s。
- `titan.gd` 共用預警與傷害多邊形。`main.gd` 排除牆後目標。`view3d.gd`、`mini_actor.gd` 對齊招式接觸幀。`levi_h3d.gd` 獨立播放 Cape_Gust。
- Godot 4.7 L2 執行 `godot --headless --fixed-fps 60 -s tests/test_run.gd` 及同參數的 test_play、test_rules 全通過。Xvfb 相容模式檢查七個模型及第 2 章連斬，截圖在 docs/previews/gust。匯入時沙箱禁止編輯器開 TCP 監聽，七個模型已成功匯入。未測手機、Web 匯出或真人手感。後續留意深蹲時腿部蒙皮、奇行種肩部。未 commit、未 push。

## 2026-12-14｜master｜防卡彈、建築整塊碰撞（未提交）

使用者要求：反彈物和牆太近或死巷會一直彈；建築底下空的也要能反彈，不能穿過去。

- **建築碰撞**：Bumper 支援矩形（`bumper.gd` 的 `clearance`／`push_out`，`wave_director.gd` 出怪避讓與推開改用它）。新增 `tools/maria_collision.gd`：量每棟 House_2／Inn 模型的 AABB，寫進 Anchor 的 `size_px`（`main.gd` 建 `RectangleShape2D`）。外排房屋的矩形延伸到城牆、沿 z 接成一整條，房屋後的 31 px 窄縫與房屋間死巷都封掉；行道樹從 x ±8 移到 ±4.14（場景單位），讓樹到內排房屋 ≥ 80 px。
- **路線**：原本 STREETS 第 2、3 條路線的開場射線是擦過內排旅館／房屋角落才成立（就是「穿過建築」），改成先沿大道進南邊橫街：(445,1570)/(350,1380) 與 (635,1570)/(730,1380)。
- **巨木之森**：`TRUNK_MARGIN` 4.5→6.5，樹幹到邊界 ≥ 80 px；重跑 `forest_layout.gd` 變成 22 棵樹幹、54 棵外圍樹、18 顆岩石。
- **執行時保險**：`player_controller.gd` 的 `_trapped()`：1 秒內 6 次撞擊都在 60 px 內就 `_settle(&"trapped")`（`combat_config.gd` 的 `trap_bounces`／`trap_window`／`trap_radius`）。

驗證（L2）：`test_rules`、`test_play`、`test_run` 都 PASSED。新增：`test_play` 的 `_test_pinball_guard`（兩棵樹隔 40 px 橫射，有保險時以 trapped 結束、關掉保險 90 tick 後仍在彈）；`test_run` 檢查兩章所有固體與四面牆兩兩間距「貼合或 ≥ 80 px」、每棟房屋模型佔地都在碰撞矩形內。反向檢查：換回 HEAD 的 `maria.tscn`，兩條新測試都失敗（房屋與牆 31 px、15 px；內排房屋佔地未被覆蓋）。xvfb 俯視截圖看過兩章（未存進 repo）。沒有真人手感測試：保險觸發時兵長會直接停在原地，門檻可能要調。

## 2026-12-14｜master｜巨木之森 Poisson 排樹、外圍樹環、掉落改抽袋（未提交）

使用者要求：場景物件合理排列，用 Poisson disk 排樹，場地最外圍用樹圍起來；loot／抽獎不要擲骰，改用 bag，一種掉落一個袋子。

- **排樹**：新增 `tools/forest_layout.gd`（Bridson Poisson disk，固定 `SEED`），重寫 `scenes/giant_forest.tscn` 的 Anchor／Tree_／rocks 節點。場內 21 個互動樹幹（原 24 個手排；之後防卡彈改邊距變 22 個），彼此至少 26 m，避開 `chapters.gd` FOREST 巨人站位、出生點、閘門、Boss 位置、三條路線的開場射線與第 1 關改線路徑。場外四邊 1.5～13 單位（3～26 m）的帶狀區用 Poisson 排 50 棵樹＋18 顆岩石（原本只有東西兩排加北邊一排，南邊空的）。`main.gd` 改成照場景 Anchor 數建碰撞點，`chapters.gd` 拿掉 `bumpers` 欄位。
- **抽袋**：新增 `scripts/loot_bag.gd`。`main.gd` 的瓦斯／刀刃／裝備掉落各依巨人種類一個袋子（機率換成最小、誤差 ≤2% 的整數張數，例如 30%＝3/10、4%＝1/25）；`armory.gd` 的裝備品項袋（每種輪一次）與稀有度袋（200 張：150/40/9/1）。Boss 獎勵也走同一組袋子。袋子每局重開，沒存檔。

驗證（L2）：`godot --headless --fixed-fps 60 -s tests/test_rules.gd`、`test_play.gd`、`test_run.gd` 都 PASSED。新增測試：稀有度袋 400 抽正好 300/80/18/2、品項袋前 N 抽不重複、五種機率的袋子每輪中獎數正好等於張數；巨木之森樹幹間距 ≥26 m、沿場地四邊每點 26 m 內都有外圍樹或岩石。xvfb 截了越肩與俯視（未存進 repo）：四邊有樹環繞，場內樹幹分散不成排。沒測手機效能（外圍模型 60→68 個）。

已知限制：稀有度袋 200 張跨很多局，每局重開等於 UR 長期仍只是 0.5% 期望值，若要跨局保證要把袋子存檔。重跑 `forest_layout.gd` 會蓋掉手動改過的 Anchor／Tree_／Rock_。

## 2026-12-14｜master｜擊殺與後頸爆擊改線（未提交）

每次擊殺或後頸爆擊開啟 0.45 秒戰鬥時間的免費改線，連斬中成功改線加 0.8 秒。Clock 在命中停頓後進入 0.55 秒慢動作，從 20% 逐漸回速。3D 動作跟隨戰鬥時鐘，後頸附交叉刀光。錯過仍會繼續飛行。單趟擊殺與連斬分開計算。見 [實作計畫](docs/plans/2026-12-14-relay.md) 與 [越肩視野](docs/previews/relay.png)。

Godot 4.7 L2 在專案內用 `godot --headless --fixed-fps 60 -s tests/test_play.gd` 和相同參數的 `tests/test_run.gd`、`tests/test_rules.gd` 均通過。含拖曳事件、無輸入對照、後頸致命與非致命、逾時保留天賦、動畫速率及暫停計時。尚待真人確認第三目標辨識度與改線時機，未測手機效能，未 push。

## 2026-12-11（之九）：Boss 殺不死、勾索先射出（未提交）

分支 master。

### 使用者要求
1. 最後一關 Boss 殺不死。
2. 飛行和反彈像直接往前噴射；原作有腰間噴氣系統和勾索，希望發射和反彈時先往正前方射出勾索。
3. 地圖大一點、參考原作地形（使用者之後提供），反彈點多一點，地形會被破壞。**等使用者提供參考，這次沒做。**

### 做了什麼
- **Boss 殺不死**：弱點被砍死後 0.28 秒會自己 `queue_free()`，`boss.gd` 的 `part_killed` 卻還對三個弱點讀 `p.dead`，讀到已釋放的就出錯，第二階段（後頸）永遠不會開始。改成已釋放也算破掉。原本的測試把三個弱點在同一幀砍完，所以沒抓到；測試改成每砍一個等 30 個 tick。
- **勾索**（`player_controller.gd`、`combat_config.gd` 新增 Grapple 組）：
  - 發射、反彈、空中轉向時先呼叫 `_fire_hook()`：用兵長的身體形狀沿速度方向 `test_move`，錨點＝會撞到的第一個實體上的接觸點，發出 `hook_fired`。最先用細射線，結果擦過樹幹時射線穿過、身體卻撞上，錨點和撞擊點對不上，所以改成身體掃掠。
  - 勾索飛出的 `hook_fire_time`（0.08 秒）內只用 `hook_creep`（30%）的速度移動，之後全速；`predict()` 用同樣規則，預覽與實際飛行一致。
  - 撞到東西、飛過錨點、停下、追擊勾到巨人時放開（`anchored`）。
- **畫面**（`combat_feedback.gd`、`view3d.gd`、`view3d.tscn`）：
  - 追擊用的單條鋼索改成兩條（相隔 1 m），也畫勾索；伸出長度跟 `hook_wait` 同步，3D 裡勾在 5 m 高。錨點在鏡頭後方時隱藏。
  - `main.tscn` 的 `Feedback` 設 `process_priority = 1`：原本它比 `View3D` 先跑，用的是還沒更新的鏡頭，發射那一幀鋼索起點沒接在兵長身上。
  - 新增 `GasJet`（`CPUParticles3D`，24 顆、柔邊圓形淡白煙）：捲索時從兵長腰後噴，勾索飛出時與俯視時不噴。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run。
- 新增 `test_play.gd` 的 `_test_grapple_hook`：發射先射勾索、飛出時慢行、勾到後全速、兩條鋼索連到錨點、每個錨點都在兵長下一次撞擊點 11 px 內、落地放開。
- 反向檢查：
  - Boss 修正前，新的 Boss 測試失敗（`Array.all` 讀到已釋放的弱點，後頸沒出現）。
  - 把 `hook_fire_time` 設成 0，「勾索飛出時慢行」那條失敗；已還原。
- 因為多了勾索的前置時間，三個舊測試改了等待：同一 tick 三殺那條先把 `hook_wait` 歸零；撞牆裂痕等 26 tick（原 20）；從背後砍硬質化等 30 tick（原 25）。
- xvfb 第三人稱截圖：兩條鋼索從腰間射到前方樹幹、白煙在腰後；兩次反彈的錨點都落在撞擊點上。
- 沒有在手機上量幀率，網頁版沒有重新匯出。

### 已知限制
- 第 3 項（大地圖、原作地形、可破壞地形）等使用者提供參考圖。
- 每次反彈多約 0.06 秒的前置，連續彈射的節奏會比之前頓一點；可在 `combat_config.tres` 調 `hook_creep`／`hook_fire_time`（F1 面板沒有這兩項）。
- 勾索方向斜貼著牆時，錨點可能就在兵長身邊，繩子幾乎看不到。

### 重要檔案
- `scripts/boss.gd`（Boss 修正）。
- `scripts/player_controller.gd`（`_fire_hook`、`_pace`、`anchor`／`anchored`／`hook_wait`、`hook_fired`）、`scripts/combat_config.gd`（Grapple 組）。
- `scripts/combat_feedback.gd`（`_update_cables`、`ANCHOR_LIFT`）、`scripts/view3d.gd`（`gas_jet`）、`scenes/view3d.tscn`（`GasJet`）、`scenes/main.tscn`（`Feedback` 的 `process_priority`）。
- `tests/test_play.gd`（`_test_grapple_hook`）、`tests/test_run.gd`（`_test_boss`）。

### 目前還沒做的（彙整之一～之九，只列仍未解決的）

等使用者提供或決定：
- **大地圖＋原作地形＋可破壞地形**（之九第 3 項）：等使用者給原作地形參考。到時要一起確認：哪些東西會壞（例如樹撞幾次斷、屋頂或房子撞了塌）；城鎮地形（例如托洛斯特區屋頂）可以用 Medieval Village MegaKit 的房子當反彈點，貼圖要先從 2–4K 壓到 512–1024。
- **大廳（主畫面）介面重新設計**（使用者 2026-12-09 延後）；主畫面的商店、設定頁仍是「尚未開放」，越肩／俯視只能在戰鬥中切換。
- 還沒確認的舊預設：平砍穿刺每隻減速 12%（`pierce_speed_loss`）。
- 鏡頭手感（命中時偏向巨人、反彈時轉向速度、震屏強度）、勾索的慢行時間：都只看過截圖，要使用者實際玩過再調。

還沒做的功能與美術：
- 兵長仍在離地 1～2 m 飛，砍的是巨人的腳；要有「飛到後頸」的感覺，需要另外做飛行高度的畫面表現。
- 兵長缺待機呼吸、斬擊、迴旋、受傷的動作（迴旋暫用滑翔姿勢加身體旋轉）。可以把 UAL 的劍連段、翻滾、擊退重定向給兵長，但要先替 Mixamo 與 UAL 兩副骨架設 BoneMap。
- 撞牆時的 Wall Pin 動作會讓兵長升到約 2 m，看起來像踩上牆頂再踢出去。
- 巨人擋在鏡頭前不會淡出（只處理了樹）。
- 巨人走路的腳步沒對齊實際移動速度（動作固定 1 倍速），可能滑步。
- 巨木 Y 軸拉伸約 2 倍，樹冠偏瘦長。
- 裝備不會改變 3D 戰場上的兵長外觀；金幣、寶石、商店、惡魔都還沒做。

還沒驗證：
- **手機實機幀率**：巨人 13.7k 三角形 × 約 10 隻加影子、Hunyuan 兵長 9 萬頂點，都沒在手機上量過。太重時的備案：先關巨人影子，再換低面數人體。
- **網頁版**：`build/levi-strongest-web.zip`（12-11 03:14）早於之二以後的所有修改；霧與 adjustment 在網頁 Compatibility 下的效果沒驗。

之前列過、已經解決的：城牆像鐵皮條紋（之五 → 之七石牆 shader）、Kenney 巨人與樹太玩具感（之七 → 之八 Quaternius）、俯視時樹冠蓋住巨人（之六 → 之八俯視隱藏樹冠）、Hunyuan 兵長只有 1.6 cm（之三 → 之四 `levi_h3d.gd` 縮放到 1.7 m）。

### 下一步
1. 使用者提供原作地形參考 → 規劃大地圖、反彈點與可破壞地形。
2. 使用者試玩勾索與 Boss，回報手感，再調 `hook_fire_time`／`hook_creep` 與鏡頭。
3. 要上手機前：重新匯出網頁版，在手機上量幀率。

### 工作區狀態
- 之一～之九全部**未提交**，沒有 commit／push 授權。
- 不進 git 的檔案：`assets/models/levi_h3d/`（兵長長相，repo 公開，已 gitignore）。
- 截圖與暫存腳本在 session scratchpad（`/tmp/claude-1000/s/844038543745/scratchpad/tp/`），不屬於專案。

## 2026-12-11（之八）：接入 Quaternius 素材（巨人人體＋動作、巨木），顧手機效能（未提交）

分支 master。

### 使用者要求
使用者下載了四包素材到 `D:\repo\godot\model-assets`（Stylized Tree Pack、Universal Animation Library 1／2、Medieval Village MegaKit），提醒遊戲要在手機上玩，效能要顧。

### 做了什麼
- **巨人換成 UAL2 人體模型**：
  - `assets/models/ual/UAL2_Standard.glb`＋License（CC0）。匯入腳本 `tools/ual_titans_import.gd` 只留 4 段動作並改名（walk／idle／attack-melee-right／die），匯入結果從 1.1 MB 降到 389 KB。
  - `mini_actor.gd`：新增 `model_height`（取代原本固定的 0.78），`LOOPS` 只套用模型有的動作，拿掉之七加的 `palette`。
  - 四個巨人場景改成 UAL 模型、`model_height` 1.83、`tint` 當膚色。`titan_palette.png`（之七產生、未提交）已刪。
- **巨木換成 Quaternius `Tree_1`、`Tree_5`**：
  - `assets/models/trees/`：兩個 FBX、`Tree_Bark.jpg`、`Tree_Leaves.png`、`bark.tres`、`tree_leaves.tres`、License；材質在 `.import` 的 `_subresources` 指定。
  - 先試了 `Pine_1`／`Pine_5`：枝葉從地面長起、寬度是樹幹的 12 倍，放大後蓋住整個場地，已移除。
  - `view3d.gd` 的 `TREES`／`TRUNK_RADIUS`／`TREE_MODEL_HEIGHT` 跟著更新；樹不再乘 `nature_tint`（有貼圖）。
- **俯視隱藏樹冠**：葉片 surface 換成新的 `shaders/discard.tres`，並拿掉樹的受擊閃白（否則撞樹時會畫出一團白色樹冠）。俯視不再淡出樹。
- **沒接的**：
  - UAL1：巨人用 UAL2 就夠。
  - Medieval Village：現在的關卡是牆外草原；貼圖 2–4K，之後做城區關卡時要先壓尺寸。
  - 用 UAL 動作重定向給兵長（劍連段、翻滾、擊退）：要替 Mixamo 與 UAL 兩副骨架設 BoneMap，留到需要時再做。
- 索引與文件：
  - `model-assets/README.md` 新增「3D 模型與動作（Quaternius）」一節，記下四包的三角形數、貼圖尺寸與手機注意事項。
  - `prototypes/LESSONS.md` 新增 3 條：匯入腳本出錯後 `--import` 不會重跑、裁掉動作庫、逐 surface 隱藏。
  - README 新增「手機效能」一段。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run。
- 新增的檢查：俯視時樹冠和受擊閃白會拿掉、切回越肩會還原；巨人只帶 4 段 UAL 動作。
- xvfb 截圖：
  - 越肩：膚色人形巨人、高大樹幹，樹冠在畫面上方。
  - 俯視：看得到枝幹與底下的巨人。
- 沒有在手機上量幀率，也沒有重新匯出網頁版。

### 已知限制
- 每隻巨人 13.7k 三角形、65 骨。10 隻加上影子，對低階手機可能偏重；要到手機上量過才知道。
- 巨人走路的腳步沒有對齊實際移動速度（動作固定 1 倍速）。
- 樹的 Y 軸拉伸約 2 倍（高 80 m，樹幹寬度要對齊碰撞），樹冠看起來比較瘦長。

## 2026-12-11（之七）：俯視看得到城牆與兵長、畫面去卡通化（未提交）

分支 master。

### 使用者要求
1. 俯視時看不到城牆。
2. 俯視時把兵長放大，不照比例也沒關係，至少要看得到。
3. 場景太卡通。

### 做了什麼
- **俯視**：
  - 正交鏡頭改成透視鏡頭，從 250 m 高往正下方看，視野比場地多 25%（`top_margin`），四周露出城牆內側的牆面。
  - 兵長俯視時畫成 5 倍大（`top_levi_scale`），白圈改成 22 px，畫在他身體外面，面向短線畫在圈外。
  - 俯視時關掉遠景霧。
  - 試過斜 65° 的俯視：南牆和 80 m 巨木擋住大片場地，所以改回正上方。
- **畫面風格**：
  - 城牆換成 `shaders/stone_wall.gdshader` 的石塊（新檔），由 `view3d.gd` 的 `wall_material` 套用；拿掉 8 面被拉長的紅旗。
  - 天空改成 `ProceduralSkyMaterial`；`Environment` 加遠景霧、飽和度 0.78、對比 1.08。`assets/sky/`（本次 session 才加、未提交的 Kenney skybox）已刪除。
  - `ground.gdshader` 加 value noise 明暗區塊與泥土色塊，草色和場外地面調暗。
  - 樹與 `GroundDeco` 乘上 `nature_tint`。
  - 巨人換膚色調色盤 `assets/models/titan_palette.png`（由 mini-dungeon 的 `colormap.png` 換色產生，CC0），`mini_actor.gd` 新增 `palette` 欄位；奇行種改用 mini-dungeon `character-human`，不再用 mini-shop。
  - 陽光（之六）不變。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run。
- `test_run.gd` 的俯視檢查改成：兵長放大、切回越肩時恢復原尺寸、場地佔滿大半個畫面、拖曳對應手指下的地面。
- xvfb 截圖：
  - 越肩：石牆、霧、膚色巨人。
  - 俯視：四面城牆內側可見，兵長在白圈裡看得到。
  - 截圖用 `user://cap_*.json`，跑完刪掉。

### 已知限制
- Kenney 的低多邊形樹和巨人造型本身仍偏玩具感；要再往寫實走，得換模型（例如用 Hunyuan3D 做巨人，`hunyuan3d-colab/inputs/titan_*` 已有參考圖）。
- 俯視時，兵長被巨木樹冠蓋住的那一下，樹還在淡出途中。
- 網頁版沒有重新匯出；霧和 adjustment 在網頁 Compatibility 下的效果沒驗。

## 2026-12-11（之六）：兩種鏡頭（越肩／俯視）＋拉弓時鏡頭轉向（未提交）

分支 master。

### 使用者要求
1. 玩家可以選兩種視角：從天上往下看，或現在的越肩。
2. 越肩時，拉弓調方向的時候鏡頭不會轉，看不到其他地方。

### 做了什麼
- **俯視**：`view3d.gd` 的 `set_top_down`。
  - 正交鏡頭從正上方看整個場地，北方朝上，螢幕 1 px＝場地 1 px，和 2D 版一樣。
  - 拖曳換算用地面座標（`screen_to_world`），震屏 1:1。
  - 兵長畫白圈加面向短線；巨木樹冠蓋住兵長時淡出。
- **切換**：
  - `hud.tscn` 的 `ViewButton` 在暫停鈕左邊，顯示目前的鏡頭（「越肩」／「俯視」）；`hud.gd` 新增 `view_pressed` 與 `set_view_mode`。
  - `main.gd` 的 `_toggle_view`：先取消正在拉的瞄準，再切換鏡頭並存檔。
  - `profile.gd` 新增 `view` 欄位（`"third"`／`"top"`，其他值都當 third），下一局沿用。
  - 2D 斜視角畫面隱藏這顆按鈕。
- **拉弓時鏡頭轉向**：拉超過 30 px 後，鏡頭以 `cam_aim_turn` 5/s 轉向瞄準方向。拖曳換算改用按下那一刻的方向（`_drag_fwd`），所以手指不動時瞄準方向不變，鏡頭轉動也不會反過來改變瞄準。
- **南牆**：舊的高空鏡頭從南方看進來，所以南側沒有牆；越肩時往後拉弓會看到場外，補上 `WallSouth1`～`11`。
- **陽光**：50 m 城牆在原本 55° 的陽光下影子長 35 m，把出生點整片蓋黑。改成高度 70°、從東北東照下。
- README 的 3D 畫面一節改寫為兩種鏡頭。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run；改陽光和南牆後再跑一次 `run`，PASS。新增的檢查：
  - 拉弓往左時鏡頭轉向東，拖曳換算維持按下時的方向。
  - 開局是越肩，按鈕切到俯視：正交鏡頭、文字變「俯視」、存檔裡 `view` 是 top、螢幕 1 px＝場地 1 px、拖曳對應手指下的地面。
  - 再按一次回到越肩。
  - 2D 畫面沒有這顆按鈕。
- 反向驗證：把拉弓轉向的分支關掉，`run` 會 FAIL（「charging turns the camera…」），改回後 PASS。
- xvfb 截圖：
  - 越肩：拉弓往左時鏡頭轉向東牆，再往上拉轉到背後的南牆。
  - 俯視：看得到整個場地，兵長有白圈，瞄準時看得到軌跡點。
  - 存檔沿用：第二次擷取直接以俯視開局。
  - 截圖用的存檔都指到 `user://cap_*.json`，跑完刪掉。WSL 這邊本來就沒有遊戲存檔。

### 已知限制
- 俯視時兵長只有幾 px，完全靠白圈辨識；巨木樹冠很大，會蓋住底下的巨人。
- 主畫面的「設定」頁仍是「尚未開放」，鏡頭只能在戰鬥中切換。

## 2026-12-11（之五）：3D 畫面改成進擊的巨人比例（未提交）

分支 master。

### 使用者要求
鏡頭拉遠；場地、樹、城牆、巨人都放大，比例照進擊的巨人。

### 做了什麼
- `look.gd`：
  - `PX_PER_M` 40→8，場地從 13.5×24 m 變成 67.5×120 m。
  - `HEIGHT`：兵長 1.6、一般 7、奇行種 9、硬質化 10、Boss 15、Boss 弱點 6、後頸 12（m）。
  - 依據：Kenney 半獸人模型寬高相同，8 px/m 時一般巨人的 20 px 碰撞圓約等於 7 m 巨人的身體。
- `scenes/actors/*.tscn`：`height` 與 `Model` 縮放照新身高改。`levi_h3d.gd` 的身高改為 1.6 m。
- `view3d.tscn`：
  - `Walls` 縮放 (5, 30.3, 5)，城牆 50 m；`GroundDeco`、`OutsideDeco` ×5。
  - `Ground` 改成 67.5×120 m，草地 `tiles` 改成 (11.25, 20)，每格維持 6 m。
  - 陽光陰影距離 160 m。
- `view3d.gd`：
  - 樹：樹幹粗細等於碰撞圓，高度 `tree_height` 80 m，Y 方向拉長；被撞時只微微變寬，不再壓扁兩成。
  - 鏡頭：越肩後 9 m／高 4 m，追尾後 16 m／高 7 m，前視 14 m、視線高 3 m（新欄位 `cam_look_height`）。
  - 鏡頭位置改成緊跟兵長，只平滑距離、高度與方向：最高約 130 m/s 時，舊的位置平滑讓兵長變成遠處一個點。
  - 其他：震屏用 90 px/m 換算；掉落物模型 1.4→4 倍；命中時看向巨人 3 m 高處。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run。`_test_view_3d` 新增兩項：地面大小＝場地 ÷ `PX_PER_M`、巨人模型高度＝`Look.HEIGHT`；`_test_levi_h3d` 的身高改讀 `Look.HEIGHT`。
- xvfb 截圖（同一支模擬拖曳腳本）：瞄準時兵長在下方中間、巨人與巨木很高；飛行時兵長維持在畫面下方中間，撞巨木樹幹時能看出比例。

### 已知限制
- 城牆是 Kenney 牆塊在 Y 方向拉長 30 倍，看起來像直條紋的鐵皮，旗幟變成長紅條，之後要換成真正的城牆模型或貼圖。
- 兵長仍在離地 1～2 m 飛行，砍的是巨人的腳；要有進擊的巨人「飛到後頸」的感覺，需要另外做飛行高度的畫面表現。
- 震屏強度、鏡頭距離都只看過截圖，沒實際玩過。

## 2026-12-11（之四）：第三人稱鏡頭＋Hunyuan 兵長（未提交）

分支 master。

### 使用者決定
- 鏡頭：瞄準時越肩、飛行時追尾，命中時看一下巨人，停下後回到越肩。
- 判定維持 2D 平面，高度只是畫面表現。
- 角色模型直接換 Hunyuan 兵長。

### 做了什麼
- `scripts/view3d.gd`：
  - `_update_camera`：越肩（後 4 m、高 2.3 m）與追尾（後 6 m、高 3.2 m）兩組距離。飛行方向用指數平滑轉向（`cam_turn` 3/s），速度越快 fov 加越多（最多 +8°），命中後 0.5 秒往巨人偏。
  - 鏡頭不出牆：被牆截掉的距離改成升高 0.4 倍，視線同比例拉回兵長，避免開局時兵長在畫面外。
  - `_fade_trees`：擋在鏡頭和兵長之間的樹淡出，到一半就隱藏。
  - `drag_to_world`：拖曳照鏡頭方向換算；`press_hits` 改成畫面任何地方都能開始瞄準；按住期間鏡頭方向固定。
  - `world_to_screen`：鏡頭背後的點回傳畫面外的位置。後頸紅點改成看「背對鏡頭」。
  - 鏡頭參數都是 `@export`，在「Third-person camera」群組。
- `scripts/levi_h3d.gd`（新）：載入 `assets/models/levi_h3d/` 的三個 FBX，切成 idle／aim／fly／glide／kick／land，拿掉腰部水平位移，縮放到 1.7 m。介面與 `mini_actor.gd` 相同；缺檔時 view3d 用 Kenney 兵長。
- `.gitignore` 排除 `assets/models/levi_h3d/`：既有角色的同人造型，不放進公開 repo。
- `scenes/view3d.tscn`：Kenney Skyboxes 的 `skybox-day`（`assets/sky/`，附授權，匯入時 `size_limit` 2048）。場外草地 60→300 m，避免從低角度看到地面邊緣。鏡頭 fov 40→62。
- `main.gd`：`player.screen_to_world` 接 `drag_to_world`。
- `LESSONS.md` 加兩條：Mixamo FBX 的尺寸、骨名與 root motion；Compatibility 下 `transparency` 只會變淡。
- README：3D 第三人稱畫面一節、操作表、可調欄位、結構、與規格的差異。也修正「2.5D 預設關閉」的過時描述（`view_3d` 在 12-09 已改回 true，見本檔下方該日紀錄）。

### 驗證
- `tools/run_tests.sh prototypes/levi-strongest` → PASS play、PASS rules、PASS run。`test_run` 新增的檢查：
  - `_test_view_3d`：鏡頭在兵長背後上方、兵長在畫面下方中間、離兵長很遠的地方按住也能瞄準、鏡頭朝東時往下拖會往東飛。
  - `_test_levi_h3d`：1.7 m、瞄準蹲到底、發射、撞牆時腳朝牆、滑翔、落地、站起、腰部水平位移為 0；缺檔時印 SKIP。
- 反向驗證：故意把 `kick` 的朝向改反，`test_run` 會 FAIL（「a wall bounce turns his feet to the wall」），改回後 PASS。
- xvfb 實機截圖（`--script` 模擬一次拖曳發射）：越肩時看得到兵長蹲下、地上的軌跡與箭頭；飛行時樹不再擋住；可以看到兵長撞牆往上踢、滑翔與落地蹲姿。
- `python3 -m unittest tests.test_repo_rules`：9 項中 1 項 FAIL（`test_ratchets_do_not_grow`）。被點名的 7 個檔案（`addons/proto_kit/` 的 hd2d_demo、perf_hud、scene_builder、sprite_inspector、vfx_gallery、parallax_layer.gdshaderinc，以及 `scripts/talent_tree.gd`）都和 HEAD 相同，是之前就有的問題，這次沒處理。這次新增的檔案都沒有被點名。

### 已知限制
- 鏡頭在命中瞬間往巨人偏、反彈時的轉向速度，只看過靜態截圖，**手感要使用者實際玩過再調**（欄位都在 `View3D` 的「Third-person camera」）。
- 巨人擋在鏡頭前不會淡出，只處理了樹。
- 撞牆時 Wall Pin 會讓兵長升到約 2 m，看起來像踩上牆頂再踢出去。
- 還缺待機呼吸、斬擊、迴旋、受傷的動作；迴旋暫時用滑翔姿勢加身體旋轉。
- 網頁版沒有重新匯出，`build/` 裡的版本早於這次與 /game-feel 的修改。有 Hunyuan 檔案時 pck 會多約 5.5 MB（網格 2.2 MB、貼圖 2.9 MB、天空 0.46 MB），9 萬頂點在手機上的效能未量測。

## 2026-12-11（之三）：檢查兵長的 Mixamo 動作、加 3D 動作預覽頁（未提交）

分支 master。

### 使用者要求
1. 檢查 `D:\repo\godot\hunyuan3d-colab\levi` 的 Mixamo 綁骨模型與動作，並讓使用者預覽。
2. 想把 levi-strongest 換成第三人稱視角（已有 3D 模型，要看得到動作，會有一連串動作）。
3. 在原型裡做一個 3D 動作預覽模組，不用再看影片。

### 做了什麼
- **檢查動作**（Godot 4.7 匯入後實際播放，對骨頭 pose 取樣）：
  - 三個 FBX 同一副 33 骨的 Mixamo 骨架，Launch 的最後一格和 Wall 的第一格最大只差 0.1°。
  - **模型匯入後只有 1.6 cm**（FBX 單位是 0.01），要在匯入設定改 root scale 100，或在 Blender 匯出前套用縮放。
  - Launch 0～0.7 s 的蓄力與起跳合理；飛行段腳在前、身體後仰、雙手舉過頭，比較像吊繩，不像立體機動。
  - Wall Pin 最後是半空中的蹲姿，離牆 0.3～0.5 m，沒有碰到牆；上攀時腰部側滑 26 cm；停住後腳還往上飄 5 cm。
  - 模型有 9 萬個頂點，手機網頁版偏重。
  - 預覽影片與關鍵格對照圖放在使用者的 `hunyuan3d-colab/levi/preview/`（側、正面斜角、高空三個視角）。
- **動作預覽頁**：godot-kit 新增 `anim_inspector3d`（見 godot-kit PROGRESS 與 README），只把新檔案複製到本專案的 `addons/proto_kit/`。用法寫在 README「看 3D 動作」。
- 第三人稱視角**還沒動**：要先和使用者確認鏡頭與操作的設計。

### 驗證
- godot-kit `proto_kit` 套件：新的 12 項全過；套件裡另有 3 項 `music` 失敗，HEAD 的乾淨副本同樣失敗。
- 本專案用 xvfb 開預覽頁截圖看過。遊戲程式沒改，rules／play／run 沒重跑（沿用 12-11（之二）的 PASS）。

### 下一步
- 第三人稱視角已在（之四）完成。

## 2026-12-11（之二）：手感補強 /game-feel（未提交）

分支 master。使用者下 `/game-feel 這個遊戲`。先盤點每個事件已有的回饋（命中、擊殺、後頸、迴旋、擋刀、撞牆撞樹、撿東西、受傷都已經有多層回饋），只補缺的。

### 做了什麼
- **手機震動**（原本完全沒有）：`combat_feedback.gd` 用 kit 的 `haptics.gd`。三級：發射、空中轉向＝0；擊殺、擋刀＝1；後頸、迴旋、10 連斬以上、被打、Boss 時刻＝2。kit 自帶節流（70 ms、每秒 6 次），較強的不會被較弱的切斷。
- **發射**（原本只有音效）：腳下噴煙＋一圈小塵環＋身體拉長（`pop = -0.8`，0.25 秒 back ease 彈回）。
- **停下**（原本沒有）：一團小煙＋身體壓扁（`pop = 0.6`）。
- **空中轉向**（原本完全沒有回饋）：發射音、反方向藍色噴氣、輕震、拉長 0.6。
- **被打**：多一個擊殺等級的停頓（0.07 秒）。
- **Boss 弱點全破、討伐**（原本只有橫幅／結算音）：`big_moment()`：最長停頓、震屏 0.9、大圓環與蒸氣、重震。
- 拉長／壓扁只做在 2.5D（`view3d.gd` 沿模型的前後軸縮放）。一開始放在垂直軸，截圖發現從高空鏡頭幾乎看不出來，才改成沿飛行方向。

### 驗證
- `prototypes/godot-kit/tools/run_tests.sh prototypes/levi-strongest`：PASS play、PASS rules、PASS run。
- 新測試 `test_play._test_launch_feel`：發射時 pop < -0.5 且輕震、擊殺震得比發射重、停下 pop > 0.3、0.4 秒後回到 0、被打時 `hit_stop_left > 0`。第一版在 READY 才讀 pop（太晚，停下後還有 RECOVERING），改成在 `shot_finished` 當下讀。
- 離屏截圖（xvfb、2.5D、`--fixed-fps 60`）看過發射第 1 幀的拉長與噴煙、停下那幀的壓扁。截圖放 scratchpad，暫用的截圖腳本已刪。

### 觀察（沒改）
- 場上沒有巨人、只有樹時，以 500 力道斜射，彈板一直加速，飛了約 12.5 秒才停（規格寫 2～6 秒，上限 12 秒）。之前機器人整局沒碰到這個問題，但空場撞樹的時候可能飛太久，要試玩確認。
- 手機震動沒有開關（設定頁還是「尚未開放」）；`haptics.enabled`、`shake.shake_scale` 是之後接設定用的。
- 2D／iso 畫面沒有拉長壓扁。

## 2026-12-11：網頁匯出（未提交）

分支 master。使用者要求繼續進度、不被 3D 模型（Hunyuan3D）卡住，所以做與模型無關的 M6 項目：網頁版，讓手感可以在瀏覽器／手機試玩。遊戲程式沒改。

### 做了什麼
- 新增 `export_presets.cfg`（照抄 sugarcane-tanks 的 `Web` preset：nothreads、`all_resources`），排除 `tests/*`、`tools/*`、`art_src/*`（139 MB 原圖）、`docs/*`。
- README「執行與測試」加網頁版指令。

### 驗證
- `prototypes/godot-kit/tools/web/build_web.sh prototypes/levi-strongest`：成功，pck 14.4 MB（貼圖 8.4、字型 3.4、場景 2.1），wasm 39.5 MB，zip 22 MB；IDBFS 補丁已套。
- `web_probe.mjs`（headless Chromium，本機 http.server）：桌面與手機各 0 個問題、0 個失敗請求；點「開始」後兩者都進到第 1 關，2.5D 的 Kenney 模型、城牆、HUD、迴旋鈕都正常顯示；手機是真的觸控點擊。截圖在 scratchpad，沒放進專案。
- 沒跑 rules／play／run：遊戲程式沒改，沿用 2026-12-10 的 PASS。

### 未做／限制
- 軟體 WebGL 量不到真實幀率；手機效能仍未驗證。
- 沒上傳 itch.io（對外發布要使用者同意）。手機要試玩得走 itch.io Draft 頁或 `adb reverse`。
- 字型 `jf-openhuninn` 未子集化（pck 裡 3.4 MB），要更小再跑 `subset_font.py`。

### 下一步
- 使用者決定要不要上 itch.io Draft 頁，在手機上試玩手感，再調 `combat_config.tres`。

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
