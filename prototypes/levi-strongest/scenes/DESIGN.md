# Levi Strongest｜空中改線與連斬

[試玩決策](../../docs/adr/2026-12-14-three-game-playtests.md) · [實作計畫](../docs/plans/2026-12-14-relay.md)

已實作方案 A，試玩入口為第 2 章巨木之森第 1 關。沿用 main.tscn 與 levi.tscn，＋為新增節點。

```
Main (Node2D)
├─ WaveDirector (Node)
├─ Levi (CharacterBody2D)
│  └─ ＋RelayWindow (Node)
└─ Feedback (Node)
```

| 節點 | 唯一責任 |
|---|---|
| Main | 接線、指定試玩關及初始化，重開關卡時清理暫態 |
| WaveDirector | 前兩隻同線，第三隻偏離原射線但在可掛距離內 |
| Levi | 飛行、轉向、擊殺和連斬計數。每次擊殺或後頸爆擊提供一次免費改線，保留天賦次數 |
| RelayWindow | 依戰鬥時間計算連斬期限和改線窗口，窗口長度與加時量可調 |
| Feedback | 用既有鋼索提示窗口開關並回饋加時，不更動速度 |

## 訊號

| 訊號 | 發送 → 接收 | 用途 |
|---|---|---|
| shot_started(shot_id: int, initial_velocity: Vector2) | Levi → RelayWindow | 重設本趟狀態 |
| enemy_killed(target_id: int, shot_id: int, hit_position: Vector2) | Levi → RelayWindow | 每次擊殺開始或延續計時並開窗，忽略舊趟或重複擊殺 |
| air_turned(velocity: Vector2) | Levi → RelayWindow | 有效改線立即消耗窗口，有連斬才加時 |
| window_changed(open: bool) | RelayWindow → Feedback | 顯示或撤下提示 |
| extended(seconds: float) | RelayWindow → Feedback | 播放加時回饋 |
| expired(shot_id: int) | RelayWindow → Levi | 只清本段連斬 |
| shot_finished(shot_id: int, kills: int, reason: StringName) | Levi → RelayWindow | 關閉窗口，停止計時 |

## 資料流

發射 → 自動接索穿過前兩隻 → 第二殺提示 → 手動轉向加時 → 第三殺確認連斬。自動換索的 hook_fired 不提供加時。錯過窗口只撤提示，倒數到期才斷連。未致命的後頸爆擊單獨開窗，後頸擊殺只由擊殺事件開窗一次。每次開窗都刷新 Clock 的慢動作，與迴旋技各自計時，取較慢的速度。改線、落地或重開清除本次慢動作。暫停、命中停頓沿用 Clock 的戰鬥時間。

Levi 分別維護本趟擊殺、當前連斬、全局擊殺與最高連斬。shot_finished 的 kills 使用本趟擊殺。逾時不改變瓦斯、飛行上限或已取得的分數。窗口不累積，計時不存檔。試玩開場三隻需可一擊擊殺，其他遭遇維持原配置。
