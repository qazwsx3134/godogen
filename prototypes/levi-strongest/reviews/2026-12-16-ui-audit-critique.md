Method: design review + native technical audit (detector not applicable, native platform)

# Levi Strongest — Impeccable UI Critique & Audit（第 2 輪）

- **日期**：2026-12-16
- **證據**：`docs/previews/hub-aot.png`、`talent-aot.png`、`gear-aot.png`、`hud-aot.png`、`scenes/hub.tscn`、`scenes/inventory.tscn`、`scenes/talent_tree.tscn`、`scripts/inventory.gd`、`scripts/hub.gd`、`tools/build_theme.gd`

---

## 一、Design Critique（為何仍像 Prototype）

### Design Health Score：20 / 32（Acceptable — 62.5%，較首輪 14/32 進步，但仍具明顯 Prototype 質感）

| # | Heuristic | Score | Key Issue |
|---|---|---:|---|
| 1 | Visibility of System Status | 3 | 戰鬥 HUD 狀態清晰，但天賦樹缺節點連線與「可買／已滿／鎖定」視覺層級 |
| 2 | Match System / Real World | 2 | 色票已轉向軍武，但章節圖（Q 版石精靈）、裝備立繪（Q 版大頭）與純向量幾何 ICON 仍像工程佔位圖 |
| 3 | User Control and Freedom | 3 | 導覽與返回清晰 |
| 4 | Consistency and Standards | 2 | 裝備頁 `inventory.gd:apply_rarity()` 仍殘留 Archero 14px 圓角亮藍／亮紫果凍塊 |
| 5 | Error Prevention | 3 | 提示條已移出視野中央，不再擋巨人 |
| 6 | Recognition Rather Than Recall | 2 | 向量幾何 ICON 在小尺寸下細節偏扁平，質感與辨識度不及手繪／渲染圖示 |
| 7 | Flexibility and Efficiency | 3 | 單手直式操作順暢 |
| 8 | Aesthetic and Minimalist Design | 2 | 全畫面純單色 `StyleBoxFlat` 零漸層、零暗角、零內層金屬高光，主選單與天賦頁像 Wireframe |
| 9–10 | Error Recovery / Help | n/a | 動作遊戲介面不適用 |

### 造成「醜與 Prototype 感」的 5 大病灶

1. **[F1 · P0] 核心主視覺仍是 Q 版卡通佔位圖**：`chapter1.png` 是 Q 版草原小精靈、`levi.png` 是 Q 版大頭橘髮角色，且缺第 3 章（瑪利亞之牆奪還戰）專屬插畫。
2. **[F2 · P1] 程式向量 ICON 質感過扁（Programmer Art）**：`assets/art/icons/*.png` 缺少金屬反光、皮革舊化與體積光影，放在暗色軍武面板上顯得簡陋。
3. **[F3 · P1] `inventory.gd` 殘留 Archero 亮色圓角果凍方塊**：`apply_rarity()` 硬寫 `corner_radius=14`、`border_width_bottom=7` 與高飽和亮藍/亮紫/亮黃底色，徹底破壞暗色軍武統一感。
4. **[F4 · P1] 介面缺少商業級光影與飾線層次**：`TopBar` 無頂部壓暗漸層條；`ChapterPage` 是死板方框＋灰方塊 `<`/`>`＋純色長方形按鈕；沒有雙層金屬邊框、暗角漸層與戰役海報標題整合。
5. **[F5 · P1] 天賦樹無樹狀連線與狀態張力**：三欄僅堆疊死灰矩形，缺少垂直金屬連線與可購買／已解鎖／鎖定的明顯材質差異。

---

## 二、Native Technical Audit（滿分 20）

| # | Dimension | Score | Key Finding |
|---|---|---:|---|
| 1 | Accessibility | 3 | 對比度與觸控尺寸達標，空血格已加斜紋 |
| 2 | Performance | 2 | `hub.gd:46-48` 每幀無條件重設 3 個 Label 字串；`inventory.gd:109-119` 每次 `refresh()` 重建大量 `StyleBoxFlat.new()` |
| 3 | Appearance & Theming | 2 | `inventory.gd` 繞過 Theme 硬編碼圓角果凍 StyleBox；缺乏漸層/金屬質感共用樣式 |
| 4 | Platform Conformance | 3 | Scene-first 結構良好，可在編輯器調整 |
| 5 | Adaptivity | 3 | 天賦樹「追擊」長文案已收斂，零裁切 |
| **Total** | | **13 / 20** | **Acceptable — 需清除 `inventory.gd` 殘留樣式並優化 `hub.gd` 每幀字串分配** |

---

## 三、本輪改造執行清單

1. 用 Nano Banana 重生 3 張《進擊的巨人》電影級戰役主視覺（`chapter1.png`、`chapter2.png`、`chapter3.png`）＋ 裝備頁冷峻戰士立繪（`levi.png`）。
2. 用 Nano Banana 生成高質感暗黑寫實金屬／皮革風格的導覽與裝備 ICON 圖集，裁切並去背替換現有向量 ICON。
3. 升級 `hub.tscn`、`inventory.gd`、`talent_tree.tscn`、`talent_tree.gd`、`hud.tscn`、`build_theme.gd` 的視覺層次（漸層暗幕、雙層古銅／冷鋼邊框、天賦樹垂直連線、深墨稀有度金屬框、優化 `hub.gd` 與 `inventory.gd` 效能）。
