extends Node3D
## Layered 3D Gem Aura & Radial Laser Beams controller (inspired by vfx.lab layers + VFEZ-godot shaders).
## Shoots crisp 3D laser-like light shafts radiating outward in all directions around the gem,
## scaling beam count, length, thickness, brightness, halo rings, and sparkles by rarity tier:
##   Tier 1 (Uncommon) -> 4 subtle warm laser glints
##   Tier 2 (Rare)     -> 8 crisp radiating laser beams + halo + sparkles
##   Tier 3 (Epic)     -> 12 longer, brighter laser beams + dual coronas + ribbon
##   Tier 4 (Unique)   -> 16 blazing 7-color prismatic laser beams radiating in all directions

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

@export_range(0.4, 3.0, 0.05) var base_halo_scale := 1.0
@export_range(0.0, 5.0, 0.1) var spin_speed := 0.85
@export_range(0.0, 4.0, 0.05) var light_energy_scale := 1.0

@onready var core_halo: MeshInstance3D = %CoreHalo
@onready var starburst_ring: MeshInstance3D = %StarburstRing
@onready var outer_corona: MeshInstance3D = %OuterCorona
@onready var prism_ribbon: MeshInstance3D = %PrismRibbon
@onready var radial_beams: Node3D = %RadialBeams
@onready var sparkles: CPUParticles3D = %Sparkles
@onready var aura_light: OmniLight3D = %AuraLight

var active_tier := 0
var active_beam_count := 0
var is_prismatic := false
var is_active := false
var active_tint := Color.WHITE
var _elapsed := 0.0
var _pop_tween: Tween
var _halo_mat: ShaderMaterial
var _star_mat: ShaderMaterial
var _corona_mat: ShaderMaterial
var _ribbon_mat: ShaderMaterial
var _beam_pivots: Array[Node3D] = []
var _beam_mats: Array[ShaderMaterial] = []
var _beam_base_lengths: Array[float] = []
var _beam_base_widths: Array[float] = []
var _preview_mode := false


func _ready() -> void:
	_ensure_unique_materials()
	hide()


func _ensure_unique_materials() -> void:
	if _halo_mat != null:
		return
	_halo_mat = Vfez.halo_billboard_material(Color("c07dff"), 2, false)
	_star_mat = Vfez.aura_material(Color("c07dff"), 2, false)
	_corona_mat = Vfez.aura_material(Color("ffcf6e"), 3, false)
	_ribbon_mat = Vfez.aura_material(Color("ffffff"), 4, true)
	core_halo.material_override = _halo_mat
	starburst_ring.material_override = _star_mat
	outer_corona.material_override = _corona_mat
	prism_ribbon.material_override = _ribbon_mat

	_beam_pivots.clear()
	_beam_mats.clear()
	_beam_base_lengths.clear()
	_beam_base_widths.clear()
	var total := radial_beams.get_child_count()
	for i in total:
		var pivot := radial_beams.get_child(i) as Node3D
		var ray := pivot.get_node("Ray") as MeshInstance3D
		var mat := Vfez.laser_ray_material(Color("c07dff"), 2, false, float(i) / float(maxi(1, total)))
		ray.material_override = mat
		_beam_pivots.append(pivot)
		_beam_mats.append(mat)
		_beam_base_lengths.append(1.0)
		_beam_base_widths.append(1.0)


func _process(delta: float) -> void:
	if not is_active:
		return
	_elapsed += delta
	var speed_mult := 0.65 + float(active_tier) * 0.28
	starburst_ring.rotation.y += delta * spin_speed * speed_mult
	radial_beams.rotation.y += delta * spin_speed * (0.28 + float(active_tier) * 0.08)
	for i in active_beam_count:
		if i >= _beam_pivots.size():
			break
		var pivot := _beam_pivots[i]
		var breath := 1.0 + 0.14 * sin(_elapsed * 3.8 + float(i) * 1.17)
		var w := _beam_base_widths[i]
		pivot.scale = Vector3(w, _beam_base_lengths[i] * breath, w)
	if outer_corona.visible:
		outer_corona.rotation.y -= delta * spin_speed * speed_mult * 0.72
		outer_corona.rotation.z = sin(_elapsed * 1.4) * 0.16
	if prism_ribbon.visible:
		prism_ribbon.rotation.y += delta * spin_speed * 1.35
		prism_ribbon.rotation.x = 0.52 + sin(_elapsed * 1.9) * 0.24
	if is_prismatic:
		var hue := fposmod(_elapsed * 0.35, 1.0)
		aura_light.light_color = Color.from_hsv(hue, 0.58, 1.0)


func play_tier(tier: int, tint: Color, prismatic: bool = false, preview_mode: bool = false) -> void:
	_ensure_unique_materials()
	if tier <= 0:
		stop_aura()
		return
	active_tier = clampi(tier, 1, 4)
	is_prismatic = prismatic or active_tier >= 4
	active_tint = tint
	is_active = true
	_preview_mode = preview_mode
	_elapsed = 0.0
	show()

	var preview_mult := 0.58 if preview_mode else 1.0
	var tier_f := float(active_tier)
	var scale_mult := base_halo_scale * (0.72 + tier_f * 0.28) * (0.72 if preview_mode else 1.0)

	# Layer 1: Camera-facing bright core halo
	_halo_mat.set_shader_parameter(&"tint_color", tint)
	_halo_mat.set_shader_parameter(&"intensity", (1.25 + tier_f * 0.55) * preview_mult)
	_halo_mat.set_shader_parameter(&"opacity", clampf((0.48 + tier_f * 0.14) * preview_mult, 0.0, 0.96))
	_halo_mat.set_shader_parameter(&"ray_count", float(4 + active_tier * 3))
	_halo_mat.set_shader_parameter(&"ray_strength", 0.22 + tier_f * 0.22)
	_halo_mat.set_shader_parameter(&"prismatic_mix", 1.0 if is_prismatic else 0.0)
	_halo_mat.set_shader_parameter(&"visibility_scale", 1.0)
	core_halo.scale = Vector3.ONE * scale_mult
	core_halo.show()

	# Layer 2: 3D Radiating Laser Beams shooting outward in all directions!
	var beam_counts := [0, 4, 8, 12, 16]
	var desired_beams: int = beam_counts[active_tier]
	if preview_mode:
		desired_beams = mini(desired_beams, 6 if active_tier >= 3 else 4)
	active_beam_count = mini(desired_beams, _beam_pivots.size())
	radial_beams.visible = active_beam_count > 0

	var base_len := (0.95 + tier_f * 0.85) * base_halo_scale * (0.48 if preview_mode else 1.0)
	var base_wid := (0.55 + tier_f * 0.22) * base_halo_scale * (0.62 if preview_mode else 1.0)
	for i in _beam_pivots.size():
		var pivot := _beam_pivots[i]
		var enabled := i < active_beam_count
		pivot.visible = enabled
		if not enabled:
			continue
		var variance := 0.82 + 0.34 * fposmod(float(i) * 0.6180339, 1.0)
		var ray_len := base_len * variance
		var ray_wid := base_wid * (0.85 + 0.3 * float(i % 2))
		_beam_base_lengths[i] = ray_len
		_beam_base_widths[i] = ray_wid
		pivot.scale = Vector3(ray_wid, ray_len, ray_wid)
		var mat := _beam_mats[i]
		mat.set_shader_parameter(&"beam_color", tint)
		mat.set_shader_parameter(&"intensity", (1.9 + tier_f * 0.72) * (0.72 if preview_mode else 1.0))
		mat.set_shader_parameter(&"opacity", clampf(0.68 + tier_f * 0.08, 0.0, 0.98))
		mat.set_shader_parameter(&"pulse_speed", 4.4 + tier_f * 1.15)
		mat.set_shader_parameter(&"prismatic_mix", 1.0 if is_prismatic else 0.0)
		mat.set_shader_parameter(&"hue_offset", float(i) / float(maxi(1, active_beam_count)))
		mat.set_shader_parameter(&"visibility_scale", 1.0)

	# Layer 3: Rotating ground starburst ring
	starburst_ring.visible = active_tier >= 1 and not preview_mode
	_star_mat.set_shader_parameter(&"tint_color", tint)
	_star_mat.set_shader_parameter(&"intensity", 1.05 + tier_f * 0.48)
	_star_mat.set_shader_parameter(&"opacity", clampf(0.35 + tier_f * 0.16, 0.0, 0.95))
	_star_mat.set_shader_parameter(&"ray_count", float(6 + active_tier * 2))
	_star_mat.set_shader_parameter(&"ray_strength", 0.36 + tier_f * 0.2)
	_star_mat.set_shader_parameter(&"ring_strength", 0.42 + tier_f * 0.18)
	_star_mat.set_shader_parameter(&"prismatic_mix", 1.0 if is_prismatic else 0.0)
	starburst_ring.scale = Vector3.ONE * (scale_mult * 1.15)

	# Layer 4: Counter-rotating outer corona (Tier >= 3: Epic Rare & Unique)
	outer_corona.visible = active_tier >= 3 and not preview_mode
	if outer_corona.visible:
		_corona_mat.set_shader_parameter(&"tint_color", tint.lightened(0.22))
		_corona_mat.set_shader_parameter(&"intensity", 1.65 + tier_f * 0.35)
		_corona_mat.set_shader_parameter(&"opacity", 0.88)
		_corona_mat.set_shader_parameter(&"ray_count", float(10 + active_tier * 2))
		_corona_mat.set_shader_parameter(&"ray_strength", 0.88)
		_corona_mat.set_shader_parameter(&"ring_radius", 0.72)
		_corona_mat.set_shader_parameter(&"ring_width", 0.10)
		_corona_mat.set_shader_parameter(&"ring_strength", 0.95)
		_corona_mat.set_shader_parameter(&"prismatic_mix", 1.0 if is_prismatic else 0.0)
		outer_corona.scale = Vector3.ONE * (scale_mult * 1.48)

	# Layer 5: Tilted orbiting prismatic ribbon ring (Tier >= 3 & Unique)
	prism_ribbon.visible = (active_tier >= 3 or is_prismatic) and not preview_mode
	if prism_ribbon.visible:
		_ribbon_mat.set_shader_parameter(&"tint_color", tint.lightened(0.3))
		_ribbon_mat.set_shader_parameter(&"intensity", 2.4 if is_prismatic else 1.8)
		_ribbon_mat.set_shader_parameter(&"opacity", 0.92 if is_prismatic else 0.72)
		_ribbon_mat.set_shader_parameter(&"ray_count", 16.0 if is_prismatic else 8.0)
		_ribbon_mat.set_shader_parameter(&"ray_strength", 0.45)
		_ribbon_mat.set_shader_parameter(&"ring_radius", 0.78)
		_ribbon_mat.set_shader_parameter(&"ring_width", 0.08)
		_ribbon_mat.set_shader_parameter(&"ring_strength", 1.15)
		_ribbon_mat.set_shader_parameter(&"prismatic_mix", 1.0 if is_prismatic else 0.18)
		prism_ribbon.scale = Vector3.ONE * (scale_mult * 1.32)

	# Layer 6: Rising sparkles
	if not preview_mode and active_tier >= 2:
		sparkles.amount = 16 + active_tier * 10
		sparkles.color = Color.WHITE if is_prismatic else tint.lightened(0.35)
		sparkles.color_ramp = _build_sparkle_gradient(tint, is_prismatic)
		sparkles.emitting = true
		sparkles.restart()
	else:
		sparkles.emitting = false

	# Layer 7: Dynamic omni light
	aura_light.visible = true
	aura_light.light_color = tint.lightened(0.18)
	aura_light.light_energy = (0.65 + tier_f * 0.78) * light_energy_scale * preview_mult
	aura_light.omni_range = 1.8 + tier_f * 0.95

	if _pop_tween:
		_pop_tween.kill()
	_pop_tween = create_tween()
	scale = Vector3.ONE * 0.15
	_pop_tween.tween_property(self, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func set_preview_intensity(factor: float) -> void:
	if not is_active:
		return
	var clamped := clampf(factor, 0.0, 1.0)
	_halo_mat.set_shader_parameter(&"visibility_scale", clamped)
	for i in active_beam_count:
		if i < _beam_mats.size():
			_beam_mats[i].set_shader_parameter(&"visibility_scale", clamped)
			_beam_base_lengths[i] = (0.55 + float(active_tier) * 0.36) * base_halo_scale * (0.4 + 0.8 * clamped)
	aura_light.light_energy = (0.45 + float(active_tier) * 0.62) * light_energy_scale * clamped


func stop_aura() -> void:
	if _pop_tween:
		_pop_tween.kill()
	is_active = false
	active_tier = 0
	active_beam_count = 0
	is_prismatic = false
	sparkles.emitting = false
	aura_light.visible = false
	hide()


func _build_sparkle_gradient(tint: Color, prismatic: bool) -> Gradient:
	var grad := Gradient.new()
	if prismatic:
		grad.offsets = PackedFloat32Array([0.0, 0.22, 0.45, 0.68, 0.88, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 0.35, 0.45, 1.0),
			Color(1.0, 0.85, 0.25, 1.0),
			Color(0.30, 1.0, 0.65, 1.0),
			Color(0.32, 0.72, 1.0, 1.0),
			Color(0.85, 0.40, 1.0, 0.8),
			Color(1.0, 1.0, 1.0, 0.0),
		])
	else:
		grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			tint.lightened(0.25),
			Color(tint.r, tint.g, tint.b, 0.0),
		])
	return grad
