extends Node3D
## Layered 3D impact & fracture burst (radial flash + expanding ring + directional sparks).

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

@onready var flash_quad: MeshInstance3D = %FlashQuad
@onready var ring_quad: MeshInstance3D = %RingQuad
@onready var sparks: CPUParticles3D = %Sparks

var _flash_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	_ensure_materials()
	hide()


func _ensure_materials() -> void:
	if _flash_mat != null:
		return
	_flash_mat = Vfez.halo_billboard_material(Color("ffe699"), 2, false)
	_ring_mat = Vfez.aura_material(Color("ffe699"), 2, false)
	flash_quad.material_override = _flash_mat
	ring_quad.material_override = _ring_mat


func trigger(world_pos: Vector3, normal: Vector3, tint: Color, burst_scale: float = 1.0, prismatic: bool = false) -> void:
	_ensure_materials()
	if _tween:
		_tween.kill()
	global_position = world_pos
	var up := Vector3.UP if absf(normal.y) < 0.92 else Vector3.RIGHT
	var n := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	ring_quad.basis = Basis(Quaternion(Vector3.UP, n))
	sparks.direction = (n + Vector3.UP * 0.4).normalized()
	sparks.color = Color.WHITE if prismatic else tint.lightened(0.25)
	sparks.emitting = true
	sparks.restart()

	_flash_mat.set_shader_parameter(&"tint_color", tint)
	_flash_mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	_flash_mat.set_shader_parameter(&"visibility_scale", 1.0)
	_ring_mat.set_shader_parameter(&"tint_color", tint)
	_ring_mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	_ring_mat.set_shader_parameter(&"progress", 1.0)

	flash_quad.scale = Vector3.ONE * (0.35 * burst_scale)
	ring_quad.scale = Vector3.ONE * (0.20 * burst_scale)
	show()

	_tween = create_tween()
	_tween.tween_property(flash_quad, "scale", Vector3.ONE * (0.95 * burst_scale), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(v: float): _flash_mat.set_shader_parameter(&"visibility_scale", v), 1.0, 0.0, 0.18)
	_tween.parallel().tween_property(ring_quad, "scale", Vector3.ONE * (1.35 * burst_scale), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(v: float): _ring_mat.set_shader_parameter(&"progress", v), 1.0, 0.0, 0.28)
	_tween.tween_callback(func():
		if not sparks.emitting:
			hide()
	)

