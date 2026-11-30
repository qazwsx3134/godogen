# parallax-camp 進度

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

