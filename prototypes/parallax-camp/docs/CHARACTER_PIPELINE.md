# Parallax Camp 角色製作與驗收

## 現有本機角色

在 repo 根目錄執行以下指令。素材包維持本機使用，打包前另行確認授權。

```sh
python3 prototypes/parallax-camp/tools/wz283_unpack.py
godot --headless --path prototypes/parallax-camp -s tools/field_lineup.gd
```

第一步只從專案 HAR 的 appearance 組別索引、圖集與位移資料取出分件，跳過不完整的二進位資料包。第二步產生 `user://field_lineup.png`，各列依 `scripts/paper_doll/field_doll.gd` 的 LOOKS 排序，每列依次為站立、行走四格、跳躍、出招三格。檢查鼻眼、瀏海、袖口、腳底線、正反手與武器握點。可用 `scenes/paper_doll_lab.tscn` 逐件調整檢查。

| 職系 | 一轉 | 二轉 | 目前的角色分件 |
|---|---|---|---|
| 劍士 | warrior | fighter、page | 長刀、套裝、鞋、髮型和臉 |
| 弓箭手 | archer | wind_hunter | HAR 中的懸浮飾物、服裝與髮型。出招用 shoot1 和能量弓效果 |
| 法師 | mage | star_mage | 手持媒介、套裝與髮型。出招用 heal 和法術軌跡 |

初心者借用劍士外觀，轉職後依實際職業換裝。城內四人使用其中四組。已穿帽子會套用共用帽款，數值仍來自裝備欄。這份 HAR 沒有完整的傳統弓與法杖逐格圖集。若要把每件戰利品映射到外觀，需要再補上物品對照與動作圖。

## 自製分件的下一步

沿用 [SpriteCast](https://github.com/Sunghwan0112/spritecast) 先固定姿勢與視角、再替換服裝的做法。先做一套自有的側視模板，將出圖與戰鬥資料分開。

```
側視素體與腳底原點 → 站姿、四格步態、跳躍、三段出招
                   ↓
分層繪製髮臉、衣袖、鞋帽、手持物 → 匯出 PNG 與每格錨點
                   ↓
映射分件及遮擋規則 → 角色檢查圖 → 實機左右移動與命中幀驗收
```

1. 以 144×112 的檢查格對齊腳底 (72,91)，原生朝左，右向僅翻轉外觀。以 `scenes/paper_doll_rig.tscn` 設計骨架與輪廓。先用一頂帽子、一件長外套、一件手持物測試各姿勢。
2. 美術以 Aseprite 圖層和 slice 匯出 RGBA PNG 及 JSON。建議新增離線轉換工具，將 slice 的 pivot 轉成每姿勢分件的 x、y，將對位點寫為 map.neck、brow、navel、hand，保留原尺寸與裁切偏移。腳底接地時以實際位移檢查支撐腳。
3. 資料介面見 `scripts/paper_doll/wz283_preview.gd`。manifest 記背前層序、動作名和類別。各物件記 sheets、rects、frames。單一矩形由圖集索引和 x、y、w、h 組成。每格用 sprite 選矩形，z 指定遮擋順序。連身服排除上下身，帽緣透過 H1 遮掉頂髮。
4. 新素材放在可匯出的獨立資料夾，配自己的 manifest、授權與讀取入口。以自有素材重跑相同檢查圖與攻擊測試，缺件時報出物品和姿勢。此 Aseprite 轉換與正式發行素材尚未製作。

## 特效與角色分工

[PixelFX](https://github.com/patch-gg/pixelfx) 的動作分段、[VFEZ](https://github.com/alexnikop/VFEZ-godot) 的材質參數與 [Godot VFX Library](https://github.com/haowg/GODOT-VFX-LIBRARY) 的事件式呼叫作為設計參考。專案採自己的 GDScript 與現有 CastEffect，沒有加入外部插件。技能時序歸 moves.tres，出手與命中分別發送給 StrikeAccents，效果生命週期不改變傷害或離線結算。
