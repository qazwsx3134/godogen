# 美術素材來源（2026-12-08 批次）

使用者要求：UI 要更像弓箭傳說、補上素材、畫面改 2.5D；素材用另開 pane 的 GPT 或 `D:\repo\agent-sprite-forge` 的 flow 做。
採用 agent-sprite-forge（ASF）的 flow，路線是 `local:codex-cli`（使用者自己登入的 Codex CLI `image_gen`，不用 API key、沒有計費紀錄以外的花費）。全部是原創造型，不使用弓箭傳說或動畫的角色、圖示或素材。

## 批次內容

| 素材 | 怎麼做 | 選用 | 輸出 |
|---|---|---|---|
| 兵長（站姿） | `master_still.py generate`，`specs/levi.json`，2 張 | 第 2 版 take 2 | `assets/art/chars/levi.png` |
| 兵長（衝刺） | `master_still.py edit`（只改姿勢），2 張 | take 1 | `levi_dash.png` |
| 一般巨人、奇行種、硬質化、Boss | `master_still.py generate`，各 2 張 | take 2、1、1、2 | `titan_*.png`、`boss.png` |
| 巨木 | 同上，`specs/tree.json` | take 2 | `tree.png` |
| 介面／技能／天賦／裝備圖示 | `route_media.py image` 一張圖示表（`prompts/icons_*.txt`），`generate2dsprite.py process` 去背切格 | 全用 | `assets/art/icons/*.png`（42 個，128 px） |
| 章節卡 ×2、草地貼圖 | `route_media.py image`（`prompts/chapter*.txt`、`ground.txt`） | 全用 | `assets/art/ui/` |

- 兵長第 1 版（`gen/levi-rejected-v1/`，不進版控）太像動畫裡的角色（髮型、制服），規格 §0.5 要求原創，所以改成栗色亂髮、藍綠圍巾披風、深藍外套重生。
- 角色圖是單一靜態圖（1 方向、左右鏡像）；走路彈跳、受擊壓扁、閃白、死亡消散都由 `shaders/billboard.gdshader` 做。動作影片（ASF 的 video2dsprite）需要影片路線，這台沒有，之後要做再補。

## 重新匯出

批准新圖後：`uv run --with pillow python art_src/export_assets.py`（從 `masters/`、`proc/`、`gen/` 裁切、縮放到 `assets/art/`）。新的 PNG 匯入後，`.import` 要改成無損、開 mipmap、不自動轉 VRAM 壓縮（`compress/mode=0`、`mipmaps/generate=true`、`detect_3d/compress_to=0`），網頁版才看得到。

## 第三方素材

- 戰場（預設 2D 畫面）：Kenney Isometric Miniature Dungeon 2.3、Farm 2.0（CC0）的正面 `Angle` 圖，`export_iso.py` 產出 `assets/art/iso/`：道具（裁到不透明範圍）、城牆與石柱、`floor.png`（地板圖塊條，`floor_tileset.tres` 用）、`male.png`＋`male.json`（Male 8 方向 × 21 格，同一個框、腳底對齊）；授權檔 `License-farm.txt`、`License-dungeon.txt`。來源在 `D:\repo\godot\model-assets`。
- 2.5D 畫面（預設關閉）：Kenney Mini Dungeon 2.0、Mini Forest 1.0、Mini Shop 2.1（CC0），`assets/models/mini-*/`。
- 介面字型：jf open 粉圓 2.1（SIL OFL 1.1；漢字部分衍生自 Kosugi Maru，Apache-2.0），`assets/fonts/jf-openhuninn-2.1.ttf`，授權檔 `jf-openhuninn-LICENSE.txt`，2026-12-08 從 justfont/open-huninn-font 的 GitHub release 下載。
