extends "res://addons/proto_kit/test_kit.gd"

const Hero = preload("res://scripts/levi_h3d.gd")

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var page: Variant = load("res://scenes/model_preview.tscn").instantiate()
	root.add_child(page)
	await _frames(2)
	root.size = Vector2i(1600, 850)
	page._widen(root)
	await _frames(2)
	var view: Variant = page.get_node("%ViewContainer")
	var width: float = view.size.x
	_expect(width > 900 and page.size.x > page.size.y, "landscape preview")
	var tab := InputEventKey.new()
	tab.pressed = true
	tab.keycode = KEY_TAB
	page._input(tab)
	await _frames(2)
	_expect(view.size.x > width + 500, "Tab expands the model area")
	page._input(tab)
	await _frames(2)
	_expect(is_equal_approx(view.size.x, width), "Tab restores the side panels")
	await _check_sounds(page)
	_expect(page.sources.size() == 7, "all combat models listed")
	for i: int in page.sources.size():
		page.select_model(i)
		_expect(page.chain.is_empty() and not page.chain_mode, "switching clears the previous sequence")
		_expect(page._root.get_child_count() == 1, "only selected model visible")
		_expect(page.clips.size() > 0 and page._clip_list.item_count == page.clips.size(), "clip list populated")
		if page._model is Hero:
			# Neutral rig constraints are independent of editable user poses.
			page._model.pose_keys.tracks.clear()
		if page._model is Hero and page._model.cape:
			var wind: Variant = page._model.cape
			wind.seek(0.0, true)
			page.set_playing(true)
			page._process(0.36)
			_expect(is_equal_approx(wind.current_animation_position, 0.36), "wind continues across glide loops")
		page.set_playing(false)
		if page.GIANTS.has(page.sources[i].kind):
			var clip: String = page._player.current_animation
			for slot: int in 3:
				var keypress := InputEventKey.new()
				keypress.keycode = KEY_1 + slot
				keypress.pressed = true
				page._input(keypress)
				var skin: String = page.View.Look.FIELD_SKINS[slot]
				if ResourceLoader.exists("res://assets/models/gust/" + skin + ".res"):
					_expect(page._model.skin_key == skin, "switch giant skin " + skin)
				var icy: bool = page._model._flash_mat.shader == preload("res://shaders/ice_shell.gdshader")
				_expect(icy == (page.sources[i].kind == &"armored"), "ice follows type across skins")
				_expect(page._player.current_animation == clip, "skin switch keeps motion")
		for j: int in page.clips.size():
			page.select_clip(j)
			var key: String = page.clips[j].key
			var midpoint: float = page.total_length() * 0.5
			page.seek(midpoint)
			_expect(page._player.current_animation == key, "playing " + key)
			_expect(is_equal_approx(page._player.current_animation_position, midpoint), "scrub " + key)
			if key == "walk":
				var upright: bool = page._player.get_animation(key) == preload("res://assets/models/ual/Walk.res")
				_expect(upright == (page.sources[i].kind != &"abnormal"), "only abnormal retains zombie gait")
			if key == "die":
				_check_fall(page, page.sources[i].kind == &"normal")
			if page._model is Hero and key in ["fly", "glide", "slash_right", "slash_left"]:
				_check_air(page, key)
			if key == "Cape_Gust":
				_expect(is_equal_approx(page._model.cape.current_animation_position, midpoint), "cape scrub")
		if page._model is Hero:
			_check_stride_transition(page._model)
			for hand: Variant in ["right", "left", "right"]:
				page._model.slash()
				_expect(page._player.current_animation == "slash_" + hand, "alternate hand on hit")
		page.add_to_chain(page.clips.front().key)
		page.add_to_chain(page.clips.back().key)
		page.play_chain()
		page.seek(page.total_length() - 0.01)
		_expect(page._player.current_animation == page.clips.back().key, "second segment plays")
		page.step_frame(-1)
		_expect(not page.playing and page.time < page.total_length() - 0.01, "step backward pauses")
	page.queue_free()
	await _frames(3)
	_finish("MODEL PREVIEW")


func _check_sounds(page: Variant) -> void:
	var library: Variant = page.get_node("%SfxLibrary")
	var sfx: Variant = library.get_node("%Sfx")
	var list: ItemList = library.get_node("%Sounds")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_M
	page._input(key)
	await _frames(2)
	_expect(library.visible and not page.get_node("%Right").visible, "M opens the sound library")
	var heard: Array[StringName] = []
	var log_play := func(event: StringName) -> void: heard.append(event)
	sfx.played.connect(log_play)
	for row: Variant in list.item_count:
		if list.is_item_selectable(row):
			list.item_selected.emit(row)
			_expect(sfx._jet.playing == (list.get_item_metadata(row) == &"jet"), "only the jet row loops")
		else:
			_expect(list.get_item_text(row) != "未分類", "every event has a name in GROUPS")
	heard.sort()
	var events: Array[StringName] = []
	events.assign(sfx._streams.keys())
	events.sort()
	_expect(heard == events, "each game sound plays once from the list")
	sfx.jet(true)
	page._input(key)
	_expect(not library.visible and page.get_node("%Right").visible and not sfx._jet.playing, "M closes it and stops the loop")


func _joint(rig: Skeleton3D, bone: String) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(bone)).origin


func _check_fall(page: Variant, direct: bool) -> void:
	var rig: Skeleton3D = page._skeleton
	var knee := rig.find_bone("calf_l")
	page.seek(0.0)
	var start := rig.get_bone_pose_rotation(knee)
	for phase: Variant in [0.35, 0.55, 0.75, 0.95]:
		page.seek(page.total_length() * phase)
		var head := _joint(rig, "Head")
		if direct:
			_expect(start.angle_to(rig.get_bone_pose_rotation(knee)) < 0.01, "no knee buckle")
			for hand: Variant in ["hand_l", "hand_r"]:
				_expect(_joint(rig, hand).z < head.z, "hands stay behind head through direct fall")
		if phase > 0.9:
			_expect(head.z > 1.2 and head.y < 0.3, "falls forward to ground")


func _check_air(page: Variant, key: String) -> void:
	var rig: Skeleton3D = page._model.skeleton
	var modifier: Variant = rig.find_children("*", "SkeletonModifier3D", true, false)[0]
	if key == "fly":
		var heights: Array[float] = []
		var spans: Array[float] = []
		for sample: Variant in [0.0, 0.18, 0.43, 0.98]:
			page.seek(sample * page.total_length())
			modifier._process_modification()
			var hips := rig.global_transform * _joint(rig, "mixamorig_Hips")
			var ankle := rig.global_transform * _joint(rig, "mixamorig_LeftFoot")
			heights.append(hips.y)
			spans.append(hips.distance_to(ankle))
			if sample <= 0.18:
				var toe := rig.global_transform * _joint(rig, "mixamorig_LeftToe_End")
				_expect(absf(toe.y) < 0.04, "takeoff foot stays grounded")
		_expect(heights[1] < heights[0] - 0.10, "load hips before takeoff")
		_expect(spans[2] > spans[1] + 0.20 and spans[2] > spans[3] + 0.12, "extend then tuck legs")
	for phase: Variant in [0.25, 0.4, 0.65, 0.95]:
		page.seek(page.total_length() * phase)
		modifier._process_modification()
		var up := rig.global_basis * (_joint(rig, "mixamorig_Head") - _joint(rig, "mixamorig_Hips"))
		_expect(up.z > 0.0 and up.y > 0.3, key + " torso leans forward")
		for side: Variant in ["Left", "Right"]:
			var prefix: String = "mixamorig_" + side
			var arm := rig.global_basis * (_joint(rig, prefix + "Hand") - _joint(rig, prefix + "Arm"))
			if key == "slash_" + side.to_lower():
				if phase == 0.25:
					_expect(arm.y > 0.12, key + " active hand raises")
				if phase == 0.65:
					_expect(arm.x * (1 if side == "Left" else -1) < -0.1, key + " crosses chest")
				continue
			_expect(arm.y < -0.25 and arm.x * (1 if side == "Left" else -1) > 0.0, key + " low outside hand")



func _check_stride_transition(hero: Hero) -> void:
	var rig := hero.skeleton
	var modifier: Variant = rig.find_children("*", "SkeletonModifier3D", true, false)[0]
	var poses := {}
	for clip: Variant in ["glide", "slash_left", "slash_right"]:
		hero.anim.play(clip, 0.0)
		for phase: Variant in [0.0, 0.17, 0.50, 0.99]:
			hero.anim.seek(phase * hero.anim.current_animation_length, true)
			modifier._process_modification()
			var knees := rig.global_basis * (_joint(rig, "mixamorig_LeftLeg") - _joint(rig, "mixamorig_RightLeg"))
			var pelvis := rig.get_bone_global_pose(hero.hips_index).basis.get_rotation_quaternion()
			poses[phase] = knees.z
			if phase == 0.17:
				poses["coil"] = pelvis
			if phase == 0.50:
				_expect(pelvis.angle_to(poses["coil"]) > 0.21, clip + " pelvis turns with step")
		var lead := -1.0 if clip == "slash_left" else 1.0
		if clip == "glide":
			_expect(poses[0.0] > 0.4 and poses[0.50] < -0.4, "alternate high knee in flight")
		else:
			_expect(poses[0.17] * lead < -0.30 and poses[0.50] * lead > 0.4, clip + " opposite knee drives through")
		_expect(absf(poses[0.99] - poses[0.0]) < 0.04, clip + " rejoins running loop")
	hero.anim.play("glide", 0.0)
	hero.anim.seek(hero.anim.current_animation_length * 0.25, true)
	modifier._process_modification()
	var foot := rig.global_transform * _joint(rig, "mixamorig_LeftFoot")
	hero.slash()
	hero.anim.seek(0.0, true)
	modifier._process_modification()
	var entry := rig.global_transform * _joint(rig, "mixamorig_LeftFoot")
	_expect(foot.distance_to(entry) < 0.025, "mid-stride slash keeps ankle pose")
	hero.slash()
