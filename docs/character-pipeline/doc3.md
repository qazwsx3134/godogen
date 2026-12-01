美術風格解耦的模組化角色素材生產系統（Modular Character Asset Pipeline）。

Pixel Art、楓之谷風格、日系 RPG、復古預渲染，都可以是這套系統的不同輸出形式。

因此我會修正前面 Art-first 的開發策略，改成 Pipeline-first + Art Style Prototypes。

先建立共用基礎架構，再透過獨立 Prototype 探索不同的美術風格，避免美術決策阻塞核心系統開發。
1. 重新定義專案目標
暫時將專案命名為 Sprite Factory。

核心目標：
- 支援 AI Agent 操作 Blender 建模及匯入現有模型。
- 支援模組化人物部位與裝備。
- 支援共用骨架及動畫庫。
- 支援自動化多方向渲染。
- 支援人物與裝備分層輸出。
- 支援不同解析度與美術渲染風格。
- 支援 Godot 紙娃娃系統。
- 未來能跨遊戲專案重複使用。
Pixel Art 不再是核心需求，而是一種可選的 Render Profile。
2. 楓之谷風格作為初期參考

![alt text](ma1.jpeg)

人物比例
大頭、短身體、強調髮型與服裝辨識度。
![alt text](ma2.jpeg)

紙娃娃系統
髮型、臉部、帽子、衣服及武器自由搭配。

![alt text](ma3.jpeg)
共用動作
不同裝備沿用相同類型的人物動作。

![alt text](ma4.jpeg)

3D 製作參考
透過 Q 版模型與卡通渲染接近 2D 插畫效果。

楓之谷值得參考的地方不只是美術，而是它的角色客製化概念：
特性	對你的專案的價值
Q 版人物比例	降低初期建模複雜度
髮型獨立	支援角色客製化
表情獨立	不必重新製作整個人物
裝備獨立	降低新增裝備的成本
武器類型動畫	大量武器共用動作
誇張的裝備輪廓	提高裝備辨識度
2D 圖層合成	適合 Godot 手機遊戲

不過楓之谷是橫向捲軸遊戲，而你的目標是 8 向 Top-down，因此應該參考它的角色比例與模組化設計，而不是直接照搬攝影機和圖層系統。

3. 將系統拆成三個獨立層級
Layer 1 — Character Core
跨美術風格共用Model


Skeleton


Animation


Equipment


Sockets


Metadata





Layer 2 — Render Pipeline
攝影機、燈光、材質、解析度、遮擋、AtlasRender Engine

Render Profiles




Layer 3 — Art Style Prototypes


Chibi Cartoon



Pixel Art


Retro Render



Anime Toon



Godot Paper Doll Runtime
共用素材介面及動畫控制器

這樣做的好處是，美術 Prototype 失敗時，可以直接捨棄該 Prototype，而不需要重寫整套素材生產系統。

但要注意，人物比例與模型拓撲並不完全屬於渲染風格。從三頭身改成七頭身，仍可能需要重新建模、調整骨架及重定向動畫。因此核心系統應支援不同的 Rig Profile，而不是強迫所有角色共用同一副骨架。
4. 哪些東西需要先確定？
不確定美術風格，不代表所有規格都不確定。

應該優先確定的是系統契約（Interface Contract），而非美術參數。
項目	是否先確定
模型匯入介面	確定
座標系統與原點	確定
裝備 Slot 規範	確定
骨架掛載機制	確定
動畫命名規範	確定
Sprite 輸出格式	確定
Metadata Schema	確定
Godot 素材載入介面	確定
人物頭身比例	暫定
攝影機俯角	可配置
渲染解析度	可配置
Shader	可配置
描邊方式	可配置
色彩風格	不確定
像素化	選用

這和前端開發中的 Headless Component 概念很接近：先完成行為、狀態及介面，再套用不同的 Design System。
5. 第一個 Prototype：Neutral Base
我會先建立一個不追求最終美術品質的基礎人物。
基礎人物

![alt text](ma5.webp)

基礎骨架
![alt text](ma6.jpeg)
測試裝備

第一個 Prototype 甚至可以使用灰模（Greybox Model）。
初始規格
項目	暫定設定
人物	Kenney 現有模型
頭身	2.5–3.5 頭身
材質	基礎純色
骨架	優先沿用模型既有骨架
攝影機	Orthographic
俯角	45°
方向	8
Sprite Cell	256 × 256
像素化	關閉
背景	透明
動畫	Idle、Walk、Attack

我會先使用 256 × 256，而不是前面提到的 96 × 96。因為目前尚未確定美術風格，較高解析度比較容易觀察穿模、遮擋、材質及裝備位置問題。

正式遊戲的解析度之後再降低。
6. Render Profile 設計
將所有與美術有關的渲染參數抽離。
profiles/
├── neutral/
│   └── render.yaml
├── chibi-cartoon/
│   └── render.yaml
├── pixel-art/
│   └── render.yaml
├── anime-toon/
│   └── render.yaml
└── retro-3d/
    └── render.yaml


例如：
id: neutral_v1

camera:
  type: orthographic
  pitch: 45
  directions: 8

render:
  resolution: [256, 256]
  transparent: true
  anti_aliasing: true

material:
  profile: neutral

post_processing:
  pixelate: false
  outline: false
  color_quantization: false

export:
  format: png
  separate_equipment: true
  metadata: true


未來要測試楓之谷風格，只需要新增一份 Profile，並視需要建立對應的角色模型及材質。

Render Profile 切換概念

Neutral
![alt text](ma7.jpeg)
Resolution256 × 256

ShaderFlat

Anti-aliasingOn

PixelationOff

OutlineOff

Directions8

NeutralChibi CartoonPixel ArtRetro 3D
![alt text](ma8.jpeg)

Resolution96 × 96

ShaderToon

Anti-aliasingOff

PixelationOn

OutlineOn

Directions8

7. 如何進一步加快開發速度？
我會採用 Vertical Slice（垂直切片）開發，而不是先完成每一個大型子系統。
第一階段只完成一條流程

匯入 Kenney 人物




沿用現有骨架及 Walk 動畫




將一把劍掛載到手部




Python 自動渲染 8 向




分離 Body 與 Weapon Sprite




自動生成 Atlas + JSON




Godot 載入角色




遊戲中替換武器


只要完成這條流程，就已經驗證了最核心的架構。
暫時不做的功能
功能	原因
AI 從零生成完整人物	現有模型即可驗證
自動拆分任意人物模型	初期成本過高
自動 Rigging	優先沿用現有骨架
自動 Weight Painting	先使用剛性裝備
完整裝備系統	先做武器和帽子
多 Agent 協作	單 Agent 足夠
Pixel Art Shader	美術尚未定案
完整 GUI	CLI 足夠
複雜深度合成	先驗證基礎遮擋需求
多種體型	先支援一種 Rig

甚至第一版不用拆開頭部、軀幹、四肢。保留完整 Body Mesh，先完成武器及帽子的掛載與替換即可。
8. Repository 架構調整
sprite-factory/
├── AGENTS.md
├── core/
│   ├── character/
│   ├── rig/
│   ├── equipment/
│   ├── animation/
│   └── schema/
│
├── blender/
│   ├── templates/
│   └── scripts/
│
├── pipeline/
│   ├── render.py
│   ├── export.py
│   ├── atlas.py
│   └── validate.py
│
├── profiles/
│   └── neutral/
│
├── prototypes/
│   ├── 001-neutral-base/
│   ├── 002-modular-equipment/
│   ├── 003-chibi-cartoon/
│   ├── 004-pixel-art/
│   └── 005-anime-toon/
│
├── skills/
│   ├── import-asset/
│   ├── attach-equipment/
│   ├── render-sprites/
│   └── validate-assets/
│
├── godot/
│   ├── addons/
│   │   └── paper_doll/
│   └── demo/
│
└── assets/
    ├── source/
    └── generated/


其中：
- core/ 是穩定的共用架構。
- pipeline/ 負責自動化生產。
- profiles/ 負責渲染設定。
- prototypes/ 負責實驗性功能及美術探索。
- skills/ 提供 AI Agent 操作規範。
- godot/ 負責遊戲端的素材使用。
不建議每個 Prototype 都複製一份完整專案，否則之後修正渲染器或 Metadata Schema 時，需要同步修改所有 Prototype。
9. 新版開發 Roadmap
Sprite Factory 開發清單

0 / 34


Phase 0 — Environment
[ ] 安裝 Blender
[ ] 安裝 Blender MCP
[ ] 設定 AI Coding Agent
[ ] 下載 Kenney 測試人物
[ ] 確認 Python bpy 可以執行


Phase 1 — Core Pipeline
[ ] 匯入人物及原有動畫
[ ] 建立固定攝影機
[ ] 單張透明 PNG 渲染
[ ] 8 向批次渲染
[ ] 動畫影格自動採樣
[ ] Sprite Atlas 生成
[ ] Metadata 輸出


Phase 2 — Modular Character
[ ] 建立武器 Socket
[ ] 建立頭部 Socket
[ ] 替換兩把武器
[ ] 替換兩頂帽子
[ ] 分層渲染
[ ] 驗證基本遮擋關係


Phase 3 — Godot Runtime
[ ] 建立 8 向人物控制器
[ ] 集中式動畫控制
[ ] Sprite 圖層同步
[ ] 執行時替換裝備
[ ] 驗證攻擊動畫及武器位置


Phase 4 — AI Automation
[ ] 建立專案 AGENTS.md
[ ] 封裝模型匯入 Skill
[ ] 封裝裝備掛載 Skill
[ ] 封裝渲染 Skill
[ ] 封裝素材驗證 Skill
[ ] 完成端到端素材生產


Phase 5 — Art Prototypes
[ ] Chibi Cartoon Prototype
[ ] 楓之谷式角色客製化 Prototype
[ ] Pixel Art Prototype
[ ] Anime Toon Prototype
[ ] 比較美術及製作成本

複製開發清單
10. 最終想達成的 AI 開發體驗
未來你應該可以直接向 Agent 下達不同層級的需求。

建立素材：
使用現有基礎人物，製作一套日本武士裝備，包含頭盔、胸甲、鞋子與武士刀。

建立美術 Prototype：
在 prototypes 下建立新的 Maple-style Prototype，使用三頭身人物、柔和卡通光影、清晰描邊，保留原本的素材輸出介面，不修改 Core Pipeline。

建立動畫：
為 humanoid_v1 新增雙手持刀攻擊動畫，輸出所有相容裝備的 8 向 Sprite。

切換渲染風格：
使用 pixel-art Profile 重新輸出目前所有相容的人物與裝備，不修改原始 3D 模型。

這些需求的底層都可以使用同一套工具鏈。

建議目前先定案的 MVP
項目	決策
專案定位	通用 3D-to-2D 素材生產工具
最終美術風格	暫不定案
初期人物	Kenney
初期渲染風格	Neutral
第一個美術實驗	楓之谷式 Chibi Cartoon
Pixel Art	獨立 Prototype
遊戲引擎	Godot 2D
AI 架構	Single Agent + Skills + MCP
自動化核心	Python + Blender bpy
紙娃娃系統	共用骨架、裝備 Slot、分層 Sprite
開發策略	Vertical Slice
美術架構	Render Profiles + Art Prototypes

這個階段不需要追求漂亮的人物，也不需要先研究大量美術風格。第一個里程碑就是讓一個現成的 3D 人物，帶著可替換的武器，自動變成 Godot 裡可以操作的 8 向 2D 角色。

如果先一步一步來 先做楓之谷的2D橫向 這樣就兩個方向就好 會不會簡單許多 然後能快一點應用
會，而且我建議直接將楓之谷式 2D 橫向紙娃娃系統作為 Sprite Factory 的第一個 MVP。

這比直接開發 8 向 Top-down 系統更容易驗證核心架構，也能更快產出可以實際應用於 Godot 遊戲的素材。

甚至不一定需要渲染兩個方向。對稱角色可以只渲染朝右的動畫，再由 Godot 水平翻轉。

1. 開發複雜度比較
項目

2D 橫向

8 向 Top-down

渲染方向

1–2

8

攝影機

固定側面

環繞角色

動畫製作

相對簡單

需要檢查多角度

裝備遮擋

相對容易

較複雜

Sprite 圖層排序

相對固定

隨方向及影格改變

美術品質檢查

容易

較耗時

人物辨識度

高

受俯角影響

素材後製成本

低

高

AI 自動化難度

低至中

中至高

Godot 整合

簡單

中等

Phase 1：2D Side View
先驗證角色、動畫及紙娃娃系統。

Phase 2：8-direction Top-down
沿用模型、骨架與素材管線。

在相同動畫影格與解析度的前提下，單方向渲染的 Sprite 數量只有 8 向的八分之一。不代表整體開發工期也會縮短八倍，但能明顯降低渲染、檢查及後製成本。

2. 只需要一個方向嗎？

同一組人物與裝備素材水平翻轉的概念示意。
Godot 端甚至只需要：
if direction.x != 0:
    $Visual.scale.x = -1.0 if direction.x < 0 else 1.0


將整個 Visual 容器翻轉，人物、頭髮、服裝、武器及視覺掛載點就能同步翻轉。

但非對稱裝備、單邊肩甲、文字圖案、特殊髮型，以及必須維持固定持武器手的角色，日後仍需要支援獨立的左右方向素材。

初期可以接受這個限制。

3. 重新規劃 Prototype 開發順序
我會將整個專案拆成六個可以獨立驗收的 Prototype。每一個都建立在前一個已完成的成果上。

Prototype 001Base Character

匯入現有人物、沿用骨架、固定側面攝影機、輸出透明 PNG。

驗收：3D 人物成功轉成 2D Sprite。

Prototype 002Animation Pipeline

自動輸出 Idle、Walk、Jump、Attack 動畫及 Sprite Sheet。

驗收：Godot 中可以控制角色移動及攻擊。

Prototype 003Paper Doll System

加入頭髮、帽子、衣服、鞋子、武器分層及裝備替換。

驗收：遊戲中即時更換裝備。

Prototype 004AI Asset Factory

Agent 透過 Skills、MCP 匯入或生成新裝備，並自動輸出動畫素材。

驗收：新增裝備不需要手動逐張製作 Sprite。

Prototype 005Art Style Lab

獨立研究楓之谷式卡通渲染、日系動漫、Pixel Art 等風格。

驗收：不修改核心系統即可切換相容的美術設定。

Prototype 0068-direction Extension

擴充攝影機、方向控制、裝備遮擋及多方向動畫輸出。

驗收：同一素材生產管線可支援橫向與俯視遊戲。

4. 第一版紙娃娃系統設計
初期可以參考楓之谷的角色客製化概念，但不用複製它完整的素材結構。
Paper Doll Prototype

角色合成示意
髮色
棕髮

銀髮

黑髮

[ ] 裝備頭盔
服裝藍色盔甲
武器單手劍
鞋子皮靴

圖層規範
初期可以先設計以下 Slot，但不必一次全部實作。
Layer	部位	優先級
00	地面陰影	P1
01	背部裝備	P2
02	後側頭髮	P2
03	後側手臂	P1
04	身體	P0
05	褲子	P1
06	鞋子	P1
07	上衣	P1
08	頭部	P0
09	臉部表情	P2
10	前側頭髮	P1
11	帽子	P0
12	武器	P0
13	前側手臂／手掌	P1
14	特效	P2

這只是預設圖層順序。橫向遊戲在揮劍、轉身等動作中，仍可能需要逐影格調整遮擋關係。

5. Blender 端可以簡化成什麼程度？










現成人物










現有骨架










測試裝備


固定正交攝影機
只渲染單一側面，保留透明背景。



輸出動畫 Sprite Sheet
第一版 Blender 不需要自動拆分所有身體部位，也不需要自己製作骨架。

只要完成現有模型匯入、現有動畫讀取、攝影機設定、裝備掛載、影格渲染及 Sprite Sheet 輸出。

之後再逐漸將原本完整的 Body Mesh 拆分成可替換部位。
6. 素材產出成本會降低多少？
素材生產量比較
動畫種類
4


平均動畫影格
8


獨立裝備素材數
5



單方向 + 水平翻轉

192 張




獨立左右方向

384 張




4 向 Top-down

768 張




8 向 Top-down

1,536 張




假設每件裝備支援全部動畫，且每件裝備僅輸出一個圖層。不含額外遮擋、深度及特效圖層。
7. 第一階段甚至不需要完整的紙娃娃
為了更快應用於遊戲，我建議提供兩種輸出模式。
	Baked Sprite	Layered Sprite
人物與裝備	合併輸出	分離輸出
動態換裝	不支援直接替換	支援
Godot 整合	非常簡單	較複雜
遮擋正確性	由 Blender 處理	需要額外處理
適用對象	NPC、怪物、固定角色	玩家、客製化角色
開發順序	第一階段	第二階段

同一個 Blender 人物 + 裝備 + 動畫
Baked
直接應用於遊戲
Layered
動態更換裝備

這個設計很重要，因為即使紙娃娃系統還沒完成，你仍然可以利用 Sprite Factory 製作其他遊戲的角色及怪物素材。

不需要等待整套工具完成才能開始開發遊戲。
8. 最小化 Repository
前面設計的 Repository 對初期來說還是太大。我建議先縮減成：
sprite-factory/
├── AGENTS.md
├── README.md
├── blender/
│   ├── base.blend
│   └── scripts/
│       ├── import_asset.py
│       ├── attach_equipment.py
│       └── render.py
├── pipeline/
│   ├── build.py
│   ├── pack_atlas.py
│   └── validate.py
├── profiles/
│   └── side_view.yaml
├── assets/
│   ├── characters/
│   ├── equipment/
│   └── animations/
├── generated/
├── prototypes/
│   └── 001-side-view/
└── godot-demo/


不先建立大型框架、不先設計完整的抽象類別，也不先開發 Editor。

等第二個 Prototype 出現實際重複需求，再將共用程式抽離。
9. 第一週 MVP 開發計畫
以下是使用現有模型及動畫的規劃目標，實際時間取決於模型相容性與 Blender 操作熟悉程度。
Side View MVP

0 / 26


Day 1 — 環境與人物
[ ] 安裝 Blender MCP
[ ] 設定 AI Agent
[ ] 匯入 Kenney 人物
[ ] 確認現有骨架與動畫


Day 2 — 渲染系統
[ ] 固定側面攝影機
[ ] 透明背景渲染
[ ] 批次輸出動畫影格
[ ] 自動拼接 Sprite Sheet


Day 3 — Godot Demo
[ ] Idle / Walk / Jump / Attack
[ ] 左右移動及翻轉
[ ] 動畫狀態控制
[ ] 簡單橫向測試場景


Day 4 — 模組化裝備
[ ] 建立頭部 Socket
[ ] 建立武器 Socket
[ ] 替換兩把武器
[ ] 替換兩頂帽子


Day 5 — 紙娃娃輸出
[ ] Body 與 Equipment 分層
[ ] 共用 Pivot
[ ] 影格同步
[ ] 基本遮擋測試


Day 6 — AI 自動化
[ ] 建立匯入素材 Skill
[ ] 建立裝備掛載 Skill
[ ] 建立 Sprite 輸出 Skill


Day 7 — 端到端驗收
[ ] 匯入一件新裝備
[ ] 自動產生動畫
[ ] Godot 即時更換裝備

 複製開發清單
10. 第一版實際遊戲應用
我建議搭配 Sprite Factory 製作一個極簡的橫向戰鬥 Sandbox，而不是直接開發完整的 MMORPG。

測試場景只需要：
- 一張簡單的橫向地圖。
- 一個可移動及跳躍的人物。
- 普通攻擊。
- 一個怪物或訓練木樁。
- 一個裝備切換面板。
- 一個動畫預覽面板。
這個 Sandbox 之後可以一直保留，作為所有新角色、裝備、動畫及美術 Prototype 的驗收環境。
11. 目前建議確定的技術方向
項目	MVP 決策
專案名稱	Sprite Factory
第一個應用	楓之谷式橫向遊戲
渲染方向	單方向 + Flip
最終美術	暫不確定
初期素材	Kenney / 灰模
初期解析度	256 × 256，可配置
3D 工具	Blender
AI 工具	Single Agent + Skills + MCP
生產流程	Python + bpy
輸出模式	Baked、Layered
遊戲引擎	Godot 2D
Pixelorama	選用後製工具
8 向系統	後續獨立 Prototype
我建議採用以下演進順序：
v0.1
3D → 2D Sprite
可以產出遊戲素材
v0.2
2D Side-scrolling
可以實際操作角色
v0.3
Paper Doll
可以動態替換裝備
v0.4
AI Asset Factory
可以自動生產新素材
v0.5
Art Style Lab
可以探索不同美術風格
v0.6
8-direction System
可以應用於 Top-down 遊戲
每個版本都有可以獨立使用的成果，不需要等到 v0.6 才產生價值。

接下來最值得開始設計的是 Prototype 001 的 Technical Spec，只聚焦於 Blender 模型匯入、單方向攝影機、動畫採樣、透明 PNG、Sprite Sheet 自動輸出。不先做紙娃娃、不先確定美術、不先開發 GUI，將第一個可用版本的開發範圍壓到最小。