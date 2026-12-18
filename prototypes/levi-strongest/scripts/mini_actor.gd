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
var skin_key := ""
const GUST := "res://assets/models/gust/"
const STRIKES := {
	&"normal": preload("res://assets/models/ual/Melee_Hook.res"),
	&"abnormal": preload("res://assets/models/ual/Shield_Dash.res"),
	&"armored": preload("res://assets/models/ual/NinjaJump_Land.res"),
	&"boss": preload("res://assets/models/ual/Punch_Cross.res"),
}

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


func dress(kind: StringName, key: String) -> void:
	if kind == &"armored":
		_flash_mat.shader = preload("res://shaders/ice_shell.gdshader")
	# Each actor owns its mapping. Keep the cached UAL2 zombie gait for abnormals.
	var base := anim.get_animation_library(&"").duplicate() as AnimationLibrary
	base.remove_animation(&"die")
	var fall := preload("res://assets/models/ual/DirectFall.res") if kind == &"normal" else preload("res://assets/models/ual/ForwardFall.res")
	base.add_animation(&"die", fall)
	if kind != &"abnormal":
		base.remove_animation(&"walk")
		base.remove_animation(&"idle")
		base.add_animation(&"walk", preload("res://assets/models/ual/Walk.res"))
		base.add_animation(&"idle", preload("res://assets/models/ual/Idle.res"))
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", base)
	anim.play(&"idle")
	var lib := AnimationLibrary.new()
	lib.add_animation(&"strike", STRIKES[kind])
	anim.add_animation_library(&"giant", lib)
	set_skin(key)


func set_skin(key: String) -> void:
	if skin_key == key or not ResourceLoader.exists(GUST + key + ".res"):
		return
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	body.material_override = null
	body.skin = load(GUST + key + "-skin.res")
	body.mesh = load(GUST + key + ".res")
	skin_key = key


## Match each clip's contact pose to the end of its warning, even in slow motion.
## Hook reaches full extension at 60%, dash at 10%, landing bottoms out at 20%.
func strike(kind: StringName, progress: float, recovery: float) -> void:
	var contact := 0.6
	var phase := progress
	if kind == &"abnormal":
		contact = 0.10
		phase = smoothstep(0.55, 1.0, progress)
	elif kind == &"armored":
		contact = 0.20
		phase = smoothstep(0.68, 1.0, progress)
	# seek() owns the clip time and the blend still needs to advance.
	play(&"giant/strike", 1.0)
	var fraction := lerpf(contact * phase, 1.0, recovery)
	anim.seek(anim.current_animation_length * fraction, true)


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
