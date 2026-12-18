Method: design review only (detector not applicable, native platform)

# Levi Strongest — Impeccable UI Critique Report

- **審查日期**：2026-12-15
- **審查對象**：`prototypes/levi-strongest` 戰鬥 HUD 與專案 UI 主題
- **審查證據**：
  - 實機截圖：`docs/previews/relay.png`
  - 場景與主題：`scenes/hud.tscn`、`scenes/choice_card.tscn`、`scenes/spin_cut_in.tscn`、`scenes/float_text.tscn`、`tools/build_theme.gd`
  - 腳本與設計：`scripts/hud.gd`、`scripts/hearts.gd`、`scripts/gear_gauge.gd`、`scripts/skill_button.gd`、`scenes/DESIGN.md`
- **目標方向**：去除「卡通休閒手遊（Archero）」味，轉向《進擊的巨人》調查兵團／立體機動裝置的冷峻軍武風格。

---

## Design Health Score

| # | Heuristic | Score | Key Issue |
|---|---|---:|---|
| 1 | Visibility of System Status | 2 | 瓦斯／刀刃計量缺刻度辨識，空中改線窗口無冷靜的 HUD 進度讀條（`F5, F7 -> 3`） |
| 2 | Match System / Real World | 1 | 專案 Theme 直接照 Archero 卡通手遊設計，紅愛心＋粉圓體＋果凍按鈕與進擊的巨人世界觀徹底背離（`F1, F2 -> 3`） |
| 3 | User Control and Freedom | 3 | 暫停／視角切換／離開完整且有焦點管理，僅缺單手快速觸達與手把/鍵盤提示 |
| 4 | Consistency and Standards | 1 | 同畫面混雜 5 套視覺語言（卡通紅愛心、扁平像素條、嫩綠 Lv、粗黑邊文字、深藍圓角按鈕）（`F1, F4 -> 3`） |
| 5 | Error Prevention | 2 | `SkillButton` 禁用防誤觸正確，但中央巨大 `Banner`（`y=154..245`）在空中改線關鍵瞬間遮擋前方巨人視線（`F3 -> 3`） |
| 6 | Recognition Rather Than Recall | 2 | `gear_gauge.gd` 用純色小矩形與白豎線代表氣瓶與備用刀刃，縮圖下幾乎無法直覺辨識（`F5 -> 3`） |
| 7 | Flexibility and Efficiency | 2 | 右下 `SkillButton` 符合拇指區，但右上 `PauseButton` 過高且無鍵盤快捷鍵標示（`F8 -> 3`） |
| 8 | Aesthetic and Minimalist Design | 1 | 7–8px 粗黑描邊、高飽和糖果色與中央巨字造成高度視覺噪音，壓過巨木之森 3D 氛圍（`F1, F2, F3 -> 3`） |
| 9 | Error Recovery | n/a | 戰鬥 HUD 無表單或資料輸入錯誤流程 |
| 10 | Help and Documentation | n/a | 純動作戰鬥介面以場內微提示取代說明文件 |
| **Total** | | **14 / 32** | **Poor（43.8%）— 需要視覺系統級重設計，不宜只做局部 Polish** |

---

## Design Specificity Verdict

- **LLM Assessment**：**完全類別可互換（Category-interchangeable），甚至與題材相斥。** 遮掉 3D 巨木之森與巨人模型，單看 `relay.png` 的 UI 與 `tools/build_theme.gd`（註解明寫 `Archero-like look: chunky rounded buttons...`），任何人都會以為這是一款 Q 版弓箭手或割草休閒手遊。五顆亮紅高光愛心、粉圓體（`jf-openhuninn-2.1.ttf`）、胖圓體數字（`LilitaOne-Regular.ttf`）、18–22px 大圓角果凍按鈕與 7–8px 粗黑描邊，徹底消滅了「里維兵長在巨木之森高速搏命斬殺巨人」的冷峻、金屬感與壓迫感。
- **Deterministic Scan**：`not applicable (native platform)`（Godot `.tscn` / `.gd` 不適用 Web DOM detector）。
- **Visual Overlays**：`not applicable (native platform)`，以實機截圖 `docs/previews/relay.png` 與 `.tscn`/`.gd` 原始碼作為一級證據。

---

## Overall Impression

3D 巨木之森的霧氣層次、地面投影與鋼索軌道其實已經有不錯的電影感與空間深度，但**整層 HUD 像貼了一張 2019 年休閒手遊的貼紙在上面**。最大機會不在「微調間距」，而在**把整套 UI 視覺語言從 Archero 卡通休閒系統，一次切換為「調查兵團軍用儀表／冷鋼羊皮紙」系統**——只要換掉字體、去圓角改切角、壓低飽和度並把血量／瓦斯／刀刃整合成一塊立體機動裝置儀表，整體質感會立刻跳級。

---

## What's Working

1. **核心資訊沒有過度氾濫**：畫面上沒有塞滿小地圖、聊天室、活動紅點或十幾個技能格，基礎結構（左上狀態、右上關卡/暫停、右下大招）本身是乾淨的直式動作框架。
2. **右下角 `SkillButton` 互動邊界正確**：`scripts/skill_button.gd` 將按鈕放在單手拇指區，能量未滿或落地時 `disabled = not can_use`，且作為 UI 攔截點擊不會誤觸底層發射。
3. **Scene 組織與節點職責清楚**：`scenes/hud.tscn` 採用 `%唯一名稱` 與 signal 轉發，`scripts/hud.gd` 不偷藏戰鬥邏輯，後續換皮改造風險低。

---

## Priority Issues

### [F1 · P1] 專案 Theme 鎖死在 Archero 卡通休閒手遊系統
- **Where**：`tools/build_theme.gd:2-55`、`assets/fonts/jf-openhuninn-2.1.ttf`、`assets/fonts/LilitaOne-Regular.ttf`
- **What**：全專案預設字體使用圓潤可愛的粉圓體（`jf-openhuninn`），傷害數字用胖圓體（`LilitaOne`）；所有面板與按鈕採 `corner_radius = 18..22`、`border_width_bottom = 8` 果凍厚底、糖果藍/黃/綠/紅配色，以及全面 `outline_size = 7` 粗黑描邊。
- **Why it matters**：這是整款遊戲「看起來很卡通手遊」的根源。任何局部微調都蓋不過全域 Theme 的圓體字與果凍幾何。
- **Fix**：重設 `tools/build_theme.gd` 與 `assets/ui/theme.tres`：
  - 字體改為**銳利明朝／宋體或冷峻窄無襯線體**（如思源宋體 Noto Serif TC / 思源黑體 Medium + 英文/數字用 Oswald / Cinzel / Condensed 軍用等寬數字），全面棄用粉圓體與 `LilitaOne`。
  - 幾何語言改為**0–2px 極小圓角或 45° 斜切角（軍牌／鐵板感）**，移除 8px 底部果凍厚邊，改用 1–2px 細金屬線框（`#8C7A5B` 舊銅金／`#6E7B73` 冷鋼灰）配深墨底（`#121614` @ 82%）。
  - 取消全域 7px 粗黑描邊，改以**深色半透明軍用底板（backing plate）＋ 1px 銳利陰影**確保對比度。
- **Suggested command**：`/impeccable bolder`（先立新視覺系統）→ `/impeccable typeset` → `/impeccable colorize`

### [F2 · P1] 血量使用卡通亮紅愛心，與調查兵團／立體機動世界觀嚴重衝突
- **Where**：`scenes/hud.tscn:64-74`、`scripts/hearts.gd:1-27`、`assets/art/icons/heart.png`、`relay.png` 左上角
- **What**：左上角並排 5 顆高光漸層大紅愛心，視覺風格偏向兒童向／休閒動作遊戲。
- **Why it matters**：玩家第一眼掃左上角就立刻被拉出《進擊的巨人》的緊張沉浸感；且空心愛心用 `Color(0.15, 0.12, 0.2, 0.75)` 壓暗，在深林背景下剩餘格數辨識度差。
- **Fix**：將愛心替換為**進擊的巨人語彙的生存格（5 格銳利菱形／斜切軍用裝甲格或徽章血條）**，滿格用壓抑的**暗緋紅／赤鐵色（`#A62B2B`）配細金屬邊**，損血格改為深炭空槽配斜線紋理，扣血瞬間帶短暫金屬閃白與裂紋回饋。
- **Suggested command**：`/impeccable colorize` + `/impeccable polish`

### [F3 · P1] 中央教學橫幅與浮動連斬字過度肥大且遮擋空中改線視線
- **Where**：`scenes/hud.tscn:129-145`（`Banner` `font_size=36`, `outline_size=8`, `offset_top=154..245`）、`scenes/float_text.tscn:9-16`、`relay.png` 中央偏上
- **What**：空中改線窗口開啟時，`Banner` 以 36px 粉圓體＋8px 黑邊的「按住拖曳，放開改線」直接壓在畫面正上方 1/3 處；同時下方又有粗黑邊「2 連斬！」與橙黃漸層卡通傷害字 `23`、`25`，三層粗描邊文字疊在遠處巨人與鋼索路徑上。
- **Why it matters**：`DESIGN.md` 的核心樂趣是「慢動作開窗 → 觀察第三隻巨人位置 → 拖曳改線連斬」。橫幅壓在視線正中直接干擾空間判斷，且粗描邊白/黃字把電影感慢動作降格成新手教學彈窗。
- **Fix**：
  - 改線提示從大字 `Banner` 降級為**緊貼頂部或底部的細長戰術條（`16–18px` 銳利字 + 細橫線 + 兩側短線裝飾 + 窗口剩餘時間收縮細條）**，不壓在巨人所在的中央視野。
  - 「2 連斬！」與傷害數字改為**極細銳利數字＋輕微斜體＋速度感淡出**（暗金／冷銀白，爆擊後頸才點燃暗赤紅），去掉厚重白/黑卡通外框。
- **Suggested command**：`/impeccable distill` + `/impeccable layout`

### [F4 · P1] 頂部 HUD 缺乏群組架構，五種元素各自漂浮且風格分裂
- **Where**：`scenes/hud.tscn:64-189`、`relay.png` 頂部全寬
- **What**：頂部同時散落 `RunExp`（最頂端 5px 嫩綠細條）、`Hearts`（紅愛心）、`RunLevel`（嫩綠 `Lv 1` 貼在愛心右邊無容器）、`Gear`（淺藍條 + 白灰條 + 4 白格）、`StageLabel`（靠右白字黑邊）與 `PauseButton`（14px 圓角深藍方塊）。每個元素字色、邊框、圓角、對齊基準都不一致。
- **Why it matters**：違反 Cognitive Load 的 Grouping 與 Visual Hierarchy，玩家視線需要在 6 個互無視覺關聯的零件間跳躍，整體顯得拼湊廉價。
- **Fix**：將頂部收斂為**兩個對稱的軍用戰術群組**：
  - **左上「立體機動狀態模組」**：用一張極薄的斜切深墨半透明背板（或細金屬 L 型角框）把「生存格 + 瓦斯壓力條 + 刀刃耐久/備用刃槽 + 階級 `LV.01`（改成暗金/冷銀等寬字，拔掉嫩綠）」整合為單一儀表區塊。
  - **右上「作戰資訊模組」**：將「巨木之森｜第 2 章 01/10」與斜切金屬暫停鍵（`||` 改細線軍用圖示，去圓角深藍底）對齊在同一條水平基線上。
- **Suggested command**：`/impeccable layout` + `/impeccable quieter`

### [F5 · P2] 瓦斯與刀刃圖示過於簡陋，且缺乏立體機動裝置的機械辨識度
- **Where**：`scripts/gear_gauge.gd:26-44`、`relay.png` 左上第二、三排
- **What**：瓦斯圖示只畫了一個 `8×12` 實心淺藍小方塊（`draw_rect(Rect2(0, 2, 8, 12))`），刀刃只畫了 4 點梯形，備用刀刃是 4 條無框小白豎線。在 540×960 實機畫面上，玩家很難一眼辨識上下兩條分別是瓦斯壓力與刀刃鋒利度。
- **Why it matters**：瓦斯耗盡與刀刃鈍化是《進擊的巨人》立體機動戰鬥最具特色的資源張力，但現在看起來像兩條無名雜條。
- **Fix**：
  - 瓦斯條：加入**鋼瓶噴嘴剪影＋壓力刻度細格（每 25% 一道深縫）**，配色改為**冷鋼青白（`#B8D4D8`）**，低於 20% 轉**鏽橘警訊（`#D96B38`）**並加上清晰小底框。
  - 刀刃條：改為**帶斜尖的單刃長條（模擬超硬質鋼刀片）**，右側備用刀刃做成**傾斜平行的 4 格刀槽（空槽留細框，剩餘填冷銀）**，一看就是立體機動刀匣。
- **Suggested command**：`/impeccable polish`

### [F6 · P2] `SkillButton` 與 `SpinCutIn` 視覺過於卡通，且每幀無條件重繪
- **Where**：`scripts/skill_button.gd:24-40`、`scenes/spin_cut_in.tscn:51-112`、`relay.png` 右下角
- **What**：
  1. 右下角技能鈕使用圓形半透明底 + 8px 粗淺藍弧 + 卡通藍色雙刃圖示 `spin.png`，與進擊的巨人調查兵團美學不合；
  2. `skill_button.gd:24-26` 的 `_process()` 每幀無條件呼叫 `queue_redraw()`，即使能量未變且按鈕未就緒仍持續重繪（Godot Audit 效能缺失）；
  3. `spin_cut_in.tscn` 用 76px 粉圓體 + 14px 紅棕粗描邊「迴旋斬」＋鮮黃上下邊線，非常像卡通動漫免洗手遊大招橫幅。
- **Fix**：
  - 技能鈕改為**雙環金屬羅盤／斜切八角軍章外框**，充能弧改細（3–4px 冷銀／就緒時轉暗金微脈動），中央替換為線條銳利的單色雙刃／自由之翼剪影圖示。
  - `_process()` 改為僅在 `usable` 脈動時 `queue_redraw()`，其餘狀態在 `show_energy()` 數值變動時才重繪。
  - `SpinCutIn` 改為**黑墨斜切刀痕條 + 極細冷銀／暗金斬線 + 銳利宋體「迴旋斬」**（去 14px 卡通紅描邊）。
- **Suggested command**：`/impeccable optimize` + `/impeccable animate`

---

## Persona Red Flags

1. **高速動作老手 "Alex"（追求流暢連斬與零干擾視野）**：
   - 在慢動作空中改線瞬間，中央 `Banner`（「按住拖曳，放開改線」）與大號「2 連斬！」直接佔據畫面正中，強迫視線穿過文字才能鎖定第三隻巨人。
   - 右上角沒有鍵盤/快捷鍵提示，且缺乏明確的連斬窗口倒數條，只能憑感覺猜窗口何時關閉。
2. **首次進場玩家 "Jordan"（第一次玩、對系統不熟）**：
   - 左上角 `gear_gauge.gd` 的兩條橫條（藍條、白條）與 4 根小白豎線沒有文字標籤也沒有可辨識圖示，根本看不懂哪條是瓦斯、哪條是刀刃耐久。
   - 頂部 5px 嫩綠 `RunExp` 細條幾乎貼在螢幕邊緣，與 `Lv 1` 距離過遠，不容易建立因果連結。
3. **單手直式玩家 "Casey"（拇指操作、重視沉浸感）**：
   - 看到 5 顆亮紅卡通愛心與 Archero 圓角按鈕，第一秒的題材信任感就崩塌（期待《進擊的巨人》的冷峻爽感，體感卻像休閒割草小遊戲）。

---

## Cognitive Load Assessment

- **失敗項（4 / 8 — High Cognitive Load）**：
  - ❌ **Single focus**：改線慢動作時中央大字橫幅與連斬字同時搶焦點。
  - ❌ **Grouping**：左上血量、Lv、瓦斯、刀刃、頂部經驗條沒有視覺群組邊界。
  - ❌ **Visual hierarchy**：8px 粗黑邊讓所有文字（Lv、關卡名、提示、連斬、傷害字）幾乎同等刺眼，缺乏主次落差。
  - ❌ **Recognition**：瓦斯與刀刃小方塊/白豎線無法一眼辨識含義。
- **通過項（4 / 8）**：Chunking（主要區塊數 ≤4）、One thing at a time、Minimal choices（戰鬥中只有滑動改線與大招按鈕）、Working memory。

---

## 進擊的巨人（AoT）風格改造藍圖

如果要把 `levi-strongest` 從「Archero 卡通手遊」徹底轉成《進擊的巨人》風格，建議先鎖定這 5 條設計規格，再動手改 `theme.tres` 與 `hud.tscn`：

| 層面 | 現狀（Archero 卡通風） | 目標（進擊的巨人・調查兵團風） |
|---|---|---|
| **色票（Palette）** | 糖果藍 `#458CF2`、亮黃 `#FFBD29`、嫩綠 `#6CE04C`、亮紅愛心 | **調查兵團深綠** `#263B2D`、**冷鋼鐵灰** `#171C1A`、**舊羊皮紙米白** `#E6DEC8`、**古銅金** `#B89B5E`、**暗緋紅（血／後頸爆擊）** `#9E2A2B` |
| **字體（Typography）** | `jf-openhuninn` 粉圓體 + `LilitaOne` 胖圓字 | 中文改**思源宋體（Noto Serif TC Bold/SemiBold）**或銳利黑體；數字與等級改**窄高冷峻無襯線／軍用等寬數字** |
| **邊框與幾何（Shape）** | 18–22px 大圓角 + 8px 果凍厚底邊 | **0–2px 極小圓角或 45° 斜切角** + 1–2px 細金屬/羊皮紙邊框 + 四角軍用瞄準細線 |
| **描邊與對比（Contrast）** | 全域 7–8px 純黑粗描邊 | **拔除粗黑描邊**，改用深墨半透明背板（`#101412` @ 75–85%）＋ 1px 銳利投影 |
| **核心 HUD 語彙** | 紅愛心 + 兩條平色條 + 圓形雙刃鈕 | **斜切生存裝甲格** + **刻度瓦斯鋼瓶表** + **超硬質鋼刀片耐久與斜插刀匣** + **金屬羅盤大招鈕** |

---

## All Findings（共 8 項）

| ID | P | H | Where | What | Fix |
|---|---|---|---|---|---|
| F1 | P1 | H2, H4, H8 | `tools/build_theme.gd:15-55` | 全域 Theme 採用 Archero 卡通圓角、糖果色、粉圓體與 7px 粗黑描邊 | 重建 AoT 軍武 Theme：換銳利宋體/黑體、0–2px 切角、冷鋼羊皮紙色票、去粗描邊 |
| F2 | P1 | H2, H8 | `scripts/hearts.gd:1-27`, `assets/art/icons/heart.png` | 血量使用亮紅高光卡通愛心，空心辨識度低且嚴重出戲 | 改為 5 格斜切暗緋紅生存格／裝甲格，空槽用深炭細框＋斜紋 |
| F3 | P1 | H5, H8 | `scenes/hud.tscn:129-145`, `scenes/float_text.tscn:9-16` | 中央 36px 粗描邊 `Banner` 與連斬字遮擋空中改線視線 | 改為頂/底細長戰術提示條＋窗口收縮細線；連斬與傷害字去厚框改銳利字 |
| F4 | P1 | H4, H8 | `scenes/hud.tscn:64-189` | 頂部 6 個 HUD 零件各自漂浮，色票、圓角與對齊基準分裂 | 收斂為左上「立體機動儀表組」與右上「作戰資訊＋細線暫停鈕」兩大對稱群組 |
| F5 | P2 | H1, H6 | `scripts/gear_gauge.gd:26-44` | 瓦斯與刀刃僅用小矩形與無框白豎線，縮圖難辨識 | 加入鋼瓶噴嘴/刀片剪影、壓力刻度縫、斜插刀匣空槽框 |
| F6 | P2 | H2, H8 | `scripts/skill_button.gd:24-40`, `scenes/spin_cut_in.tscn:51-112` | 大招鈕與切入橫幅偏卡通手遊，且 `_process` 每幀無條件 `queue_redraw()` | 改金屬羅盤外框＋黑墨刀痕切入條；僅在脈動或數值變更時重繪 |
| F7 | P2 | H1 | `scenes/hud.tscn:87-99`, `scripts/hud.gd:64-68` | 空中改線窗口缺少明確的剩餘時間視覺條；低瓦斯 `LowGas` 無底框且座標貼死 | 在戰術提示條加入窗口倒數細線；為低瓦斯加上暗紅底板與脈動警告 |
| F8 | P3 | H7 | `scenes/hud.tscn:116-128` | `PauseButton` 位於最右上角圓角藍框，缺乏鍵盤快捷鍵提示（如 `ESC`） | 融入右上作戰群組改細線金屬框，桌面版補極小 `ESC` 提示 |

---

## Run Notes

- 本次為 Godot Native 路徑審查（不執行 Web `impeccable detect` 與瀏覽器 live-server overlay）。
- 目前實機截圖僅涵蓋戰鬥中改線畫面（`docs/previews/relay.png`）；主選單（`hub.tscn`）、選技能卡片（`choice_card.tscn`）與天賦樹（`talent_tree.tscn`）係依 `.tscn` 與 `tools/build_theme.gd` 推論，建議下一輪改造後補齊 3 張實機截圖（戰鬥中、三選一卡片、主選單）一併複審。
- 本次為 `levi-strongest` 首次 UI Critique，尚無歷史分數趨勢。
