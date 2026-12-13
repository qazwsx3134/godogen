# Godot 互動規範庫

2026-12-13 · 依本輪四個原型的實作建立。搭配 [HUD 規格](hud.md) 與 [視覺提案](hud-visual.md) 使用。下列路徑相對於 prototypes/。新畫面優先選用最接近的既有元件，保留各遊戲的 Theme。

## 索引

| 玩家意圖 | 可參照的場景或腳本 | 關鍵行為 |
|---|---|---|
| 開啟或關閉視窗 | godot-kit/addons/proto_kit/ui_anim/modal.gd | 預選、停用背景、逐層返回 |
| 點居民或名牌 | parallax-camp/scenes/ui/conversation.tscn | 對話取代 HUD，服務在右 |
| 切換工具 | cozy-isle/scenes/hud.tscn | 已展開工具有文字及實底 |
| 確認破壞性操作 | Cozy 的 ClearModal | 預選取消 |
| 查看資源 | levi-strongest/scripts/gear_gauge.gd | 圖示、量條、條件數字 |
| 選物與重新定位 | godot-ui/scripts/selection_mark.gd | 勾號與焦點分別表示選取及導覽 |
| 調整動態 | godot-ui/scripts/motion_options.gd | 兩套展示共用當次執行的偏好 |

## 操作與導覽

- 滑鼠按下、觸控輕點、鍵盤確認與手把確認指向同一個動作。保留原本的點擊範圍。圖示與裝飾使用 MOUSE_FILTER_IGNORE，避免吃掉底層按鈕事件。
- 方向鍵或手把移動焦點，Enter 或確認鍵執行。ui_cancel 先關最上層。必要決策如復活與領取離線結算需走專用流程。關閉後焦點回到原觸發者，已隱藏或失效時轉到穩定入口。
- 新彈窗優先用 kit 的 Modal，根層覆蓋全畫面，Dim 決定暗度、Center 包住面板。Camp 沿用既有動畫與動態清單，由 hunt_field.gd 的 _push_focus 和 _pop_focus 隔離視窗。鍵盤可選名牌開啟對話。回到手動戰鬥時釋放模式鍵焦點，Space 留給跳躍。
- 地圖與選單固定在同一側，次要選項取代當前操作。清空、放棄等行為需有明確文字，確認時預選「先不要」或「繼續」。觀景模式提供退出入口。
- 當前工具、選取物與焦點分開繪製。Cozy 使用 ActiveTool 變體與收起文字，背包左上勾號代表選取，右下代表堆疊數量。焦點框不會清掉選取。低氣量同時呈現三角形、百分比與提醒色。

## 鍵盤與手把

四個專案的 ui_accept 支援 Enter、數字鍵盤 Enter、空白鍵與手把 A，ui_cancel 支援 Esc 與手把 B。Levi 用 Start 暫停，返回後焦點回到暫停鍵。Camp 在村內首次按 ↑ 優先選取畫面內的商人，購買後回到同一列的可用動作。Cozy 首次按方向鍵選取建造，開啟後選取第一張卡。擺放時方向鍵移動一格，X 旋轉，A 放置，B 取消。兩套展示的選單關閉後回到原入口。

## 動畫、音效與資料

狀態由遊戲持有，HUD 接收資料、更新呈現並發送意圖。常駐面板依靠 Container 和 anchor 排版。按鈕動畫採 visual-only offset_transform，進出場及數字回饋由 UiAnim 和 TweenOnce 處理。計時採 UiAnim.dur，減少動態時直接落在終值。新 UI 音效走 UiAnim.play_sfx。相同輸入只播一次，結束測試前先退出場景，等待播放釋放。

## 驗證與待辦

以 tests/test_ui.gd、test_fantasy.gd、test_villages.gd、test_hunt_field.gd、test_island_poc.gd、test_run.gd 分別驗證受影響路徑。實體手把、手機瀏海、全域文字放大和跨專案動態偏好尚待驗收。各專案尚未統一使用同一版本的 kit，不要整包覆寫已有的專案副本。
