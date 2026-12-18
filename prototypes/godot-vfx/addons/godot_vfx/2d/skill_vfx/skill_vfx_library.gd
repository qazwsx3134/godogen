extends Node2D
## 18-skill 2D VFX library & choreographed player (6 Sword + 6 Bow + 6 Mage).
## Follows Sprite Fusion's code-as-clay craft (foreshortened elliptical slashes + echo blade +
## tip glints + multi-flicker lightning + ground-bouncing debris/sparks + cooling smoke +
## rising halos & swaying feathers) combined with 00GameDevs procedural GPU shaders.

const SHADER_SLASH := preload("res://addons/godot_vfx/2d/skill_vfx/shaders/vfx_slash_energy.gdshader")
const SHADER_BEAM := preload("res://addons/godot_vfx/2d/skill_vfx/shaders/vfx_beam_pillar.gdshader")
const SHADER_MAGIC := preload("res://addons/godot_vfx/2d/skill_vfx/shaders/vfx_magic_burst.gdshader")
const SHADER_RING := preload("res://addons/godot_vfx/2d/skill_vfx/shaders/vfx_shockwave_ring.gdshader")
const PARTICLE_SCRIPT := preload("res://addons/godot_vfx/2d/skill_vfx/vfx_particle_burst.gd")

const CATALOG: Array[Dictionary] = [
	# --- 劍士 (6) ---
	{"id": "sword_crescent", "role": "劍士", "name": "熾焰半月斬", "core": "fffbe8", "mid": "ff6e1f", "edge": "a81214"},
	{"id": "sword_cyclone", "role": "劍士", "name": "疾風旋風斬", "core": "f2ffff", "mid": "38ebd8", "edge": "0e698a"},
	{"id": "sword_cross_fang", "role": "劍士", "name": "血月雙十字斬", "core": "ffebf2", "mid": "ff2957", "edge": "700626"},
	{"id": "sword_holy_pillar", "role": "劍士", "name": "聖光裁決柱", "core": "fffef2", "mid": "ffd64d", "edge": "c2720c"},
	{"id": "sword_quake_slam", "role": "劍士", "name": "裂地重擊波", "core": "fff4cc", "mid": "ff7824", "edge": "852008"},
	{"id": "sword_phantom_flurry", "role": "劍士", "name": "幻影五連斬", "core": "ebfdff", "mid": "4da8ff", "edge": "1c2b8f"},
	# --- 弓手 (6) ---
	{"id": "bow_gale_pierce", "role": "弓手", "name": "穿林疾風箭", "core": "f2ffec", "mid": "5ee87a", "edge": "147838"},
	{"id": "bow_arrow_rain", "role": "弓手", "name": "翡翠箭雨", "core": "e8fff6", "mid": "42e8b8", "edge": "0c7868"},
	{"id": "bow_phoenix_shot", "role": "弓手", "name": "鳳凰烈焰矢", "core": "fff7d4", "mid": "ff5818", "edge": "a8120a"},
	{"id": "bow_frost_volley", "role": "弓手", "name": "冰霜散射箭", "core": "f0fbff", "mid": "68d4ff", "edge": "1c5cb8"},
	{"id": "bow_thunder_snipe", "role": "弓手", "name": "雷霆狙擊", "core": "fffff2", "mid": "ffea4d", "edge": "4d88ff"},
	{"id": "bow_star_barrage", "role": "弓手", "name": "星流連射", "core": "fff5ff", "mid": "c882ff", "edge": "4c28b8"},
	# --- 法師 (6) ---
	{"id": "mage_arc_lightning", "role": "法師", "name": "雷霆鏈擊", "core": "f5fcff", "mid": "7ac4ff", "edge": "3b35cc"},
	{"id": "mage_meteor_fall", "role": "法師", "name": "隕星天降", "core": "fff3cc", "mid": "ff5518", "edge": "8f0e14"},
	{"id": "mage_frost_nova", "role": "法師", "name": "絕對零度冰爆", "core": "f5fdff", "mid": "5ed8ff", "edge": "1b4db8"},
	{"id": "mage_starfall_cataclysm", "role": "法師", "name": "星紋天災", "core": "fff0fc", "mid": "e066ff", "edge": "4f1cb8"},
	{"id": "mage_void_vortex", "role": "法師", "name": "虛空黑洞", "core": "f2dbff", "mid": "9d38ff", "edge": "2e0866"},
	{"id": "mage_prism_beam", "role": "法師", "name": "稜鏡魔導砲", "core": "ffffff", "mid": "ff88ee", "edge": "4488ff"},
]

const SKILL_MAP := {
	"power_strike": ["sword_crescent", "sword_quake_slam"],
	"cleave": ["sword_cyclone", "sword_quake_slam"],
	"twin_slash": ["sword_cross_fang", "sword_phantom_flurry"],
	"holy_smite": ["sword_holy_pillar", "sword_quake_slam"],
	"piercing_arrow": ["bow_gale_pierce", "bow_thunder_snipe"],
	"wind_volley": ["bow_arrow_rain", "bow_phoenix_shot"],
	"arc_bolt": ["mage_arc_lightning", "mage_meteor_fall"],
	"starfall_burst": ["mage_starfall_cataclysm", "mage_void_vortex"],
}

## Optional custom ground resolver `(x: float, ref_y: float) -> float`.
## When unset, queries World2D terrain/platform layers (1 | 2), then falls back to `default_ground_y` or `ref_y`.
var ground_probe: Callable = Callable()
var default_ground_y := NAN
var _serial := 1


static func info(id: String) -> Dictionary:
	for entry in CATALOG:
		if entry.id == id:
			return entry
	return CATALOG[0]


## Resolves the VFX id and scale for any character combo step or active skill across Sword/Bow/Mage.
static func vfx_for_attack(skill_id: String, combo_slot := 0, delivery := 0, variant := 0) -> Dictionary:
	if SKILL_MAP.has(skill_id):
		var list: Array = SKILL_MAP[skill_id]
		var pick: String = list[posmod(variant, list.size())]
		return {"id": pick, "scale": 0.78}
	# Basic 3-step combo across all 3 weapon families (0=Blade, 1=Arrow, 2=Spell).
	if delivery == 1:
		var bow_combo := ["bow_gale_pierce", "bow_frost_volley", "bow_star_barrage"]
		return {"id": bow_combo[clampi(combo_slot, 0, 2)], "scale": 0.50 if combo_slot < 2 else 0.72}
	if delivery == 2:
		var mage_combo := ["mage_frost_nova", "mage_void_vortex", "mage_prism_beam"]
		return {"id": mage_combo[clampi(combo_slot, 0, 2)], "scale": 0.48 if combo_slot < 2 else 0.74}
	var sword_combo := ["sword_crescent", "sword_cross_fang", "sword_phantom_flurry"]
	return {"id": sword_combo[clampi(combo_slot, 0, 2)], "scale": 0.52 if combo_slot < 2 else 0.72}


static func vfx_for_skill(skill_id: String, combo_slot := 0, delivery := 0) -> String:
	return String(vfx_for_attack(skill_id, combo_slot, delivery, 0).id)


## Finds the ground/platform surface Y directly below `(x, ref_y)` so ground-touching VFX never float.
func ground_at(x: float, ref_y: float) -> float:
	if ground_probe.is_valid():
		return float(ground_probe.call(x, ref_y))
	if is_inside_tree() and get_world_2d() != null:
		var query := PhysicsRayQueryParameters2D.create(Vector2(x, ref_y - 20.0), Vector2(x, ref_y + 360.0), 3)
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			return float(hit.position.y)
	if not is_nan(default_ground_y):
		return default_ground_y
	return ref_y


func clear() -> void:
	for child in get_children():
		child.queue_free()


## Plays any of the 18 named effects at `at` (character/impact world coordinates) facing `dir` (-1 left, +1 right).
func play_effect(id: String, at: Vector2, dir := 1.0, scale_mult := 1.0) -> void:
	_serial += 1
	var entry := info(id)
	var core := Color(entry.core)
	var mid := Color(entry.mid)
	var edge := Color(entry.edge)
	var s := scale_mult

	match id:
		# ==================== 劍士 (6) ====================
		"sword_crescent":
			var c := at + Vector2(dir * 18 * s, -16 * s)
			var gy := ground_at(c.x + dir * 40 * s, at.y)
			_spawn_slash(c, dir, -0.34, Vector2(168, 148) * s, core, mid, edge, 0.34, 1.52, 0.30, 0.60, 0.0)
			_spawn_slash(c, dir, -0.34, Vector2(134, 118) * s, mid, edge, edge, 0.28, 1.42, 0.18, 0.60, 0.0, 0.02)
			_spawn_particles(c + Vector2(dir * 52 * s, 14 * s), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.24, 0.24), 0.0, s * 1.1, Vector2.ZERO, INF, 0.04)
			var sp_at := c + Vector2(dir * 48 * s, 10 * s)
			_spawn_particles(sp_at, "spark", 24, core, mid, dir, 0.9, Vector2(120, 290) * s, Vector2(0.22, 0.48), 260.0, s, Vector2(14, 10), maxf(2.0, gy - sp_at.y), 0.05)
			_spawn_particles(c + Vector2(dir * 26 * s, 0), "ember", 18, core, edge, dir, 1.8, Vector2(45, 130) * s, Vector2(0.32, 0.64), -55.0, s, Vector2(28, 16))

		"sword_cyclone":
			var c := at + Vector2(dir * 24 * s, -18 * s)
			var gy := ground_at(c.x, at.y)
			_spawn_slash(c, dir, -0.22, Vector2(236, 175) * s, core, mid, edge, 0.34, 1.62, 0.28, 0.56, 1.0)
			_spawn_slash(c + Vector2(0, 6 * s), dir, 0.24, Vector2(212, 152) * s, core, mid, edge, 0.30, 1.60, 0.22, 0.58, 0.0, 0.08)
			_spawn_ring(Vector2(c.x, gy - 2.0), Vector2(195, 58) * s, core, mid, 0.34, 0.13)
			_spawn_particles(c + Vector2(dir * 32 * s, 0), "feather", 16, core, mid, dir, 1.6, Vector2(95, 220) * s, Vector2(0.35, 0.68), -15.0, s, Vector2(36, 18), maxf(2.0, gy - c.y))
			_spawn_particles(c + Vector2(dir * 42 * s, 0), "spark", 22, core, mid, dir, 1.4, Vector2(130, 280) * s, Vector2(0.20, 0.44), 190.0, s, Vector2(28, 14), maxf(2.0, gy - c.y))

		"sword_cross_fang":
			var c := at + Vector2(dir * 22 * s, -18 * s)
			var gy := ground_at(c.x + dir * 30 * s, at.y)
			_spawn_slash(c, dir, -0.58, Vector2(182, 150) * s, core, mid, edge, 0.28, 1.38, 0.26, 0.62, 1.0)
			_spawn_slash(c + Vector2(dir * 4 * s, 4 * s), dir, 0.56, Vector2(190, 156) * s, core, mid, edge, 0.30, 1.38, 0.26, 0.62, 1.0, 0.09)
			_spawn_particles(c + Vector2(dir * 38 * s, 0), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.26, 0.26), 0.0, s * 1.3, Vector2.ZERO, INF, 0.09)
			_spawn_ring(c + Vector2(dir * 32 * s, 0), Vector2(98, 98) * s, core, mid, 0.24, 0.16, 0.09)
			_spawn_particles(c + Vector2(dir * 30 * s, 0), "spark", 28, core, mid, dir, 1.5, Vector2(130, 310) * s, Vector2(0.20, 0.44), 240.0, s, Vector2(16, 12), maxf(2.0, gy - c.y))

		"sword_holy_pillar":
			var tx := at.x + dir * 46 * s
			var target := Vector2(tx, ground_at(tx, at.y))
			_spawn_particles(target + Vector2(0, -14 * s), "inward", 18, core, mid, 0.0, PI, Vector2(85, 160) * s, Vector2(0.22, 0.32), 0.0, s)
			_spawn_magic(target + Vector2(0, -2), Vector2(165, 52) * s, 1, core, mid, edge, 0.72)
			_spawn_beam(target + Vector2(0, -118 * s), -PI * 0.5, Vector2(236, 108) * s, 0, core, mid, edge, 0.58, 0.44, 0.08)
			_spawn_ring(target + Vector2(0, -3), Vector2(205, 56) * s, core, mid, 0.40, 0.16, 0.09)
			_spawn_ring(target + Vector2(0, -3), Vector2(145, 42) * s, core, mid, 0.36, 0.12, 0.18)
			_spawn_particles(target + Vector2(0, -14 * s), "star", 36, core, mid, 0.0, PI, Vector2(75, 220) * s, Vector2(0.36, 0.76), -95.0, s, Vector2(36, 22), INF, 0.09)
			_spawn_particles(target + Vector2(0, -96 * s), "feather", 10, core, mid, 0.0, PI, Vector2(20, 44) * s, Vector2(0.85, 1.35), 0.0, s, Vector2(56, 28), 96.0 * s, 0.12)

		"sword_quake_slam":
			var tx := at.x + dir * 42 * s
			var target := Vector2(tx, ground_at(tx, at.y))
			_spawn_magic(target + Vector2(0, -14 * s), Vector2(188, 136) * s, 0, core, mid, edge, 0.44)
			_spawn_ring(target + Vector2(0, -2), Vector2(240, 62) * s, core, mid, 0.38, 0.18)
			_spawn_ring(target + Vector2(0, -2), Vector2(165, 44) * s, core, edge, 0.32, 0.14, 0.08)
			_spawn_particles(target + Vector2(0, -8 * s), "shard", 24, core, mid, 0.0, PI, Vector2(115, 275) * s, Vector2(0.38, 0.76), 440.0, s, Vector2(36, 6), 8.0 * s)
			_spawn_particles(target + Vector2(0, -6 * s), "spark", 28, core, mid, 0.0, PI, Vector2(120, 290) * s, Vector2(0.24, 0.52), 340.0, s, Vector2(28, 6), 6.0 * s)
			_spawn_particles(target + Vector2(0, -8 * s), "smoke", 12, core, edge, 0.0, PI, Vector2(24, 58) * s, Vector2(0.55, 0.95), -25.0, s * 1.25, Vector2(40, 8))

		"sword_phantom_flurry":
			var gy := ground_at(at.x + dir * 38 * s, at.y)
			var angles: Array[float] = [-0.68, 0.58, -0.26, 0.72, 0.0]
			for i in angles.size():
				var off := Vector2(dir * (18.0 + i * 11.0) * s, -16.0 * s + (i % 2 - 0.5) * 14.0)
				_spawn_slash(at + off, dir, angles[i], Vector2(148, 122) * s, core, mid, edge, 0.22, 1.32, 0.22, 0.62, 0.0, i * 0.05)
				if i == angles.size() - 1:
					_spawn_particles(at + off + Vector2(dir * 38 * s, 0), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.24, 0.24), 0.0, s * 1.2, Vector2.ZERO, INF, i * 0.05 + 0.03)
			var p_at := at + Vector2(dir * 38 * s, -16 * s)
			_spawn_particles(p_at, "star", 22, core, mid, dir, 1.4, Vector2(95, 230) * s, Vector2(0.26, 0.56), 30.0, s, Vector2(28, 16))
			_spawn_particles(p_at, "spark", 20, core, mid, dir, 1.3, Vector2(120, 260) * s, Vector2(0.20, 0.42), 200.0, s, Vector2(24, 14), maxf(2.0, gy - p_at.y))

		# ==================== 弓手 (6) ====================
		"bow_gale_pierce":
			var b_at := at + Vector2(dir * 98 * s, -18 * s)
			var gy := ground_at(b_at.x, at.y)
			_spawn_particles(at + Vector2(dir * 18 * s, -18 * s), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.20, 0.20), 0.0, s, Vector2.ZERO)
			_spawn_beam(b_at, 0.0 if dir > 0.0 else PI, Vector2(220, 48) * s, 0, core, mid, edge, 0.34, 0.36)
			_spawn_ring(at + Vector2(dir * 28 * s, -18 * s), Vector2(32, 68) * s, core, mid, 0.24, 0.18)
			_spawn_ring(at + Vector2(dir * 92 * s, -18 * s), Vector2(38, 78) * s, core, mid, 0.26, 0.14, 0.05)
			_spawn_particles(b_at, "feather", 18, core, mid, dir, 0.55, Vector2(130, 260) * s, Vector2(0.32, 0.62), 15.0, s, Vector2(72, 12), maxf(2.0, gy - b_at.y))
			_spawn_particles(b_at, "spark", 22, core, mid, dir, 0.50, Vector2(140, 310) * s, Vector2(0.20, 0.42), 180.0, s, Vector2(76, 10), maxf(2.0, gy - b_at.y))

		"bow_arrow_rain":
			# Each of the 6 arrows snaps independently to the real platform/ground beneath its X!
			var cx := at.x + dir * 74 * s
			var center_gy := ground_at(cx, at.y)
			for i in 6:
				var lx := cx + (i - 2.5) * 27.0 * s
				var ly := ground_at(lx, at.y)
				var dly := i * 0.045
				var land := Vector2(lx, ly - 2.0)
				_spawn_beam(land + Vector2(-dir * 26 * s, -76 * s), (1.22 if dir > 0.0 else PI - 1.22), Vector2(158, 28) * s, 0, core, mid, edge, 0.26, 0.32, dly)
				_spawn_ring(land, Vector2(62, 24) * s, core, mid, 0.26, 0.16, dly + 0.06)
			_spawn_particles(Vector2(cx, center_gy - 10 * s), "star", 24, core, mid, 0.0, PI, Vector2(70, 175) * s, Vector2(0.30, 0.58), 140.0, s, Vector2(76, 10))
			_spawn_particles(Vector2(cx, center_gy - 6 * s), "spark", 28, core, mid, 0.0, PI, Vector2(110, 240) * s, Vector2(0.22, 0.46), 280.0, s, Vector2(74, 8), 6.0 * s)

		"bow_phoenix_shot":
			var b_at := at + Vector2(dir * 106 * s, -20 * s)
			_spawn_beam(b_at, 0.0 if dir > 0.0 else PI, Vector2(238, 72) * s, 0, core, mid, edge, 0.40, 0.42)
			_spawn_slash(at + Vector2(dir * 54 * s, -20 * s), dir, 0.0, Vector2(138, 128) * s, core, mid, edge, 0.32, 1.48, 0.28, 0.62, 1.0, 0.03)
			_spawn_magic(at + Vector2(dir * 154 * s, -20 * s), Vector2(130, 130) * s, 0, core, mid, edge, 0.38, 0.09)
			_spawn_particles(b_at, "ember", 30, core, mid, dir, 0.85, Vector2(85, 230) * s, Vector2(0.34, 0.68), -55.0, s, Vector2(80, 16))
			_spawn_particles(at + Vector2(dir * 140 * s, -16 * s), "smoke", 10, core, edge, 0.0, PI, Vector2(20, 48) * s, Vector2(0.45, 0.82), -20.0, s, Vector2(24, 12), INF, 0.10)

		"bow_frost_volley":
			var fan: Array[float] = [-0.34, -0.17, 0.0, 0.17, 0.34]
			var base_a := 0.0 if dir > 0.0 else PI
			for i in fan.size():
				var a: float = base_a + fan[i] * dir
				var b_pos := at + Vector2(0, -18 * s) + Vector2.from_angle(a) * 80.0 * s
				_spawn_beam(b_pos, a, Vector2(156, 28) * s, 0, core, mid, edge, 0.30, 0.30, i * 0.025)
			var burst_at := at + Vector2(dir * 96 * s, -18 * s)
			var gy := ground_at(burst_at.x, at.y)
			_spawn_magic(burst_at, Vector2(124, 124) * s, 2, core, mid, edge, 0.42, 0.07)
			_spawn_particles(at + Vector2(dir * 86 * s, -18 * s), "shard", 26, core, mid, dir, 0.95, Vector2(115, 250) * s, Vector2(0.32, 0.64), 240.0, s, Vector2(36, 22), maxf(2.0, gy - burst_at.y))

		"bow_thunder_snipe":
			var b_at := at + Vector2(dir * 128 * s, -18 * s)
			var gy := ground_at(b_at.x, at.y)
			_spawn_particles(at + Vector2(dir * 16 * s, -18 * s), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.24, 0.24), 0.0, s * 1.2, Vector2.ZERO)
			_spawn_ring(at + Vector2(dir * 18 * s, -18 * s), Vector2(46, 46) * s, core, mid, 0.20, 0.20)
			_spawn_beam(b_at, 0.0 if dir > 0.0 else PI, Vector2(268, 68) * s, 1, core, mid, edge, 0.38, 0.44, 0.04)
			_spawn_beam(b_at, 0.0 if dir > 0.0 else PI, Vector2(268, 34) * s, 0, core, mid, edge, 0.24, 0.22, 0.04)
			_spawn_particles(b_at, "spark", 32, core, mid, dir, 0.95, Vector2(140, 320) * s, Vector2(0.20, 0.44), 190.0, s, Vector2(96, 12), maxf(2.0, gy - b_at.y))

		"bow_star_barrage":
			for w in 3:
				var dly := w * 0.075
				var y_off := (w - 1) * 14.0
				var b_at := at + Vector2(dir * (84 + w * 14) * s, -18 * s + y_off)
				_spawn_beam(b_at, 0.0 if dir > 0.0 else PI, Vector2(192, 36) * s, 0, core, mid, edge, 0.26, 0.30, dly)
				_spawn_ring(at + Vector2(dir * (118 + w * 14) * s, -18 * s + y_off), Vector2(74, 74) * s, core, mid, 0.26, 0.15, dly + 0.05)
				_spawn_particles(at + Vector2(dir * (118 + w * 14) * s, -18 * s + y_off), "glint", 1, core, mid, dir, 0.0, Vector2.ZERO, Vector2(0.22, 0.22), 0.0, s, Vector2.ZERO, INF, dly + 0.05)
			_spawn_particles(at + Vector2(dir * 98 * s, -18 * s), "star", 28, core, mid, dir, 1.0, Vector2(95, 220) * s, Vector2(0.30, 0.60), -15.0, s, Vector2(64, 18))

		# ==================== 法師 (6) ====================
		"mage_arc_lightning":
			var tx := at.x + dir * 80 * s
			var target := Vector2(tx, ground_at(tx, at.y))
			_spawn_beam(target + Vector2(0, -112 * s), PI * 0.5, Vector2(228, 96) * s, 1, core, mid, edge, 0.44, 0.48)
			_spawn_beam(target + Vector2(dir * 18 * s, -108 * s), PI * 0.5 + 0.14, Vector2(218, 66) * s, 1, core, mid, edge, 0.34, 0.38, 0.08)
			_spawn_ring(target + Vector2(0, -3), Vector2(148, 46) * s, core, mid, 0.34, 0.16, 0.03)
			_spawn_particles(target + Vector2(0, -10 * s), "glint", 1, core, mid, 0.0, 0.0, Vector2.ZERO, Vector2(0.26, 0.26), 0.0, s * 1.4, Vector2.ZERO, INF, 0.02)
			_spawn_particles(target + Vector2(0, -8 * s), "spark", 38, core, mid, 0.0, PI, Vector2(130, 320) * s, Vector2(0.24, 0.54), 320.0, s, Vector2(24, 8), 8.0 * s)
			_spawn_particles(target + Vector2(0, -8 * s), "smoke", 8, core, edge, 0.0, PI, Vector2(16, 38) * s, Vector2(0.55, 0.95), -24.0, s, Vector2(24, 6))

		"mage_meteor_fall":
			var tx := at.x + dir * 88 * s
			var target := Vector2(tx, ground_at(tx, at.y) - 2.0)
			_spawn_beam(target + Vector2(-dir * 48 * s, -100 * s), (1.08 if dir > 0.0 else PI - 1.08), Vector2(228, 68) * s, 0, core, mid, edge, 0.34, 0.44)
			_spawn_magic(target + Vector2(0, -18 * s), Vector2(210, 185) * s, 0, core, mid, edge, 0.56, 0.07)
			_spawn_ring(target, Vector2(248, 72) * s, core, mid, 0.42, 0.18, 0.09)
			_spawn_particles(target + Vector2(0, -12 * s), "shard", 24, core, edge, 0.0, PI, Vector2(110, 275) * s, Vector2(0.40, 0.78), 440.0, s, Vector2(28, 8), 12.0 * s, 0.08)
			_spawn_particles(target + Vector2(0, -14 * s), "ember", 34, core, mid, 0.0, PI, Vector2(90, 250) * s, Vector2(0.38, 0.78), -45.0, s, Vector2(40, 16), INF, 0.08)
			_spawn_particles(target + Vector2(0, -10 * s), "smoke", 14, core, edge, 0.0, PI, Vector2(22, 54) * s, Vector2(0.60, 1.05), -28.0, s * 1.3, Vector2(42, 10), INF, 0.10)

		"mage_frost_nova":
			var tx := at.x + dir * 62 * s
			var gy := ground_at(tx, at.y)
			var center := Vector2(tx, gy - 16 * s)
			_spawn_magic(center, Vector2(208, 208) * s, 2, core, mid, edge, 0.54)
			_spawn_ring(Vector2(tx, gy - 3.0), Vector2(230, 66) * s, core, mid, 0.38, 0.14)
			_spawn_particles(center, "shard", 30, core, mid, 0.0, PI, Vector2(105, 250) * s, Vector2(0.36, 0.72), 260.0, s, Vector2(24, 16), 16.0 * s)
			_spawn_particles(center, "star", 20, core, mid, 0.0, PI, Vector2(48, 130) * s, Vector2(0.38, 0.72), -35.0, s, Vector2(44, 24))

		"mage_starfall_cataclysm":
			var cx := at.x + dir * 84 * s
			var c_gy := ground_at(cx, at.y)
			_spawn_magic(Vector2(cx, c_gy - 2.0), Vector2(224, 72) * s, 1, core, mid, edge, 0.74)
			for i in 3:
				var px := cx + (i - 1) * 46.0 * s
				var py := ground_at(px, at.y)
				var dly := 0.05 + i * 0.08
				_spawn_beam(Vector2(px, py - 114 * s), -PI * 0.5, Vector2(228, 66) * s, 2, core, mid, edge, 0.46, 0.38, dly)
				_spawn_ring(Vector2(px, py - 2.0), Vector2(115, 38) * s, core, mid, 0.32, 0.16, dly + 0.05)
			_spawn_particles(Vector2(cx, c_gy - 18 * s), "star", 36, core, mid, 0.0, PI, Vector2(75, 210) * s, Vector2(0.38, 0.78), -45.0, s, Vector2(68, 24))
			_spawn_particles(Vector2(cx, c_gy - 8 * s), "spark", 24, core, mid, 0.0, PI, Vector2(110, 260) * s, Vector2(0.24, 0.48), 260.0, s, Vector2(56, 10), 8.0 * s, 0.10)

		"mage_void_vortex":
			var center := at + Vector2(dir * 78 * s, -24 * s)
			var gy := ground_at(center.x, at.y)
			_spawn_magic(center, Vector2(198, 198) * s, 3, core, mid, edge, 0.68)
			_spawn_particles(center, "inward", 30, core, mid, 0.0, PI, Vector2(105, 195) * s, Vector2(0.30, 0.50), 0.0, s)
			_spawn_ring(center, Vector2(205, 205) * s, core, mid, 0.34, 0.16, 0.38)
			_spawn_particles(center, "glint", 1, core, mid, 0.0, 0.0, Vector2.ZERO, Vector2(0.28, 0.28), 0.0, s * 1.4, Vector2.ZERO, INF, 0.38)
			_spawn_particles(center, "spark", 28, core, mid, 0.0, PI, Vector2(125, 280) * s, Vector2(0.24, 0.48), 90.0, s, Vector2(14, 14), maxf(2.0, gy - center.y), 0.38)

		"mage_prism_beam":
			var origin := at + Vector2(dir * 16 * s, -20 * s)
			var gy := ground_at(origin.x + dir * 124 * s, at.y)
			_spawn_magic(origin, Vector2(82, 82) * s, 1, core, mid, edge, 0.54)
			_spawn_beam(origin + Vector2(dir * 140 * s, 0), 0.0 if dir > 0.0 else PI, Vector2(290, 88) * s, 2, core, mid, edge, 0.54, 0.48, 0.05)
			_spawn_ring(origin + Vector2(dir * 20 * s, 0), Vector2(38, 98) * s, core, mid, 0.32, 0.18, 0.06)
			_spawn_particles(origin + Vector2(dir * 124 * s, 0), "star", 34, core, mid, dir, 0.75, Vector2(115, 270) * s, Vector2(0.30, 0.62), -10.0, s, Vector2(110, 22))
			_spawn_particles(origin + Vector2(dir * 124 * s, 0), "spark", 26, core, mid, dir, 0.65, Vector2(130, 290) * s, Vector2(0.22, 0.44), 160.0, s, Vector2(105, 18), maxf(2.0, gy - origin.y))


func _spawn_slash(at: Vector2, dir: float, angle: float, size: Vector2, core: Color, mid: Color, edge: Color,
		duration: float, half_angle: float, arc_width: float, squash: float, double_blade: float, delay := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SLASH
	mat.set_shader_parameter(&"color_core", core)
	mat.set_shader_parameter(&"color_mid", mid)
	mat.set_shader_parameter(&"color_edge", edge)
	mat.set_shader_parameter(&"progress", 0.0)
	mat.set_shader_parameter(&"half_angle", half_angle)
	mat.set_shader_parameter(&"arc_width", arc_width)
	mat.set_shader_parameter(&"squash", squash)
	mat.set_shader_parameter(&"double_blade", double_blade)
	_spawn_quad(at, size, angle * dir, Vector2(dir, 1.0), mat, duration, delay)


func _spawn_beam(at: Vector2, rot: float, size: Vector2, mode: int, core: Color, mid: Color, edge: Color,
		duration: float, beam_width: float, delay := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_BEAM
	mat.set_shader_parameter(&"mode", mode)
	mat.set_shader_parameter(&"color_core", core)
	mat.set_shader_parameter(&"color_mid", mid)
	mat.set_shader_parameter(&"color_edge", edge)
	mat.set_shader_parameter(&"progress", 0.0)
	mat.set_shader_parameter(&"beam_width", beam_width)
	mat.set_shader_parameter(&"bolt_seed", float((_serial * 17 + mode * 31) % 97) + 1.0)
	_spawn_quad(at, size, rot, Vector2.ONE, mat, duration, delay)


func _spawn_magic(at: Vector2, size: Vector2, mode: int, core: Color, mid: Color, edge: Color,
		duration: float, delay := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_MAGIC
	mat.set_shader_parameter(&"mode", mode)
	mat.set_shader_parameter(&"color_core", core)
	mat.set_shader_parameter(&"color_mid", mid)
	mat.set_shader_parameter(&"color_edge", edge)
	mat.set_shader_parameter(&"progress", 0.0)
	_spawn_quad(at, size, 0.0, Vector2.ONE, mat, duration, delay)


func _spawn_ring(at: Vector2, size: Vector2, core: Color, mid: Color, duration: float,
		thickness := 0.14, delay := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_RING
	mat.set_shader_parameter(&"color_core", core)
	mat.set_shader_parameter(&"color_mid", mid)
	mat.set_shader_parameter(&"progress", 0.0)
	mat.set_shader_parameter(&"thickness", thickness)
	_spawn_quad(at, size, 0.0, Vector2.ONE, mat, duration, delay)


func _spawn_quad(at: Vector2, size: Vector2, rot: float, sc: Vector2, mat: ShaderMaterial,
		duration: float, delay: float) -> void:
	var mesh_node := MeshInstance2D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mesh_node.mesh = quad
	mesh_node.material = mat
	mesh_node.global_position = at
	mesh_node.rotation = rot
	mesh_node.scale = sc
	mesh_node.visible = delay <= 0.0
	add_child(mesh_node)
	var tw := mesh_node.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_callback(mesh_node.show)
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"progress", v), 0.0, 1.0, duration)
	tw.tween_callback(mesh_node.queue_free)


func _spawn_particles(at: Vector2, kind: String, count: int, core: Color, mid: Color, dir: float,
		spread: float, speed_range: Vector2, life_range: Vector2, gravity: float,
		size_scale: float, origin_spread := Vector2(8.0, 8.0), ground_y := INF, delay := 0.0) -> void:
	var emit := func():
		var burst: Node2D = PARTICLE_SCRIPT.new()
		burst.global_position = at
		add_child(burst)
		burst.setup(_serial * 131 + count * 17, kind, count, core, mid, dir, spread, speed_range, life_range, gravity, size_scale, origin_spread, ground_y)
	if delay <= 0.0:
		emit.call()
	else:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(emit)
