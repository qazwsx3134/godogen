# Godogen Source Repo

This repository is not a published game repo. It is the source that `publish.sh` renders into a runtime game repo for a chosen engine and host agent.

## 進度紀錄與交接

- 接手工作先讀 repo 根目錄的 `Progress.md`（最近 commit 摘要與各專案入口），再讀該專案的 `PROGRESS.md`、README 與 session-state；查較早的事才翻同目錄的 `MILESTONE.md`。以使用者最新指示決定是否恢復開發。
- **每次 commit 前**，把詳細紀錄寫進該專案的 `PROGRESS.md`（新的在上；只保留最近 3 次 commit 期間與尚未 commit 的工作，超出的段落原文移到同目錄 `MILESTONE.md`），再更新根目錄 `Progress.md` 的最近 commit 摘要（約 5 筆，不放詳細段落），一併提交。使用者說「要出門」「出門」「下班」、暫停或交接時，也先更新這些檔案，記錄目前可安全停下的狀態，再暫停工作；這些話本身不額外授權 commit、push 或繼續開發。
- 紀錄至少包含：日期、專案與分支、已完成／部分完成／未完成、使用者延期事項、驗證命令與結果／未驗證範圍、重要檔案、已知限制或阻礙、下一步及工作區未提交狀態。測試未重跑就註明沿用哪次證據，不能把舊結果寫成本次新驗證。
- 將遊戲實作基準 commit 與交接文件分開描述，避免為了在文件寫入它自己的 commit hash 而反覆提交；最新提交以 `git log -1` 查核。多專案並行時只改自己專案的進度檔與根目錄對應那一行，不覆蓋別人的紀錄。
- 同步修正相關 README／session-state 的過時狀態，並保留不屬於本次工作的修改。沒有明確授權時不自動 push。

## 踩過的坑

- 所有原型踩過的坑統一列在 `prototypes/LESSONS.md`，依主題分類、每條附做法與來源。開工前，以及遇到不合理的失敗（測試連環失敗、匯出版行為不同、工具卡住）時，先搜尋這份檔案。

## Codex model preferences

- The main Codex session uses **GPT-6 Sol** (`gpt-6-sol`) with **max** reasoning effort. It owns planning, shared design decisions, integration, review, and final acceptance.
- Delegated Codex workers, including Herdr sibling sessions, preferentially use **GPT-6 Luna** (`gpt-6-luna`) with **max** reasoning effort. Pass both the model and effort explicitly when starting a worker; an explicit user override takes precedence.
- Updating this file does not switch a session that is already running. Apply these settings when starting the next session or worker.

## 委派門檻（delegation cost gate）

- 預設在自己的 session 完成。只有兩種情況才開子代理：要讀的原文很多（約 >1500 行或大量網頁）而且讀完只需要結論；或幾件互不依賴、各自夠大的工作可以同時進行。
- 子代理要重新載入上下文，主 session 還要派工、審查、整合，所以不以省錢為由委派——除非確知有更便宜的模型可派，且任務是機械式的。判斷不了就自行完成。
- 決定委派時，用一句話說明理由（隔離哪些原文，或哪幾件事平行）。
- 此門檻適用於內建 subagent、Herdr sibling session 與其他委派方式；使用者當次明確要求開子代理時，以該要求為準。

## KISS 與分層測試驗收

- **KISS（保持簡單）**：選能解決問題的最簡單做法。不預先抽象、不加用不到的參數／設定／層級，不順手擴大範圍；真的出現重複再抽共用。
- **最低充分證據（minimum sufficient proof）**：只跑足以證明這次改動的那一層測試，不多跑也不少跑。分層只決定跑哪些測試，不免除「完成要有證據」：回報寫明層級、指令與結果。

| 層級 | 情境 | 跑什麼 |
|---|---|---|
| 規劃 | 只寫規劃、設計、文件 | 不測試 |
| L1 | 寫新功能（不碰其他系統） | 只跑該功能的單元測試 |
| L2 | 與其他系統有交互的功能、回修 bug | 單元測試＋簡易回歸（受影響路徑的少量冒煙測試） |
| L3 | 大型任務（跨多系統、里程碑） | 過程中照 L1／L2；使用者手動驗收完成後，才跑完整測試 |

- 層級判不準時取高一層。改 `.tscn`／`.tres` 後的 headless 匯入檢查成本很低，任何層級都照做。
- 各原型的單元測試、簡易回歸與完整測試對應哪些指令，寫在該原型的 README 或 AGENTS.md。

## Editing Rules

- Do not create or maintain `.claude/skills/` or `.agents/skills/` in this source repo.
- Don't give obvious guidance. The agent is a highly capable LLM, and the deliverable (a recorded video, or a live URL the user watches) surfaces its own mistakes — so keep the guides to what the model can't infer or discover fast.
- When you change or remove a feature, describe the new state on its own terms. Name the new thing as if it were always the design.

## 2D 角色步態：腳底接地

- 所有有踩地步態的 2D 角色（玩家、敵人、NPC），新增或調整走跑動畫、移速、比例或腳底錨點時，必須將步態與碰撞後的實際地面位移對齊。同一次踩地期間，支撐腳應相對地面或移動平台維持穩定。
- 驗收要在遊戲中檢查各支援方向的行走、跑步，以及加速、煞車與轉向。觀察或量測同一隻腳在單次接地期間的位置，依畫面解析度判斷漂移；有意設計的滑行使用明確的動作狀態。 [腳底滑行 Lesson 與驗證範例](prototypes/LESSONS.md)

## 遊戲畫面按鈕

- 除非操作確有必要，遊戲畫面不要加按鈕。優先讓玩家直接點選角色或場景物件互動，低頻功能收進選單或對話框。保留必要的觸控操作與無障礙入口。

## Godot 開發：畫面用 scene 與 node 組成

`prototypes/` 裡的 Godot 專案，畫面與遊戲物件做成 `.tscn` scene，node 放在 scene 裡，讓人能在 2D 編輯器打開、直接拖曳調整位置、大小、文字與顏色（`Control.new()` 拼畫面由 `tests/test_repo_rules.py` 擋下）。

- **版面交給 node**：位置與大小用 anchor、offset 和 Container（VBox／HBox／Grid／Margin）表達，程式不要每幀或每次縮放時改寫 `position`／`size`；否則編輯器裡的調整一執行就被蓋掉。
- **行為交給腳本**：scene 的根 node 掛腳本，用 `%唯一名稱`（Scene Unique Name）取得子 node，在 `_ready` 連接 signal。
- **跨節點事件用 Signal**：自訂事件由狀態擁有者宣告帶型別的 signal，由場景根節點或組裝端集中接線；明確命令、讀取資料或需要回傳值時直接呼叫方法。
- **重複的東西做成小 scene 再實例化**：選項按鈕、素材卡片、熱區、存檔欄位各做一個 item scene，程式依資料 `instantiate()`。
- **只有必須在執行時決定的才留在程式**：依劇本資料換的內容（哪個角色、哪張背景）、依畫面比例與 Safe Area 的整體縮放、`ui_styles.gd` 依 node 的 `ui_style_role` metadata 套上的和紙配色、特效與動畫。
- **新建或大改 scene 時**，用 Godot 存檔（編輯器，或 headless 腳本以 `PackedScene.pack()` + `ResourceSaver.save()`），不要手寫大型 `.tscn` 文字；存完用 headless 匯入確認沒有錯誤。
- **測試**直接 `instantiate()` scene，用 node 名稱找元件，與執行時的樹一致。
- **交付物包含可編輯的場景樹**：每個主要畫面、戰鬥區與重複物件都有實際的 `.tscn`，不能只交付空的根 node，再由 `_ready()` 建出所有內容。主要 scene 在編輯器未執行時就能看到版面與代表性物件；Theme、StyleBox、靜態文字、顏色與間距留在 scene／resource。
- **產生器只作為製作工具**：scene 儲存後就是可維護的來源檔。正常開啟、執行、匯入與測試不得自動重建它；重新產生前先檢查 diff，保留人工編輯。序列化時驗證 owner、子 scene instance 關係與 pack 前後 node 數量。
- **編輯器驗收**：README 列出主要 scene、可調整的 node／export 欄位。驗證直接修改一個 UI 間距或靜態文字後執行仍然保留，且戰鬥移動、生命值等執行狀態不會反向污染原始 scene。
- **共用模組與第三方 Addon 索引**：新增功能先查 `prototypes/godot-kit/README.md`，需要外部套件先查 [第三方 Addon 與選型備忘](prototypes/godot-kit/docs/THIRD-PARTY-ADDONS.md)（已收錄 `conductor`、`phantom-camera`、`debug-draw-3d`、`raytraced-audio`、`ambientcg`、`sunshine-clouds-2`，可透過 `prototypes/godot-kit/sync.sh` 同步；亦含 `FastNoise2`、`Terrain3D`、`godot_voxel`、`glsl-studies` 等未預設收錄專案的適用邊界與四層管理原則）。外部套件只在確有需要時引入，記錄來源、版本、授權與匯出限制。
- **強烈建議每個 Godot 原型接入開發面板**。用 [godot-dev-panel](prototypes/godot-dev-panel/README.md) 共用模組提供開發者專用 F1 入口，並註冊本遊戲的調參、除錯與壓力測試。發布版維持關閉。
- **共用鏡頭優先**：新增 2D／3D 跟隨、死區、群組取景或鏡頭轉場時，先評估 [Godot Kit 的 Phantom Camera](prototypes/godot-kit/docs/PHANTOM-CAMERA.md)。
- **共用 UI 素材**：製作像素介面、道具圖示或操作提示前，查 [共用素材索引](prototypes/godot-assets/README.md) 與 [Godot UI 素材使用指南](prototypes/godot-assets/AGENTS.md)。把實際用到的素材與授權複製進該遊戲的 `res://`。
- **所有 UI 必須遵守 `godot-ui` 互動慣例**：製作或改造任何 Godot 原型介面時，一律遵守 [godot-ui 規範](prototypes/godot-ui/README.md)（透過 `addons/proto_kit/ui_anim/` 共用元件）：主要按鈕掛載或繼承 `JuicyButton`（以 Godot 4.7 `offset_transform_*` visual-only 做 hover 拉伸微旋、press squish、放開 `TRANS_BACK` 彈回與 `UiAnim.play_sfx()` 音效，不擋輸入且不觸發 Container 重排）；面板／列表依需求用 `AutoTween`／`ContainerTween` 做 ≤0.2 秒分層出場；樣式收斂於單一 Theme 與 type variation，鍵盤／手把焦點可見。
- **3D 模型優先找 model-assets**：Godot 原型需要 3D 模型、天空盒或牆地貼圖時，先查 repo 外的 `D:\repo\godot\model-assets`（WSL：`/mnt/d/repo/godot/model-assets`）的 `README.md` 索引（Kenney Survival／Prototype／Castle／City／Food 等套件、全景天空盒、像素牆地貼圖）。有合用的就用 GLB／PNG，不要自己用 primitive 拼或重做；把用到的檔案與授權複製進該遊戲的 `res://`，並在遊戲 README 記下包名與版本。
- **開發順序（Blockout → Medium Polish → 改善 Loop）**：所有原型與新功能依 [遊戲開發流程](prototypes/GAME_DEV_FLOW.md) 推進 —— 先把**所有主要部分 Blockout（灰盒跑通）**，接著只對**玩家實際遊玩的核心部分做 Medium Polish（中度手感、回饋與關鍵光影打磨）**，再實玩檢驗；**如果不好玩，立刻停下美術與擴張，優先回頭改善核心 Loop**，直到核心體驗真的好玩才投入正式美術與高成本精修。
- 現有原型大多仍在程式裡建畫面。改到哪個畫面，就順手把它轉成 scene；debt-commission 的轉換進度記在它的 README「Scene 轉換進度」。
# 全域偏好

  ## 能用圖就用圖

  回答時若內容有「流程、步驟、分支、先後順序、多方關係、架構層次」，
  就在對話中直接畫出文字圖，不要只用文字段落描述。

  怎麼畫：

  1. 用 ASCII／框線字元（`┌ ─ ┐ │ └ ┘ → ↓ ├ ┤`），**不要用 mermaid**
     —— 終端機不會渲染 mermaid，只會變一坨原始碼。
  2. 圖放進 ``` 圍欄（code fence）裡，等寬字才對得齊。
  3. 寬度控制在 80 欄以內。
  4. 畫在對話裡就好，不要為了畫圖去開 Artifact。
  5. 圖是輔助：結論先行那一句不能省，圖擺在結論後面。
  6. 一句話就能答完的問題不用硬畫圖。
