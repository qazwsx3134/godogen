# godot-vfx｜2D 特效模組指南

適用於所有 2D 橫向／俯視 Godot 4.7（GL Compatibility）原型。透過 `--2d` 同步時，**不包含任何 3D 著色器或 3D 場景**，保持輕量與低匯出體積。

## 同步指令

```bash
# 輕量 2D 核心（推薦）：18 招三職程序技能特效（4 支 Shader + 獨立 RNG 彈跳粒子 + 貼地射線）+ weapon_trail_2d
bash prototypes/godot-vfx/sync.sh --2d <prototype-name>

# 完整 2D 圖鑑：含 41 組 Scenario 2D 圖集與像素爆發（pixel_vfx）
bash prototypes/godot-vfx/sync.sh --2d-all <prototype-name>
```

## 模組內容

| 路徑 | 內容 | 用途 |
|---|---|---|
| `addons/godot_vfx/2d/skill_vfx/` | 4 支 Sprite Fusion × 00GameDevs 混合著色器（`vfx_slash_energy`、`vfx_beam_pillar`、`vfx_magic_burst`、`vfx_shockwave_ring`）、獨立 RNG 彈跳粒子 `vfx_particle_burst.gd`、18 招編排庫 `skill_vfx_library.gd` 與 `skill_vfx_player.tscn` | 劍士／弓手／法師各 6 招（共 18 招），支援地形射線貼地（`ground_probe`／layer 1\|2）與地面反彈粒子 |
| `addons/godot_vfx/vfez/weapon_trail_2d.gdshader` | 輕量 2D 刀弧／箭矢／法球／光環動畫軌著色器 | 配合 `AnimationPlayer` 驅動 `progress` |
| `addons/godot_vfx/2d/scenario/` | 41 組 Scenario 2D 圖集特效場景（僅 `--2d-all`） | 屬性爆發、傳送門、治療與環境光暈 |
| `addons/godot_vfx/2d/pixel_effects.tscn`、`pixel/pixel_vfx*` | 2D 像素爆發與煙霧著色器（僅 `--2d-all`） | 純像素風爆炸與煙團 |

## 快速接入範例

```gdscript
const SKILL_VFX := preload("res://addons/godot_vfx/2d/skill_vfx/skill_vfx_player.tscn")

var fx := SKILL_VFX.instantiate()
fx.ground_probe = _probe_ground_y  # 可選：(x, ref_y) -> float，預設自動向 layer 1|2 射線貼地
add_child(fx)

fx.play_effect("sword_crescent", player.global_position, facing, 0.75)
fx.play_effect("sword_holy_pillar", player.global_position, facing, 0.80)
fx.play_effect("bow_arrow_rain", player.global_position, facing, 0.80)
fx.play_effect("mage_meteor_fall", target_pos, facing, 0.80)
```

## 設計準則與驗證

- 2D 特效製作鐵律與 Godot 4.7 GLSL 坑點（Bayer 抖動 `step(bay + 0.001, val)`、`fragment()` 禁 `return`、觸地射線貼地、Xvfb 接觸表目視）：見 [VFX_CRAFT_LESSONS.md](VFX_CRAFT_LESSONS.md)。
- 驗證指令：`godot --headless --path prototypes/godot-vfx --script res://tests/test_vfx_2d_skills.gd`
