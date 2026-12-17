# 景觀收藏與首次擴島｜實作與驗收計畫

[場景設計](../../scenes/DESIGN.md) · [共用決策](../../../docs/adr/2026-12-14-three-game-playtests.md)

狀態為待實作。依序執行，先驗證基本操作，再調整回饋。技能名稱在本 repo 可省略命名空間。

- [ ] **1. 定義首組景觀**　從 building_catalog.gd 選新島可用且不需擴島才能取得的物件。指定穩定 ID、局部提示、相對位置條件和獎勵。測預設島不誤觸、首筆足供一次擴島。
  技能　`godot-prompter:resource-pattern`、`godot-prompter:godot-testing`
- [ ] **2. 比對已確認佈置**　把 CollectionBook 接到建造、移動與雕地確認。測同一組合不同位置、預覽取消、拆除重搭、復原和跨島快照，確認只領一次。
  技能　`godot-prompter:component-system`、`godot-prompter:godot-testing`
- [ ] **3. 相容既有島嶼**　在 main.gd 與 island_save.gd 保存永久 ID 和餘額。測舊島首次補發、空集合、重讀及寫入失敗重試。檢查建築、地形與島寬不丟失。
  技能　`godot-prompter:save-load`、`godot-prompter:godot-testing`
- [ ] **4. 完成擴島交易**　把既有擴島入口接到餘額檢查，擴建成功才扣款。測餘額不足、連點、48 格上限、原建築平移、在新土地建造後重讀。
  技能　`godot-prompter:save-load`、`godot-prompter:godot-testing`
- [ ] **5. 接入收藏冊**　用 Godot 儲存 Album 與 Entry 場景，入口放島嶼選單。驗證局部提示、首次揭曉、重開後收藏與減少動態；關閉介面仍可領獎。
  技能　`godot-prompter:godot-ui`、`godot-prompter:hud-system`、`godot-prompter:godot-testing`

## L2 驗證

在此遊戲根目錄執行。修改場景後先匯入，檢查腳本錯誤與資源載入，再跑受影響測試。

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/test_island_poc.gd
```

## 真人試玩

玩家能否僅憑提示完成首組景觀、使用資源擴島，再主動把建築放上新增土地？記錄需要旁人提醒的步驟。

保留實際操作、是否成功與卡點，等三款都有試玩紀錄後再決定主力。
