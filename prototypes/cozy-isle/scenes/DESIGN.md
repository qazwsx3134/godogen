# Cozy Isle｜景觀收藏與首次擴島

[試玩決策](../../docs/adr/2026-12-14-three-game-playtests.md) · [實作計畫](../docs/plans/2026-12-14-collection.md)

方案 A 已實作，待真人試玩。沿用 `main.tscn` 與 `hud.tscn`，新增 CollectionBook、Album 與 Entry。Album 與 Entry 分別存成可編輯場景。

```
Main (Node3D)
├─ IslandPivot (Node3D)
├─ ＋CollectionBook (Node)
└─ Hud (CanvasLayer)
   └─ Root (Control)
      ├─ IslandMenu (PanelContainer)
      ├─ ＋Album (PanelContainer，收藏冊開啟時顯示)
      │  └─ ＋Entry (PanelContainer，重複卡片)
      └─ AlbumBackdrop (ColorRect，收藏冊開啟時攔截世界輸入)
```

| 節點 | 唯一責任 |
|---|---|
| Main | 接線、協調擴島與一次完整存檔 |
| IslandPivot | 管理已確認的格位、地形與建築。擴島沿用原有平移規則 |
| CollectionBook | 以固定的景觀 ID 管理永久收藏與餘額，比對已確認快照 |
| IslandMenu | 保留現有擴島操作，提供收藏冊入口，不增加常駐按鈕 |
| Album、Entry | 未完成顯示主題與部分提示，完成後揭曉完整條件與獎勵 |

## 訊號

| 訊號 | 發送 → 接收 | 用途 |
|---|---|---|
| item_committed(item_id: String, is_move: bool) | IslandPivot → Main | 放置或移動確認後核對 |
| sculpted(tool: String, water: bool) | IslandPivot → Main | 成功雕刻後核對 |
| discovered(entry_id: StringName, reward: int) | CollectionBook → Hud | 每個 ID 首次達成只通知一次 |
| balance_changed(balance: int) | CollectionBook → Hud | 顯示最新餘額 |
| expand_island_pressed() | Hud → Main | 檢查餘額和尺寸，呼叫擴建，成功才扣款 |

## 資料流

確認操作 → 比對已放置物件與周圍地形 → 以 ID 去重 → 同時更新永久收藏與資源 → 保存整份快照。預覽、落地動畫與開關介面不發獎。拆除和復原只改佈置，不退回已領資格。第一組獎勵足以支付第一次擴建。

沿用 IslandSave 與 AtomicFile。在 v1 加入可選的 collection 區塊，包含 discovered_ids 與 balance，與島嶼快照同次寫入。舊島缺區塊時載入後核對一次並保存，即使沒有達成項目也寫入空區塊；目前已有 collection 區塊的存檔不會因重讀再次核對或重發。新島初始化空收藏，預設佈置不自動給獎。ID 不依座標或島嶼編號產生，跨島只領一次。

按擴島 → 檢查餘額和 48×48 上限 → expand_island 成功 → 扣款 → 保存。失敗不扣款。寫檔失敗保留上一份可讀檔案，提示尚未儲存，重試只寫目前快照。第二島內容留待首次擴島試玩後決定。

首組 ID 與 UI 文案由 `scripts/collection_book.gd` 集中管理；`scenes/album.tscn` 的標題、局部提示與 `scenes/collection_entry.tscn` 的卡片排版可直接在 Godot 編輯器調整。
