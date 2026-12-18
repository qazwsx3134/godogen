# parallax-camp 進度

## 2026-12-18（五）｜master｜HUD 改版：照手遊參考圖重排（未 commit）

- **已完成**：依 `docs/ref/ui-reference.jpg` 重排狩獵場 HUD。
  - 左上：圓形頭像＋等級徽章、職業名、斜切 HP（綠）與 MP（藍）條；經驗條移到畫面最底（Base 金色＋Job 紫色，上方一行 `Base Lv.N x%　Job Lv.M y%`）。
  - 右上：只留一顆選單鈕，展開成地圖／手冊／技能／狀態／背包；其下顯示樓層、守層者進度與楓幣（解掉先前「等級、楓幣不在 HUD」的問題）。
  - 左下：搖桿永遠顯示靜止提示環（按下後仍是浮動搖桿）。右下：大攻擊鈕，周圍是三個連段技能格、跳、自動，以及紅藍藥水；沒藥或沒放技能時變灰。
  - 行為：搖桿、攻擊、跳或技能格會把自動掛機切成手動（提示一行字），「自動」鈕交還；村莊只留搖桿與跳。技能格點一下依序施放該段（連段中會排隊），灰色「普攻」格點一下開技能頁。
  - 新增 `assets/ui/` 三個 SVG 圖示；`fantasy_theme.tres` 加 `HudRound`／`HudAttack`／`HudHpBar`／`HudMpBar`／`HudExpBar`／`HudJobBar`／`HudBadge`／`HudPortrait`。
  - 測試跟著改：`test_hunt_field.gd` 新增 `_test_hud_layout`（位置、不重疊、空藥水變灰）與搖桿接管；`test_villages.gd`、`test_guardian.gd` 改成新的選單與永遠顯示的控制。
- **驗證（WSL Godot 4.7，L2）**：`test_hunt_field.gd`、`test_villages.gd`、`test_guardian.gd`、`test_attack_paths.gd`、`test_pickup_stride.gd`、`test_field_art.gd`、`test_shelf_routes.gd`（81/81）全數 PASS；`headless --import` 0 error；新字串逐字查過裁切字型，0 缺字。Xvfb 實繪 1440×810 與 844×390 各 5 張（新手、劍士、選單展開、手動施放、村莊）在 `.claude/tasks/impeccable/shots/parallax-camp-hud/`。
- **順手修的兩件事**：搖桿區永遠顯示後會吃掉左側 NPC 的點擊，`Tags` 移到 `ManualControls` 之上；`test_hunt_field.gd` 的「1 HP 被打死」會被閃避擲骰影響，改成最多重打 20 次。
- **未驗證**：真機觸控手感、手機實體尺寸。`tools/build_hunt.gd` 仍會產生舊版 HUD，不要用它重建場景。
- **已知限制**：頭像用 `art/hd/traveler.png`（與狀態面板相同），和場上白髮角色不同；手機橫向 UI 縮放仍是 0.48（先前 critique F1，未處理）；技能格尚無圖示，只顯示名稱。

## 2026-12-18（五）｜master｜18 種三職高質感 2D 技能特效庫（00GameDevs Shader ＋ PixelFX 多層粒子）與試映室（未 commit）

- **已完成**：
  - 新增 4 支無貼圖 GL Compatibility 程序著色器（`shaders/vfx/`，`blend_add`）：`vfx_slash_energy.gdshader`（FBM 噪點侵蝕火焰／疾風／雙刃刀弧）、`vfx_beam_pillar.gdshader`（能量天柱／分形鋸齒落雷 SDF／七彩光譜雷射砲）、`vfx_magic_burst.gdshader`（熔岩爆裂／旋轉六芒星法陣／六角冰晶新星／虛空黑洞吸積盤）、`vfx_shockwave_ring.gdshader`（噪點撕裂擴散衝擊波環）。
  - 新增獨立 RNG 加法粒子發射器 `scripts/vfx/vfx_particle_burst.gd`（不污染全域 `randf()`，支援 `spark`/`ember`/`shard`/`star`/`feather`/`inward` 6 種形狀）與 18 招多階段編排特效庫 `scripts/vfx/skill_vfx_library.gd`＋`scenes/vfx/skill_vfx_player.tscn`：
    - **劍士（6）**：熾焰半月斬、疾風旋風斬、血月雙十字斬、聖光裁決柱、裂地重擊波、幻影五連斬。
    - **弓手（6）**：穿林疾風箭、翡翠箭雨、鳳凰烈焰矢、冰霜散射箭、雷霆狙擊、星流連射。
    - **法師（6）**：雷霆鏈擊、隕星天降、絕對零度冰爆、星紋天災、虛空黑洞、稜鏡魔導砲。
  - 接入 `scripts/hunt_field.gd`：角色所有普攻三段連段與 8 招職業技能於出手／施放／爆裂時自動對應全套 18 招特效（揮空與空中施放亦完整演出）；`SkillVfxPlayer` 支援地形射線貼地（`collision_mask = 1 | 2` 涵蓋 `Ground` 與 `Platforms`），所有觸地型特效（天柱、裂地、落雷、隕石、冰爆、星紋天災、箭雨各箭獨立貼地）與彈跳火星／碎石／羽毛皆自動貼齊真實地面或平台高度。F1 DevPanel 保留 `VFX` 單招與全部輪播分頁；`prototypes/LESSONS.md` 與 `prototypes/godot-vfx/docs/VFX_CRAFT_LESSONS.md` 已同步記下實戰坑點與規範。
  - 新增獨立 F6 特效展示場景 `scenes/vfx/skill_vfx_gallery.tscn`＋`scripts/vfx/skill_vfx_gallery.gd`（支援 18 鍵點選、自動輪播、方向翻轉、Space 重播與 A／D 切換）。
- **驗證（WSL Godot 4.7.stable）**：
  - `godot --headless --editor --import --quit`：**PASS**（0 error）。
  - Xvfb 真實 OpenGL 接觸表 `tools/render_vfx_contact_sheet.gd` → `captures/vfx-contact-sheet.png` 目視檢驗並依 Sprite Fusion 迭代回修（抓出並修復 `vfx_magic_burst.gdshader` `fragment()` 內 `return` 在 GLES3 報錯、以及 4 支 shader 的 Bayer `step(bay, val)` 空白方格雜點，重拍確認無雜點與無切邊）。
  - L2 `godot --headless --fixed-fps 60 --script res://tests/test_skill_vfx.gd`：**PASS**（4 支 shader 均編譯並回傳 uniform、18 招 6／6／6 均衡且全數生成與清理無誤、試映室 18 顆按鈕載入成功）。
  - L2 `godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd`：**PASS**（0 缺字；五圖即時 vs 閉式誤差 `trail 5%`、`ridge 2%`、`mushwood 6%`、`ruins 2%`、`starfall 4%`）。
- **未驗證**：編輯器／實機動態播放全部 18 招待使用者檢驗。工作區未 commit、未 push。

## 2026-12-17（四）｜master｜M4-1 五階裝備稀有度詞綴、打擊感加強、高密度怪群與大範圍群攻（未 commit）

- **已完成（規則層）**：
  - 新增 `scripts/sim/gear_rarity.gd`：定義五階裝備稀有度（`common` 普通白、`uncommon` 精良翠綠、`rare` 稀有寶藍、`epic` 史詩魅紫、`legendary` 傳說橘金）、武器／防具隨機詞綴池（攻擊／防禦／力量／敏捷／生命／暴擊率／暴擊傷害）與 4 條傳說獨特特效（`星落` 第 3 段連段 +25%、`狂血` 暴傷 +35%、`鐵壁` 減傷 -12%、`疾風` 暴率 +6%／閃避 +4%）。
  - 接入 `scripts/idle_sim.gd`：商店裝固定為 `common` 無詞綴；怪物掉落依權重擲五階稀有度與詞綴；首領掉落（`boss = true`）保底 `rare` 以上。所有詞綴與傳說特效同步納入即時戰鬥與閉式 `settle()`；舊 v8 存檔自動補齊 `rarity`／`affixes`／`trait`／`stardust`／`auto_smelt`。
  - 新增熔煉與星塵強化：`smelt_gear()`（單件，鎖定裝受保護）、`smelt_common_uncommon()`（一鍵熔煉未鎖定白／綠裝轉強化星塵與半價楓幣）、`auto_smelt`（即時與離線 `settle()` 自動熔煉弱於身上裝的白／綠掉落）、`stardust_enhance()`（消耗 10 星塵＋1 次強化格，必成 +2）。
- **已完成（打擊感、怪群密度與大範圍群攻）**：
  - `scripts/mob.gd`、`scripts/sfx.gd`、`scripts/field/strike_accents.gd`：受擊強化體積守恆擠壓伸展（重擊／暴擊 `0.66×1.38`、一般 `0.74×1.28`）、方向性後仰傾角與 `TRANS_BACK` 彈回、hitstop 期間高頻微震、暖白強閃光、擊殺爆彈；打擊音效依連擊數微升音高並帶隨機微變；群攻於每隻命中怪物獨立噴發斬痕並加繪扇形衝擊波。
  - `scripts/hunt_field.gd`、`resources/combat/moves.tres`：各重生點改為成群雙倍密度生成（`trail` 36 隻、`ridge` 32 隻等），並校準 `idle_sim.gd` 五張地圖 `walk`（0.45／0.30／0.40／0.65／0.35 秒）。普攻第 3 段改 3 目標橫掃（1.45× 刀距）；`cleave` 劍氣縱橫（6 目標 2 段、2.6× 大範圍刀弧）、`holy_smite` 聖光重錘（6 目標 2 段）、`piercing_arrow`／`wind_volley`（5 目標貫穿）、`arc_bolt`（4 目標）／`starfall_burst`（6 目標 2 段，84 px 大爆破）可同時炸出大量跳字。
- **已完成（稀有掉落演出、背包熔煉與 DevPanel）**：
  - `scripts/field/loot_drop.gd`、`scripts/field/loot_spawner.gd`、`scripts/sfx.gd`：稀有／史詩／傳說裝備掉落當下即播放專屬音效（`rare_drop`／`epic_drop`／`legendary_drop`），天柱光束由地面彈性升起＋中央白金核線＋落地擴散光環；傳說掉落附帶震屏、鏡頭縮放與停頓（遵守 `reduced_motion`）。
  - `scripts/hunt_field.gd` F1 DevPanel 新增「掉落稀有裝備（光柱＋音效）」（在角色前方一次噴出藍／紫／橘三件裝展示）與「隨機掉落一件裝備」。
  - `scenes/ui/bag_supplies.tscn` 與 `scripts/hunt_field.gd`：背包新增「熔煉白綠」「自動熔煉：開／關」與星塵顯示，裝備檢視／強化視窗顯示詞綴、單件熔煉與「星塵強化（10 星塵必成 +2）」；離線報告補上自動熔煉與星塵。
- **驗證（WSL Godot 4.7.stable）**：
  - `godot --headless --editor --import --quit`：**PASS**（exit 0，無錯誤）。
  - L1 `godot --headless --script res://tests/test_idle_sim.gd`：**PASS**（6 組配置閉式 vs 逐刀誤差 0.1%–1.3%，24h 結算 6.71 ms）。
  - L2 `godot --headless --fixed-fps 60 --script res://tests/test_attack_paths.gd`：**PASS**。
  - L2 `godot --headless --fixed-fps 60 --script res://tests/test_guardian.gd`：**PASS**（Lv.2 平均扛 4.74 擊）。
  - L2 `godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd`：**PASS**（Noto Sans TC 0 缺字；五圖即時 vs 閉式誤差 `trail 6%`、`ridge 6%`、`mushwood 1%`、`ruins 5%`、`starfall 0%`）。
- **未重跑／未驗證**：`test_camp.gd`、`test_ridge_run.gd` 未改到對應系統（沿用先前證據）；實機遊玩手感待使用者確認。
- **下一步**：進入 **M4-2**（5 套區域主題套裝 2／4 件效果＋首領保底代幣兌換），接著 **M4-3**（右上常駐目標導航 HUD＋其餘四位守層者預警與霸體破防條 `BREAK!`）。
- **工作區狀態**：全部修改未 commit、未 push（保留其他專案修改）。

## 2026-12-14（一）｜master｜藍殼蝸王首勝練習（未 commit）

- **已完成**：依 `docs/plans/2026-12-14-guardian.md` 完成五項。`FieldJournal.boss_summon_cost()` 是唯一召喚價格來源；首層第一次支付 100 後，`journal.trail_retry` 持久保留免費重試，直到首勝清除資格並恢復 100 收費；其餘四圖每次收費。舊存檔缺欄會遷移為 false。
- **已完成**：`BossPatterns`、`GroundWave`、`ImpactZone` 各有可編輯 `.tscn`，首層用兩種預警取代普通怪攻擊；每個 cast 單次命中。地面波警示長度由速度、作用時間與接觸半徑推導，首領血量提高以保留兩種預警的觀看窗口。
- **已完成**：首領戰鎖定自動／手動切換，玩家保留移動、跳躍與閃避；擊殺、死亡、離圖與失效存檔路徑會取消預警並恢復原模式。召喚扣款與寫檔失敗具回滾，不留下幽靈首領。
- **測試**：Godot 4.7 headless editor import 通過；`test_idle_sim.gd` L1、`test_guardian.gd` L2、`test_hunt_field.gd` L2 通過。Guardian L2 直接覆蓋跨圖／重載免費重試、首勝清除、雙擊、兩種招式、模式恢復及寫檔失敗回滾。
- **重要檔案**：`scripts/sim/field_journal.gd`、`scripts/idle_sim.gd`、`scripts/hunt_field.gd`、`scripts/mob.gd`、`scripts/boss/*.gd`、`scenes/boss/*.tscn`、`tests/test_guardian.gd`。
- **未完成／限制**：已檢查 Xvfb [地面波](docs/previews/guardian-wave.png) 與 [落點](docs/previews/guardian-impact.png) 預警；本次未做手機真機試玩。工作區未 commit、未 push，保留其他專案修改。

## 2026-12-11（五）｜master｜M3 三段連段、劍弓杖及二轉

本次接續 `25bb12a7` 收錄的 M0～M2 狩獵場，M3 修改留在工作區。

- 技能視窗可設定三段普攻、主攻與已學攻擊技能。預存一次連按，在後搖取消視窗接招。手動及掛機接續同一序列。MP 不足時採同段普攻，藍水照下一招準備，近到期增益保留 MP。實際命中累計右側連擊數。
- 劍弧、箭矢、法球以 `WeaponStyleResource` 定義，蓄力及命中軌可在 `cast_effect.tscn` 編輯。特效 shader 來自 `godot-vfx --core`。弓箭手、法師獲得四階職業武器及 Base Lv.30 二轉風行獵手、星紋術師。存檔 v8 保留主攻選擇，並移轉舊遠距職業武器的數值、強化和鎖定。
- `moves.tres` 同時供即時與閉式結算讀取時序、倍率和耗藍。兩次各 240 秒的地圖實測後，林道／高台／深林／遺跡／星光坡的 `walk` 分別為 0.95／0.97／1.01／0.86／1.21 秒。升級模擬約 2.2 小時至 Lv.10、20.7 小時至 Lv.22、70.7 小時至 Lv.30。
- 換圖會同步清掉舊跳字及其動畫，並停止在途投射物。手動攻擊鈕與底部導覽列留出點按間距。

**驗證**

- `godot --headless --editor --import --quit` 通過，`--quit-after 120` 從主入口啟動成功。執行前後狩獵場、技能編排與招式特效場景的檔案雜湊一致。
- L1 `godot --headless --script res://tests/test_idle_sim.gd` 通過。六組配置的一小時擊殺與經驗誤差最高約 1%，24 小時結算 4.50 ms。
- L2 `godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd` 通過。五張圖即時／離線擊殺為 101／98、43／44、67／64、51／52、50／49。另驗證連段存檔、投射物先飛行、分格命中、手動切自動續段、換圖清除特效和跳字。
- Xvfb 離屏檢視 1440×810 技能面板、三系武器特效及連擊字樣。`bash prototypes/godot-vfx/sync.sh --check parallax-camp` 通過。
- `python3 -m unittest -v tests.test_repo_rules` 通過 8／9。剩下的靜態規則測試列出 `levi-strongest` 的七項違規，已與 HEAD 比對。限於 parallax-camp 及 godot-vfx 重跑該測試通過。

**攻擊軌跡回修**

- 劍在各命中格以面向的刀弧檢查怪物受擊圈，刀光使用相同的角度與半徑。遠程出手時固定飛行方向，沿實際飛行位置掃掠。實牆與地面擋住投射物。穿透箭每支對同一個怪只命中一次，法術第二段在原撞擊點重新查詢範圍內的怪。
- L2 `godot --headless --fixed-fps 60 --script res://tests/test_attack_paths.gd` 在舊判定重現四個案例，修後通過。涵蓋揮砍途中進入刀弧、背後方向、左右鏡像、目標離開飛行線、玩家發射後移動、穿透、實牆及法術第二段。
- Godot headless 匯入及 Xvfb 離屏發招檢視通過。重跑 L1 `test_idle_sim.gd` 和 L2 `test_hunt_field.gd` 通過，五張圖即時與離線擊殺差距為 2%～5%。

主要檔案為 [招式資源](resources/combat/moves.tres)、[技能編排場景](scenes/ui/combo_slots.tscn)、[招式特效場景](scenes/combat/cast_effect.tscn)、[狩獵場行為](scripts/hunt_field.gd) 及 [離線計算](scripts/idle_sim.gd)。

真人連段手感待試玩，手機真機延後。Web 匯出沿用 2026-12-01，營地與 Ridge Run 的 60／144 FPS 接地回歸沿用 2026-12-10。正式紙娃娃、時裝、坐騎及寵物列在 M5。下一個里程碑是 M4 的稀有度、熔煉、套裝、首領破防與目標導航。

## 2026-12-10（四）｜master｜M0 止血接線、M1 現代化 HD 視口與紙娃娃研究室、M2 打擊感 2.0 與楓之谷漸層白框跳字（未 commit）

- **開發日記（可發文整理版）**：`docs/parallex/devlog-2026-12-10.md`
- **已完成**：
  - **M0（止血修復與 5 組孤兒資產接線）**：
    1. 修復 `scripts/idle_sim.gd:733` `gain()` 漏初始化 `"sold_overflow": {}` 導致滿格折售與 `settle()` 離線結算 Crash Bug；修正初心者（tier 0）離線 `to_job` 分段邊界與轉職／自動學技自動升級高階主攻技（`s.main`）。
    2. 接通 5 組原本未掛載的場景與模組：`scenes/loot_drop.tscn`（地面拋物線噴寶與磁吸拾取）、`scenes/ui/field_guide.tscn`（三分頁首領召喚／怪物圖鑑／營地委託領獎）、`scenes/town_fire.tscn`（城鎮營火暖光）、`scenes/waystone.tscn`（六張地圖邊界傳送碑）與 `addons/godot_dev_panel/dev_panel.tscn`（F1 開發者測試面板）。
  - **競品研究與跨 Repo AI 規格**：
    1. 完成《小蘑菇World》與原廠楓之谷 WZ 七大子系統解包分析（`docs/research/maple-idle/mgrpgworld-research-2026-12-10.md`），定案「取其精華、不照抄 2003 點陣時代 95 幀烘焙與自幹物理包袱」的 Godot 4.7 現代化架構。
    2. 撰寫跨 Repo 可複用的《楓之谷等級 2D 紙娃娃角色、動作、裝備與 AI 結合製作規格書》（`docs/character-pipeline/maple-2d-paperdoll-ai-spec.md`）。
  - **M1（HD 視口升級、自動烘焙跨平台尋路與雙模式紙娃娃研究室）**：
    1. **1440×810 Linear HD 2D 視口升級**：`scenes/hunt_field.tscn` 改用 `stretch_shrink = 1` + `Linear` + `size_2d_override = Vector2i(480, 270)` + `size_2d_override_stretch = true`，原生高清渲染且 `Camera2D.zoom` 維持 `1.0`（`Parallax2D` 零錯位），並抽離 `scripts/field/loot_spawner.gd`。
    2. **自動烘焙 1D 跨平台尋路圖（`scripts/field/platform_graph.gd`）**：地圖載入自動掃描 `Ground` 與 `Platforms` 碰撞體建構 `jump_up / drop_down / walk_off` 有向圖並接入 `hunt_field.gd::_steer()`，原生支援三層以上立體關卡與未來跟隨寵物。
    3. **現代化 `Skeleton2D` 紙娃娃骨架 ＋ WZ283 實圖並列研究室**：
       - 建立 `scenes/paper_doll_rig.tscn`（`FeetOrigin (0,0)`、16 層語意 Z-Slot、`MaskTags` 全罩帽壓頂髮／套服互斥／背向藏臉、2.0～3.8 頭身比滑桿、Shader HSV 染色、披風與後髮彈簧骨、`MountBack/Front` 坐騎三明治掛點、12 組動作）。
       - 建立 `tools/wz283_unpack.py` 解包 82 件楓之谷實圖（0.82 MB，去憑證存於 gitignored `art/wz283_local/`）與 `scripts/paper_doll/wz283_preview.gd`（10 輪錨點鏈＋183 層 Z-Order），於 `scenes/paper_doll_lab.tscn` 支援「WZ283 實圖 vs Skeleton2D 白模並列對比」；另附兩台電腦本地素材雲端同步腳本 `tools/sync_local_assets.sh`。
  - **M2（打擊感 2.0、立體機動與參考圖級楓之谷漸層白框跳字）**：
    1. **角色機動與立體平台**：`hunt_field.tscn` 啟用 `coyote_time(0.10)` / `jump_buffer(0.12)` / 可變跳高(`0.55`)；`scripts/player.gd` 新增 `Shift` 空中衝刺（Air Dash＋無敵閃避 `DODGE`）、空中跳砍滯空（Air Stall）與近戰出刀踏步前衝（Step-in Lunge）；`scenes/maps/mushwood.tscn` 新增第三層高台 `PlatformTop`（並校準 `idle_sim.gd` `mushwood.walk = 0.48`）。
    2. **真實物理擊退、鏡頭脈衝與三層音效**：`scripts/mob.gd` 淘汰原地 3px 假晃動改為真實速度擊退＋微浮空＋平台邊界夾取（首領維持霸體）；`scripts/camera_rig.gd` 新增 `play_zoom_punch()`；`scripts/sfx.gd` 新增三層疊加打擊音效 `play_impact()`。
    3. **物件池 `_draw()` 楓之谷／街機浮誇跳字**：引入開源超粗圓體 **Lilita One**（SIL OFL 1.1，`assets/fonts/LilitaOne-Regular.ttf`），搭配 `shaders/maple_damage_digit.gdshader`（哨兵頂點色三段垂直漸層＋頂部光澤）與 `scripts/damage_number.gd`：一般傷害橘紅→金黃漸層＋純白邊框＋深褐外框；暴擊採電光桃紅／緋紅粉紫漸層＋厚白框＋2.15× 爆發砸入＋0.14s 撞擊微震＋12 角放射星芒＋平滑上飄漸隱；`×20` 浮誇顯示與 `K/M` 進位，且全物件池回收零 Layout 開銷。
- **未完成／後續里程碑**：M3（普攻三連段＋後搖取消接技、手操／掛機共用連段排程、`WeaponStyleResource` GPU Shader 刀光、`godot-vfx` 接入、獵弓／法杖與二轉）～ M5（詳見 `REVIEW.md`）。
- **驗證命令與結果（本次最終程式碼新跑）**：
  - `HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path prototypes/parallax-camp --editor --import --quit`：**PASS**（exit 0，新字型／Shader／場景類別全數匯入無誤）。
  - `python3 -m unittest tests/test_repo_rules.py`：**PASS**（9/9 `OK`）。
  - `... --script res://tests/test_platform_graph.gd`：**PASS**（5 張實景地圖＋三層立體兩段跳尋路通過）。
  - `... --script res://tests/test_paper_doll.gd`：**PASS**（`Skeleton2D` 遮罩／翻面／坐騎／Shader＋`Wz283Preview` 四錨點實圖解析通過）。
  - `... --script res://tests/test_idle_sim.gd`：**PASS**（單獨跑 24h 結算 `15.85 ms`）。
  - `... --fixed-fps 60 --script res://tests/test_hunt_field.gd`：**PASS**（0 缺字；五張狩獵場在線 vs 閉式誤差 `trail 1%`、`ridge 3%`、`mushwood 6%`、`ruins 0%`、`starfall 0%`）。
  - `... --fixed-fps 60` & `144 --script res://tests/test_ridge_run.gd`：**PASS**（24 checks，雙向腳底最大漂移 `1.00 px`）。
  - `... --fixed-fps 60` & `144 --script res://tests/test_camp.gd`：**PASS**（142 checks）。
- **未重跑／未驗證範圍**：網頁匯出 `build_web.sh` 沿用 2026-12-01 證據；M3～M5 尚未實作。
- **重要檔案**：`REVIEW.md`、`TODO.md`、`README.md`、`scripts/{idle_sim,hunt_field,player,mob,damage_number,camera_rig,sfx}.gd`、`scripts/field/{platform_graph,loot_spawner,loot_drop}.gd`、`scripts/paper_doll/{paper_doll_rig,wz283_preview,paper_doll_lab}.gd`、`shaders/{paper_doll_tint,maple_damage_digit}.gdshader`、`scenes/{hunt_field,damage_number,paper_doll_rig,paper_doll_lab}.tscn`、`assets/fonts/LilitaOne-Regular.ttf`、`tools/{build_paper_doll_scenes.gd,wz283_unpack.py,sync_local_assets.sh}`、`../../docs/parallex/{spec,devlog-2026-12-10}.md`、`../../docs/character-pipeline/maple-2d-paperdoll-ai-spec.md`、`../LESSONS.md`。
- **下一步**：進入 **M3**（技能連段排程器、普攻三連段＋後搖取消視窗、`WeaponStyleResource` GPU Shader 刀光與 `godot-vfx` 招式特效接入、補齊獵弓／法杖與二轉）。
- **工作區狀態**：全部修改未 commit、未 push（`har/`、`art/wz283_local/` 已於 `.gitignore` 忽略）。

## 2026-12-01（二）深夜｜master｜商店補貨、背包＋裝備欄、浮動數值、怪物攻擊方式（未 commit）

- 使用者要求：自動補貨與自動賣素材**只在商店能按、掛機不支援**；背包和裝備欄做在一起；商店裝備固定數值、怪物掉落浮動；做怪物攻擊方式。已寫進 spec §1、§4.4、§4.8、§4.9、§7、§11。
- 規則（`idle_sim.gd`，存檔 v6＋v5 遷移）：裝備實例多了 `stat`；`new_gear(key, rng)` 有 rng（掉落）時在 ±12% 內以三角分布浮動，商店與舊存檔用基礎值；`kill_rewards()`／`_batch()` 把掉落裝備做成已擲好的 `gear` 清單；`equip_from_bag()`、`restock()`、`restock` 目標（預設紅 200、藍 100）。攻擊方式 `MOBS[id].pattern`：重擊（30% ×2，`roll_heavy()`）、毒（命中 50% 分 3 秒，每層獨立，`add_poison()`／`poison_tick()`）、遠程（96px 開打，`lead_time()`）；`kill_rate()` 的受擊分布與受擊次數都算進去。
- 介面（`build_hunt.gd` 重新產生，hunt_field 316 nodes）：背包左邊「裝備中」4 欄＋右邊格子（點裝備穿上、點其他看說明）；商店最上面 5 列（一鍵整備、賣素材、紅水補貨、藍水補貨、擴充，`SHOP_HEAD`）；`Shot` 飛行彈；`mob.gd` 加 `windup()`；傷害數字加 `heavy`、`poison` 樣式；撿到裝備的提示寫出數值和商店值的差。
- 平衡（`tools/progression.gd`；擴充背包的條件改成「價格不到存款一半」）：Lv.10 約 3.2 時、Lv.15 約 7.7 時、Lv.20 約 18 時、Lv.22 約 24 時、Lv.30 約 70 時。紅水花費從 22 萬升到 43 萬（重擊與毒讓怪變痛）。Lv.30 存款約 175 萬、下一次擴充 219 萬。
- 驗證（本次新跑，最終程式碼）：`build_hunt.gd -- --overwrite` 全部 ok；`test_idle_sim.gd` L1 通過（6 種配置擊殺／經驗差 0.2～2.4%；紅水 33 vs 30、153 vs 146、542 vs 560、400 vs 391、367 vs 356、55 vs 52；藍水 205 vs 204；新增浮動數值分布、掉落成品、背包穿裝、補貨、重擊機率、毒總量、遠程提前量）；`test_hunt_field.gd` L2 通過兩次（headless 與 xvfb 截圖；五張狩獵場差 2～12%，星光坡最大；商店改目標、一鍵整備、點背包穿上浮動武器、遠程飛行彈到了才扣血、毒 3 秒、重擊預兆膨脹後落下）；截圖已看背包、商店、遠程三張。
- 沒重跑：`test_camp.gd`、`test_ridge_run.gd`（沒改營地與試驗道；沿用前一筆 60／144 FPS 的證據）；網頁版沒重建。
- 未驗證：重擊預兆、毒數字的手感（需真人看）；手機真機（使用者決定先不做）。
- 工作區：全部未 commit、未 push。

## 2026-12-01（二）｜master｜怪物設計、藍藥水、裝備／卷軸／背包、楓幣緊縮（未 commit）

- 使用者要求：各地圖怪物設計研究、藍藥水、楓幣用途（道具、強化卷軸、裝備、擴充負重），楓幣要不太夠用。已寫進 spec §1、§4.3、§4.4、§4.9、§11。
- 研究：`docs/research/maple-idle/monster-design-2026-12-01.md`。怪物分雜魚／標準／坦克／打手，差異只靠數值（HP、防禦、攻擊間隔 `atk`、傷害、經驗、楓幣）；每隻掉自己的素材，各地圖掉同主題裝備；藍水從菇菇深林開始掉。
- 規則（`idle_sim.gd`，存檔 v5＋v4 遷移）：裝備實例 `{id, slots, ups, plus}`，欄位武器／帽／衣／鞋，需求等級，升級時自動穿上；防禦每點每次受擊 −0.1（結算逐一列舉傷害擲骰）；卷軸 100／60／10%（武器 7 次、防具 5 次，失敗扣次數）；背包 16→48 格、堆疊 100、滿了撿不到（離線報告列出）、擴充每次 ×3；賣素材、賣裝備；藍藥水與自動藍水（`auto_mana()`），結算時藍水讓技能與增益 100%，用完時分段。每隻怪自己的攻擊間隔（即時 `_engage` 與結算都用）。
- 介面（`build_hunt.gd` 重新產生，hunt_field 295 nodes）：藍水快捷格；背包 48 格（超過格數鎖住）、格數、「強化」、「自動藍水」；商店加「賣出全部素材」「背包擴充」、裝備鎖等級、賣回裝備；強化畫面（`EnhanceOverlay`）；離線報告加藍水與沒撿到的數量；地圖選單與 HUD 顯示紅水／藍水每小時用量；傷害數字新增 `mana` 樣式。新圖示從 godot-assets 的 MorbidEmber 複製（MIT，授權檔已在 `assets/items`）。
- 平衡（`tools/progression.gd` 改成會付錢的玩家：前 6 小時每小時回城、之後每 2 小時，買藥水、裝備、擴充、卷軸）：Lv.10 約 2.8 時、Lv.15 約 6.7 時、Lv.20 約 17 時、Lv.22 約 23 時、Lv.30 約 67 時。各階裝備解鎖後約 2～5 級才買得起；Lv.30 存款約 180 萬、下一次擴充 219 萬；全部想買的約 1,280 萬，是收入的 2 倍。調整過程：裝備賣價原本太高（賣裝備收入 3,000 萬）→ 降到買價 2～5%；裝備掉率原本讓玩家幾乎不用買 → 降到每件 0.003～0.015%；卷軸對防具太強（舊防具強化後比新一階強）→ 防具基礎防禦加倍、每點效果減半；坦克每秒經驗最高 → 坦克經驗下修；高台太苦 → 小野豬傷害、紅殼蝸 HP 下修、鐵劍 2,000。
- 已知偏差：低等級時回血與受傷幾乎抵消，結算的紅水量多算約 10～20%（林道 1 小時 33 vs 30），絕對差 < 8 瓶；L1 門檻改為「8 瓶或 15%」（spec §3）。
- 驗證（本次新跑，最終程式碼）：`godot --headless --import` 無錯誤；`build_hunt.gd -- --overwrite` 全部 ok；`test_idle_sim.gd` L1 通過（5 種配置擊殺／經驗差 0.6～1.6%；紅水 33 vs 30、107 vs 106、288 vs 277、261 vs 265；藍水 205 vs 203；技能 56 vs 57%、100 vs 100%、91 vs 93%；藍水用完分段；背包、賣出、擴充、卷軸、需求等級、v4→v5 遷移；24h 結算 10 ms）；`test_hunt_field.gd` L2 通過（五張狩獵場即時 vs 結算差 0～11%；商店賣素材、買鐵劍、賣回木劍、擴充；背包格數與鎖、自動藍水開關、強化 +1、自動喝藍水、藍水格）；xvfb 截圖 12 張，已目視商店、背包、強化、離線報告（強化後背包文字沒更新的 bug 是看截圖發現的，已修，修完 L2 重跑通過）。
- 沒重跑：`test_camp.gd`、`test_ridge_run.gd`（這次沒改到營地、試驗道與共用的 player 場景；沿用上一筆 60／144 FPS 通過的證據）；網頁版沒重建（沿用上一筆，新圖示會一起打包，未驗證）；`calibrate_walk.gd` 沒重量（地圖與重生點沒改，L2 的步調差距在 20% 門檻內）。
- 未驗證：手機真機（使用者決定先不做）；經濟手感（只用模擬玩家量過，要真人玩幾天才知道）。
- 下一步候選：自動補貨／自動賣素材、背包內手動穿脫、首領、怪物攻擊模式、非像素正式美術（AI 生圖需先列批次給使用者選）。
- 工作區：全部未 commit、未 push。

## 2026-12-01｜master｜地圖與城鎮、手動攻擊、職業技能、分 frame 打擊感（未 commit）

- 使用者決定：不做手機實測；畫風改非像素；做更多地圖＋城鎮（怪物先換圖調數值，各地圖怪物之後一起研究）；手動攻擊；技能與轉職；打擊感分 frame。已寫進 spec §1。
- 規則（`idle_sim.gd`，存檔 v4＋遷移）：MP、職業（初心者→劍士 Lv.10 力量 35→狂戰士／騎士 Lv.30）、10 個技能、SP（轉職 3＋每級 3）、自動學習、主攻技能（MP 夠才用，替快到期增益預留 MP）、增益自動施放與重放、減傷；`tick()`／`attack()`／`mob_damage()` 供即時使用。結算：技能使用率與增益持續率由回魔推算（迭代），`attack_moments()` 混合普攻、技能與終極攻擊。新怪 8 種、地圖 3 張＋城鎮、武器 3 把、商店。經驗曲線 Lv.10 後乘 (Lv/10)^1.2。
- 場景：`scenes/maps/{town,trail,ridge,mushwood,ruins,starfall}.tscn`、`list_row.tscn`、`name_tag.tscn`；`hunt_field.tscn` 改用 `MapSlot`，新增 Weapon、Spark、MP 條、ManualControls（kit floating_stick）、地圖／技能／商店／轉職覆蓋層、底部 7 顆按鈕（商店、轉職只在城鎮）。`mob.gd` 加 hitstop 凍結與擊退；`sfx.gd` 加 swing／crit／buff／job；`project.godot` 加 attack（J、Ctrl）、drop（S、↓）。
- 打擊感（spec §8.2）：前搖 5 格 → 命中（傷害、數字、火花、閃白、擊退、光弧、音效、鏡頭震、手機震）→ hitstop 3／5／7 格 → 後搖 12 格；武器圖示照 `WEAPON_KEYS` 揮動。
- 工具：`tools/progression.gd`（節奏與 `build_for(map)` 代表配置）、`tools/calibrate_walk.gd`（實測各地圖 `walk`）。各地圖 walk：林道 0.84、高台 1.29、深林 0.78、遺跡 0.86、星光坡 0.88（兩次平均）。節奏：Lv.10 約 2.5 時、Lv.22 約 1 天、Lv.30 約 3 天；路線林道→高台→深林→遺跡→星光坡。
- 期間修掉的問題：L1 逐刀比對被「中途撿到武器」的運氣淹沒（改為配置先拿該圖最好武器）；即時戰鬥技能吃光 MP 讓增益斷掉（預留 MP）；城鎮 NPC 超出畫面（縮短城鎮）；換圖殘留傷害數字。
- 驗證（本次新跑）：`godot --headless --import` 無錯誤；`test_idle_sim.gd` L1 通過（4 種配置的擊殺／經驗差 0.3～1.6%、藥水 18 vs 17／111 vs 110／356 vs 353／107 vs 103、技能使用率 58 vs 58%／95 vs 97%）；`test_hunt_field.gd` L2 通過（五張狩獵場即時 vs 結算差 0～7%；城鎮、商店、轉職、技能、手動攻擊 frame、陣亡回營地、三種離線報告）；xvfb 截圖 11 張已目視主要幾張（城鎮、地圖、技能、商店、手動）；`test_camp.gd`、`test_ridge_run.gd` 在 60／144 FPS 通過；網頁版重新建置（pck 6.47 MB、不含 HAR），無頭 Chromium 手機橫向／直向 0 錯誤。
- 未驗證：手機真機（使用者決定先不做）；手動操作的手感（需要真人試玩）；打擊感的主觀感受。
- 工作區：全部未 commit、未 push。

## 2026-11-30（三）｜master｜藥水偏差、平衡、配點計畫、網頁版（未 commit）

- 使用者：「建議也修，繼續照著 spec 做」。依 spec 第 11 節完成：藥水偏差、經驗平衡、配點計畫、高台校準、字型、網頁匯出。
- 藥水：`kill_rate()` 的 `hp_per_kill` 改用反射隨機遊走公式 μ/(1−e^(−2μD/σ²))（`hit_moments()` 提供每刀傷害的一、二階矩）。L1 改成 6 個種子的逐刀模擬平均（`_per_kill_hour()`），每次挨打之間平均補回血。
- 平衡：`xp_to_next` = round(11·Lv³)+4。調參腳本放在 scratchpad（不入庫），結果：Lv.5 約 12 分、Lv.10 約 2.4 時、Lv.15 約 9.5 時、Lv.20 約 27 時。
- 配點：存檔 v3（`ap`、`plan`＋v2 遷移）；每級 5 AP，`apply_plan()`（DEX 目標＋其餘 str／dex／keep）、`allocate()`。HUD 新增「能力」按鈕（有 AP 時顯示 +N）與 StatsOverlay（手動 +1、自動開關、DEX 目標 ±5、剩餘去向）。
- 校準：高台草原 `walk` 0.45（L2 以 Lv.8、鐵劍實測，避免中途撿到武器）；林道 0.7。
- 字型：先前從 one-more-rock 複製的 NotoSansTC.ttf 是子集，缺「菇」「・」等字。改為 `art_src/fonts/NotoSansCJKtc-Medium.otf`（原檔，`.gdignore`）裁成 `assets/fonts/NotoSansTC.otf`（3.6 MB，MSDF）；授權 `assets/fonts/Noto-LICENSE`。L2 加 `font_check`。網頁版方向提示原本是方塊字：改在 `_enter_tree` 設 `ThemeDB.fallback_font`，並直接覆寫提示標籤的字型與字級。
- 網頁：新增 `export_presets.cfg`（排除 HAR placeholder、測試、工具、截圖、art_src、kit 特效庫）；`build/` 已 gitignore。`build_web.sh` 結果：pck 6.42 MB、zip 15 MB；確認 pck 內沒有 `placeholder_har`。
- 驗證（本次新跑）：`test_idle_sim.gd` L1 通過（擊殺／經驗差 1.4～4.9%，藥水 23 vs 22.5、157 vs 157.8，24h 約 2～4 ms）；`test_hunt_field.gd` L2 連跑多次通過（林道差 1～7%、高台差 0～10%；含能力畫面與字形）；`test_camp.gd`、`test_ridge_run.gd` 在 60／144 FPS 通過；xvfb 截圖 `captures/hunt-stats.png` 等已目視；網頁版以無頭 Chromium 模擬 Android：橫向 844×390 約 19 秒載入、0 個 console 錯誤、觸控開背包成功，直向顯示正確中文的轉向提示。
- 未驗證：手機真機（需使用者）、itch.io 上傳（未做，待使用者決定）、真實 GPU 下的幀率。
- 工作區：全部未 commit、未 push。

## 2026-11-30（二）｜master｜奇幻 UI、HP／藥水／死亡、平台、傷害數字（未 commit）

- 依使用者要求：UI 直接用 godot-ui 並符合其 UI 標準；做玩家血量、藥水、死亡、平台（不做梯子）；傷害數字跳動；「可能不要用像素風」先把 UI 改成非像素，場景畫風待定。規格與待辦清單寫在 `docs/parallex/spec.md`（使用者要求，保留原始需求原文）。
- 畫面：狩獵場執行時改 `canvas_items` 1440×810＋expand；世界移進 `SubViewport`（480×270 原生渲染、×3），因為 Camera2D 縮放 3 倍時 Parallax2D 各層錯位（已記 LESSONS）。`camera_rig.gd` 一度加的 `base_zoom` 已移除，回到原樣。
- UI：從 godot-ui 複製 `fantasy_theme.tres`（加 Noto Sans TC 字型）、`fantasy_button.tscn`、`fantasy_slot.tscn`、`juicy_button.gd`、Kenney 面板與音效、MorbidEmber 道具圖（含授權檔）。HUD：狀態面板（等級 TweenOnce、HP／EXP 條補間、楓幣 TweenOnce）、地圖面板（每小時經驗與藥水）、從中心彈出的提示、紅藥水快捷格、三個 JuicyButton；背包／離線收益／倒下三個覆蓋層（遮罩 0.3／0.6／0.6、Panel 從中心長出、Rows 依序出場、開關音效、領取與購買 Burst）。舊的像素主題 `hunt_theme.tres` 與 `art/Cubic11.ttf` 已刪除。
- 規則（`idle_sim.gd`，存檔 v2＋`migrate()`）：HP 與回血、怪物每 1.8 秒反擊、5% 暴擊 ×1.5、自動喝水（<40%）與手動喝水、買藥水、死亡扣 10% 本級經驗、復活；`settle()` 會扣藥水，藥水用完會在離線中陣亡；期望刀數改用更新理論修正。
- 平台：兩座單向平台（第 2 層，高 62px），自動走位會二段跳上去、`drop_down()` 往下穿、走出邊緣；9 個重生點地面與平台交錯。`player.gd` 加 `request_jump()`、`can_air_jump()`、`drop_down()`、`set_downed()`（倒地以腳底為軸，抬高半個身寬）。
- 傷害數字：UI 座標、每幀跟著世界錨點；放大衝入→上彈→彈跳落回→停留→上飄淡出；暴擊、受傷、回血、經驗、楓幣、LEVEL UP 七種樣式；同一隻怪 0.5 秒內往上疊層。
- 校準：林道 `walk` 0.7（平台版實測）；高台草原 1.1 未實測。
- 驗證（本次新跑）：`godot --headless --import` 無錯誤；`test_idle_sim.gd` L1 通過（結算 vs 逐刀 1 小時擊殺差 0.6～4.9%；藥水：林道 5 vs 4，高台 Lv.5 44 vs 51，已知偏差，門檻 30%；離線陣亡；24h 約 5～7 ms）；`test_hunt_field.gd` L2 通過（實掛 3 分鐘 vs 結算差 0～6%；上平台、下平台、怪物反擊、藥水格、地圖鎖、背包與購買、1 HP 無藥陣亡、倒地停止、復活、暫停、2 小時離線報告、離線陣亡後先報告再倒下畫面）；xvfb 截圖 `captures/hunt-{field,bag,death,report}.png` 已目視（不提交）；回歸 `test_camp.gd` 與 `test_ridge_run.gd` 在 60／144 FPS 皆通過。
- 未驗證：手機真機、網頁匯出、Noto Sans TC 字形覆蓋（尚未跑 font_check）、倒地姿勢只在地面看過一次。
- 下一步：見 spec 第 11 節「尚未做」；建議先做數值平衡與藥水偏差，再做配點計畫與網頁匯出上手機。
- 工作區：上述檔案未 commit、未 push。

## 2026-11-30｜master｜放置狩獵場（第一個可玩切片，未 commit）

- 依使用者決定：橫向、在 parallax-camp 內做、先單機＋結算模組。F5 主場景改為 `scenes/hunt_field.tscn`；營地與 Ridge Run 保留。
- 完成：`scripts/idle_sim.gd`（傷害公式、經驗曲線、掉落、升級自動配點、武器自動換裝、`settle()` 結算式離線收益，24h 上限）；狩獵場自動打怪、每人獨立的 9 個重生點、傷害與經驗數字、揮擊、受擊與死亡動畫、HUD（等級、經驗條、楓幣、地圖、每小時經驗、自動／換地圖／背包按鈕、安全邊距）、離線收益面板、每 10 秒與切到背景時存檔（`user://hunt.json`，atomic_file）、兩張地圖、方向提示（kit orientation_guard）。
- 產生器 `tools/build_hunt.gd` 已套用（mob、damage_number、hunt_theme、hunt_field）。`player.gd` 加 `auto_drive`／`drive`／`face()`；`sfx.gd` 加 hit／kill／coin／levelup。
- Placeholder：`art/placeholder_har/`（楓之谷 HAR 素材，整目錄 gitignore）與 `captures/hunt-field.png`（含這些素材，gitignore）。字型 `art/Cubic11.ttf` 完整版，已關反鋸齒。
- 驗證（本次新跑）：`godot --headless --import` 無錯誤；`test_idle_sim.gd` L1 通過（結算 vs 逐刀 1 小時擊殺與經驗差 3.9～4.5%，同等級；24h 結算 2.6 ms）；`test_hunt_field.gd` L2 通過（實際掛機 3 分鐘 vs 結算差 6～10%，門檻 15%；地圖鎖、背包、暫停、2 小時離線報告與領取）；xvfb 截圖 `captures/hunt-field.png` 已目視檢查；回歸 `test_camp.gd`（60 FPS）與 `test_ridge_run.gd`（60 FPS）通過。144 FPS 未重跑。
- 已知限制：見 README「尚未做」。高台草原的 `walk` 校準值未實測；升級偏快未平衡；網頁匯出、F1 開發面板、手機真機都還沒做。
- 下一步建議：玩家 HP／藥水／死亡、配點計畫、平台與梯子的自動走位、正式怪物美術（需使用者決定 AI 生圖方式）、網頁匯出到手機實測。
- 工作區：上述檔案未 commit、未 push；`project.godot` 主場景與手機方向設定已改。

## 2026-11-25｜master｜旅人比例與跑步腳底

- 旅人待機由約 48 px 縮為 40–41 px，圖集維持 64×64 格與腳底錨點。縮小試驗道旗幟與營地架子，沿用現有平台碰撞。
- 舊版全速每格移動約 12.5 px，鞋底後退幅度偏小，造成滑行。新版用 40 格跑步，實際地面位移每 2 px 換影格，圖像局部補償格間的剩餘位移。
- Godot 匯入無錯誤。跑道 L2 在 60、144 FPS 各通過 24 項。左右跑步各取 17 個連續接地樣本，鞋底最大漂移皆為 1.00 px。營地 142 項回歸及離屏比對通過，跑道離屏 25 項通過。
- [實際跑步 GIF](captures/run-footplants.gif) 與場景截圖已更新。使用者已確認腳底滑行修正。未 push。

## 2026-11-25｜master｜分件旅人與跑跳試驗道

- 重畫旅人，參考 LPC 的分件方式。八個圖層輸出可編輯的 OpenRaster 原稿與遊戲圖集。待機四格呼吸、跑步八格交換跨步，跑步輪廓高度 47–48 px，待機 48–49 px。空中由實際速度切上升、到頂、下落，二段跳當下回到上升姿勢。
- F5 進原創平台關卡 Ridge Run，從平地、短缺口、台階到二段跳高台。按住跳得較高，短按小跳，支援離地寬限與跳躍緩衝。中途檢查點、跌落回復、終點與 R 重跑已接入。森林營地從 `scenes/camp.tscn` 按 F6。
- `godot --headless --import` 無錯誤，主場景可正常啟動。跑圖 L2 在 60、144 FPS 各 21 項通過，包含走完整張地圖、兩種跳高、動畫順序、檢查點和重新開始。營地回歸 142 項通過。
- Xvfb 離屏實際跑完整關，共 22 項含二段跳截圖。驗證 OpenRaster 八層、縮圖和遊戲圖集一致。待使用者試玩評估奔跑與跳躍手感。未 commit、未 push。

