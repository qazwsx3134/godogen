extends Node3D
## One character in the 2.5D view: a rigged model under %Model carrying idle / walk / attack-melee-right / die clips
## (Kenney mini characters, CC0, also sprint / holding-both; the titans use the Quaternius UAL2 mannequin, trimmed to
## those four by tools/ual_titans_import.gd). The node origin is the feet; the model is scaled so its height matches
## `height`. view3d.gd drives it each frame with play() and set_look().

const FLASH = preload("res://shaders/flash_overlay.gdshader")
const LOOPS := [&"idle", &"walk", &"sprint", &"holding-both"]

@export var height := 1.5  ## metres
@export var model_height := 0.78  ## the model's own height in its units (Kenney minis 0.78, UAL mannequin 1.83)
@export var tint := Color.WHITE  ## replaces the model's base colour, times its texture if any (titans' skin, armour, the boss)
@export var weapon: PackedScene  ## held in both hands when set (Levi's blades)

var _flash_mat := ShaderMaterial.new()
var _clip := &""

@onready var model: Node3D = %Model
@onready var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]


func _ready() -> void:
	model.scale = Vector3.ONE * height / model_height
	_flash_mat.shader = FLASH
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _flash_mat
		if tint != Color.WHITE:  # one material over every surface (the mannequin's joints take the skin colour too)
			var mat := mi.get_active_material(0).duplicate() as StandardMaterial3D
			mat.albedo_color = tint
			mi.material_override = mat
	for clip: StringName in LOOPS:  # the Kenney clips import without looping
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if weapon:
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		for bone: String in ["arm-left", "arm-right"]:
			var hand := BoneAttachment3D.new()
			hand.bone_name = bone
			skeleton.add_child(hand)
			hand.add_child(weapon.instantiate())
	play(&"idle")


## Switches clip only when it changes, with a short blend.
func play(clip: StringName, speed := 1.0) -> void:
	anim.speed_scale = speed
	if clip != _clip:
		_clip = clip
		anim.play(clip, 0.12)


## facing: 2D world direction (x right, y down) the body turns to; zero keeps the last one. squash 0..1 flattens
## on a hit, sink 0..1 lowers a dying body into the ground.
func set_look(facing: Vector2, flash: float, squash := 0.0, sink := 0.0, extra_yaw := 0.0) -> void:
	if facing.length_squared() > 0.0001:
		rotation.y = atan2(facing.x, facing.y) + extra_yaw
	_flash_mat.set_shader_parameter(&"flash", clampf(flash, 0.0, 1.0))
	var s := height / model_height
	model.scale = Vector3(s * (1.0 + 0.35 * squash), s * (1.0 - 0.3 * squash) * (1.0 - sink), s * (1.0 + 0.35 * squash))
