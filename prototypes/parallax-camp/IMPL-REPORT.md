# 藍殼蝸王首勝練習｜實作報告

- 狀態：五項計畫已完成；工作區未 commit、未 push。
- 收費唯一來源：`FieldJournal.boss_summon_cost()`；首層首次支付 100 後，免費重試跨地圖／重載持續至首勝。
- 首勝清除 `trail_retry` 並恢復 100 收費；其他四圖每次召喚均收 100。
- 新場景：`boss_patterns.tscn`、`ground_wave.tscn`、`impact_zone.tscn`；兩招各自擁有預警與接觸判定。
- 首層首領戰保留自動輸出，玩家手動移動／跳躍；結束時恢復召喚前模式與控制顯示。
- 死亡、擊殺、換圖與寫檔失敗會取消預警；寫檔失敗回滾扣款與實例。
- GroundWave warning length 由 speed × active duration + contact radius 推導；首領 HP 提高以呈現兩招。
- 通過：headless import、`test_idle_sim.gd` L1、`test_guardian.gd` L2、`test_hunt_field.gd` L2。
- `test_guardian.gd` 覆蓋免費重試、首勝、雙擊、兩招命中、模式恢復與存檔回滾。另以跳躍與水平移動輸入實測兩招閃避。使用固定種子模擬 100 次，等級 2 不喝藥、計入回復時平均承受 4.74 次攻擊後仍存活。
- Xvfb 已檢查地面波箭頭和落點縮圈，截圖見 docs/previews/；手機真機未驗證。
