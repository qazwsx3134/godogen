# godot-vfx｜3D 特效模組指南

適用於所有 3D Godot 4.7（GL Compatibility）原型。透過 `--3d` 同步時，**不包含任何 2D 技能特效與 2D 圖集**。

## 同步指令

```bash
# 輕量 3D 核心（推薦）：VFEZ 3D 程序著色器 + vfx.lab 分層 3D 光暈／天柱／撞擊場景
bash prototypes/godot-vfx/sync.sh --3d <prototype-name>

# 完整 3D 圖鑑：含 46 組 00GameDevs 原生 3D 特效、41 組 Scenario 3D 圖集與 3D 像素爆發
bash prototypes/godot-vfx/sync.sh --3d-all <prototype-name>
```

## 模組內容

| 路徑 | 內容 | 用途 |
|---|---|---|
| `addons/godot_vfx/vfez/` | `vfez_common.gdshaderinc`、`vfez_aura_3d.gdshader`、`vfez_halo_billboard_3d.gdshader`、`vfez_beam_3d.gdshader`、`vfez_laser_ray_3d.gdshader`、`vfez_crystal_glow_3d.gdshader`、`vfez_material_3d.gd` | 無貼圖 3D 光暈、星環、四射雷射光束、Fresnel 邊緣光與七彩光譜 |
| `addons/godot_vfx/layers/` | `gem_aura_3d.tscn`（Tier 1～4 光暈）、`sky_beam_3d.tscn`（三層同心天柱光束）、`impact_burst_3d.tscn`（撞擊爆閃） | 稀有揭露、獨特道具慶祝、採掘與鍛造爆裂 |
| `addons/godot_vfx/3d/00gamedevs/` | 46 組 00GameDevs 原生 3D 技能與預警特效（僅 `--3d-all`） | 武器殘影、範圍預警、火焰／雷電／冰霜／屏障／傳送 |
| `addons/godot_vfx/3d/scenario/`、`pixel/pixel_vfx3d*` | 41 組 Scenario 3D 廣告牌特效與 3D 方塊爆發（僅 `--3d-all`） | 3D 場景爆發與立體碎屑 |

## 快速接入範例

```gdscript
# 在主場景中實例化 addons/godot_vfx/layers/ 下的 3D 場景
%GemAura.play_tier(3, Color("ff5874"), false)    # 高稀有雙層星環與光帶
%GemAura.play_tier(4, Color.WHITE, true)         # 獨特七彩光暈
%SkyBeam.fire(Color("b975ff"), false, 1.0)       # 首次發現直衝天際光束
%SkyBeam.fire(Color.WHITE, true, 1.35)           # 獨特七彩天柱光束
```

## 示範與驗證

- 編輯器示範：`scenes/vfx_lab_demo.tscn`（F5）、`addons/godot_vfx/gallery_3d.tscn`。
- 驗證指令：`godot --headless --path prototypes/godot-vfx --script res://tests/test_vfez_and_layers.gd`、`res://tests/test_three_ports.gd`。
