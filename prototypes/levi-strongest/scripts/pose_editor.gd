extends VBoxContainer

const Keys = preload("res://scripts/flight_keys.gd")
const Hero = preload("res://scripts/levi_h3d.gd")

var page: Control
var keys: Keys
var clip := ""
var stamp := 0
var joint := "Hips"
var history := UndoRedo.new()
var saved_tracks := {}
var dragging := false
var original: Variant
var held := []  # [joint, ms, offset] keyed together with the joint being dragged
var shown_track := ""
@onready var axes := [%XSlider, %YSlider, %ZSlider]
@onready var numbers := [%XValue, %YValue, %ZValue]


func _ready() -> void:
	history.max_steps = 120
	for label: Variant in Keys.JOINTS.values():
		%Joint.add_item(label)
	%Joint.item_selected.connect(func(i: int) -> void:
		joint = Keys.JOINTS.keys()[i]
		_refresh())
	%PoseToggle.toggled.connect(_toggle)
	for axis: int in 3:
		axes[axis].value_changed.connect(_change.bind(axis))
		numbers[axis].value_changed.connect(_change.bind(axis))
		axes[axis].drag_started.connect(_start_drag)
		axes[axis].drag_ended.connect(_end_drag)
	%AddKey.pressed.connect(func() -> void: _record(_current(), _value()))
	%ZeroKey.pressed.connect(func() -> void: _record(_current(), Vector3.ZERO))
	%RemoveKey.pressed.connect(func() -> void: _record(_current(), null))
	%UndoKey.pressed.connect(history.undo)
	%RedoKey.pressed.connect(history.redo)
	%SaveKeys.pressed.connect(save)
	%KeyList.item_selected.connect(func(i: int) -> void:
		_jump(clip, joint, %KeyList.get_item_metadata(i)))
	history.version_changed.connect(_status)


func sync(view: Control) -> void:
	page = view
	var key: String = page._current
	var beat := Hero.AIR_KEYS.has(key)
	var supported: bool = page._model is Hero and not page.chain_mode and (beat or Keys.LENGTHS.has(key))
	visible = supported
	_show_panel(supported and %PoseToggle.button_pressed)
	if not supported:
		return
	if keys == null:
		keys = page._model.pose_keys
		saved_tracks = keys.tracks.duplicate(true)
	clip = "glide" if beat else key
	stamp = page._model.pose_stamp(key, page.time)
	if %PoseBody.visible:
		_refresh()


func _toggle(on: bool) -> void:
	if on:
		page.set_playing(false)
	_show_panel(on)
	if on:
		_refresh()


func _show_panel(on: bool) -> void:
	%PoseBody.visible = on
	page.get_node("%Info").visible = not on
	page.get_node("%Issues").visible = not on
	page.get_node("Margin/Columns/Right/IssuesTitle").visible = not on


func _curve() -> Dictionary:
	return keys.tracks.get(clip, {}).get(joint, {})


func _current() -> Variant:
	return _curve().get(stamp)


## In a posed slash a key is a whole pose, so a new moment takes over every joint as it looks on screen.
func _shown() -> Dictionary:
	if not keys.is_posed(clip) or stamp in keys.key_times(clip):
		return {}
	var arms: Variant = page._model.skeleton.find_children("*", "SkeletonModifier3D", true, false)[0]
	return arms.held_offsets(clip, stamp)


## The new key pose, and the joints left open at the other ones: filled in, they cannot lean towards it.
func _held_pose() -> Array:
	var shown := _shown()
	var out := []
	for bone: String in shown:
		out.append([bone, stamp, shown[bone]])
		for ms: int in keys.key_times(clip):
			if not keys.tracks[clip].get(bone, {}).has(ms):
				out.append([bone, ms, keys.sample(clip, bone, ms)])
	return out


func _value() -> Vector3:
	return _shown().get(joint, keys.sample(clip, joint, stamp))


func _refresh() -> void:
	var unit := "cm" if joint == "Offset" else "°"
	var value := _value()
	%PoseTime.text = "%s   %.3f s   %s" % [page.NAMES[clip], stamp / 1000.0, "◆ 已設幀" if _current() != null else "◇ 插值"]
	for axis: int in 3:
		axes[axis].set_value_no_signal(value[axis])
		numbers[axis].suffix = unit
		numbers[axis].set_value_no_signal(value[axis])
	%RemoveKey.disabled = _current() == null
	if shown_track != clip + joint:
		shown_track = clip + joint
		%KeyList.clear()
		var times := _curve().keys()
		times.sort()
		for ms: int in times:
			var v: Vector3 = _curve()[ms]
			var i: int = %KeyList.add_item("%.3f s     %.1f  /  %.1f  /  %.1f" % [ms / 1000.0, v.x, v.y, v.z])
			%KeyList.set_item_metadata(i, ms)
		_status()


func _status() -> void:
	%UndoKey.disabled = not history.has_undo()
	%RedoKey.disabled = not history.has_redo()
	var dirty := keys.tracks != saved_tracks
	%SaveKeys.disabled = not dirty
	%PoseStatus.text = "有未儲存調整  ·  Ctrl+S 儲存" if dirty else "調整即設幀，儲存後套用至戰鬥"


func _start_drag() -> void:
	page.set_playing(false)
	original = _current()
	held = _held_pose()
	for key: Array in held:
		keys.edit(clip, key[0], key[1], key[2])
	dragging = true


func _end_drag(changed: bool) -> void:
	dragging = false
	if not changed:
		for key: Array in held:
			keys.edit(clip, key[0], key[1], null)
		held = []
		return
	_record(original, _current())


func _change(value: float, axis: int) -> void:
	page.set_playing(false)
	var v := _value()
	v[axis] = value
	if dragging:
		keys.edit(clip, joint, stamp, v)
		page.seek(page.time)
	else:
		_record(_current(), v)


func _record(before: Variant, after: Variant) -> void:
	if before == after:
		return
	page.set_playing(false)
	var others := []  # [joint, ms, before, after]
	if after != null:
		if held.is_empty():
			held = _held_pose()
		for key: Array in held:
			others.append([key[0], key[1], null, key[2]])
	elif keys.is_posed(clip) and stamp > 0 and stamp < Keys.LENGTHS[clip]:
		for bone: String in keys.tracks[clip]:
			if keys.tracks[clip][bone].has(stamp):
				others.append([bone, stamp, keys.tracks[clip][bone][stamp], null])
	held = []
	history.create_action(clip + " " + joint)
	for key: Array in others:
		if key[0] != joint or key[1] != stamp:
			history.add_do_method(keys.edit.bind(clip, key[0], key[1], key[3]))
			history.add_undo_method(keys.edit.bind(clip, key[0], key[1], key[2]))
	history.add_do_method(_write.bind(clip, joint, stamp, after))
	history.add_undo_method(_write.bind(clip, joint, stamp, before))
	history.commit_action()


func _write(action: String, bone: String, ms: int, value: Variant) -> void:
	keys.edit(action, bone, ms, value)
	shown_track = ""
	_jump(action, bone, ms)


func _jump(action: String, bone: String, ms: int) -> void:
	page.set_playing(false)
	if action != clip or Hero.AIR_KEYS.has(page._current) and stamp != ms:
		for i: int in page.clips.size():
			if page.clips[i].key == action:
				page.select_clip(i)
				break
	joint = bone
	%Joint.select(Keys.JOINTS.keys().find(joint))
	page.seek(page.time if Hero.AIR_KEYS.has(page._current) else ms / 1000.0)


func save() -> void:
	var err := keys.save_file()
	if err == OK:
		saved_tracks = keys.tracks.duplicate(true)
		_status()
		%PoseStatus.text = "已儲存  ·  下次開始戰鬥時載入"
	else:
		%PoseStatus.text = "儲存失敗  " + error_string(err)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(history):
		history.free()
