extends Control
## 3D animation preview page. Pick a rigged model, play its clips and every clip from other files with the same bone
## names (Mixamo "without skin" exports, Kenney minis), scrub, step frames, orbit the camera, play in place, chain
## clips in order and read the automatic checks. Read-only: never writes the source files.
##   godot --path prototypes/<proto> res://addons/proto_kit/anim_inspector3d.tscn
##   ... -- --dir "D:/models/levi"          also every .fbx/.glb/.gltf in that folder (outside the project is fine)
##   ... -- --model res://models/hero.glb   one file
## Files dropped onto the window load too. Sources outside the project load at runtime (FBXDocument/GLTFDocument),
## without the project's import settings.

const AnimCheck = preload("res://addons/proto_kit/anim_check3d.gd")
const SPEEDS: Array[float] = [0.1, 0.25, 0.5, 1.0, 1.5, 2.0]
const EXTENSIONS: Array[String] = ["glb", "gltf", "fbx"]
## yaw, pitch in degrees; yaw 0 looks at the model's face (+Z).
const CAM_PRESETS := {"CamFront": Vector2(0, 8), "CamSide": Vector2(90, 8), "CamBack": Vector2(180, 8),
	"CamTop": Vector2(0, 85), "CamThreeQuarter": Vector2(35, 22)}
const SANE_HEIGHT := Vector2(0.2, 20.0)  ## metres; a model outside this is shown rescaled by a power of ten

## {label, path, scene: Node3D (kept out of the tree while not shown), skeleton, player, model: bool}
var sources: Array[Dictionary] = []
var model_index := -1
var clips: Array[Dictionary] = []  ## {key, label, length}
var chain: Array[String] = []  ## clip keys, played in order
var chain_mode := false
var playing := true
var time := 0.0
var display_scale := 1.0
var yaw := 35.0
var pitch := 22.0
var distance := 4.5
var pivot := Vector3(0, 1, 0)

var _model: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _clip := -1  ## index into clips in single-clip mode
var _current := ""  ## the key the player holds
var _segments: Array[Dictionary] = []  ## {key, start, length, step, offset, hips, start_pos}
var _issue_times: Array[float] = []
var _height_note := ""
var _pan_drag := false

@onready var _models: ItemList = %ModelList
@onready var _clip_list: ItemList = %ClipList
@onready var _chain_list: ItemList = %ChainList
@onready var _viewport: SubViewport = %Viewport
@onready var _camera: Camera3D = %Camera
@onready var _root: Node3D = %ModelRoot
@onready var _trail: MeshInstance3D = %Trail
@onready var _timeline: HSlider = %Timeline
@onready var _play: Button = %PlayButton
@onready var _speed: OptionButton = %Speed
@onready var _info: Label = %Info
@onready var _issues: ItemList = %Issues


func _ready() -> void:
	theme = Theme.new()  # the host project's theme may use a large font; this page is a desktop tool
	theme.default_font_size = 15
	var font := pick_font()
	if font != null:
		theme.default_font = font
	if get_tree().current_scene == self:  # run on its own: a landscape window even in a portrait project
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		get_window().size = Vector2i(1500, 900)
		get_window().move_to_center()
	get_window().files_dropped.connect(add_files)
	_models.item_selected.connect(select_model)
	_clip_list.item_selected.connect(select_clip)
	_clip_list.item_activated.connect(func(i: int) -> void: add_to_chain(clips[i].key))
	%ChainAdd.pressed.connect(func() -> void:
		for i in _clip_list.get_selected_items():
			add_to_chain(clips[i].key))
	%ChainRemove.pressed.connect(func() -> void:
		for i in _chain_list.get_selected_items():
			chain.remove_at(i)
		_refresh_chain())
	%ChainPlay.pressed.connect(play_chain)
	%ChainCarry.toggled.connect(func(_on: bool) -> void: _rebuild())
	_play.pressed.connect(func() -> void: set_playing(not playing))
	%PrevButton.pressed.connect(func() -> void: step_frame(-1))
	%NextButton.pressed.connect(func() -> void: step_frame(1))
	_timeline.value_changed.connect(func(v: float) -> void: seek(v))
	for s: float in SPEEDS:
		_speed.add_item("%sx" % s)
	_speed.select(SPEEDS.find(1.0))
	%InPlaceCheck.toggled.connect(func(_on: bool) -> void: _rebuild())
	%TrailCheck.toggled.connect(func(on: bool) -> void: _trail.visible = on)
	for cam: String in CAM_PRESETS:
		var preset: Vector2 = CAM_PRESETS[cam]
		get_node("%" + cam).pressed.connect(func() -> void:
			yaw = preset.x
			pitch = preset.y
			_place_camera())
	%ViewContainer.gui_input.connect(_on_view_input)
	_issues.item_selected.connect(func(i: int) -> void:
		if i < _issue_times.size() and _issue_times[i] >= 0.0:
			set_playing(false)
			seek(_issue_times[i]))
	for path in _cli_paths() + discover("res://"):
		add_file(path)
	_refresh_models()
	if model_index < 0 and _models.item_count > 0:
		select_model(0)
	elif _models.item_count == 0:
		_info.text = "找不到有骨架的模型。把 FBX／GLB 拖進視窗，或用 -- --dir <資料夾>。"
	_place_camera()


func _exit_tree() -> void:
	for s: Dictionary in sources:  # cached scenes live outside the tree
		if is_instance_valid(s.scene) and s.scene.get_parent() == null:
			s.scene.free()


func _process(delta: float) -> void:
	if not playing or _segments.is_empty():
		return
	var total := total_length()
	time += delta * SPEEDS[_speed.selected]
	if time > total:
		if %LoopCheck.button_pressed:
			time = fmod(time, total) if total > 0.0 else 0.0
		else:
			time = total
			set_playing(false)
	_apply()


# --- Sources ------------------------------------------------------------------------

## Every .glb/.gltf/.fbx under `dir`, skipping addons/, build/, hidden folders and folders with .gdignore.
func discover(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null or FileAccess.file_exists(dir.path_join(".gdignore")):
		return out
	for file: String in d.get_files():
		if file.get_extension().to_lower() in EXTENSIONS:
			out.append(dir.path_join(file))
	for sub: String in d.get_directories():
		if not sub.begins_with(".") and not (dir == "res://" and sub in ["addons", "build"]):
			out.append_array(discover(dir.path_join(sub)))
	return out


func _cli_paths() -> Array[String]:
	var out: Array[String] = []
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--model":
			out.append(args[i + 1])
		elif args[i] == "--dir":
			for file: String in DirAccess.get_files_at(args[i + 1]):
				if file.get_extension().to_lower() in EXTENSIONS:
					out.append(args[i + 1].path_join(file))
	return out


## Loads files (res:// or absolute) and lists the rigged ones. Called for dropped files too.
func add_files(paths: PackedStringArray) -> void:
	var first := -1
	for path in paths:
		var i := add_file(path)
		if first < 0 and i >= 0 and sources[i].model:
			first = i
	_refresh_models()
	if first >= 0:
		select_model(_model_row(first))
	elif model_index >= 0:
		select_model(_model_row(model_index))  # new clip sources may fit the shown model


## Returns the source index, or -1 when the file has no skeleton or failed to load.
func add_file(path: String) -> int:
	for i in sources.size():
		if sources[i].path == path:
			return i
	var scene := _load(path)
	if scene == null:
		return -1
	return add_source(path.get_file(), scene, path)


## `scene` is kept (not freed) when it has a Skeleton3D. Also the way tests feed in hand-built rigs.
func add_source(label: String, scene: Node3D, path := "") -> int:
	var skeletons := scene.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		scene.free()
		return -1
	var players := scene.find_children("*", "AnimationPlayer", true, false)
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	sources.append({"label": label, "path": path if path != "" else label, "scene": scene, "skeleton": skeletons[0],
		"player": players[0] if not players.is_empty() else null, "model": not meshes.is_empty()})
	return sources.size() - 1


func _load(path: String) -> Node3D:
	if path.begins_with("res://"):
		var packed := load(path) as PackedScene
		return packed.instantiate() as Node3D if packed else null
	var ext := path.get_extension().to_lower()
	var doc: GLTFDocument = FBXDocument.new() if ext == "fbx" else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if ext == "fbx" else GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_warning("anim_inspector3d: cannot load " + path)
		return null
	return doc.generate_scene(state) as Node3D


func _refresh_models() -> void:
	_models.clear()
	for i in sources.size():
		if sources[i].model:
			_models.add_item(sources[i].label)
			_models.set_item_metadata(_models.item_count - 1, i)


func _model_row(source: int) -> int:
	for row in _models.item_count:
		if _models.get_item_metadata(row) == source:
			return row
	return -1


# --- Model and clips ------------------------------------------------------------

func select_model(row: int) -> void:
	_models.select(row)
	model_index = _models.get_item_metadata(row)
	var src: Dictionary = sources[model_index]
	if _model:
		_root.remove_child(_model)
	_model = src.scene
	_root.add_child(_model)
	_skeleton = src.skeleton
	_player = src.player
	if _player == null:  # a model with no clips of its own still plays compatible ones
		_player = AnimationPlayer.new()
		_model.add_child(_player)
		src.player = _player
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var height := _measure_height(_model)
	display_scale = 1.0
	_height_note = "高 %.2f m" % height
	if height > 0.0 and (height < SANE_HEIGHT.x or height > SANE_HEIGHT.y):
		display_scale = pow(10.0, roundf(log(1.7 / height) / log(10.0)))
		_height_note = "原檔高 %.3f m，顯示時放大 ×%s（遊戲裡要在匯入設定修正）" % [height, String.num(display_scale)]
	_root.scale = Vector3.ONE * display_scale
	_collect_clips(model_index)
	chain.clear()
	_refresh_chain()
	distance = 3.0 * maxf(height * display_scale, 0.5)
	if not clips.is_empty():
		select_clip(0)
	else:
		_segments.clear()
		_info.text = "%s：沒有動作，也沒有骨架相同的動作檔。" % src.label


## The model's own clips, then every other source's clips that fit this skeleton, in libraries "ext<source>".
func _collect_clips(model: int) -> void:
	for lib: StringName in _player.get_animation_library_list():
		if String(lib).begins_with("ext"):
			_player.remove_animation_library(lib)
	clips.clear()
	var label: String = sources[model].label
	for key: StringName in _player.get_animation_list():
		clips.append({"key": String(key), "label": "%s（%s）" % [key, label], "length": _player.get_animation(key).length})
	var skel_path := String(_player.get_node(_player.root_node).get_path_to(_skeleton))
	for j in sources.size():
		var other: AnimationPlayer = sources[j].player
		if j == model or other == null:
			continue
		var lib := AnimationLibrary.new()
		for key: StringName in other.get_animation_list():
			var fit := AnimCheck.remap_clip(other.get_animation(key), skel_path, _skeleton)
			if fit.ok:
				var clip_name := String(key).replace("/", "_")
				lib.add_animation(clip_name, fit.anim)
				clips.append({"key": "ext%d/%s" % [j, clip_name], "label": "%s（%s）" % [key, sources[j].label], "length": fit.anim.length})
		if not lib.get_animation_list().is_empty():
			_player.add_animation_library("ext%d" % j, lib)
	_clip_list.clear()
	for c: Dictionary in clips:
		_clip_list.add_item("%s  %.2fs" % [c.label, c.length])


func select_clip(i: int) -> void:
	_clip_list.select(i)
	_clip = i
	chain_mode = false
	time = 0.0
	_rebuild()


func add_to_chain(key: String) -> void:
	chain.append(key)
	_refresh_chain()


func play_chain() -> void:
	if chain.is_empty():
		return
	chain_mode = true
	time = 0.0
	set_playing(true)
	_rebuild()


func _refresh_chain() -> void:
	_chain_list.clear()
	for key in chain:
		_chain_list.add_item(_clip_label(key))
	if chain_mode and chain.is_empty():
		chain_mode = false
		if _clip >= 0:
			_rebuild()
	elif chain_mode:
		_rebuild()


func _clip_label(key: String) -> String:
	for c: Dictionary in clips:
		if c.key == key:
			return c.label
	return key


# --- Analysis: segments, chain offsets, checks, trail ----------------------------

## Measures what is playing (one clip, or the chain) and rebuilds the checks and the hips trail.
func _rebuild() -> void:
	if _player == null or clips.is_empty():
		return
	var keys: Array[String] = []
	if chain_mode:
		keys.assign(chain)
	else:
		keys.append(clips[maxi(_clip, 0)].key)
	_segments.clear()
	var rows: Array = []  # [text, time]
	var points := PackedVector3Array()
	var start := 0.0
	var offset := Vector3.ZERO
	var carry: bool = %ChainCarry.button_pressed and not %InPlaceCheck.button_pressed
	var prev_end_pose: Array[Quaternion] = []
	var prev_end_pos := Vector3.ZERO
	for k in keys.size():
		var key := keys[k]
		var r := AnimCheck.report(_player, _skeleton, _model, StringName(key), display_scale)
		var path: PackedVector3Array = r.hips_path
		_player.seek(0.0, true)
		var first_pose := AnimCheck.pose_of(_skeleton)
		var start_pos: Vector3 = _skeleton.get_bone_pose_position(r.hips) if r.hips >= 0 else Vector3.ZERO
		if k > 0:
			if carry and not path.is_empty():
				var d := prev_end_pos - path[0]
				offset = Vector3(d.x, 0.0, d.z)
			var gap := AnimCheck.pose_gap(prev_end_pose, first_pose)
			if gap.deg > AnimCheck.GAP_DEGREES:
				rows.append(["⚠ 接縫 %d→%d：%s 差 %.0f°（會跳）" % [k, k + 1, _skeleton.get_bone_name(gap.bone), gap.deg], start])
			else:
				rows.append(["✓ 接縫 %d→%d：姿勢接得上（最大差 %.1f°）" % [k, k + 1, gap.deg], start])
		_player.seek(r.length, true)
		prev_end_pose = AnimCheck.pose_of(_skeleton)
		if not path.is_empty():
			prev_end_pos = path[path.size() - 1] + offset
			for p in path:
				points.append(p + offset)
		_segments.append({"key": key, "start": start, "length": r.length, "step": r.step, "offset": offset,
			"hips": r.hips, "start_pos": start_pos})
		var tag := "" if keys.size() == 1 else "[%d] " % (k + 1)
		for pop: Dictionary in r.pops.slice(0, 5):
			rows.append(["⚠ %st=%.2f %s 單幀轉 %.0f°" % [tag, pop.t, pop.bone, pop.deg], start + pop.t])
		if r.lowest.y < -0.03:
			rows.append(["⚠ %s腳低於地面 %.0f cm（t=%.2f）" % [tag, -r.lowest.y * 100.0, r.lowest.t], start + r.lowest.t])
		if path.size() > 1:
			var travel: Vector3 = path[path.size() - 1] - path[0]
			var flat := Vector2(travel.x, travel.z).length()
			if flat > 0.05 or absf(travel.y) > 0.05:
				rows.append(["• %s腰部位移：水平 %.2f m、垂直 %+.2f m（root motion）" % [tag, flat, travel.y], start])
		start += r.length
	_current = ""
	_issues.clear()
	_issue_times.clear()
	_issues.add_item(_height_note)
	_issue_times.append(-1.0)
	for row: Array in rows:
		_issues.add_item(row[0])
		_issue_times.append(row[1])
	_draw_trail(points)
	_timeline.max_value = total_length()
	_timeline.step = 0.001
	_apply()


func _draw_trail(points: PackedVector3Array) -> void:
	var mesh := ImmediateMesh.new()
	if points.size() > 1:
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for p in points:
			mesh.surface_add_vertex(p)
		mesh.surface_end()
	_trail.mesh = mesh


func _measure_height(scene: Node3D) -> float:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var node: Node = mi
		while node != null and node != scene.get_parent():
			if node is Node3D:
				xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.size.y


# --- Playback -------------------------------------------------------------------

func total_length() -> float:
	if _segments.is_empty():
		return 0.0
	var last: Dictionary = _segments[_segments.size() - 1]
	return last.start + last.length


func set_playing(on: bool) -> void:
	playing = on
	_play.text = "暫停" if on else "播放"


func seek(t: float) -> void:
	time = clampf(t, 0.0, total_length())
	_apply()


func step_frame(dir: int) -> void:
	set_playing(false)
	var seg := _segment_at(time)
	if seg.is_empty():
		return
	seek(time + dir * float(seg.step))


func _segment_at(t: float) -> Dictionary:
	for seg: Dictionary in _segments:
		if t <= seg.start + seg.length + 0.0001:
			return seg
	return {} if _segments.is_empty() else _segments[_segments.size() - 1]


## Poses the model for `time`: the segment's clip, its chain offset, in-place, camera follow, the readout.
func _apply() -> void:
	var seg := _segment_at(time)
	if seg.is_empty():
		return
	if _current != seg.key:
		_current = seg.key
		_player.play(StringName(seg.key))
	var local := clampf(time - float(seg.start), 0.0, seg.length)
	_player.seek(local, true)
	var hips: int = seg.hips
	if %InPlaceCheck.button_pressed and hips >= 0:
		var p := _skeleton.get_bone_pose_position(hips)
		var s: Vector3 = seg.start_pos
		_skeleton.set_bone_pose_position(hips, Vector3(s.x, p.y, s.z))
	_root.position = seg.offset
	var hip_pos := Vector3.ZERO
	if hips >= 0:
		hip_pos = _root.position + AnimCheck.bone_position(_skeleton, hips, _model) * display_scale
	if %FollowCheck.button_pressed:
		pivot = hip_pos
		_place_camera()
	_timeline.set_value_no_signal(time)
	var frame := int(round(local / float(seg.step)))
	%TimeLabel.text = "%.2f / %.2f s  第 %d 格" % [time, total_length(), frame]
	var lowest := INF
	for f in AnimCheck.foot_bones(_skeleton):
		lowest = minf(lowest, AnimCheck.bone_position(_skeleton, f, _model).y * display_scale)
	_info.text = "%s\n%s\n骨頭 %d 根\n%s\n腰部 (%.2f, %.2f, %.2f) m\n腳最低 %s" % [
		sources[model_index].label, _height_note, _skeleton.get_bone_count(), _clip_label(seg.key),
		hip_pos.x, hip_pos.y, hip_pos.z, "%.2f m" % lowest if lowest < INF else "—"]


# --- Camera ---------------------------------------------------------------------

func _place_camera() -> void:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	_camera.position = pivot + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * distance
	_camera.look_at(pivot, Vector3.UP if absf(pitch) < 89.0 else Vector3.FORWARD)


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if m.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= m.relative.x * 0.4
			pitch = clampf(pitch + m.relative.y * 0.3, -10.0, 89.0)
			_place_camera()
		elif m.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			%FollowCheck.button_pressed = false
			var basis := _camera.global_transform.basis
			pivot += (-basis.x * m.relative.x + basis.y * m.relative.y) * distance * 0.002
			_place_camera()
	elif event is InputEventMouseButton and event.pressed:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance * 0.9, 0.3)
			_place_camera()
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * 1.1, 200.0)
			_place_camera()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_SPACE: set_playing(not playing)
		KEY_LEFT: step_frame(-1)
		KEY_RIGHT: step_frame(1)
		KEY_F: %FollowCheck.button_pressed = not %FollowCheck.button_pressed
		KEY_L: %LoopCheck.button_pressed = not %LoopCheck.button_pressed
		KEY_P: %InPlaceCheck.button_pressed = not %InPlaceCheck.button_pressed
		_: return
	get_viewport().set_input_as_handled()


## A font with CJK glyphs: the project's custom GUI font, else the first .ttf/.otf in the project, else a system font.
## ponytail: same lookup as sprite_inspector.gd; share it once a third page needs it.
func pick_font() -> Font:
	var custom := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
	if custom != "" and ResourceLoader.exists(custom):
		return load(custom)
	for path in _fonts("res://"):
		return load(path)
	var system := SystemFont.new()
	system.font_names = PackedStringArray(["PingFang TC", "Noto Sans CJK TC", "Microsoft JhengHei", "Noto Sans TC", "sans-serif"])
	return system


func _fonts(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null or FileAccess.file_exists(dir.path_join(".gdignore")):
		return out
	for file: String in d.get_files():
		if file.get_extension().to_lower() in ["ttf", "otf"]:
			out.append(dir.path_join(file))
			return out
	for sub: String in d.get_directories():
		if not sub.begins_with(".") and not (dir == "res://" and sub in ["addons", "build"]):
			out.append_array(_fonts(dir.path_join(sub)))
			if not out.is_empty():
				return out
	return out
