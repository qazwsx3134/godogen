# 森林營地 · Parallax Camp

## 浮城鐘記

暴擊與擊殺的震動跟隨攻擊方向，連擊達 2 次及跨越每 5 次時強調計數。金幣、一般材料和稀有物的提示音在圖示抵達角色時播放。可在 `scenes/hunt_field.tscn` 的 CameraRig 勾選 `reduced_motion` 關閉鏡頭衝擊、連擊特效及掉落物飛行。

[狩獵畫面](docs/previews/trail.png) · [角色狀態](docs/previews/profile.png) · [手冊](docs/previews/chronicle.png)

HUD 版面參考手遊：左上是頭像（等級徽章）、職業與 HP／MP 條；右上角只有一顆選單鈕，展開後列出地圖、手冊、技能、狀態、背包，其下是樓層、守層者進度與楓幣；畫面最底是全寬的 Base／Job 經驗條；左下搖桿、右下大「攻擊」鈕，周圍依序是三個技能格、跳、自動，以及紅藍藥水。編輯 `scenes/hunt_field.tscn` 的 `Hud/Ui/Safe/Column/Top/Status`（頭像與條）、`Top/TopRight`（選單與地圖資訊）、`ExpStrip`（經驗條）、`ManualControls/Cluster`（右下按鈕座標）；顏色與圓鈕樣式在 `scenes/fantasy_theme.tres` 的 `HudRound`、`HudAttack`、`HudHpBar`、`HudMpBar`、`HudExpBar`、`HudJobBar`。「選單 → 狀態」仍可看完整數值。

五張野外地圖各有一位守層者。在該層擊殺怪物充能至 100，從「手冊 → 區域首領」召喚。首次擊敗會點亮遠景中對應的鐘樓。村民與「手冊 → 營地委託」記錄尚未完成的最早章節，五層完成後可讀到結局。World/BellCity 的視差與位置可在場景調整，故事與遠景繪製在 `scripts/field/bell_city.gd`。已存的首領勝場直接計入。首勝也會在營地委託頁留下商隊線索，依樓層順序排列。跨層敘事設計參考 [SAO 100 Floors 的長線規劃](https://github.com/waterdolphinkiller/sao-100-floors/blob/main/lore/CROSS_FLOOR_THREADS.md)，本作使用原創商隊故事。

### 藍殼蝸王首勝練習

蝸牛小徑的第一次召喚收取 100 充能，並把 `journal.trail_retry` 寫入存檔；此後即使離圖、戰敗或重新載入，也能零充能免費重試，直到第一次勝利。首勝會清除資格並恢復每次 100 的正常收費；其他四張地圖每次召喚都收 100。首層首領存活時維持自動攻擊，但移動、跳躍與閃避交給玩家；擊殺、死亡或換圖會恢復召喚前的自動／手動模式。兩種可辨識預警位於 `scenes/boss/ground_wave.tscn` 與 `scenes/boss/impact_zone.tscn`，協調器為 `scenes/boss/boss_patterns.tscn`。

## 狩獵場的移動與拾取

- 擊殺當下結算經驗與擊殺數。原掉落表決定楓幣和物品，離線結算沿用原規則。場上物品落地後，玩家進入水平半徑 82、垂直半徑 42 的橢圓範圍就會拾取。滿袋時保留未收下的物品，每秒重試。地上物品最多保留 120 秒，切換地圖或離開遊戲會清除。
- 狩獵場的 Player 速度為每秒 114 個世界像素，加速和煞車在 `scenes/hunt_field.tscn` 調整。HAR 角色每走 8 個像素更換姿勢，依碰撞後位移補償鞋底，軀幹持續移動。用 `godot --headless --fixed-fps 60 -s tests/test_pickup_stride.gd` 檢查左右移動、轉向、煞車、遠距離掉落和滿袋重試。
- 七張地圖的單向平台共用 `scenes/maps/earth_shelf.tres`，透過 `shaders/earth_shelf.gdshader` 切出不規則的草緣與土層。碰撞面與草緣跟隨 Shelf 節點。攻擊的刀弧與命中亮光使用本機 HAR 的 basic-v283 圖片，缺圖時仍會播放程式繪製的效果。

## 村莊與野外

「地圖」可前往弓箭手村，Lv.3 開放魔法森林村。點角色或名牌開啟對話，向米露、夏梨買賣或找艾文、洛恩轉職。村裡只留搖桿、跳和右上選單（地圖、手冊、技能、狀態、背包都在選單裡）。野外右下可直接切換自動、施放技能及喝藥。Esc 可返回或開合選單。選單項目順序在 `scenes/hunt_field.tscn` 的 `Top/TopRight/MenuRow/MenuItems` 調整。村外蝸牛小徑、高台草原、菇菇深林、枯木遺跡分別在 Lv.1、5、10、15 開放。星光坡保留夜景。

本機執行 `python3 tools/extract_landscapes.py` 再跑 `godot --headless --import`，從專案 HAR 提取 12 張景觀和 2 張攻擊特效 WebP 到 gitignored 的 `art/placeholder_har/`。僅作本機參考，缺圖時使用既有景觀。地圖為自訂編排，玩家與 NPC 使用 HAR 分件，製作方法見[角色管線與檢查圖](docs/CHARACTER_PIPELINE.md)。編輯 `scenes/maps/town.tscn`、`summit.tscn` 的 Npcs 及 Start，`landscape.tscn` 的 Peaks、Hills 控制視差。用 `godot --headless --max-fps 60 -s tests/test_villages.gd` 驗證切圖及名牌互動。

楓之谷式的橫向動作打寶與放置養成原型，手機橫拿優先。**完整規格見 [docs/parallex/spec.md](../../docs/parallex/spec.md)，現代化改版藍圖與稽核見 [REVIEW.md](REVIEW.md)**；本檔只寫怎麼跑與怎麼改。

F5 進**狩獵場**。目前版本完成 M3，存檔格式為 v8。

- 兩座村莊（含 `TownFire` 營火動態暖光）加上五張狩獵場，每張地圖邊界設有 `Waystone` 傳送碑；可從「地圖」選單或邊界石碑前往，等級不足的地圖會鎖住。
- 旅人隨時可切換「自動 ↔ 手動」：自動時走向最近的怪，必要時二段跳上平台或往下穿過平台攻擊；搖桿、攻擊、跳或技能格一碰就切成手動（提示「手動操作中」），按「自動」鈕再交還給掛機。手動時支援搖桿／鍵盤跑跳、穿平台、空中揮刀與跳躍閃避怪物重擊（跳躲顯示 `MISS`）。
- **普攻三連段**可在「技能」視窗編排。連按攻擊會預存下一次輸入，取消視窗一開就接下一段。自動掛機沿用排好的順序。MP 不足時該段改用普攻，有藍藥水時會按下一段的需求準備。
- 劍以 CastEffect/Front 的世界座標、角度和縮放判定刀光與怪物受擊圓的交集，刀弧內側留空。箭與法球沿飛行路徑判定，遇到實牆或地面會被擋下。多段爆發的後續衝擊停留在法球撞擊的位置。
- 打倒怪物後，楓幣、素材、藥水、卷軸與裝備會以**拋物線實體噴落地面（`loot_drop.tscn`，稀有掉落帶光柱），靠近才磁吸飛入角色**；同時累積**區域首領充能、怪物圖鑑與營地委託進度**（點「手冊」開啟三分頁 `FieldGuide`，充能滿可召喚區域首領、達成條件可領委託獎勵）。
- 採 RO 式 **Base 等級與 Job 職業等級雙軌制**。Base Lv.10 可在營地轉職為劍士、弓箭手或法師。Base Lv.30 可二轉為狂戰士或騎士、風行獵手、星紋術師。弓箭手與法師一轉取得職業武器，後續可在商店購買或從各圖拿到同系武器。
- 怪物分雜魚、標準、坦克、打手四種定位，攻擊方式分近戰、重擊（有預兆，可跳躲）、毒（持續扣血）、遠程（飛行彈，較遠就開打）（研究：`docs/research/maple-idle/monster-design-2026-12-01.md`）。
- 商店賣的裝備數值固定；怪物掉的裝備數值浮動（±12%），點擊背包裝備可開啟比較面板（穿戴、鎖定防賣、直接對備用裝強化），亦支援滿格半價自動折售素材開關。
- 開發模式下按 **F1** 可開啟 `godot-dev-panel` 開發者面板（快轉離線結算、+5 等、+楓幣、補滿首領充能、強制在身邊噴寶測試）。
- HP 低於 40% 自動喝紅藥水；MP 不夠放技能時自動喝藍藥水（可在背包關掉）。HP 歸零就倒下：扣經驗、停止打怪，按「回營地復活」。
- 每位玩家的怪只屬於自己，不會被搶怪。
- 關掉再打開時，用同一套規則一次結算離開期間的收益，最多 24 小時，包含喝水和陣亡。

假說：
1. parallax-camp 的視差場景與旅人，可以直接當楓之谷式放置遊戲的戰場。
2. 「結算式」離線收益和實際掛機的速度一致，伺服器以後只需偶爾結算，不必逐刀模擬。

狀態：進行中。舊的森林營地 `scenes/camp.tscn`（日夜、營火示範）與跑跳試驗道 **Ridge Run** `scenes/ridge_run.tscn` 照舊；狩獵場的城鎮是另一張地圖場景 `scenes/maps/town.tscn`。

## 狩獵場

| 操作（手機點按，桌機用滑鼠） | 效果 |
|---|---|
| 右下紅、藍藥水（圓鈕） | 手動喝一瓶（數字為剩餘瓶數；沒藥時變灰） |
| 右下三個技能格 | 對應連段第 1～3 段：點一下切成手動並施放該段技能；顯示「普攻」的灰格是還沒放技能，點一下開技能頁分配 |
| 自動（圓鈕，亮金框＝掛機中） | 搖桿與攻擊鈕一直在畫面上；左側是浮動搖桿（沒按時顯示靜止提示環），右側有「跳」「攻擊」。鍵盤 A／D 移動、Space 跳、J 或 Ctrl 攻擊、Shift 空中衝刺、S 或 ↓ 穿平台 |
| 地圖 | 地圖選單：解鎖等級、怪物、以目前配置估算的每小時經驗與藥水（亦可在地圖左右邊界點 `Waystone` 傳送碑過圖） |
| 手冊 | 開啟 `FieldGuide` 三分頁：區域首領（擊殺小怪充能滿可召喚首領討伐）、怪物圖鑑（累積擊殺解鎖永久 +HP）、營地委託（達標領楓幣與藥水獎勵） |
| F1（開發版） | 開啟 `DevPanel` 開發者調試面板（+5 級、+50,000 楓幣、首領充能全滿、模擬 1 小時離線結算、測試噴寶） |
| 技能 | 點三個連段位置可在普攻、主攻與已學攻擊技能間切換。主攻位置會跟隨「設為主攻」的選擇。其餘欄位可自動學習或手動分配 SP |
| 商店／轉職（村內對話） | 道具商：一鍵整備（賣素材＋補藥水）、賣出全部素材、紅／藍水補貨（可改目標）、背包擴充、藥水、卷軸、各階武器與防具（未達等級鎖住）、賣回多的裝備。補貨與賣素材只能在這裡按，掛機不會自動做；轉職教官：條件與轉職按鈕（可以轉職時顯示「轉職！」） |
| 狀態 | 手動 +力量／+敏捷，設定自動配點（先把敏捷補到目標，其餘加力量、敏捷或保留）；有未分配 AP 時按鈕顯示「狀態 +N」 |
| 背包 | 左邊是身上的裝備（點：看數值），右邊是背包格（超過目前格數的鎖住；點裝備直接穿上）；買 10 瓶紅藥水、「強化」（對身上裝備用卷軸）、自動藍水開關 |
| 回營地復活 | 倒下後回到營地，HP、MP 全滿 |

### 畫面結構

```text
HuntField（根，hunt_field.gd；執行時 canvas_items 1440×810、aspect=expand）
├─ Screen → View → World（HD 渲染，邏輯座標 608×342）
│    視差、MapSlot、Mobs、Player、Weapon、CastEffect、Spark、CameraRig
├─ Sfx
├─ Hud → Ui（fantasy_theme）
│    Numbers（傷害數字）、Tags（NPC 名牌）、ComboCount（連擊）
│    Safe → Top：Status（頭像、等級徽章、職業、HP、MP）／TopRight（MenuRow 選單鈕與 MenuItems、地圖資訊）；提示
│    ExpStrip（最底的 Base／Job 經驗條）
│    ManualControls → Stick、StickHint、Cluster（攻擊、技能 1～3、跳、自動、紅藍藥水）
│    Death／Bag／Stats／Map／Skill／Shop／Job／Report Overlay（各有 Dim＋Panel，Rows 依序出場；
│    Map／Skill／Shop 的清單每列是 list_row.tscn）
└─ OrientationGuard

scenes/maps/<id>.tscn：Ground、Platforms、Walls、Start、Spawns、Npcs（城鎮），根節點 metadata `width`
```

世界 SubViewport 使用 HD Linear 取樣與 608×342 的 `size_2d_override`。視差和碰撞沿用同一套邏輯座標，UI 與傷害數字畫在外層 1440×810 畫布。

### 規則與校準

規則在 [idle_sim.gd](scripts/idle_sim.gd) 與 [combat_math.gd](scripts/sim/combat_math.gd)。[moves.tres](resources/combat/moves.tres) 提供普攻與技能的時序、倍率、耗藍、命中段數及目標數。v7 角色匯入時會保留原主攻選擇，舊弓法角色身上的劍會轉成同階武器並保留攻擊值與強化。

- `godot --headless --script res://tools/progression.gd` 以離線規則模擬升級，列出地圖路線、楓幣收支與裝備購買時間。
- `godot --headless --fixed-fps 60 --script res://tools/calibrate_walk.gd` 量各地圖的代表角色在兩次擊殺之間花的時間。`test_hunt_field.gd` 會在五張狩獵場各掛 3 分鐘，允許即時與閉式結算的擊殺差距在 20% 內。

### 素材

| 素材 | 來源與授權 |
|---|---|
| 怪物、受擊、死亡動畫 | **本機 placeholder**：HAR 裡的楓之谷素材（13 種怪），放在 `art/placeholder_har/`，整個目錄 gitignore；含這些圖的截圖 `captures/hunt-*.png` 也不提交。沒有這些圖時（例如網頁版），怪物顯示成綠色方塊。畫風已定為非像素，正式美術待做 |
| 城鎮 NPC | HAR 紙娃娃與營地道具圖 `art/final/props/`（本專案自有） |
| UI 面板、按鈕、道具格 | 取自 `prototypes/godot-ui`：Kenney Fantasy UI Borders（CC0，`assets/kenney/`）、`fantasy_theme.tres`、`fantasy_button.tscn`、`fantasy_slot.tscn`、`scripts/juicy_button.gd` |
| UI 音效 | Kenney UI Audio／Interface Sounds／Impact Sounds（CC0，`assets/sfx/`）；按鈕 hover 的 `hover.ogg` 是 Interface Sounds `drop_003` |
| 道具圖 | MorbidEmber Pixel RPG Starter Pack v1.1（MIT，含獵弓，`assets/items/`）。法杖採本專案的 `field_staff.svg` |
| 字型 | Noto Sans CJK TC Medium（OFL，原檔 `art_src/fonts/`，授權 `assets/fonts/Noto-LICENSE`）＋ 傷害跳字粗體 **Lilita One**（SIL OFL 1.1，`assets/fonts/LilitaOne-Regular.ttf`，授權 `assets/fonts/LilitaOne-OFL.txt`）。遊戲中文子集 `assets/fonts/NotoSansTC.otf`（3.6 MB，已開 MSDF）；新增文字後重裁：`uv run --with fonttools python3 ../godot-kit/tools/subset_font.py --project . --source art_src/fonts/NotoSansCJKtc-Medium.otf --out assets/fonts/NotoSansTC.otf`，L2 測試會檢查缺字 |
| 戰鬥音效 | `sfx.gd` 用 kit `synth.gd` 合成的佔位音 |

### 網頁版

```bash
bash ../godot-kit/tools/web/build_web.sh .      # build/web/ 與 build/parallax-camp-web.zip（build/ 不提交）
```

- 匯出設定在 `export_presets.cfg`（Web，單執行緒）。`exclude_filter` 排除測試、工具、截圖、`art_src`、未用美術、kit 特效庫，以及 **HAR placeholder**：網頁版的怪物是綠色方塊，避免楓之谷素材隨 zip 外流。
- 2026-11-30 實測：pck 6.4 MB（字型 3.2 MB）、wasm 39.5 MB、zip 15 MB。無頭 Chromium 模擬 Android 手機：橫向 844×390 載入約 19 秒（軟體 WebGL）、無 console 錯誤、觸控可開背包；直向 390×844 顯示「請把手機轉成橫向」。
- 手機實機要用 HTTPS 或 localhost 開（區網 http 不會啟動）：上傳 itch.io Draft、或 `adb reverse tcp:8000 tcp:8000`。

### 編輯場景

| 場景 | 可調整項目 |
|---|---|
| [hunt_field.tscn](scenes/hunt_field.tscn) | `World` 的視差層、`Spark` 的火花樣式與 `CameraRig`。在 `Hud/Ui` 編輯面板、按鈕、邊距與手動控制。根節點可調 `bag_dim`、`modal_dim`、`open_time`、`close_time` |
| [cast_effect.tscn](scenes/combat/cast_effect.tscn) | `Tracks` 的蓄力、刀光和命中動畫。蓄力在 `Back`，飛行在 `Flight`，命中在 `Front` |
| [combo_slots.tscn](scenes/ui/combo_slots.tscn) | 技能視窗的三個連段按鈕、文字與間距 |
| [maps/*.tscn](scenes/maps) | 每張地圖的 `Ground`、`Platforms`（位置、寬度、one-way）、`Walls`、`Start`、`Spawns`、城鎮的 `Npcs`（道具外觀、metadata `tag` 名牌）；根節點 metadata `width` |
| [mob.tscn](scenes/mob.tscn) | `wander_range`、`wander_speed`、`HpBar` 樣式與 `Shadow`。可用 `hurt_offset` 與 `hurt_radius` 調整受擊圈 |
| [loot_drop.tscn](scenes/loot_drop.tscn) | 地面掉落物拋物線初速、彈跳高度、`$Beam` 稀有垂直光柱與磁吸飛入角色的時序 |
| [ui/field_guide.tscn](scenes/ui/field_guide.tscn) | 「區域首領／怪物圖鑑／營地委託」三分頁版面與清單容器 |
| [boss/boss_patterns.tscn](scenes/boss/boss_patterns.tscn) | 首層守層者招式排程、cast 編號、單次命中閘門與預警取消 |
| [boss/ground_wave.tscn](scenes/boss/ground_wave.tscn)、[boss/impact_zone.tscn](scenes/boss/impact_zone.tscn) | 可調的預警／生效時間、速度／半徑與繪製範圍；前者可跳過，後者鎖定落點 |
| [town_fire.tscn](scenes/town_fire.tscn)、[waystone.tscn](scenes/waystone.tscn) | 城鎮 6 格營火＋`PointLight2D` 暖光；各地圖邊界發光符文傳送石碑 |
| [damage_number.tscn](scenes/damage_number.tscn) | 字型大小與外框；export：`punch`、`pop_height`、`settle_drop`、`hold`、`rise`、`fade`；顏色在腳本的 `STYLES` |
| [list_row.tscn](scenes/list_row.tscn)、[name_tag.tscn](scenes/name_tag.tscn) | 清單列（標題、說明、兩顆按鈕）、NPC 名牌樣式 |
| [fantasy_theme.tres](scenes/fantasy_theme.tres) | 面板、按鈕、道具格與標題樣式 |

在 `resources/combat/` 調整技能格數、取消視窗、武器角度、握點與屬性光色。`godot-vfx` 的共用 shader 以 `bash prototypes/godot-vfx/sync.sh parallax-camp` 同步。

`tools/build_hunt.gd` 產生地圖、mob、damage_number、list_row、name_tag、hunt_field 等 scene，並替主題設定字型。之後以 scene 檔為準，產生器不會覆蓋既有檔案；`-- --overwrite` 只能在確認沒有手改時使用。

## 執行與操作

在本目錄用 Godot 4.7 開啟 `project.godot`，匯入後按 F5 進狩獵場。要玩森林營地或 Ridge Run，開啟 `scenes/camp.tscn` 或 `scenes/ridge_run.tscn` 再按 F6。狩獵場在執行時改成 1440×810 `canvas_items`＋`aspect=expand`，寬手機會看到更多場景；其餘場景維持 480×270。命令列可用 `godot --path .`，加上 `res://scenes/camp.tscn` 可直接開營地。兩個場景都用 GL Compatibility、480×270 邏輯畫布、Nearest 取樣與整數縮放，預設視窗 960×540。

| 操作 | 效果 |
|---|---|
| A／D 或 ←／→ | 沿林道跑步 |
| Space 或 W | 起跳。空中再按一次可二段跳，落地後恢復；在 Ridge Run 短按可小跳 |
| R | 在 Ridge Run 回起點重跑，跌落則自動回最近檢查點 |
| E | 營地限定。靠近並出現提示時，加柴、查看三件道具或煮飯 |
| T | 營地限定。快轉日夜 |
| Camera zones（開發版左下角） | 顯示或收起鏡頭區域、死區、追蹤錨點與目前生效的區域 |

營火加柴後亮度逐漸回落。道具面板可用 E 收起，離開道具架也會收起。煮飯會短暫冒煙並播放音效。

## 角色分件

旅人站立約 40 像素高，採 64×64 圖格與共用腳底錨點。待機四格保留輕微呼吸，跑步用左右各 20 格。起跳第一刻用上升姿勢，垂直速度接近零時換到頂，再切下落。空中二段跳會直接回上升，落地依移動切回待機或跑步。

跑步曾出現腳底往前滑。舊版全速每格前進約 12.5 像素，著地腳在貼圖裡退得更少。現在讀 `move_and_slide()` 的實際水平位移，每 2 像素取一格，踩地腳同步往回畫 2 像素，再補償影格之間不足 2 像素的位移。加速、煞車與反向時，步頻會跟著實際跑速。 [Footskate Cleanup 研究](https://research.cs.wisc.edu/graphics/Papers/Gleicher/Mocap/cleanup.pdf)

[分層 OpenRaster 原稿](art/traveler/traveler.ora) 可在支援 OpenRaster 的像素／影像編輯器打開。八層分開頭髮與頭部、圍巾、背包、外套、前後手臂、前後褲腿與靴子。 [LPC 分件做法](https://liberatedpixelcup.github.io/Universal-LPC-Spritesheet-Character-Generator/) · [OpenRaster 格式](https://www.openraster.org/)

遊戲使用 [角色圖集](art/traveler/traveler.png)。前五列是 40 格奔跑，最後一列是四格待機與上升、到頂、下落。要修改分件輪廓或關節座標，編輯 [繪圖程式](tools/draw_traveler.py)，在專案目錄執行 `python3 tools/draw_traveler.py` 會重出圖集與分層原稿。直接畫在 OpenRaster 原稿上時，從編輯器輸出合併 PNG 到相同路徑。

## 編輯場景

| 場景 | 可調整項目 |
|---|---|
| [ridge_run.tscn](scenes/ridge_run.tscn) | 試驗道平台、旗幟、出生點、鏡頭邊界。場景內 Player 實例有加速、煞車、小跳、離地寬限與跳躍緩衝設定 |
| [trail_platform.tscn](scenes/trail_platform.tscn) | `Surface` 的區域裁切和 `CollisionShape2D` 的尺寸。懸空平台可開 one-way collision |
| [camp.tscn](scenes/camp.tscn) | `cycle_seconds`、各層 `scroll_scale`／`scroll_offset`、`CampPlane/Ground` 地表、`CampPlane/Terrain` 碰撞、`FireLight` 光色與範圍、`StokeTimer` 時長、`Hud/Overlay` 控制提示文字及樣式 |
| [player.tscn](scenes/player.tscn) | `run_speed`、`jump_speed`、`air_jump_speed`、`gravity`、`GroundRay` 長度、`Shadow` 外觀 |
| [interaction_point.tscn](scenes/interaction_point.tscn) | 每個實例的 `prompt_text`、`Reach` 碰撞尺寸、`Prompt` 樣式與位置 |
| [street_lamp.tscn](scenes/street_lamp.tscn) | 燈具 `Art`、`Light` 光色與範圍。由營地主場景控制日夜亮度 |
| [camera_rig.tscn](scenes/camera_rig.tscn) | 取景偏移、跟隨速度、水平／垂直死區、前視、落地回中、世界邊界、落地震動 |
| [camera_zone.tscn](scenes/camera_zone.tscn) | 在主場景 `CameraZones` 選取實例，調整優先權與各項覆寫；展開 `Bounds` 可調觸發範圍 |

背景與角色引用現有正式素材。營火與路燈共用營地平面的燈光位元，各視差層有自己的位元。 [美術報告](art/final/REPORT.md) · [Godot Light2D 文件](https://docs.godotengine.org/en/stable/classes/class_light2d.html)

## 鏡頭取景

獨立 rig 用 `1.0 - exp(-speed * delta)` 平滑取景。微調留在水平死區內時畫面保持穩定，持續奔跑推過死區後才慢慢帶出前方。一般跳躍留在垂直死區內，落地後才回到目前地面的構圖，離開高台下墜時則往下預留空間。重落地的震動走 `Camera2D.offset`，方向性後座也有可接的 `play_recoil()`。

營地和帳篷使用預設跟隨構圖。開場腳底約在畫面 y=185。要調整角色在畫面中的高度，改 `framing_offset.y` 與鏡頭下限。 [共用移植與調校指南](../godot-2d-camera/README.md)

鏡頭上下移動時，天空到最近背景的垂直視差逐層從 0.15 增至 0.85。兩側遮蔽樹的垂直倍率為 1.0，樹根與地面同速移動。天空預留上緣畫面，鏡頭升到上限仍會填滿視口。

| Zone | 目前設定 |
|---|---|
| EastTrail | 加長前視，提高跟隨速度 |
| Ridge | 往上取景，縮短前視。與 EastTrail 重疊時優先 |

每次由最高優先權的 zone 套用個別覆寫。其餘欄位沿用 rig 預設。可調縮放、限框、水平鎖定、固定目標、前視與跟隨速度。開發版疊圖用金色標示生效的 zone，綠框代表死區。 [鏡頭疊圖](captures/camera-zones.png)

## 驗證

從本目錄執行。

```bash
godot --headless --import
godot --headless --quit-after 12
godot --headless --fixed-fps 60 --script res://tests/test_camp.gd
godot --headless --fixed-fps 144 --script res://tests/test_camp.gd
godot --headless --fixed-fps 60 --script res://tests/test_ridge_run.gd
godot --headless --script res://tests/test_idle_sim.gd
godot --headless --fixed-fps 60 --script res://tests/test_guardian.gd
godot --headless --fixed-fps 60 --script res://tests/test_attack_paths.gd
godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd
xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tests/test_hunt_field.gd -- --capture   # captures/hunt-*.png（不提交）
xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tests/test_ridge_run.gd -- --capture
xvfb-run -a godot --audio-driver Dummy --script res://tests/capture_camp.gd
```

L2 測試用鍵盤事件驗證跑速、跳躍次數、翻越高台往返、三個互動、日夜循環、陰影、燈光遮罩及兩端遮蔽。離屏擷取檢查近景在煮飯架前後及其餘取樣位置的像素覆蓋，也驗證營火的燈光範圍。 [白天](captures/day.png) · [深夜](captures/night.png) · [東側林道](captures/trail.png)

跑跳手感待真人試玩。音效使用 Godot Kit 合成佔位，自動驗證涵蓋音效事件及音源。

## 關卡編輯與局部驗證

兩村寬度依序為 2600、2800 px。狩獵場依序為蝸牛小徑 3600、草原 3840、菇菇深林 4000、枯木遺跡 4160、星光坡 4400 px，開放等級為 1、5、10、15、22。平台、怪物出生點與傳送碑直接編輯 scenes/maps 下的場景。tools/expand_fields.gd 僅供製作，重跑前先比對並保留手動編輯。

**五層狩獵路線**　地面可直走到傳送碑。入口留出至少 100 px 才配置第一隻怪，玩家可以先練起跳。走高線能接觸另一批怪物，隨時可下穿回地面。主燈左右各 180 px 內沒有地面出生點，巡邏、遠程攻擊和手動召喚仍可能進入。

| 樓層 | 建議走法 | 主燈 X |
|---|---|---:|
| 蝸牛小徑 | 低台並排練橫跳，在燈後第一次登頂 | 1830 |
| 高台草原 | 先上雙峰，再沿長緩坡回到低台，從右坡重新攀升 | 1550 |
| 菇菇深林 | 走樹冠雙高台，從中段低台穿回林底，東側再上樹冠 | 2800 |
| 枯木遺跡 | 短階起伏後爬上兩座斷牆，越過低谷，從補給箱附近上末段 | 3120 |
| 星光坡 | 第一峰練折返，中段雙峰下切燈區，末段連跳雙高台 | 2280 |

狩獵速度 114 px/s，跳躍初速 232、空中跳 220 px/s，重力 680 px/s²。單跳理論高度約 40 px，高差 48–54 px 的上坡要二段跳。改動後用 `godot --headless --fixed-fps 60 -s tests/test_shelf_routes.gd` 驗證相鄰上坡和等高缺口的實際落地，再用 `tests/test_map_geometry.gd` 檢查入口、燈區與連通性。


```sh
godot --headless -s tests/test_map_geometry.gd
godot --headless -s tests/test_field_art.gd
godot --headless -s tests/test_platform_graph.gd
godot --headless -s tests/test_paper_doll.gd
```

`scenes/name_tag.tscn` 的 Focus 控制鍵盤選取框，居民可由確認鍵或點擊開啟。對話期間收起背景 HUD，服務動作位於右側，離開在左。可用 `scenes/ui/conversation.tscn` 的 Speech、Choices 及 ServiceAction 調整外觀。測試覆蓋名牌確認、服務視窗、關閉後交還焦點與手動跳躍。

村內按 ↑ 或手把方向鍵可選取畫面內的商人。若商人不在畫面內，焦點會落在選單。用 Enter 或手把 A 對話、進入服務、購買，方向鍵移動選項。商品清單更新後會保留可用項目的焦點。Esc 或 B 關閉服務並回到居民。
