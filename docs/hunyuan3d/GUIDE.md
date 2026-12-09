# Hunyuan3D 圖片生 3D 模型使用說明書

這份說明書聚焦在一件事：**怎麼準備輸入圖片與視角，才能讓 Hunyuan3D（特別是 `Hunyuan3D-2mv`）產出結構準確、貼圖乾淨、能直接進 Godot 4 的高品質 3D 模型。**

---

## 1. 先選對模式：單圖 vs 多視角

```
你要做什麼資產？
├── 簡單道具 / 對稱物件 / 快速測比例
│     └─► 單圖模式 (Hunyuan3D-2mini-turbo 或 2.0)
│         └─ 準備 1 張「微俯 3/4 視角」圖即可
│
└── 角色 / 載具 / 背面與側面有重要設計的主角資產
      └─► 多視角模式 (Hunyuan3D-2mv-turbo 或 2mv) ★推薦
          └─ 準備 3~4 張「正交對齊視角」圖 (front / left / back / right)
```

| 需求 | 建議模型 | 輸入圖片 | 優點 / 限制 |
|---|---|---|---|
| 高精準度角色／主角道具 | `Hunyuan3D-2mv-turbo` | `front` + `left` + `back` (+ `right`) | 背面與側面不會亂猜，比例最穩 |
| 快速試作／免費 T4 省時間 | `Hunyuan3D-2mini-turbo` | 1 張 3/4 視角圖 | 顯存只需 ~6GB，速度快；背面為模型腦補 |
| 單圖較高幾何細節 | `Hunyuan3D-2.0` | 1 張 3/4 視角圖 | 細節比 2mini 好，但仍有背面腦補誤差 |
| 拆成可換裝／可動零件 | `Hunyuan3D-Part` | 上述產出的 `.glb` | 把融合網格切成封閉子零件（建議 L4/A100） |

---

## 2. 決定模型品質的 6 個黃金規則

### 規則 1：選對「視角」與「相機」

- **多視角模式（`Hunyuan3D-2mv`）**：
  - 使用 **正交視角（orthographic）或長焦平視（eye-level, 0° 俯仰）**，避免廣角透視變形。
  - 標準 4 視角對應：
    - `front`：正前方（朝向鏡頭）
    - `left`：左側視角
    - `back`：正後方
    - `right`：右側視角（可選；若物件左右對稱，給 `front` + `left` + `back` 三張就很穩）
  - **關鍵**：所有視角的**頭頂高度、腳底地平線、角色比例必須完全對齊**，不可一張近景一張遠景。

- **單圖模式（`2mini` / `2.0`）**：
  - 使用 **3/4 微俯視角（front three-quarter view，俯角約 15°–25°）**。
  - 避免純正面平視或純側面（單圖若只看純正面，模型無法判斷前後厚度，容易做出「扁餅乾」）。

### 規則 2：角色姿勢選 A-pose（或 T-pose）

```
  好（A-pose，腋下與雙腿有空隙）       不好（手臂貼身 / 交疊 / 拿橫向武器）
        O                                    O
       /|\                                  |||
       / \                                  /|\  ← 手臂會與軀幹黏死
```

- **推薦 A-pose**：雙臂自然張開約 30°–45°，雙腳與肩同寬、腳掌平貼地面。
- **避免**：雙手抱胸、手插口袋、長矛／盾牌橫擋在身體前面、大動作奔跑或跳躍（幾何會黏連，且後續無法綁骨或拆件）。
- 若有武器／披風／可拆裝備，**建議分開生成各自獨立的 `.glb`**，進 Godot 再掛到骨架 socket。

### 規則 3：均勻漫射光，不要戲劇性打光

- **正確**：均勻棚拍漫射光（even soft studio lighting / overcast flat lighting），沒有強烈明暗交界。
- **錯誤**：強逆光（rim light）、夕陽側光、霓虹彩光、地板投影。
  - 原因：Hunyuan3D 的貼圖階段會把圖片裡的「強光與陰影」直接**烘焙成表面顏色（albedo）**，放進 Godot 打燈後會出現洗不掉的假黑影或假亮邊。

### 規則 4：實體厚實、避開 3D 生成地雷材質

| 容易翻車的元素 | 發生什麼問題 | 建議改法 |
|---|---|---|
| 透明玻璃／半透明薄紗／火焰特效 | 網格破洞、長出奇怪實體塊 | 改為不透明霧面（opaque matte）或進 Godot 用 shader 做 |
| 鏡面高反光金屬 | 反射雜訊被當成花紋貼圖 | 生圖提示寫 `matte` / `satin` / `stylized PBR` |
| 極細線條（細劍、天線、飄散髮絲） | 斷裂成浮空碎塊或融化 | 提示加厚輪廓（`chunky stylized proportions`, `thick silhouette`） |
| 地面陰影／底座／場景雜物 | 腳底黏一塊泥巴或浮空底座 | 提示明確寫 `no ground shadow, no pedestal, no floor` |

### 規則 5：純色背景 → 再用工具去背（不要叫 AI 畫透明背景）

- 生圖時**絕對不要**寫 `transparent background`（生圖模型會畫出假灰白棋盤格，反而很難去背）。
- 正確做法：指定與主體顏色對比明顯的**純色中性背景**（例如 `solid light gray background` 或 `solid medium gray background`，主體是白色就改用深灰），再用本機 `prepare_multiview.py --rembg` 去背。

### 規則 6：構圖置中且留白完整

- 主體佔畫面高度約 **75%–85%**，四邊保留 8%–12% 留白。
- 任何部位（頭頂、呆毛、鞋尖、尾巴）都**不可被畫面邊緣裁切**。
- 本專案的 `tools/prepare_multiview.py` 會自動把去背後的圖裁切並統一置中補成 `1024×1024` 正方形，確保多視角尺度一致。

---

## 3. 可直接套用的生圖 Prompt 模板

使用本專案帶入的 `tools/asset_gen.py`（建議 `--model gemini`，對多視角與構圖指令服從度最高）：

### 模板 A：一次生 2×2 四視圖 Turnaround（最快）

```bash
python tools/asset_gen.py image --model gemini --size 2K --aspect-ratio 1:1 \
  --prompt "Orthographic 2x2 character turnaround sheet showing exactly four views of the same stylized chibi knight: top-left FRONT view, top-right LEFT side view, bottom-left BACK view, bottom-right RIGHT side view. Neutral A-pose, arms angled 35 degrees down, feet shoulder-width apart. Consistent height, aligned head and feet baseline across all four quadrants. Even soft flat studio lighting, matte stylized game texture, chunky readable proportions, opaque materials. Solid medium gray background, no ground shadow, no text, no borders, no grid lines." \
  -o inputs/knight_sheet.png
```

生完後**先肉眼檢查四個視角是否對齊、服裝前後是否一致**，確認 OK 再切圖去背：

```bash
python tools/prepare_multiview.py \
  --sheet inputs/knight_sheet.png \
  --sheet-order front,left,back,right \
  --rembg --zip \
  -o inputs/knight
```

### 模板 B：先定案正面，再 Image-to-Image 延伸側面／背面（品質最穩 ★推薦）

如果 2×2 一次生成容易出現細節跑掉，改用兩階段：

1. **先生成並挑出最滿意的正面圖 `front_raw.png`**（單圖 1K）：
   ```bash
   python tools/asset_gen.py image --model gemini --size 1K --aspect-ratio 1:1 \
     --prompt "Full-body orthographic FRONT view of a stylized chibi scout character in neutral A-pose, arms 35 degrees out, feet shoulder-width apart. Chunky game-ready proportions, matte stylized materials, even soft studio lighting, centered with margin, solid medium gray background, no ground shadow, no props." \
     -o inputs/scout_front_raw.png
   ```
2. **用 `--image` 參考正面圖，分別生 `left` 與 `back`**：
   ```bash
   python tools/asset_gen.py image --model gemini --size 1K --aspect-ratio 1:1 \
     --image inputs/scout_front_raw.png \
     --prompt "Exact same character, same scale, same head-to-foot height and lighting, orthographic LEFT SIDE view facing left, neutral A-pose, solid medium gray background, no ground shadow." \
     -o inputs/scout_left_raw.png

   python tools/asset_gen.py image --model gemini --size 1K --aspect-ratio 1:1 \
     --image inputs/scout_front_raw.png \
     --prompt "Exact same character, same scale, same head-to-foot height and lighting, orthographic BACK view facing away, neutral A-pose, solid medium gray background, no ground shadow." \
     -o inputs/scout_back_raw.png
   ```
3. **統一去背、置中補方與打包**：
   ```bash
   python tools/prepare_multiview.py \
     --front inputs/scout_front_raw.png \
     --left inputs/scout_left_raw.png \
     --back inputs/scout_back_raw.png \
     --rembg --zip \
     -o inputs/scout
   ```

### 模板 C：單圖 3/4 道具／怪物參考圖

```bash
python tools/asset_gen.py image --model gemini --size 1K --aspect-ratio 1:1 \
  --prompt "Stylized medieval treasure chest with iron bands, elevated 3/4 front view (20 degree downward angle), single centered object with margin, chunky game-ready silhouette, matte hand-painted texture, even diffuse studio lighting, solid light gray background, no cast shadow, no floor." \
  -o inputs/chest_raw.png
```

---

## 4. Colab 參數怎麼調最穩？

開啟 [`notebooks/Hunyuan3D_2mv_Colab.ipynb`](notebooks/Hunyuan3D_2mv_Colab.ipynb) 後：

| 參數 | 免費版 T4 (16GB) 建議值 | L4 (24GB) / A100 建議值 | 說明 |
|---|---|---|---|
| `MODEL_PRESET` | `Hunyuan3D-2mv-turbo`（多視角）<br>`Hunyuan3D-2mini-turbo`（單圖） | `Hunyuan3D-2mv` 或 `2mv-turbo` | Turbo 版步數少、速度快很多 |
| `NUM_INFERENCE_STEPS` | Turbo: `8–12`<br>標準版: `25–30` | Turbo: `10–15`<br>標準版: `30–50` | Turbo 不需要設太高 |
| `OCTREE_RESOLUTION` | `256` 或 `320` | `380` | 越高幾何越銳利，但顯存與時間大幅上升 |
| `TARGET_FACE_COUNT` | `15000–25000` | `25000–40000` | 貼圖前先減面，可大幅減少 OOM 與 UV 破碎 |
| `RUN_TEXTURE_PAINTING` | 先試 `True`；若 OOM 改 `False` 先拿白模 | `True` | Notebook 已在階段一結束時自動清 VRAM |

---

## 5. 常見翻車問題排查

| 現象 | 常見原因 | 解決方式 |
|---|---|---|
| 背面糊掉、變雙面臉、前後對不上 | 只給單圖，或 `front`/`back` 身高與比例沒對齊 | 改用 `2mv` 並補上 `back` 視角；檢查 `inputs/<name>/` 各張圖頭腳高度是否一致 |
| 腳底黏一塊扁平底座或雜塊 | 參考圖有地面陰影，或去背邊緣沒清乾淨 | Prompt 加 `no ground shadow`，用 `rembg_matting.py --preview` 檢查 `_qa.png` |
| 手臂跟軀幹黏成一塊 | 角色手垂太近、姿勢交疊 | 改 A-pose（手臂張開 35°），武器改獨立生成 |
| 貼圖出現洗不掉的黑影或白邊 | 參考圖有強側光／背光／輪廓光 | 重生參考圖，改為均勻漫射棚拍光 |
| 細武器／髮絲斷裂或變成腫塊 | 結構太細低於 octree 解析度 | 概念圖先畫粗一點，或把 `OCTREE_RESOLUTION` 調高到 `380`（L4/A100） |
| Colab T4 出現 `CUDA out of memory` | 貼圖階段顯存吃緊 | 降 `OCTREE_RESOLUTION=256`、`TARGET_FACE_COUNT=15000`，或重啟 Runtime 後只跑白模 |

---

## 6. 下載後的 Godot 4 匯入前檢查

1. **統一落地原點與公尺比例**：
   ```bash
   python tools/postprocess_glb.py outputs/scout_textured.glb \
     -o outputs/scout_godot.glb \
     --target-height 1.8 \
     --rotate-y 180
   ```
   - 腳底自動歸零到 `Y = 0`，中心對齊 `X = 0, Z = 0`。
   - Godot 3D 前方為 `-Z`，若模型匯入後背對鏡頭就加 `--rotate-y 180`。

2. **檢查面數與檔案大小**（`postprocess_glb.py` 會直接印出 JSON 報告）：
   - 主角／重要 NPC：建議 `10,000–30,000` 三角面
   - 一般怪物／互動道具：建議 `3,000–10,000` 三角面
   - 若需要進一步檢視破面、重複面或線框，可用 Blender 跑 `tools/check_topology.py`。
