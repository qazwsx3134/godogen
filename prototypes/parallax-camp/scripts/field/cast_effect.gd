extends Node2D
## One reusable set of authored tracks for wind-up, projectile and strike.

const Style := preload("res://scripts/combat/weapon_style_resource.gd")
const Move := preload("res://scripts/combat/skill_resource.gd")

@onready var _back: MeshInstance2D = %Back
@onready var _flight: MeshInstance2D = %Flight
@onready var _front: MeshInstance2D = %Front
@onready var _tracks: AnimationPlayer = %Tracks

const AttackPath := preload("res://scripts/field/attack_path.gd")
const INNER := 0.30
var _delivery: int
var _size := 1.0
var _color := Color.WHITE


func _ready() -> void:
	const ARC := "res://art/placeholder_har/combat_arc.webp"
	if ResourceLoader.exists(ARC):
		_front.material.set_shader_parameter(&"arc_art", load(ARC))


func begin(style: Style, move: Move, gear_tint: Color, at: Vector2) -> void:
	clear()
	_delivery = style.delivery
	_size = style.effect_size * (1.18 if move.element != Color.WHITE else 1.0)
	_color = style.effect_color.lerp(gear_tint, 0.25)
	if move.element != Color.WHITE:
		_color = _color.lerp(move.element, 0.78)
	_back.global_position = at
	_back.scale = Vector2.ONE * _size
	_set_material(_back, 3)
	_set_material(_flight, 1 if _delivery == Style.Delivery.ARROW else 2)
	_back.show()
	_play(&"windup")


func travel(tip: Vector2, heading: Vector2) -> void:
	var arrow := _delivery == Style.Delivery.ARROW
	_flight.scale = Vector2(1.0, 0.65) * _size if arrow else Vector2.ONE * _size * 0.62
	_flight.rotation = heading.angle()
	var tip_offset := (_flight.mesh as QuadMesh).size.x * 0.38 * _flight.scale.x if arrow else 0.0
	_flight.global_position = tip - heading * tip_offset
	_flight.show()


func stop_flight() -> void:
	_flight.hide()


func blade(at: Vector2, facing: float, angle: float, reach: float, half_angle: float) -> void:
	_back.hide()
	_set_material(_front, 0)
	var mat := _front.material as ShaderMaterial
	mat.set_shader_parameter(&"blade_half_angle", half_angle)
	mat.set_shader_parameter(&"blade_inner", INNER)
	var scale_to_reach := Vector2.ONE * (reach * 2.0) / (_front.mesh as QuadMesh).size
	_front.global_transform = Transform2D(angle * facing, scale_to_reach * Vector2(facing, 1.0), 0.0, at)
	_front.show()
	_play(&"blade")


func blade_contacts(mobs: Array[Node]) -> Array[Dictionary]:
	if not _front.visible or _front.material.get_shader_parameter(&"shape") != 0:
		return []
	var half_size := (_front.mesh as QuadMesh).size * 0.5
	var frame := _front.global_transform.scaled_local(half_size)
	return AttackPath.blade(mobs, frame, _front.material.get_shader_parameter(&"blade_half_angle"), INNER)


func burst(at: Vector2, radius: float) -> void:
	_back.hide()
	_set_material(_front, 3)
	var mat := _front.material as ShaderMaterial
	mat.set_shader_parameter(&"ring_radii", Vector2(0.83, 0.88))
	var scale_to_radius := Vector2.ONE * (radius * 2.0) / (_front.mesh as QuadMesh).size
	_front.global_transform = Transform2D(0.0, scale_to_radius, 0.0, at)
	_front.show()
	_play(&"burst")


func clear() -> void:
	_tracks.stop()
	_back.hide()
	_flight.hide()
	_front.hide()


func _set_material(layer: MeshInstance2D, shape: int) -> void:
	var mat := layer.material as ShaderMaterial
	mat.set_shader_parameter(&"tint", _color)
	mat.set_shader_parameter(&"shape", shape)


func _play(clip: StringName) -> void:
	_tracks.stop()
	_tracks.play(clip)
	_tracks.advance(0.0)
