# Hunyuan3D 模型批次（2026-12-09）

**使用者要求**：
- 戰場要回到 3D。風格維持 mini 那種簡單造型，但不要那麼卡通，色調也要調整。
- 依 `docs/hunyuan3d/GUIDE.md` 的流程生成素材。
- 角色生成後用 Mixamo 自動綁骨、挑動作。
- 風格選「稍寫實的低多邊形」。

**流程**：

```
art_src/h3d/prompts/*.txt ──gen.sh──► art_src/gen/h3d/<名稱>/generated.png    （agent-sprite-forge，本機 Codex 生圖）
        │  角色：先生正面，再以正面為參考生 left、back（GUIDE 模板 B）
        ▼
hunyuan3d-colab/tools/prepare_multiview.py --rembg --zip
        ▼
D:\repo\godot\hunyuan3d-colab\inputs\<名稱>\{front,left,back}.png 與 <名稱>.zip   ← 上傳 Colab 的就是這些
        ▼
【使用者】Colab：notebooks/Hunyuan3D_2mv_Colab.ipynb，產出 <名稱>_textured.glb
        ▼
【使用者】角色：Mixamo 綁骨＋挑動作，產出 FBX
        ▼
【Claude】postprocess_glb.py 校正腳底、高度與朝向，匯入 Godot，換掉 Kenney mini
```

- **共同風格**（每個 prompt 都有）：
  - 稍寫實的低多邊形，簡化的面加上霧面手繪貼圖。
  - 配色是低彩度的土褐、石灰、橄欖綠、深藍綠，點綴暗紅。
  - 均勻漫射光，純灰背景，沒有地面影子和底座。
- **角色**：A-pose，雙臂張開 35°，兩手空著（武器另外生），正交平視。
- **場景與掉落物**：3/4 視角，從上往下約 20°。
- 兵長第 1 版的披風是墨綠色，加上腰間的瓦斯罐，太像動畫裡的調查兵團（規格 §0.5 要求原創），所以改成明確的藍綠色重生；第 1 版留在 `gen/h3d/levi_front_take1/`。
- 岩石和刀刃第 1 版是灰色主體配灰色背景，去背時被吃掉一部分。照 GUIDE 規則 5 改成米色背景重生。

## 2026-12-09 更新：先只做兵長

- 使用者決定先只做兵長一隻，其他素材等兵長的流程跑通再說。
- 使用者提供了兩張公仔商品照：`art_src/levi_front.webp`、`art_src/levi_back.jpg`。它們有版權，已加進 `.gitignore`，不能 commit。
- 使用者原本要求照照片高度還原，Claude 沒有照做：那等於把既有作品的角色整個照搬。改成原創的「最強兵士」，照片只用來參考體型比例和裝備位置，沒有當成生圖的參考圖：
  - 黑色側分短髮，炭灰短披風（內襯暗紅、沒有兜帽），深藍灰高領短外套，橄欖褐長褲，中筒深褐扣帶靴。
  - 全身皮帶，後腰兩側各一個黃銅鋼瓶，兩條大腿外側各一個刀鞘。
  - Prompt 是 `prompts/hero_{front,left,back}.txt`。正面生兩張，選了 A：面的切割較明顯、身形精實。B 留在 `gen/h3d/hero_front_b/`。
- 輸入改成這一組：`hunyuan3d-colab/inputs/levi/`、`levi.zip`。之前藍綠披風那組改名為 `levi_v1`。

## 使用者要做的：Colab

1. 把 `notebooks/Hunyuan3D_2mv_Colab.ipynb` 上傳到 Colab，執行環境選 GPU（免費的 T4 就可以）。
2. 每個素材跑一次 Cell 3 到 Cell 6。Cell 3 的 `ASSET_NAME` 填下表的名稱，再上傳該資料夾裡的圖（檔名要保留 front／left／back）。
3. 下載 `<名稱>_textured.glb`，放進 `D:\repo\godot\hunyuan3d-colab\outputs\`。

| 名稱 | `INPUT_MODE` | `MODEL_PRESET` | 上傳 | 遊戲內高度（m） |
|---|---|---|---|---|
| `levi` | multiview | `Hunyuan3D-2mv-turbo` | front、left、back | 1.7 |
| `titan_normal` | multiview | 同上 | 同上 | 2.5 |
| `titan_abnormal` | multiview | 同上 | 同上 | 2.9 |
| `titan_armored` | multiview | 同上 | 同上 | 2.7 |
| `boss` | multiview | 同上 | 同上 | 5.2 |
| `wall`、`gate`、`tower` | single | `Hunyuan3D-2.0`（趕時間用 `2mini-turbo`） | front | 1.65、2.2、3.0 |
| `tree`、`rocks`、`barrels` | single | 同上 | front | 3.8、1.2、1.0 |
| `gas`、`blade_case`、`gear_chest` | single | 同上 | front | 0.45、0.35、0.55 |
| `blade` | single | 同上 | front | 長 0.6（兵長雙手各拿一把） |

- **參數**：GUIDE §4 建議 T4 用 `OCTREE_RESOLUTION` 320、`TARGET_FACE_COUNT` 角色 25000、道具 10000。如果記憶體不夠（OOM），改成 256 和 15000。

## 使用者要做的：Mixamo（只有角色）

Mixamo 不收 GLB。角色的 GLB 下載回來後，我先轉成帶貼圖的 OBJ zip，再交給你上傳。

| 角色 | 要挑的動作（意思對就好，名字不用一模一樣） | 對應遊戲狀態 |
|---|---|---|
| 兵長 | 待機、跑步、空中（跳躍滯空或下落）、單手揮砍、原地旋轉斬（360° 攻擊）、受擊、死亡 | 待機、瞄準、飛行、命中、迴旋、受傷、陣亡 |
| 三種巨人 | 待機、慢走（殭屍或怪物走路）、出拳或撲抓、受擊、死亡 | 走路、預備攻擊、受擊、死亡 |
| Boss | 待機、重擊砸地（雙手往下砸）、受擊、死亡 | 待機、砸地預備、受擊、擊倒 |

- **下載設定**：FBX Binary、30 fps。第一個動作選 With Skin，其他選 Without Skin。跑步和走路要勾 In Place。
- **存放位置**：`D:\repo\godot\hunyuan3d-colab\outputs\mixamo\<名稱>\`。

## 回來後 Claude 要做的

- `postprocess_glb.py --target-height <上表高度>`：腳底歸零、置中，背對鏡頭時加 `--rotate-y 180`。
- 複製到 `assets/models/h3d/`，換掉 `scenes/actors/*.tscn` 的 `Model` 和 `view3d.tscn` 的牆、城門、樹、道具。`mini_actor.gd` 的動作名稱要對應 Mixamo 的片段名稱。
- 用面數報告檢查：角色控制在 1 到 3 萬面、道具 3 千到 1 萬面，接著做網頁版和手機的效能檢查。

## 2026-12-09 更新：瘦長巨人 `titan_lanky`

- 使用者要求：一隻沒有性別特徵、比例修長、五官怪異的裸身巨人，用低面稍寫實風格。造型是原創的：像假人一樣光滑沒有性徵，身高約 8 頭身、四肢細長。小圓眼分得太開，幾乎沒有鼻子，寬嘴長在接近下巴的位置。
- Prompt 是 `prompts/titan_lanky_{front,left,back}.txt`。正面先生，left 和 back 再用正面當 `--reference` 生成（`gen.sh` 會先切換目錄，參考圖要給絕對路徑）。
- 已經用 `prepare_multiview.py --rembg --zip` 處理好，輸出在 `hunyuan3d-colab/inputs/titan_lanky/` 和 `titan_lanky.zip`。三張的頭頂和腳底對齊，去背無殘邊。
- Colab 設定照上表角色列：multiview、`Hunyuan3D-2mv-turbo`。遊戲內高度還沒決定，可以先用 2.9 m。

## 2026-12-09 更新：三隻看得出是人的巨人（取代 `titan_lanky`）

- 使用者否決了 `titan_lanky`，嫌它太像怪物，要一眼看得出是人。使用者放了三張動畫、漫畫和吉祥物的巨人圖（`gen/h3d/*-titan.*`），那些有版權，只用來理解方向，沒有當成生圖參考。三隻的臉和體型都是原創的普通人：
  - `titan_plain`（一般）：約 6.5 頭身，中年禿頭，小肚子，平靜的空洞微笑。
  - `titan_small`（矮胖）：約 4 頭身，大頭圓肚，頭髮稀疏，瞇眼噘嘴。
  - `titan_odd`（奇行種）：約 7.5 頭身，高瘦，橘色捲髮，臉上有雀斑，瞪大眼睛、嘴巴張成 O 形。
- 寫實比例的成年裸體會被 Codex 生圖的安全審核擋下。使用者同意統一加一塊素色米色腰布，沒有改寫 prompt 繞過審核。
- `titan_small` 的背面加了腰布還是被擋，目前只有 front 和 left。2mv 只給正面加側面也能跑。
- 輸出在 `hunyuan3d-colab/inputs/titan_{plain,small,odd}/` 和同名 zip。

## Colab 參數：三隻巨人（低面數）

使用者要求面數少、不用太精細，所以只改 `TARGET_FACE_COUNT`，其他維持 notebook 預設值。

| Cell | 參數 | `titan_plain` | `titan_odd` | `titan_small` |
|---|---|---|---|---|
| 3 | `INPUT_MODE` | multiview | multiview | multiview |
| 3 | `ASSET_NAME` | `titan_plain` | `titan_odd` | `titan_small` |
| 3 | 上傳 | `titan_plain.zip` | `titan_odd.zip` | `titan_small.zip`（只有 front、left） |
| 4 | `MODEL_PRESET` | `Hunyuan3D-2mv-turbo` | 同左 | 同左 |
| 4 | `NUM_INFERENCE_STEPS` | 10 | 10 | 10 |
| 4 | `OCTREE_RESOLUTION` | 256 | 256 | 256 |
| 4 | `NUM_CHUNKS`／`SEED`／`ENABLE_FLASHVDM` | 預設（20000／12345／勾選） | 同左 | 同左 |
| 5 | `RUN_TEXTURE_PAINTING` | **勾選** | **勾選** | **勾選** |
| 5 | `TARGET_FACE_COUNT` | **6000** | **6000** | **5000** |

- **面數由 `TARGET_FACE_COUNT` 決定**：Cell 5 會先清掉浮空碎塊，再減面到這個數字，最後才上貼圖。臉部五官和皮膚細節大多靠貼圖呈現，幾何面數少一點不太影響辨識。
- **`RUN_TEXTURE_PAINTING` 一定要勾選**：減面只寫在貼圖那個分支裡。沒勾的話，輸出的是 Cell 4 的原始白模，面數通常在幾十萬，完全沒有減。
- **`OCTREE_RESOLUTION` 用最低的 256**：它控制生成時的幾何解析度，不是最終面數。調低可以讓表面少一些細碎的起伏，減面後比較乾淨，也比較快。
- **面數怎麼調**：低於 4000 左右，手指可能黏成一片，臉的輪廓也會變模糊。如果手或臉壞掉，改成 8000 重跑 Cell 5 就好，不用重跑 Cell 4。想再省一點，矮胖型可以降到 4000，因為它手腳短、輪廓簡單。
- **確認面數**：看 Cell 5 印出的「清理減面後: faces=…」。下載後我也會用面數報告再檢查一次（角色目標 3 千到 1 萬面）。
- **輸出**：`<ASSET_NAME>_textured.glb`，放到 `D:\repo\godot\hunyuan3d-colab\outputs\`。
