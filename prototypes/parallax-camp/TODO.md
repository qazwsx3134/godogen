# Parallax Camp 待辦與紙娃娃現代化路線

完整改版藍圖見 [REVIEW.md](REVIEW.md)；原廠 WZ 與《小蘑菇World》現代化取捨矩陣見 [mgrpgworld-research-2026-12-10.md](../../docs/research/maple-idle/mgrpgworld-research-2026-12-10.md)；跨 Repo 2D 白模與 AI 裝備製作規格見 [maple-2d-paperdoll-ai-spec.md](../../docs/character-pipeline/maple-2d-paperdoll-ai-spec.md)。

## 先前待辦狀態盤點

- [x] 自動打怪尋怪改為尋離自己最近的怪
- [x] 地圖選單重複開啟正常顯示
- [x] RO 式雙經驗（Base Lv / Job Lv 分開計算）、三系一轉（劍士／弓箭手／法師）與底部楓之谷式橫向狀態列
- [x] M0 止血接線：修復 `sold_overflow` 離線崩潰、接通地面噴寶 `loot_drop`、三分頁手冊 `field_guide`（首領召喚／圖鑑／委託）、城鎮營火 `town_fire`、傳送碑 `waystone` 與 F1 `DevPanel`
- [ ] 角色倒下表現重做（目前是圖片壓扁，將隨 `Skeleton2D` 紙娃娃升級為正式倒地／跪地動畫）

## 角色紙娃娃現代化製作順序（2026-12-10 更新：不照抄 95 幀烘焙）

- [ ] **1. 解剖與規則基準提取（本地 gitignored）**：從 WZ283 提取動作幀時序配比、握點關係、`feetCenter (0,0)` 接地與遮罩規則（全罩帽壓頂髮 `HIDE_TOP_HAIR`、套服蓋上下衣 `EXCLUSIVE_OVERALL`、背向藏臉 `BACK_FACING`）作為數據參照，不放入遊戲 Runtime。
- [ ] **2. 建立 Godot 4.7 `Skeleton2D + Bone2D` 現代白模研究室（`scenes/paper_doll_lab.tscn`）**：
  - 頭／臉／前髮／帽／主副手武器採**剛體 Socket（每件裝備僅需 1~2 張高清原圖）**。
  - 軀幹／上下臂／大腿小腿靴採**關節切分或 `Polygon2D` 雙骨網格（每套衣褲僅需 4~6 張分件）**，後髮與披風加輕量彈簧骨慣性飄動。
  - 濃縮為 **16 層語意 Z-Slot ＋ 動作幀動態 Z 翻轉軌**，並內建 `MountBack / MountFront` 坐騎三明治掛點、頭身比滑桿（2.5～3.5 頭身）與 Shader HSV 染色。
- [ ] **3. 實機動作與接地驗收（`tests/test_paper_doll.gd`）**：以分色白模在 `1440×810 Linear` HD 視口試跑待機、奔跑（步幅同步實際地面位移零滑步）、二段跳、衝刺、三連斬、弓射、施法、騎乘 `sit` 與左右翻面（`scale.x = -1` 握點零偏移）。
- [ ] **4. 輸出標準分件生圖模板**：白模鎖定後匯出固定畫布與樞紐座標的分色模板，供後續非像素 HD 角色、戰鬥裝備與時裝衣櫃批次量產（AI 生圖前先列批次供使用者選擇）。

## 改版里程碑進度（M0～M5）

- [x] **M0**：修崩潰與接通 5 組孤兒資產（L1 + L2 通過）
- [x] **M1**：`1440×810 Linear` HD 視口定錨、`loot_spawner.gd` 抽離、自動烘焙 1D `PlatformGraph`、`Skeleton2D`＋WZ283 並列對照紙娃娃研究室（L1 + L2 通過）
- [x] **M2**：打擊感 2.0（真物理擊退＋踏步前衝＋空中衝刺與跳砍滯空、`mushwood` 三層平台、Lilita One 漸層白框＋暴擊桃紅星芒物件池 `_draw()` 批次跳字、鏡頭 Zoom Punch 與三層音效，L1 + L2 + 60/144 FPS 接地回歸全通過）
- [x] **M3**：三段連段編排及後搖取消、手動與掛機共用排程、可編輯招式時序、Godot VFX 劍弓杖特效、風行獵手與星紋術師、存檔 v8
- [ ] **M4**：
  - [x] **M4-1**：五階稀有度詞綴＋沖天光柱與紫橘賀報＋白綠裝一鍵／自動熔煉轉強化星塵（10 星塵必成 +2）（L1 + L2 通過）
  - [ ] **M4-2**：5 套區域套裝（2 件／4 件效果）＋首領保底代幣兌換
  - [ ] **M4-3**：右上常駐目標導航 HUD＋其餘四位守層者預警／霸體破防條 `BREAK!`／首通通行證
- [ ] **M5**：正式 HD 時裝衣櫃＋Shader 染色、主動戰鬥坐騎（滑翔＋跳馬震地劈擊）、統一 `CreatureRig` 怪物碎片解鎖跟隨撿寶寵物
