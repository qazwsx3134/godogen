# 景觀收藏與首次擴島｜實作與驗收計畫

[場景設計](../../scenes/DESIGN.md) · [共用決策](../../../docs/adr/2026-12-14-three-game-playtests.md)

狀態：已實作，待真人試玩。依序完成基本操作與 L2 回歸；技能名稱在本 repo 可省略命名空間。

- [x] **1. 定義首組景觀**　`warm_arrival`（暖木小舍正門前庭院暖燈，+4）、`hilltop_watch`（高地石磚望樓＋相鄰翠綠松木，+2）、`river_guest`（溪畔涼亭／懸崖燈塔與水塘，+3）使用穩定 ID、局部提示與相對條件；另有不領獎的 `first_expansion_goal` 成長目標。首筆 +4 足供一次擴島。
  技能　`godot-prompter:resource-pattern`、`godot-prompter:godot-testing`
- [x] **2. 比對已確認佈置**　`Main` 只在 `item_committed`／`sculpted` 後把已確認快照交給 `CollectionBook`；預覽取消、拆除與復原不撤銷永久 ID，同組合跨位置只領一次。
  技能　`godot-prompter:component-system`、`godot-prompter:godot-testing`
- [x] **3. 相容既有島嶼**　v1 JSON 增加可選 `collection` 區塊；缺區塊的舊檔只在首次載入核對一次並補寫空集合／既有成就，原建築、地形、島寬和失敗重試均保留。
  技能　`godot-prompter:save-load`、`godot-prompter:godot-testing`
- [x] **4. 完成擴島交易**　IslandMenu 的既有入口檢查 +4 餘額／48 格上限，`expand_island()` 成功後才扣款；不足、連點與上限不改資源。
  技能　`godot-prompter:save-load`、`godot-prompter:godot-testing`
- [x] **5. 接入收藏冊**　新增可編輯 `scenes/album.tscn`／`scenes/collection_entry.tscn`，入口位於島嶼選單；未完成顯示局部提示，完成後揭曉條件與獎勵，介面關閉仍可領獎。
  技能　`godot-prompter:godot-ui`、`godot-prompter:hud-system`、`godot-prompter:godot-testing`

## L2 驗證

在此遊戲根目錄執行。修改場景後先匯入，檢查腳本錯誤與資源載入，再跑受影響測試。

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/test_island_poc.gd
godot --headless --fixed-fps 60 -s tests/test_collection.gd
```

本次 headless 匯入、既有 `COZY ISLE POC`、新增 `COZY ISLE COLLECTION` 均通過；尚未替代真人試玩，仍需觀察玩家能否只靠局部提示完成首組、擴島後主動使用新土地。

## 真人試玩

玩家能否僅憑提示完成首組景觀、使用資源擴島，再主動把建築放上新增土地？記錄需要旁人提醒的步驟。

保留實際操作、是否成功與卡點，等三款都有試玩紀錄後再決定主力。
