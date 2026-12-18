extends SceneTree
## Bake two forward falls from the UAL upright idle. The normal giant never braces.
const DIR := "res://assets/models/ual/"
const FRAMES := 30
var rig: Skeleton3D


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var model := (load(DIR + "UAL2_Standard.glb") as PackedScene).instantiate()
	root.add_child(model)
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var idle: Animation = load(DIR + "Idle.res")
	player.get_animation_library("").add_animation("upright", idle)
	player.play("upright")
	var err := _save_fall(player, idle, false, "ForwardFall")
	if err == OK:
		err = _save_fall(player, idle, true, "DirectFall")
	model.free()
	quit(err)


func _save_fall(player: AnimationPlayer, idle: Animation, direct: bool, file: String) -> Error:
	var fall := Animation.new()
	fall.length = 0.62 if direct else 0.92
	var tracks := {}
	for i: Variant in idle.get_track_count():
		var path := idle.track_get_path(i)
		var bone := rig.find_bone(path.get_subname(0))
		var type := idle.track_get_type(i)
		if type == Animation.TYPE_ROTATION_3D or (type == Animation.TYPE_POSITION_3D and bone == rig.find_bone("pelvis")):
			var idx := fall.add_track(type)
			fall.track_set_path(idx, path)
			tracks[idx] = bone
	for frame: int in FRAMES + 1:
		player.seek(0.0, true)
		var t := float(frame) / FRAMES
		_pose(t, direct)
		for idx: int in tracks:
			var bone: int = tracks[idx]
			if fall.track_get_type(idx) == Animation.TYPE_POSITION_3D:
				fall.position_track_insert_key(idx, t * fall.length, rig.get_bone_pose_position(bone))
			else:
				fall.rotation_track_insert_key(idx, t * fall.length, rig.get_bone_pose_rotation(bone))
	return ResourceSaver.save(fall, DIR + file + ".res", ResourceSaver.FLAG_COMPRESS)


func _rotate(bone: String, degrees: float) -> void:
	var i := rig.find_bone(bone)
	var pose := rig.get_bone_global_pose(i)
	pose.basis = Basis(Vector3.RIGHT, deg_to_rad(degrees)) * pose.basis
	rig.set_bone_global_pose(i, pose)


func _pose(t: float, direct: bool) -> void:
	var drop := smoothstep(0.02, 0.79, t * t * 0.65 + t * 0.65)
	if direct:
		drop = pow(minf(1.0, t / 0.86), 1.85)
	var buckle := 0.0 if direct else sin(PI * drop)
	var settle := smoothstep(0.72, 0.95, t)
	var brace := smoothstep(0.04, 0.69, t)
	var pitch := 84.0 * drop if direct else 72.0 * drop + 12.0 * settle
	var foot := rig.find_bone("foot_l")
	var start := rig.get_bone_global_pose(foot).origin
	_rotate("pelvis", pitch)
	_rotate("spine_01", 14.0 * buckle)
	_rotate("neck_01", -18.0 * buckle)
	for side: Variant in ["l", "r"]:
		var leg_angle := 14.0 if side == "l" else -12.0
		if direct:
			# Rigid legs pivot over the feet. The arms lag behind the chest.
			_rotate("thigh_" + side, leg_angle * drop)
			_rotate("upperarm_" + side, 14.0 * sin(PI * drop) + (5.0 if side == "l" else -17.0) * drop)
			continue
		_rotate("thigh_" + side, -34.0 * buckle + (leg_angle + 8.0) * drop)
		_rotate("calf_" + side, 50.0 * buckle - 16.0 * drop)
		# Reach ahead of the chest, then fold the elbows to absorb the impact.
		_rotate("upperarm_" + side, -pitch - 34.0 * brace - 24.0 * settle)
		_rotate("lowerarm_" + side, -16.0 * brace - 20.0 * settle)
	var hips := rig.find_bone("pelvis")
	var offset := start - rig.get_bone_global_pose(foot).origin
	offset.y += 0.015 * drop
	var pose := rig.get_bone_global_pose(hips)
	pose.origin += offset
	rig.set_bone_global_pose(hips, pose)
