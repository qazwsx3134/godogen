如果目標是加快開發速度，我會調整前面規劃的開發順序，採用 Art-first、Prototype-first、Automation-later 的策略。
1. 正確的開發順序
01

Art Direction
確定遊戲美術、角色比例、像素尺寸



02

Golden Sample
製作一個符合預期的標準角色



03

Render Pipeline
確認 Blender 可以穩定重現美術風格



04

Animation Pipeline
驗證 8 向動畫與影格一致性



05

Modular System
共用骨架、裝備替換、紙娃娃



06

Godot Integration
驗證實際遊戲畫面與操作體驗



07

AI Automation
將已驗證的流程封裝成 Skills 與 Scripts



08

Mass Production
大量生產人物、裝備與怪物


AI Agent、MCP 從第一階段就可以使用，但不要太早花時間開發專用 Agent 框架。等到操作流程確定，再將重複工作封裝成工具。
2. 先選擇適合 3D-to-2D 的美術風格
並不是所有 Pixel Art 風格都適合透過 3D 模型生成。

以下六種是我認為值得優先測試的方向。










A. Q 版 Low-poly Pixel

大頭、短手腳、簡化五官與裝備輪廓。
開發難度：低｜自動化程度：高最適合直接使用 Kenney 素材，容易自動建模及綁定。













B. 仙境傳說式日系 RPG

日系人物比例、精緻服裝、柔和光影。
開發難度：中高｜自動化程度：中適合職業與裝備養成，但需要較多像素後製。













C. Diablo II 復古預渲染

寫實比例、立體材質、厚重光影。
開發難度：中｜自動化程度：高與 3D 預渲染流程高度相容。













D. Dead Cells 式現代像素

強烈輪廓、鮮明配色、誇張動作。
開發難度：中高｜自動化程度：中高適合動作遊戲，但動畫美術要求較高。













E. 極簡獨立遊戲像素

限定色盤、簡化五官、強調色塊與剪影。
開發難度：低至中｜自動化程度：高可透過 Toon Shader 和調色盤限制維持一致性。













F. HD-2D 日系像素

高細節角色、立體場景及電影式光影。
開發難度：高｜自動化程度：中畫面潛力高，但整體美術與場景整合成本較大。



如果以單人開發、AI 協作、裝備擴充性為主要考量，我會優先測試 A、C、E，再逐步加入 B、D 的美術特色。
3. 建立 Art Direction Spec
美術風格不能只有參考圖片或 Prompt，必須轉換成 AI Agent 可以理解、程式可以執行的規範。
規範	建議初始值
人物比例	3–4 頭身
模型風格	Stylized Low-poly
攝影機	Orthographic
攝影機俯角	45°
人物方向	8 向
角色實際高度	48 px
Sprite Cell	96 × 96 px
光影	2–3 階
描邊	無描邊或 1 px
調色盤	32–64 色起步
動畫 FPS	8–12
材質	Flat / Toon Shading
地面陰影	獨立 Sprite
裝備比例	適度誇張

這些只是測試用的初始設定，不需要現在就鎖死。
3.1 像素尺寸比較

16 px
極簡

32 px
復古

48 px
平衡

64 px
高細節

不同細節密度的概念示意，並非實際 Blender 渲染結果。對於紙娃娃系統，我會比較傾向 48–64 px 的角色實際高度。解析度太低會導致更換裝備後缺乏辨識度，讓大量裝備素材失去價值。
4. 不要先建模，先建立 Rendering Lab
這是我認為最能加快開發速度的一個做法。

建立一個 render_lab.blend，匯入同一個現有角色，然後透過 Python 批次改變渲染參數。
Rendering Lab — 概念原型

參數效果示意
角色解析度
32 px

64 px

96 px

攝影機俯角
30°

45°

60°




Shader
FlatToon

[ ] 角色描邊

Render Preset
 複製設定
{
  "character_height": 64,
  "camera_pitch": 45,
  "shading": "toon",
  "outline": false
}


實際 Rendering Lab 應該可以一次輸出多組美術比較圖。

例如：
- 3 種攝影機俯角。
- 3 種像素解析度。
- 3 種 Shader。
- 2 種描邊設定。
總共 54 種渲染結果，只需要使用同一個模型，就可以快速選出最接近理想的美術設定。

初期只渲染靜態姿勢，不需要生成完整動畫。
5. 建立 Golden Sample（美術黃金樣本）
Golden Sample 是之後所有 AI 生成素材的品質基準。
3D 角色標準










8 向像素標準










裝備美術標準










實際遊戲畫面標準

一份完整的 Golden Sample 應該包含：
素材	數量
基礎人物	1
人物 8 向靜態圖	8
武器	2
帽子	2
服裝	2
Idle 動畫	1
Walk 動畫	1
Attack 動畫	1
遊戲場景	1
色彩及材質規範	1

Golden Sample 完成後，AI Agent 每次產生新的角色或裝備，都有一個明確的比較對象，而不是只依賴「日系」、「復古」、「好看的 Pixel Art」這類模糊描述。
6. 如何最大程度減少開發時間
6.1 優先使用現有素材
工作	從零開發	加速方案
人物建模	AI 從零建模	Kenney 現成角色
骨架	自行設計	沿用現有角色骨架
動畫	AI 逐個製作	現有動畫庫
武器	手動建模	現有 Low-poly Assets
服裝	手動拓撲	基礎 Mesh 修改
Shader	全新開發	建立一個共用材質
Sprite 輸出	手動截圖	Blender Python
Sprite Sheet	手動拼接	Python Pillow
像素後製	每張人工處理	統一後處理 Script
Godot 整合	手動建立資源	自動產生 Metadata

初期應該盡可能避免自己製作 3D 模型。

你要先驗證生產工具，而不是證明 AI 有能力建模。
6.2 不要先開發多 Agent 系統
初期使用下面這樣的簡單架構即可。
Claude Code / Codex
單一主要 Agent

Skills
工作流程

Blender MCP
互動操作

Python Scripts
批次執行



Blender Template
攝影機、材質、骨架、動畫、燈光

Generated Assets → Godot


真正能節省時間的不是 Agent 數量，而是讓 Agent 能夠重複呼叫可靠的工具。
6.3 建立 Blender Master Template
所有素材生產都從同一個 Template 開始。
master_template.blend
├── Character
│   ├── MasterRig
│   └── BaseBody
├── Equipment
│   ├── Head
│   ├── Chest
│   ├── Feet
│   ├── MainHand
│   └── OffHand
├── AnimationLibrary
├── Materials
│   └── PixelToon
├── CameraRig
├── LightingRig
└── RenderSettings


未來匯入新素材時，只需要處理模型本身，不必重新設定攝影機、燈光、Shader 和動畫。
7. 採用增量建置（Incremental Build）
這部分可以直接借用前端工程的概念。

將人物素材的生產流程視為一個 Build System，而不是美術人員的手動作業。
Model


Animation


Config




Dependency Hash / Build Cache

素材有變更
重新渲染受影響素材

素材無變更
直接使用快取



例如：
修改項目	重新產出範圍
新增一把劍	該武器的 Sprite
修改頭盔顏色	該頭盔的 Sprite
修改 Walk 動畫	相關角色及裝備的 Walk
修改攝影機角度	所有受影響 Sprite
修改 Master Rig	所有相依素材
修改 Godot 攻擊傷害	不需要重新渲染

可以建立類似 npm scripts 的使用方式：
# 美術風格比較
python factory.py preview

# 產生指定裝備
python factory.py build --asset iron_sword

# 產生指定動畫
python factory.py build --animation walk

# 只建置有變更的素材
python factory.py build --changed

# 素材品質驗證
python factory.py validate

# 匯出至 Godot
python factory.py export --target godot


這些是建議實作的 CLI 介面，並非現有可直接執行的指令。
8. 用低成本預覽加快 AI 迭代
AI 不需要每次修改模型都渲染完整的 8 向動畫。
渲染模式	方向	影格	用途
Draft	1	1	快速確認模型
Preview	4	1	確認輪廓與裝備
Animation Preview	2	4–8	確認動作
QA	8	關鍵影格	穿模與遮擋檢查
Production	8	全部	正式輸出

Agent 先使用 Draft 檢查結果，通過後才進入下一個階段。

如此可以大幅減少 MCP 呼叫次數、AI Token 消耗與不必要的 Blender 渲染。
9. 建議的兩週 Prototype 計畫
這是以單人開發、使用現有模型與動畫資產為前提的規劃目標，不是已經驗證過的工期。
Day 1–2

美術風格探索
參考圖、Rendering Lab、渲染參數比較


Day 3

Golden Sample
第一個符合預期的像素人物


Day 4–5

8 向動畫輸出
Idle、Walk、Attack Sprite Sheets


Day 6–7

Godot Prototype
可操作的 8 向角色與測試場景


Day 8–9

紙娃娃系統
帽子、武器切換及遮擋驗證


Day 10–11

Python 自動化
批次渲染、Atlas、Metadata


Day 12–13

AI Skills 整合
模型匯入、裝備綁定、渲染 Skill


Day 14

端到端驗收
AI 生成或匯入新武器並整合至遊戲


暫時不要做：
- 完整的 Sprite Factory GUI。
- 多 Agent Orchestration。
- 多種人物骨架。
- 大量裝備與角色。
- 雲端渲染服務。
- 完全自動化的像素修復。
- 複雜的 Depth-aware Shader。
這些都等核心流程驗證之後再做。
10. 接下來先確定美術方向
我建議我們現在先不寫 Blender Script，而是進入美術風格探索階段。

Sprite Factory 美術方向
可複選風格，作為下一階段比較測試的依據。Q 版 Low-poly
日系 RPG
復古預渲染
現代動作像素
極簡像素
HD-2D


人物比例
2–3 頭身：Q 版休閒

3–4 頭身：日系 RPG

5–6 頭身：風格化動作遊戲

7–8 頭身：寫實復古

角色像素高度
32 px48 px64 px96 px

第一批測試素材主題
中世紀奇幻

現代都市

Cyberpunk

日式武士／東方奇幻

通用無主題基礎角色

開始美術風格探索
整個專案應該以美術生產效率為核心，而不是 AI 自動化程度。 最理想的結果是未來製作一款新的 Godot 遊戲時，只需要更換 Art Style Config、基礎人物及動畫庫，就能沿用同一套 Sprite Factory，而不必重新建立素材生產流程。