# Blender 5.3 Gaussian Splat 研究與舊城建築管線（2026-12-18）

## 結論

Blender 5.3（本機 5.3.1）能**匯入與渲染** 3D Gaussian Splat，不能**生成、訓練或匯出** splat。所以「用 GS 生模型」要靠外部來源（照片掃描或 AI 生成）產出 splat，再拿 Blender 檢視、清理或轉成網格。cozy-isle 跑在手機的 Mobile 渲染器上，正式建築仍以低面數網格為主，splat 只做展示品。

本次做了兩棟原創的中歐舊城建築：**木骨民宅**（出挑木骨樓層、陡斜紅瓦）與**石砌鐘樓**（四面時鐘、開放鐘室、石板尖頂）。造型、配色與名稱都是自己設計，不取自任何作品的特定建築。同一份幾何同時輸出網格與 splat，在 Blender 與 Godot 中都驗證過。

## Blender 5.3 的 splat 支援（實測＋公開報導）

| 項目 | 狀態 |
| :--- | :--- |
| 匯入 | PLY（`wm.ply_import` 自動辨識 3DGS 欄位）、SPZ（`wm.spz_import`）、glTF；Geometry Nodes 另有 Import SPZ 與 Set Point Cloud Type 節點 |
| 資料型別 | `PointCloud`，`type == 'GAUSSIAN_SPLAT'`。屬性有 `position`、`rotation`、`scale`、`radiance:base`；本機實測不透明度接近 1 時不會出現獨立屬性 |
| 渲染 | Workbench（Solid）、EEVEE、Cycles。預設是自發光材質，打光要自己把 Emission 換成 Diffuse，官方說明只有基本支援 |
| 匯出 | 不支援。要轉進遊戲引擎，得自己寫出 PLY，或在 Geometry Nodes 轉成網格 |
| 效能 | 官方標示仍在最佳化；本機 RTX 3070 渲染 2 × 2.6 萬顆 splat 時，EEVEE 1600×800 約數秒 |

## 管線

```
tools/blender/build_oldtown.py   (Blender 5.3 headless)
  ├─ Python 建模 → assets/models/old-town/*.glb        網格版
  └─ 表面面積加權取樣 → tools/blender/out/*_splat.ply  3DGS PLY（INRIA 格式、SH 0 階）
            │
tools/blender/showcase_splats.py  Blender 原生匯入 PLY → EEVEE 並排渲染
            │                      → docs/previews/old-town-blender.png、out/showcase.blend
            ▼
tools/build_oldtown_scenes.gd    (Godot，需真渲染器：xvfb-run)
  ├─ PLY → MultiMesh .res（每顆 splat 一片 quad，shaders/splat_surfel.gdshader）
  └─ PackedScene → scenes/buildings/{timber_house,bell_tower,splat_bell_tower}.tscn
            │
tools/capture_oldtown.gd         放上起始島截圖 → docs/previews/old-town-island.png
```

重建全部：

```bash
cd prototypes/cozy-isle
BL="/mnt/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
"$BL" -b --factory-startup --python "$(wslpath -w tools/blender/build_oldtown.py)" -- "$(wslpath -w assets/models/old-town)"
"$BL" -b --factory-startup --python "$(wslpath -w tools/blender/showcase_splats.py)"
godot --headless --path . --editor --quit            # 匯入 GLB
xvfb-run -a godot --path . --script res://tools/build_oldtown_scenes.gd
xvfb-run -a godot --path . --resolution 1600x900 --script res://tools/capture_oldtown.gd
xvfb-run -a godot --path . --script res://tests/test_oldtown.gd
```

## Godot 端的 splat 呈現

- Godot 4.7 沒有內建 splat。這裡用最簡單的做法：每顆 splat 是 MultiMesh 中一片沿表面擺放的 quad（surfel），片段著色器算高斯衰減，再用 **alpha scissor** 切邊。不必每幀排序，可以投影，也會受 cozy-isle 的日夜光照影響。代價是邊緣偏硬，看起來像「點畫」。
- 每棟約 2.6 萬顆、`.res` 約 1.7 MB，即 2.6 萬片 quad。網格版只有 800～1400 面，所以手機上 splat 只適合當單一展示品，不適合拿來量產建築。
- 真正的照片掃描 splat（各向異性、半透明、帶霧氣）需要依深度排序做 alpha blending，還要 SH 高階係數。到時候應評估第三方 Godot splat addon（先查 `godot-kit/docs/THIRD-PARTY-ADDONS.md`），而不是擴充這個 shader。

## 想要「真的」splat 時的來源

| 來源 | 做法 | 本機狀態 |
| :--- | :--- | :--- |
| 自己建的模型 | 本管線：從表面取樣（無須訓練，形狀精準） | 已完成 |
| 實景／模型多視角照片 | Blender 渲染多視角，或實地拍照 → 用 gsplat、Brush、Postshot 訓練 → PLY | 未做：本機 WSL 沒有 torch，需另裝 CUDA 訓練環境 |
| AI 生成 | 圖或文字生成 3D splat 的服務 → PLY／SPZ | 未做：需外部服務與費用 |

所有來源最後都走同一條路：拿到 PLY 後，經 Blender 5.3 檢視、清理或縮減，再由 `build_oldtown_scenes.gd` 的 PLY 讀取器烘焙進 Godot。讀取器依標頭欄位名稱解析，支援含 `f_rest_*` 的標準 3DGS PLY（只用 0 階色）。
