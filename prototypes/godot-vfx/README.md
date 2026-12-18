# godot-vfx：Godot 4.7 統一特效庫（2D ／ 3D 分軌）

[目前進度與驗證](PROGRESS.md) · [2D 特效指南](docs/VFX_2D.md) · [3D 特效指南](docs/VFX_3D.md) · [特效製作準則與踩坑](docs/VFX_CRAFT_LESSONS.md)

統一維護本 repo 的 **2D** 與 **3D** 特效模組（全庫採 Godot 4.7 `GL Compatibility`，無 autoload 或 `class_name`）。各原型可依維度只同步需要的子集，不混入另一維度的資源。

## 2D 與 3D 分軌總覽

```text
godot-vfx/addons/godot_vfx/
├─ 【2D 模組】(--2d / --2d-all)
│   ├─ 2d/skill_vfx/      18 招三職高質感 2D 技能特效（Sprite Fusion × 00GameDevs Shader + 貼地 + 彈跳粒子）
│   ├─ 2d/scenario/       41 組 Scenario 2D 圖集特效（--2d-all）
│   ├─ 2d/pixel_effects   2D 像素爆發與煙霧（--2d-all）
│   └─ vfez/weapon_trail_2d.gdshader
└─ 【3D 模組】(--3d / --3d-all)
    ├─ vfez/*_3d.*        VFEZ 無貼圖 3D 程序著色器（光暈／星環／雷射光束／Fresnel／七彩）
    ├─ layers/*_3d.tscn   vfx.lab 分層 3D 場景（gem_aura_3d／sky_beam_3d／impact_burst_3d）
    ├─ 3d/00gamedevs/     46 組 00GameDevs 原生 3D 特效（--3d-all）
    └─ 3d/scenario/       41 組 Scenario 3D 廣告牌特效 + pixel_vfx3d（--3d-all）
```

## 同步到其他原型

在 repo 根目錄執行（副本位於目標專案 `addons/godot_vfx/`，請在本專案維護來源，勿直接改動遊戲副本）：

```bash
# 2D 原型（只同步 2D 輕量核心：18 招 skill_vfx + weapon_trail_2d）
bash prototypes/godot-vfx/sync.sh --2d <prototype-name>

# 3D 原型（只同步 3D 輕量核心：VFEZ 3D + layers 3D 場景）
bash prototypes/godot-vfx/sync.sh --3d <prototype-name>

# 完整 2D 或完整 3D（含 Scenario / 00GameDevs / Pixel 圖鑑）
bash prototypes/godot-vfx/sync.sh --2d-all <prototype-name>
bash prototypes/godot-vfx/sync.sh --3d-all <prototype-name>

# 核對副本是否與來源一致（可搭配任一模式旗標）
bash prototypes/godot-vfx/sync.sh --check --2d <prototype-name>
bash prototypes/godot-vfx/sync.sh --check --3d <prototype-name>

# 相容舊模式：--core（vfez/ + layers/）、--all（2D + 3D 全庫）
bash prototypes/godot-vfx/sync.sh --core one-more-rock
```

## 驗證與展示

```bash
godot --headless --path prototypes/godot-vfx --editor --import --quit
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx_2d_skills.gd   # 2D 18 招技能特效
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfez_and_layers.gd # 3D VFEZ + layers
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx.gd
godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx_library.gd
godot --headless --path prototypes/godot-vfx --script res://tests/test_three_ports.gd
```

- 編輯器示範：3D `scenes/vfx_lab_demo.tscn`（F5）、2D／3D 圖鑑分頁 `addons/godot_vfx/showcase.tscn`。
- 來源紀錄與 Three.js 移植說明見 [docs/SOURCES.md](docs/SOURCES.md)、[docs/THREE-PORTS.md](docs/THREE-PORTS.md) 與 [showcase/README.md](showcase/README.md)。
