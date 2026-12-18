# Parallax Camp｜藍殼蝸王的閃避教學

[試玩決策](../../docs/adr/2026-12-14-three-game-playtests.md) · [實作計畫](../docs/plans/2026-12-14-guardian.md)

已實作的方案 A（2026-12-14）。沿用 `hunt_field.tscn`，新增節點已保存為可在編輯器調整的場景；兩種招式各自獨立，BossPatterns 負責一次只跑一招。

```
HuntField (Node2D)
├─ Screen/View/World (SubViewport)
│  ├─ Player (CharacterBody2D)
│  ├─ Mobs (Node2D)
│  └─ ＋BossPatterns (Node2D)
│     ├─ ＋GroundWave (Node2D)
│     └─ ＋ImpactZone (Node2D)
└─ Hud/Ui (Control)
   ├─ ManualControls (Control)：搖桿與右下按鈕群，野外永遠顯示
   └─ FieldGuide (Control)
```

| 節點 | 唯一責任 |
|---|---|
| HuntField | 接線、控制戰鬥生命週期、保留原操作模式並結算傷害和獎勵 |
| Player、ManualControls | 玩家走位與跳躍。自動輸出只負責瞄準和施放，不代替玩家追怪 |
| Mobs | 保留守層者本體血量與受擊判定 |
| BossPatterns | 一次只執行一招，管理本場有效招式編號及是否已命中 |
| GroundWave、ImpactZone | 各自用同一份範圍資料畫預警與判定傷害。地面波可跳過，落點預警後鎖定位置；地面波警示長度由速度、作用時間、接觸半徑推導 |
| FieldGuide | 使用 FieldJournal 的召喚資格顯示費用或免費重試 |

## 訊號

| 訊號 | 發送 → 接收 | 用途 |
|---|---|---|
| contacted(cast_id: int) | 任一招式 → BossPatterns | 生效期間接觸玩家 |
| skill_hit(cast_id: int, kind: StringName) | BossPatterns → HuntField | 只接受當前招式首次接觸，走既有傷害與藥水流程 |
| finished(cast_id: int) | 任一招式 → BossPatterns | 收招。已取消的技能不能排下一招 |
| died(mob: Node2D) | Mob → HuntField | 動畫後清理，不能再次結算勝利 |

## 資料流

手冊召喚 → 檢查所在圖、存活與場上唯一性 → `FieldJournal.boss_summon_cost()` 核價 → 保存扣款與資格 → 進入戰鬥。預警 → 生效 → 收招 → 下一招。第一位守層者的主要傷害由這兩招提供，避免原有自動攻擊重複扣血。首層第一次召喚支付 100 充能並開啟持久免費重試；離圖、戰敗、重開都保留，直到第一次勝利，首勝後恢復 100 收費。一般裝備同級不喝藥目標可承受四至五次主要技能，充足藥水仍可過關。

在 hunt.json 的 journal 增加 trail_retry，舊檔缺欄預設 false。只有 trail、wins.trail 為零且資格有效時才免費，優先用資格並保留新累積的充能。首次支付 100 時同時開通資格。離圖、戰敗、重開保留資格，重新召喚從滿血開始。首勝一次寫入勝場、獎勵與資格清除。已有勝場優先於殘留旗標。其他樓層和首勝後每次仍收 100。

擊殺判定、玩家死亡、換圖都直接停止招式、清除預警、使舊編號失效並還原原操作模式。重啟不續打半場。重複點擊、生成失敗或扣款存檔失敗不得二次扣款或留下幽靈戰鬥。
