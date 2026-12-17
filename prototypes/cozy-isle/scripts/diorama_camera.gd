class_name DioramaCamera
extends Node3D

@export_range(10.0, 45.0, 0.5) var fov_degrees: float = 18.0:
	set(value):
		fov_degrees = clampf(value, 10.0, 45.0)
		_apply_camera()

@export_range(-52.0, -18.0, 0.5) var pitch_degrees: float = -32.0:
	set(value):
		pitch_degrees = clampf(value, -52.0, -18.0)
		_apply_camera()

@export_range(16.0, 138.0, 0.5) var distance: float = 64.0:
	set(value):
		distance = clampf(value, 16.0, 138.0)
		_apply_camera()

@export var dof_enabled: bool = true:
	set(value):
		dof_enabled = value
		_apply_dof()

@export_range(0.0, 0.45, 0.01) var dof_amount: float = 0.20:
	set(value):
		dof_amount = clampf(value, 0.0, 0.45)
		_apply_dof()

@export_range(1.5, 12.0, 0.25) var dof_focus_band: float = 3.8:
	set(value):
		dof_focus_band = clampf(value, 1.5, 12.0)
		_apply_dof()

@export var pixel_post_enabled: bool = true:
	set(value):
		pixel_post_enabled = value
		_apply_pixel_post()

@export_range(1.0, 4.0, 0.5) var pixel_size: float = 2.0:
	set(value):
		pixel_size = clampf(value, 1.0, 4.0)
		_apply_pixel_post()

@export_range(0.0, 1.0, 0.05) var outline_strength: float = 0.58:
	set(value):
		outline_strength = clampf(value, 0.0, 1.0)
		_apply_pixel_post()

var _target_distance: float = 64.0
var _tilt_pivot: Node3D = null
var _camera: Camera3D = null
var _pixel_post_mesh: MeshInstance3D = null
var _trauma: float = 0.0
var _shake_time: float = 0.0


func _ready() -> void:
	_tilt_pivot = get_node_or_null("TiltPivot") as Node3D
	_camera = get_node_or_null("TiltPivot/Camera3D") as Camera3D
	_pixel_post_mesh = get_node_or_null("TiltPivot/Camera3D/PixelPostQuad") as MeshInstance3D
	_target_distance = distance
	_apply_camera()
	_apply_dof()
	_apply_pixel_post()


func _process(delta: float) -> void:
	if absf(distance - _target_distance) > 0.01:
		distance = lerpf(distance, _target_distance, minf(1.0, delta * 10.0))
	if _trauma > 0.0 and _camera != null:
		_trauma = maxf(0.0, _trauma - delta * 3.2)
		var shake: float = _trauma * _trauma
		_shake_time += delta * 42.0
		_camera.h_offset = sin(_shake_time * 1.7) * 0.22 * shake
		_camera.v_offset = sin(_shake_time * 2.3) * 0.22 * shake
		if _trauma <= 0.001:
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func get_trauma() -> float:
	return _trauma


func get_camera() -> Camera3D:
	return _camera


func zoom_by(delta_distance: float) -> void:
	_target_distance = clampf(_target_distance + delta_distance, 16.0, 138.0)


func zoom_factor(factor: float) -> void:
	if factor <= 0.01:
		return
	_target_distance = clampf(_target_distance / factor, 16.0, 138.0)


func set_distance_immediate(dist: float) -> void:
	_target_distance = clampf(dist, 16.0, 138.0)
	distance = _target_distance


func _apply_camera() -> void:
	if _tilt_pivot != null:
		var wide := smoothstep(77.0, 126.0, distance)
		_tilt_pivot.rotation_degrees.x = lerpf(pitch_degrees, -21.0, wide)
		_tilt_pivot.position.y = -4.8 * wide
	if _camera != null:
		_camera.fov = fov_degrees
		_camera.position = Vector3(0.0, 0.0, distance)
	_apply_dof()


func _apply_dof() -> void:
	if _camera == null:
		return
	var attrs: CameraAttributesPractical = _camera.attributes as CameraAttributesPractical
	if attrs == null:
		return
	attrs.dof_blur_far_enabled = dof_enabled
	attrs.dof_blur_near_enabled = dof_enabled
	attrs.dof_blur_amount = dof_amount
	attrs.dof_blur_far_distance = distance + dof_focus_band
	attrs.dof_blur_far_transition = 5.5
	attrs.dof_blur_near_distance = maxf(2.0, distance - dof_focus_band)
	attrs.dof_blur_near_transition = 5.0


func _apply_pixel_post() -> void:
	if _pixel_post_mesh == null:
		return
	_pixel_post_mesh.visible = pixel_post_enabled
	var mat: ShaderMaterial = _pixel_post_mesh.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("pixel_size", pixel_size)
		mat.set_shader_parameter("outline_strength", outline_strength)
