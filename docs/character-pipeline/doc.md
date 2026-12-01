AI-Assisted Modular 3D-to-2D Sprite Pipeline（AI 輔助模組化角色與精靈圖生成管線）。

核心概念不是讓 AI 直接生成 Pixel Art，而是讓 3D 模型成為 2D 遊戲素材的唯一來源（Single Source of Truth）。透過統一骨架、攝影機、光照、動畫與渲染規範，批次產出風格一致的像素素材。

這樣能解決直接使用生成式 AI 製作 Sprite Sheet 時經常遇到的問題：
- 不同影格的人物比例不一致。
- 8 個方向的角色外觀不一致。
- 武器、服裝隨著動作發生變形。
- 每次更換裝備都需要重新生成動畫。
- 很難精確控制動作影格、角色重心與攻擊判定。
- 素材難以持續擴充與維護。
你甚至可以把 Blender 當作自己的 遊戲角色素材工廠，而 Godot 最終只需要處理 2D Sprite，不需要在執行遊戲時渲染 3D 模型。

我會從現有的 Blender MCP、AI Skills、模組化骨架、8 向渲染，以及 Godot 紙娃娃系統來規劃整個製作流程。
1. 整體製作架構

AI Agent（Claude Code / Codex）
負責理解需求、執行 Skills、檢查素材

Agent Skills
建模、綁骨、動畫、渲染規範

Blender MCP
操作場景、執行 Python

Blender — 模組化角色工廠

基礎人物
共用骨架
模組化裝備
共用動畫庫 + 固定攝影機 + Pixel Shader
Python Batch Renderer
8 方向 × 動作 × 影格 × 裝備圖層

Sprite Atlas
透明 PNG 素材

Pixelorama
像素細節與人工修正（選用）

Godot 2D Paper Doll System
動態裝備、圖層合成、動畫同步

2. 目前已有的 MCP、Skills 與工具
我找到幾個與你的構想高度重疊的開源專案，有些甚至已經實作了 3D 模型轉換成 8 向 Pixel Art 的工作流程。
2.1 AI Agent 及 Blender 工具

Blender MCP

GitHub – blender-skills
GitHub

GitHub – pixel-art-skills

SpriteForge Agent Skill

利用 Blender 控制幾何、角色姿勢與動畫，並生成一致的角色、地形及道具像素素材。

GitHub – SpriteForge

Pseudo-Pixel

以 AI Coding Agent 進行建模、骨架綁定、動畫製作及 8 向渲染，走類似 Dead Cells 的 3D-to-2D 美術流程。

2.2 工具選擇
工具	用途	建議
Blender	模型、骨架、動畫、渲染	核心
Blender MCP	AI 操作 Blender	核心
Blender Python (bpy)	自動化生產管線	核心
Blender Skills	建模與動畫知識	採用並客製化
Pixel Art Skills	8 向像素渲染	優先研究
Kenney	基礎模型與裝備	初期素材
Mixamo	人形動作來源	選用
Pixelorama	像素後製與檢查	選用
Godot	紙娃娃系統及遊戲邏輯	核心

你不需要從零開發所有工具，也不需要購買 Aseprite。Pixelorama 可以保留作為後製工具，而不是整套流程的必要環節。
3. 選擇基礎 3D 模型
我建議第一階段先使用 Kenney 的現有模型，而不是直接讓 AI 從零生成角色。

Mini Characters
適合 Q 版、休閒與比例簡化的角色。[素材下載](https://kenney.nl/assets/animated-characters-protagonists)

4. Blender 模組化人物系統
這部分是整個專案的核心。
4.1 統一骨架 — Master Rig
所有同體型的人物及裝備應該共用相同的骨架規範，而不是每個人物使用不同的 Armature。

![alt text](download.svg)
共用骨架
可替換 Mesh

建議建立以下標準：
- 統一骨架名稱及階層。
- 統一 Rest Pose，例如 T-Pose 或 A-Pose。
- 統一角色原點與比例。
- 統一骨架朝向。
- 統一裝備掛載點（Attachment Socket）。
- 統一動畫命名規範。
- 透過 Animation Retargeting 重複利用既有動畫。

4.2 模型拆分規範
部位	Blender 名稱	綁定方式
頭部	body_head	Head Bone
頭髮	hair	Head Bone
軀幹	body_torso	Skinning
手臂	body_arms	Skinning
腿部	body_legs	Skinning
帽子	equip_head	Bone Parenting
胸甲	equip_chest	Skinning
褲子	equip_legs	Skinning
鞋子	equip_feet	Skinning / Bone Parenting
手套	equip_hands	Skinning
武器	equip_mainhand	Weapon Socket
盾牌	equip_offhand	Offhand Socket
披風	equip_cape	Skinning / 額外骨架
背包	equip_back	Back Socket

部位	Blender 名稱	綁定方式
頭部	body_head	Head Bone
頭髮	hair	Head Bone
軀幹	body_torso	Skinning
手臂	body_arms	Skinning
腿部	body_legs	Skinning
帽子	equip_head	Bone Parenting
胸甲	equip_chest	Skinning
褲子	equip_legs	Skinning
鞋子	equip_feet	Skinning / Bone Parenting
手套	equip_hands	Skinning
武器	equip_mainhand	Weapon Socket
盾牌	equip_offhand	Offhand Socket
披風	equip_cape	Skinning / 額外骨架
背包	equip_back	Back Socket

不過，3D 模型的拆分粒度不需要與最終 2D Sprite 的拆分粒度相同。

例如身體在 Blender 中可以包含頭、手臂、腿等多個 Mesh，但輸出時將它們合併成一張 body.png，減少 Godot 中的渲染與同步成本。
4.3 裝備自動綁定
裝備需要分成兩種。
類型	範例	處理方式
Rigid Equipment	劍、盾牌、帽子、背包	綁定 Socket，跟隨骨架移動
Skinned Equipment	衣服、褲子、手套、披風	Armature Modifier + Weight Transfer

武器不需要製作獨立骨架，只需要掛載到對應手部 Socket。

服裝則需要隨人物關節變形，可以利用 Weight Transfer 或 Automatic Weights 進行初步綁定，但仍需要檢查關節變形、穿模等問題。

AI 可以負責執行與檢查這些步驟，但不能假設自動綁定一定正確。

5. 8 向 Top-down 攝影機系統
![alt text](<download (1).svg>)

![alt text](<download (2).svg>)

建議初始渲染參數
參數	建議設定
Camera Type	Orthographic
Camera Pitch	45°
Directions	8
Rotation Step	45°
Sprite Cell	96 × 96 px
角色實際高度	約 48–64 px
Animation FPS	8–12
Background	Transparent
Output	RGBA PNG
Motion Blur	Off
Camera Scale	固定
Ground Pivot	固定

這些是 Prototype 初始參數，不是最終美術規格。96×96 的 Cell 主要是為武器、頭盔與攻擊動作預留空間。

不要使用一般 Blender Viewport 截圖作為正式輸出。 直接透過 Render API 產生 PNG，可以精確控制尺寸、透明背景、攝影機、影格、色彩與輸出命名。

6. 如何讓 3D 渲染結果真正像 Pixel Art？(可以先處理好其他的部分

原始模型
Low-poly geometry
卡通渲染
Toon shading

像素化效果
Pixel sprite

不同製作階段的風格參考，非同一模型的實際轉換結果。單純降低 3D 渲染解析度，通常只會得到低解析度的 3D 圖片，不一定會有好的 Pixel Art 質感。

建議建立一套專用渲染規範：
處理方式	目的
Low-poly Model	簡化輪廓與細節
Toon Shader	將光影限制在 2–3 階
Color Quantization	統一遊戲調色盤
Nearest Neighbor	避免模糊像素
Alpha Threshold	清理半透明邊緣
Outline Pass	增加角色辨識度
Fixed Lighting	維持所有素材風格一致
Pixel Cleanup	去除零碎像素及動畫閃爍

可以測試直接低解析度渲染，以及較高解析度渲染後縮小的兩種方法，再依實際畫面選擇。

我會建議先探索這三種美術方向：
日系 RPG
仙境傳說式角色比例


復古預渲染
較寫實的立體光影

現代像素風格
誇張輪廓、簡化光影

以 AI 自動化與單人開發的角度，第三種會是比較容易維持品質的方向。
實際上不需要建立八台 Camera，只需要一台 Camera，利用 Python 控制其環繞角色旋轉。

7. 紙娃娃系統最困難的地方：遮擋關係
這是你的構想裡最需要特別處理的技術問題。

假設人物朝南，劍可能在身體前方；但人物朝北，劍可能被身體遮住。攻擊時甚至會在同一個動畫裡從背後移動到身前。

單純依靠固定 z_index 疊加 Sprite，無法完整解決這個問題。
紙娃娃圖層互動示意


[x] 頭盔
[x] 胸甲
[x] 單手劍
[ ] 盾牌
[x] 披風

朝南 · 正面朝北 · 背面

可觀察武器與披風在不同朝向下的圖層變化。
目前圖層順序（由上到下）Weapon

Layer 1
Helmet

Layer 2
Armor

Layer 3
Body

Layer 4
Cape

Layer 5
Shadow

Layer 6

7.1 三種實作方案
方案	原理	正確性	複雜度
A. 固定圖層	依方向調整 z-index	普通	低
B. 分離前後圖層	裝備拆成 Front / Back	較高	中
C. Depth-aware Composition	依像素深度合成	高	高

方案 A：固定圖層
根據方向及動畫影格設定 z_index。

適合第一版 Prototype，但遇到長武器、雙手武器或複雜攻擊動畫時會有局限。
方案 B：Front / Back Sprite（推薦）
將武器依據與身體的遮擋關係分離成：
weapon_front.png
weapon_back.png
body.png


概念示意：依武器與身體的像素深度拆分前後區域。
Blender 端可以利用 Object Mask、Cryptomatte、Depth Pass 等方式取得物件識別及遮擋資訊。
Blender 4.2 LTS Manual


但要注意：Cryptomatte 本身只能提供物件可見區域的遮罩，不能直接解決所有可替換裝備之間的遮擋問題。

需要分別渲染身體及裝備的完整圖像與深度資訊，再計算前後區域。這部分應該寫成 Python 工具，而不是手動處理。
方案 C：Depth-aware Sprite Shader
每個裝備輸出：
sword_color.png
sword_depth.png

body_color.png
body_depth.png

armor_color.png
armor_depth.png


Godot 使用 Shader 比較同一位置的像素深度，決定最終顯示哪個裝備的像素。

這樣可以處理武器穿過身體前後、披風與背包互相遮擋等更複雜的組合。

不過，由於你的遊戲主要考慮手機平台，我不會一開始就使用這種方法。先實測方案 B 的品質及效能，再決定是否導入多圖層 Depth Shader。

8. 建立共用動畫庫
動畫不應該以角色為單位，而應該以骨架與武器類型為單位。
動畫類型	建議影格數	優先級
Idle	4	P0
Walk	8	P0
Run	8	P1
One-handed Attack	8	P0
Two-handed Attack	10	P1
Ranged Attack	8	P1
Hit	4	P1
Dodge	6	P2
Death	8	P1
Cast Spell	8	P2
Interact	6	P2

例如鐵劍、木劍、火焰劍可以共用 attack_onehand，但長槍與弓箭應該使用不同動畫。
![alt text](_DAduhJuQitqW_tI0XxjJH5GODPA0zOgUKGfK5GcXWPzxZ1tYNjE5fDQzlPlmTTd5OkmIP7Z1OUNDgkK4hJma974v0ENFH3hnlAR6EeSiMYa1gNGG4m7ahxKIQ976hjg02kpsx72sGxzhOb4G-l0zxnJMCYhRDXDVc1rM2ZSzAs.jpeg)

![alt text](_IbVw7kLPZa8D7_SkOHg5YLwpPJZgwgbAnC-e5mF7Xib1L4V2YI2R3snE3qkiiza-HHBXakKKJ__1lY3QKe-fFWiv8_7JYan9pB91cftLkjhXdEejrgteSlSX-oti-yzd1Yw4GXK3ayvJ9E24h2KHCbqEKHEAezahTiU-_jpqm7ryIaZmyw2d1beBsw-wHZq.jpeg)
![alt text](HvAah06Tz74rbY-sF7nleDSIr2tk5zZzpX5VcWl57RkMJtygOM6KkeTLjdrKWChTRTfN37HtSY4qOxbPOhmgkxjfRxjtTHK4Fl-XEvXXkHvkpWVGzJSIh8yIlhAV6ebgaEhaNEe82-xQLSDU-KzMyOL5h6UhnShVJ09_IAKJzGknGNv-qi43Q6io-o8DjAxo.jpeg)
![alt text](ilcWeudNUTl37uIxwpje_sUOKtaZ4mwGhcu2_bhaKN5unSRlttJVacH5bphsQM5yg1ztB4C8Co80MZV62neSJDcUCN8pSvn0gj4fBK4UIcvpJbCSXE2nmzTRJJx6KRQkJkpWCbT2_illqdnAcnqwNyJmoBS3u3f4XL2FsrG6ihc.jpeg)
![alt text](o2wM2W7df1PCEUNn7qWMnkoNR-axWkCEojO6HJSdXUYcKdKjo6vergu2z0Gtn1l17Ad3fhRXXNqMUGatiBlCH1cKyh0q4B5wcpZwKMWQeWkQJbgR2_XD_s7H3YITWmwK5mr_-GjBnRBU6Z1VMMCp30CS15-23RvB_BmC1VWNi1F1ZQ0YnUZz27TZ8WSWQdTB.jpeg)
![alt text](xIOFx3-NS-BhkPPlqe-PrQ_HlzdOD8Rk0Qrx_sec-qrJbQTdKG6nz1pm1Yq-gsPjsiTEcxTOEAmJxg2vGa2bTNAoe5zUhuxNAYZWVIi9orJoOQCH2-2TdMzcpkuaUU_2Y0BWv_FqmFIcMFthw5HXgCOIhSrAaXYCnDupILDMZa-q0qmBT48eNad1zLf8FsBd.jpeg)

8.1 額外輸出 Gameplay Metadata
除了 Sprite，Blender 可以計算每個影格的：
- 武器尖端座標。
- 武器握持點。
- 左右手位置。
- 腳底位置。
- 投射物生成位置。
- 攻擊有效影格。
- 特效生成位置。
例如 Blender 中建立 socket_weapon_tip，Python 就可以將該骨架掛載點的 3D 座標投影成 Sprite 的 2D 座標。

如此一來，Godot 裡的揮砍特效、子彈、箭矢及武器軌跡都可以與預渲染動畫同步。

這也是使用 3D 作為原始素材，相較於直接使用 AI 生成像素動畫的重要優勢。

9. 自動化輸出規格
建議每種動畫輸出一張 Sprite Atlas。

每一列代表方向，每一欄代表動畫影格。
Sprite Atlas 結構

![alt text](<download (3).svg>)
所有 Body、Equipment、Front、Back 圖層必須共用同一個 Cell 尺寸、Pivot 與方向排列順序。

不可以每張圖片各自裁切透明區域，否則裝備疊加時會發生位移。若日後要做 Texture Packing，則必須保留裁切 Offset。
9.1 素材資料夾
generated/
├── body/
│   └── human_01/
│       ├── idle.png
│       ├── walk.png
│       └── attack_onehand.png
├── equipment/
│   ├── head/
│   │   └── iron_helmet/
│   ├── chest/
│   │   └── leather_armor/
│   └── weapon/
│       └── iron_sword/
│           ├── idle_front.png
│           ├── idle_back.png
│           ├── walk_front.png
│           ├── walk_back.png
│           ├── attack_onehand_front.png
│           └── attack_onehand_back.png
└── metadata/
    ├── human_01.json
    └── iron_sword.json

9.2 Metadata 規範
{
  "id": "iron_sword",
  "rig": "humanoid_v1",
  "slot": "mainhand",
  "weaponType": "onehand",
  "frameSize": [96, 96],
  "pivot": [48, 76],
  "directions": [
    "S", "SW", "W", "NW",
    "N", "NE", "E", "SE"
  ],
  "animations": {
    "idle": {
      "frames": 4,
      "fps": 8,
      "loop": true
    },
    "attack_onehand": {
      "frames": 8,
      "fps": 12,
      "loop": false,
      "hitFrames": [3, 4]
    }
  }
}

未來 AI 生成新裝備時，只要符合 humanoid_v1 規範，就可以執行自動化輸出。
10. Godot 紙娃娃系統架構
建議將人物控制、動畫狀態、裝備狀態及視覺渲染分離。
Character (CharacterBody2D)
├── CollisionShape2D
├── AnimationController
├── EquipmentController
├── HitboxController
└── Visual (Node2D)
    ├── Shadow (Sprite2D)
    ├── EquipmentBack (Node2D)
    │   ├── WeaponBack
    │   └── CapeBack
    ├── Body (Sprite2D)
    ├── Armor (Sprite2D)
    ├── Hair (Sprite2D)
    ├── Helmet (Sprite2D)
    └── EquipmentFront (Node2D)
        ├── WeaponFront
        └── ShieldFront


10.1 不要讓每個 Sprite 自行播放動畫
雖然 Godot 的 AnimatedSprite2D 支援 SpriteFrames 與 frame_changed 事件，
Godot Engine (stable) documentation in English
 但對紙娃娃系統來說，我更建議使用一個集中式 AnimationController 控制所有 Sprite2D。
func update_visuals(
    direction: int,
    animation_frame: int
) -> void:
    for layer: Sprite2D in sprite_layers:
        layer.frame_coords = Vector2i(
            animation_frame,
            direction
        )


上面的程式假設所有 Sprite2D 都已載入當前動畫對應的 Atlas，並設定好相應的 hframes 與 vframes。

所有圖層共用：
Animation State
Direction
Current Frame
Frame Progress


如此就算玩家在走路時更換帽子、武器或衣服，也不會造成動畫重新播放或影格不同步。
10.2 裝備資源
class_name EquipmentData
extends Resource

@export var id: StringName
@export var slot: StringName
@export var rig_id: StringName
@export var weapon_type: StringName

@export var front_atlases: Dictionary
@export var back_atlases: Dictionary


更換裝備時，只需要切換對應 Atlas，而不需要重新建立角色 Node。

11. AI Agents + Skills 的設計(驗收等到功能好了最後才做)
我不建議只是安裝一堆 Blender Skills，然後讓 AI Agent 自由操作。

應該針對這個專案建立自己的 Domain-specific Skills，讓每一個 Skill 都有固定輸入、輸出、驗證規範。

Asset Director Agent
任務規劃與品質驗收


Modeling Agent
生成、載入及拆分模型

Rigging Agent
綁骨及裝備掛載

Animation Agent
動作與骨架重定向

Rendering Agent
8 向渲染及像素化

Export Agent
Atlas、JSON、Godot 資源

QA Agent
穿模、位移及圖層檢查



Shared Python Toolchain
所有 Agent 共用固定工具、骨架及素材規範

初期不需要真的建立六個獨立 Agent。一個 Claude Code 或 Codex Agent 搭配多個 Skill 就足夠了。等流程成熟後再拆分角色。

11.1 建議建立的 Skills
Skill	功能
asset-import	匯入 GLB、FBX、OBJ 素材
model-normalize	統一模型尺寸、座標與朝向
model-generate	建立指定風格模型
character-segment	拆分角色部位
rig-character	套用 Master Rig
equipment-fit	裝備定位、縮放、權重轉移
animation-retarget	動畫重定向
pixel-material	Toon Shader 與調色盤
render-8-directions	批次渲染
render-equipment-layers	前後遮擋與裝備分層
pack-sprite-atlas	組合 Sprite Sheet
export-godot	產生 Godot 相容資源
asset-qa	自動品質驗證

11.2 實際使用情境
未來你可以直接對 AI Agent 說：
幫我建立一把北歐神話風格的雙手斧，使用 humanoid_v1 骨架，保持目前角色的低面數美術風格。完成模型後掛載到武器 Socket，套用雙手武器動畫，輸出 8 向 Idle、Walk、Run、Attack 的 Front 與 Back Sprite Atlas，並產生 Godot Equipment Resource。

Agent 依序使用：
model-generate
    ↓
model-normalize
    ↓
equipment-fit
    ↓
animation-retarget
    ↓
pixel-material
    ↓
render-equipment-layers
    ↓
pack-sprite-atlas
    ↓
export-godot
    ↓
asset-qa


這才是 Skills + MCP 在這個專案中真正有價值的使用方式。
12. 專案 Repository 架構
考慮到你會使用 AI Coding Agent 開發，我建議將整個素材生產工具獨立成 Repository，讓未來不同 Godot 遊戲都能使用。
sprite-factory/
├── AGENTS.md
├── .agents/
│   └── skills/
│       ├── asset-import/
│       │   └── SKILL.md
│       ├── rig-character/
│       ├── equipment-fit/
│       ├── render-8-directions/
│       └── asset-qa/
│
├── blender/
│   ├── templates/
│   │   └── humanoid_v1.blend
│   ├── rigs/
│   ├── animations/
│   ├── materials/
│   └── scripts/
│       ├── import_asset.py
│       ├── normalize.py
│       ├── attach_equipment.py
│       ├── transfer_weights.py
│       ├── render.py
│       └── export_metadata.py
│
├── pipeline/
│   ├── pack_atlas.py
│   ├── quantize_colors.py
│   ├── split_depth_layers.py
│   ├── validate.py
│   └── build.py
│
├── configs/
│   ├── art_style.yaml
│   ├── rig.yaml
│   └── render.yaml
│
├── assets/
│   ├── source/
│   └── generated/
│
├── godot/
│   ├── addons/
│   │   └── paper_doll/
│   └── demo/
│
└── tests/


MCP 與 Headless Blender 的分工
MCP 適合互動式建模、調整及檢視。

正式的大量素材輸出則應該交由 CLI，Blender 原生就支援背景渲染及 Python Script。
Blender 5.3 Manual

blender -b blender/templates/humanoid_v1.blend \
  --python-exit-code 1 \
  --python blender/scripts/render.py \
  -- \
  --asset iron_sword \
  --directions 8 \
  --resolution 96


這樣可以避免每次渲染數百個影格都需要 AI Agent 逐步呼叫 MCP，也可以讓整套流程具備可重現性。
13. 素材數量及效能成本
紙娃娃系統可以避免裝備組合造成的素材爆炸，但預渲染的裝備動畫本身仍然會占用大量空間。

你可以透過以下計算器評估。

針對手機遊戲，應採用裝備按需載入、共用 Texture Atlas、資源快取、遠距角色動畫降頻等策略。

另外，如果遊戲會同時出現數十甚至數百個角色，也可以將玩家目前的裝備組合預先合成一張 Sprite Atlas，重複利用合成結果，而不是每個角色永遠維持十幾個 Sprite2D。
14. 實作 Roadmap
建議不要一開始就製作完整的 AI 建模工廠。先確認最終輸出的遊戲美術品質。
01

3D-to-Pixel Prototype
驗證美術效果- 載入一個 Kenney 角色。
- 建立固定正交攝影機。
- 比較 30°、45°、60°。
- 比較 32、64、96 px。
- 完成 8 向 Idle 與 Walk。

  驗收：Godot 中可以操作 8 向移動角色。



02

Modular Character
驗證角色及裝備相容性- 建立 Master Rig。
- 拆分身體部位。
- 建立 Weapon、Head Socket。
- 匯入兩把武器、兩頂帽子。
- 新增單手攻擊動畫。

  驗收：不修改原始動畫即可替換裝備。



03

Paper Doll Renderer
驗證圖層合成- 實作 Body 與 Equipment 分離輸出。
- 實作 Front / Back 遮擋。
- 建立 Atlas 與 JSON 輸出。
- Godot 集中式動畫控制。

  驗收：走路、轉向、攻擊時均能正常顯示裝備。



04

AI Automation
驗證素材自動生產- 安裝 Blender MCP。
- 整合既有 Skills。
- 封裝專案專用 Skills。
- 建立素材規範及驗證工具。

  驗收：輸入裝備需求即可產出可供 Godot 使用的素材。



05

Sprite Factory
建立可跨專案使用的生產工具- 批次任務管理。
- 裝備預覽。
- 動畫預覽。
- 素材版本管理。
- Atlas Packing。
- 手機效能測試。

  驗收：其他 Godot 遊戲可以直接重複利用工具與素材。



15. 未來可以發展成自己的 Sprite Factory Editor
當底層 Pipeline 完成後，甚至可以開發一個專門的 Web UI 或 Blender Add-on，避免每次都需要進入 Blender 操作。

使用者只需要選擇人物、裝備、動作與輸出解析度，底層則由 Python 呼叫 Headless Blender 執行。

以你熟悉的 Next.js、TypeScript 及 Godot 技術，未來可以將它做成 Local-first 的素材管理工具，而不必依賴雲端渲染伺服器。
16. 最終技術選型
項目	建議
AI Agent	Claude Code / Codex
MCP	Blender MCP
Skills	Blender Skills + Pixel Art Skills + 自訂 Skills
原始素材	Kenney + AI 生成
建模	Blender Low-poly
骨架	Master Humanoid Rig
動畫	共用 Action Library
自動化	Python + bpy
渲染	Orthographic + Toon Shader
像素素材	透明 PNG Sprite Atlas
像素後製	Pixelorama
紙娃娃	Front / Back Layer Composition
動畫控制	Centralized Animation Controller
遊戲引擎	Godot 2D
未來編輯器	Blender Add-on 或 Local Web App

目前找到的開源 Skills 與 MCP 已經能涵蓋不少建模、動畫及渲染需求，但我尚未實際安裝測試這些專案，也不能確認它們可以直接支援完整的可替換裝備遮擋系統。這部分仍然是你需要自行開發的核心模組。

最重要的是先製作一個最小的垂直切片：
- 1 個 Kenney 人物
- 1 套共用骨架
- 2 頂帽子
- 2 把武器
- 3 種動畫（Idle、Walk、Attack）
- 8 個方向
- Godot 即時替換裝備
先把這個流程完整走通。之後新增角色、武器、裝備、職業、怪物，甚至其他遊戲專案，都能建立在同一套素材生產管線上，而不必重複從頭製作 Sprite。

https://huggingface.co/datasets/Angais/pixel-art-atlas-1.4m

https://github.com/deepnight/ldtk