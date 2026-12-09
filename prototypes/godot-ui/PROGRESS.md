# godot-ui 進度

## 2026-12-09｜master｜商業級 UI：審查、風格參考圖、階段 1 地基（未提交）

使用者要求檢查 godot-ui 架構並拉到 AAA／商業水準，同意產生 ABCD 參考圖並開始階段 1。使用者出門前暫停在這裡，**沒有 commit**（「出門」不代表授權 commit）。

**審查結論**：動畫手感層（`ui_anim`，只動 offset_transform）已經到商業做法。差距在地基：預設字型、三套樣式來源並存、沒有彈窗堆疊、看不到焦點、美術是 Kenney 線框。分三階段：1 地基（不需美術）→ 2 動效語彙 → 3 美術。

**已完成**
- 參考圖：由 Codex pane `wT:p12`（agent `uiref`，`gpt-6.2-sol` medium）用 imagegen 產生 A 暗黑奇幻、B 溫暖手繪 JRPG、C 像素 HD-2D、D 現代霧面玻璃四張，另有 2×2 對照圖與提示詞，放在 `art_src/ref-20261209/`（報告在 `.claude/tasks/godot-ui-aaa-ref/REPORT.md`）。四張共通的商業做法：標題底板、選中格維持深底配亮框、稀有度色框、主／次／停用三級按鈕、焦點游標 ▶。
- 階段 1：
  - **bug 修正**：奇幻背包空格顯示「0」，數量改到右下角；羊皮紙示範手牌蓋住計數器（`Center` 底緣對齊手牌、間距 18→12）；`test_ui` 的「children start transparent」時好時壞（改在跑第一幀前斷言）。
  - **專案設定**：`project.godot` 加 stretch `canvas_items`＋`expand`，以及 `gui/common/show_focus_state_on_pointer_event=0`（滑鼠點出的焦點隱藏）。
  - **字型**：Noto Serif TC Bold（標題、按鈕、數字）與 Noto Sans TC Medium（內文）的子集放在 `assets/fonts/`，附 OFL 與 `SOURCE.md`。
  - **樣式單一來源**：新增 `scenes/parchment_theme.tres`，羊皮紙示範約 270 個逐節點樣式覆寫全部收進去，只留排版覆寫。`fantasy_theme.tres` 加上字型、金色焦點框，選中格改成金框（不再整格變白）。
  - **kit `ui_anim`**（改 `godot-kit`，只把 `ui_anim/` 同步到 godot-ui）：
    - `UiAnim.profile`（CASUAL／PREMIUM）、`motion_scale`（0＝減少動態）、`FAST／NORMAL／SLOW`＋`dur()`。
    - 依序出場的總延遲上限 0.3 秒，音效最多 6 聲。
    - JuicyButton 在 PREMIUM 不旋轉；隱藏的焦點不算 hover。
    - 新增 `Modal`（堆疊、Esc／手把 B、焦點困住與歸還、點遮罩關閉）和 `InputHint`（依裝置換按鍵圖）。
  - **示範接線**：`demo.tscn` 的兩個 overlay 改用 Modal。`fantasy_demo.tscn` 加 Options 設定彈窗（可即時切換 Motion Casual／Premium、Reduce motion）、右下按鍵提示列，以及主選單預設焦點（Continue，滑鼠操作時隱藏）。
  - **修補工具**：`tools/apply_ui_foundation.gd`（一次性，已套用，不要重跑）；兩支產生器的檔頭加了「重跑會蓋掉」的警告。

**驗證（本次）**
- `godot --headless --path . --import`：無錯誤。
- `tests/test_fantasy.gd`：ALL PASS 共 5 次（最後一次在所有修改之後）。新增的斷言涵蓋：字型、空格數量、焦點框、選中格、設定彈窗（焦點進入、背後畫面拿不到焦點、Esc 關閉、焦點回到 Options、profile 與 reduce motion）、按鍵提示依手把／觸控／鍵盤換圖，以及兩套字型對本專案文字的字形涵蓋（`font_check.gd`）。
- `tests/test_ui.gd`：ALL PASS 共 5 次。新增：Esc 關最上層彈窗、按鈕不帶逐節點覆寫。
- 視窗截圖 1280×720 與 1920×1080：奇幻待機、鍵盤焦點、設定彈窗、羊皮紙示範、背包，目視正常。截圖存在暫存區，沒有進 repo。
- 兩個測試結束時都有「resources still in use at exit」警告，修改前就有。
- **未驗證**：真人桌機手感（Casual 與 Premium 的差異）、實體手把、手機。godot-kit 本身沒有跑匯入（新檔與 godot-ui 副本內容相同，已在 godot-ui 編譯與測試）。

**未做／下一步**
1. **作者**：從 ABCD 挑方向（或混搭），並在編輯器實際操作兩個示範，比較 Casual 和 Premium。
2. **階段 2 動效**：數字滾動（count-up）、血條延遲殘影、焦點游標 ▶ 在項目間滑動（四張參考圖都有）、按鈕光澤掃過 shader、彈窗背景模糊、提示訊息佇列、tooltip、分層獎勵演出（閃光→衝擊環→星芒→數字→震動）。UI 音效改走 UI bus 並接 kit 的 `sfx_bank`（限制同時發聲數）。
3. **階段 3 美術**：依選定方向生正式九宮格素材（面板、標題底板、三級按鈕、稀有度道具框、焦點游標），換進 Theme。
4. **P2**：在地化（`tr()`＋CSV，目前英文寫死在 scene）、安全區、文字縮放、稀有度不只靠顏色區分。
5. **其他原型**：one-more-rock、pixel-aquarium、parallax-camp 的 `ui_anim` 還是舊版。新版在預設 CASUAL＋1.0 時單一元件行為不變，但多元素出場的延遲上限與音效數上限會改變節奏，同步前先看。
6. **待作者決定**：godot-ui 的 `addons/proto_kit` 副本裡有約 1,070 個過期的 vfx 檔（VFX 已搬到 godot-vfx）。整包跑 `sync.sh godot-ui` 會用 `--delete` 刪掉它們，所以這次只同步 `ui_anim/`。

**已知限制**：選中格中心是 Kenney 半透明格染金，等正式素材再換；TextButton 的焦點沿用同一個花框；godot-kit 新增的 `modal.gd`／`input_hint.gd` 還沒有 `.uid`（kit 沒匯入）。

**工作區（未提交）**
- 修改：godot-ui 的 `README.md`、`project.godot`、`scenes/*`（card、demo、fantasy_demo、fantasy_slot、fantasy_theme、inventory、item_slot、juicy_button）、`scripts/demo.gd`、`scripts/fantasy_demo.gd`、兩個測試、兩支產生器的檔頭、`addons/proto_kit/ui_anim/*`。另外還有 `godot-kit/addons/proto_kit/ui_anim/*`、`godot-kit/README.md`、`prototypes/LESSONS.md`、根目錄 `Progress.md`。
- 新增：`scenes/parchment_theme.tres`、`assets/fonts/`、`assets/kenney/prompts/`、`art_src/ref-20261209/`、`tools/apply_ui_foundation.gd`、kit 與副本的 `modal.gd`、`input_hint.gd`，以及 `.claude/tasks/godot-ui-aaa-ref/`。
- Codex pane `wT:p12` 還開著、閒置，可以留給階段 3 生素材。

## 2026-11-28｜master｜奇幻介面主題

- **已完成**。加入可編輯的奇幻主題、任務面板、背包格、發現橫幅與主選單。按鈕沿用既有點按動畫，道具格用共用的 `ButtonGroup` 維持單選。場景、Theme、製作工具和測試都收錄在本次提交。 [元件與使用方式](README.md)
- **驗證**。Godot 4.7 的 `godot --headless --editor --import` 成功，`godot --headless --script tests/test_fantasy.gd` 通過，涵蓋預設選取、互斥、按鈕樣式、陰影與接受任務。
- **已知的舊測試問題**。舊展示的 `tests/test_ui.gd` 有時在起始透明斷言停止。以 `--fixed-fps 60` 重跑，提交前工作樹及基準 `ec42cee4` 的乾淨副本皆在第 32 行讀取空的 `last_sfx.stream` 時出錯。奇幻示範的人工畫面驗收仍待做。
- **下一步**。在實際遊戲畫面驗收桌機及手機版面，再依採用的 Theme 檢查文字、焦點和選取狀態。修正舊展示測試的動畫與音效時序另行追蹤。使用者未另排延期項目。
- **交接**。主要入口是 `scenes/fantasy_demo.tscn` 和 `scenes/fantasy_theme.tres`。素材與授權在 `assets/kenney/`，提交識別碼用 `git log -1 -- prototypes/godot-ui` 查閱。共用的單選陷阱已記在原型 LESSONS。

## 2026-11-23｜master｜分類提交

- feat(godot-ui): add reusable UI components
- 本次整理未重跑遊戲測試；既有驗證與待辦以 README、先前進度及測試檔為準。未 push。
- 下一步：依原專案進度進行人工驗收與後續工作。
