extends MeshInstance3D
## Ribbon behind one blade: every frame it samples where the blade's edge is (BASE to TIP, in the blade's own
## metres), and draws the last `life` seconds of samples as a strip that fades with age and toward the grip.
## Samples are taken only while `on`; once off the ribbon finishes fading. levi_h3d.gd adds one per blade and turns
## them on for a slash or the spin. Samples are kept relative to Levi's position but not his turn: the ribbon shows
## the swing (and the spin's circle) around his body instead of a streak along his 100 m/s flight.

const BASE := Vector3(0.15, 0.0, 0.0)
const TIP := Vector3(0.87, 0.0, 0.0)
const STEPS := 3  ## Catmull-Rom points between two samples: a fast swing moves 20 deg or more a frame

@export var life := 0.14  ## seconds a point of the ribbon lasts
@export var color := Color(0.85, 0.95, 1.0)
@export var tip_alpha := 0.85
@export var base_alpha := 0.0

var blade: Node3D
var body: Node3D  ## the samples follow its position
var on := false
var rate := 1.0  ## combat time per real second: slow motion keeps the same arc
var _samples: Array[Array] = []  # [age, base, tip], newest last
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = preload("res://assets/gear/blade_trail.tres")


func _process(delta: float) -> void:
	for s: Array in _samples:
		s[0] += delta * rate
	while not _samples.is_empty() and _samples[0][0] > life:
		_samples.pop_front()
	if on and blade and blade.is_visible_in_tree():
		var at := blade.global_transform
		_samples.append([0.0, at * BASE - body.global_position, at * TIP - body.global_position])
	global_transform = Transform3D(Basis.IDENTITY, body.global_position)
	_build()


func _build() -> void:
	_mesh.clear_surfaces()
	if _samples.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last := _samples.size() - 1
	for i: int in last:
		var a: Array = _samples[maxi(i - 1, 0)]
		var b: Array = _samples[i]
		var c: Array = _samples[i + 1]
		var d: Array = _samples[mini(i + 2, last)]
		for k: int in STEPS:
			var t := float(k) / STEPS
			var age := lerpf(b[0], c[0], t)
			var fade := 1.0 - age / life
			_mesh.surface_set_color(Color(color, base_alpha * fade))
			_mesh.surface_add_vertex(_curve(a[1], b[1], c[1], d[1], t))
			_mesh.surface_set_color(Color(color, tip_alpha * fade * fade))
			_mesh.surface_add_vertex(_curve(a[2], b[2], c[2], d[2], t))
	var newest: Array = _samples[last]
	_mesh.surface_set_color(Color(color, base_alpha))
	_mesh.surface_add_vertex(newest[1])
	_mesh.surface_set_color(Color(color, tip_alpha))
	_mesh.surface_add_vertex(newest[2])
	_mesh.surface_end()


func _curve(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	return p1.cubic_interpolate(p2, p0, p3, t)


func point_count() -> int:
	return _samples.size()
