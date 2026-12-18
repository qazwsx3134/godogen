# levi-strongest 進度

## 2026-12-19｜master｜揮砍與迴旋斬的 3D 刀光

- 已完成。兩把刀各掛一條光帶（新增 `scripts/blade_trail.gd`、材質 `assets/gear/blade_trail.tres`，由 `scripts/levi_h3d.gd` 建立）：揮砍動畫（`slash_left`／`slash_right`）與迴旋斬期間，每幀取刀根到刀尖的位置，用 Catmull-Rom 補點，畫成刀尖亮、刀根透明的加亮光帶。揮砍 0.14 秒淡出，迴旋斬 0.1 秒（每秒轉 42 弧度，太長會閉成整圈）。取樣只扣掉兵長的位置、保留旋轉：揮砍是貼身的弧，迴旋斬是一圈旋風，不會被飛行速度拉成地上 14 m 的長條。淡出用戰鬥時間（`view3d.gd` 傳 `rate`），大招慢動作時光帶不會縮短。原本命中時的 2D 刀身殘影與迴旋斬的螢幕環都保留。
- L2：`tests/test_run.gd` 的 `_test_levi_h3d` 新增檢查（揮砍時兩把刀都有光帶、結束後淡光、迴旋時開啟），與 `_test_view_3d` 一起 PASSED；`tests/test_model_preview.gd` PASSED。Xvfb 固定 60 fps 截圖檢視：命中時的彎月光弧、迴旋中段的旋風光帶。未在手機看，未實玩。
- 注意：專案目前把未加型別當錯誤（merge 帶進的 `project.godot` 設定），新程式碼都已完整加型別。
- 提交（2026-12-19 分類提交）：先完成 origin/master 的 merge（`62523a8e`，合併後的樹跑過 play、run、rules、pose editor、model preview、native host 測試，全過），再分別提交刪除舊瑪利亞檔案與本次刀光。

## 2026-12-18｜master｜瑪利亞之牆關卡重新規劃

- 提交：主體已隨使用者 2026-12-18 的 `update`（db32513c）提交；文件、測試修正與刪除舊檔在 2026-12-19 的分類提交。

- 已完成。第 3 章改成被 50 m 城牆圍住的市街（`scenes/maria.tscn`，`tools/maria_layout.gd` 產生）：北面被踢破的城門（出口），南面關著的內門，四角圓塔；彎曲主街、東西兩條側巷、斜橫巷、出生廣場、市集廣場（Boss）與門前廣場。56 棟房屋（House_1／House_2／House_3／Blacksmith／Inn／Bell_Tower）沿街面排，每棟各自退縮、轉角 ±9°、縮放 0.9～1.12、屋頂四色；外圈房屋成群背靠城牆，群與群之間看得到牆腳。5 棵樹、1 口井，房屋前散放攤位、推車、木箱等（無碰撞）。
- 新工具：`tools/bake_village.gd`（從 `model-assets` 的 Quaternius Medieval Village Pack 烘出公尺單位、頂點色、身體／屋頂兩個 surface 的 mesh，LOD 改成 45 m、110 m 換）、`tools/great_wall.gd`（牆段、兩種城門、角塔）、`tools/maria_layout.gd`（街面排屋、推移到所有固體貼合或留 ≥ 10 m、畫街道距離圖 `assets/art/ui/maria_streets.png`）。刪除 `tools/maria_collision.gd`、`scenes/props/medieval_house.tscn`／`medieval_inn.tscn` 與原 FBX。
- 遊戲端：房屋碰撞矩形跟著 Anchor 旋轉（`main.gd` 設 rotation，`bumper.gd` 的 `clearance`／`push_out` 在旋轉座標算）；`Chapters.STREETS` 三條路線配合新街道；`view3d.gd` 第 3 章隱藏舊的 `%Walls`、地面依距離圖鋪 64×50 cm 石板、越肩鏡頭遇房屋立刻拉近再慢慢退回、建築上的撞擊裂痕不再跑到房屋中心；`shaders/stone_wall.gdshader` 加雨痕與遠處接縫淡化（第 2 章的牆同 shader，`streaks` 預設 0 不變）。
- 測試：`test_run.gd` 的 `_test_large_chapter_fields` 改為檢查 62 個碰撞點、房屋佔地全被（旋轉）矩形蓋住、房屋角度 ≥ 20 種、只有樹 Anchor 生出 3D 樹、四面牆高 ≥ 50 m 且封閉、兩座城門；`_narrow_gaps` 改用旋轉多邊形，並忽略被第三棟擋住的縫。`_test_view_3d` 改為第 2、3 章都不顯示舊 `Walls`。大廳測試改成 `LV.01`（使用者先前改了 `hub.gd` 的等級格式，測試沒跟上）。
- 驗證（本次）：`godot --headless --import` 無錯誤；`godot --headless --fixed-fps 60 -s tests/test_play.gd` PLAY PASSED；`tests/test_run.gd` 全跑只有大廳等級文字一項失敗（已修測試，單獨重跑該段通過，整套未再重跑）；`_test_large_chapter_fields`＋`_test_view_3d` 子集 PASSED；暫存腳本隨機 33 發飛行，最近距離 10 px（不穿進房屋）、最長 12.6 秒、最多 17 次反彈。Xvfb 截圖檢視越肩 8 個位置、飛行中與俯視。
- 效能（Xvfb 桌機，540×960，含陰影）：房屋約 12～23 萬三角形，主要成本仍是巨人模型（另 34～82 萬）；關掉陰影約減半。未在手機量。
- 未完成／限制：鐘樓與房屋模型本身是開放一樓的卡通村莊風；巨人仍會穿過房屋走（原本就如此）；新排法未實玩試手感。
- 下一步：實玩第 3 章看路線與反彈手感，必要時調 `ROWS` 重跑產生器。

## 2026-12-18｜master｜左手斬擊關鍵幀平滑連接

- 已完成。頭尾都有關鍵幀的斬擊改在整個姿勢之間走平滑曲線（`scripts/flight_arms.gd` 的 `_key_poses`、`flight_keys.gd` 的 `is_posed`），關鍵幀上的姿勢不變，雙腿沿用原步伐。左肘最大轉速由每 10 毫秒 48 度降到 4 度。編輯器在這種斬擊中加幀、刪幀都以全身姿勢為單位（`scripts/pose_editor.gd`）。
- 使用者本機的 `flight_poses_v1.json` 已整理：0.184 秒的重複幀併入 0.201 秒，三幀補齊上半身關節。原檔備份在 `~/.claude/backups/2026-12-18-flight_poses_v1.json.bak`。專案預設 `data/flight_poses_v1.json` 沒有左手斬擊，尚未同步。
- L2：`tests/test_pose_editor.gd`（新增關鍵幀不變、無抽動、加刪幀與復原）、`tests/test_model_preview.gd`、`test_run.gd` 的 `_test_levi_h3d` 與 `_test_view_3d` 通過。Xvfb 檢視正面與斜面 10 個時間點。桌機每幀約 0.25 毫秒，未測手機。已隨使用者 2026-12-18 的 `update`（db32513c）提交。

## 2026-12-17｜master｜依試聽意見改音效

- 已改 5 個：`catch_body` 疊上降低音高的金屬聲，`jet` 降 6 dB，`turn` 與 `launch` 同一聲瓦斯，`reel` 改用第 14 段的釣魚捲線聲，`hook_fire` 尾端疊上繃繩聲（都在 `tools/cut_sfx.py`）。
- 未完成 2 個，等使用者生成 `docs/sfx-prompts.md` 第 15 段（重寫）與第 16 段：`slash` 砍肉噴濺、`pursuit` 快速拔刀。目前仍是舊音檔。
- L2：`godot --headless --import` 無錯誤，`test_run.gd` 的音效、掉落、Boss、敵人攻擊子集通過。未實聽。已隨使用者 2026-12-18 的 `update`（db32513c）提交。

## 2026-12-17｜master｜預覽頁加入音效庫

- 已完成。`scenes/model_preview.tscn` 按 M 或右下「音效庫」，右欄換成 49 個遊戲音效的分組清單，點一下播放，左欄動作清單照常可用。面板是 `scenes/sfx_library.tscn`＋`scripts/sfx_library.gd`，直接用遊戲的 `scripts/sfx.gd` 播放。動作本身不會自動配音。
- L2：`godot --headless --import` 無錯誤；`godot --headless --fixed-fps 60 -s` 執行 `tests/test_model_preview.gd`（新增音效庫檢查：每個事件都有名稱、各播一次、關閉時停掉噴氣循環）與 `tests/test_pose_editor.gd`，通過。Xvfb 以滑鼠與鍵盤事件實際操作並檢視畫面。未在 Windows 實聽。已隨使用者 2026-12-18 的 `update`（db32513c）提交。

## 2026-12-17｜master｜戰鬥音效換成 Flow 影片音檔

- 已完成接入，待實玩試聽。49 個事件中 41 個改用 Google Flow 影片裁出的音檔（`assets/sfx/*.ogg`），裁切點、濾波與目標音量在 `tools/cut_sfx.py`，`jet` 做成 2 秒無縫循環。影片在 `assets/video_vfx/`，加了 `.gdignore` 不匯入不打包。其餘 8 個有音高的提示音（`combo`、`relay`、`gear`、`collected`、`clear`、`unlock`、`revive`、`defeat`）刻意留合成音。
- `slash`、`spin`、`swipe`、`warn`、`boss_phase` 取自重做的第 12、13 段。`slash` 原音很小（放大 28 dB），`spin` 是頻帶很窄的繩子呼呼聲，這兩個優先試聽。
- L2：`godot --headless --import` 無錯誤；載入 `scripts/sfx.gd` 確認 41 個來自檔案、8 個合成；`godot --headless --fixed-fps 60 -s <暫存腳本>` 只跑 `tests/test_run.gd` 的 `_test_combat_audio`、`_test_drops`、`_test_boss`、`_test_enemy_attack`，通過。音量只用數值對齊，未實聽，未跑其他測試。下一步：實玩試聽，不合的改裁切點或重做。已隨使用者 2026-12-18 的 `update`（db32513c）提交。

## 2026-12-16｜master｜起飛與四姿勢擺盪

- 已完成。Windows 使用者姿勢原檔經 cmp 確認與專案預設 data/flight_poses_v1.json 相同。本機儲存優先。flight_keys 依起飛兩幀平滑取樣並維持尾幀，levi_h3d 與 view3d 接起飛和換索事件，flight_arms 混合骨架與擺盪，model_preview 單拍暫停可調整。
- L2 通過。HOME=/tmp godot --headless --fixed-fps 60 -s 分別執行 tests/test_pose_editor.gd、tests/test_model_preview.gd、/tmp/check_levi_jump.gd（test_run 的 _test_view_3d 和 _test_levi_h3d）。Xvfb 取樣預覽 docs/previews/gust/flight-poses.mp4 為本機忽略檔。尚未在 Windows 實玩，下一步確認追尾視角擺幅。無延期，已隨 db32513c 提交。

## 2026-12-16｜master｜飛行姿勢關鍵幀編輯

- 完成。預覽按 E 編輯，Ctrl+S 儲存至 user://flight_poses_v1.json。scenes/pose_editor.tscn、scripts/pose_editor.gd、flight_keys.gd、flight_arms.gd、levi_h3d.gd 共用時間點與局部偏移。README 有操作與還原方法。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_pose_editor.gd、tests/test_model_preview.gd 和 /tmp/check_levi_jump.gd（3D 飛行子集）。驗證關節插值、復原重做、獨立檔案覆寫、重載至角色實測 20°。godot --headless --import 無錯誤。Xvfb 檢視 docs/previews/gust/pose-editor.png。尚未於 Windows 手動驗收，下一步用實際角色調整。資料僅存本機，未延期或提交，保留其他修改。

## 2026-12-16｜master｜空中姿勢角度

- scripts/flight_arms.gd 以腰部為軸後調 10°，離地後漸入。L2 使用 godot --headless -s /tmp/levi_pitch.gd 比對四拍髖到頭部角度，各減少 10°。godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 和 /tmp/check_levi_jump.gd 通過。前次四拍截圖為原角度，尚未重拍。未延期或提交，保留其他未提交修改。

## 2026-12-16｜master｜四段空中疾跑

- 完成。scripts/levi_h3d.gd、flight_arms.gd、view3d.gd 以發射、接索與追擊切換左右提膝、擺臂與蹬伸，保留斬擊和蹬牆優先權。model_preview.gd 可單獨查看四個姿勢及完整過渡。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 及同命令搭配 /tmp/check_levi_jump.gd（tests/test_run.gd 的 _test_view_3d 與 _test_levi_h3d）。首次發射使用拖曳，接索和追擊以信號驗證。Xvfb 渲染 8 張姿勢，合併於 docs/previews/gust/air-stride-four.jpg。未跑完整關卡，下一步實玩確認密集接索節奏。未延期，保留其他未提交變更，未推送。

## 2026-12-16｜master｜空中疾跑與全身斬擊

- 完成 scripts/flight_arms.gd、levi_h3d.gd 與 model_preview.gd 的飛行循環、雙側骨盆轉向、腳步和揮刀銜接。未更改飛行物理與傷害。預覽見 docs/previews/gust/air-run.jpg。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 和相同命令搭配 /tmp/check_levi_jump.gd（test_run.gd 的 _test_view_3d 與 _test_levi_h3d）。測試同步現有 GAS 16% 文字後重跑通過。Xvfb 已檢查側面與背面 12 個姿勢。未跑完整關卡，下一步實玩確認高速連擊時的步幅。未延期，保留其他未提交變更，未推送。

## 2026-12-15｜master｜巨人外觀、身高與行動

- 完成。wave_director.gd 為每三隻野外巨人分別抽外觀和身高，titan.gd 加入交替側切衝刺，view3d.gd 與 combat_feedback.gd 依個體高度定位。硬質化使用 shaders/ice_shell.gdshader。預覽選巨人後按 1–3 切換外觀。
- L2 通過 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 及 tests/test_run.gd，含九種組合、身高、奇行種移動。godot --headless --import 無錯誤。Xvfb 渲染見 docs/previews/gust/giant-variants.jpg。下一步實玩確認追擊節奏，未驗證手機效能。未延期，保留先前未提交修改，未推送。

## 2026-12-15｜master｜起飛蹬地與左右手斬擊

- scripts/levi_h3d.gd、flight_arms.gd、model_preview.gd 完成沉髖、伸腿、收腿及左右手分離。實戰預設右手先攻，逐次命中換手。預覽可分開播放，參見 docs/previews/gust/takeoff-slashes.jpg。
- L2 使用 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd 通過。廣泛的 tests/test_run.gd 於 130 秒逾時且沒有錯誤輸出，改用相同命令加 -s /tmp/check_levi_jump.gd 單獨執行其 _test_view_3d 與 _test_levi_h3d，3D FLIGHT PASSED。Xvfb 檢查 12 個姿勢。未驗證全部關卡，下一步實玩確認連續換手節奏。無新增延期，保留未提交工作，未推送。

## 2026-12-15｜master｜巨人步態、直接前倒與空中動作

- 完成。scripts/mini_actor.gd 按種類選 UAL1 步行與 UAL2 奇行步態。tools/bake_forward_fall.gd 從 UAL1 Idle 烘焙兩套前倒，一般巨人膝角固定、手在身側。scripts/view3d.gd 讓死亡模型離開尋敵後仍保留至落地。scripts/levi_h3d.gd 與 flight_arms.gd 調整飛行前傾、手臂下擺和斬擊左手。
- L2 在專案目錄各執行 godot --headless --fixed-fps 60 -s tests/test_{run,play,model_preview}.gd，皆通過。Xvfb 檢視正側背動作，截圖 docs/previews/gust/pose-review.jpg 為最後固定膝角前的版本。固定膝角後重烘焙並重跑 model_preview，驗證手的位置、膝角、落地方向及空中姿態。
- 未逐台裝置測試。下一步由玩家確認實戰斬擊手感。無新增延期。保留先前未提交修改，未提交或推送。

## 2026-12-15｜master｜橫向模型預覽

- scenes/model_preview.tscn 與 scripts/model_preview.gd 依桌面調整橫向視窗，直式限制下另開原生視窗。Tab 收合兩側面板，初始滑翔取景包含裝備。遊戲維持直式。
- L2 通過 godot --headless --import 和 godot --headless --fixed-fps 60 -s tests/test_model_preview.gd。Xvfb 實測 1920×1080 與模擬 540×960 限制，確認七模型載入，更新本機截圖。Windows 編輯器嵌入模式待實機確認，無延期或提交。

## 2026-12-15｜master｜自動過關、勾索與模型預覽

- 完成。清關收取掉落並完成選擇後 0.45 秒自動轉場，暫停凍結倒數。scripts/main.gd、player_controller.gd、combat_rules.gd、combat_config.gd 負責轉場與前方選敵。直線優先，偏移輔助與追擊分開調整。
- scenes/model_preview.tscn 按 F6 可查看七個戰鬥模型與動作，scripts/model_preview.gd 使用 proto_kit。缺本機素材時使用替代模型。文件見 README 和 docs/chapter-flow.md。
- 本次 L2 在專案目錄執行 godot --headless --fixed-fps 60 -s tests/test_{rules,play,run,model_preview}.gd（各別執行）皆通過。godot --headless --import 重跑無錯誤。Xvfb 實際檢視里維及奇行種，截圖 docs/previews/gust/model-preview.png 僅在本機。
- 無新增延期。下一步由玩家實機確認森林密集反彈時的輔助角度，尚未逐一目視全部招式。工作區包含先前未提交變更，未提交或推送。

## 2026-12-15｜master｜七個角色、斗篷與三種攻擊

- 新角色來源、對應關係和手動烘焙流程見 README。七個 GLB、烘焙後網格及預覽依本機角色慣例留在 Git 之外。重建入口為 `tools/bake_gust.gd`。保留原 Mixamo 動作，斗篷四通道與 UAL1、UAL2 招式已接入。滿蓄力發射速度降到 960 px/s。
- `titan.gd` 共用預警與傷害多邊形。`main.gd` 排除牆後目標。`view3d.gd`、`mini_actor.gd` 對齊招式接觸幀。`levi_h3d.gd` 獨立播放 Cape_Gust。
- Godot 4.7 L2 執行 `godot --headless --fixed-fps 60 -s tests/test_run.gd` 及同參數的 test_play、test_rules 全通過。Xvfb 相容模式檢查七個模型及第 2 章連斬，截圖在 docs/previews/gust。匯入時沙箱禁止編輯器開 TCP 監聽，七個模型已成功匯入。未測手機、Web 匯出或真人手感。後續留意深蹲時腿部蒙皮、奇行種肩部。未 commit、未 push。

## 2026-12-14｜master｜防卡彈、建築整塊碰撞

使用者要求：反彈物和牆太近或死巷會一直彈；建築底下空的也要能反彈，不能穿過去。

- **建築碰撞**：Bumper 支援矩形（`bumper.gd` 的 `clearance`／`push_out`，`wave_director.gd` 出怪避讓與推開改用它）。新增 `tools/maria_collision.gd`：量每棟 House_2／Inn 模型的 AABB，寫進 Anchor 的 `size_px`（`main.gd` 建 `RectangleShape2D`）。外排房屋的矩形延伸到城牆、沿 z 接成一整條，房屋後的 31 px 窄縫與房屋間死巷都封掉；行道樹從 x ±8 移到 ±4.14（場景單位），讓樹到內排房屋 ≥ 80 px。
- **路線**：原本 STREETS 第 2、3 條路線的開場射線是擦過內排旅館／房屋角落才成立（就是「穿過建築」），改成先沿大道進南邊橫街：(445,1570)/(350,1380) 與 (635,1570)/(730,1380)。
- **巨木之森**：`TRUNK_MARGIN` 4.5→6.5，樹幹到邊界 ≥ 80 px；重跑 `forest_layout.gd` 變成 22 棵樹幹、54 棵外圍樹、18 顆岩石。
- **執行時保險**：`player_controller.gd` 的 `_trapped()`：1 秒內 6 次撞擊都在 60 px 內就 `_settle(&"trapped")`（`combat_config.gd` 的 `trap_bounces`／`trap_window`／`trap_radius`）。

驗證（L2）：`test_rules`、`test_play`、`test_run` 都 PASSED。新增：`test_play` 的 `_test_pinball_guard`（兩棵樹隔 40 px 橫射，有保險時以 trapped 結束、關掉保險 90 tick 後仍在彈）；`test_run` 檢查兩章所有固體與四面牆兩兩間距「貼合或 ≥ 80 px」、每棟房屋模型佔地都在碰撞矩形內。反向檢查：換回 HEAD 的 `maria.tscn`，兩條新測試都失敗（房屋與牆 31 px、15 px；內排房屋佔地未被覆蓋）。xvfb 俯視截圖看過兩章（未存進 repo）。沒有真人手感測試：保險觸發時兵長會直接停在原地，門檻可能要調。

## 2026-12-14｜master｜巨木之森 Poisson 排樹、外圍樹環、掉落改抽袋

使用者要求：場景物件合理排列，用 Poisson disk 排樹，場地最外圍用樹圍起來；loot／抽獎不要擲骰，改用 bag，一種掉落一個袋子。

- **排樹**：新增 `tools/forest_layout.gd`（Bridson Poisson disk，固定 `SEED`），重寫 `scenes/giant_forest.tscn` 的 Anchor／Tree_／rocks 節點。場內 21 個互動樹幹（原 24 個手排；之後防卡彈改邊距變 22 個），彼此至少 26 m，避開 `chapters.gd` FOREST 巨人站位、出生點、閘門、Boss 位置、三條路線的開場射線與第 1 關改線路徑。場外四邊 1.5～13 單位（3～26 m）的帶狀區用 Poisson 排 50 棵樹＋18 顆岩石（原本只有東西兩排加北邊一排，南邊空的）。`main.gd` 改成照場景 Anchor 數建碰撞點，`chapters.gd` 拿掉 `bumpers` 欄位。
- **抽袋**：新增 `scripts/loot_bag.gd`。`main.gd` 的瓦斯／刀刃／裝備掉落各依巨人種類一個袋子（機率換成最小、誤差 ≤2% 的整數張數，例如 30%＝3/10、4%＝1/25）；`armory.gd` 的裝備品項袋（每種輪一次）與稀有度袋（200 張：150/40/9/1）。Boss 獎勵也走同一組袋子。袋子每局重開，沒存檔。

驗證（L2）：`godot --headless --fixed-fps 60 -s tests/test_rules.gd`、`test_play.gd`、`test_run.gd` 都 PASSED。新增測試：稀有度袋 400 抽正好 300/80/18/2、品項袋前 N 抽不重複、五種機率的袋子每輪中獎數正好等於張數；巨木之森樹幹間距 ≥26 m、沿場地四邊每點 26 m 內都有外圍樹或岩石。xvfb 截了越肩與俯視（未存進 repo）：四邊有樹環繞，場內樹幹分散不成排。沒測手機效能（外圍模型 60→68 個）。

已知限制：稀有度袋 200 張跨很多局，每局重開等於 UR 長期仍只是 0.5% 期望值，若要跨局保證要把袋子存檔。重跑 `forest_layout.gd` 會蓋掉手動改過的 Anchor／Tree_／Rock_。

## 2026-12-14｜master｜擊殺與後頸爆擊改線

每次擊殺或後頸爆擊開啟 0.45 秒戰鬥時間的免費改線，連斬中成功改線加 0.8 秒。Clock 在命中停頓後進入 0.55 秒慢動作，從 20% 逐漸回速。3D 動作跟隨戰鬥時鐘，後頸附交叉刀光。錯過仍會繼續飛行。單趟擊殺與連斬分開計算。見 [實作計畫](docs/plans/2026-12-14-relay.md) 與 [越肩視野](docs/previews/relay.png)。

Godot 4.7 L2 在專案內用 `godot --headless --fixed-fps 60 -s tests/test_play.gd` 和相同參數的 `tests/test_run.gd`、`tests/test_rules.gd` 均通過。含拖曳事件、無輸入對照、後頸致命與非致命、逾時保留天賦、動畫速率及暫停計時。尚待真人確認第三目標辨識度與改線時機，未測手機效能，未 push。

