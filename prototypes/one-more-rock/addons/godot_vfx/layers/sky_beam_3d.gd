extends Node3D
## Thick, blazing sky-piercing vertical laser pillar VFX (inspired by vfx.lab + VFEZ-godot).
## Fired on first-ever discovery of a rare gem or on revealing a once-per-run unique mineral.
## Uses three concentric laser cylinders (thick outer sheath, spiraling energy jacket, white-hot core)
## so it reads unmistakably as a thick sky-piercing beam towering above the radial laser shafts.

signal beam_finished

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

@export_range(12.0, 40.0, 0.5) var pillar_height := 26.0
@export_range(0.5, 3.0, 0.05) var pillar_radius := 1.15
@export_range(0.5, 4.0, 0.1) var hold_duration := 1.55

@onready var outer_beam: MeshInstance3D = %OuterBeam
@onready var laser_sheath: MeshInstance3D = %LaserSheath
@onready var inner_core: MeshInstance3D = %InnerCore
@onready var shockwave_ring: MeshInstance3D = %ShockwaveRing
@onready var ascend_motes: CPUParticles3D = %AscendMotes
@onready var beam_light: OmniLight3D = %BeamLight

var is_firing := false
var is_prismatic := false
var fire_count := 0
var effective_radius := 0.0
var _timeline: Tween
var _outer_mat: ShaderMaterial
var _sheath_mat: ShaderMaterial
var _core_mat: ShaderMaterial
var _shock_mat: ShaderMaterial


func _ready() -> void:
	_ensure_materials()
	hide()


func _ensure_materials() -> void:
	if _outer_mat != null:
		return
	_outer_mat = Vfez.beam_material(Color("c982ff"), false, false)
	_sheath_mat = Vfez.beam_material(Color("e6b0ff"), false, false)
	_core_mat = Vfez.beam_material(Color("ffffff"), false, true)
	_shock_mat = Vfez.aura_material(Color("c982ff"), 4, false)
	outer_beam.material_override = _outer_mat
	laser_sheath.material_override = _sheath_mat
	inner_core.material_override = _core_mat
	shockwave_ring.material_override = _shock_mat


func fire(tint: Color, prismatic: bool = false, power: float = 1.0) -> void:
	_ensure_materials()
	if _timeline:
		_timeline.kill()
	is_firing = true
	is_prismatic = prismatic
	fire_count += 1
	show()

	var p := clampf(power, 0.75, 2.2)
	var width_scale := p * (1.32 if prismatic else 1.08)
	effective_radius = pillar_radius * width_scale
	outer_beam.scale = Vector3(width_scale, 1.0, width_scale)
	laser_sheath.scale = Vector3(width_scale * 0.76, 1.0, width_scale * 0.76)
	inner_core.scale = Vector3(width_scale * 0.52, 1.0, width_scale * 0.52)

	_outer_mat.set_shader_parameter(&"beam_color", tint)
	_outer_mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	_outer_mat.set_shader_parameter(&"intensity", 2.75 * p)
	_outer_mat.set_shader_parameter(&"opacity", 0.84)
	_outer_mat.set_shader_parameter(&"edge_softness", 1.15)
	_outer_mat.set_shader_parameter(&"scroll_speed", 2.9)
	_outer_mat.set_shader_parameter(&"rise_progress", 0.0)
	_outer_mat.set_shader_parameter(&"fade_alpha", 1.0)

	_sheath_mat.set_shader_parameter(&"beam_color", tint.lightened(0.24))
	_sheath_mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	_sheath_mat.set_shader_parameter(&"intensity", 3.35 * p)
	_sheath_mat.set_shader_parameter(&"opacity", 0.90)
	_sheath_mat.set_shader_parameter(&"streak_density", 14.0)
	_sheath_mat.set_shader_parameter(&"scroll_speed", 5.2)
	_sheath_mat.set_shader_parameter(&"edge_softness", 1.45)
	_sheath_mat.set_shader_parameter(&"rise_progress", 0.0)
	_sheath_mat.set_shader_parameter(&"fade_alpha", 1.0)

	_core_mat.set_shader_parameter(&"beam_color", tint.lightened(0.45))
	_core_mat.set_shader_parameter(&"prismatic_mix", 0.75 if prismatic else 0.0)
	_core_mat.set_shader_parameter(&"intensity", 4.35 * p)
	_core_mat.set_shader_parameter(&"opacity", 0.98)
	_core_mat.set_shader_parameter(&"edge_softness", 1.85)
	_core_mat.set_shader_parameter(&"scroll_speed", 4.6)
	_core_mat.set_shader_parameter(&"rise_progress", 0.0)
	_core_mat.set_shader_parameter(&"fade_alpha", 1.0)

	_shock_mat.set_shader_parameter(&"tint_color", tint)
	_shock_mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	_shock_mat.set_shader_parameter(&"ring_radius", 0.76)
	_shock_mat.set_shader_parameter(&"ring_width", 0.13)
	_shock_mat.set_shader_parameter(&"ring_strength", 1.35)
	_shock_mat.set_shader_parameter(&"ray_strength", 0.85)
	_shock_mat.set_shader_parameter(&"intensity", 2.8 * p)
	_shock_mat.set_shader_parameter(&"progress", 1.0)
	shockwave_ring.scale = Vector3.ONE * 0.35
	shockwave_ring.show()

	ascend_motes.amount = 48 if prismatic else 34
	ascend_motes.color = Color.WHITE if prismatic else tint.lightened(0.32)
	ascend_motes.emitting = true
	ascend_motes.restart()

	beam_light.visible = true
	beam_light.light_color = Color(1.0, 0.96, 1.0) if prismatic else tint.lightened(0.28)
	beam_light.light_energy = 4.6 * p
	beam_light.omni_range = 7.5 * p

	var hold := hold_duration * (1.35 if prismatic else 1.0)
	_timeline = create_tween()
	# Phase 1: Explosive sky-piercing laser surge (0.16s) + wide ground shockwave
	_timeline.tween_method(_set_rise, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_timeline.parallel().tween_property(shockwave_ring, "scale", Vector3.ONE * (3.6 * width_scale), 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timeline.parallel().tween_method(_set_shock_progress, 1.0, 0.0, 0.52).set_delay(0.10)
	# Phase 2: Sustained thick radiant laser pillar reaching into the sky
	_timeline.tween_interval(hold)
	# Phase 3: Narrow & dissolve gracefully
	_timeline.tween_method(_set_fade, 1.0, 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_timeline.parallel().tween_property(outer_beam, "scale:x", width_scale * 0.25, 0.72)
	_timeline.parallel().tween_property(outer_beam, "scale:z", width_scale * 0.25, 0.72)
	_timeline.parallel().tween_property(inner_core, "scale:x", width_scale * 0.10, 0.72)
	_timeline.parallel().tween_property(inner_core, "scale:z", width_scale * 0.10, 0.72)
	_timeline.parallel().tween_property(beam_light, "light_energy", 0.0, 0.72)
	_timeline.tween_callback(_complete_beam)


func reset_beam() -> void:
	if _timeline:
		_timeline.kill()
	is_firing = false
	ascend_motes.emitting = false
	beam_light.visible = false
	hide()


func _set_rise(value: float) -> void:
	_outer_mat.set_shader_parameter(&"rise_progress", value)
	_sheath_mat.set_shader_parameter(&"rise_progress", value)
	_core_mat.set_shader_parameter(&"rise_progress", value)


func _set_shock_progress(value: float) -> void:
	_shock_mat.set_shader_parameter(&"progress", value)


func _set_fade(value: float) -> void:
	_outer_mat.set_shader_parameter(&"fade_alpha", value)
	_sheath_mat.set_shader_parameter(&"fade_alpha", value)
	_core_mat.set_shader_parameter(&"fade_alpha", value)


func _complete_beam() -> void:
	is_firing = false
	ascend_motes.emitting = false
	beam_light.visible = false
	hide()
	beam_finished.emit()
