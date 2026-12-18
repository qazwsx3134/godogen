extends Node3D
## A rigged Kenney mini character standing for one 2D body in the 3D view (view3d.gd drives it every frame).
## Clips: idle / walk loop, attack-melee-right on a strike, die. `weapon` is held in the right hand.

const LOOPS: Array[StringName] = [&"idle", &"walk"]

@export var weapon: PackedScene
@export var weapon_bone: String = "arm-right"

var _anim: AnimationPlayer
var _clip: StringName = &""
var _lock: float = 0.0
var _flash_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	_anim = find_children("*", "AnimationPlayer", true, false)[0]
	for clip: StringName in LOOPS:  # Kenney clips import without looping
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if weapon:
		hold(weapon, weapon_bone, 1.0)
	play(&"idle")


## Puts a copy of `model` in the hand on `bone` (the hero's weapon follows the weapon type in hand).
func hold(model: PackedScene, bone: String, size: float) -> void:
	var skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
	var hand := BoneAttachment3D.new()
	hand.bone_name = bone
	skeleton.add_child(hand)
	var held: Node3D = model.instantiate()
	held.scale = Vector3.ONE * size
	hand.add_child(held)


## Repaints every surface (the boss takes its act colour; raging lightens it).
func tint(color: Color) -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var mat := mi.get_active_material(0).duplicate() as StandardMaterial3D
		mat.albedo_color = color
		mi.material_override = mat


func step(delta: float, at: Vector3, facing: Vector2, moving: bool) -> void:
	position = at
	if facing.length_squared() > 0.0001:
		rotation.y = atan2(facing.x, facing.y)
	_lock -= delta
	if _lock <= 0.0:
		play(&"walk" if moving else &"idle")


func strike() -> void:
	_clip = &""
	play(&"attack-melee-right")
	_lock = 0.4


func die() -> void:
	play(&"die")
	_lock = INF


func play(clip: StringName) -> void:
	if clip != _clip:
		_clip = clip
		_anim.play(clip, 0.1)
