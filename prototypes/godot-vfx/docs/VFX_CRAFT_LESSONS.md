# 2D／3D 技能特效製作準則與踩坑紀錄（VFX Craft Lessons）

整理自 [Sprite Fusion — How to make (good) pixel art effects with Claude](https://www.spritefusion.com/blog/how-to-make-good-pixel-art-effects-with-claude)、[Sprite Fusion Pixel Art VFX（MIT）](https://www.spritefusion.com/pixel-art-vfx) 原始碼實讀（`slash.ts`、`lightning.ts`、`holy-light.ts`、`explosion.ts`、`black-hole.ts`、`ice.ts`）、[00GameDevs](https://00gamedevs.com/zh-TW/) 與 [patch-gg/pixelfx](https://github.com/patch-gg/pixelfx)，以及在 `parallax-camp` 實作 18 種技能特效的 Godot 4.7 實戰驗收。

所有後續原型製作技能特效，**必須遵守以下規則**。

---

## 一、核心製作流程（Mandatory Workflow）

```text
Draft（程式碼塑形） ──► Render（Xvfb 截圖／接觸表） ──► Look（親眼看圖挑錯） ──► Refine（修正重拍）
```

1. **Code is Clay（程式碼當黏土）**：特效優先用程序化 Shader ＋ 腳本粒子編排（而非寫死單張靜態圖集），才能隨技能範圍、方向、色階、種子即時變形與迭代。
2. **禁止一發收工，必須 Render → Look → Refine**：每次做完或大改特效，**一定要用 Xvfb／實機截圖輸出接觸表（contact sheet），再用視覺親眼檢查**。headless 測試只驗程式不崩潰，看不出廉價、模糊、切邊或噪點雜訊。
3. **Trust Your Eyes（高標準挑刺）**：看到任何糊成一團的半透明光球、方框裁切邊、或節奏平淡的線性補間，一律打掉重調，不可湊合過關。

---

## 二、讓特效「不廉價」的六條視覺鐵律

1. **雙緩衝思維：銳利色階主體 ＋ 柔和外發光（Crisp Core + Soft Halo）**
   - **禁止**只用一層 `smoothstep` 漸層半透明糊光當作主體（看起來像廉價模糊貼圖）。
   - 主體使用 **4 階明確色階（白熱核心 → 亮色 → 中飽和色 → 深邊色）**，邊緣淡出改用 **4×4 Bayer 有序抖動（ordered dithering）** 保留俐落輪廓，再在底層疊加柔和光暈（`exp(-d * k)`）營造發光感。
2. **橢圓透視與斜角（Elliptical Foreshortening）**
   - 2D 揮砍與地面衝擊波**禁止**畫成正圓。揮砍刀弧應壓扁（`squash ≈ 0.55–0.65`）並帶傾角（`tilt ≈ -0.34 rad`）；地面法陣／衝擊波採扁橢圓透視（寬高比約 `3:1 ~ 4:1`）。
3. **非線性鞭打節奏（Whip Timing & Layered Echo）**
   - 刀弧不要線性展開：前緣用 `outExpo` 在前 `20–25%` 時長急速甩出 → 短暫 `hold` → 後緣 `smoothstep` 溶解。
   - 主刀光旁疊一層延遲 `+0.02s`、半徑 `0.78×`、色階偏暗的**內側殘影刀光（Echo Slash）**，並在刀尖收尾處用 `outBack` 彈出**四角星芒（Tip Glint）**。
4. **三段式演出結構（Anticipation → Slam/Impact → Aftermath）**
   - **前搖預兆**：向內吸聚的星點（`inward`）、細蓄力光束或地面法陣展開。
   - **爆發瞬間**：光柱瞬間膨脹回彈（`1 + 0.35 * exp(-t * 9)`）、落雷多段閃爍節奏（`1.0 → 0.55 → 0.95 → 0.45 → 0.78`）、主衝擊波。
   - **餘韻殘留**：落地彈跳碎屑／火星、緩慢上升的深色煙霧（`smoke`）、左右搖曳飄落的羽毛（`feather`）或冷卻餘燼（`ember`）。
5. **真實物理粒子與多樣形狀（Rich Particle Physics）**
   - 不要只噴 10 顆單色小圓點。重大招式應混合 **20–60 顆以上**多種類型粒子：`spark`（速度拉伸亮線）、`shard`（深色描邊＋亮暗面翻滾碎石／冰晶）、`smoke`（膨脹淡出煙團）、`star`（四角閃星）、`feather`（正弦搖曳飄落）、`ember`（雙層發光餘燼）。
   - 火星與碎石粒子帶**地面碰撞反彈（`ground_y` + restitution + 摩擦）**，大幅提升空間真實感。
6. **高對比黑洞／負空間**：虛空／暗屬性招式要有真正的深黑事件視界（`horizon`）襯托白亮光子環，才有壓迫感。

---

## 三、Godot 4.7 GL Compatibility 專屬踩坑（必記）

- **坑 1：`fragment()` 內寫 `return` 在真實 OpenGL 編譯失敗，但 `--headless` Dummy 渲染器抓不到**（2026-12-18，parallax-camp）
  → `vfx_magic_burst.gdshader` 在 headless import 與 dummy 測試全綠，一進 `xvfb-run` OpenGL 立刻報 `SHADER ERROR: Using 'return' in the 'fragment' processor function is incorrect.`。**做法**：Godot 4.7 `fragment()` 禁止使用 `return`，改用 `if / else` 分支；所有新 shader 必須跑一次 `xvfb-run` 實繪確認無 `SHADER ERROR`。
- **坑 2：GLSL 4×4 Bayer 抖動寫 `step(bay, val)` 會在整個透明 Quad 鋪滿整齊噪點方格**（2026-12-18，parallax-camp）
  → Bayer 矩陣左上角 `bay == 0.0`，而 `step(0.0, 0.0) == 1.0`，導致 `val == 0.0` 的空白背景每隔 4 px 亮起一顆雜點。**做法**：一律寫 `step(bay + 0.001, val) * step(0.01, val)`，並對柔和 `halo` 乘上邊緣衰減 `1.0 - smoothstep(0.76, 1.0, r)`，徹底杜絕 Quad 方框痕跡。
- **坑 3：執行期動態 `CPUParticles2D.new()` 會污染全域 `randf()` 序列**（既有 LESSONS，於特效庫再次確認）
  → 2D 高頻技能粒子改用自帶獨立 `RandomNumberGenerator` 的輕量 `Node2D._draw()` 粒子系統（參考 `parallax-camp/scripts/vfx/vfx_particle_burst.gd`），既零全域亂數干擾、又可自由繪製描邊碎石／四角星芒／搖曳羽毛與地面彈跳。
- **坑 4：純 `blend_add` 在亮色背景上缺乏對比**
  → 改用一般 Alpha 混合繪製「銳利高飽和 4 階色塊（＋黑描邊碎石／黑洞核心）」搭配柔和發光外暈，無論在白天草地或深夜星光坡都清晰可讀。
