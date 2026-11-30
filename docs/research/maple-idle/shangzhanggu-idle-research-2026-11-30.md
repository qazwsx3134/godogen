# 上漲谷（play.szg08.com）放置遊戲研究報告

- 日期：2026-11-30
- 證據：使用者以已授權帳號匯出的 HAR（`docs/research/maple-idle/play.szg08.com.har`，26 MB，已 `.gitignore`），release `93385f53a5ccb3b35a027944581fccee2c72291a`
- 擷取時角色：Lv.6 初心者、楓之島「嫩寶狩獵場Ⅱ」。高等內容（轉職、四轉、副本、賭場）只能從資料表與前端程式推論，沒有看到實際回應。
- 「已驗證」＝用 HAR 內的資料實際算過且吻合；「推論」＝從欄位名、註解或前端文字推得，伺服器程式看不到。

---

## 0. 一段話結論

上漲谷是一款**伺服器權威、事件模擬式**的網頁放置 MMO，內容是把楓之谷 v83/v113 的資料（裝備、技能、怪物、地圖、掉落）幾乎整套搬進一個「自動打怪 24 小時」的框架裡，再加上社交經濟（自由市場、交易、公會、組隊副本）、外觀收集（6 種轉蛋＋美容相簿）與休閒賭場（撲克、21 點、百家樂）。前端只負責「把伺服器算好的事件，照伺服器的時間軸重播出來」；傷害、掉落、升級、存檔全在伺服器。資料層的特色是**每一筆資料都帶來源網址與核驗旗標**，數值設計大量沿用原作公式（傷害公式、經驗表都對得上），放置版只改「時間」相關的參數（重生 15 秒、首領 20 分鐘、24 小時掛機上限）。

---

## 1. 研究方法

```
HAR (26MB)
  ├─ 9 個 .js + 19 個 .mjs ─→ 前端邏輯、呈現、client/server 共用規則
  ├─ /api/catalog ×2 ───────→ 資料表（bootstrap 2.9MB + drops 2.4MB）
  ├─ /api/game ×107 ────────→ 協定、角色存檔結構、戰鬥事件
  ├─ /api/appearance ×6 ────→ 紙娃娃（伺服器合成 GIF）
  └─ 562 張圖 + 7 個 mp3 ───→ 只含本次載入過的素材
```

前端未混淆（有大量中文註解，引用 `tests/*.test.mjs`），所以規則讀得很完整；伺服器程式不在 HAR 內，伺服器端公式以「資料＋回應反推」驗證。

---

## 2. 整體架構

```
┌──────────────────────── 瀏覽器（薄用戶端）───────────────────────┐
│ game.js (790KB, 單檔 UI)  appearance.js (紙娃娃)  *.mjs (純邏輯) │
│   │ 每 1.5s POST /api/game {type:'sync', combatCursor, viewCache}│
│   │ 操作 POST /api/game {type:'<動作>', requestId}               │
│   ▼                                ▲ 回應：完整狀態＋事件＋差異雜湊│
│ battle-clock：事件排在「伺服器時間+時鐘差+D」重播               │
└───────────────────────────────────┬──────────────────────────────┘
                                    │
┌──────────────────────── 伺服器（權威）────────────────────────────┐
│ 每角色一條事件時間軸（instanceId / epoch / order）              │
│   攻擊間隔到 → 算傷害 → 怪死 → 經驗/掉落/自動販售/自動補水       │
│ 玩家沒連線也繼續跑；下次 sync 時「補算」(catchingUp, backlogMs)  │
│ 掛機上限 until = 開始時間 + 24h                                 │
│ 存檔＝角色 JSON（含版本號欄位做逐版遷移）                         │
└──────────────────────────────────────────────────────────────────┘
```

### 2.1 為什麼這樣設計（推論＋證據）

| 設計 | 證據 | 好處 |
|---|---|---|
| 伺服器權威 | 前端只送 `target`、`skill`、`statBatch` 等意圖；傷害在 `summary.events[].lines` 由伺服器給 | 有交易／市場的放置遊戲不能信任前端 |
| 事件時間軸＋補算 | `summary.processedEvents / backlogMs / elapsed / catchingUp`；`combatCursor{instanceId,epoch,order}` | 離線收益和在線收益用同一套模擬，不會有「離線公式」與「在線公式」兩套不一致 |
| 決定性亂數 | `character.vitalsRandom.seed` | 升級 HP/MP 隨機成長不能靠重刷存檔洗數值 |
| 共用規則模組 | `equipment-requirements.mjs` 註解：「Shared with the server equip command」 | 前端顯示「能不能穿」與伺服器判定用同一份程式 |
| 存檔逐版遷移 | `growthVersion`、`skillSchemaVersion`、`ammunitionVersion`、`movementPacingVersion`… | 線上改規則時，舊角色在第一次讀取時被遷移，並保留「修正紀錄」 |

---

## 3. 同步協定與網路設計

### 3.1 輪詢節奏（`game.js` 常數，已驗證）

```
操作中 / 看著打怪 ──1.5s──► sync
5 分鐘沒操作 (IDLE_AWAY_AFTER_MS=300000)
        └──► 8.25s ×(0.9~1.1 隨機) 的慢輪詢 (IDLE_POLL_MS=8250)
60 分鐘沒操作 (IDLE_OFFLINE_AFTER_MS=3600000)
        └──► 停止輪詢，蓋「離線掛機中」遮罩；點一下才恢復並一次補算
            （副本、交易、賭場中不進入）
```

### 3.2 請求格式

```json
{ "type": "sync", "characterId": "…",
  "combatCursor": {"instanceId":"solo:<角色>:<地圖>", "epoch":"<uuid>", "order":53},
  "viewCache": {"parts": {"inventory":"<sha256>", "gear":"<sha256>", …},
                "logs":  {"log":"<sha256>", "experienceLog":"<sha256>"}},
  "acceptViewDelta": 1, "viewAlbum": 1,
  "includeSocial": true, "includeBossRespawns": false, "includeLeisure": false }
```

- **combatCursor**：前端告訴伺服器「我已經看到第幾個事件」，伺服器只回之後的戰鬥事件。換地圖時 `instanceId`、`epoch` 都換。
- **viewDelta（差異同步，`view-delta.mjs`）**：背包、裝備、倉庫等 14 個欄位各算一個 SHA-256。雜湊沒變就在回應的 `omitted` 列出，前端沿用舊值；日誌用 `prepend` 只送新的幾行。若基底對不上就丟錯並要求完整同步（註解：「Response hints never authorize a mutation」）。
- **requestId 冪等**：操作失敗（5xx、斷線、電腦睡眠）會用同一個 `requestId` 重送，超過 `PENDING_MAX_AGE_MS=3600000`（1 小時）才放棄。轉蛋、批次出售另有 localStorage 查詢紀錄，可以「查看結果」。
- **版本強制更新（`client-update.js`）**：包住 `window.fetch`，伺服器回 409 代表這個前端版本被拒，強制彈出更新公告並重新載入。
- **資料表分段載入**：`/api/catalog?scope=bootstrap`（2.9MB）先載，掉落表 `scope=drops`（2.4MB）等到打開「自動販售／掉落查詢」才載（`deferredDropData:true`）。

### 3.3 戰鬥重播時鐘（`battle-clock.mjs`，最值得借鏡）

問題：同步週期 1.5 秒，如果收到就播，畫面會「一陣傷害數字、然後空一段」。
做法：每個事件排在 `伺服器發生時間 + 時鐘差 + D` 播放，畫面固定落後伺服器 D 毫秒。

| 參數 | 值 | 意義 |
|---|---|---|
| minDelay | 600 ms | D 的下限 |
| liveMaxDelay | 2700 ms | 在線時 D 的上限 |
| awayMaxDelay | 10500 ms | 慢輪詢時 D 的上限 |
| margin | 250 ms | 處理時間的餘裕 |
| lateGrace | 600 ms | 遲到不超過 0.6 秒的事件立刻播；更晚的只寫進戰鬥紀錄，不快轉補播 |
| decay / fastDecay | 0.05 / 0.25 | D 每秒最多收回 5%（看不出加速），離開模式結束時收 25% |

時鐘差取最近 20 個樣本（60 秒窗）中的**最小值**，也就是傳輸最快的那一次，用單調時鐘（`performance.timeOrigin+performance.now()`），不受玩家改系統時間影響。

### 3.4 頻寬估算

完整 sync 回應約 32～43 KB。在線每 1.5 秒一次，未壓縮約 21 KB/s ≈ 77 MB/小時；viewDelta 省掉背包和日誌後會少很多，但 `summary` 和 `social` 每次都送。這是這套架構的主要成本點。

---

## 4. 核心循環（Loop）

```
秒級 ── 自動普攻／主攻技能（attackInterval，例 720ms）
  │      傷害數字（damage-skin 圖片字型）、受擊、閃避、自動喝水（HP<35%、MP<20%）
  ▼
分鐘級 ─ 怪死→經驗/楓幣/掉落→「自動販售」（每張地圖各自設定保留清單）
  │      「自動補貨」（≤N 個時補到 M 個）、懸賞任務計數（999/9999 隻）
  │      地圖怪物容量（例 22～50 隻），一般怪 15 秒重生
  ▼
小時級 ─ 升級→依「配點計畫」「配技能計畫」自動分配 AP/SP
  │      轉職（Lv10 一轉 → 30 二轉收 30 顆黑珠 → 70 三轉試煉 → 120 四轉付費解鎖）
  │      欄位首領 20 分鐘重生、技能書／卷軸強化裝備
  ▼
天級 ── 24 小時掛機上限（until = since + 86,400,000ms）、經驗加倍券 24h
  │      副本（殘暴炎魔、拉圖斯）每週 7 場、每日排行榜稱號
  ▼
長期 ── 外觀收集（轉蛋、美容相簿 100 格）、自由市場經濟、公會、四轉技能書
```

放置遊戲的「回來領獎」做得很完整：`sessionReport`（本次掛機開始時間、等級變化、經驗、楓幣、擊殺、死亡、掉落、消耗品、停止原因）和「傷害測試報告」（DPS 稻草人地圖）都是給玩家回來時看的帳單。

---

## 5. 戰鬥與計算

### 5.1 傷害公式（已驗證）

擷取時角色：STR 23、DEX 4，單手劍物攻 17，熟練度 10%。伺服器給 `attackMin 2 / attackMax 16`。

```
單手劍（原作公式）
  最大 = (STR×4 + DEX) × 物攻 / 100
       = (23×4 + 4) × 17 / 100 = 16.32 → 16      ✔
  最小 = (STR×4×0.9×熟練度 + DEX) × 物攻 / 100
       = (92×0.9×0.1 + 4) × 17 / 100 = 2.09 → 2   ✔
```

前端的技能說明也照原作算熟練度：`武器熟練度 = 10% + 技能 mastery 值 × 5%`（`game.js:857`）。可見伺服器沿用楓之谷原版的職業／武器傷害公式，不是自創簡化版。

### 5.2 經驗表（已驗證）

`lv 6 → nextXp 372`，與原作經驗表（15, 34, 57, 92, 135, **372**, 560…）相同。

### 5.3 戰鬥事件結構（`summary.events[]`）

```json
{ "at": 1795976026490, "actor": "<角色>", "target": 14, "mob": "gms100100",
  "damage": 3, "effectiveDamage": 3, "lines": [{"damage":3,"critical":false}],
  "skill": null, "weapon": "sword", "hits": 1, "summon": false, "ammo": null,
  "spawnId": "solo:<角色>:<地圖>:<epoch>:28" }
```

受擊另列在 `incoming[]`（`hpBefore/hpAfter/mpBefore/mpAfter`），閃避在 `dodges[]`。每隻怪有唯一的 `spawnId`，前端用它保證「還沒播到的攻擊打的那隻怪先留在場上」，不會出現怪已經換了、數字才跳出來的情況。

### 5.4 技能資料（317 個）

- 類型：support 126、attack 103、passive 87、heal 1；一轉 29、二轉 81、三轉 89、四轉 117。
- 每級一列，欄位直接用 WZ 原名：`mpCon, damage, attackCount, mobCount, mastery, time, prop, cooltime, x, y, lt/rb（範圍框）, bossDmg, summonInterval…`
- `effect.kind` 有 100 多種（`attack, mastery, booster, mapleWarrior, summon, final, charge, stun, freeze, infinity, sharpEyes…`），每種在伺服器各有處理器。
- 四轉技能有 `bookGates: [null, "sb…(20級書)", "sb…(30級書)"]`，必須用技能書解鎖上限，書成功率 50%。
- 放置化改寫：`manualOnly`、`castCondition`、`buffSupported`（可否自動施放），技能描述直接寫放置版效果（例：劇毒麻痺「暈眩到 BOSS 時，同時鎖住牠的回血」）。

### 5.5 升級成長（`catalog.growthNotice`）

| 職業 | HP／級 | MP／級 |
|---|---|---|
| 初心者 | 12–16 | 10–12 |
| 劍士 | 24–28 | 4–6 |
| 法師 | 10–14 | 22–24 |
| 弓箭手／盜賊 | 20–24 | 14–16 |
| 海盜 | 22–26 | 18–22 |

MP 另加「總智力 ÷ 10」（捨去），HP/MP 上限 50,000。隨機值由 `vitalsRandom.seed` 決定（重刷無效）。「擴展技能追溯補計」：晚點學技能不吃虧，技能重置後重算。

### 5.6 組隊與副本經驗

- 同地圖一起掛機，每多 1 位合格隊友 +10%，6 人 +50%。
- 分配：**60% 依傷害貢獻、40% 依等級比例**。合格條件：有造成有效傷害，或等級 ≥ 怪物等級 − 5，或等級 ≥ 直接合格隊友等級 − 5（不能連鎖放寬）。離線掛機在有效期內也算。
- 殘暴炎魔副本：Lv100+、2～12 人、至少 1 名法師、每人 1000 萬楓幣＋20 商城點數、20 分鐘、每週 7 場；經驗 50% 依入場人數平分、50% 依輸出占比，擊破當下必須在場且存活。

### 5.7 死亡與復活

`deaths`、`lastDeathXpLoss`（死亡扣經驗）、`autoRevive{enabled,max:3}`、`autoRespawnPrice{points:10, mesos:10,000,000}`。掛機時可以設定自動復活次數，次數用完就停止掛機，`stopReason` 會寫進 sessionReport。

---

## 6. 資料結構設計

### 6.1 Catalog（靜態資料表，40 個頂層鍵）

| 表 | 筆數 | 大小 | 主鍵／重點欄位 |
|---|---|---|---|
| equipment | 1088 | 896 KB | `drop_<itemId>`；`meta`（WZ 原欄位：reqLevel/reqSTR…/reqJob/tuc/incPAD…）、`type`（分類）、`equipmentType` |
| skills | 317 | 853 KB | `ms<id>`；`levels[]`、`effect.kind`、`bookGates` |
| items | 827 | 329 KB | 卷軸 393、其他 192、技能書 164、消耗 76 |
| cosmetics | 810 | 341 KB | 點裝，一律 100 點 |
| maps | 107 | 231 KB | `mobIds`、`spawns{slots,counts,capacity,normalRespawnMs}`、`bossSpawns`、`ground`（地形折線）、`camera` |
| mobs | 184 | 169 KB | `lv,hp,xp,money[min,max],atk,defense,isBoss`＋動畫圖 |
| scrolls | 390 | 164 KB | `target,rate,stats,cursed` |
| drops（延遲載入） | 148 怪 | 976 KB | `{itemId,min,max,chance(/999999),questId}` |
| mapDrops / autoSellDrops / dropResearch | 20 / 107 / 8 | 1.9 MB | 地圖專屬掉落、自動販售清單、未核實掉落 |
| gachas＋5 種外觀轉蛋 | | 59 KB | `prizes[{kind,key,weight,probability}]` |
| jobs / jobRequirements / quests / fourth / weaponCraft / zakumBox… | | | 規則表 |

**資料溯源**是這套資料層最特別的地方：幾乎每筆都有 `source`（maplestory.io GMS83 API、HeavenMS `db_drops.sql`、楓葉雨攻略站）、`verified / versionVerified / tms113Verified / moneyVerified`、`rateBasis`（例：「沿用目前一般怪物同一道具的眾數基礎值」）和 `timingNote`（例：「20 分鐘再挑戰為放置版設定，非官方重生時間」）。玩家看得到「這個數字從哪來、是不是官方的」，開發者也能追查每個數值的出處。

### 6.2 角色存檔（`character`，摘要）

```
character
├─ 身分：id, name, job, lv, xp, hp/maxhp, mp/maxmp, ap, sp, stats{str,dex,int,luk}
├─ 外觀：appearance{gender, style, face, hairId?, faceId?, skinId?, earId?, hairColor?}
├─ 戰鬥：weapon, active(主攻技能), skills{id:lv}, buffs, skillReadyAt, summons,
│        nextAttackAt, hurtUntil, attackInterval, abilities{attackMin,attackMax,…}
├─ 掛機：auto, since, until, map, mapInstanceId, target, supply{hp/mp 道具與門檻},
│        autoBuy, autoSell(每地圖), statPlan[], skillPlan[], autoRevive, partyBuffs[3],
│        selfHeal/partyHeal{threshold}, quickCast(≤4)
├─ 物品：inventory{key:qty}（舊）＋ inventoryStacks[{uid,key,qty,locked,revision}]（新）,
│        gear{slot: 裝備實例}, equipmentBag[], warehouse*, cashBag, cashVisuals, bagItemOrder
├─ 紀錄：log[], experienceLog[], sessionReport, levelPace{level,activeMs,history}
├─ 進度：quests{id:{count,claimed}}, kills, deaths, bossCooldowns, resetCounts/resetTerms
└─ 遷移：newCharacterVersion, growthVersion, skillSchemaVersion, ammunitionVersion…
```

**裝備實例**（同一件裝備可以有不同強化結果，所以用 uid，不用 itemId）：

```json
{ "uid": "8f69…", "key": "sword", "itemId": 1302000, "type": "sword",
  "name": "單手劍", "slots": 7, "maxSlots": 7, "successes": 0,
  "stats": {"incPAD": 17}, "boundCharacterId?": "…", "reqFree?": true }
```

**物品堆疊**同時保留舊的 `inventory{key:qty}` 和新的 `inventoryStacks[]`（帶 `uid` 與 `revision`）。`revision` 讓交易、市場、鎖定可以做樂觀鎖。這是線上遷移到一半的痕跡：新舊兩種表示法並存。

---

## 7. 數值設計

### 7.1 怪物成長曲線（一般怪 129 隻，對數迴歸）

```
HP  ≈ 0.72 × lv^2.29
XP  ≈ 0.26 × lv^1.77
ATK ≈ 6.39 × lv^0.87
⇒ HP/XP ≈ lv^0.52：等級越高，同樣經驗要打的血量越多
```

| 怪 | Lv | HP | XP | HP/XP |
|---|---|---|---|---|
| 嫩寶 | 1 | 8 | 3 | 2.7 |
| 綠菇菇 | 15 | 250 | 26 | 9.6 |
| 青螃蟹 | 37 | 1,950 | 80 | 24 |
| 變形黑吉拉 | 68 | 13,000 | 445 | 29 |
| 巨人維京 | 98 | 58,000 | 2,600 | 22 |

再加上經驗表約為指數成長，升級時間自然拉長。放置遊戲需要的「越後面越慢、但裝備與轉職能明顯加速」的節奏，原作曲線本來就有，所以不用重新調。

### 7.2 首領（40 隻）

蘑菇王 Lv60 / 58 萬 HP、九尾妖狐 Lv70 / 999,999 HP / 7,777 XP、噴火龍 Lv105 / 370 萬、海怒斯 Lv110 / 6500 萬、拉圖斯 Lv125 / 2300 萬、殘暴炎魔本體 Lv140 / 8800 萬＋8 隻手臂（各 2500～3300 萬）。欄位首領採 20 分鐘再挑戰（放置版設定）。另有 HP 1 億的「傷害測試稻草人」，專門給 DPS 測試報告用。

### 7.3 掉落機率（chance ÷ 999,999）

| 項目 | chance | 機率 |
|---|---|---|
| 楓幣 | 400,000 | 40% |
| 一般裝備（例：綠髮帶） | 643.5 | 0.064% |
| 一般裝備（例：白棉上衣） | 350 | 0.035% |
| 轉職試煉黑珠 | — | 35% |
| 投擲物（全部統一） | — | 0.00005% |
| 四轉技能書（各怪） | 1e-6 | 極低 |

放置版沒有改原作（HeavenMS 社群資料）的掉落率，靠「24 小時不停打」補回期望值。

### 7.4 裝備與強化

- 裝備分布：帽 132、上衣 124、鞋 123、套服 122、褲 108、手套 107，加上 16 種武器、盾、披風、耳環、戒指 4 格、墜飾、勳章、肩飾、眼飾。
- 需求等級集中在 Lv10～100（每 10 級約 100～134 件），Lv110+ 只有 18 件，後期裝備靠四轉、副本與製作。
- 卷軸格數（tuc）：7 格 683 件、5 格 262 件、10 格 127 件。
- 卷軸成功率：100% / 70% / 60% / 30% / 10%，其中 130 張是詛咒卷（`cursed:50`＝失敗有 50% 機率裝備消失）。
  - 例：單手劍攻擊 100%：物攻 +1；60%：物攻 +2、力量 +1；10%：物攻 +5、力量 +3、物防 +1。
- 神匠之魂批次強化（`artisanScroll`）：一次最多 10 張、每張手續費 10 萬楓幣，可以設定「成功 N 次就停」。
- 武器製作（`weaponCraft` 21 筆）：例如 10 億楓幣＋三種材料各 10 個，成功率 100%。
- 殘暴炎魔箱（`zakumBox`）：頭盔權重 78 / 975，其他裝備 23，另有 30 本技能書。

### 7.5 經濟：產出 vs 消耗

```
產出                                   消耗
─────────────────────                  ──────────────────────────────
怪物楓幣（40% 掉落）                    藥水／補給（自動補貨）
自動販售掉落物                          卷軸 7萬（100%）、神匠 10萬/張
懸賞任務（例 1499 xp / 6494 楓幣）      轉蛋：作品聯名 500萬、狗鼻貓頭鷹 100萬
                                        臉/髮型 200萬、髮色 2000萬、膚色/耳型 1億
                                        美容相簿 1億、四轉解鎖 5000萬+150點、費用 5億
                                        武器製作 10億、副本 1000萬+20點/人
                                        自動復活 1000萬 或 10點
玩家之間：自由市場 5% 手續費（每筆向上取整）、交易 20 格
```

雙貨幣：楓幣（遊戲內產出）與商城點數（`cashPoints`，點裝 100 點）。市場可以用兩種貨幣標價（點數單價至少 2 點），所以點數是玩家之間的硬通貨。高價消耗（1 億、5 億、10 億）用來回收長期掛機累積的楓幣。

### 7.6 轉蛋機率設計

- 作品聯名轉蛋：權重總和固定 10,000，`probability` 直接寫成百分比。服裝單件 0.5%（鬼滅 0.1%），每次最多連抽 10 或 100 次。狗鼻／貓頭鷹 0.01%，抽中會全服公告（`announce`）。
- 外觀轉蛋（臉、髮、膚、耳、髮色）：回應裡有 `eligibleIds` 和 `denominator`。例：膚色 20 種，目前是 2000，`eligibleIds` 列出另外 19 種，`denominator:19`。也就是**從「不是現在這個」的選項裡均勻抽**，每抽必換。機率透明，也不會抽到自己現在的外觀。
- 美容相簿（100 格、1 億）：讓玩家保存抽到的髮型和臉型，解決「抽到新的就失去舊的」的挫折。

---

## 8. 裝備系統細節（`equipment-requirements.mjs`，前後端共用）

```
穿戴檢查順序
  綁定角色？──► 雙手武器＋盾？──► 戒指（同種只能 1 個、最多 4 個）
      ──► 欄位是否開放 ──► 等級 ──► 四圍（含裝備加成；reqFree 測試裝免檢）
      ──► 職業位元遮罩 ──► 性別（itemId 千位數：0 男 1 女）
```

- **職業遮罩**：`reqJob` 是位元旗標（劍士 1、法師 2、弓箭手 4、盜賊 8、海盜 16；−1 = 只限初心者）。沿著 `jobs[job].parent` 往上找到一轉職業，決定角色屬於哪一系。
- **雙手武器**：`twoSword, twoAxe, twoMace, spear, polearm, bow, crossbow, claw, knuckle, gun` 不能配盾。
- **比較**（`equipment-comparison.mjs`）：看一件裝備時，自動找出身上對應的欄位；套服會同時比上衣和褲子。
- **自動販售需求標示**（`auto-sell-requirements.mjs`）：資料缺欄位時顯示「資料不足」，不套用預設值，避免玩家誤賣。
- 其他：倉庫、公會倉庫、鎖定（`lockGear`）、整理背包、批次出售、出售前報價（`bulkSaleQuote`）。

---

## 9. 紙娃娃系統

### 9.1 流程

```
角色狀態 ──outfit()──► 參數
  gender, style, face/faceId, hairId, skinId, earId, hairColor,
  weapon, items=<排序後的 itemId 清單>, v=72
        │
        ▼
GET /api/appearance?…&action=stand   ─┐ 伺服器合成動態 GIF
GET /api/appearance?…&action=attack  ─┘ （失敗回 502「裝備外觀暫時無法載入」）
        │
        ▼
appearance.js：自寫 GIF 解碼器（LZW、disposal、交錯）
  → 影格攤平成橫向 atlas（canvas）
  → 算腳底錨點、站姿外框、每格 delay
  → LRU 快取 12 組、同動作最多 6 個請求、25 秒逾時
```

- **基本外觀走預烘 atlas**：`isBase()` 判斷是「預設髮型＋預設武器＋沒有點裝」時，直接用 `/game/avatars/attack-atlas.json`，不打 API。大部分新手不會用到伺服器合成。
- **點裝覆蓋**（`visualGear`）：`cashVisuals` 依欄位蓋掉實際裝備的外觀，武器點裝只在武器類型相容時顯示（用 WZ 武器代碼 30～49 對照）。套服會移除上衣和褲子，反過來也一樣。
- **髮色編在 ID 裡**：`hairId % 10` 就是髮色（0～7），換髮色＝換 ID 的個位數。
- **快取鍵**：參數用 URLSearchParams 串起來，items 先排序。同一套外觀不管穿戴順序如何，都對到同一個快取。

### 9.2 腳底錨點演算法（實戰調出來的細節）

問題：武器（弓、杖頭、斧刃）垂得比腳低時，「最底下的不透明列」其實是武器，角色看起來會浮在平台上。

```
1. 找身體：不透明像素最密的 26px 直欄窗口 → 身體中心 cx
2. 找腳：由下往上，第一個「連續兩列都有 ≥6px 連續不透明段，
         且該段中心距離 cx ≤ 5px」的列
         （兩隻鞋並排＝寬且置中；斜掛的武器頭偏一邊或是碎段）
3. 只有和舊算法差很多時才採用新結果
4. 用鞋子附近最常見的 3 種顏色，在攻擊動作裡找同色像素群來定錨
```

作者用 maplestory.io 的 `renderMode=FeetCenter` 當正解，核對 341 組武器外觀：誤差 ≤1px 的從 294 組增加到 328 組，沒有任何一組變差。另有 `tests/nov26-feet-anchor-real.test.mjs` 守住結果。

### 9.3 槍手攻擊動作

伺服器的合成器解析不了身體動作別名 `shot`，所以前端分別要兩張單格 PNG（`gunShoot`、`gunStab`），自己依原作時序 `shoot2 240ms → stabO1 540ms（右移 2px）→ shoot2` 對齊腳底合成。失敗就退回 `shoot1`。註解還記錄了一個 bug：`ImageBitmap.close()` 之後寬高會變 0。

---

## 10. 掛機自動化設定（每角色保存，離線也生效）

| 設定 | 內容 |
|---|---|
| 補給 supply | HP/MP 道具、門檻（預設 35% / 20%）、3 格 buff 藥水、自動解異常、用完時「繼續／停止」 |
| 自動補貨 autoBuy | 每項「≤N 個時補到 M 個」 |
| 自動販售 autoSell | **每張地圖分開**；勾選保留，其他新掉落自動賣 |
| 配點計畫 statPlan | 依序「某屬性補到目標值」，計入裝備加成；達成後保留多餘點數 |
| 配技能計畫 skillPlan | 依序學到指定等級 |
| 自動施放 autoBuff | 可自動施放的 buff 技能 |
| 主控台手動施放 quickCast | 最多 4 個按鈕 |
| 低血技能 lowHpSkill／條件技能 conditionalSkill | 條件觸發 |
| 治療 selfHeal / partyHeal | 門檻 % |
| 隊伍 buff partyBuffs | 3 格 |
| 自動復活 autoRevive | 次數上限 |
| 首領自動重生 autoBossRespawn | 上限 100 次（`AUTO_RESPAWN_MAX`） |
| 換圖自動開始 autoStartOnMap | |
| 設定預設組 settingsPreset | 一鍵切換整套設定 |

---

## 11. 社交、經濟與休閒

- 組隊（邀請、跟隨、轉讓隊長、隊伍 buff）、公會（倉庫、楓幣、權限、自動同意申請）、聯盟、好友、聊天。
- 交易：20 格，鎖定 → 確認兩段式；自由市場：攤位 50 項、楓幣或點數標價、5% 手續費。
- 副本：殘暴炎魔、拉圖斯（大廳、準備、隊長開始、投降、聊天）。
- 休閒：德州撲克（房間、補籌碼、表情、攤牌）、21 點、百家樂（含珠盤路、大路、衍生路的路紙計算 `baccarat-roads.mjs`）。
- 排行榜與稱號：等級、人氣、百家樂／21 點勝負王（例「百家樂財神」＝輸最多），每日稱號以勳章形式發放。
- 其他：問答（quiz／knowledge）、人氣（fame）、全服公告（轉蛋大獎、卷軸成功或失敗、撲克）。

---

## 12. 呈現層技巧

- 傷害數字用原作的 damage-skin 圖片字型（`NoRed` / `NoCri` 0～9），暴擊換一套圖。
- 地圖：`map-presentation-data.mjs`（70KB）存每張圖的地形折線 `ground` 與鏡頭；`party-layout.mjs` 在折線上找平坦點排隊友（排除懸崖，坡差 >12px 不站，互相不重疊）。註解寫明「Never used by the server's range/hit calculations」：呈現與判定刻意分開。
- 特效清單全部資料驅動：`skill-manifest.json`（250KB）、`fourth-job-atlas/manifest.json`（530KB）、`monster-actions`、`mob-reactions`、`death`、`special-fx`。
- 分頁隱藏時停止播放和音樂，回來時重置播放時鐘，不會快轉補播。

---

## 13. 開發流程觀察

- 程式裡大量「擁有者 2026-11-xx：「玩家原話」」註解，接著寫原因、做法和驗證數字。看起來是由 AI 代理依擁有者需求逐條開發，每次修改都留下需求原文與量測結果。
- 有測試：`tests/nov25-battle-clock.test.mjs`、`tests/nov26-feet-anchor-real.test.mjs`，純邏輯拆成 `.mjs` 方便直接測。
- `catalogVersion: "TMS v113 目標 · 規則驗證版"`：資料以台版 v113 為目標，逐項標註核驗狀態。
- 缺點：`game.js` 單檔 790KB、3772 行（單行最長 2.2 萬字元），UI 用字串樣板整塊重畫，維護成本高。

---

## 14. 對我們自己專案的啟示

### 值得借鏡

1. **離線＝同一套模擬的補算**：不要寫兩套收益公式。One More Rock 之類的放置原型可以用「事件時間軸＋上限時間」。
2. **重播時鐘**：伺服器（或背景模擬）一批一批產出結果時，前端固定延遲 D 平均播放，是解決「一陣一陣」最便宜的方法。
3. **資料溯源欄位**：`source / verified / basis` 讓數值調整有據可查，也能直接顯示給玩家。
4. **每抽必換的外觀轉蛋**（從「不是目前這個」的選項均勻抽）＋**相簿保存**：降低抽卡挫折。
5. **每張地圖分開的自動販售**、**依序補到目標值的配點計畫**：放置遊戲最常被要求的兩個自動化功能，規格可以直接參考。
6. **前後端共用規則模組**（裝備需求）：顯示和判定永遠一致。
7. **存檔版本欄位＋首次讀取時遷移＋保留修正紀錄**。

### 要避開或改進

1. **IP 風險**：整套楓之谷的資料、圖片、音樂，加上芙莉蓮、SAO、進擊的巨人、鬼滅聯名轉蛋。只要公開營運就有侵權風險。我們只借系統設計，素材和名稱都要原創。
2. **賭場玩法**：用遊戲幣的撲克／百家樂，搭配點數可在市場流通，會接近現金賭博的灰色地帶。上架商店和部分地區法規都要特別注意。
3. **頻寬**：每 1.5 秒送完整狀態，在線約 77 MB/小時（未壓縮）。可以改成伺服器推送（SSE／WebSocket），或把 `summary`、`social` 也做成差異同步。
4. **單檔前端**：拆模組、用元件化 UI，或在 Godot 用 scene 組畫面（依本 repo 規範）。

---

## 15. 未驗證範圍

- 伺服器程式不可見。除傷害公式與經驗表外，命中／迴避、暴擊、怪物防禦減傷、首領機制、詛咒卷銷毀判定、市場撮合都只從欄位與前端文字推論。
- 擷取角色為 Lv.6，沒看到轉職、四轉、副本、賭場的實際回應。
- 圖片只含本次載入過的 562 張；其他素材沒有抓。
- 頻寬為未壓縮估算，沒有量 gzip/br 後的實際傳輸量。

## 附錄：拆出來的檔案（暫存，會被清除）

- 前端程式：`/tmp/claude-1000/-mnt-d-repo-godot-godogen/ba09f2b7-06c9-4f1f-8cc4-ab4c2bf227cf/scratchpad/ex/files/game/`
- 資料表：`/tmp/claude-1000/-mnt-d-repo-godot-godogen/ba09f2b7-06c9-4f1f-8cc4-ab4c2bf227cf/scratchpad/ex/catalog.json`、`…/ex/drops.json`
- API 紀錄：`/tmp/claude-1000/-mnt-d-repo-godot-godogen/ba09f2b7-06c9-4f1f-8cc4-ab4c2bf227cf/scratchpad/ex/api.json`
- 圖片與音效：`/tmp/claude-1000/-mnt-d-repo-godot-godogen/ba09f2b7-06c9-4f1f-8cc4-ab4c2bf227cf/scratchpad/ex/assets/`
