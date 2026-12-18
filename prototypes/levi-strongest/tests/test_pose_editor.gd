extends "res://addons/proto_kit/test_kit.gd"

const Keys = preload("res://scripts/flight_keys.gd")
const Hero = preload("res://scripts/levi_h3d.gd")


func _initialize() -> void:
	_run.call_deferred()


func _select(page: Variant, key: String) -> void:
	for i: int in page.clips.size():
		if page.clips[i].key == key:
			page.select_clip(i)
			return
	_expect(false, "missing " + key)


func _run() -> void:
	var authored := Keys.new()
	authored.path = Keys.DEFAULT
	_expect(authored.read_file() == OK, "load authored poses")
	_expect(authored.sample("fly", "LeftUpLeg", 324) == Vector3(-11, 3.5, 3.5), "jump key preserved")
	_expect(authored.sample("fly", "Hips", 1402) == Vector3(-7, -22, 34.5), "last key preserved")
	for bone: Variant in authored.tracks.fly:
		_expect(authored.sample("fly", bone, 1450) == authored.sample("fly", bone, 1402), "hold final pose " + bone)
	var file := "user://test_flight_poses_%s.json" % OS.get_process_id()
	var keys := Keys.new()
	keys.path = file
	keys.edit("fly", "Spine1", 400, Vector3(10, 0, 0))
	_expect(keys.sample("fly", "Spine1", 200).is_equal_approx(Vector3(5, 0, 0)), "interpolate from neutral")
	_expect(keys.sample("fly", "Spine1", 1450) == Vector3.ZERO, "neutral at launch end")
	_expect(keys.save_file() == OK, "create test profile")
	if Hero.available():
		var page: Variant = load("res://scenes/model_preview.tscn").instantiate()
		root.add_child(page)
		await _frames(2)
		var ui: Variant = page.get_node("%PoseEditor")
		ui.keys.path = file
		ui.keys.tracks.clear()
		ui.get_node("%PoseToggle").button_pressed = true
		_expect(not page.playing and ui.get_node("%PoseBody").visible, "edit pauses preview")
		ui.get_node("%Joint").item_selected.emit(2)
		_select(page, "stride_2")
		ui.get_node("%XSlider").value = 20.0
		_expect(ui.keys.sample("glide", "Spine1", 210).x == 20.0, "static beat shares glide key")
		_expect(ui.keys.sample("glide", "Spine1", 420) == Vector3.ZERO, "other beat unchanged")
		_select(page, "glide")
		page.seek(0.105)
		_expect(ui.get_node("%XValue").value == 10.0, "timeline samples interpolated pose")
		ui.get_node("%AddKey").pressed.emit()
		ui.get_node("%YValue").value = -12.0
		ui.get_node("%RemoveKey").pressed.emit()
		_expect(ui._current() == null, "delete one joint key")
		ui.history.undo()
		_expect(ui._current() == Vector3(10, -12, 0), "undo restores exact key")
		ui.history.redo()
		_expect(ui._current() == null, "redo removes key")
		_check_posed_slash(page, ui)
		_select(page, "stride_4")
		ui.get_node("%KeyList").item_selected.emit(0)
		_expect(page._current == "glide" and ui.stamp == 210, "jump to existing key from other beat")
		ui.save()
		_expect(keys.read_file() == OK and keys.tracks == ui.keys.tracks, "profile replacement and round trip")
		var hero := Hero.new()
		hero.pose_keys.path = file
		root.add_child(hero)
		hero.air_phase = 1
		hero.sway_strength = 0.0
		hero.play(&"sprint")
		hero.anim.advance(0.6)
		hero._process(0.3)
		var rig := hero.skeleton
		var joint := rig.find_bone("mixamorig_Spine1")
		var modifier: Variant = rig.find_children("*", "SkeletonModifier3D", true, false)[0]
		var data := hero.pose_keys.tracks
		hero.pose_keys.tracks = {}
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		var base := rig.get_bone_pose_rotation(joint)
		hero.pose_keys.tracks = data
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		_expect(absf(rad_to_deg(base.angle_to(rig.get_bone_pose_rotation(joint))) - 20.0) < 0.1, "gameplay applies exactly 20 degrees")
		hero.sway_strength = 1.0
		hero.swing_time = 0.35
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		var hip := rig.get_bone_pose_position(hero.hips_index)
		hero.swing_time = 1.05
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		var opposite := rig.get_bone_pose_position(hero.hips_index)
		_expect(hip.distance_to(opposite) > 0.001, "sway moves the pelvis within a held pose")
		hero.cast_stride(Vector2.UP)
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		_expect(opposite.is_equal_approx(rig.get_bone_pose_position(hero.hips_index)), "recast starts from previous pose")
		hero.swing_time = 0.25
		hero.anim.seek(0.0, true)
		modifier._process_modification()
		_expect(not opposite.is_equal_approx(rig.get_bone_pose_position(hero.hips_index)), "blend completes into new pose")
		hero.queue_free()
		page.queue_free()
		await _frames(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_finish("POSE EDITOR")


func _pose(page: Variant, seconds: float) -> Array:
	page.seek(seconds)
	var rig: Skeleton3D = page._model.skeleton
	rig.find_children("*", "SkeletonModifier3D", true, false)[0]._process_modification()
	return ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "Spine1", "Hips"].map(func(bone: String) -> Quaternion:
		return rig.get_bone_pose_rotation(rig.find_bone("mixamorig_" + bone)))


func _widest(a: Array, b: Array) -> float:
	return rad_to_deg(range(a.size()).map(func(i: int) -> float: return a[i].angle_to(b[i])).max())


## A slash keyed at both ends runs through whole poses: exact on the keys, no snap between them.
func _check_posed_slash(page: Variant, ui: Variant) -> void:
	var keys: Keys = ui.keys
	_select(page, "slash_left")
	keys.edit("slash_left", "LeftArm", 0, Vector3(-120, 33, -31))
	_expect(not keys.is_posed("slash_left"), "one end only adjusts the procedural swing")
	var start := _pose(page, 0.0)
	keys.edit("slash_left", "LeftArm", 201, Vector3.ZERO)
	var middle := _pose(page, 0.201)
	keys.edit("slash_left", "LeftArm", 520, Vector3(4, 15, 6))
	_expect(keys.is_posed("slash_left"), "both ends make it the author's swing")
	_expect(_widest(start, _pose(page, 0.0)) < 0.1 and _widest(middle, _pose(page, 0.201)) < 0.5, "keys keep the author's poses")
	var last := _pose(page, 0.0)
	var fastest := 0.0
	for ms: int in range(10, 520, 10):
		var now := _pose(page, ms / 1000.0)
		fastest = maxf(fastest, _widest(last, now))
		last = now
	_expect(fastest < 15.0, "no joint snaps between keys (%.1f deg in 10 ms)" % fastest)
	# A fourth key takes over the moment on screen, so nothing jumps when it is set.
	var seen := _pose(page, 0.1)
	var reached := _pose(page, 0.201)
	page.seek(0.1)
	var count: int = keys.key_times("slash_left").size()
	ui.get_node("%AddKey").pressed.emit()
	_expect(keys.key_times("slash_left").size() == count + 1, "new key pose")
	_expect(_widest(seen, _pose(page, 0.1)) < 0.5, "setting a key keeps the pose on screen")
	_expect(_widest(reached, _pose(page, 0.201)) < 0.5, "and leaves the next key alone")
	page.seek(0.1)
	ui.get_node("%RemoveKey").pressed.emit()
	_expect(keys.key_times("slash_left").size() == count, "removing it removes the whole pose")
	ui.history.undo()
	ui.history.undo()
	_expect(keys.key_times("slash_left").size() == count and _widest(seen, _pose(page, 0.1)) < 0.5, "undo returns to the three keys")
