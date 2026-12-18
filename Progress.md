# 進度總覽

只記最近幾次 commit 做了什麼，以及各專案的入口。細節寫在各專案的 `PROGRESS.md`（只放最近 3 次 commit 期間與尚未 commit 的工作）；更早的紀錄在同目錄的 `MILESTONE.md`。

- **接手**：先讀本檔，再讀該專案的 `PROGRESS.md`、README 與 session-state；要查舊事才翻 `MILESTONE.md`。
- **更新**：每次 commit、出門／下班／暫停／交接前，先把詳細紀錄寫進專案 `PROGRESS.md`（新的在上），把超出最近 3 次 commit 的段落原文移到 `MILESTONE.md`，再更新本檔。本檔只留最近約 5 次 commit，更舊的直接刪（git log 查得到）。
- 最新提交以 `git log -1` 查核。

## 最近的 commit

| commit | 日期 | 做了什麼 |
|---|---|---|
| 本次提交（以 `git log -1 -- ios/LeviHost` 查核） | 2026-12-17 | feat(ios-host): 新增 Swift × Godot 4.7 iOS 宿主框架規格（`docs/ios-swift-framework/SPEC.md`）、`godot-kit` iOS `.pck` 匯出腳本與 `NativeHost` 橋接、以及 `levi-strongest` 的 `LeviHost` SwiftUI PoC（含 Game Center / StoreKit 2 / Keychain / `GKSavedGame`、`mobile` 渲染器分流與 `LESSONS.md` 更新）；Godot 單元與規則測試、PCK 匯出與 Swift 6 Services 型別檢查通過，Xcode 實機建置待驗 |
| 本次提交（以 `git log -1` 查核） | 2026-12-14 | 收錄多專案最新進度：`cozy-isle`、`parallax-camp`、`levi-strongest`、`godot-ui`、`godot-assets`（flora／quaternius）、`design/ux` 與 `AGENTS.md`（遊戲畫面按鈕規範）；本次為整理提交，測試未重跑 |
| `2cf5df6e` | 2026-12-11 | feat: add cozy-isle prototype and project documentation |
| `28fdee90` | 2026-12-08 | feat: add levi-strongest prototype with scripts, scenes, shaders, and assets |
| `25bb12a7` | 2026-12-05 | refactor: update agent hooks, restructure rules, and add parallax-camp features |
| 本次提交（以 `git log -1 -- prototypes/godot-ui` 查核） | 2026-11-28 | feat(godot-ui): 新增奇幻主題場景與四套 Kenney 共用素材，場景匯入和奇幻測試通過，舊 UI 測試的音效錯誤可在基準重現 |

## 專案入口

| 專案 | 現況（一句） | 進度 | 歷史 |
|---|---|---|---|
| ember-depths 百層浮城（原創） | 12-18 原創世界觀取代同人資料；橫向 1280×720＋38° 低視角；無職業：三種武器各有技能與熟練度，拿著武器升級點亮該區天賦星圖；詞綴／碎晶重鑄；L1＋L2 PASS，未 commit，待實玩 | [PROGRESS](prototypes/ember-depths/PROGRESS.md) | — |
| iOS Swift 宿主框架（LeviHost PoC） | 12-17 完成 Spec（單一遊戲上架、Local-first + Apple 原生服務）、`godot-kit` `.pck` 匯出與 `NativeHost` 橋接、以及 `levi-strongest` SwiftUI 宿主骨架；待 Xcode 連網拉取 `SwiftGodotKit` 與實機驗證 | [PROGRESS](ios/LeviHost/PROGRESS.md) | — |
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
