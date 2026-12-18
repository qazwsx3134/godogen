# godot-ui

[目前進度與驗證](PROGRESS.md)

可重複使用、不同風格的 Godot 4.7 UI 元件。以下規範適用本專案，以及 godogen 所有原型裡的 UI：

1. **用 Tween 做動畫，從中心長出**：pivot 在中心（`offset_transform_pivot_ratio = (0.5, 0.5)`），scale 從 0 長到 1，用 `TRANS_BACK`＋`EASE_OUT` 微微 overshoot 再彈回。
2. **用 `offset_transform_*`（visual only）做動畫**：Godot 4.7 的 Control 偏移變換，不改 `position`／`scale`，Container 不會重排、也不會覆蓋動畫；visual only 時點擊範圍維持原樣，不會因縮小而變難點。
3. **Snappy**：動畫 ≤0.2 秒，任何時候都能點（動畫只改 scale／rotation／modulate，不擋輸入）。
4. **分層**：子 node 依序出場，不要全部同時動；按鈕一個一個長出來（`container_tween.gd` 的 `delay_between_element`）。
5. **出現、消失、數值改變都要有動畫**；誇張程度依遊戲調參數（`@export`，不寫死）。
6. **依視窗重要程度調暗遊戲背景**：視窗底下放全螢幕 `ColorRect` 遮罩，透明度依重要程度分級（例：提示 0、一般面板約 0.3、暫停／確認／結算約 0.6），淡入淡出也 ≤0.2 秒。
7. **要有聲音**：出現、消失、按下、數值改變都播音效，一律走 `UiAnim.play_sfx()`。出現（in）的音效比消失（out）的稍慢（較長或音高較低），消失要短促。
8. **獎勵要有 Burst**：拿到獎勵時放射狀爆開（粒子或星芒）＋數字彈跳；按下時 squish（x 拉寬、y 壓扁，放開後 TRANS_BACK 彈回）。
9. **動畫語氣與速度是全域設定**：`UiAnim.profile` 切 `CASUAL`（上面 1～8 的從 0 長大、回彈、旋轉）或 `PREMIUM`（0.94→1 淡入、小位移、無回彈，幅度約三分之一）；`UiAnim.motion_scale = 0` 是「減少動態」。元件時長用 `UiAnim.FAST／NORMAL／SLOW` 再經 `UiAnim.dur()`，不寫死秒數；依序出場的總延遲上限 `UiAnim.MAX_STAGGER`（0.3 秒）。
10. **樣式只有一個來源**：顏色、字型、字級、StyleBox 放在 Theme（`parchment_theme.tres`、`fantasy_theme.tres`）的 type variation，節點只選 `theme_type_variation`；節點上的覆寫只留排版（separation、margin）。字的階層：標題／按鈕／數字用 Noto Serif TC Bold，內文用 Noto Sans TC Medium。
11. **鍵盤與手把是一等公民**：focus 樣式要看得見；滑鼠點出的焦點隱藏（`gui/common/show_focus_state_on_pointer_event = Never`），按方向鍵才出現。彈窗用 kit 的 `Modal`：焦點困在彈窗裡、Esc／手把 B 關最上層、關閉後焦點回到原按鈕。按鍵提示用 `InputHint` 依最後的裝置換圖。

## 元件

| 檔案 | 用途 | 可調欄位 |
|---|---|---|
| `scenes/juicy_button.tscn`＋`ui_anim/juicy_button.gd`（kit；本專案 `scripts/juicy_button.gd` 只設預設音效） | 帶陰影的按鈕（文字或 icon）。hover：x／y 分開擠壓拉伸（0.2／0.35）＋隨機方向小旋轉（TRANS_BACK、EASE_OUT）回 0 度、播音效；離開不播。`scale_ratio = clampf(width_full_rot / size.x, 0.5, 1.0)`，越長越收斂 | `shadow_dir`（右下／左下／正下）、`shadow_offset`、`squash`、`rot_degrees`、`width_full_rot`、`hover_sound`、`pitch_jitter`（音高隨機 ±8%）；陰影是子 node `Shadow` |
| `addons/proto_kit/ui_anim/container_tween.gd` | 掛在 Container：Ready 時子 node 只設透明（**不改 visible**），依序 `SCALE`／`SLIDE_IN_LEFT`／`SLIDE_IN_RIGHT` 出場 | `trigger`（READY／VISIBILITY／MANUAL→`play()`）、`anim_type`、`duration`、`delay_between_element` |
| `addons/proto_kit/ui_anim/auto_tween.gd` | auto_tween：子 node 掛在任一既有 Control 底下，替父 node 加出場動畫；`VISIBILITY` 讓只會切 visible 的選單自動有動畫 | `trigger`、`anim_type`、`duration`、`delay` |
| `scenes/card.tscn`＋`scripts/card_hand.gd` | Slay the Spire 式手牌：每張卡包在 dummy slot（純 Control）裡，HBox 只排 slot；抽牌時 tween slot 的 `custom_minimum_size.x` 展開，打出時收到 0 再刪；扇形旋轉與弧度放在 slot 的 offset transform，卡自己的 hover 抬起疊在上面 | `slot_width`（小於卡寬即重疊）、`fan_deg`、`arc`、`duration` |
| `scenes/inventory.tscn`＋`scripts/inventory.gd`、`scenes/item_slot.tscn`＋`scripts/item_slot.gd` | 背包：`GridContainer`（6 欄×24 格，格子預先放在 scene 裡，可直接在編輯器改欄數、增減格）。打開時格子依序縮放出場；點一格選起（抬起＋變色），再點另一格放下：空格移動、同物品疊加、不同交換；`Loot` 隨機加一件，會疊到同物品，數量變動時數字會彈一下 | `Grid.columns`、`start_items`／`start_counts`、`loot_pool`；格子大小在 `item_slot.tscn` 的 `custom_minimum_size` |
| `addons/proto_kit/ui_anim/tween_once.gd` | tweenOnce：當 Control 的腳本，覆寫 `_set` 追蹤 `tracked_property`，一被寫入就彈一下；也可手動 `punch()` | `tracked_property`、`punch_scale`、`duration` |
| `scenes/fantasy_demo.tscn`＋`scenes/fantasy_theme.tres` | 奇幻花邊框風格（Kenney Fantasy UI Borders）：任務面板、背包、地點發現橫幅、主選單。樣式全在 Theme 的 type variation：`FantasyPanel`（深底花框面板）、`Button`（白底主按鈕）、`OutlineButton`（白框次按鈕）、`TextButton`（純文字選項）、`FantasySlot`（道具格，toggle＋`ButtonGroup` 單選）、Label 的 `PanelTitle`／`PanelHeader`／`BannerSmall`／`BannerBig`／`SlotCount` | 在編輯器開 `fantasy_theme.tres` 改顏色、字級、`modulate_color` 與 content margin；面板花框換款：換 `assets/kenney/fantasy/` 的貼圖後重跑 `tools/build_fantasy.gd` |
| `scenes/fantasy_button.tscn`、`scenes/fantasy_slot.tscn` | 奇幻風按鈕（沿用 `juicy_button.gd` 的擠壓、音效與陰影，無樣式覆寫，靠 `theme_type_variation` 換外觀）與道具格（icon＋右下角 `%Count`，沒有堆疊時留空） | 按鈕的 `theme_type_variation`、`shadow_dir`；道具格的 `icon`、`Count.text`、`button_group` |
| `addons/proto_kit/ui_anim/modal.gd`（kit） | 彈窗：根 node 全螢幕，子 node `Dim`（ColorRect，alpha＝調暗程度）與 `Center`→面板。`open()`／`close()` 播動畫與音效；開著的彈窗疊成堆疊，Esc／手把 B／點遮罩只關最上層；開啟時兄弟 node 的 `focus_behavior_recursive` 設 Disabled，關閉後還原並把焦點交回原按鈕 | `panel`、`default_focus`、`close_on_dim`、`close_on_cancel`、`animate_panel`、`open_sound`／`close_sound`、`open_pitch`／`close_pitch`；用法見 `demo.tscn` 的 `%Overlay`、`%BagOverlay` 與 `fantasy_demo.tscn` 的 `%SettingsModal` |
| `addons/proto_kit/ui_anim/input_hint.gd`（kit） | 按鍵提示圖示：依最後的輸入（鍵鼠／手把／觸控）換圖；觸控沒有圖時連同說明文字一起隱藏。`InputHint.device`、`InputHint.uses_focus()` 也給其他 UI 判斷 | `keyboard_icon`、`gamepad_icon`、`touch_icon`、`hide_with`；示範是 `fantasy_demo.tscn` 的 `%Hints` |
| `scenes/parchment_theme.tres` | 羊皮紙示範（`demo.tscn`、背包、手牌、`juicy_button.tscn`）的唯一樣式來源：`Button`、`Label`、`PanelContainer` 與 `Title`／`Heading`／`Number`／`SlotCount`／`CardButton`／`ItemSlot` 變體，焦點框是橘棕色外框 | 在編輯器開 `.tres` 改顏色、字級、StyleBox |

`ui_anim/` 放在 godot-kit（`godot-kit/addons/proto_kit/ui_anim/`），本專案的是 `sync.sh godot-ui` 的副本，**改 kit 不改副本**。

`JuicyButton` 按下會 squish（y 壓到 88%、x 撐到 112%），放開後彈回。要調整幅度，選按鈕節點，在 Inspector 修改 **Press Scale**。

設定面板與背包是 `Modal`：關閉時面板縮回中心、背景淡出，動畫期間不擋底下的點擊；開啟音效音高較低、關閉較高（`open_pitch`／`close_pitch`）。背景暗度在 scene 裡各彈窗的 `Dim` 顏色 alpha 調。背包按 `Loot` 時收到道具的格子會 `UiAnim.burst()` 爆開。奇幻示範的 Options 開設定彈窗，可以即時切換動畫語氣（Casual／Premium）與減少動態。

## 展示專案

用 Godot 編輯器開 `prototypes/godot-ui/project.godot`，按 F5 跑 `scenes/demo.tscn`：標題欄 ContainerTween（SCALE），Menu 按鈕切換的設定面板（VISIBILITY＋SLIDE_IN_LEFT，標題用 AutoTween），`+1` 讓計數器 TweenOnce 彈跳；`Draw Card` 抽牌，點卡打出；`Bag` 打開背包。

## 素材

- `assets/kenney/button_frame.png`：Kenney UI Pack – Pixel Adventure 2.0 `Tiles/Large tiles/Thick outline/tile_0000.png`，CC0
- `assets/items/*.png`：MorbidEmber Pixel RPG Starter Pack v1.1，MIT（授權檔在同目錄）
- `assets/kenney/mouse_left.png`：Kenney Input Prompts 1.5A，CC0
- `assets/kenney/fantasy/*.png`：Kenney Fantasy UI Borders 1.0（`PNG/Default` 的 panel-000／002／009、panel-border-000／009、panel-transparent-center-002／009、divider-fade-003），CC0。`panel-dark-000.png` 與 `divider-fade-003-flip.png` 由 `tools/build_fantasy.gd` 合成：前者是 panel-000 填深色後疊上 panel-border-000
- `assets/fonts/`：Noto Serif TC Bold 與 Noto Sans TC Medium 的子集（SIL OFL 1.1），來源、雜湊與重裁指令見 `assets/fonts/SOURCE.md`
- `assets/kenney/prompts/*.png`：Kenney Input Prompts 1.5A 的 `Double`（128 px）Enter、Esc、Xbox A、B，CC0
- `assets/kenney/gradient-radial.png`：Kenney Development Essentials 1.1，CC0，奇幻示範的背景光暈
- `assets/sfx/*.ogg`：選低頻、不尖銳的（頻譜重心約 200～800Hz）。Impact Sounds `impactSoft_medium_000`→unhover；Interface Sounds 1.0 `drop_003`→hover（`scripts/juicy_button.gd`、`scripts/card.gd`）、`bong_001`→press、`drop_002`→appear、`maximize_008`／`minimize_008`→overlay 開關、`drop_004`／`confirmation_001`→抽牌／出牌。皆 CC0，來源 `D:\repo\game-sound`

背包道具格使用 Kenney UI Audio 的 `assets/sfx/rollover2.ogg`。要換音效，先把音檔放進專案的 `assets/sfx/`，再開啟 `scenes/item_slot.tscn`。選根節點 `ItemSlot`，把音檔拖到 Inspector 的 **Hover Sound**，存檔即可更新使用該場景的道具格。程式預設值在 `scripts/item_slot.gd` 的 `hover_sound`。

音效一律走 `UiAnim.play_sfx()`：音高隨機 ±8%，Container 出場時每個元素一聲、音高逐步升高（`pitch_step`）。

## 指令

```bash
godot --headless --path . -s tools/build_scenes.gd   # 製作工具：只在要重建時跑，會覆蓋 scenes/
timeout 60 godot --headless --path . -s tests/test_ui.gd </dev/null   # 單元測試，印 ALL PASS
godot --headless --path . -s tools/build_fantasy.gd   # 製作工具：重建 fantasy_* scene 與 Theme（新貼圖要先 --import 再跑一次）
timeout 60 godot --headless --path . -s tests/test_fantasy.gd </dev/null   # 奇幻 UI 測試，印 ALL PASS
godot --path . res://scenes/fantasy_demo.tscn   # 開奇幻 UI 示範
```

`tools/apply_ui_foundation.gd` 是 2026-12-09 已套用的一次性修補（收樣式進 Theme、換字型、加焦點框與彈窗），不要重跑。`build_scenes.gd`、`build_fantasy.gd` 重跑會蓋掉這次與之後的手動修改。

商業級 UI 的美術方向參考圖（A 暗黑奇幻／B 溫暖手繪 JRPG／C 像素 HD-2D／D 現代霧面玻璃）在 `art_src/ref-20261209/`，對照現況截圖 `current_fantasy_demo.png`。

## 兩套示範的共同操作

在羊皮紙牌桌選「奇幻介面展示」，由奇幻頁的「回到牌桌」返回。切換展示會重建場景，示範手牌和物品狀態不保留。兩邊的設定都能切換動態與減少動態，偏好在本次執行期間共用。用 `godot --path . --language zh_TW` 可查看繁體中文，字串在 `assets/zh_TW.po`。

- 牌桌的 `Center/Columns/Score` 排列數字與加分鍵，`Title` 群組決定按鈕順序。編輯 `parchment_theme.tres` 調整墨色和焦點。
- 奇幻展示的 `%Slots` 中，左上勾號表示選取，外框為導覽焦點。勾號與羊皮紙背包共用 `scripts/selection_mark.gd`。
- 狀態與返回規則見[共用互動規範](../../design/ux/interaction-patterns.md)。觸控不顯示鍵鼠提示。
- 兩套示範都能用方向鍵、A 確認、B 返回。奇幻示範的次要選項和重設鍵最小高度為 52 個設計單位。
