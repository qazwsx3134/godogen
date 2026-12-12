# 進度總覽

只記最近幾次 commit 做了什麼，以及各專案的入口。細節寫在各專案的 `PROGRESS.md`（只放最近 3 次 commit 期間與尚未 commit 的工作）；更早的紀錄在同目錄的 `MILESTONE.md`。

- **接手**：先讀本檔，再讀該專案的 `PROGRESS.md`、README 與 session-state；要查舊事才翻 `MILESTONE.md`。
- **更新**：每次 commit、出門／下班／暫停／交接前，先把詳細紀錄寫進專案 `PROGRESS.md`（新的在上），把超出最近 3 次 commit 的段落原文移到 `MILESTONE.md`，再更新本檔。本檔只留最近約 5 次 commit，更舊的直接刪（git log 查得到）。
- 最新提交以 `git log -1` 查核。

## 最近的 commit

| commit | 日期 | 做了什麼 |
|---|---|---|
| 未提交 | 2026-12-08 | levi-strongest：依 `docs/LEVI_FAN_GAME_SPEC.md` 完成 M1～M3，再依使用者回饋重做資源與成長（迴旋技能、掉落補給、三種巨人、刀光殘影、永久天賦、裝備）；之後改成弓箭傳說式章節流程（主畫面五分頁、體力、帳號等級、10 關＋Boss、局內三選一、天使、閘門、復活），完成 Boss 與空中轉向天賦；再改成 2.5D（3D 鏡頭）、用 agent-sprite-forge 生成原創圖示／章節卡、弓箭傳說風格主題與版面；戰場再改回 2D，用 Kenney Isometric Miniature 斜視角素材（地板、城牆、石柱、8 方向 Male 角色），2.5D 畫面保留但預設關閉。rules／play／run 測試通過，等手動驗收；另修 godot-kit `camera_shake.gd` 語法錯誤；12-10 迴旋斬大絕（橫幅、加速、不減速）、撞牆撞樹裂痕、巨人慢轉身＋後頸爆擊、鋼索追擊、傷害數字彈跳，測試通過；12-11 加 Web 匯出 preset，網頁版 22 MB，headless Chromium 桌面／手機都能進第 1 關；手感補強（手機震動、發射／停下拉長壓扁、空中轉向與 Boss 時刻回饋）；檢查 Hunyuan3D＋Mixamo 兵長動作（模型 1.6 cm 要修），godot-kit 新增 anim_inspector3d 動作預覽頁；3D 畫面改第三人稱鏡頭（越肩瞄準、追尾飛行），換上 Hunyuan 兵長（模型不進 git，缺檔用 Kenney）；3D 比例改成進擊的巨人（場地 67.5×120 m、巨人 7～15 m、城牆 50 m、巨木 80 m）；戰鬥中可切換越肩／俯視鏡頭（存檔記住），拉弓時越肩鏡頭會轉向瞄準方向；俯視看得到城牆、兵長放大 5 倍；石牆與霧讓畫面不那麼卡通；巨人換成 Quaternius UAL2 人體模型（只留 4 段動作），巨木換成 Quaternius Tree_1／Tree_5；修好 Boss 殺不死（弱點分開砍時第二階段不會開始），發射／反彈／空中轉向先往正前方射勾索再被拉出去（兩條鋼索、腰間噴氣）；大地圖＋原作地形＋可破壞地形等使用者給參考，未完成清單在 levi PROGRESS 之九 |
| 本次提交（以 `git log -1 -- prototypes/godot-ui` 查核） | 2026-11-28 | feat(godot-ui): 新增奇幻主題場景與四套 Kenney 共用素材，場景匯入和奇幻測試通過，舊 UI 測試的音效錯誤可在基準重現 |
| 本次提交（以 `git log -1 -- AGENTS.md` 查核） | 2026-11-28 | docs(repo): 加入共用 F1 開發面板和外部 3D 素材索引的使用原則，供後續 Godot 原型套用。純文件更新 |
| 本次提交（以 `git log -1 -- docs/mz-dream` 查核） | 2026-11-28 | docs(mz-dream): 收錄鏡頭、草地、角色遮擋的 WebGL 畫面研究與參考圖集，PNG 標頭和切框 JSON 驗證通過 |
| 本次提交（以 `git log -1 -- prototypes/one-more-rock` 查核） | 2026-11-28 | feat(one-more-rock): 收錄採石、搬運和工坊原型、露頭礦片、八路升級、拾運與破石機、共用 F1 開發面板。六項 Godot 回歸與 Web 匯出已有證據，手機真機待驗 |
| 本次提交（以 git log 查核） | 2026-11-25 | feat(parallax-camp): 新增森林營地與跑跳試驗道、分件旅人和鏡頭系統；沿用 60／144 FPS 測試證據 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(walker-tps): expand combat and urban environments；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(pixel-aquarium): add aquarium prototype；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | art(parallax-camp): add prototype artwork；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(hole-eater): add 3D hole prototype；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(godot-ui): add reusable UI components；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(godot-assets): add shared UI asset library；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | feat(godot-kit): add shared tools and optional addons；整理提交，測試未重跑 |
| 本次提交（以 `git log` 查核） | 2026-11-23 | chore: record repository guidance and ignore Godot caches；整理提交，測試未重跑 |
| 未提交 | 2026-11-13 | debt-commission：稽核 P0–P2 全修（設定層級、手機字級 ×1.25、cut-in 殘留、目錄／卷宗／存檔卡等）；新增標題橫幅、捲動 CG（`bg` `scroll`）、調查方向鈕與矮螢幕自動收起、卷宗直長卡片＋羅馬數字空卡、工具列圖示按鈕 |
| 未提交 | 2026-11-13 | debt-commission：UI／UX 稽核報告 `reviews/2026-11-13-uiux-audit.md`（P0 設定被目錄蓋住；字級偏小等），`screen_audit.gd` 加量測模式；尚未修 |
| 未提交 | 2026-11-13 | debt-commission：「吐槽！」改一般深藍按鈕；角色熱區改由角色 scene 的 `Art/Spots/<名稱>` node 決定（`"spot"`）；結局改成全暗→卷軸→點一下才出現重玩／回標題（`end_controls.tscn` 刪除）|
| 未提交 | 2026-11-12 | debt-commission：換背景轉場重做（墨暈分批暈開＋退墨、故障跳格錯位＋RGB 分離、筆刷實心墨帶＋飛白；新舊畫面都參與、直式橫式一致）|
| 未提交 | 2026-11-12 | debt-commission：故事可設直式／橫式（`orientation`，畫布 1080×1920 ↔ 1920×1080，node 的 `metadata/portrait_layout`）、「功能展示（直式）」、功能展示補進階段落（話題／證言／連擊＋QTE／導演）、編輯器「畫面方向」、`tools/screen_audit.gd`；LESSONS 加 3 條 |
| 未提交 | 2026-11-12 | walker-tps：勾索拆成 `Combat/Grapple`、繩索甩尾、移動加速（6／9 m/s）、圖層常數；asset-gen：新增 `modeling.md`（程序化建模 pipeline 與拓撲規則）與 `tools/check_topology.py`，docs/86 melee／tank 拓撲檢查結果；LESSONS 加 4 條 |
| `3065d559`（使用者提交） | 2026-11-12 | docs/86 melee／tank 敵機模型；debt-commission 程式結構 D1–D7（具型別 runner、畫面 enum、驗證搬出、機器人思考時間）；walker-tps scout AI 狀態機／預判／協同、步態地形傾斜；三個專案的程式改善文件 |
| `62849c19` | 2026-11-11 | walker-tps：首次收錄完整戰鬥原型、地圖／雙機體素材、14 個處理後音效與署名；補忽略規則，Git 乾淨副本匯入／音效／戰鬥驗證 |
| 最新（`git log -1`） | 2026-11-07 | 合併 origin/master：mortal-city 以 Mac 的 roguelike（ADR 0001）為準，WSL 舊架構的 `c8fb8afd` 只留下不衝突的圖與新檔，其餘待移植（見 mortal-city PROGRESS「合併」段） |
| `2ea3970a` | 2026-11-07 | mortal-city：進度與待辦整理（只有文件）；11-05 段落搬進新的 `MILESTONE.md` |
| `cf9bc101`＋`5090c606` | 2026-11-06 | mortal-city 改成單機文字冒險 roguelike（ADR 0001）：新宿切片（程序地圖、8 種節點、名聲卡牌／道具三選一、救命保單、傳奇檔案）、霓虹 icon 與贓貨黑市、回覆逐則出現、連續進度條、系統訊息分行與自動捲動、任務完成 toast＋結案畫面、戰鬥特效；灣岸 03／06 試讀稿（未接入）；LESSONS 加 2 條 |
| `18c37763` | 2026-11-05 | debt-commission：`main.gd` 拆成外殼＋五個分段檔（G6）、章節選擇「流程圖」（G4）、換背景 shader 轉場（brush／ink／glitch）、手感回饋（震動分級、HUD 與提示跳動、固定音效）、kit 同步；LESSONS 加 2 條 |
| 最新（`git log -1`） | 2026-11-10 | debt-commission：TODO 列出 33 項音效待辦；Codex（Luna max）產生的第一批介面候選圖 42 張（按鈕三套、「吐槽！」按鈕、標題題字、開機畫面、App 圖示、評價印章、結局卡、鑑賞封條、碎眼鏡）放在 `art_src/ui/gen-20261110/`，等作者挑 |
| `965d4a89` | 2026-11-10 | mortal-city：救命保單最多一張、分廉價／標準／白金三級（決定救回來的下場）；地圖最後一關不再被上緣漸淡遮住；做法選單拿掉風險與裝備的百分比；換區換一批中間人與神機醫（阿凜、潮伯、海鷗，頭像待畫）；名聲：6 則事件的「亮出名號」選項，名聲每 3 級通緝 +1、精英對手依名聲加強 |
| `18e03b97` | 2026-11-09 | 依 game-critic 評審改善兩個原型。debt-commission：S 評價要 60% PERFECT、`tools/bot_players.gd` 五種機器人玩家、冷場原因／調查落空提示／普通吐槽音效／長按上滑教學、過時文件、README 玩法假設草稿、stage 改 Pre-Production。mortal-city：致命機率上畫面、掉寶與路線脫鉤、地圖「下一步」資訊、回饋與二次確認、`pnpm smoke`；危險節點取捨（起始三選一、安全選項付代價、重傷生還與舊傷、風險 ×1.5）、義體不限數量＋神經錯亂＋裝備屬性門檻、流派卡權重與保底、漲價＋訂製與升級義體 |
| `996c51d5` | 2026-11-09 | game-critic 評審報告：debt-commission 與 mortal-city 各一份（`reviews/2026-11-09-game-critic.md`），建議列進兩邊 TODO |
| `db3ec71a` | 2026-11-09 | debt-commission：故事只留功能展示與桂短篇，舊故事搬進 `tests/fixtures/`；`prototypes/GAME_DEV_FLOW.md` |

## 專案入口

| 專案 | 現況（一句） | 進度 | 歷史 |
|---|---|---|---|
| cozy-isle 微縮浮空島 | 12-11 完成首版完整可玩循環（平滑有機高度場地形＋清澈水塘、12→16→20 隨機擴島、升／降／水塘雕刻即時連動建築、Kenney Retro Fantasy+Urban 積木組裝共 9 款建築、Q 彈收合抽屜 UI、`/game-feel` 落地塵土＋Trauma 微震、Mobile 像素細描邊後製與本機存檔）；匯入 0 error、`test_island_poc.gd` 全 16 項 L2 PASS，待實玩檢驗核心 Loop 後決定 M2-C 正式美術或真機效能 | [PROGRESS](prototypes/cozy-isle/PROGRESS.md) | — |
| godot-ui 共用介面 | 12-09 商業級 UI 階段 1 地基完成、未提交：字型、單一 Theme、焦點框、kit `Modal`／`InputHint`／動畫 profile，兩個測試 ALL PASS；ABCD 風格參考圖在 `art_src/ref-20261209/` 等作者選方向，下一步是階段 2 動效與階段 3 美術 | [PROGRESS](prototypes/godot-ui/PROGRESS.md) | — |
| godot-assets 共用素材庫 | 新增四套 Kenney UI、圖樣和開發貼圖，附包內授權與素材索引 | [PROGRESS](prototypes/godot-assets/PROGRESS.md) | — |
| 《夢靨植人》畫面研究 | 已整理原作畫面與 Godot 做法，下一步是鏡頭、植被遮擋和躲藏的最小試作 | [PROGRESS](docs/mz-dream/PROGRESS.md) | — |
| godot-vfx 統一特效庫 | 已建立獨立專案並整併 godot-kit 原 VFX 區（41 Scenario＋46 00GameDevs＋Pixel），新增 VFEZ 模組著色器與 vfx.lab 分層 3D 光暈／光束；匯入與 4 測試全 PASS，one-more-rock 已採用 `--core` | [PROGRESS](prototypes/godot-vfx/PROGRESS.md) | — |
| One More Rock 石頭裡有什麼？ | 已優化敲擊原石（分次崩裂＋裂口透視內部礦物、稀有分級光暈、首次發現直衝天際光束與專屬慶祝音、一場一次七彩獨特礦石「虹晶石心」與三件遺物合成），7 項 L2 回歸全 PASS；待實機看視覺與存檔 | [PROGRESS](prototypes/one-more-rock/PROGRESS.md) | [實作與里程碑](docs/incremental/One-more-rock/IMPLEMENTATION.md#六個里程碑與工期) |
| 本次提交（`git log -1`） | 2026-11-11 | walker-tps：首次收錄完整戰鬥原型、地圖／雙機體素材、14 個處理後音效與署名；補忽略規則，Git 乾淨副本匯入／音效／戰鬥驗證 |
| debt-commission 萬事屋吐槽 ADV | 故事為功能展示（橫式＋直式）與桂短篇；11-12 直式／橫式可切換與功能展示進階段落（未提交，待作者看畫面）；11-12 程式結構改善 D1–D7 完成（D3 延後），完整測試 56/57（`reading_scenes` 改動前就失敗）；介面圖待作者看畫面及手機；音效與評審 #2 仍在 TODO | [PROGRESS](prototypes/debt-commission/PROGRESS.md) | [MILESTONE](prototypes/debt-commission/MILESTONE.md) |
| godot-kit 共用模組 | VFX 區已整併至獨立專案 `prototypes/godot-vfx`；其餘維持 Phantom Camera、可選裝 addon 與 SaveSlots | [PROGRESS](prototypes/godot-kit/PROGRESS.md) | — |
| pixel-aquarium 像素水族箱 | 同種成魚自動配對、離線產卵與孵化；手機背包、道具回售、點按旋轉及拖曳通過 L2，採 B 木紋、葉飾及緊湊 UI，真機待驗 | [PROGRESS](prototypes/pixel-aquarium/PROGRESS.md) | — |
| parallax-camp 森林營地 | 12-11 M3 已接入三段連段與離線結算、劍弓杖特效及弓法二轉，下一個里程碑為 M4 裝備稀有度、套裝與首領戰 | [PROGRESS](prototypes/parallax-camp/PROGRESS.md) | [MILESTONE](prototypes/parallax-camp/MILESTONE.md) |
| walker-tps 四足戰甲 | 11-21 城市場景：廢棄大樓／塔樓（shader 窗格）、程序化柏油與彈坑、T 型路障、高架鐵道、路燈／電線桿／廢車／看板；主砲直擊 55＋濺射 5.5 m、後座力加強；L2 通過（未提交）；手感與手機效能待實玩，大樓可破壞待決定 | [PROGRESS](prototypes/walker-tps/PROGRESS.md) | — |
| seal-meadow 蓬蓬草原 | 暖陶瓦風格與商店三視圖已定方向；可走商店、入口與路牌樣板已接入，正式 2D 紙娃娃及手機真人驗收待做，多人延後 | [PROGRESS](prototypes/seal-meadow/PROGRESS.md) | [MILESTONE](prototypes/seal-meadow/MILESTONE.md) |
| hero-horde-idle 全員推王 | 等真人前三層、手機恢復成本與作者素材 | [PROGRESS](prototypes/hero-horde-idle/docs/PROGRESS.md) | [MILESTONE](prototypes/hero-horde-idle/docs/MILESTONE.md) |
| 魔都傭兵（mortal-city，單機文字冒險 roguelike，ADR 0001） | 新宿→灣岸兩區可玩；評審 R1、R2、R4（大部分）–R8、R10 已做，加上神經錯亂、保單分級、名聲的用處與代價；骰池改版（DnD 式，`docs/DICE-POOL-SPEC.md`）：A1 委託場面、A4 危險節點致命判定＋劇情做法場面、A5 事件擲骰、A6 錯亂骰、D8 精英撤離沒有戰利品、致命判定失敗有敵人就打追擊戰、賽博風骰子圖示＋擲骰動畫＋第一次介紹，都已完成、未提交、未試玩；`pnpm test`＋`pnpm smoke` 自動驗證；下一步是作者試玩骰池，再排 A2／A3／A5／A7、B | [PROGRESS](prototypes/mortal-city/PROGRESS.md)／[設計進度](docs/cyberpunk-text-mmo/PROGRESS.md) | [MILESTONE](prototypes/mortal-city/MILESTONE.md) |
| dreamling-idle 夢靈遠行 | 第一個可玩版本完成，暫停 | [PROGRESS](prototypes/dreamling-idle/PROGRESS.md) | — |
| kagura-dango 丸子大胃王（神樂生日） | 完整比賽可玩：裁判開場、三回合（三人齊吃→拋丸子→全力餵食）、對手隊、神樂變胖；佔位美術；待做第 1 回合「老闆端上桌」回饋 | [PROGRESS](prototypes/kagura-dango/PROGRESS.md) | — |
| erwin-run | 可玩到結局，未上傳 itch | [PROGRESS](prototypes/erwin-run/PROGRESS.md) | — |

開發流程與評審：[prototypes/GAME_DEV_FLOW.md](prototypes/GAME_DEV_FLOW.md)（從點子到上架的階段、關卡與工具）；skill `game-critic`（`prototypes/godot-kit/skills/game-critic/`，2026-11-09 新增後又改成引用 Studio 角色標準，最新修改未 commit）。

repo 根目錄工具：`preview/` 本機預覽工作台（故事編輯器＋特效試映室），`python3 preview/start.py`，說明見 [preview/README.md](preview/README.md)。

## repo 層級注意事項

- 工作區常有多個 session 的未提交修改：不可 reset、還原、批次加入或順手提交別人的變更。
- 沙箱內 `.git` 唯讀、socket／Chromium／Xvfb 常被擋：是環境限制，不要寫成遊戲壞了，也不要跳過授權。
- post-commit 提示 `git-lfs` 不在 PATH，尚未處理；不要繞過或刪除 hook。
- 此 checkout 沒有 `studio/runtime/codex/`（安裝器產生），未執行安裝器。
- 2026-11-02 拆分前的完整舊版在 `git show 18a2c336:Progress.md`。
