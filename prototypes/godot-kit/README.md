# godot-kit：Godot 原型共用模組

## 開發者與 AI 共用入口

開發新功能前，先用下方的能力搜尋找可重用模組，再看組合指南的依賴與限制。用 `./sync.sh <原型名稱>` 將共用程式同步到專案。製作流程收在 [skills 目錄](skills/)。

**大量 3D 機甲、割草敵群**可從 [VAT 烘焙與批次播放技能](skills/vat-crowd/SKILL.md) 開始，搭配 [烘焙及實例 API](addons/proto_kit/vat_crowd.gd) 與 [頂點 shader](addons/proto_kit/vat_crowd.gdshaderinc)。

**音樂與畫面同步**可選用 [Conductor 接入指南](docs/CONDUCTOR.md)。用 `./sync.sh --conductor <原型名稱>` 安裝，再在目標專案啟用插件。適合踩拍播動畫、燈光和關卡事件。

**2D／3D 鏡頭跟隨與轉場**先查 [Phantom Camera 接入指南](docs/PHANTOM-CAMERA.md)，可重用死區、阻尼、群組取景和優先級切換。

**3D 除錯、空間音訊、PBR/HDRI 與體積雲**見 [第三方 addon 指南](docs/THIRD-PARTY-ADDONS.md)。用 `./sync.sh --addon <ID> <原型名稱>` 安裝指定套件。

[組合與契約指南](docs/COMPOSITION.md) · [逐項能力參考](docs/capabilities/REFERENCE.md) · [全原型盤點與抽取決策](docs/REUSE-AUDIT.md)

```sh
python3 tools/capabilities.py list --query 存檔
python3 tools/capabilities.py show fixed_step
python3 tools/capabilities.py show tool.sprite_atlas
python3 tools/capabilities.py plan save_slots fixed_step
python3 tools/capabilities.py check
```

`catalog/specs.json` 維護用途、情境、限制與使用片段；`catalog/tools.json` 維護 CLI 的輸入輸出。`build` 從原始碼產生 API／參數／訊號／資源 uniforms／hash 與來源盤點，`check` 偵測契約漂移。目錄區分規則、Resource、node、製作、檢查與內部元件，不將副本存在當成成熟度證明。

新增：`weighted_choice.gd`（四個既有模組共用加權核心）、`fixed_step.gd`（固定步長、retain/drop 追趕政策）與 `damage_numbers_3d.tscn`（池化 3D 數字、世界座標、專屬 RNG）。尚未遷移既有原型；[場景編輯位置與相容性](docs/COMPOSITION.md#編輯器入口)。加權核心重構後測試依使用者指示暫緩；先前階段 L2 證據見 [VALIDATION](docs/capabilities/VALIDATION.md)。

深入研究：[跨原型比較與重構順序](docs/REUSE-RESEARCH.md) · [70 項研究覆蓋表](docs/RESEARCH-COVERAGE.md) · [下一批介面草案（未實作）](docs/REUSE-CONTRACT-DRAFTS.md)。現有目錄是靜態契約索引，部分模組仍有所有權／生命週期限制，請先看研究結論；不代表全庫已驗收。

補充：[第二批 10 項深讀與 CodeGraph 接入](docs/KIT-RESEARCH-02.md)，語義限制已回填正式能力目錄。

[第三批：26 項與 9 CLI 主入口研究](docs/KIT-RESEARCH-03.md)已回填目錄；工具寫入範圍與失敗副作用見 `catalog/tools.json` 的 `effects`。

## 介紹

`prototypes/` 底下的 Godot 原型（debt-commission、pachinko、pixel-monster）各自寫過幾樣相同的東西：佔位音效、不怕當機的存檔、headless 測試的輔助函式。這些已抽出來，在這裡只維護一份，新原型直接拿來用，不必再寫一次。後來又加了從 sugarcane-tanks 抽出來的手感（音效庫、震動、hit stop、震屏、音樂）、搖桿、載入邏輯、scene 產生器，以及字型子集、網頁匯出、測試與錄影的工具（`tools/`）。

這裡不是原型，也不是框架。一般收錄目標：**至少兩個原型真的在用**；明確授權例外與實驗候選見文末。只有一個專案需要的東西，留在那個專案裡。

| 模組 | 解決什麼 | 使用中 |
|---|---|---|
| [`godot-vfx`](../godot-vfx/README.md)（已獨立整併） | 原 `vfx/` 已整併至獨立專案 `prototypes/godot-vfx/`：含 VFEZ 模組化著色器、vfx.lab 分層 3D 光暈／光束、41 組 Scenario、46 種 00GameDevs 原生特效與展示頁，以 `prototypes/godot-vfx/sync.sh` 同步 | `one-more-rock`（2026-12-01 已採用 `--core`） |
| [`ui_anim/`](addons/proto_kit/ui_anim/) | UI 動畫：Container 子 node 依序出場（只動透明度不動 visible）、auto_tween（visible 切換時自動出場）、tween_once（`_set` 攔截屬性寫入就彈一下）、`UiAnim.disappear()`（縮回中心＋淡出）、`UiAnim.burst()`（獎勵放射爆開＋彈跳）、`JuicyButton`（hover 擠壓＋小旋轉、按下 squish、音效；各專案寫 `extends JuicyButton` 的小腳本在 `_init` 設風格）、`Modal`（彈窗堆疊：Esc／手把 B 關最上層、焦點困在彈窗內、關閉後焦點歸還）、`InputHint`（依最後的裝置換按鍵提示圖）。全域 `UiAnim.profile`（CASUAL 回彈／PREMIUM 克制）與 `UiAnim.motion_scale`（0＝減少動態），時長用 `UiAnim.FAST／NORMAL／SLOW`＋`dur()`；依序出場總延遲上限 0.3 秒、音效最多 6 聲（2026-12-09 新增，預設 CASUAL＋1.0 時單一元件行為不變） | godot-ui（2026-11-22；12-09 同步新版）、one-more-rock、pixel-aquarium（只複製 `ui_anim.gd`＋`juicy_button.gd`）、parallax-camp：後三個還是舊版，重新同步前先看行為差異 |
| [`synth.gd`](addons/proto_kit/synth.gd) | 程序合成佔位音：掃頻、敲擊噪音、音符串。不用下載或授權任何音檔 | pachinko、pixel-monster |
| [`atomic_file.gd`](addons/proto_kit/atomic_file.gd) | 存檔寫到一半當機或關掉分頁，也不會留下半個檔案 | debt-commission、pixel-monster |
| [`test_kit.gd`](addons/proto_kit/test_kit.gd) | headless 測試基底：斷言、等幾幀、等條件成立、模擬點擊與手勢 | debt-commission、pixel-monster |
| [`scene_builder.gd`](addons/proto_kit/scene_builder.gd) | 用 headless 腳本把程式建好的節點樹存成 `.tscn`：設好 owner、存檔後重新載入驗證，不覆蓋既有檔案 | 目前只有 kit 的測試在用；sugarcane-tanks 與 taskbar-hero 各有一份舊版，**沒有回頭改**，原因見下方 scene_builder.gd 一節 |
| [`font_check.gd`](addons/proto_kit/font_check.gd) | 測試輔助：遊戲寫的每個字元，字型都有字形嗎（網頁版沒有系統字型，缺字會變空白方塊）。搭配下方 `tools/subset_font.py` | sugarcane-tanks；其他原型還沒套用字型子集 |
| [`sfx_bank.gd`](addons/proto_kit/sfx_bank.gd) | 依事件名播音效：放一個同名的 `.ogg`／`.wav` 就換掉聲音，沒有檔案用合成的佔位音，再沒有就借另一個事件的聲音，都沒有就靜音、絕不報錯。輪流用幾個 voice、同一事件的最小間隔、長音效截斷淡出且不疊加 | sugarcane-tanks；pachinko、pixel-monster、debt-commission 還在各自直接管 `AudioStreamPlayer`，尚未改用 |
| [`haptics.gd`](addons/proto_kit/haptics.gd) | 手機震動：偵測（Android、iOS、網頁只認觸控裝置）、三級強度、間隔與每秒上限、較大級穿過、較弱不打斷較強、時鐘可注入。網頁版不會每次呼叫都讓瀏覽器 `console.warn` | sugarcane-tanks；pixel-monster 還在直接呼叫 `Input.vibrate_handheld(35)`，尚未改用 |
| [`time_control.gd`](addons/proto_kit/time_control.gd) | hit stop：打擊停頓，有冷卻、可強制、只拉長不縮短；唯一碰 `Engine.time_scale` 的地方 | sugarcane-tanks |
| [`song_clock.gd`](addons/proto_kit/song_clock.gd) | 節奏遊戲的歌曲時鐘：`time()` 是玩家聽到的歌曲秒數、`beat_time`／`beat_at` 換算拍子、淡入淡出與台詞降音、時鐘可注入。**網頁版**改用 `play()` 返回後的牆上時鐘減輸出延遲（瀏覽器回報的播放位置比聽到的晚約 1 秒，第一次 `play()` 卡 0.8～0.9 秒），原生版用音訊位置 | kagura-dango（2026-11-04 抽出，`scripts/conductor.gd` 繼承它）。**只有一個原型用**：使用者要求抽出 |
| [Conductor](docs/CONDUCTOR.md) | 設定 BPM 和每小節拍數，訂閱拍點與小節，提供按拍計時與動畫節點 | 選用上游 addon，MIT |
| [`orientation_guard.tscn`](addons/proto_kit/orientation_guard.tscn)＋[`.gd`](addons/proto_kit/orientation_guard.gd) | 手機拿錯方向時蓋住畫面、擋點擊，請玩家轉橫（或轉直）；只在觸控裝置（網頁 Android／iOS、原生手機），不暫停遊戲 | kagura-dango（同上） |
| [`music.gd`](addons/proto_kit/music.gd) | 背景音樂換軌：舊的淡出、新的淡入，同一首不重播，不受暫停與 hit stop 影響 | sugarcane-tanks |
| [`camera_shake.gd`](addons/proto_kit/camera_shake.gd) | trauma 震屏：偏移與轉角跟 trauma 的平方成正比，平滑不抖，可關（無障礙） | sugarcane-tanks |
| [`hit_react3d.gd`](addons/proto_kit/hit_react3d.gd) | 3D 目標的命中反應：半透明暖色閃光再淡出（4 個共用 material_overlay，蒙皮網格也行，白色機身不過曝）、擠壓、視覺後退，擊殺時把模型拋飛落地；只動模型不動物理 body。做法見 [gun-juice](skills/gun-juice/SKILL.md) | walker-tps（2026-11-17） |
| [`debris3d.gd`](addons/proto_kit/debris3d.gd) | 彈殼、零件、地上污漬的 MultiMesh 池：一池一次 draw call，滿了重用最舊的，落地彈跳後靜止不耗 CPU | walker-tps（2026-11-17） |
| [`floating_stick.gd`](addons/proto_kit/floating_stick.gd) | 浮動虛擬搖桿：平時看不見，按下才在手指下出現，輸出螢幕向量 | sugarcane-tanks |
| [`scene_loader.gd`](addons/proto_kit/scene_loader.gd) | 載入畫面的邏輯：執行緒載入、進度不倒退也不跑在時鐘前面、失敗可重試、離開時收掉任務 | sugarcane-tanks |
| [`loading/`](addons/proto_kit/loading/) | 全域載入畫面＋關卡進度：`loading_system.tscn`（CanvasLayer＋ProgressBar，autoload 名 `LoadingSystem`）用 `scene_loader.gd` 執行緒載入、Tween 淡入淡出、`go("uid://…")` 可用 UID 換場景；`game_data.gd`（autoload 名 `GameData`）用 `atomic_file.gd` 存解鎖關卡、最佳分數、目前關卡。外觀重產：`tools/build_loading_scene.gd`。測試：`tests/test_loading.gd` | **尚未採用**（2026-11-22） |
| [`polish3d/`](addons/proto_kit/polish3d/) | 3D 打磨流程的材料：天空雲、樹葉（樹冠中心法線＋搖擺）、草（頂點色彎曲）、地面（mask：R 泥土、G 樹下）、暗角顆粒後製 shader，MultiMesh 分 chunk 的草地 `grass_field.gd`，FPS＋逐項開關 `perf_hud.gd`，示範 `demo.tscn`。流程與數值見 [docs/POLISH-3D.md](docs/POLISH-3D.md) | **尚未採用**（2026-11-22） |
| [`sprite3d*.gdshader`](addons/proto_kit/sprite3d.gdshader)、[`sprite3d_sheet.gd`](addons/proto_kit/sprite3d_sheet.gd)、[`sprite3d_actor.gd`](addons/proto_kit/sprite3d_actor.gd) | 2D 角色圖立在 3D 世界（pokebonk.com／仙境傳說式）：billboard、腳底貼地、依鏡頭相對方向選 1／4／8 方向（含鏡像與遲滯）、描邊身分色、閃白、溶解、x-ray 剪影、殘影、腳下影子，MultiMesh 大軍可用。搭配 `tools/sprite_atlas.py` | madara-survivor、horde-25d（2026-10-19 從這兩份抽出） |
| [`sprite_check.gd`](addons/proto_kit/sprite_check.gd)、[`sprite_inspector.tscn`](addons/proto_kit/sprite_inspector.tscn) | sprite 動畫測試頁：方向切換、速度、逐幀、格線、洋蔥皮，自動抓切錯格、空白幀與腳底跳動；只讀，不縮放不重排 | skybound-blades；madara-survivor、horde-25d 的 sheet 在程式裡建，存成 `.tres` 後可用 |
| [`card_draft.gd`](addons/proto_kit/card_draft.gd) | 升級三選一：加權抽牌、有次數的重抽與放逐、佔欄位的技能與不佔欄位的強化、分支進度滿才出現終極牌，可存讀檔（含亂數狀態） | **尚未採用**（2026-10-25 依[類型掃描](../../research/genre-scan/2026-10-25/README.md)的遊戲 B 寫成） |
| [`upgrade_tree.gd`](addons/proto_kit/upgrade_tree.gd) | 花貨幣升節點等級：成本曲線或逐級價格、相鄰才可買的天賦星圖、沒有邊就是永久成長商店；「目前／購買後／還差 N」預覽、屬性加總、洗點退款 | **尚未採用**（同上，遊戲 A 星圖與遊戲 B 永久成長） |
| [`run_goals.gd`](addons/proto_kit/run_goals.gd) | 局內目標：依難度層開放、單局或跨局累計、完成一次就永久解鎖獎勵、`已領／總數` | **尚未採用**（同上，Shardbreakers 任務頁） |
| [`auto_caster.gd`](addons/proto_kit/auto_caster.gd) | survivors 的自動施法：冷卻、射程、目標規則（最近／生命最高／全部…）、優先打首領與精英、斬殺線、持續傷害、暈眩（首領減免）、增益與觸發距離、吸血、等級加成 | **尚未採用**（2026-10-26 依 [Azeroth Survivors 分析](../../docs/research/azeroth-survivors-2026-10-26.md)寫成） |
| [`rarity.gd`](addons/proto_kit/rarity.gd) | 卡片稀有度：五階權重、運氣、依稀有度給傷害／冷卻／目標數加成；搭配 `card_draft` | **尚未採用**（同上） |
| [`run_timeline.gd`](addons/proto_kit/run_timeline.gd) | 一局的導演：首領與事件時間表、生怪速度曲線、各時段敵人種類、精英機率、同場上限 | **尚未採用**（同上） |
| [`talent_tiers.gd`](addons/proto_kit/talent_tiers.gd) | 三系天賦：每 5 點開一行、前置、10/20/30 里程碑、多組方案、免費重置、單局經驗換點數 | **尚未採用**（同上） |
| [`loot_ledger.gd`](addons/proto_kit/loot_ledger.gd) | 首領掉落與永久收藏：區域解鎖、掉率、已擁有不重複掉、穿戴屬性、各階進度、下一批可拿的裝備 | **尚未採用**（同上） |
| [`chest_shop.gd`](addons/proto_kit/chest_shop.gd) | 局內寶箱：花金幣開、每開一次漲價（倍率＋固定增量＋上限）、加權隨機獎勵、每局次數上限 | **尚未採用**（同上） |
| [`combo_input.gd`](addons/proto_kit/combo_input.gd) | 節奏連招（希望 Online 的 A/S/D）：連招條、節拍與容許誤差、雙鍵和弦、逐段加傷與攻速、收尾加成 | **尚未採用**（2026-10-26 依[希望 Online 分析](../../docs/research/seal-online-2026-10-26.md)寫成；不在 seal-meadow 現行手機範圍） |
| [`refine_ladder.gd`](addons/proto_kit/refine_ladder.gd) | 裝備精煉 +0～+12：各段寶石與成功率、失敗保留／退級／消失、成功率加成、保險道具、期望成本試算 | **尚未採用**（同上） |
| [`pet_care.gd`](addons/proto_kit/pet_care.gd) | 寵物養成：飢餓與想吃的食物、依售價給經驗、+0～+9 與 7 階、進化配方與稀有、餓到跑掉、城鎮暫停 | seal-meadow（已採用） |
| [`ui/`](addons/proto_kit/ui/)（`ui_theme.gd`、`ui_styles.json`、`themes/*.tres`、`layouts/*.tscn`） | 3 組純色 UI 樣式（暗黑哥德／像素金框／森林藤蔓）與 8 個手機直式版型 scene：放置分割面板、分頁彈窗、升級三選一、設定列、任務列、ARPG HUD、結算報表、肖像對話框 | **尚未採用**（同上；樣式與版型說明見[UI 樣式與版型目錄](../../research/genre-scan/2026-10-25/ui-style-catalog.md)） |
| HD-2D 場景組：[`hd2d_stage.gd`](addons/proto_kit/hd2d_stage.gd)、[`hd2d_look.gd`](addons/proto_kit/hd2d_look.gd)、[`pixel_card3d.gd`](addons/proto_kit/pixel_card3d.gd)、[`shot_camera.gd`](addons/proto_kit/shot_camera.gd)＋[`camera_shot.gd`](addons/proto_kit/camera_shot.gd)、[`ground_decal.gdshader`](addons/proto_kit/ground_decal.gdshader)、[`pixel_vfx3d.gd`](addons/proto_kit/pixel_vfx3d.gd)、[`hd2d_demo.gd`](addons/proto_kit/hd2d_demo.gd)／[`hd2d_gallery.gd`](addons/proto_kit/hd2d_gallery.gd) | 八方旅人／RO 式的立體透視模型場景：角色依附近的光染色、霧與景深的外觀預設、立著投影的像素圖卡、固定構圖的運鏡、地面預警、3D 像素特效；做法寫在 skill `hd2d-diorama` | hero-horde-idle（2026-10-23 抽出，改用前後 22 張固定種子截圖逐位元組相同）。**只有一個原型用**：使用者要求抽出 |
| 放置橫向捲軸：[`march_strip.gd`](addons/proto_kit/march_strip.gd)＋[`parallax_layer.gdshader`](addons/proto_kit/parallax_layer.gdshader) | 隊伍自己往前走、遇怪、停下來打、怪倒下、繼續走；遠景、道具、地面各自的捲動速度與傷害數字 | hero-horde-idle 的行軍畫面；taskbar-hero（`scripts/wave_arena.gd`、`shaders/battle_parallax.gdshader`）與 erwin-run 各有一份捲動，尚未改用 |
| [`scene_builder.gd`](addons/proto_kit/scene_builder.gd) 的 `open_scene`、`put` | 用腳本修改**已存在**的 scene（像編輯器那樣打開、換掉或插入一個節點、存回去），可以重跑 | hero-horde-idle（`tools/style_dialogs.gd`、`restyle_result.gd`）；debt-commission 的 `tools/add_*` 各寫了一份同樣的開檔，已套用過，沒有回頭改 |
| [`nine_slice.gd`](addons/proto_kit/nine_slice.gd) | 用一張小 PNG 框住任意大小的按鈕與對話框（9-slice `StyleBoxTexture`），按鈕五種狀態一次設好、按下內容下沉 | hero-horde-idle（`tools/style_theme.gd`）；debt-commission、survivor-series、taskbar-hero 各自手寫 `texture_margin_*`，尚未改用 |
| [`screenshot.gd`](addons/proto_kit/screenshot.gd) | 截圖工具：存成 `<寬>x<高>_<名稱>.png`、輸出資料夾取第一個 `--` 參數、headless 時明講而不是存空圖 | hero-horde-idle 的三支 `tools/capture_*.gd`；erwin-run、survivor-series、taskbar-hero、luffy-marineford 的截圖腳本各寫一份，尚未改用 |
| [`scene_router.gd`](addons/proto_kit/scene_router.gd) | 換畫面：淡出、換 scene、淡入，順便交值給下一個畫面（`go(path, hand)`／`take(key, 預設)`），換的途中擋住點擊與第二次換頁 | hero-horde-idle（`scripts/app.gd`）。**只有一個原型用**：使用者要求抽出（2026-10-23） |
| [`store_front.gd`](addons/proto_kit/store_front.gd) | 內購與獎勵廣告的介面，內建測試商店（不收錢、非消耗品記在檔案裡可恢復購買、廣告卡片用遊戲時間倒數）；換真的 SDK 不用改畫面 | hero-horde-idle（`scripts/store.gd`）。**只有一個原型用**：同上 |
| [`gacha.gd`](addons/proto_kit/gacha.gd) | 抽卡：機率、保底、限時角色占比，亂數用遊戲自己的串流（存檔重開不會重抽） | hero-horde-idle（`domain/progression.gd`）。**只有一個原型用**：同上 |

GDScript、Godot 4.7。只用於 `prototypes/`，不接進 `publish.sh`（見 [ADR 0001](../docs/adr/0001-prototypes-live-in-godogen.md)）。

本輪生命週期重構與相容性見 [P0 重構紀錄](docs/REFACTOR-P0.md)；遊戲副本尚未同步，執行測試延期。

存檔驗證回呼、備份政策與相容性見 [SaveSlots 契約](docs/SAVE-SLOTS.md)。

## 新原型怎麼接

1. 建好 Godot 專案，資料夾要有 `project.godot`。可以用編輯器建，或手寫最小版：

   ```ini
   config_version=5

   [application]
   config/name="my-proto"
   config/features=PackedStringArray("4.7", "GL Compatibility")
   ```

2. 把 kit 複製進去。在 `prototypes/godot-kit/` 執行：

   ```bash
   ./sync.sh my-proto        # 產生 prototypes/my-proto/addons/proto_kit/
   ```

3. 在程式裡 preload 需要的模組。模組都沒有 `class_name`，不會和專案自己的類別撞名：

   ```gdscript
   const Synth = preload("res://addons/proto_kit/synth.gd")
   const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
   ```

   測試檔則是繼承：`extends "res://addons/proto_kit/test_kit.gd"`。

4. `addons/proto_kit/` 要和專案其他檔案一起 commit，別人 clone 下來才載入得到。

`addons/proto_kit/` 只是副本，**不要直接改**，下次同步會被覆蓋。要改就改 `godot-kit/`，流程見文末「維護」。

## synth.gd：佔位音效

每個函式都回傳可直接播放的 `AudioStreamWAV`（16-bit 單聲道 22050 Hz）。

| 函式 | 聲音 |
|---|---|
| `Synth.ramp(freq_a, freq_b, dur, vol_a = 0.5, vol_b = 0.5, curve = 1.0)` | 正弦波從 `freq_a` 滑到 `freq_b`，音量從 `vol_a` 變到 `vol_b`。`curve > 1` 讓變化集中在後段。頭尾各有 6 ms 淡入淡出，不會爆音 |
| `Synth.click(dur, vol = 0.4, decay = 24.0)` | 快速衰減的噪音，像撞擊、按鍵。`decay` 越大越短促。固定 seed，每次都是同一個聲音 |
| `Synth.notes(freqs, note_dur, soft = false)` | 依序播放一串音符，每個長 `note_dur` 秒，起音快、尾音漸弱。`soft = false` 偏方波、有晶片音感；`true` 是純正弦 |
| `Synth.to_stream(data)` | 把自己算好的 16-bit PCM 包成 stream |

```gdscript
var player := AudioStreamPlayer.new()
add_child(player)
player.stream = Synth.ramp(180.0, 340.0, 1.2, 0.1, 0.4, 1.4)  # 上升的期待音
player.play()

player.stream = Synth.notes([523.25, 659.25, 783.99], 0.1)     # 升三音的成功音效

var bgm := Synth.notes([261.63, 329.63, 392.0, 329.63], 0.8, true)  # 循環背景音
bgm.loop_mode = AudioStreamWAV.LOOP_FORWARD
bgm.loop_end = bgm.data.size() / 2   # 16-bit 單聲道：一個 sample 佔 2 bytes
```

Web 匯出用 Sample 播放模式，執行期調 player 的 pitch 或音量幾乎沒作用。要有滑音、漸強，就用 `ramp` 把變化烘進聲音本身。

## atomic_file.gd：安全存檔

寫入流程：先寫 `路徑.tmp`，flush 後讀回比對，確認無誤才改名覆蓋正式檔。任何一步失敗，正式檔都維持原樣。

| 函式 | 說明 |
|---|---|
| `AtomicFile.write_text(path, text) -> Error` | 寫文字，例如 JSON |
| `AtomicFile.write_var(path, value) -> Error` | 寫 Godot Variant。格式與 `FileAccess.store_var(value, false)` 完全相同，用 `FileAccess.get_var()` 讀回 |
| `AtomicFile.write_bytes(path, bytes) -> Error` | 寫原始位元組，前兩個函式都經過這裡 |
| `AtomicFile.read_bytes(path) -> PackedByteArray` | 讀檔；檔案不存在或讀不到時回傳空陣列 |

- 回傳 `OK` 才算成功。資料夾不存在時會自動建立。
- 路徑直接傳 `user://...`，不要先 `globalize_path`。Web 版要走 `user://` 才會存進瀏覽器的 IndexedDB，換成絕對路徑就不會永久保存。
- 寫入途中會出現 `.tmp`。平台不允許直接覆蓋時，會短暫出現 `.old`，commit 完就刪掉。清理存檔的程式要把這兩個副檔名一起算進去。

kit 只負責「寫進去」這一步。要不要留 `.bak`、讀檔前怎麼驗證、主檔壞了怎麼還原，要看各遊戲的存檔格式，所以留在各專案。常見寫法是先把「確認可讀的舊主檔」備份成 `.bak`，再寫新檔：

```gdscript
const SAVE_PATH := "user://save.json"

static func save(state: Dictionary) -> Error:
	var current := _load(SAVE_PATH)
	if not current.is_empty():   # 只備份讀得懂的舊檔，壞檔不會蓋掉好的 .bak
		var backup_error := AtomicFile.write_text(SAVE_PATH + ".bak", JSON.stringify(current))
		if backup_error != OK:
			return backup_error
	return AtomicFile.write_text(SAVE_PATH, JSON.stringify(state))

static func load_state() -> Dictionary:
	var state := _load(SAVE_PATH)
	return state if not state.is_empty() else _load(SAVE_PATH + ".bak")

static func _load(path: String) -> Dictionary:
	var text := AtomicFile.read_bytes(path).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	return parsed if parsed is Dictionary else {}
```

實際例子：pixel-monster 的 `domain/save_service.gd`（JSON，含 schema 驗證）、debt-commission 的 `scripts/save_slots.gd`（`write_var`，18 個手動存檔欄位）。

## test_kit.gd：headless 測試

測試檔繼承它，就能直接用下面這些成員：

| 成員 | 說明 |
|---|---|
| `_expect(condition, label)` | 斷言。失敗時記下 `label` 並印出 `FAIL: label` |
| `_finish(suite)` | 印出 `SUITE PASSED` 或 `SUITE FAILED: n`，並以 0／1 結束。每個測試檔最後都要呼叫 |
| `failures`、`checks` | 失敗清單與斷言次數 |
| `await _frames(count = 1)` | 等幾幀，讓 UI 版面和動畫跑完 |
| `await _until(condition, label, timeout = 5.0)` | 等到 `condition.call()` 為 true。逾時記一筆 `timed out: label` 後繼續，不會卡死 |
| `await _tap(at)` | 在 viewport 座標點一下 |
| `await _drag(from, to, hold)` | 按下、分六步移到 `to`、停 `hold` 秒、放開。涵蓋長按、滑動、拖曳 |
| `_mouse(at, pressed)`、`_move(at)` | 單一滑鼠事件，自己組手勢時用 |
| `await _press(button)` | 像玩家一樣點按鈕：先捲進可見範圍，再依序送 hover、按下、放開。按鈕 disabled 時記為失敗 |

`_tap` 和 `_drag` 直接把事件推進 root viewport，適合點畫面上任意位置、測手勢。`_press` 經過 `Input`，會觸發 hover、focus 和 ScrollContainer 的處理，適合點選單按鈕。

**純邏輯測試**：不需要場景樹，全部在 `_init` 裡跑完。

```gdscript
extends "res://addons/proto_kit/test_kit.gd"

const Rules = preload("res://domain/rules.gd")

func _init() -> void:
	_expect(Rules.damage(10, 2) == 8, "armor reduces damage")
	_expect(Rules.damage(1, 5) == 0, "damage never goes negative")
	_finish("RULES TESTS")
```

**UI 測試**：要等場景樹準備好，所以從 `_init` 延後呼叫 `_run`。

```gdscript
extends "res://addons/proto_kit/test_kit.gd"

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(480, 900)   # headless 視窗預設只有 64x64，按鈕會落在視窗外
	var main: Control = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	await _press(main.find_child("StartButton", true, false))
	await _until(func() -> bool: return main.started, "game starts")
	_expect(main.score == 0, "new game starts at zero")
	_finish("MAIN UI TESTS")
```

需要在失敗訊息加上下文（例如目前在哪個劇情節點）時，可以在子類別覆寫 `_expect`，簽名要保持一致。debt-commission 的 `tests/test_vn_shell.gd` 就是這樣做。

執行：

```bash
godot --headless --path . --editor --quit            # 第一次或 clone 後先 import，建立 class 快取
godot --headless --path . --script res://tests/test_rules.gd
```

Godot 遇到 SCRIPT ERROR 時仍可能以 0 結束，測試會顯示成通過。CI 或腳本要同時檢查 log：

```bash
log=$(mktemp)
godot --headless --path . --script res://tests/test_rules.gd >"$log" 2>&1; rc=$?
grep -E 'SCRIPT ERROR|Parse Error|Failed to load script' "$log" && rc=1
exit $rc
```

## scene_builder.gd：用腳本存 scene

**給以後的產生器腳本用；已套用過的一次性腳本不要回頭改。** sugarcane-tanks 與 taskbar-hero 的 `tools/build_scenes.gd` 各有一份同樣的 owner／計數／驗證函式（sugarcane-tanks 叫 `_save`、`_own`、`_count`…；taskbar-hero 叫 `_save_scene`、`_assign_scene_owners`、`_count_nodes`），這個模組是兩份的聯集，收成 `static func`。那些腳本已經套用過，產出的 scene 之後又被改過（sugarcane-tanks 的檔頭就寫了不要 `--force`），改成呼叫這個模組只有風險，所以目前沒有原型採用，只有 kit 的測試在用。

為什麼要用腳本存：`PackedScene.pack()` 寫出的檔和編輯器存的一樣，編輯器打開就能直接調整（見 AGENTS.md「Godot 開發」）。但 `pack()` 只存 `owner` 是根節點的節點，其餘的**不報錯就丟掉**，所以 `save_scene` 先設好 owner，存完再重新載入驗證。

| 函式 | 說明 |
|---|---|
| `SceneBuilder.save_scene(root, path, options = {}) -> Dictionary` | 設 owner、`pack`、存檔，再以 `CACHE_MODE_IGNORE` 重新載入，比對前後節點數與子 scene 引用。資料夾不存在會先建。**一定會釋放 `root`**，呼叫後不要再用 |
| `SceneBuilder.add(parent, child, node_name = "") -> Node` | `add_child` 並回傳 `child`。名稱可讀（同名加數字），不會存出 `@Label@2` |
| `SceneBuilder.instance(path) -> Node` | 實例化子 scene。`pack()` 因此存成乾淨的引用，只留你改過的屬性；一般的 `instantiate()` 會把子 scene 根節點的非預設屬性（位置、顏色…）複製成覆寫 |
| `SceneBuilder.unique(node) -> Node` | 標記成 `%唯一名稱`，回傳同一個節點，所以能包在 `add()` 裡 |
| `SceneBuilder.own_nodes(root)`、`SceneBuilder.count_nodes(node) -> int` | `save_scene` 內部的兩步。想在存檔前自己檢查節點樹時才直接呼叫 |

`save_scene` 回傳 `{"ok": bool, "skipped": bool, "nodes": int, "refs": Array[String], "error": String}`：

- `nodes`：建了幾個節點，含子 scene 實例裡面的；跳過時是 0。`refs`：存下來的 scene 引用到的子 scene 路徑，不重複。
- `options["expected_refs"]`：必須出現在存下來的 scene 裡的子 scene 路徑，缺一個就失敗。
- `options["overwrite"] = true`：覆蓋既有檔案。預設**檔案已存在就跳過**（`ok` 與 `skipped` 都是 true，不動檔案），免得重跑把編輯器裡的手動調整蓋掉。
- 失敗時 `ok = false`、`error` 寫原因，並 `push_error`。檔案如果是這次呼叫新建的就刪掉，下次重跑才不會跳過一個壞 scene；用 `overwrite` 蓋掉的舊檔已經換掉、不會還原，覆蓋前先看 `git diff`。

Owner 規則：自己建的節點都設 `owner = root`；**子 scene 的實例只有根節點設 owner**，裡面的節點屬於那個子 scene，設了會被多存一份。所以把節點加在實例底下會被 `pack()` 丟掉，`save_scene` 會以「節點數對不上」失敗。`unique()` 同理只對自己加的節點有效：標在實例裡面的節點會被**默默忽略**（`ok` 仍是 true，父 scene 取不到 `%名稱`）。

一支迷你產生器（`godot --headless --path . --script res://tools/build_menu.gd`）：

```gdscript
extends SceneTree
const SceneBuilder = preload("res://addons/proto_kit/scene_builder.gd")

func _initialize() -> void:
	_build.call_deferred()

func _build() -> void:
	var menu := Control.new()
	menu.name = "Menu"
	SceneBuilder.add(menu, SceneBuilder.unique(Label.new()), "Title")   # 存檔後用 %Title 取得
	SceneBuilder.add(menu, SceneBuilder.instance("res://ui/panel.tscn"), "Panel")
	var result := SceneBuilder.save_scene(menu, "res://ui/menu.tscn", {"expected_refs": ["res://ui/panel.tscn"]})
	quit(0 if result.ok else 1)
```

套用過之後，在腳本檔頭註明重跑會被拒絕，例如 `## Applied 2026-10-03. Re-running is rejected: the scenes exist and were edited by hand; do not overwrite.`

腳本在 `quit()` 之前出 SCRIPT ERROR，headless 程序不會結束，跑的時候加 `timeout`。

## sfx_bank.gd：依事件名播音效

遊戲只說「發生了什麼」（`sfx.play(&"hit")`），聲音從哪來由這個模組決定。來源是 sugarcane-tanks 的 `game/sfx.gd`，邏輯原封不動搬來；遊戲專屬的三張表（合成的佔位音、借用表、長音效表）由遊戲的子類別填，sugarcane-tanks 的 `game/sfx.gd` 現在只剩這三張表。沒有 `class_name`，用繼承的：`extends "res://addons/proto_kit/sfx_bank.gd"`。

| 成員 | 說明 |
|---|---|
| `play(sound, min_gap = 0.035)` | 播一個事件，用 `voices` 個 `AudioStreamPlayer` 輪流播。**一定發 `played`**：沒有聲音、被 `min_gap` 擋掉、沒有 voice 都一樣。`min_gap`（秒）內同一個事件的第二次呼叫被丟掉；`0.0` 表示不擋 |
| `signal played(sound)` | 每次 `play()` 都發。測試與機器人用它計數 |
| `stream_for(sound) -> AudioStream` | 這個事件現在會播的串流，沒有聲音是 `null` |
| `source_of(sound) -> String` | 聲音從哪來：檔案路徑、`"synth"`、`"<事件> (borrowed)"`（借的是哪個事件），沒有聲音是 `""` |
| `refresh()` | 忘掉查過的結果。查找結果會被記住，之後新放進去或刪掉的檔案要呼叫它才看得到（或重新執行遊戲）；改了 `sound_dir`、`_streams`、`fallback` 之後也要 |
| `sound_dir`（`res://assets/sfx`）、`voices`（10）、`volume_db`（-6） | 匯出欄位，在 `_ready` 之前定好 |
| `_streams: Dictionary` | 事件名 → 合成的佔位音，用 `Synth` 做 |
| `fallback: Dictionary[StringName, StringName]` | 事件名 → 它沒有自己的聲音時借用的另一個事件。不能繞圈（a 借 b、b 借 a） |
| `long_sounds: Dictionary` | `{事件: {"seconds": 秒, "gain_db": dB}}`，見下方「長音效」 |

```gdscript
extends "res://addons/proto_kit/sfx_bank.gd"      # game/sfx.gd，掛在主 scene 的一個 Node 上

const Synth = preload("res://addons/proto_kit/synth.gd")

func _ready() -> void:
	_streams = {
		&"hit": Synth.click(0.05, 0.3, 40.0),
		&"boom": Synth.click(0.35, 0.5, 9.0),
	}
	fallback = {&"enemy_die": &"boom"}                             # 沒有自己的聲音，就用 boom 的
	long_sounds = {&"rev": {"seconds": 0.7, "gain_db": -6.0}}      # 5 秒的檔案只播 0.7 秒，小聲一點
	super()                                                        # 建 voice：表要在這之前填好

# 之後在任何地方：
#   sfx.play(&"hit")
#   sfx.play(&"enemy_die", 0.0)                                    # 不要最小間隔
#   sfx.played.connect(func(sound: StringName) -> void: heard.append(sound))
```

**找聲音的順序**（查過就記住）：

1. `sound_dir` 裡的 `<事件>.ogg`，沒有就 `<事件>.wav`。**檔名就是事件名，放一個同名檔案就換掉聲音，不用改程式。** 編輯器還沒匯入的檔案也讀得到（直接從硬碟讀）。
2. `_streams` 裡同名的佔位音。
3. `fallback` 指向的那個事件的聲音（它的檔案或佔位音）。
4. 都沒有：靜音。`stream_for` 回 `null`、`source_of` 回 `""`、`play()` 不報錯。借用的對象也沒有聲音時一樣靜音。

**長音效**：檔案比事件長很多時（5 秒的引擎聲配不到 1 秒的預警），`long_sounds` 讓它播 `seconds` 秒後淡出 0.12 秒（`CLIP_FADE`）再停；音量加上 `gain_db`；同一個事件還在響時不會再疊一個（不同事件可以同時響）。voice 被別的聲音接手時，它的淡出作廢，音量也回到 `volume_db`。

**`min_gap` 用牆上時鐘**（`Time.get_ticks_msec()`）：耳朵聽到的是真實時間，節流音效也該如此。**玩法邏輯不要抄這個寫法**：`--fixed-fps` 的測試裡，遊戲時間比牆上時間快很多，用牆上時鐘做的鎖或冷卻會把機器人的點擊全吞掉（sugarcane-tanks 的選卡鎖踩過）。玩法的計時用遊戲時間，例如 `create_timer(秒, true, false, true)`。

**測試**：`tests/test_proto_kit.gd` 的 `_test_sfx_bank` 在 `user://` 底下寫幾個靜音檔當 `sound_dir`（`.ogg` 是內嵌的 2.7 KB 固定檔，GDScript 存不出 ogg），逐條驗：檔案優先於佔位音、`.ogg` 優先於 `.wav`、借用與靜音、`refresh()`、voice 輪流、`min_gap`、長音效的截斷／音量／不疊加／接手後作廢。每一條都各弄壞過一次確認測試會失敗（記在 `.claude/tasks/sugarcane-art/kit-sfx-report.md`）。

實際例子：sugarcane-tanks 的 `game/sfx.gd`（13 個合成音、6 筆借用、2 個長音效）。

## haptics.gd：手機震動

手機馬達的規則收成一個 `RefCounted`：三級強度、節流、玩家開關與強度縮放、時鐘可注入。來源是 sugarcane-tanks 的 `game/juice.gd`，規則原封不動搬來；`juice.gd` 現在每次 `haptic()` 時把自己的設定寫進一個 `Haptics`，再呼叫它的 `buzz()`。

| 成員 | 說明 |
|---|---|
| `buzz(tier)` | 依規則（見下）震一下。`tier` 是 `durations_ms`、`amplitudes` 的索引，0 最輕。桌面沒有馬達，但規則放行時一樣發 `vibrated`，測試可以用它計數 |
| `signal vibrated(duration_ms, amplitude)` | 規則放行了一下。**不管這台裝置有沒有馬達都會發** |
| `supported() -> bool` | 這台裝置能不能震，問一次、記起來。Android、iOS：能。網頁：要是觸控裝置，而且瀏覽器有 `navigator.vibrate`。桌面：不能。拿來隱藏設定裡的震動開關 |
| `enabled`（true）、`scale`（1.0） | 玩家的開關；縮放每一下的長度（不縮放強度），0 = 完全不震 |
| `min_gap_ms`（70）、`max_per_second`（6） | 兩下之間至少隔多久；任何一秒內最多幾下 |
| `durations_ms`（`[14, 38, 90]`）、`amplitudes`（`[0.35, 0.65, 1.0]`） | 每一級的長度（ms）與強度（0..1，只有 Android 用強度）。短於約 10 ms 多數手機沒感覺，長於約 150 ms 是嗡聲不是打擊感。`amplitudes` 是 `PackedFloat64Array`：Float32 會把 0.35 讀回 0.3499999940395355，`vibrated` 就不再等於你設的值 |
| `clock: Callable` | 規則用的毫秒。空 = 牆上時鐘（`Time.get_ticks_msec()`，馬達本來就跑在真實時間）。測試與機器人要設一個跟著遊戲時間走的：`--fixed-fps` 時牆上時間比遊戲快很多，規則會把幾乎每一下都丟掉。**設定時會忘掉之前的震動** |
| `now_ms() -> int` | 規則現在用的時間（`clock` 或牆上時鐘） |

```gdscript
const Haptics = preload("res://addons/proto_kit/haptics.gd")

var haptics := Haptics.new()

func _ready() -> void:
	haptics.enabled = saved.haptics                  # 玩家的開關
	switch_row.visible = haptics.supported()         # 沒有馬達的裝置不顯示開關

func on_enemy_died() -> void:
	haptics.buzz(0)                                  # 小事：輕輕一下

func on_boss_died() -> void:
	haptics.buzz(2)                                  # 大事：重重一下
```

**規則**（都在 `buzz()` 裡）：

1. `enabled` 關，或 `scale` 為 0：什麼都不做。
2. 兩下之間至少 `min_gap_ms`，任何一秒內最多 `max_per_second` 下，所以一群怪同時死掉時手機不會一直嗡。
3. 較弱的一下不會打斷還沒結束的較強的一下（手機上新的一下會取代正在震的那一下）。

**比上一下更大級的，不受第 2 條限制**：被爆擊打死的 Boss 是先 small（爆擊）再 large（死亡），在同一幀，large 不能被吃掉。

**為什麼網頁版要查觸控**：桌面 Chromium 也有 `navigator.vibrate` 這個函式（用 `tools/web/web_probe.mjs` 以桌面視窗量過，`typeof navigator.vibrate` 是 `'function'`），只查函式會讓桌面以為自己能震；iPhone Safari 則完全沒有它。所以探測字串 `Haptics.WEB_HAPTICS_PROBE` 還要求 `navigator.maxTouchPoints > 0` 或 `(pointer: coarse)`。要先查而不是直接呼叫，是因為 Godot 的網頁端對每一次不可能成功的 `Input.vibrate_handheld` 都會讓瀏覽器 `console.warn`（pixel-monster 的 `Input.vibrate_handheld(35)` 就是這樣）。`web_probe.mjs` 直接讀這個常數的字串，在桌面與手機各算一次，確認「桌面不震、手機震」；它依序找 `--haptics-source`、`<專案>/addons/proto_kit/haptics.gd`、`<專案>/game/juice.gd`，所以探測字串要維持單行的 `const WEB_HAPTICS_PROBE: String = "..."`。

**沒有在真機上驗證過**：平台行為照 Godot 與瀏覽器的文件寫，測試與機器人都用 `vibrated` 計數。每條規則、`vibrated` 的長度與強度、`clock` 清狀態、`supported()` 只問一次、探測字串在 `tests/test_proto_kit.gd` 的 `_test_haptics` 都有斷言，且各弄壞過一次確認測試會失敗（記在 `.claude/tasks/sugarcane-art/kit-haptics-report.md`）。

## time_control.gd：hit stop

唯一碰 `Engine.time_scale` 的地方。選單暫停用 `tree.paused`，兩者不互搶。放在遊戲 scene 的一個 Node 上（`process_mode` 設 Always）：

```gdscript
time_control.hit_stop(0.06)          # 一般打擊
time_control.hit_stop(0.2, true)     # Boss 死亡：略過冷卻，只會拉長進行中的停頓、不會縮短
time_control.reset()                 # 重新開始或離開場景
```

停頓有冷卻（`hit_stop_cooldown`，預設 0.25 秒）：一整間房的擊殺不會每一格都卡住遊戲。停頓的長度用牆上時鐘（玩家感覺到的就是這個），所以不要拿它做玩法計時；`clock` 可以注入，測試用。離開場景樹一定把速度還原成 1。

## music.gd：淡入淡出的背景音樂

```gdscript
music.play(room_theme)     # 不同的一首：舊的淡出、這首淡入，並自動設成循環
music.play(room_theme)     # 同一首：什麼都不做（一間房走到下一間，音樂不重來）
music.stop()               # 淡出成靜音
```

用場景裡的 `AudioStreamPlayer` 子節點（兩個就夠：一個淡出、一個淡入），不夠的自己補。節點的 `process_mode` 設 Always（暫停時也照常），淡入淡出不受 `Engine.time_scale` 影響，所以 hit stop 不會把它拉長。要有具名曲目（房間曲、Boss 曲）就繼承它再加 export：`extends "res://addons/proto_kit/music.gd"`，sugarcane-tanks 的 `game/music.gd` 就只有那兩行 export。

## camera_shake.gd：trauma 震屏

`RefCounted`，由擁有相機的節點每幀呼叫 `step(delta)`：

```gdscript
var shake := CameraShake.new()
shake.camera = $Camera2D
func _process(delta: float) -> void: shake.step(delta)
shake.add_trauma(0.25)            # 小打擊
shake.add_trauma(0.85)            # Boss 死亡
shake.add_trauma(0.25, 0.35)      # 這種事件最多把 trauma 推到 0.35：連續暴擊會悶悶地震，不會變成大震
```

只動 `Camera2D.offset` 與 `rotation`，不碰身體或相機位置，瞄準與碰撞不受影響。動作是兩個頻率不相干的正弦波，不是每幀亂數（那會嗡嗡抖）；trauma 歸零的那一格把相機放回正中。`shake_scale = 0` 就完全不震（無障礙選項）。轉角要 `Camera2D.ignore_rotation` 關掉才看得到。

## floating_stick.gd：浮動搖桿

放在一個鋪滿觸控區的 `Control` 上，底下要有兩個唯一名稱的子節點 `%Base`（圓形底座）與 `%Knob`（搖桿頭，在底座裡）。外觀（大小、StyleBox、透明度）都在遊戲自己的 scene 裡。讀滑鼠事件，所以觸控（Godot 預設把觸控轉成滑鼠）、桌面滑鼠與 `test_kit` 的 `_drag` 都能用：

```gdscript
var direction: Vector2 = stick.vector      # 螢幕向量：x 右、y 下，長度 0..1，死區內是 0
var forward := Vector2(stick.vector.x, -stick.vector.y)   # 3D 要「y 向前」就自己翻
stick.release()                            # 遊戲在手指底下被暫停時，結束這次觸控
```

平時 `%Base` 隱藏，按下才在手指下出現，放開就消失。目前只有浮動模式；seichi-pov 的固定搖桿讀的是觸控事件、輸出 y 向前，要換成這支得先加固定模式，它有未提交的修改，沒動。

## scene_loader.gd：載入畫面的邏輯

載入畫面的外觀（進度條、百分比、提示、錯誤與重試鈕）是遊戲自己的 scene；這支只管「讀取」：

```gdscript
var loader := SceneLoader.new()
loader.request("res://main.tscn")                      # 檔案不存在或請求被拒：回 false，loader.failed
func _process(delta: float) -> void:
    var packed: PackedScene = loader.step(delta)       # 讀完、且進度條滿了一小段時間才給，否則 null
    bar.value = loader.shown * 100.0
    if loader.failed: ...顯示錯誤，重試鈕呼叫 loader.request(path)
    elif packed != null and get_tree().change_scene_to_packed(packed) != OK: loader.fail()
func _exit_tree() -> void: loader.cancel()             # 沒人領的載入任務要收掉，否則會洩漏
```

`shown` 只往前走、不會跑在真正的讀取進度前面、也不會跑在時鐘前面（`min_show_time`，所以畫面不會一閃而過；沒有執行緒的網頁版一次讀完，進度條仍用這段時間填滿），每秒最多走 `fill_speed`，滿了再停 `hold_at_full` 秒才交出場景。只有狀態是 LOADED 才放行：進度值可能比狀態早一點到 1.0。**沒有執行緒的網頁版在呼叫 `request()` 的那一刻就讀完了**，所以要先讓畫面畫出來（等兩幀）再呼叫。測試裡讓載入失敗的做法：隨機位元組、副檔名 `.scn`（引擎只印 `Unrecognized binary resource file`）；文字 scene 寫壞會印 `Parse Error`，會被 kit 的 log 檢查當成失敗。

## pixel_vfx.gd：像素打擊特效

PokéSurvivor 式的像素特效：方塊粒子（`burst`、`spark`、`trail`）、格子形狀（`ring`、`slash`、`star`、`pop`、`caption`），以及 shader（`explosion` 短爆竹、`smoke` 薄霧、`gas` 低矮臭氣）。素材像素格由 `pixel` 統一；煙與氣體採半透明填色和離散輪廓，不用抖動點。亂數獨立於遊戲。

地面圈由 `ground_z_index=-1` 的子層繪製，其餘跟隨 Fx 圖層。`slash` 只畫揮擊，實際碰撞後才呼叫 `star`。字幕至少間隔 `caption_interval=0.45` 秒。粒子／形狀／shader 有各自上限，`stats()` 提供真實計數、預算與略過數；形狀保留最多 8 格給命中。會造成傷害的持續區域必須自帶場景視覺，不透過可略過的 `effect()`。
```gdscript
fx.spark(chest, direction, &"hit")
fx.effect(&"explosion", at, Vector2.ONE * 180, 0.3, &"fire")
fx.register(&"cross", func(e, left): ...)   # 新的形狀
fx.shaders[&"shockwave"] = preload("...")   # 新的 shader 特效，模板見 pixel_vfx.gdshaderinc
```

不跳視窗地看每種特效：`vfx_gallery.gd`（用法在檔頭，要套 `xvfb-run`）。完整做法、規則、怎麼新增特效與踩過的坑：skill `pixel-vfx`（`skills/pixel-vfx/`）。採用：survivor-series。

## sprite3d：2D 角色立在 3D 世界

規格（每條規則的理由、數值出處、素材管線、驗收清單）在 skill `sprite-actors-3d`（`skills/sprite-actors-3d/`）；這裡只列程式。

| 檔案 | 用途 |
|---|---|
| `sprite3d.gdshader` | 角色、敵人、道具。節點用 uniform（`frame`、`facing`、`flash`、`dissolve`、`outline`）；MultiMesh 開 `use_instance_custom`（格號、閃白、面向 ×(1＋溶解)、走路相位）與 `use_instance_color`（rgb 色調、alpha 描邊身分） |
| `sprite3d_xray.gdshader` | 主角被擋住時的條紋剪影（`render_priority` 比本體高） |
| `sprite3d_ghost.gdshader` | 殘影（閃避、衝刺） |
| `sprite3d_shadow.gdshader` | 腳下的橢圓影子：平地和本體共用實例；高度場開 `ground_from_instance` 另一批；`stepped` 改成兩段硬邊 |
| `sprite3d.gdshaderinc` | 上面幾支共用的 billboard、腳底、翻滾、描邊取樣 |
| `sprite3d_sheet.gd` | 一個角色的圖集資料：`view_angle()`、`direction()`（遲滯）、`cell()`（鏡像列回傳 facing −1）、`instance_custom()`／`instance_color()`、`from_json()` |
| `sprite3d_actor.gd` | 少量角色用的 `@tool` Node3D：依鏡頭選方向、播動作；預設自己走 Engine 時間，或 `auto_advance = false`＋`step(game_delta)` 跟遊戲時鐘；執行時每個實例複製自己的材質，編輯器裡不自己改 scene |
| `sprite3d_gallery.gd` | 不開遊戲看效果：三種俯角的 8 方向一圈＋MultiMesh 的描邊、閃白、溶解、翻滾（用法在檔頭，要套 `xvfb-run`） |
| `tools/sprite_atlas.py` | manifest → `atlas.png`＋`sheets.json`：同角色同一縮放、腳底線對齊、1 texel 透明邊、像素模式（同角色共用色盤）；超出格子直接報錯，不偷偷縮小。`uv run --with pillow tools/sprite_atlas.py --self-test` |

```gdscript
const Sprite3DSheet = preload("res://addons/proto_kit/sprite3d_sheet.gd")
var sheet := Sprite3DSheet.from_json("res://assets/sprites/sheets.json", "hero")
sheet.apply(crowd_material)
dir[i] = sheet.direction(Sprite3DSheet.view_angle(facing[i], camera.global_basis), dir[i])
var drawn := sheet.cell(&"walk", dir[i], ticks[i])          # Vector2i(格號, facing)
mm.set_instance_custom_data(i, Sprite3DSheet.instance_custom(drawn.x, flash[i], drawn.y, phase[i]))
mm.set_instance_color(i, Sprite3DSheet.instance_color(Color.WHITE, Sprite3DSheet.ROLE_ELITE))
```

shader 預設值是 madara-survivor 的（`frames` 4×6、`lean` 1、`foot_gutter` 0.047）。horde-25d 的不同處（4×2 格、`lean` 0.35、無腳底帶、深色硬邊影子）寫在它自己的材質與 `tools/build_scenes.gd` 的 `LOOK`／`ACTOR`。

換成 kit 版時的驗證（2026-10-19）：兩個原型的測試都通過；同 seed 錄影，madara 第 10、39 格逐像素相同；horde-25d 第 10 格相同，第 39 格只差在主角 x-ray：舊版沒有往鏡頭推，會在主角自己身上畫條紋，kit 用 madara 的修法（`toward_camera` 0.35）。gallery 在 Compatibility 與 Mobile 渲染器畫面相同。

## sprite_inspector：sprite 動畫測試頁

檢查角色圖集有沒有切錯格、錯幀、腳底跳動。只讀不改：不會逐幀縮放角色，不會重排幀順序，也不寫回 sheet。

```bash
godot --path prototypes/<原型> res://addons/proto_kit/sprite_inspector.tscn
godot --path prototypes/<原型> res://addons/proto_kit/sprite_inspector.tscn -- --sheet res://resources/sheets/leader.tres
godot --path prototypes/<原型> res://addons/proto_kit/sprite_inspector.tscn -- --json res://assets/sprites/sheets.json
```

- **來源**：自動找專案裡所有用 `sprite3d_sheet.gd` 的 `.tres`，以及 `tools/sprite_atlas.py` 產生的 `sheets.json`（略過 `addons/` 與有 `.gdignore` 的資料夾）。sheet 只在程式裡建的原型，用 `--sheet` 指定存好的 `.tres`。
- **方向切換**：依 sheet 的方向數列出按鈕（8／4／2 向），顯示這個方向用的是哪一列、是不是鏡像，和 shader 選的格子一樣（走 `sheet.cell()`）。
- **速度與逐幀**：0.1x～4x，依每格的 `d`（tick）播放；`←／→` 逐格、空白鍵播放／暫停，下方縮圖列點一下跳到該格。
- **格線與檢查**：格子邊框、像素格（放大 6 倍以上時）、紅色腳底線（`cell_px − foot_px`）、藍色虛線（第 1 格的腳底）、黃色外框與腳點、中線、洋蔥皮（疊上一格）。右邊是整張圖集與格線、格號，目前動畫的格子是藍框，現在這格是橘框。
- **倍率**：「整格等比」用同一個倍率把整格放進畫面，所有幀共用，換幀時不會改；也可以選固定倍率。
- **自動檢查**（`sprite_check.gd`，也能在測試裡用）：格號超出圖集、空白格（錯誤）；圖碰到格子邊緣、同一動畫各幀腳底差超過 2 px、腳底不在腳底線上（警告）。點一列檢查結果就跳到那一格。

```gdscript
const SpriteCheck = preload("res://addons/proto_kit/sprite_check.gd")
var issues := SpriteCheck.check_sheet(load("res://resources/sheets/leader.tres"))   # [] = 沒問題
```

畫面是 `sprite_inspector.tscn`，用 `tools/build_sprite_inspector.gd` 產生後就當原始檔維護，重跑產生器要加 `-- --force`。中文字型依序找專案的 GUI 字型、專案裡第一個 `.ttf／.otf`、系統字型。已採用：skybound-blades（`tests/test_sprites.gd` 檢查全部角色 sheet）。

## anim_inspector3d：3D 骨架動作預覽頁

在 Godot 裡直接看 3D 角色的動作，不用錄影片：選模型、播放或逐格、轉鏡頭、串起好幾段動作，旁邊列出自動檢查。只讀不改：不寫回任何模型或動作檔。

```bash
godot --path prototypes/<原型> res://addons/proto_kit/anim_inspector3d.tscn
godot --path prototypes/<原型> res://addons/proto_kit/anim_inspector3d.tscn -- --dir "D:/repo/godot/hunyuan3d-colab/levi"
godot --path prototypes/<原型> res://addons/proto_kit/anim_inspector3d.tscn -- --model res://models/hero.glb
```

- **來源**：專案裡所有 `.glb／.gltf／.fbx`（略過 `addons/`、`build/`、有 `.gdignore` 的資料夾），加上 `--dir`、`--model` 和拖進視窗的檔案。專案外的檔案在執行期用 `FBXDocument`／`GLTFDocument` 載入，不必先複製進專案，也因此不套用專案的匯入設定。
- **動作**：模型自己的動作，加上**其他檔案裡骨頭名稱相同的動作**（Mixamo 的「Without Skin」動作檔、同一套 Kenney 角色），自動接到目前的模型上。不做 BoneMap 重定向：骨名不同的動作不會出現。
- **播放**：播放／暫停、時間軸拖曳、`←／→` 逐格（依動作的取樣間隔）、0.1x～2x、循環、「原地播放」（拿掉腰部水平位移，看 root motion 以外的動作）、黃線是腰部軌跡。
- **鏡頭**：左鍵拖曳旋轉、右鍵平移、滾輪縮放；前／側／後／上／斜五個預設；可以跟著腰部移動。地格 0.5 m，紅柱 1.6 m，紅線 X 軸、藍線 Z 軸（模型正面朝 +Z）。
- **串接**：雙擊或「＋加入」把動作排進清單，「▶ 播放串接」依序硬切播放。勾「下一段接在上一段結束的位置」時，下一段從上一段結束處開始（像遊戲控制器接手位移）。接縫姿勢差超過 5° 會列出來。
- **自動檢查**（`anim_check3d.gd`，也能在測試裡用）：單幀骨頭轉超過 30°（可能跳格）、腳低於地面 3 cm 以上、腰部位移（root motion）、串接接縫、模型尺寸（高度不在 0.2～20 m 時以 10 的次方放大縮小顯示，並提醒去改匯入設定，例如 Mixamo FBX 常見的 1.6 cm）。點一列跳到那一刻。

```gdscript
const AnimCheck = preload("res://addons/proto_kit/anim_check3d.gd")
var r := AnimCheck.report(player, skeleton, model_root, &"run", 1.0)  # {pops, lowest, hips_path, step, length}
var fit := AnimCheck.remap_clip(other_anim, "Skeleton3D", skeleton)  # {ok, anim}：把別的檔的動作接到這副骨架
```

畫面是 `anim_inspector3d.tscn`，用 `tools/build_anim_inspector3d.gd` 產生後就當原始檔維護，重跑產生器要加 `-- --force`。字型找法同 sprite_inspector，字級固定 15（不跟原型的大字主題）。直式專案裡單獨執行時，視窗會改成 1500×900 橫式。啟動時會把專案裡的模型全部載入一次，模型很多時開啟較慢。已採用：levi-strongest（只複製，沒有遊戲程式引用）。

## 類型掃描模組：升級三選一、升級樹、局內目標、UI 樣式與版型

2026-10-25 依[類型掃描研究](../../research/genre-scan/2026-10-25/README.md)寫成，**目前沒有原型採用**，收錄的理由是使用者要做成共用參考；第一個採用的原型負責回報 API 哪裡不順。測試：`tools/run_tests.sh prototypes/godot-kit genre_modules`。

- `card_draft.gd`、`upgrade_tree.gd`、`run_goals.gd`：純邏輯、`RefCounted`，亂數由呼叫端傳入的 `RandomNumberGenerator` 決定；資料格式寫在各檔檔頭，規格與驗收條件見研究資料夾的 `module-specs.md`。
- `ui/`：`UiTheme.build("<id>")` 在執行時產生 Theme，三個 `themes/<id>.tres` 是同一份 token 存成的 resource，供編輯器直接套用。版型 scene 只有排版與佔位文字，不接任何遊戲流程。開分頁、選牌抽屜等互動由採用的遊戲自己接 signal。
- **採用前要做**：
  - 字型：Theme 用的是 `SystemFont`，網頁版沒有系統字型會出現缺字方塊。採用的遊戲要換成自己打包的字型，並跑 `font_check.gd`。
  - 網頁匯出：`ui_styles.json` 不是 Godot resource，匯出設定要把 `*.json` 加進 include filter，或改用 `themes/*.tres`。
- 不要拿來取代 debt-commission 的銀魂和紙外觀（見 AGENTS.md）。

## Survivors 模組：自動施法、稀有度、一局時間軸、天賦、掉落收藏、寶箱

2026-10-26 依 [Azeroth Survivors 分析](../../docs/research/azeroth-survivors-2026-10-26.md)寫成，**目前沒有原型採用**。各模組怎麼在一局裡串起來，見該文件第 6 節「組合方式」。測試：`tools/run_tests.sh prototypes/godot-kit survivor_modules`（109 項檢查）。

- 全部是純邏輯 `RefCounted`，資料格式寫在各檔檔頭；給定種子時結果固定，都有 `to_dict`／`from_dict`。
- `auto_caster.gd` 只決定「打誰、打多少」；位置、碰撞、特效、傷害數字由遊戲處理。敵人用 `{id, pos, hp, max_hp, tags}` 傳入，`pos` 可以是 Vector2 或 Vector3（3D 量地面距離）。
- `rarity.gd` 的預設數值是從實際卡片讀到的近似值（例如史詩新法術 +34%、傳說升級冷卻 −23% 且 +2 目標），採用時依自己的平衡調整。
- `run_timeline.gd` 的亂數狀態以字串存檔：64 位元整數存成 JSON 數字會失去精度，讀回來的亂數序列就會不同。

## MMO 模組：節奏連招、精煉、寵物

2026-10-26 依[希望 Online 分析](../../docs/research/seal-online-2026-10-26.md)寫成，**目前沒有原型採用**，預定先接進 seal-meadow（順序見該文件第 7 節）。測試：`tools/run_tests.sh prototypes/godot-kit mmo_modules`（47 項檢查）。

- 全部是純邏輯 `RefCounted`，資料格式寫在各檔檔頭。
- `combo_input.gd` 不讀 `Input`：遊戲把按鍵和時間（秒）傳進 `press()`，每幀呼叫 `update()`。雙鍵和弦是在 `chord_window` 內按下的鍵，所以一個步驟要等這段時間過了才確定。節拍和容許誤差的預設值是暫定的，要實際試手感。
- `refine_ladder.gd` 的預設梯子照希望 Online：水晶 100%、紅寶石 70/60/50% 失敗只損失寶石、鑽石失敗退級或消失。維基沒寫鑽石和粉紅鑽石的成功率，那幾段是暫定值；用 `expected_stones()` 試算平衡。
- `pet_care.gd` 的經驗表與餵食公式照希望 Online 維基；進化配方、類型屬性、稀有加成由遊戲自己給。

## scene_builder.gd 的 open_scene、put：修改已存在的 scene

產生器建新 scene；已經存在、可能被人在編輯器裡調過的 scene，要用「打開、只改一處、存回去」的修補腳本。打開的方式要和編輯器一樣，否則會出錯：

- 用 `GEN_EDIT_STATE_MAIN` 實例化：子 scene 的實例保持是引用，存回去不會被攤平。
- 根節點的 `scene_file_path` 要清空：不清的話 `pack()` 會把它存成「繼承自己」的 scene。
- 存回去時把原本引用的子 scene 列進 `expected_refs`，少了一個就失敗。

```gdscript
var opened := SceneBuilder.open_scene("res://scenes/hud.tscn")   # {"root": Node, "refs": Array[String]}；檔案壞了 root 是 null
var column: Node = opened.root.get_node("Result/Panel/Column")
SceneBuilder.put(column, SceneBuilder.instance(RULE), "Rule", 1)    # 同名節點就地換掉；沒有就插在 index 1
opened.refs.append(RULE)
SceneBuilder.save_scene(opened.root, "res://scenes/hud.tscn", {"overwrite": true, "expected_refs": opened.refs})
```

修補腳本要寫成重跑結果不變（先檢查「已經改過了嗎」），因為重新產生某個 scene 之後要再跑一次。驗證方法：跑之前先備份，重跑後與備份比對，應該逐位元組相同。

## nine_slice.gd：9-slice 框

```gdscript
const NineSlice = preload("res://addons/proto_kit/nine_slice.gd")
var theme: Theme = load("res://ui/theme.tres")
NineSlice.button_states(theme, &"Button", "res://ui/frame/button%s.png", 14, Vector4(20, 8, 20, 8))   # 四邊固定 14 px、內距 (左, 上, 右, 下)
theme.set_stylebox(&"panel", &"Dialog", NineSlice.box(load("res://ui/frame/dialog.png"), 24, Vector4(34, 26, 34, 30)))
ResourceSaver.save(theme, "res://ui/theme.tres")
```

- `button_states` 讀 `button.png`、`button_hover.png`、`button_pressed.png`、`button_disabled.png`，`hover_pressed` 用 pressed 那張；缺的狀態用 normal 那張，連 normal 都沒有就什麼都不設、回 false。按下的兩種狀態內容下沉 `sink`（預設 2 px）。
- `frame(path)` 先找匯入過的資源，找不到就直接讀 PNG（`user://` 或還沒匯入），所以測試不必先匯入。
- 從 headless 工具腳本呼叫：載入 theme、只設這幾項、存回去，編輯器裡調過的其他項目保留。像素圖要搭配專案的預設材質過濾 nearest。

## screenshot.gd：截圖

```gdscript
const Screenshot = preload("res://addons/proto_kit/screenshot.gd")
var out := Screenshot.out_dir()               # 指令列 -- 後面的第一個參數，否則 user://shots
Screenshot.save(root, out, "home")            # -> <out>/390x844_home.png，資料夾不存在會建；回傳路徑，失敗回 ""
```

檔名帶解析度，同一個畫面用不同 `--resolution` 各截一次就能並排比較（16:9 與 19.5:9 手機）。`--headless` 沒有畫面可截，`save` 會 `push_error` 說明並回 ""，不會默默存一張空圖。要開視窗跑：`godot --path . --resolution 390x844 --script res://tools/capture_x.gd -- <輸出資料夾>`。

## scene_router.gd：換畫面與交值

當作 autoload scene 的腳本或腳本的基底。scene 是一個 `layer` 夠高的 `CanvasLayer`，底下放一個填滿畫面、唯一名稱 `%Fade` 的 `ColorRect`（顏色在 scene 裡設）；沒有 `%Fade` 就直接換、不淡入淡出。

```gdscript
extends "res://addons/proto_kit/scene_router.gd"      # scripts/app.gd：再加遊戲自己的共用狀態（存檔、設定）

App.go("res://scenes/main.tscn", {&"stage": 3})        # 淡出 → 換 scene → 淡入；回傳 false 表示正在換或檔案不存在
var stage: int = App.take(&"stage", 1)                 # 下一個畫面的 _ready 裡拿；單獨執行（測試）時用預設值
```

- 淡入淡出用 `PROCESS_MODE_ALWAYS`，換之前先解除暫停，所以暫停選單可以直接 `go()`。
- 換的途中 `busy()` 為 true：第二次 `go()` 會被忽略，淡出層擋住點擊。換完發出 `screen_changed(path)`。
- 畫面不要依賴 autoload 才能跑：`take()` 一定給預設值，測試才能直接 `instantiate()` 畫面。

## store_front.gd：內購與獎勵廣告

畫面只呼叫這四個，之後接真的金流與廣告 SDK 時不用改畫面：

```gdscript
await Store.buy(id)               # true = 付款成功；遊戲自己發放商品並存檔
await Store.restore()             # 買過的非消耗品 id（恢復購買，App Store 規定要有）
await Store.show_ad(place, skip)  # true = 廣告看完；skip = 玩家有免廣告，直接給獎勵
Store.is_test()                   # 測試商店回 true：賣東西的畫面要標「測試」
```

遊戲的 `store.gd` 繼承它，在 `_ready` 填 `products`（id → `CONSUMABLE` 或 `NON_CONSUMABLE`）再呼叫 `super()`，並覆寫 `_ad_card_shown`、`_ad_card_tick`、`_ad_card_hidden` 來顯示自己的廣告卡片（卡片是遊戲 scene 裡的節點）。商品名稱、價格、內容留在遊戲自己的資料裡，商店只認 id 與種類。

測試商店：不收錢、`buy()` 立刻成功；非消耗品記在 `test_file`，像商店帳號一樣重開還在；廣告是倒數 `ad_seconds` 秒**遊戲時間**的卡片（暫停時不算），同時只能有一支（`busy`）。測試把 `test_file` 指到別處、`ad_seconds` 設 0。接真的 SDK 時覆寫 `_charge`、`_restore_ids`、`_play_ad` 與 `is_test`。

## gacha.gd：抽卡

```gdscript
const Gacha = preload("res://addons/proto_kit/gacha.gd")
var tier := Gacha.tier(rng, RATES, pity >= PITY)       # RATES = [55, 30, 12, 3]（N、R、SR、SSR 的百分比）；保底時直接最高級、不抽亂數
var top := RATES.size() - 1
pity = 0 if tier == top else pity + 1
var unit := Gacha.pick(rng, pools[tier], featured if tier == top else -1, 0.5)   # 限時角色占該級的 50%，其餘平分
```

- 只是純函式：保底計數、角色池、亂數串流都由遊戲保管，亂數狀態跟著進度一起存，重開不會重抽。
- 用遊戲自己的 `RandomNumberGenerator`，不要用全域 `randf()`。共用同一個串流的話，其他系統一抽，每一抽都會跟著移動，固定種子的測試與平衡量測也會跟著變。
- 每抽的亂數順序固定，存了 `rng.state` 就不要改：等級一次 `randi_range`（保底時沒有）→ 有限時角色的等級一次 `randf` → 沒抽中限時角色再一次 `randi_range`。
- 機率說明頁顯示的數字要直接讀同一個 `RATES`，不要另外寫一份。

## HD-2D 場景組與放置橫向捲軸

怎麼組成一個場景（圖層順序、像素密度、光、鏡頭、預警、捲軸、驗證與坑）寫在 skill `hd2d-diorama`（`skills/hd2d-diorama/`），這裡只列入口：

```gdscript
extends "res://addons/proto_kit/hd2d_stage.gd"            # 舞台根節點：sprite_light(p)、step_lights(dt)、set_region_light(c)
army.lighting = stage.sprite_light                         # 像素角色不受光，附近點光加到色調上
env.environment = Hd2dLook.environment({"fog_depth_begin": 12.0})   # 在產生器裡建、存成 .tres
var stop: float = camera.play(preload("res://camera/volley.tres"), boss.global_position)   # shot_camera
fx.burst(at, 30, &"rock", 4.5, 4.0, 4)                      # pixel_vfx3d，每幀 fx.step(game_delta)
mark.set_instance_shader_parameter(&"fill", warn)          # ground_decal，所有標示共用一個材質
```

```bash
# 不開遊戲看整組：只用 kit 模組與程式畫的佔位圖
godot --path prototypes/godot-kit --rendering-method mobile --resolution 540x960 --script res://addons/proto_kit/hd2d_gallery.gd -- <輸出資料夾>
```

- 原型原本的 shader 改成 `shader_type`＋`render_mode`＋`#include` kit 的 `.gdshaderinc`，材質與 scene 不用動（hero-horde-idle 的 `fx_ring`、`ground_mark`、`vignette`、`ui_scroll` 就是這樣接的）。
- `shot_camera.gd` 有自己的震屏（和 `camera_shake.gd` 同樣的 trauma 平方、兩個正弦），讓一支腳本管住鏡頭；跟隨主角的鏡頭不在這組。
- 景深只有 Mobile 與 Forward+ 有，kit 專案預設 Compatibility，所以 gallery 要加 `--rendering-method mobile`。

## tools/：字型子集與網頁匯出

開發時在命令列跑的工具，**不會**同步進原型，直接從 kit 執行（路徑相對於 `prototypes/` 的上一層，即 repo 根目錄）。每支都有 `--self-test`（不連網、不需要 Godot），改了要重跑；自我測試都做過「弄壞一處、確認會失敗」。

| 工具 | 做什麼 | 用法 |
|---|---|---|
| `tools/subset_font.py` | 把 CJK 字型縮成遊戲用得到的字：掃專案的 `.gd` `.tscn` `.tres` `.json` 等文字檔，再加 Big5 常用 5,401 字與符號。可變字重字型烤成指定字重；原檔絕不覆寫；同樣輸入得到同樣的位元組。需要 `pip install fonttools` | `python3 prototypes/godot-kit/tools/subset_font.py --project prototypes/<原型> --source <完整字型> --out prototypes/<原型>/ui/fonts/X.ttf --weight 700`；`--check` 只報告字型缺哪些字；`--minimal` 只留遊戲寫的字 |
| `addons/proto_kit/font_check.gd`（會同步進原型） | 測試裡掃遊戲寫的每個字元，字型缺字形就失敗 | `FontCheck.missing_characters(load("res://ui/fonts/X.ttf"))` |
| `tools/web/build_web.sh` | 一行指令出網頁版：匯入 → 匯出 `Web` preset → 補 IDBFS 補丁 → 印 pck 組成 → 打包 zip；範本第一次用時自動抓 | `prototypes/godot-kit/tools/web/build_web.sh <原型> [--zip-name 名稱]`；原型要有 `export_presets.cfg` 裡名為 `Web` 的 preset（輸出 `build/web/index.html`，匯出模式 `all_resources`），可以抄 sugarcane-tanks 的 |
| `tools/web/fetch_web_templates.py` | 只抓需要的那一個網頁匯出範本：官方 `.tpz` 有 1.28 GB，用 HTTP Range 只讀約 13 MB；每個檔案驗 CRC-32；官方鏡像失敗就換 GitHub | `python3 prototypes/godot-kit/tools/web/fetch_web_templates.py [--version 4.7] [--debug] [--check]` |
| `tools/web/patch_idbfs.py` | 修 Emscripten IDBFS 的「同步時檔案已消失」（`AtomicFile` 的暫存檔改名會碰到）；比對字串找不到就失敗，不默默略過 | `python3 prototypes/godot-kit/tools/web/patch_idbfs.py build/web/index.js` |
| `tools/web/slim_web.py` | 匯出前瘦身專案**副本**：字型子集、大圖改 Lossy WebP 0.9、開機圖／icon 縮小、ogg 重壓；拒絕在名稱不是 `web-slim` 的資料夾執行 | `uv run --with fonttools --with pillow --with soundfile python3 prototypes/godot-kit/tools/web/slim_web.py <專案>/.cache/web-slim`；接法照抄 debt-commission 的 `tools/build_web.sh` |
| `tools/web/pck_size.py` | 把 `.pck` 依種類拆開，看網頁下載量由什麼組成 | `python3 prototypes/godot-kit/tools/web/pck_size.py build/web/index.pck` |
| `tools/web/web_probe.mjs` | 用 headless Chromium 以桌面與手機各開一次匯出版：console 錯誤、失敗的請求、canvas 大小、震動偵測、截圖 | `node prototypes/godot-kit/tools/web/web_probe.mjs --playwright <playwright-core 的路徑> --project prototypes/<原型> --url http://127.0.0.1:8765/index.html --tap 0.5,0.76`；網頁版必須從 localhost 或 HTTPS 開，區網 http 引擎不會啟動 |
| `tools/run_tests.sh` | 跑專案的 headless 測試並嚴格檢查 log：Godot 遇到 `SCRIPT ERROR` 仍會 exit 0，所以 log 有 `SCRIPT ERROR`／`Parse Error`／`Failed to load script`、有 `FAIL` 開頭的行、或沒有 `PASSED`，都算失敗 | `prototypes/godot-kit/tools/run_tests.sh <原型> [套件[:fps] ...]`；不給套件就跑全部 `tests/test_*.gd`；`play:60` 是這套用 `--fixed-fps 60` 跑 |
| `tools/capture.sh` | 錄影：固定 30 fps 寫出 PNG 影格，有 ffmpeg 就轉成 mp4（Linux 有 `xvfb-run` 時在虛擬螢幕錄，不會跳視窗，`CAPTURE_VISIBLE=1` 改回真的視窗；其他平台需要顯示器；`--write-movie` 的畫面大小永遠是專案的視窗大小） | `prototypes/godot-kit/tools/capture.sh <原型> <輸出資料夾> [影格數] [-- 遊戲參數]` |

`tools/*.sh` 必須維持 LF 行尾（CRLF 會變成 `bash\r: No such file`；Windows 上的 git 若轉成 CRLF，在 repo 的 `.gitattributes` 加 `*.sh text eol=lf`）。完整流程與踩過的坑見 skill `godot-prototype-to-itch`。已採用：sugarcane-tanks（它的 `tools/build_web.sh` 與 `tools/subset_font.py` 是包這些工具的薄殼，`web_probe.mjs` 與 `pck_size.py` 的本地副本已刪）。

## Godot 官方 Best practices

[GODOT_BEST_PRACTICES.md](GODOT_BEST_PRACTICES.md) 整理官方文件 Best practices 章節的 12 頁：每頁一句重點、哪個已安裝的 `godot-*` skill 涵蓋（附行號），以及 skill 沒寫到的缺口守則（Node 替代品、專案資料夾結構、版控等）。規劃場景結構、autoload、資料容器之前先看一眼。

## 第三方套件目錄

需要時先查這裡，不要自己重寫。每個套件都固定在一個 commit，並在 Godot 4.7 實測過。「已裝」的套件在該原型裡有可以參照的做法；其餘只列在目錄，等哪個原型用得上再裝，避免每個專案都背著用不到的檔案。

| 套件 | 用途 | 版本（固定 commit） | 狀態 |
|---|---|---|---|
| [Parley](https://github.com/bisterix-studio/parley) | 節點流程圖式的分支對話編輯器，存成 JSON 格式的 `.ds` | `42f78c7` | 已裝：debt-commission（只當編輯器） |
| [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) | 文字語法的分支對話編輯器與 runtime，需 Godot 4.6+ | v4.1.0 `a719088` | 已裝：debt-commission（只當編輯器） |
| [Puzzle Dependencies](https://github.com/nathanhoad/godot_puzzle_dependencies) | 解謎依賴圖：規劃哪個線索解開哪個謎題，可匯出 Graphviz | v3.0.1 `875a62f` | 已裝：debt-commission（只當編輯器） |
| [RichText3D](https://github.com/mszylkowski/rich-text-3d-godot) | 在 3D 空間顯示 BBCode 富文字（`MeshInstance3D`） | v0.1.3，commit `ac618d0` | 目錄；目前原型都是 2D |
| [@icons](https://github.com/Voxybuns/at-icons) | 600 多種自訂節點的編輯器圖示 | v1.5.0 release | 目錄 |
| [Godot Animated Image](https://github.com/513195902/godot_animated_image) | 播放 GIF、APNG、Animated WebP（GDExtension） | v1.2.0 `9a8cbed` | **暫不使用**：v1.2.0 的 Linux 與 Web 原生檔壞了 |

所有套件都是 MIT 授權。

### 裝進原型的共同步驟

1. 下載固定版本，**只複製 `addons/<套件>/`**，保留裡面的 LICENSE。
2. 在 `project.godot` 的 `[editor_plugins]` `enabled=` 清單加上 `res://addons/<套件>/plugin.cfg`。**不要從 Project Settings 介面啟用或開關**：Parley 與 Dialogue Manager 從介面啟用時會加 runtime autoload。
3. 只當編輯器用的套件，要加進 Web preset 的 `exclude_filter`，例如 `addons/<套件>/*`。前提是專案沒有任何 autoload 指向它。debt-commission 的 `tools/build_web.sh` 有做這個檢查，可以照抄。
4. 跑 `godot --headless --path . --editor --quit`，確認 log 沒有 `SCRIPT ERROR|Parse Error`，再跑專案自己的測試。

### 各套件注意事項

- **Parley、Dialogue Manager、Puzzle Dependencies**：debt-commission 的 README「劇本與解謎編輯工具」一節有完整說明。
  - Parley 與 DM 都是劇本的編寫格式。debt-commission 的 `tools/story_build/` 能把兩者都建置成同一份劇本 JSON（含可達性檢查與自動存檔版本），新原型要做分支劇本時可以整個資料夾帶走，只需改 adapter 輸出的指令。
  - Puzzle Dependencies 把圖表存在 `project.godot`；面板裡的更新按鈕會覆寫固定的版本，不要按。
- **RichText3D**：沒有 release，下載 [`ac618d0` 的 zip](https://github.com/mszylkowski/rich-text-3d-godot/archive/ac618d0b3989fd9797f1ac653c2a899b2fcd0d45.zip) 後只取 `addons/rich_text_3d/`。實測在 4.7 可載入並建立實例。只用於 3D 場景。
- **@icons**
  - **安裝來源**：要用 [release zip](https://github.com/Voxybuns/at-icons/releases/download/v1.5.0/at-icons_v1.5.0.zip)。repo 的 zip 含網頁版 picker 的原始檔，不能直接用。
  - **import 成本**：共 3,854 個 SVG，第一次 import 會產生約 15,000 個快取檔，`.godot` 增加約 63 MB，本機約 7 秒。
  - **用法**：在腳本寫 `@icon("res://addons/at-icons/node/<名稱>.svg")`。
  - **匯出**：Web 匯出可以排除 `addons/at-icons/*`。實測排除後，用了 `@icon` 的腳本在匯出版照常執行，SVG 也不會打包進去。
  - 換編輯器主題或縮放後要重新 import 圖示（上游 bug）。
- **Godot Animated Image**：目前不要裝。
  - v1.2.0 的 Linux `.so` 與 Web `.wasm` 缺少進入點 `godot_animated_image_init`，實測載入失敗。錯誤訊息只提到 Windows DLL，推測作者只測了 Windows。
  - 就算上游修好，Web 版還要在匯出設定開啟 Extension Support，並改用 dlink 匯出模板。repo 目前快取的模板只有 `web_nothreads`，所以不能在既有原型的 Web preset 直接打開這個選項。
  - 需要動畫時，改用 asset-gen 的抽幀流程，搭配 `SpriteFrames`／`AnimatedSprite2D`。

## 下一批值得抽出來的

收錄標準仍是「至少兩個原型真的在用」。下面的東西**已經有兩個以上的原型各寫了一份**（證據是 2026-10-03 對各原型程式碼的搜尋），只是還沒抽進 kit。排序依「重複度 × 抽出的工作量 × 省下的東西」。抽之前照「維護」的流程：只改 `godot-kit/`、補 kit 的測試、`sync.sh`、再跑每個使用中原型的測試。

| 優先 | 模組 | 現在各寫了一份的地方 | 抽出來要做的事 | 能省什麼 |
|---|---|---|---|---|
| 1 | **字型子集工具** `subset_font.py`<br>**已抽出（2026-10-03），sugarcane-tanks 已採用** | sugarcane-tanks `tools/subset_font.py`；pixel-monster 與 seichi-pov 各帶一份 11.9 MB 的 `NotoSansTC.ttf`（逐位元組相同）；taskbar-hero 帶 17 MB＋16.5 MB 的 CJK OTF | 加 `--project` 參數；掃描字元的範圍（略過哪些資料夾）做成參數；OTF 不需要 `instancer` 那一步 | 每個網頁匯出少 9–30 MB；測試「遊戲寫的每個字都有字形」一併帶走 |
| 2 | **網頁匯出工具組**<br>**已抽出（2026-10-03），sugarcane-tanks 已採用**；`web_probe.mjs` 多了 `--project`，IDBFS 補丁收進 `build_web.sh` | debt-commission `tools/fetch_web_templates.py`、`tools/build_web.sh`；sugarcane-tanks `tools/build_web.sh`、`pck_size.py`、`web_probe.mjs`；pachinko `tools/serve.sh`＋`Caddyfile` | 範本版本、預設名稱、輸出 zip 名稱做成參數；`build_web.sh` 的 IDBFS 補丁（debt-commission）收進來，用 `AtomicFile` 存檔的原型都需要 | 新原型一行指令出可上傳的網頁版，並能在真瀏覽器裡驗證 |
| 3 | **場景產生器的共用函式** `scene_builder.gd`（以 `PackedScene.pack()` 存檔、驗 owner 與節點數、文字層級的小補丁）<br>**已抽出（2026-10-03），尚未有原型採用** | 用 `PackedScene.pack()` 存 scene 的腳本數：sugarcane-tanks 8、taskbar-hero 3、debt-commission 3、seichi-pov 2；sugarcane-tanks 的文件早就記著 taskbar-hero 有自己的一份同樣的函式 | 已把 `_save`、`_own`、`_count`、`_instance`、`_unique` 收成 `static func`（見上方 scene_builder.gd 一節）；文字層級的小補丁還沒收。之後新寫的一次性腳本直接 `preload` 它，已套用過的舊腳本不回頭改 | 每個一次性腳本少一百行重複；遵守 AGENTS.md「用 headless 存 scene」更容易 |
| 4 | **手機震動** `haptics.gd`<br>**已抽出（2026-10-03），sugarcane-tanks 已採用** | pixel-monster `ui/main.gd:449`（直接 `Input.vibrate_handheld(35)`）；sugarcane-tanks `game/juice.gd`（偵測、三級、節流、時鐘可注入、測試） | 已獨立成一個 `RefCounted`（見上方 haptics.gd 一節）；`juice.gd` 每次 `haptic()` 把自己的設定寫進它再呼叫 `buzz()`，`Tier` 列舉與各事件的對應留在 juice | pixel-monster 不再每次呼叫都讓瀏覽器 `console.warn`，也有桌面誤判的修正 |
| 5 | **音效播放** `sfx_bank.gd`（檔案優先、合成後備、同時一個、長音效截斷）<br>**已抽出（2026-10-03），sugarcane-tanks 已採用** | 各自直接管 `AudioStreamPlayer`：pachinko `scripts/presentation.gd`、pixel-monster `ui/sound.gd`、debt-commission `main.gd`／`scripts/stage_effects.gd`、sugarcane-tanks `game/sfx.gd`（只有這一份有檔案優先、同時一個、長音效截斷） | 合成音表、借用表、長音效表改成由專案的子類別在 `_ready` 填，不寫死在模組裡（見上方 sfx_bank.gd 一節） | 使用者丟 `事件名.ogg` 就換聲音的流程，每個原型都能用 |
| 6 | **虛擬搖桿** `floating_stick.gd`<br>**已抽出（2026-10-04）**：sugarcane-tanks 的浮動搖桿，輸出螢幕向量；seichi-pov 的固定搖桿還沒換 | seichi-pov `ui/move_stick.gd`（輸出 x 右、y 前進，給 3D）；sugarcane-tanks `ui/joystick.gd`（浮動，2D，靠觸控轉滑鼠事件） | 需要先統一輸出（螢幕向量），3D 專案自己轉；固定與浮動做成模式 | 兩個原型的搖桿行為一致、測試共用 |
| 7 | **素材處理**（洋紅去背、切格、縮到遊戲尺寸）<br>**沒有抽**：`process_art.gd` 的背景清單、檔名與有損匯入是這款遊戲專屬，另一套是 Python 加外部腳本；等第二個 Godot 原型要做同樣的事再決定 | sugarcane-tanks `tools/process_art.gd`（零依賴，Godot 內跑）；anime-card-roguelite `scripts/prepare-visuals.py`，它交給 `~/.codex/skills/generate2dsprite/scripts/generate2dsprite.py`（1,838 行，有錨點、縮放設定檔、QC） | **先選一套**。建議 `process_art.gd` 當零依賴預設，並借 `generate2dsprite` 的品質檢查（邊緣是否被切到、錨點）；尺寸表改成每個專案的 manifest，不寫死在腳本 | 新原型用同一套約定與工具 |
| 8 | **3D 裡的 2D 角色** billboard shader 組（`sprite_billboard`、`sprite_xray`、`sprite_ghost`、`blob_shadow`）＋`build_atlas.py`<br>**已抽出（2026-10-19），madara-survivor、horde-25d 已改用**，見上方 sprite3d 一節 | horde-25d `shaders/`；madara-survivor `shaders/`、`tools/build_atlas.py`（兩份 shader 幾乎相同） | 共用 billboard 基底改成 `.gdshaderinc`；補 4／8 方向選列＋遲滯、shader 描邊、動作資料 Resource 與 tick 播放器、`SpriteActor` scene；atlas 工具讀各遊戲 manifest | 之後每個 2.5D 遊戲（luffy-marineford 等）直接用同一套角色規格與工具 |

**抽出來之後還沒做的（要各原型的擁有者處理）**：debt-commission 的 `tools/fetch_web_templates.py`、`tools/build_web.sh` 改成呼叫 kit 的版本；pixel-monster、seichi-pov、taskbar-hero 套字型子集（各省 9–30 MB）並加 `FontCheck` 測試；pachinko 的 `tools/serve.sh` 對照 `web_probe.mjs` 的「網頁版必須從 localhost 或 HTTPS 開」；pixel-monster `ui/main.gd:449` 的 `Input.vibrate_handheld(35)` 改用 `haptics.gd`（要有偵測，網頁版才不會每次呼叫都讓瀏覽器 `console.warn`）；pachinko `scripts/presentation.gd`、pixel-monster `ui/sound.gd`、debt-commission `main.gd`／`scripts/stage_effects.gd` 的音效管理改用 `sfx_bank.gd`（各寫一個繼承它的小腳本、填自己的合成音表，就有檔案優先、同時一個、長音效截斷）。這些原型目前都有未提交的修改，`./sync.sh --check` 對它們全部報 drift（debt-commission、pachinko、pixel-monster、seichi-pov、taskbar-hero），所以這一輪只對 sugarcane-tanks 跑了 `sync.sh`；別一次 `./sync.sh` 全部同步，會把新模組混進別人未完成的變更。

**hero-horde-idle（2026-10-23）看過、沒有抽的**：`domain/settings.gd`（音量、震動、畫質＝3D 渲染比例、幀率；每款遊戲的設定項目不同，`scaling_3d_scale` 與 `Engine.max_fps` 的寫法記在它的檔頭）、`tools/make_ui_frames.py`（程式畫的像素 9-slice 框，配色寫死）、`tools/perf_probe.gd`（量幀時間與 draw call，依賴這款的 `main.tscn`）、離線收益的計時（`progression.gd` 的 `march_hours`）。等第二個原型需要時再抽。

**2.5D 存活類（madara-survivor、luffy-marineford、horde-25d）重複但沒抽的**（2026-10-23 量的 diff 行數；luffy 幾乎是 madara 的複本）：`damage_numbers.gd` 三份完全相同、`glow_pool.gd`（madara＝luffy，horde 差 7 行）、`gems.gd`（差 0／6 行）、`fx.gd`＋`fx_shapes.gdshaderinc`（madara＝luffy 差 6 行）、`ground_ring`／`ground_cone.gdshader`（madara＝luffy）、`touch_stick`／`touch_button.gd`（madara＝luffy）、跟隨鏡頭 `camera_rig.gd`（horde 差 19 行、luffy 多了 preset、借鏡頭、外框等 152 行）。這三個原型都有未提交的修改、`sync.sh --check` 報 drift，抽出來卻不能改用就沒有意義，等要做下一款存活類時再抽。地面 shader 每款不同（沙漠、草地、競技場），不共用。

**目前只有一個原型用，也還沒抽出來**：`juice.gd` 的三級回饋對照表（哪個事件算哪一級是這款遊戲的調校）、升級選卡面板與選卡鎖、`hero_stats.gd` 的能力疊加、敵人基底（依賴 `game.show_damage` 等介面）、載入畫面與製作名單面板的**畫面本身**（只有 `scene_loader.gd` 的邏輯抽出來了）、射線步進投射物（核心只有 8 行 `intersect_ray`，其餘是這款遊戲的碰撞規則）、`balance_run`（決定性的機器人平衡量測，依賴這款遊戲的 `main.gd`）。erwin-run（2026-10-14）又多了三個：**手機方向鎖**（`screens.tscn` 的 `%Portrait` 遮罩、`portrait_changed` 訊號、玩到一半轉直就暫停，加上 `main.gd` 的 `_phone_fullscreen()` 在第一次點擊時請求全螢幕並鎖橫向；任何只能橫玩或只能直玩的網頁原型都用得到）、**Parallax 收尾**（`main.gd` 的 `_ruins_leave()`：讓重複的圖層在不跳格的情況下捲出畫面，換上尾端收尾的圖）、**橫式手機的瀏覽器驗證**（`tools/web_landscape.mjs`，可以併進 `web_probe.mjs` 當 `--landscape`）。等第二個原型需要時再抽。

沿用 sugarcane-tanks 做完整條流程的經驗見 skill `godot-prototype-to-itch`（原始檔在 `skills/godot-prototype-to-itch/`）。角色原畫到動畫 sprite（Claude 挑圖、Codex 生圖、沒有影片 API 時手動生影片）見 skill `character-sprite-forge`（`skills/character-sprite-forge/`）。像素打擊特效見 skill `pixel-vfx`（`skills/pixel-vfx/`）。HD-2D 場景與放置橫向捲軸的組法見 skill `hd2d-diorama`（`skills/hd2d-diorama/`）。2D 角色圖立在 3D 世界（pokebonk.com／仙境傳說式 billboard、8 方向、MultiMesh 大軍）的共用規格見 skill `sprite-actors-3d`（`skills/sprite-actors-3d/`）。遊戲評審（玩家體驗：心流、隨機、loop、回饋、八角框架；開發健檢：前期驗證、GDD／TDD、QA）見 skill `game-critic`（`skills/game-critic/`，不限引擎）。程式合成可循環的遊戲配樂見 skill `game-music`（`skills/game-music/`，不限引擎）。七個 skill 用 `./install_skills.sh` 複製進 `~/.claude/skills/`（見下方「維護」）。

## 維護

```bash
./sync.sh                 # 更新所有已有 addons/proto_kit 的原型
./sync.sh <原型資料夾名>   # 讓新原型加入
./sync.sh --check         # 有副本和這裡不同就 exit 1
./sync.sh /絕對路徑/遊戲    # repo 外面的遊戲（也可以加 --check）；不帶參數的 ./sync.sh 只更新 prototypes/ 底下的
./install_skills.sh        # 把 skills/ 底下的 skill 複製進 ~/.claude/skills/（新帳號 clone 後跑一次；改了 skill 再跑一次）
./install_skills.sh --check            # 已安裝的副本缺少或過時就 exit 1
./install_skills.sh --dest <資料夾>     # 裝到別的 skills 資料夾
```

sugarcane-tanks 已經在 2026-10-04 搬出 repo，現在是 `/mnt/d/repo/godot/sugarcane-tanks`：它的 `addons/proto_kit/` 是副本，用 `./sync.sh /mnt/d/repo/godot/sugarcane-tanks` 更新，它的 `tools/*.sh` 靠 `GODOT_KIT` 或「隔壁有 `godogen/prototypes/godot-kit`」找到這裡。

修改 kit 的流程：

1. 只改 `godot-kit/addons/proto_kit/`。
2. 跑 kit 自己的測試：`godot --headless --path . --script res://tests/test_proto_kit.gd`
3. `./sync.sh`，再跑每個使用中原型的測試。

- **新增模組**：同樣的程式在第二個原型也出現時再抽進來，並在 `tests/test_proto_kit.gd` 補測試。
- **為什麼用複製**：這個 repo 在 Windows／WSL 上 checkout 時，git 會把 symlink 變成純文字檔；Godot 匯出也需要實體檔案，所以用複製而不用 symlink。skill 也一樣：`~/.claude/skills/` 裡的 symlink 指向某一台機器的 clone、不在 repo 裡，別的帳號拿不到。`install_skills.sh` 在每份副本放 `.godot-kit-skill` 標記，只更新自己裝的；同名但不是它裝的資料夾不碰，舊的 symlink 換成副本（只刪連結，不動目標）。
- **改 skill**：只改 `godot-kit/skills/`，改完跑 `./install_skills.sh`。直接改 `~/.claude/skills/` 裡的副本，下次安裝會被蓋掉。

## 待辦模組

seal-meadow 規劃中的新模組（2026-10-27，細節見 [seal-meadow roadmap](../seal-meadow/production/roadmap.md)「共用模組計畫」）。照上方「第二個原型出現再抽」的規則：前三個其他原型也要用，直接寫進 kit；其餘先在 seal-meadow 寫，有第二個使用者再搬。

| 模組 | 解決什麼 | 狀態 |
|---|---|---|
| `game_clock.gd` | 可注入的遊戲時鐘、背景暫停；取代各原型各自處理 `--fixed-fps` 與牆上時鐘 | 已完成，seal-meadow 使用中（測試：`tests/test_m0_modules.gd`） |
| `tap_picker_3d.gd` | 3D 點擊選地面／角色、加大點選半徑、UI 擋住不穿透 | 已完成，seal-meadow 使用中（測試：`tests/test_m0_modules.gd`） |
| `save_slots.gd` | 存檔版本、遷移鏈、備份還原；寫檔用 `atomic_file` | 已完成，seal-meadow 使用中（測試：`tests/test_m0_modules.gd`） |
| `inventory.gd`、`stat_block.gd`、`drop_table.gd`、`ability_gate.gd`、`level_curve.gd`、`threat_table.gd`、`spawn_zone.gd` | RPG 背包交易、屬性加成、掉表、技能冷卻、升級曲線、仇恨與生怪 | 先在 seal-meadow（M1） |
| `content_registry`、`first_time_guide`、`quest_tracker.gd`、`daily_reset.gd` | 資料引用檢查、首次教學（從 debt-commission 抽）、任務追蹤、每日重置 | 之後 |

## 模組成熟度與採用紀錄（2026-10-29）

目錄的「尚未採用」模組是實驗候選，僅有單元測試不代表遊戲體驗驗收。至少兩款實際採用是一般收錄目標；使用者明確要求的單一使用者模組保留例外。後續新增先留在需求遊戲，出現共用需求再抽出。

採用狀態更正：seal-meadow 已使用 pet_care；combo_input 不屬於其目前手機製作基線。上方歷史表的未採用／預定描述以此更正為準。同步與版本證據見 [版本與同步](docs/VERSION-SYNC.md)。

## 同步檢查工具（2026-10-30）

`bash prototypes/godot-kit/sync.sh --check <原型>` 顯示差異分類與變更檔名；檢查模式需要 Python 3，差異時仍 exit 1。完整清單／雜湊：`python3 prototypes/godot-kit/tools/audit_copies.py --check --json <原型>`。可傳外部遊戲絕對路徑。

驗證工具：`python3 prototypes/godot-kit/tools/test_audit_copies.py`（隔離暫存目錄，不執行同步）。詳細規則及證據見 [版本與同步](docs/VERSION-SYNC.md)。
