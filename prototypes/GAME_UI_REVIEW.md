# Godot 遊戲 UI 審查流程（Impeccable Native 流程）

用 Impeccable 的 `critique` → `audit` → `polish` 手冊審查 Godot 遊戲 UI。
Impeccable 內建的 `detect`／`live-server` 只掃描網頁 DOM；Godot 專案一律走 Impeccable 的 **Native 路徑**（只做 Assessment A，不跑 `impeccable detect`），以**實機截圖 + `.tscn`／`theme.tres` + `DESIGN.md`** 作為審查證據。

## 流程總覽

```
 準備證據（實機截圖 + .tscn / theme.tres + DESIGN.md）
   │
   ▼
 ┌────────────────────────────────────────────────────────┐
 │ 1. critique（方向與體感審查）                          │
 │    風格特異性 · 認知負荷 · Nielsen 評分 · 玩家紅旗     │
 └──────────────────────────┬─────────────────────────────┘
                            │
          ┌─────────────────┴─────────────────┐
          │ 風格方向本身不對                  │ 方向對，細節有漂移
          ▼                                   ▼
 ┌─────────────────────┐           ┌──────────────────────┐
 │ 2A. 風格重設        │           │ 2B. audit（技術健檢）│
 │ 換 Theme/字體/色票  │           │ Token · 適配 · 效能  │
 │ → 重拍截圖回 Step 1 │           │ 觸控/焦點 · Scene規範│
 └─────────────────────┘           └──────────┬───────────┘
                                              │
                                              ▼
                                   ┌──────────────────────┐
                                   │ 3. polish（收口精修）│
                                   │ 依 P0→P3 批次修正    │
                                   │ 重拍截圖 + 複審對照  │
                                   └──────────────────────┘
```

> **關鍵分流規則（取自 Impeccable `polish.md`）**：Polish 是精修，不是偽裝重設計。若 `critique` 的「風格特異性」判定整個視覺語言走錯（例如硬派軍武題材卻套了卡通休閒手遊 Theme），先做**系統級換皮（字體、色票、StyleBox、圖示語言）**，不要在錯誤風格上微調間距。

## 0. 準備證據包

開始審查前，先備齊以下 4 類輸入（缺實機截圖時，先跑遊戲或 preview script 產出 PNG）：

| 證據 | 位置範例 | 審查用途 |
|---|---|---|
| 實機截圖（必填） | `docs/previews/*.png` | 判斷第一眼風格、層級、對比、資訊密度、與 3D/2D 場景的融合度 |
| UI 場景與主題 | `scenes/hud.tscn`、`scenes/choice_card.tscn`、`assets/ui/theme.tres`、`tools/build_theme.gd` | 檢查 StyleBox 圓角/描邊/色值、硬編碼顏色、節點結構與錨點 |
| 自繪與控制腳本 | `scripts/hud.gd`、`scripts/*_gauge.gd`、`scripts/hearts.gd` | 檢查 `_draw()` 硬編碼、`_process()` 無條件 `queue_redraw()`、焦點與輸入 |
| 設計意圖 | `scenes/DESIGN.md`、`README.md`、風格目標一句話 | 判定 UI 是否服務核心玩法與目標美學，避免用通用標準誤殺刻意設計 |

## 1. Critique（設計審查）

讀取 `~/.gemini/skills/impeccable/reference/critique.md` 與 `critique-rubric.md`，以 **Native 模式**（標註 `Method: design review only (detector not applicable, native platform)`）產出報告：

1. **Design Specificity Verdict（風格特異性）**：遮掉角色與場景，只看 UI 能否辨識這是這款遊戲，還是換成任何免洗休閒手遊都無違和？
2. **Design Health Score（Nielsen 10 條，0–4 分）**：戰鬥 HUD 屬於 `Operate`／`Experience` 混合介面，不適用條目（如表單錯誤恢復 H9、說明文件 H10）標 `n/a` 並重新換算總分分母。
3. **Cognitive Load（認知負荷）**：檢核 8 項清單與 Cowan ≤4 工作記憶上限（戰鬥中同時要盯幾個計量條？視線是否被迫在四角跳動？）。
4. **Priority Issues（P0–P3）**：逐條寫明「元素位置（截圖位置 + `.tscn`/`.gd` 行號）→ 問題 → 影響 → 具體改法 → 對應 Impeccable 指令」。
5. **Persona Red Flags**：至少帶入 2 位角色（例如：高壓高速操作老手 `Alex`、第一次進場的玩家 `Jordan`、單手拇指操作 `Casey`）。
6. **歸檔**：對話中完整輸出報告，並存一份至 `prototypes/<原型>/reviews/YYYY-MM-DD-ui-critique.md`。

## 2. Audit（Godot 技術健檢）

對應 `~/.gemini/skills/impeccable/reference/audit.native.md` 的 5 個維度（**純技術與系統健檢，不改程式，只出報告**），轉譯為 Godot 實戰檢核表（每項 0–4 分，滿分 20；分數帶：18–20 Excellent、14–17 Good、10–13 Acceptable、6–9 Poor、0–5 Critical）：

| 維度 | Godot 對應檢核點 | 快速檢查法 |
|---|---|---|
| 1. Accessibility / 操作可達性 | 觸控目標 ≥ 44×44 px（直式注意拇指區）、`focus_mode` 與焦點框、對比度 ≥ 4.5:1、不靠純顏色傳達低血/低瓦斯（加文字或斜紋） | 檢 `.tscn` 按鈕 `custom_minimum_size`／`offset_*`、`theme_override_styles/focus` 與實機截圖對比 |
| 2. Performance | `_draw()` 是否在 `_process()` 無條件 `queue_redraw()`、每幀重設 `Label.text` 或動態建節點、不必要的大圖解碼 | 搜 `queue_redraw()` 是否包在數值變更判斷內；檢查 HUD `_process` |
| 3. Appearance & Theming | 顏色/字體/StyleBox 是否集中於 `theme.tres`（`build_theme.gd`），還是散落在 `.tscn` `theme_override_*` 與 `.gd` 硬編碼 `Color(...)`；Variable Font 作 fallback 時字重是否真生效 | 搜 `theme_override_` 與 `Color(` 分布；實機截圖目視字重與色票一致性 |
| 4. Platform / Repo Conformance | 是否遵守 `AGENTS.md`（畫面用 `.tscn` 組成不 `Control.new()` 拼畫面、非必要不加畫面按鈕、保留編輯器可調性）與 [godot-ui 互動慣例](godot-ui/README.md)（按鈕接 `JuicyButton` visual-only 彈性回饋、動畫 ≤0.2s 不擋輸入） | 檢查 UI 是否可直接在編輯器拖曳調整、按鈕是否具 `JuicyButton` 互動回饋、改動後執行不被覆寫 |
| 5. Adaptivity | 9:16／16:9／寬螢幕與 Safe Area 裁切、多行文案換行溢位、長數字/高連斬數是否撐爆容器 | 檢查 `anchors_preset`、`autowrap_mode`、邊界 `offset` 與長字測試 |

### Audit 執行步驟與報告骨架

1. **先做靜態盤點**：讀取目標 `.tscn`、`tools/build_theme.gd`（或 `theme.tres`）與 UI 腳本，逐項對照上表 5 維度，記錄精確檔名與行號。
2. **補實機渲染驗證**：用真視窗截圖（非 `--headless`）拍出主要狀態（戰鬥中、選卡、暫停/結算），目視核對字重、遮擋、裁切與對比。
3. **輸出 20 分制報告**：
   - `Audit Health Score`（5 維度 0–4 分表＋總分/20＋評級）
   - `Platform Conformance Verdict`（是否符合 Godot scene-first 與目標美術系統）
   - `Detailed Findings by Severity`（P0–P3，含 Location、Category、Impact、Fix、對應 Impeccable 指令）
   - `Patterns & Systemic Issues`（抓出重複性系統問題，例如全專案散落硬編碼顏色、多處無條件 `queue_redraw()`）
4. **歸檔**：存至 `prototypes/<原型>/reviews/YYYY-MM-DD-ui-audit.md`。

## 3. Polish（收口與驗證）

讀取 `~/.gemini/skills/impeccable/reference/polish.md` 執行批次收口：

1. **先系統後局部**：先改 `theme.tres`（字體、色票、StyleBox）與共用元件，再修單一畫面節點。
2. **修功能再修外觀**：依序處理 (1) 遮擋/誤觸/狀態不清 → (2) 缺狀態（低瓦斯、冷卻、禁用、焦點） → (3) 風格系統漂移 → (4) 動畫與細節。
3. **驗證閉環**：
   - 跑 Godot headless 匯入檢查（確認 `.tscn` / `.tres` 無錯誤）。
   - 重新截取同場景實機畫面覆蓋或並排對照。
   - 重跑一次 `critique` 對照前後分數與 `Since Last Run` 清單。

## 快速啟動提示詞模板

```text
# 1. Critique（方向與風格審查）
請依 prototypes/GAME_UI_REVIEW.md 走 Impeccable critique 流程審查 prototypes/<原型>/：
- 截圖：<docs/previews/xxx.png>
- UI 檔案：scenes/hud.tscn、tools/build_theme.gd、scenes/DESIGN.md
- 目標風格：<一句話描述想要的美術風格與氛圍>

# 2. Audit（技術健檢）
請依 prototypes/GAME_UI_REVIEW.md 走 Impeccable audit 流程健檢 prototypes/<原型>/ 的 UI scene 與腳本，輸出 20 分制報告與 P0-P3 清單。

# 3. Polish（依報告收口）
請依 prototypes/<原型>/reviews/<日期>-ui-critique.md 的 P0/P1 項目，走 Impeccable polish 流程修正並更新實機截圖。
```
