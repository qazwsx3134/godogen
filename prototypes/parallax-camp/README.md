# 森林營地 · Parallax Camp

楓之谷式的橫向動作打寶與放置養成原型，手機橫拿優先。**完整規格見 [docs/parallex/spec.md](../../docs/parallex/spec.md)，現代化改版藍圖與稽核見 [REVIEW.md](REVIEW.md)**；本檔只寫怎麼跑與怎麼改。

F5 進**狩獵場**，目前（`SAVE_VERSION = 7` ＋ M0 接線完成）玩法如下：
- 營地（城鎮，含 `TownFire` 營火動態暖光）加上五張狩獵場，每張地圖邊界設有 `Waystone` 傳送碑；可從「地圖」選單或邊界石碑前往，等級不足的地圖會鎖住。
- 旅人隨時可切換「自動中 ↔ 手動」：自動時走向最近的怪，必要時二段跳上平台或往下穿過平台攻擊；手動時支援搖桿／鍵盤跑跳、穿平台、空中揮刀與跳躍閃避怪物重擊（跳躲顯示 `MISS`）。
- 攻擊分 frame：前搖、命中（hitstop、火花、閃白、擊退、震動）、後搖。
- 打倒怪物後，楓幣、素材、藥水、卷軸與裝備會以**拋物線實體噴落地面（`loot_drop.tscn`，稀有掉落帶光柱）並自動磁吸飛入角色**；同時累積**區域首領充能、怪物圖鑑與營地委託進度**（點「手冊」開啟三分頁 `FieldGuide`，充能滿可召喚區域首領、達成條件可領委託獎勵）。
- 採 RO 式 **Base 等級 ＋ Job 職業等級雙軌制**，含 DEX 命中／閃避／暴擊率公式。Lv.10（Job Lv.10）可在營地轉職為**劍士、弓箭手或法師**，Lv.30 劍士可二轉**狂戰士或騎士**；升級時自動配點、自動學技並自動切換最新高階主攻技。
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
| 左下紅、藍藥水格 | 手動喝一瓶（數字為剩餘瓶數） |
| 自動中／手動 | 切換自動打怪。手動時左半邊是浮動搖桿，右下有「跳」「攻擊」；鍵盤 A／D、Space、J 或 Ctrl 攻擊、S 或 ↓ 穿過平台 |
| 地圖 | 地圖選單：解鎖等級、怪物、以目前配置估算的每小時經驗與藥水（亦可在地圖左右邊界點 `Waystone` 傳送碑過圖） |
| 手冊 | 開啟 `FieldGuide` 三分頁：區域首領（擊殺小怪充能滿可召喚首領討伐）、怪物圖鑑（累積擊殺解鎖永久 +HP）、營地委託（達標領楓幣與藥水獎勵） |
| F1（開發版） | 開啟 `DevPanel` 開發者調試面板（+5 級、+50,000 楓幣、首領充能全滿、模擬 1 小時離線結算、測試噴寶） |
| 技能 | 職業與 SP、自動學習開關、每個技能 +1、設定主攻技能；有 SP 時按鈕顯示「技能 +N」 |
| 商店／轉職（只在營地） | 道具商：一鍵整備（賣素材＋補藥水）、賣出全部素材、紅／藍水補貨（可改目標）、背包擴充、藥水、卷軸、各階武器與防具（未達等級鎖住）、賣回多的裝備。補貨與賣素材只能在這裡按，掛機不會自動做；轉職教官：條件與轉職按鈕（可以轉職時顯示「轉職！」） |
| 能力 | 手動 +力量／+敏捷，設定自動配點（先把敏捷補到目標，其餘加力量、敏捷或保留）；有未分配 AP 時按鈕顯示「能力 +N」 |
| 背包 | 左邊是身上的裝備（點：看數值），右邊是背包格（超過目前格數的鎖住；點裝備直接穿上）；買 10 瓶紅藥水、「強化」（對身上裝備用卷軸）、自動藍水開關 |
| 回營地復活 | 倒下後回到營地，HP、MP 全滿 |

### 畫面結構

```text
HuntField（根，hunt_field.gd；執行時 canvas_items 1440×810、aspect=expand）
├─ Screen（CanvasLayer -1）→ View（SubViewportContainer，×3）→ World（SubViewport 480×270）
│    視差層、MapSlot（執行時放入 scenes/maps/<id>.tscn）、Mobs、Player、Slash、Weapon、Spark、CameraRig
├─ Sfx
├─ Hud → Ui（fantasy_theme）
│    Numbers（傷害數字）、Tags（NPC 名牌）：UI 座標，跟著世界座標走
│    Safe → 狀態面板（等級、HP、MP、EXP、楓幣）／地圖面板／提示／藥水格與底部按鈕
│    ManualControls（搖桿、跳、攻擊）
│    Death／Bag／Stats／Map／Skill／Shop／Job／Report Overlay（各有 Dim＋Panel，Rows 依序出場；
│    Map／Skill／Shop 的清單每列是 list_row.tscn）
└─ OrientationGuard

scenes/maps/<id>.tscn：Ground、Platforms、Walls、Start、Spawns、Npcs（城鎮），根節點 metadata `width`
```

世界放在 SubViewport，用原生 480×270 渲染再整數放大，原因是 `Parallax2D` 碰到 Camera2D 縮放時各層會錯位（見 LESSONS）。UI 和傷害數字則在 1440×810 非像素畫布上，所以清楚。

### 規則與校準

規則都在 [idle_sim.gd](scripts/idle_sim.gd)，只吃存檔 Dictionary、不碰 node 與時鐘，之後可以原樣搬到伺服器。數值表見 spec 第 4 節。

- 節奏：`godot --headless --path . --script res://tools/progression.gd` 用結算式模擬一個正常玩家，印出升到各等級的時間與地圖路線，以及楓幣收支（藥水、裝備、卷軸、背包各花多少，各階裝備幾小時買到）。目前 Lv.10 約 3.2 時、Lv.22 約 24 時、Lv.30 約 70 時。
- 地圖的 `walk`（兩隻怪之間平均移動秒數，含跳平台與後搖）是校準值：`godot --headless --fixed-fps 60 --script res://tools/calibrate_walk.gd` 用各地圖的代表配置實際掛機，印出建議值（雜訊約 ±0.15 秒，取兩次平均）。[test_hunt_field.gd](tests/test_hunt_field.gd) 會在五張狩獵場各掛 3 分鐘，和結算比對擊殺數（差 0～7%，門檻 20%）。改地圖場景、重生點、跑速或攻擊 frame 後要重新校準。

### 素材

| 素材 | 來源與授權 |
|---|---|
| 怪物、受擊、死亡動畫 | **本機 placeholder**：HAR 裡的楓之谷素材（13 種怪），放在 `art/placeholder_har/`，整個目錄 gitignore；含這些圖的截圖 `captures/hunt-*.png` 也不提交。沒有這些圖時（例如網頁版），怪物顯示成綠色方塊。畫風已定為非像素，正式美術待做 |
| 城鎮 NPC | 營地道具圖 `art/final/props/`（本專案自有） |
| UI 面板、按鈕、道具格 | 取自 `prototypes/godot-ui`：Kenney Fantasy UI Borders（CC0，`assets/kenney/`）、`fantasy_theme.tres`、`fantasy_button.tscn`、`fantasy_slot.tscn`、`scripts/juicy_button.gd` |
| UI 音效 | Kenney UI Audio／Interface Sounds／Impact Sounds（CC0，`assets/sfx/`） |
| 道具圖 | MorbidEmber Pixel RPG Starter Pack v1.1（MIT，`assets/items/`） |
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
| [hunt_field.tscn](scenes/hunt_field.tscn) | `World` 裡的視差層、`Weapon`（武器圖示的縮放與握點 offset）、`Spark`（火花數量、速度、顏色）、`CameraRig`；`Hud/Ui` 的面板、按鈕大小、邊距、`ManualControls`（搖桿範圍、按鈕大小）；根節點 export：`bag_dim`、`modal_dim`、`open_time`、`close_time` |
| [maps/*.tscn](scenes/maps) | 每張地圖的 `Ground`、`Platforms`（位置、寬度、one-way）、`Walls`、`Start`、`Spawns`、城鎮的 `Npcs`（道具外觀、metadata `tag` 名牌）；根節點 metadata `width` |
| [mob.tscn](scenes/mob.tscn) | `wander_range`、`wander_speed`、`HpBar` 樣式、`Shadow`；腳本支援 `is_boss` 首領倍率、金色外框與禁止一般重生 |
| [loot_drop.tscn](scenes/loot_drop.tscn) | 地面掉落物拋物線初速、彈跳高度、`$Beam` 稀有垂直光柱與磁吸飛入角色的時序 |
| [ui/field_guide.tscn](scenes/ui/field_guide.tscn) | 「區域首領／怪物圖鑑／營地委託」三分頁版面與清單容器 |
| [town_fire.tscn](scenes/town_fire.tscn)、[waystone.tscn](scenes/waystone.tscn) | 城鎮 6 格營火＋`PointLight2D` 暖光；各地圖邊界發光符文傳送石碑 |
| [damage_number.tscn](scenes/damage_number.tscn) | 字型大小與外框；export：`punch`、`pop_height`、`settle_drop`、`hold`、`rise`、`fade`；顏色在腳本的 `STYLES` |
| [list_row.tscn](scenes/list_row.tscn)、[name_tag.tscn](scenes/name_tag.tscn) | 清單列（標題、說明、兩顆按鈕）、NPC 名牌樣式 |
| [fantasy_theme.tres](scenes/fantasy_theme.tres) | 面板、按鈕、道具格與標題樣式 |

攻擊 frame 的數字（前搖、後搖、hitstop、武器角度）是 `hunt_field.gd` 開頭的常數；數值表（地圖、怪物、武器、商店、職業、技能、經驗曲線）在 `idle_sim.gd`。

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
godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd
xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tests/test_hunt_field.gd -- --capture   # captures/hunt-*.png（不提交）
xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tests/test_ridge_run.gd -- --capture
xvfb-run -a godot --audio-driver Dummy --script res://tests/capture_camp.gd
```

L2 測試用鍵盤事件驗證跑速、跳躍次數、翻越高台往返、三個互動、日夜循環、陰影、燈光遮罩及兩端遮蔽。離屏擷取檢查近景在煮飯架前後及其餘取樣位置的像素覆蓋，也驗證營火的燈光範圍。 [白天](captures/day.png) · [深夜](captures/night.png) · [東側林道](captures/trail.png)

跑跳手感待真人試玩。音效使用 Godot Kit 合成佔位，自動驗證涵蓋音效事件及音源。
