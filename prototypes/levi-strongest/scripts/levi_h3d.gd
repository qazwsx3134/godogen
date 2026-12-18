extends Node3D
## Levi as the Hunyuan3D + Mixamo model (assets/models/levi_h3d/, from hunyuan3d-colab/levi; kept out of git, see
## .gitignore). view3d.gd uses it when the files are there and falls back to the Kenney mini Levi otherwise.
## Same interface as mini_actor.gd (play / set_look / model / anim), driven with the same Kenney clip names.
## The three Mixamo clips are cut into (seconds in the source clip):
##   idle   Launch 0           standing                 aim    Launch 0-0.3     the crouch, scrubbed by aim_power
##   fly    Launch 0.3-1.75    take-off into the dive   glide  Launch 1.75  base for the air run
##   kick   Wall Pin 0-0.75    feet to a wall or tree   land   Jumping Down 1.8-2.9  touch-down after a shot
## Root motion is cut (hips x/z pinned): the simulation moves him. Hips height stays, so he rises in flight.

const DIR := "res://assets/models/levi_h3d/"
const FLASH = preload("res://shaders/flash_overlay.gdshader")
const BladeTrail = preload("res://scripts/blade_trail.gd")
const HIPS := "Skeleton3D:mixamorig_Hips"
const FPS := 30.0
const AIM_DEPTH := 0.3
const CUTS := {  # clip: [file, from, to, loops]
	&"idle": ["levi_launch.fbx", 0.0, 0.0, true],
	&"aim": ["levi_launch.fbx", 0.0, AIM_DEPTH, false],
	&"fly": ["levi_launch.fbx", AIM_DEPTH, 1.75, false],
	&"glide": ["levi_launch.fbx", 1.75, 1.75, true],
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
var _next_left := false
# X drives the opposing knee and arm. Y separates the ankles on extension.
const AIR_POSES := [Vector2(1, 0), Vector2(0.43, 1), Vector2(-1, 0), Vector2(-0.43, -1)]
const AIR_KEYS := [&"stride_1", &"stride_2", &"stride_3", &"stride_4"]
var pose_keys := preload("res://scripts/flight_keys.gd").new()
var air_phase := -1
var pose_rng := RandomNumberGenerator.new()
var swing_time := 0.0
var preview_sway := false
var pose_revision := 0
@export_range(0.0, 2.0, 0.05) var sway_strength := 1.0
var air_stride := Vector2.RIGHT
var slash_entry := Vector2.RIGHT
var _kick_left := 0.0
var _kick_facing := Vector2.ZERO
var cape: AnimationPlayer
var _scale := 1.0
var _flash_mat := ShaderMaterial.new()
var trails: Array[BladeTrail] = []  ## one ribbon per blade (scripts/blade_trail.gd)
var spin_trails := false  ## view3d.gd keeps the ribbons on through the spin ultimate
var time_rate := 1.0  ## combat time per real second (view3d.gd): hit-stop and slow motion slow the ribbons too


static func available() -> bool:
	return ResourceLoader.exists(DIR + "levi.fbx") and ResourceLoader.exists(DIR + "levi_launch.fbx") \
		and ResourceLoader.exists(DIR + "levi_wall.fbx")


func _ready() -> void:
	if pose_keys.read_file() != OK:
		push_warning("無法讀取飛行姿勢，使用原始動作")
	model = (load(DIR + "levi.fbx") as PackedScene).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	hips_index = skeleton.find_bone("mixamorig_Hips")
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var gust := "res://assets/models/gust/levi-gust.res"
	if ResourceLoader.exists(gust):
		mesh.mesh = load(gust)
		cape = AnimationPlayer.new()
		mesh.add_child(cape)
		var wind := AnimationLibrary.new()
		wind.add_animation(&"Cape_Gust", load("res://assets/models/gust/cape.res"))
		cape.add_animation_library(&"", wind)
		cape.play(&"Cape_Gust")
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
		if clip in [&"fly", &"glide"]:
			_stabilize_air_pose(a, lib.get_animation(&"idle"), clip == &"fly")
		if clip == &"glide":
			# Give the procedural stride a full cycle on the preview timeline.
			a.length = 0.84
		lib.add_animation(clip, a)
	# Start every slash in the same airborne pose, even when previewed after landing.
	var stroke := cut(lib.get_animation(&"glide"), 0.0, 0.0)
	stroke.length = 0.52
	lib.add_animation(&"slash_right", stroke)
	lib.add_animation(&"slash_left", stroke.duplicate())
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
		var trail := BladeTrail.new()
		trail.name = side + "BladeTrail"
		trail.blade = blade
		trail.body = self
		add_child(trail)
		trails.append(trail)
	play(&"idle")


# Keep the source rising arc and crouch. Blend away the backflip and overhead
# arm rotations before the rig modifier adds forward lean and the two arm arcs.
func _stabilize_air_pose(clip: Animation, upright: Animation, launch: bool) -> void:
	for track: Variant in clip.get_track_count():
		if launch and clip.track_get_type(track) == Animation.TYPE_POSITION_3D and str(clip.track_get_path(track)) == HIPS:
			# Match the crouch and glide endpoints, with take-off close to full leg extension.
			var start := clip.position_track_interpolate(track, 0.0)
			var end := clip.position_track_interpolate(track, clip.length)
			for key: Variant in clip.track_get_key_count(track):
				var t := clip.track_get_key_time(track, key) / clip.length
				var rise := -0.14 * smoothstep(0.0, 0.18, t)
				rise += 0.41 * smoothstep(0.18, 0.39, t)
				var air := clampf((t - 0.36) / 0.58, 0.0, 1.0)
				rise += 0.73 * (1.0 - (1.0 - air) * (1.0 - air))
				clip.track_set_key_value(track, key, start.lerp(end, rise))
			continue
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path := clip.track_get_path(track)
		var index := upright.find_track(path, Animation.TYPE_ROTATION_3D)
		if index < 0:
			continue
		var neutral := upright.rotation_track_interpolate(index, 0.0)
		for key: Variant in clip.track_get_key_count(track):
			var weight := smoothstep(0.0, 0.22, clip.track_get_key_time(track, key)) if launch else 1.0
			var original: Quaternion = clip.track_get_key_value(track, key)
			clip.track_set_key_value(track, key, original.slerp(neutral, weight))


func _first_clip(file: String) -> Animation:
	var root := model if file == "levi.fbx" else (load(file if file.begins_with("res://") else DIR + file) as PackedScene).instantiate()
	var ap: AnimationPlayer = anim if root == model else root.find_children("*", "AnimationPlayer", true, false)[0]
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
	for i: Variant in src.get_track_count():
		var type := src.track_get_type(i)
		var j := a.add_track(type)
		a.track_set_path(j, src.track_get_path(i))
		var hips := str(src.track_get_path(i)) == HIPS
		for k: int in frames + 1:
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


func begin_stride(_shot_id: int, _velocity: Vector2) -> void:
	air_stride = Vector2.RIGHT
	_pick_pose()


func cast_stride(_anchor: Vector2) -> void:
	_pick_pose()


func _pick_pose() -> void:
	# A separate random stream keeps cosmetics independent of encounters and drops.
	var count := AIR_POSES.size()
	if air_phase < 0:
		air_phase = pose_rng.randi_range(0, count - 1)
	else:
		air_phase = (air_phase + pose_rng.randi_range(1, count - 1)) % count
	pose_revision += 1
	swing_time = 0.0


func pose_stamp(clip: StringName, seconds: float) -> int:
	var index := AIR_KEYS.find(clip)
	if index >= 0:
		return index * 210
	if clip == &"glide":
		if _state == &"fly" and air_phase >= 0:
			return air_phase * 210
		return roundi(seconds * 1000.0) % 840
	return roundi(seconds * 1000.0)


func stride_pose(clip: StringName, progress: float) -> Vector2:
	var index := AIR_KEYS.find(clip)
	if index >= 0:
		return AIR_POSES[index]
	if _state != &"fly":
		# The standalone timeline plays all four poses, including the wrap.
		var beat := progress * 4.0
		var i := floori(beat) % 4
		return AIR_POSES[i].lerp(AIR_POSES[(i + 1) % 4], smoothstep(0.0, 1.0, fmod(beat, 1.0)))
	if air_phase < 0:
		return Vector2.RIGHT
	return AIR_POSES[air_phase]


func _process(delta: float) -> void:
	_kick_left -= delta
	var cutting := spin_trails or String(anim.current_animation).begins_with("slash")
	for trail: BladeTrail in trails:
		trail.on = cutting
		trail.rate = time_rate
		trail.life = 0.1 if spin_trails else 0.14  # the spin turns 42 rad/s: a long ribbon would close the circle
	if _state != &"fly" or anim.assigned_animation != &"glide":
		return
	swing_time += delta * anim.speed_scale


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


func slash() -> void:
	slash_entry = air_stride
	anim.stop(true)
	anim.speed_scale = 1.0
	anim.play(&"slash_left" if _next_left else &"slash_right", 0.04)
	_next_left = not _next_left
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
