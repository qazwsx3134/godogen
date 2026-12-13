# Quaternius 村落與巨木

素材來自本機 model-assets 的 Medieval Village Pack（Buildings/FBX、Props/FBX）和 Stylized Tree Pack，兩包均為 CC0 1.0。各自的 License.txt 隨模型保存。原始包未標版本。

將需要的子目錄放在遊戲的 `res://assets/models/`，保留檔名與相對路徑。若目標已有同名模型或匯入設定，先比對差異。兩個組合場景都可單獨調整子節點的 transform。這些場景用來排列模型，碰撞、遮蔽、夜燈與建築占格由遊戲定義。

| 場景 | 依賴 | 編輯方式 |
|---|---|---|
| [market_square.tscn](assets/models/market_square.tscn) | medieval-village/ | 八個獨立實例，中心涼亭，外圍旅店、民房、鐘塔與磨坊。模型基準面 Y 約為 0 |
| [old_growth.tscn](assets/models/old_growth.tscn) | trees/ | 五棵交錯的高樹。Tree_1 原高約 5.56、Tree_5 約 6.37 個 Godot 單位，調整 Y 比例控制樹冠高度 |

FBX 樹木需要兩個 .fbx.import 內的外部材質映射，連同 bark.tres、tree_leaves.tres、Tree_Bark.jpg 和 Tree_Leaves.png 一起使用。葉材質以 alpha scissor 裁切、雙面顯示。建築原始尺寸約為 House_2 2.22×3.25×3.42、Inn 4.03×3.49×4.02（XYZ）。Levi 和 Cozy Isle 各用獨立的場景比例，保留同一份來源模型。

另附可獨立放置的 `medieval_house.tscn`、`medieval_inn.tscn` 與 `giant_tree.tscn`。巨木實例為 Levi 的約 98 公尺版本，微縮島嶼可直接採用原模型重新縮放。Well.fbx 與 Bench_1.fbx 為 Cozy Isle 使用的配景。
