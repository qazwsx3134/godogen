# 小蘑菇World（mgrpgworld.com）紙娃娃與全系統深度研究報告

- **研究日期**：2026-12-10
- **證據來源**：使用者授權帳號（`testtest` / 角色 `lain我` Lv.10 蓮）匯出之實機 HAR（`prototypes/parallax-camp/har/mgrpgworld.com.har`，106.83 MB，共 715 筆請求＋884 筆 WebSocket 訊息，已於 `.gitignore` 忽略不入庫），版本號 `build: 98634bb895e5`。
- **程式碼範圍**：完整解析主程式 `js/game.js`（4.25 MB，含 `MSDATA`、`MSGAME`、`MSENGINE`、`MSONLINE`、`MSLOOK`）、沉浸式 2D 戰鬥場景引擎 `js/immersive.js`（5.11 MB，含 `MSBATTLESCENE`、`MSBATTLETERRAIN`、`MSBATTLEBACKGROUNDS`、`MSBATTLESKILLS`）、紙娃娃索引 `assets/appearance/wz283/index.json` 與 `group-*.json` 分包、傷害字型 `damage.json` 與 WebSocket 即時狀態差分流。

---

## 0. 一句話總結（與《上漲谷》的核心差異）

《小蘑菇World》是一款**「雙模式（文字儀表板 ↔ 2D 沉浸式橫向地圖）＋ 伺服器 WebSocket 100ms 狀態差分同步 ＋ 純前端 TWMS v283 紙娃娃動態合成」**的楓之谷系放置養成 MMO：
- 相較於《上漲谷》（伺服器合成 GIF、無平台走位、純 v83 老內容），《小蘑菇World》把 **TWMS v283（新楓之谷現代版）** 的 **11,375 件紙娃娃部件** 做成**純前端 Canvas 即時拼裝引擎（`MSLOOK`）**，並在 `immersive.js` 實作了真實的 **WZ 多層平台地形（Foothold + 梯繩 + 跳躍邊）尋路狀態機、多層視差背景、首字放大的重疊圖片傷害字、多段技能位移與連段特效變體（`castVariants`）**，內容一路涵蓋 Lv.1～300、10 大職業系（含阿戴爾／蓮／劍豪／陰陽師／原創召喚師蕾媞）、39 章主線、27 套裝備與 31 隻現代高難 BOSS（至賽蓮／卡洛斯／咖凌／林波／巴德利斯／尤比太）。
- **關鍵體感限制（也是我們 `parallax-camp` 能做出差異化的突破口）**：在《小蘑菇World》裡，**玩家「只有在城鎮（`patrol` 模式）才能手動走跳爬梯」**，一旦進入狩獵場或副本就變成 100% 伺服器自動走位打怪（連聊天室玩家都在討論「只有在城鎮裡面可以自己走跳動」）；而我們的 `parallax-camp` 支援**「戰鬥中隨時手動跳砍、衝刺、連段取消 ↔ 一鍵切換自動尋怪放連段」**，操作爽感上限能遠超它。

---

## 第一部分：紙娃娃系統深度拆解（`MSLOOK` + `wz283` 純前端合成引擎）

這套紙娃娃設計非常精巧，完全不需要後端合成 API，所有換裝、預覽、戰鬥動作都在瀏覽器端即時拼出並快取。

### 1.1 整體資料流與二進位分包架構

```text
角色外觀狀態 (skin + hair + face + fashion覆蓋 / weapon)
   │
   ▼  z1() 產生虛擬外觀 URI
"v283/Character/feetCenter/2000/65890,57226,1050823,1000150,1070195,1215001/swingO1/2"
   │
   ├─► 1. 查 index.json (899 KB)：確認 ID 在 available(11,375筆) 內，取得 183 層 Z-order
   │
   ├─► 2. 依 Math.floor(itemId / 100) 懶載入分組 JSON：
   │      例：1050823 ──► fetch("assets/appearance/wz283/group-10508.json")
   │      取得該裝備的 info{islot, vslot}, sheets[], rects[], frames{動作/幀}
   │
   ├─► 3. 二進位圖集切片 (q0 函式)：
   │      sheets 寫法："assets/appearance/wz283/packs/0b89ea...bin#202981,14821"
   │      ──► fetch 整個 .bin 進 ArrayBuffer (LRU 快取 16 包)
   │      ──► I1.slice(offset, offset + length) 包成 Blob("image/png") 解碼成 Image!
   │
   └─► 4. 骨架錨點求解 k() + Canvas 繪製 C0() (LRU 快取 320 張合成圖)
          ──► feetCenter 模式：畫在 384×384 Canvas（腳底精準固定在 (192, 192)！）
          ──► preview 模式：畫在 288×256 Canvas（腳底固定在 (152, 176)）
          ──► 一般 UI 模式：掃描 384×384 Alpha 邊界自動裁切空白，輸出最小 DataURL
```

- **為什麼用 `.bin#offset,length`？**
  一萬多件裝備若散成幾十萬張小 PNG，HTTP 請求與檔案系統會爆炸。作者將多個部件的 PNG Atlas 串接打包成少數 `.bin` 二進位檔，前端抓一次 `ArrayBuffer` 就能在記憶體裡用 `slice(offset, offset+len)` 零成本切出單張 PNG 圖集。
- **DOM 自動綁定（`MutationObserver` + `IntersectionObserver`）**：
  UI 只要輸出 `<img data-v283-source="v283/Character/..." loading="lazy">`，`MSLOOK` 的全域 `MutationObserver` 會自動偵測新插入的 `<img>`；若帶 `loading="lazy"`（例如商城衣櫃一次列幾百件時裝），則交給 `IntersectionObserver` **滑到可視範圍才合成**，完全不卡主執行緒。

---

### 1.2 骨架錨點對位演算法（`map` 向量鏈求解器 —— 最核心技術！）

每個部件的每一個動作影格（例如 `walk1/0`）都帶有一組相對自身的局部原點 `(x, y)` 與連接點字典 `map`：

```json
// group-20.json (皮膚身體 2000) 的 walk1/0：
[
  {
    "name": "body", "sprite": 0, "x": 19, "y": 32, "z": "body",
    "map": { "neck": {"x": -4, "y": -32}, "navel": {"x": -6, "y": -20} }
  },
  {
    "name": "arm", "sprite": 1, "x": 6, "y": 8, "z": "arm",
    "map": { "navel": {"x": -12, "y": 2}, "hand": {"x": 1, "y": 5} }
  }
]
```

**10 輪迭代錨點傳播演算法（`game.js` 內的 `plan` 函式 `k()`）**：

```text
[基準點] 身體 (body) 腳底定為世界原點 (0, 0)：
         body.pos = { x: 0, y: -(body.bottom ?? rectHeight - body.y) }
            │
            ├──► 寫入全域錨點表 J0["neck"]  = body.pos + body.map.neck
            │       └──► 頭部 (head) 對齊 neck ──► 產出 J0["brow"] (眉心錨點)
            │               ├──► 臉型 (face)   對齊 brow
            │               ├──► 髮型 (hair)   對齊 brow
            │               └──► 帽子/眼飾/臉飾 對齊 brow
            │
            └──► 寫入全域錨點表 J0["navel"] = body.pos + body.map.navel (肚臍錨點)
                    ├──► 上衣/套服/褲/鞋/披風軀幹 對齊 navel
                    └──► 手臂 (arm) 對齊 navel ──► 產出 J0["hand"] / J0["handMove"]
                            ├──► 手套 (glove)  對齊 hand / navel
                            └──► 武器 (weapon) 對齊 hand（自動跟著手臂揮舞軌跡走！）
```

- **公式**：當某部件 `D1` 尚未定位，且它的 `D1.map` 中存在某個已算出世界座標的錨點名稱 `y0`（例如 `"brow"` 或 `"hand"`）時：
  $$\text{D1.pos} = \text{J0}[y_0] - \text{D1.map}[y_0]$$
  接著再把 `D1.map` 裡新增的其他錨點註冊進 `J0`，最多迭代 10 輪直到所有部件都掛上骨架。
- **Canvas 最終繪製座標**：以 `(192, 192)` 為角色腳底中心，每個 sprite 畫在 `(192 + part.pos.x - part.x, 192 + part.pos.y - part.y)`。因為以 `body` 的真實腳底為 `(0, 0)`，**就算拿巨劍或長槍垂到腳底以下，角色在 `feetCenter` 模式下也永遠精準踩在地板上，絕不浮空**！
- **白邊清除濾鏡**：`immersive.js` 動態注入了一段 SVG `<filter id="battle-edge-clean">`（`feMorphology erode 1.25px` 擷取邊緣並剔除接近純白的半透明雜邊），消除部分 WZ 素材在深色背景下的白邊。

---

### 1.3 183 層 Z-Order 圖層排序與遮擋裁切規則（`islot` / `vslot`）

`assets/appearance/wz283/index.json` 定義了完整的 **183 層 Z-Order**（由最前排 index 0 排到最後排 index 182，繪製時由後往前畫）：

```text
【最前層 Front (0 ~ 25)】
  坐騎前層 (mobEquipFront → tamingMobFront → saddleFront → tamingMobMid)
  → 表情特效 (emotionOverBody) → 武器腕部特效與蓋手武器 (weaponOverGlove / weaponOverHand)
  → 過髮手套與前手掌 (gloveOverHair / handOverHair) → 盾牌前層 (shieldOverHair)

【中前層 Arms & Weapons (26 ~ 65)】
  臂上手甲 → 過臂披風 (capeOverArm) → 衣袖與前手臂 (mailArmOverHair / armOverHair)
  → 臂下武器 (weaponBelowArm) → 過帽眼飾 → 帽子前層 (capOverHair / cap)

【頭臉髮層 Head & Face (66 ~ 105)】
  帽下髮絲 (hairOverHead / hair) → 臉飾/眼飾/耳環 → 臉部表情 (face) → 頭顱與精靈耳 (head)

【軀幹衣褲鞋層 Torso & Legs (106 ~ 145)】
  披風中層 → 領口/套服/上衣 (mailChestOverHighest → mailChest → pants)
  → 鞋子 (shoesTop → shoes) → 身體軀幹與後手 (body / backHand)

【最後背層 Back (146 ~ 182)】
  身後武器與盾牌 (weaponBelowBody / backWeapon / backShield)
  → 背部大披風/翅膀 (backCape / backWing) → 後髮尾 (backHair / backCap)
  → 坐騎後鞍與後軀 (saddleRear → tamingMobRear → backTamingMobRear)
```

**四大特殊遮擋／互斥邏輯（實作紙娃娃必學）**：
1. **戴帽子壓頭髮（`vslot` H1 規則）**：若穿戴了帽子（`islot === "Cp"` 且在該動作有圖），且帽子的 `info.vslot` 包含 `"H1"`（全罩／壓頂帽），則自動剔除頭髮的 `name === "hairOverHead"` 圖層，避免頭髮穿模刺出帽頂；半罩頭飾（不含 `H1`）則保留頂髮。
2. **套服 vs 上下衣互斥**：在 `s1()` / `e2()` 中，穿上 `overall`（套服，`MaPn`）時自動清空 `top` 與 `bottom`；反之穿上 `top` 或 `bottom` 時自動卸下 `overall`（若空缺則補預設內衣 `1040002` / 內褲 `1060002`）。
3. **爬梯／爬繩背面規則（`k0 = /^(ladder|rope)\//.test(pose)`）**：當動作為 `ladder/*` 或 `rope/*`（背對鏡頭）時，強制隱藏 `Face`（臉部表情）與 `101xxxx`（臉飾），避免五官畫在後腦勺上。
4. **全身變身覆蓋（`info.cover`）**：若某件特殊時裝帶有 `info.cover = true`，則只渲染該件物品的圖層，隱藏原本身體。

---

### 1.4 支援的 95 種姿勢、染色編碼與時裝／機器人雙衣櫃

1. **95 組標準動作影格（`poses`）**：
   - 移動／待機：`stand1/0..2`（單手站姿）、`stand2/0..2`（雙手站姿）、`walk1/0..3`、`walk2/0..3`、`jump/0`、`fly/0..1`、`ladder/0..1`、`rope/0..1`、`sit/0`（坐姿／椅子／坐騎）、`alert/0..2`（戰鬥警戒）、`prone/0`、`proneStab/0..1`。
   - 攻擊揮擊（依武器類型映射）：`swingO1..O3`、`swingOF`（單手揮砍）、`swingT1..T3`、`swingTF`（雙手揮砍）、`swingP1..P2`、`swingPF`（長柄揮砍）、`stabO1..O2`、`stabOF`、`stabT1..T2`、`stabTF`（刺擊）、`shoot1..2`、`shootF`（弓弩射擊）、`heal/0..2`。
2. **ID 尾數染色法（零額外貼圖欄位）**：
   - **髮色（8 色）**：編碼在 `hairId % 10`（`0` 黑、`1` 紅、`2` 橘、`3` 黃、`4` 綠、`5` 藍、`6` 紫、`7` 棕），換髮色只是把 `pe("hair", id) + colorIndex`。
   - **瞳色（9 色）**：編碼在臉型百位數 `Math.floor(faceId / 100) % 10`（黑／藍／紅／綠／褐／青／紫／紫紅／白），換瞳色為 `baseFaceId + colorIndex * 100`。
3. **戰鬥裝備 vs 時裝衣櫃完全分離**：
   - `c.equip` 負責戰鬥數值；角色實際顯示的外觀**完全由 `c.cosmetics = { owned, look: {skin, hair, face}, fashion: {hat, overall, top, bottom, cape, gloves, shoes, weapon, eyeAccessory, faceAccessory} }` 決定**。
   - 只有當 `fashion.weapon` 未裝備點武時，才會 fallback 顯示身上戰鬥武器 `c.equip.weapon.tid`！（而且新創某些職業如「蓮／蕾媞／劍豪」直接預設送一整套專屬髮臉＋時裝 `REN_LOOK` / `LETHE_LOOK` / `HAYATO_LOOK`）。
   - **機器人（Android）獨立紙娃娃**：裝備欄的 `android` 擁有獨立的 `alook`（可切換 `wardrobeTarget === "android"` 幫身邊跟隨的機器人換髮型、臉型與全套時裝！）。
   - **特效戒指（`CASH_RINGS`）**：裝備名牌戒指與聊天戒指會改變角色腳下名牌九宮格背景與頭頂說話氣泡框（`assets/ui-v283/cash-ring/index.json`）。

---

## 第二部分：《小蘑菇World》全系統完整盤點（All Game Systems）

### 2.1 雙模式介面與 2D 沉浸式戰鬥引擎（`game.js` + `immersive.js`）

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ 【模式 A：文字儀表板模式 (預設桌面 3 欄視窗)】                          │
│  左欄：角色狀態 / 裝備 / 技能開關 / 追蹤中任務                          │
│  中欄：冒險速率列 → 簡易舞台 / 戰鬥紀錄篩選 → 聊天列                    │
│  右欄：小地圖 + 區域路線圖 (RouteMap) / 快速背包                        │
├─────────────────────────────────────────────────────────────────────────┤
│ 【模式 B：沉浸式 2D 橫向捲軸模式 (enterImmersive -> immersive.js)】     │
│  • 載入真實 WZ 地圖 JSON (100010001.json)：多層視差背景 + 打包地形圖集  │
│  • 伺服器/前端共用 walkLayout 平台圖 (floors 平台線段 + edges 跳躍/梯繩)│
│  • 同地圖可見其他線上玩家與隊友即時走位打怪 (`renderParty` / `crowd`)   │
│  • 城鎮內顯示方向鍵與跳躍鍵 (`#townPad`) 供玩家自由走跳互動！           │
└─────────────────────────────────────────────────────────────────────────┘
```

- **戰鬥表現細節（`immersive.js` 值得借鏡的 3 個做法）**：
  1. **首字放大＋緊密重疊的圖片傷害字（`damage.json`）**：分 `NoRed`（普攻）、`NoCri`（暴擊）、`NoViolet`（玩家受傷）、`NoGreen`（回血）。**第一個數字永遠用大一號的 `NoCri1`/`NoRed1`，後面數字用 `NoCri0`/`NoRed0`**，且每個數字往左重疊 `6px`（暴擊 `7px`），視覺凝聚力極強！
  2. **技能動作位移＋連段特效變體（`MSBATTLESKILLS`）**：每招技能不僅定義多層前景／背景特效軌（`tracks`）與多段命中時間點（`strikeOffsets`），還能驅動角色在出招期間逐幀位移（如迴旋斬讓角色騰空 `dy: -121` 再落地）並支援 `castVariants`（同一招連放時交替播第 1／2／3 式不同角度刀光！）。
  3. **多人在場效能保護**：提供組隊特效三段開關（`on` / `lite` / `off`），同圖超過 8 人或重疊在 90×72 px 內自動隱藏他人名牌防雜亂。

### 2.2 職業與技能系統（10 大職業系、Lv.300、自由轉職）

- **10 大起始職業支線（Lv.10 一轉 → Lv.30 二轉 → Lv.60 三轉 → Lv.100 四轉 → Lv.200 五轉 V5）**：
  1. **冒險家五系**：
     - 劍士 → 狂戰士／十字軍／英雄、見習騎士／騎士／聖騎士、槍騎兵／龍騎士／黑騎士
     - 法師 → 火毒大魔導士、冰雷大魔導士、僧侶／祭司／主教
     - 弓箭手 → 獵人／遊俠／箭神、弩弓手／狙擊手／神射手
     - 盜賊 → 刺客／暗殺者／夜使者、俠客／神偷／暗影神偷
     - 海盜 → 打手／格鬥家／拳霸、槍手／神槍手／槍神
  2. **五大特色專屬職業**（各有專屬能量與子系統！）：
     - **阿戴爾（Adele）**：調節器，乙太能量（`etherMax: 300/400`）自動御劍飛行追蹤斬擊＋乙太結晶。
     - **蓮（Ren）**：長劍高機動劍客（本次測試角色職業）。
     - **劍豪（Hayato）**：太刀連斬，拔刀出鞘後進入「月魄」增傷狀態。
     - **陰陽師（Onmyoji / Kanna）**：扇子法系，鬼神召喚（`KANNA_SHIKI`）與結界靈脈（`kzones`）。
     - **蕾媞（Lethe）**：秘卷魔族召喚師——本體幾乎不普攻，召喚 3 隻瓦爾加爾自動索敵，玩家施放命令技指揮集火（排行榜前兩名 Lv.247、Lv.240 都是四轉蕾媞 `lethe4`！）。
- **技能排程（`skillOrder` & `buffOrder` & `bossSet`）**：
  - 玩家可排定自動攻擊技能優先順序（`skillOrder`）、最少目標數門檻（`skillMin`，例如群攻技設定 ≥3 隻怪才放），甚至可針對打王額外存一套 **BOSS 專用技能順序（`bossSet`）**！
  - 注意：`mpGone: 1` —— 現代化改版已**簡化移除藍水焦慮**（只保留紅水 `HP_POTS` 與持續回血料理 `HOT_POTS`），讓技能循環專注於冷卻與戰術排序。
- **自由轉職（`JOB_CHANGE`）**：花費 `5,000 萬金幣`（冷卻 7 天）可隨時跨系轉職，自動退還重配 AP/SP、卸下不相容裝備，信箱開局還直接送「全職業新手武器包」。
- **Lv.200 後期成長**：
  - **五轉技能（`V5`）**：上限 25 級。
  - **極限屬性（`HYPER`）**：Lv.200 解鎖，提供 3 組預設頁（Presets），可點爆傷、BOSS 傷、一般怪傷、無視防禦、神秘之力等 14 項屬性。
  - **神秘符文（`ARC`）**：失憶河谷、繽果島、夢遊城等 6 區符文，最高 Lv.20，提供大量主屬與 Arc 壓制力。

### 2.3 裝備、六階稀有度、五大強化軸與熔煉系統

1. **27 個裝備欄位（`SLOTS`）**：
   - 防具與武器（8）：武器、盾牌／副手、帽子、衣服、褲子、鞋子、手套、披風
   - 飾品（12）：戒指 ×4、項鍊 ×2、耳環、護肩、臉飾、眼飾、腰帶、口袋
   - 特殊部位（7）：胸章（Badge）、徽章（Emblem，達指定等級信箱自動寄送）、機器人（Android）＋機器人心臟（Heart）、圖騰 ×3（Totem，如「輪迴碑石」附帶提升怪物重生密度的輪迴技能！）
2. **六階稀有度與潛能（`RARITY` + `RECOVERY_CUBE`）**：
   - `一般（白，無潛能，倍率 1.0x）` → `特殊（綠/藍，1~3 條，基礎 ×1.2）` → `稀有（紫，×1.4）` → `罕見（金，×1.8）` → `傳說（青綠，固定 3 條，×2.5）` → `神話（紅，固定 3 條，×3.0，potMul 1.2）`！
   - 方塊洗潛能分三種：一般方塊（`cube`）、單排鎖定方塊（`cube_one`）、六選二星選方塊（`cube_select`，洗出 6 條任選 2 條保底）。
3. **五大裝備養成維度**：
   - **卷軸／咒文痕跡（`SCROLLS` & `SPELL_TRACE`）**：除傳統 100%/60%/10% 卷、混沌卷、白醫卷、黃金鐵鎚外，打怪常駐掉「卷軸的碎片（`spell_trace`）」，可直接選 100%／70%／30%／15% 衝裝。
   - **星力強化（`REFINE`）**：依裝備等級上限 5～25 星，16 星以上大幅加物魔攻（`wAtt16` / `aAtt16`）。
   - **額外屬性／星火（`EXTRA_STAT`）**：花 1,000 萬金幣洗額外綠字詞條（1~4 條權重 40/40/15/5）。
   - **27 套裝備套裝效果（`GEAR_SETS` & `SET_EFFECTS`）**：從中期《傳奇楓葉》《皇家凡雷恩》到後期《暗淵（深淵 4 件）》《曜金女王（女皇 7 件）》《白曜羽（頂培）》《虛空御界（神秘冥界）》《永恆》《光輝 Boss》，2～7 件逐階解鎖主屬、BOSS 傷與爆傷。
4. **背包減負神設計 —— 熔煉系統（`SMELT` / `Alchemy`）**：
   - 取代枯燥的「回城賣垃圾裝」：多餘裝備與雜物可丟進熔煉爐（或開 `lootSmeltR0` 自動熔煉白裝），每分鐘自動轉化為**金幣、藥水、卷軸與方塊**！徹底解決掛機爆倉問題。

### 2.4 世界推進、任務鏈、多元副本與 BOSS 體系（明確目標感來源！）

這正是你想在 `parallax-camp` 做出的**「下一張地圖、下一隻王、下一套裝」**的完整範本：

```text
39 個地區 (REGIONS) × 39 章主線 (CHAPTERS) + 312 個支線任務 (SIDE_QUESTS)
   │
   ├─► 每個地區結構：[城鎮 pass] → [外圍狩獵場 field ×4~6] → [深處 deep] → [區域頭目圖 r*_boss]
   │   （擊敗本區 Boss 如 Lv.10 紅殼蝸大王，推進 `unlocked` 與 `map_prog` 解鎖下一章地區！）
   │
   ├─► 野外突發高潮：凶厲首領 (FIERCE) ── 累積擊殺數觸發「凶厲的」菁英王與凶厲戰利箱
   │   燃燒場地 (BURNING 1~10 階，最高 +100% 經驗) 鼓勵去冷門地圖打怪
   │
   └─► 七大副本與終局挑戰玩法 (Play / Boss Contents)：
       1. 【BOSS 挑戰 (CHALLENGE)】：31 隻經典楓之谷 Boss（炎魔→混沌四王→史烏/戴米安→老黑→賽蓮→卡洛斯→林波→尤比太）
          • 保底代幣機制 (BOSS_PTS)：打贏拿頭目點數，沒掉裝也能直接保底兌換《暗淵》《白曜羽》《神秘》套裝與Boss時裝！
       2. 【千層回廊 (TOWER, Lv.50+)】：爬塔 + Roguelike 三選一卡牌（炙刃+8%攻、漫溢範圍+1、纏身之咒怪血+30%代幣×2）
       3. 【鏡世界 (MIRROR, Lv.30+)】：挑戰自己的鏡像分身（分身會隔 500ms 回音模仿你的技能 `echoSkill`！）
       4. 【群王試煉 (BOSS_TRIAL, Lv.30+)】：每週輪替詞綴（狂潮／苦行／專注只能用前2招／怒火／恩典）連戰 5 王
       5. 【狩獵樂園 (MONSTER_PARK, Lv.105+)】：每日衝等 6 關連續清怪副本
       6. 【方塊副本 (CUBE_DUNGEON, Lv.100+)】：限時刷幻方魔偶大量產出洗潛能方塊
       7. 【公會 BOSS (永夜守望者) ＆ 定時黃金狂潮 (GOLD_RUSH 12:30 / 21:30)】
```

### 2.5 寵物、怪怪卡（Familiar）、休閒釣魚、外觀經濟與離線機制

1. **寵物系統（`PET`）**：
   - 分 `W → D → S → P` 四階（栗子貓、慢慢蝸、楓尾狐、小雪狐等 21 種），最多**同時裝備 3 隻**！
   - 提供固定攻擊力＋金幣／經驗 %，高階自帶 1～4 條潛能；重複寵物可機率合成升階（`merge`），並有專屬每日副本「萌寵試煉場」刷寵物碎片。
2. **怪怪系統／怪物萌獸（`FAMILIAR`）**：
   - 打怪 `0.1%` 機率掉落該怪物的怪怪卡，分五階（普通／特殊／稀有／罕見／傳說），可**召喚 1 隻跟在身邊每 2.5 秒協同攻擊**（`immersive.js` 裡有完整跟隨與攻擊動畫 `famAtk`！），吃重複卡可升等與升階。
3. **坐騎現況（重要發現！）**：
   - 雖然 `wz283/index.json` 的 183 層圖層表保留了楓之谷原版 `tamingMobFront / Mid / Rear` 與 `saddle` 圖層名稱，但檢索整份 `game.js` 與 `immersive.js` 後確認：**《小蘑菇World》目前「尚未實作坐騎系統」**（沒有坐騎欄位、沒有坐騎移速與騎乘資料表）！這代表我們在 `parallax-camp` 實作**可高速跑圖／滑翔／跳馬震地開戰的坐騎系統**，會是非常亮眼的獨特優勢！
4. **休閒與商業化／回流循環**：
   - **休閒釣魚場（`FISHING` / `r1_fish`）**：買初／中／高階釣竿與釣魚套裝掛機釣魚，換 M 卷軸、方塊、白醫卷。
   - **金幣時裝商城 & 美容院 & 輪迴賓果（`BINGO`）**：超過 **5,072 件時裝**與 **708 種髮臉**直接用遊戲金幣（100 萬～1,000 萬）購買或抽獎！賓果 25 宮格保底 30 抽拿大獎「輪迴碑石」。
   - **通行證（`PASS`）、每日簽到、成就稱號（72 項成就給永久屬性被動 `TITLE_BONUS`）、交易所（`MARKET`）**。
   - **離線收益（`OFFLINE_REWARD`）**：上限 8 小時（`28,800,000 ms`），效率為在線的 `30%`（因為它是伺服器即時 WebSocket 遊戲，刻意壓低離線倍率鼓勵掛著網頁；單機／雙軌制的 `parallax-camp` 則可維持 100% 閉式結算優勢）。

---

## 第三部分：原廠 WZ 其他核心子系統交叉查證（HAR 實證補充）

除 `Character.wz` 紙娃娃與 `zmap/smap` 之外，進一步檢索 `immersive.js` 與 `game.js` 實證確認了另外 **6 個原廠 WZ 資料驅動子系統**：

```text
┌─────────────────── 原廠 WZ 6 大周邊子系統（HAR 實證） ──────────────────┐
│ 1. Character/Afterimage/*.img : 武器貼圖與揮砍刀光解耦，依武器類別共用  │
│ 2. Skill.wz (MSBATTLESKILLS)  : 姿勢覆寫+(dx,dy)微位移+前後特效+多段時序│
│ 3. Map.wz (Foothold & back[]) : 單向平台折線圖(1D尋路) + rx/ry 視差參數 │
│ 4. BasicEff.img (damage.json) : 首字放大雙圖集 + 負字距重疊(-6~-7px)    │
│ 5. Mob.wz & MSBOSSTRAPS       : origin/head 雙錨點 + lead 預警地板陷阱  │
│ 6. TamingMob.wz               : 強制 sit/0 + 坐騎前後層三明治包夾角色   │
└─────────────────────────────────────────────────────────────────────────┘
```

1. **`Character/Afterimage/*.img`（武器本體與揮砍殘影解耦）**：
   - `MSBATTLEBASIC` 中，普攻刀光並非畫在每把武器貼圖上，而是依 **`(weaponType 30..49, actionName, frameIdx)`** 查詢共用殘影表（如單手劍共用 `Afterimage/swordOS.img/0/swingO1/2` 弧光與 `hit.img/sword1` 火花，附帶 `origin` 與 `alphaFrames` 淡出）。新增上百把武器無須重畫任何一張揮砍特效。
2. **`Skill.wz`（多軌特效時間軸 ＋ 姿勢驅動微位移）**：
   - `MSBATTLESKILLS` 將單一技能拆為：`action/poses`（覆寫角色動作並施加每幀 `(dx, dy)` 視覺偏移，如 `savageBlow` 浮空 `dy = -121`、`slashBlast` 踏步 `dx = -38`）、`effect`（前景施法特效）、`effect0`（背景施法特效）、`ball`（投射物）、`hit/0..N`（怪物受擊火花）、`affected`（怪物異常狀態疊圖）、`strikeOffsets`（多段傷害跳字時間差）與 `finalAttacks`（武器類別白名單）。
3. **`Map.wz`（Foothold 平台折線圖 ＋ `back[]` 視差背景）**：
   - 地形由有向折線段 `(x1, y1) → (x2, y2)` 串成平面圖（Foothold Graph），`game.js` 直接將其轉為 `walkLayout`（平台節點＋左右跳／下跳／爬梯有向邊），使跨平台 AI 尋路降維成極輕量的 1D 圖搜尋；背景層 `backs[]` 則以 `rx, ry` 滾動係數、`cx, cy` 平鋪間距、`type`（含自動飄雲）與 `front: 0|1` 前景遮罩驅動。
4. **`Effect.wz/BasicEff.img`（`damage.json` 傷害跳字排版）**：
   - 共 72 張圖集：首字固定使用放大約 20% 的獨立圖集（`NoRed1` / `NoCri1`），後續位數使用標準圖集（`NoRed0` / `NoCri0`），位數間採負字距往左重疊 `6px`（暴擊 `7px`，左字壓右字），暴擊左上角疊加星芒底圖。
5. **`Mob.wz` 雙錨點與首領預警（`MSDUNGEONMOBATTACKS` & `MSBOSSTRAPS`）**：
   - 每隻怪物影格除腳底 `origin (0,0)` 與 `lt/rb` 受擊盒外，皆定義 `head` 錨點（讓血條、名牌、異常圖示精準貼合不同體型怪物的頭頂並隨動作起伏）；首領攻擊明確區分預警前搖 `lead`（如地板陷阱 `lead: 1950ms` 預警動畫後才結算傷害）。
6. **`TamingMob.wz`（坐騎三明治夾層）**：
   - 圖層表將坐騎拆為 `tamingMobRear / saddleRear`（位於角色身體後方）與 `tamingMobMid / saddleFront / tamingMobFront`（位於角色雙腿與軀幹前方），騎乘時強制角色切為 `sit/0` 並對齊 `navel` 錨點，無須為每套服裝重畫騎乘姿勢。

---

## 第四部分：Godot 4.7 現代化取捨矩陣（不照抄舊包袱，取其精華重構）

原廠 WZ 誕生於 2003 年低解析點陣圖與自製 2D 引擎時代；《小蘑菇World》則是受限於 HTML DOM/Canvas 與 WebSocket 伺服器權威架構。在 **Godot 4.7 ＋ 全面非像素 HD 2D（`1440×810 Linear`）** 的 `parallax-camp` 中，我們採取**「保留資料解耦與視覺規則精華，淘汰點陣逐幀烘焙與自幹物理包袱」**的現代化策略：

| 子系統 | 保留的原廠／小蘑菇精華（Why It Works） | 絕不照抄的舊時代包袱（Legacy Anti-Patterns） | `parallax-camp` 的 Godot 4.7 現代化優化方案 |
|---|---|---|---|
| **1. 紙娃娃骨架與換裝** | • `feetCenter (0,0)` 腳底接地原點<br>• `vslot` 宣告式遮罩（全罩帽壓頂髮 `HIDE_TOP_HAIR`、套服蓋上下衣、背向藏臉）<br>• 戰鬥裝 `equip` 與時裝 `cosmetics` 完全分離 | ✘ **不照抄「每件裝備手繪 95 幀獨立貼圖＋純平移拼圖」**（像素時代不能旋轉圖片的無奈，會導致 HD 美術產能爆炸且無 144FPS 補間）<br>✘ **不照抄 183 層扁平字串與尾數複製染色 ID** | ✔ **`Skeleton2D + Bone2D` 混合關節／雙骨網格骨架**：頭、帽、武器掛剛體 Socket（**每件僅需 1~2 張高清原圖**），衣褲拆 4~6 塊關節部件由骨骼旋轉／變形驅動流暢 60/144FPS 動作；後髮與披風加輕量彈簧骨慣性飄動。<br>✔ **濃縮為 16 個語意 Z-Slot ＋ 動作幀動態 Z 翻轉軌**。<br>✔ 髮色／瞳色／裝備染色改用 **Shader HSV / Palette Ramp**。 |
| **2. 武器殘影與刀光** | • 武器本體貼圖與揮砍刀光解耦，依「武器類別」共用揮擊軌跡（加 100 把劍零額外特效繪製成本） | ✘ **不照抄靜態 3 幀白色點陣殘影圖** | ✔ **`WeaponStyleResource` + `godot-vfx` GPU Shader 動態刀光弧／`Line2D` 殘影帶**：依武器稀有度或屬性詞綴自動染上火焰／冰霜／雷電／暗影流光，並在 Hitstop 停頓幀維持高光張力。 |
| **3. 技能時間軸與排程** | • 角色動作 ＋ `(dx, dy)` 踏步／騰空微位移 ＋ 前後景特效夾層 ＋ 多段 `strikeOffsets` ＋ `castVariants` 連放角度變化<br>• 自訂自動施放佇列（`skillOrder`） | ✘ **不照抄「野外鎖死純自動、不能手操走跳取消」**（小蘑菇僅城鎮能動）<br>✘ **不廢除 MP**（依專案決策保留 MP／藍水續航管理） | ✔ **可編輯技能 `.tscn`（`AnimationPlayer` 多軌時間軸）＋ `SkillResource`**：原生支援**普攻後搖取消視窗（Cancel Window）、空中跳砍滯空（Air Stall）**，手動連段與自動掛機排程共用同一套技能鏈；且由 `SkillResource` 自動匯出週期／倍率／耗魔供 `idle_sim.gd` 閉式 `O(1)` 離線結算共用單一真相。 |
| **4. 平台地形與掛機尋路** | • **1D 平台拓樸圖（`PlatformGraph`：平台節點＋跳躍／下穿有向邊）**，讓自動找怪與撿寶尋路快且不卡牆 | ✘ **不照抄 WZ 自幹折線碰撞迴圈**，也不必手動雙重維護碰撞與尋路 JSON | ✔ **物理交給 Godot 原生 `CharacterBody2D` + `StaticBody2D (one_way_collision)`**（在 2D 編輯器直接拖曳平台與彈跳菇）；**地圖 `_ready()` 自動掃描場景碰撞體烘焙出 `PlatformGraph`** 給掛機 AI 與跟隨寵物使用。 |
| **5. 浮誇傷害跳字** | • **首字放大（1.3x）＋ 負字距緊密疊壓（左字壓右字）＋ 暴擊星芒底圖 ＋ 多段斜向瀑布時間差** | ✘ **不照抄每跳一個數字就塞一串 DOM `<img>` 或多個 `Label/HBox` UI 節點**（群攻多段連擊會造成 UI Layout 抖動） | ✔ **物件池化（Object Pool）單節點 `CanvasItem._draw()` 圖集批次渲染器**：一組多段傷害僅佔 1 個池化節點，一次 `_draw()` 畫出星芒、首字大圖與負字距後續數字，疊加 GPU 彈跳曲線、連段字級遞增與後期 `K/M` 單位換算。 |
| **6. 怪物錨點與碎片寵物** | • `FeetOrigin (0,0)` ＋ `HeadAnchor`（血條／狀態精準貼頭頂）＋ 首領 `TelegraphLead` 預警紅圈 | ✘ **不把怪物與召喚夥伴拆成兩套重複的美術與動畫管線** | ✔ **統一 `CreatureRig`（`MonsterSpeciesResource`）**：敵人模式掛載受擊盒與 AI；玩家**打怪集滿「怪物碎片」解鎖召喚為寵物**時，直接複用同一套 `CreatureRig` 切為跟隨夥伴模式（縮小比例、關受擊盒、自動幫忙撿地上寶物＋施放種族協同技）。 |
| **7. 坐騎系統** | • `MountBack → 角色 sit 鎖定鞍點 → MountFront` 三明治夾層（百套時裝零重畫直接騎乘） | ✘ 小蘑菇World 僅留空圖層卻未實作坐騎功能 | ✔ **主動式高機動戰鬥坐騎**：高速跑圖、二段跳按住滑翔、擴大撿寶磁吸範圍、騎乘按攻擊直接觸發**「跳馬震地劈擊（Dismount Slam）」**切入連段，並作為首領稀有掉落收集大獎。 |
