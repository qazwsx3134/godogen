extends Node3D
## Levi as the Hunyuan3D + Mixamo model (assets/models/levi_h3d/, from hunyuan3d-colab/levi; kept out of git, see
## .gitignore). view3d.gd uses it when the files are there and falls back to the Kenney mini Levi otherwise.
## Same interface as mini_actor.gd (play / set_look / model / anim), driven with the same Kenney clip names.
## The three Mixamo clips are cut into (seconds in the source clip):
##   idle   Launch 0           standing                 aim    Launch 0-0.3     the crouch, scrubbed by aim_power
##   fly    Launch 0.3-1.75    take-off into the dive   glide  Launch 1.75-1.9  held while flying
##   kick   Wall Pin 0-0.75    feet to a wall or tree   land   Jumping Down 1.8-2.9  touch-down after a shot
## Root motion is cut (hips x/z pinned): the simulation moves him. Hips height stays, so he rises in flight.

const DIR := "res://assets/models/levi_h3d/"
const FLASH = preload("res://shaders/flash_overlay.gdshader")
const HIPS := "Skeleton3D:mixamorig_Hips"
const FPS := 30.0
const AIM_DEPTH := 0.3
const CUTS := {  # clip: [file, from, to, loops]
	&"idle": ["levi_launch.fbx", 0.0, 0.0, true],
	&"aim": ["levi_launch.fbx", 0.0, AIM_DEPTH, false],
	&"fly": ["levi_launch.fbx", AIM_DEPTH, 1.75, false],
	&"glide": ["levi_launch.fbx", 1.75, 1.9, true],
	&"kick": ["levi_wall.fbx", 0.0, 0.75, false],
	&"land": ["levi.fbx", 1.8, 2.9, false],
}
const STATE_OF := {&"holding-both": &"aim", &"sprint": &"fly", &"attack-melee-right": &"fly"}  # Kenney name -> state

@export var height := 1.6  ## metres (Levi is 160 cm)

var skeleton: Skeleton3D
var hips_index: int
var model: Node3D
var anim: AnimationPlayer
var aim_power := 0.0  ## 0..1 while aiming: how deep the crouch goes
var _state := &""
var _kick_left := 0.0
var _kick_facing := Vector2.ZERO
var _scale := 1.0
var _flash_mat := ShaderMaterial.new()


static func available() -> bool:
	return ResourceLoader.exists(DIR + "levi.fbx") and ResourceLoader.exists(DIR + "levi_launch.fbx") \
		and ResourceLoader.exists(DIR + "levi_wall.fbx")


func _ready() -> void:
	model = (load(DIR + "levi.fbx") as PackedScene).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	hips_index = skeleton.find_bone("mixamorig_Hips")
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	_scale = height / mesh.get_aabb().size.y  # the FBX imports 1.6 cm tall
	_flash_mat.shader = FLASH
	mesh.material_overlay = _flash_mat
	var sources := {}
	var lib := AnimationLibrary.new()
	for clip: StringName in CUTS:
		var c: Array = CUTS[clip]
		if not sources.has(c[0]):
			sources[c[0]] = _first_clip(c[0])
		var a := cut(sources[c[0]], c[1], c[2])
		a.loop_mode = Animation.LOOP_LINEAR if c[3] else Animation.LOOP_NONE
		lib.add_animation(clip, a)
	var stroke := _first_clip("res://mixamo/Sword And Shield Slash.fbx").duplicate() as Animation
	# Keep the airborne lower-body pose and root height throughout the sword stroke.
	for i in range(stroke.get_track_count() - 1, -1, -1):
		var bone := String(stroke.track_get_path(i).get_subname(0))
		if stroke.track_get_type(i) != Animation.TYPE_ROTATION_3D or not (bone.contains("Arm") or bone.contains("Hand") or bone.contains("Shoulder") or bone.contains("Spine")):
			stroke.remove_track(i)
	lib.add_animation(&"slash", stroke)
	anim.remove_animation_library(&"")  # the player's own copy, not the cached FBX resource
	anim.add_animation_library(&"", lib)
	anim.playback_default_blend_time = 0.15
	var arms := preload("res://scripts/flight_arms.gd").new()
	arms.actor = self
	skeleton.add_child(arms)
	for side: String in ["Left", "Right"]:
		var socket := BoneAttachment3D.new()
		socket.name = side + "HandAttachment"
		socket.bone_name = "mixamorig_" + side + "Hand"
		skeleton.add_child(socket)
		var grip := Node3D.new()
		grip.name = "Grip"
		socket.add_child(grip)
		grip.position = Vector3(0.0, 0.00083, 0.00019)
		var blade := preload("res://assets/gear/levi_blade.glb").instantiate() as Node3D
		grip.add_child(blade)
		blade.scale = Vector3.ONE / _scale
		# Hand-local X points toward opposite sides of the body on this mirrored rig.
		grip.rotation.y = deg_to_rad(8.0 if side == "Left" else -5.0)
	play(&"idle")


func _first_clip(file: String) -> Animation:
	var root := model if file == "levi.fbx" else (load(file if file.begins_with("res://") else DIR + file) as PackedScene).instantiate()
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var a := ap.get_animation(ap.get_animation_list()[0])
	if root != model:
		root.free()
	return a


## Resamples src[from..to] at 30 fps into a new clip starting at 0, with the hips' x/z pinned to 0.
static func cut(src: Animation, from: float, to: float) -> Animation:
	var a := Animation.new()
	var span := to - from
	a.length = maxf(span, 1.0 / FPS)
	var frames := int(round(span * FPS))
	for i in src.get_track_count():
		var type := src.track_get_type(i)
		var j := a.add_track(type)
		a.track_set_path(j, src.track_get_path(i))
		var hips := str(src.track_get_path(i)) == HIPS
		for k in frames + 1:
			var t := minf(k / FPS, span)
			match type:
				Animation.TYPE_POSITION_3D:
					var p := src.position_track_interpolate(i, from + t)
					a.position_track_insert_key(j, t, Vector3(0.0, p.y, 0.0) if hips else p)
				Animation.TYPE_ROTATION_3D:
					a.rotation_track_insert_key(j, t, src.rotation_track_interpolate(i, from + t))
				Animation.TYPE_SCALE_3D:
					a.scale_track_insert_key(j, t, src.scale_track_interpolate(i, from + t))
	return a


func _process(delta: float) -> void:
	_kick_left -= delta


## Takes the Kenney clip names view3d.gd plays (idle / holding-both / sprint / attack-melee-right); speed is ignored.
func play(clip: StringName, _speed := 1.0) -> void:
	var want: StringName = STATE_OF.get(clip, &"idle")
	if want == &"aim":
		if _state != &"aim":
			anim.play(&"aim", 0.0)  # no blend: a blend does not advance at speed 0 (frame 0 is the idle pose anyway)
		anim.speed_scale = 0.0
		anim.seek(AIM_DEPTH * clampf(aim_power, 0.0, 1.0), true)
		_state = want
		return
	if want == _state:
		return
	var was := _state
	_state = want
	anim.speed_scale = 1.0
	if want == &"fly":
		anim.play(&"fly", 0.04, 3.2)
		anim.queue(&"glide")
	elif was == &"fly":
		anim.play(&"land", 0.1)
		anim.queue(&"idle")
	else:
		anim.play(&"idle", 0.2)


## Bounced off a wall or tree: feet to the surface for a moment, then back to the glide.
func slash() -> void:
	anim.stop(true)
	anim.speed_scale = 1.0
	anim.play(&"slash", 0.025, 7.5)
	anim.queue(&"glide")


func waist_socket(side: float) -> Vector3:
	var hips := skeleton.global_transform * skeleton.get_bone_global_pose(hips_index)
	return hips.origin + hips.basis.x.normalized() * side * 0.24


func kick(wall_normal: Vector2) -> void:
	if _state != &"fly":
		return
	_kick_facing = -wall_normal
	_kick_left = 0.22
	anim.play(&"kick", 0.04, 3.4)
	anim.queue(&"glide")


func set_look(facing: Vector2, flash: float, squash := 0.0, sink := 0.0, extra_yaw := 0.0) -> void:
	if _kick_left > 0.0:
		facing = _kick_facing
	if facing.length_squared() > 0.0001:
		rotation.y = atan2(facing.x, facing.y) + extra_yaw
	_flash_mat.set_shader_parameter(&"flash", clampf(flash, 0.0, 1.0))
	var s := _scale
	model.scale = Vector3(s * (1.0 + 0.35 * squash), s * (1.0 - 0.3 * squash) * (1.0 - sink), s * (1.0 + 0.35 * squash))
