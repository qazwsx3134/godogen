# 楓之谷等級 2D 紙娃娃角色、動作、裝備與 AI 結合製作規格書（Spec & Workflow）

- **建立日期**：2026-12-10
- **適用範圍**：2D 橫向捲軸動作打寶 RPG（如 `prototypes/parallax-camp` 及跨 Repo 2D 白模／裝備開發專案）
- **實證基準**：整合楓之谷原廠 WZ283 架構研究（[mgrpgworld-research-2026-12-10.md](../research/maple-idle/mgrpgworld-research-2026-12-10.md)）與 Godot 4.7 `Skeleton2D` 現代紙娃娃實作（[paper_doll_rig.gd](../../prototypes/parallax-camp/scripts/paper_doll/paper_doll_rig.gd)）
- **核心原則**：**吸取楓之谷 20 年驗證的遮擋、接地與打擊感規則精華；淘汰 2003 點陣時代「每件裝備手繪 95 幀」的產能黑洞；以「統一白模骨架 ＋ 差異化 AI 生成 ＋ 自動化去背對位管線」實現可量產的高品質非像素 HD 2D 紙娃娃。**

---

## 1. 總覽：為什麼不照抄楓之谷 95 幀烘焙？現代 HD 2D 產線對比

```text
┌─────────────────── 楓之谷級 2D 角色裝備 AI 生產管線總覽 ───────────────────┐
│                                                                            │
│  [Step 1] 鎖定白模骨架與畫布基準 (Single Source of Truth)                  │
│     FeetOrigin(0,0) + 512×512 基準畫布 + 16層語意Z + 分色白模遮罩模板       │
│            │                                                               │
│            ▼                                                               │
│  [Step 2] 依裝備類型分流 AI 生成（絕不用同一招硬生！）                     │
│     ├─ A 類 剛體掛點 (武/盾/帽/臉飾) ──► 單件正交白底生成 (1 張高清圖)     │
│     ├─ B 類 關節穿戴 (衣/套服/褲/鞋) ──► 整套概念生圖 → 分件補齊關節圓頭   │
│     └─ C 類 飄動/坐騎 (披風/後髮/坐騎) ► 垂落單件(彈簧骨) / 坐騎前後切兩層 │
│            │                                                               │
│            ▼                                                               │
│  [Step 3] Python 自動後處理 (去背 → 除白邊 → 對齊錨點 JSON → 匯出資源)      │
│            │                                                               │
│            ▼                                                               │
│  [Step 4] 引擎驗收 Gate (PaperDollLab：遮罩/翻面/關節旋轉/接地零滑步)       │
└────────────────────────────────────────────────────────────────────────────┘
```

### 產能與品質比較表

| 維度 | 原廠楓之谷 WZ283（2003 點陣時代） | 本規格：現代 HD 2D（Godot `Skeleton2D` / Spine） |
|---|---|---|
| **單件裝備貼圖量** | 每件衣服／武器手繪最多 **95 張分幀小圖**（50 套裝 ≈ 4,750 張圖） | **剛體件（頭／帽／武／盾）僅 1～2 張**；**衣褲拆 4～6 塊關節分件**（50 套裝 ≈ 200 張圖，**省 20～30 倍美術成本**） |
| **動作流暢度** | 3～4 幀低幀率跳格 | **60 / 144 FPS 骨骼插值** ＋ 披風／後髮即時彈簧骨擺動 |
| **髮色／瞳色／染色** | 靠 ID 尾數複製 8～9 份完整貼圖 | **1 份中性基底圖 ＋ Shader HSV / Palette Ramp 材質參數** |
| **武器揮砍特效** | 每類武器 3 幀靜態白圖殘影（`Afterimage`） | **武器貼圖與刀光解耦**，由 `WeaponStyleResource` ＋ GPU Shader 依稀有度／屬性動態染色 |
| **保留的 WZ 精華** | `feetCenter(0,0)` 接地、`vslot` 遮罩（全罩帽壓頂髮 `H1`、套服互斥、背向藏臉）、戰鬥裝與時裝分離、坐騎前後三明治夾層 | **100% 完整保留**，升級為型別化 `MaskTags` 與 16 層語意 Z-Slot |

---

## 2. 2D 白模骨架與標準畫布規格（Master Rig Spec）

跨 Repo 開發白模與裝備時，所有美術與程式必須共用同一份幾何合約（Geometry Contract）：

### 2.1 標準畫布與原點合約
- **基準畫布尺寸**：`512 × 512 px`（匯入引擎時縮放至世界尺度，保留充足 HD 細節與旋轉抗鋸齒餘量）。
- **基準朝向**：統一面向 **右側（`+X`）**，微半側身（約 20°～30° 3/4 側面，方便同時展現胸甲紋飾、雙眼表情與前後手層次）。向左移動時由根節點 `VisualRoot.scale.x = -1.0` 鏡像翻轉。
- **世界原點 `FeetOrigin (0, 0)`**：固定在畫布底部中心（例如 `512×512` 畫布的 `(256, 448)`，下方留 `64px` 給巨劍垂落或坐騎前蹄）。**角色腳底永遠貼齊 `y = 0`**，絕不因換武器、換高帽或調頭身比而浮空或陷地。
- **頭身比基準**：鎖定單一專案標準（建議範圍 **`2.4`～`3.2` 頭身**：`2.4` 偏楓之谷 Q 版可愛，`3.0` 偏現代橫向動作 RPG 俐落感；角色本體站立高度佔畫布約 `320～350 px`）。

### 2.2 標準骨骼階層與關節重疊規範（防斷裂黃金法則）

```text
VisualRoot (Node2D, 水平翻面 scale.x = ±1, 原點即 FeetOrigin 0,0)
 ├─ MountBack (z = -60)         ← 坐騎後軀／後腿／後鞍
 ├─ Skeleton2D
 │   └─ Hips (Bone2D, 重心)
 │       ├─ ThighBack → ShinBack → FootBack (z = -20)
 │       ├─ ThighFront → ShinFront → FootFront (z = -10)
 │       └─ Torso (z = 0)
 │           ├─ CapeSpring (z = -45, 彈簧骨物理擺動)
 │           ├─ ShoulderBack → UpperArmBack → ForearmBack → HandBack (OffhandSocket, z = -30/+30)
 │           ├─ Neck → Head (z = +10)
 │           │   ├─ HairBackSpring (z = -40, 彈簧骨物理擺動)
 │           │   ├─ Face (z = +15, 表情切換：待機/眨眼/蓄力/受擊)
 │           │   ├─ HairFront (z = +20, 受 HIDE_TOP_HAIR 遮罩控制)
 │           │   └─ Hat (z = +25)
 │           └─ ShoulderFront → UpperArmFront → ForearmFront → HandFront (z = +40)
 │               └─ WeaponSocket (z = +35，揮刀準備幀動態切至 z = -25)
 └─ MountFront (z = +60)        ← 坐騎前頸／頭／前鞍緣（包夾角色雙腿）
```

> **關節重疊圓頭規範（Joint Overlap Cap — 2D Cutout 必守）**：
> 凡是會旋轉的肢體分件（上臂、前臂、大腿、小腿、脖子），在切圖時不可齊平截斷！每段肢體的樞紐端必須向外多畫一個**半徑 = `肢體寬度 × 0.5` 的圓弧重疊蓋（Overlap Cap）**，並將 `Bone2D` 樞紐精準置於該圓心。如此一來，無論揮砍旋轉 `140°` 或奔跑跨步，關節處皆完全平滑無縫隙。

### 2.3 16 層語意 Z-Order 與宣告式遮罩規則（`MaskTags`）

| Z 值 | 語意槽位 | 對應部件 | 動態翻轉／遮罩規則 |
|---:|---|---|---|
| `-60` | `mount_back` | 坐騎後層 | 騎乘時顯示，強制角色切 `mount_sit` |
| `-45` | `cape_back` | 披風／翅膀 | 掛載彈簧骨隨水平／垂直速度擺動 |
| `-40` | `hair_back` | 後髮尾 | 掛載彈簧骨；套用頭髮 HSV Shader |
| `-30` | `arm_back` | 後手臂／後袖 | 裝備長袖上衣／套服時替換貼圖 |
| `-25` | `weapon_back` | 背武器／揮刀蓄力 | 蓄力後拉幀將主武器臨時切至此層 |
| `-20` | `leg_back` | 後腿／後褲／後靴 | 依 `EXCLUSIVE_OVERALL` 決定褲子顯示 |
| `-10` | `leg_front` | 前腿／前褲／前靴 | 同上 |
| `0` | `torso` | 軀幹／上衣／套服 | 穿套服時隱藏 `Shirt` 與 `Pants` 層 |
| `+10` | `head` | 素頭與耳朵 | 固定比例基準 |
| `+15` | `face` | 五官與臉飾 | `BACK_FACING`（背向爬梯／轉身）自動隱藏 |
| `+20` | `hair_front` | 瀏海與頂髮 | **`HIDE_TOP_HAIR`（全罩頭盔）自動隱藏或切換壓扁頂髮** |
| `+25` | `hat` | 帽子／頭飾 | 依 `vslot` 決定是否觸發 `HIDE_TOP_HAIR` |
| `+30` | `offhand` | 副手／盾牌 | 掛於 `OffhandSocket` |
| `+35` | `weapon_front` | 主手武器（預設） | 掛於 `WeaponSocket`（握點即原點 `(0,0)`） |
| `+40` | `arm_front` | 前手臂／前袖／手套 | 蓋住武器握柄，形成真實握持感 |
| `+60` | `mount_front` | 坐騎前層 | 蓋住角色雙腿形成三明治包夾 |

---

## 3. 楓之谷等級動作清單與打擊感時間軸（Action & Juice Spec）

無須製作 95 個動作；以下 **15 組核心骨骼動畫** 即可完整涵蓋高規格橫向動作打寶 RPG：

| 分類 | 動作名稱 | 關鍵實作要求 |
|---|---|---|
| **基礎移動 (6)** | `idle`、`run`、`jump_up`、`jump_peak`、`jump_fall`、`air_dash` | `run` 必須採 **步幅位移同步（Stride Sync）**：動畫進度直接由 `move_and_slide()` 實際水平位移驅動，確保支撐腳接地期間零滑步；`air_dash` 身體前傾 `25°` 並觸發殘影 |
| **戰鬥連段 (5)** | `swing_1`（橫斬）、`swing_2`（上挑）、`swing_3`（重劈）、`shoot`（弓射）、`cast`（施法） | 每招必含三段節奏：`前搖 60~90ms（武器切至 weapon_back 後拉蓄力）` → `命中 1f（武器切 weapon_front 揮過 ＋ 姿勢踏步微位移 dx +10~18px ＋ 獨立 Shader 刀光 ＋ Hitstop 3/6/9 幀）` → `後搖（前 40% 開放 Cancel Window 取消接下一段連招）` |
| **狀態與互動 (4)** | `hit_recoil`（受擊仰頭）、`downed`（倒地）、`mount_sit`（騎乘坐姿）、`climb_back`（背向爬梯） | `mount_sit` 鎖定於 `MountSaddleAnchor`；`climb_back` 觸發 `BACK_FACING` 自動隱藏五官 |

### 武器與技能特效解耦規範（繼承 WZ `Afterimage` + `Skill.wz`）
1. **武器貼圖 ≠ 刀光特效**：每把武器只需繪製靜態高清武器圖；揮砍刀光弧依武器類型（單手劍／巨劍／長槍／弓／法杖）共用 `WeaponStyleResource` 的 GPU Shader 刀光帶，自動依裝備稀有度或屬性詞綴染色。
2. **技能五軌分離**：每招技能拆分 ① 骨骼動作與 `(dx, dy)` 踏步／騰空曲線、② `cast_back / cast_front` 施法前後景特效、③ `projectile` 飛行物、④ `strike_offsets`（多段連擊每隔 `55~80ms` 依序彈出「首字放大 `1.3×` ＋ 負字距重疊 `-18%` ＋ 暴擊星芒」傷害字）、⑤ `affected` 怪物頭頂異常狀態。

---

## 4. AI 結合 2D 角色與裝備的工業化製作流程（AI Pipeline）

直接拿文字叫 AI 生 Sprite Sheet 必然失敗（比例漂移、關節錯位、裝備變形）。必須採用 **「白模幾何鎖定 → 依部件類型分流生圖 → 程式化後處理」** 的三段式工作流：

### 4.1 階段一：從白模輸出「控制基準圖組」（Control Pack）
在開始任何 AI 生圖前，先從白模研究室（如 `paper_doll_lab.tscn`）固定匯出以下 3 張 `512×512` 透明基準圖，作為所有 AI 工具（Image-to-Image / ControlNet / Nano Banana / Scenario / Midjourney Reference / ComfyUI）的唯一幾何依據：
1. **`mannequin_color_id.png`（分色白模遮罩圖）**：每個部位填高對比純色（頭、前髮、後髮、軀幹、前臂、後臂、前腿、後腿、鞋、武器），用來鎖定頭身比、輪廓與光頭頭圍。
2. **`mannequin_lineart.png`（純白模線稿）**：標明鎖骨、腰線、膝蓋與握拳位置，供 ControlNet `Lineart/Canny` 或參考圖對齊。
3. **`style_anchor.png`（風格定錨立繪）**：全專案僅需人工精修 1 張基準旅人立繪，鎖死 **線條粗細（例如 3px 暖深褐 `#2B1E1A` 描邊，不用死黑）、受光方向（固定左上 45° 雙層賽璐璐陰影）、配色飽和度**。往後所有 AI 生成一律掛載此張作為 Style Reference。

### 4.2 階段二：三類裝備的差異化 AI 生圖策略與 Prompt 模板

#### A 類：剛體掛點裝備（武器、盾牌、帽子、頭飾、臉飾）— **最容易量產，直接單件生成**
* **武器（Sword / Greatsword / Bow / Staff）**：
  - **構圖規範**：純平 2D 側面正交視角、**完全垂直朝上擺放**、刀刃朝右、握柄位於下方正中、純色單一背景（建議 `#00FF00` 綠幕或純白，避免與裝備同色）。
  - **Prompt 骨架**：
    ```text
    2D game equipment icon asset, [ITEM: ornate fantasy steel longsword with blue sapphire pommel],
    strictly vertical upright orientation, blade pointing straight up, hilt at bottom center,
    clean 2D hand-painted cel-shaded RPG art style matching reference, warm dark brown outlines (#2B1E1A),
    top-left 45-degree lighting, crisp silhouette, isolated on solid flat #00FF00 chroma green background,
    no character, no hands, no drop shadow, no text, centered in 512x512 frame.
    ```
* **帽子／頭盔（Hat / Helmet）**：
  - **關鍵技巧（防戴歪）**：不要憑空生一頂浮空帽子！將 **`mannequin_head_only.png`（只留光頭白模的基準圖）** 作為底圖，用 **Inpainting / Image Edit** 在光頭上方直接「戴上」帽子，生成後減去光頭區域（或保留帽緣遮擋線），就能保證每一頂帽子的頭圍寬度與角度 100% 貼合角色頭部！
  - 生成時同步決定 Metadata：`全罩帽標記 HIDE_TOP_HAIR = true`，髮箍／皇冠／蝴蝶結標記 `HIDE_TOP_HAIR = false`。

#### B 類：穿戴式關節服裝（上衣、套服、褲子、鞋靴、手套）— **「整套生成 → 分件補盲區」兩步法**
* **錯誤做法**：直接請 AI 分開生「一隻左袖子」「一塊胸甲」，畫風、褶皺與袖口花紋絕對接不起來。
* **正確兩步法**：
  1. **Step 2.1（整套定裝照）**：以 `mannequin_color_id.png`（鎖定姿勢與輪廓）＋ `style_anchor.png`（鎖定畫風）生成「穿著整套裝備的站姿正面／半側身角色圖」，確保設計感、色彩與比例完全正確。
  2. **Step 2.2（拆件與補齊關節圓頭）**：
     - 依白模分色區塊，用 **AI Image Edit / Inpaint** 將整套圖拆成 4～6 個獨立透明部件並補全被遮擋區域：
       1. `torso_armor.png`（移走前手臂，補齊被前臂遮住的側腰與胸口紋飾）
       2. `sleeve_front.png` ＆ `sleeve_back.png`（肩部補齊圓弧重疊蓋 Overlap Cap）
       3. `pants_front.png` ＆ `pants_back.png`（髖部補齊圓弧重疊蓋）
       4. `boot_front.png` ＆ `boot_back.png`（固定鞋底壓平於 `y = 0`）
     - **Prompt 骨架（拆件補盲區）**：
       ```text
       From the provided reference outfit design, isolate ONLY the [PART: front right arm sleeve and leather bracer],
       aligned strictly to the provided white-model arm silhouette, complete the rounded circular shoulder cap
       at the top pivot joint so it rotates cleanly without gaps, matching exact cel-shaded style and #2B1E1A outline,
       isolated on solid flat #00FF00 background, no torso, no weapon, no shadow.
       ```

#### C 類：髮型、臉型、披風與坐騎三明治
* **髮型（1 份中性灰／淡金基底 ＋ Shader 染色）**：
  - 拆為 `hair_front.png`（瀏海＋頭頂）與 `hair_back.png`（後髮長馬尾／散髮），**生成為高明度銀白或中性米白色**，進引擎後由 `paper_doll_tint.gdshader` 自由染成任意 16 種髮色，省去 8 倍生圖成本。
* **臉型表情（3～4 張極輕量貼圖）**：
  - 只生成五官層（`idle`、`blink` 閉眼、`attack` 咬牙／銳利、`hurt` 吃痛），固定對齊 `Face` 錨點；瞳孔另存獨立染色層或走 Shader 變色。
* **坐騎三明治（`mount_back.png` ＋ `mount_front.png`）**：
  - 先生成完整側面坐騎（確保馬背／鞍座高度與白模 `mount_sit` 臀部對齊），再沿鞍座中央切出「位於角色腿後方的軀幹＋四肢（`mount_back`）」與「位於角色腿前方的馬頸／馬頭／前鞍緣（`mount_front`）」。

---

## 5. 自動化後處理管線與 5 項入庫品檢 Gate

AI 產出的原始 PNG 不可直接丟進遊戲，必須經過統一的 Python 腳本後處理（可跨 Repo 共用）：

```text
AI 原始圖 (綠底/白底 1024px)
   │
   ├─► 1. 去背與除綠邊/白邊 (BiRefNet / rembg + 1px Alpha Matte Defringe，杜絕深色背景出現白毛邊)
   ├─► 2. 描邊與色調一致性檢查 (縮放至 512px 基準尺度，Lanczos 降採樣防鋸齒)
   ├─► 3. 錨點自動對齊與裁切 (依白模基準座標計算 pivot_offset (ox, oy)，寫入 <item_id>.json / .tres)
   └─► 4. 打包入庫至 res://art/equip/<category>/<item_id>.png + .tres
```

### 裝備資料結構（跨引擎通用 Schema）
```json
{
  "id": "iron_knight_helm",
  "slot": "hat",
  "z_slot": "hat",
  "texture": "art/equip/hat/iron_knight_helm.png",
  "pivot": { "x": 128, "y": 164 },
  "mask_tags": ["HIDE_TOP_HAIR"],
  "tintable": false,
  "weapon_style": "",
  "parts": []
}
```
> 註：剛體件（帽／武器）只需 `texture + pivot`；多段穿戴件（上衣／套服）則在 `parts` 列出各子骨骼對應的 `{ "bone": "TorsoBone", "z_slot": "torso", "texture": "...", "pivot": {...} }`。

### 5 項自動化入庫品檢 Gate（必須在 `PaperDollLab` 全數通過）
1. **邊緣潔淨度**：在深色（`#1B2230`）與亮色背景交替檢視，無白邊、無綠幕殘留像素。
2. **關節極限旋轉測試**：播放 `swing_3`（手臂舉高 `-140°`）與 `run`（跨步 `±35°`），肩、肘、髖關節無破洞或尖角突出。
3. **遮罩與互斥驗證**：穿全罩帽時頂髮自動隱藏不刺穿帽頂；穿套服時原上衣／褲子自動隱藏；切背向姿勢時五官隱藏。
4. **水平翻面零偏移**：切換 `scale.x = -1` 時，武器握柄精準留在 `HandFront` 掌心、腳底維持在 `FeetOrigin (0, 0)`。
5. **步態接地與坐騎包夾**：奔跑時支撐腳相對地面無滑步（誤差 `≤ 1~2 px`）；騎乘坐騎時角色雙腿確實夾在 `MountBack` 與 `MountFront` 之間。
