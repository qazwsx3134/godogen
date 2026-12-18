# godot-vfx：Godot 4.7 統一特效庫

[目前進度與驗證](PROGRESS.md)

統一收錄原 `godot-kit` 的特效區（41 組 Scenario 2D／3D 圖集、46 組 00GameDevs 原生 3D 特效、Pixel VFX、網頁展示與工具），並加入參考 [alexnikop/VFEZ-godot](https://github.com/alexnikop/VFEZ-godot) 與 [spellbound-labs/vfx.lab](https://github.com/spellbound-labs/vfx.lab) 設計的模組化著色器與分層 3D 特效場景。全庫採 Godot 4.7 `GL Compatibility`，無 autoload 或 `class_name`。

## 模組結構

| 路徑 | 內容 | 適用情境 |
|---|---|---|
| `addons/godot_vfx/vfez/` | 參考 VFEZ-godot 的無貼圖程序著色器（`vfez_common.gdshaderinc`、`vfez_aura_3d.gdshader`、`vfez_halo_billboard_3d.gdshader`、`vfez_beam_3d.gdshader`、`vfez_laser_ray_3d.gdshader`、`vfez_crystal_glow_3d.gdshader`）與材質工廠 `vfez_material_3d.gd` | 可疊加射線、星環、四射雷射光束、捲動噪點、Fresnel 邊緣光與七彩光譜（`prismatic_mix`），無需外部貼圖 |
| `addons/godot_vfx/vfez/weapon_trail_2d.gdshader` | 可由動畫軌控制 `progress` 的 2D 刀弧、箭矢、法球與環狀閃光。隨 `--core` 同步 | parallax-camp 的劍、弓、杖施法場景 |
| `addons/godot_vfx/layers/` | 參考 vfx.lab 分層時間軸的 3D 可編輯場景：`gem_aura_3d.tscn`（1～4 階四射 3D 雷射光束 4→8→12→16 道／七彩星環／粒子）、`sky_beam_3d.tscn`（三層同心粗雷射光柱直射天際＋衝擊波＋上升星塵）、`impact_burst_3d.tscn`（撞擊爆閃＋擴散環＋火花） | 寶石揭露、首次稀有發現、獨特道具慶祝、鍛造與打擊爆裂 |
| `addons/godot_vfx/2d/`、`3d/`、`assets/` | 原 `godot-kit` 整併的 41 組 Scenario 2D／3D 圖集與 46 組 00GameDevs 原生 3D 特效，入口見 `addons/godot_vfx/library.gd` | 技能投射物、爆炸、法陣、範圍預警、武器拖尾與全畫面打擊幀 |
| `addons/godot_vfx/pixel/` | 獨立封裝的 2D／3D 像素粒子與地面環（原 `pixel_vfx*`） | 像素風爆發與立體方塊碎屑 |
| `scenes/vfx_lab_demo.tscn` | F5 主示範場景：即時切換 Tier 1～4 光暈、七彩獨特光束與撞擊爆閃 | 編輯器外觀調校與檢視 |

## 同步到其他原型

在 repo 根目錄執行：

```bash
# 預設精簡模式（--core）：只同步 vfez/ 與 layers/，不讓 Web PCK 暴增
bash prototypes/godot-vfx/sync.sh one-more-rock

# 核對副本是否一致
bash prototypes/godot-vfx/sync.sh --check one-more-rock

# 完整模式（--all）：同步含 Scenario 41 組與 00GameDevs 46 組的完整特效庫
bash prototypes/godot-vfx/sync.sh --all <prototype-name>
```

副本位於目標專案的 `addons/godot_vfx/`，請在本專案維護來源，勿直接改動遊戲副本。

## 快速使用範例

```gdscript
# 在主場景中實例化 gem_aura_3d.tscn / sky_beam_3d.tscn
%GemAura.play_tier(3, Color("ff5874"), false)    # 高稀有雙層星環與光帶
%GemAura.play_tier(4, Color.WHITE, true)         # 獨特七彩光暈
%SkyBeam.fire(Color("b975ff"), false, 1.0)       # 首次發現直衝天際光束
%SkyBeam.fire(Color.WHITE, true, 1.35)           # 獨特七彩天柱光束
```

## 驗證與展示

```bash
godot --headless --path prototypes/godot-vfx --editor --import
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfez_and_layers.gd
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx.gd
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx_library.gd
godot --headless --path prototypes/godot-vfx --script res://tests/test_three_ports.gd
```

- 編輯器示範：`scenes/vfx_lab_demo.tscn`（F5）、`addons/godot_vfx/showcase.tscn`（2D／3D 圖鑑分頁）。
- 特效製作準則與必守坑點（Sprite Fusion／00GameDevs／PixelFX＋Godot 4.7 GL Compatibility 實戰規則）：[docs/VFX_CRAFT_LESSONS.md](docs/VFX_CRAFT_LESSONS.md)。
- 來源紀錄與 Three.js 移植說明見 [docs/SOURCES.md](docs/SOURCES.md)、[docs/THREE-PORTS.md](docs/THREE-PORTS.md) 與 [showcase/README.md](showcase/README.md)。

