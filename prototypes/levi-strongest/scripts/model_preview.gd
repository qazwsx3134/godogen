extends "res://addons/proto_kit/anim_inspector3d.gd"
## F6 preview of the combat rigs, including the post-import libraries and local skins.
const View = preload("res://scripts/view3d.gd")
const Hero = preload("res://scripts/levi_h3d.gd")
const NAMES := {
	"idle": "待機", "aim": "蓄力", "fly": "起飛", "glide": "空中疾跑",
	"stride_1": "① 射索姿勢", "stride_2": "② 飛行姿勢",
	"stride_3": "③ 射索姿勢", "stride_4": "④ 飛行姿勢",
	"slash_left": "左手斬擊", "slash_right": "右手斬擊",
	"kick": "蹬牆", "land": "落地", "Cape_Gust": "斗篷飄動", "walk": "步行",
	"die": "向前倒下", "attack-melee-right": "基礎攻擊", "sprint": "衝刺", "holding-both": "瞄準"
}
const GIANTS := {&"normal": "一般巨人", &"abnormal": "奇行種", &"armored": "硬質化巨人"}
const CHIEFS := ["野獸巨人", "女巨人", "超大型巨人"]
const SPECIALS := {&"normal": "橫掃 · Melee_Hook", &"abnormal": "突擊 · Shield_Dash",
	&"armored": "重踏 · NinjaJump_Land", &"boss": "重拳 · Punch_Cross"}


const PREVIEW_SIZE := Vector2i(1600, 850)


func _ready() -> void:
	if get_tree().current_scene == self and DisplayServer.get_name() != "headless":
		# The editor can lock its embedded game to the project's portrait aspect.
		var embedded := "--wid" in OS.get_cmdline_args()
		if not embedded:
			_widen(get_window())
		await get_tree().process_frame
		if embedded or get_window().size.x <= get_window().size.y:
			_open_native_preview()
	_register(&"levi", "里維", "")
	for kind: StringName in GIANTS:
		_register(kind, GIANTS[kind], View.PREVIEW_MODELS[kind])
	for i: int in CHIEFS.size():
		_register(&"boss", CHIEFS[i], View.CHAPTER_MODELS[i])
	super._ready()
	%SfxToggle.toggled.connect(func(_on: bool) -> void: _show_panels(true))
	if get_tree().current_scene == self:
		_widen.call_deferred(get_window())


func _open_native_preview() -> void:
	var host := Window.new()
	host.visible = false
	host.force_native = true
	get_tree().root.add_child(host)
	host.close_requested.connect(get_tree().quit)
	get_tree().current_scene = host
	reparent(host)
	_widen(host)
	host.show()


func _widen(host: Window) -> void:
	host.title = "Levi Strongest · 模型、動作與音效"
	host.content_scale_size = PREVIEW_SIZE
	host.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if DisplayServer.get_name() != "headless":
		var area := DisplayServer.screen_get_usable_rect(host.current_screen)
		host.size = Vector2i(area.size * 0.94).min(Vector2i(1920, 1000))
		host.size.y = mini(host.size.y, roundi(host.size.x * 0.56))
		host.move_to_center()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if %PoseEditor.visible and event.keycode == KEY_E:
		var toggle: Button = %PoseEditor.get_node("%PoseToggle")
		toggle.button_pressed = not toggle.button_pressed
		get_viewport().set_input_as_handled()
	elif %PoseEditor.visible and event.ctrl_pressed and event.keycode in [KEY_Z, KEY_Y]:
		if event.keycode == KEY_Y or event.shift_pressed:
			%PoseEditor.history.redo()
		else:
			%PoseEditor.history.undo()
		get_viewport().set_input_as_handled()
	elif %PoseEditor.visible and event.ctrl_pressed and event.keycode == KEY_S:
		%PoseEditor.save()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_TAB:
		_show_panels(not %Left.visible)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_M:
		%SfxToggle.button_pressed = not %SfxToggle.button_pressed
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_1, KEY_2, KEY_3] and model_index >= 0 and GIANTS.has(sources[model_index].get("kind")):
		_model.set_skin(View.Look.FIELD_SKINS[event.keycode - KEY_1])
		get_viewport().set_input_as_handled()


## The sound library takes the place of the right column, next to the clip list.
func _show_panels(open: bool) -> void:
	%Left.visible = open
	%Right.visible = open and not %SfxToggle.button_pressed
	%SfxLibrary.visible = open and %SfxToggle.button_pressed


func _register(kind: StringName, label: String, key: String) -> void:
	var actor: Node3D = Hero.new() if kind == &"levi" and Hero.available() else View.ACTORS[kind].instantiate()
	_root.add_child(actor)
	if kind != &"levi":
		actor.dress(kind, key)
		if actor.skin_key == "":
			label += "（替代模型）"
	elif actor is Hero:
		actor.set_look(Vector2.DOWN, 0.0)
		for beat_key: Variant in Hero.AIR_KEYS:
			var beat: Animation = actor.anim.get_animation("glide").duplicate()
			beat.length = 1.4
			actor.anim.get_animation_library("").add_animation(beat_key, beat)
		if actor.cape:
			actor.cape.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			# A held pose lets the viewer scrub all four cape channels on their own.
			var pose: Animation = actor.anim.get_animation("idle").duplicate()
			pose.length = actor.cape.get_animation("Cape_Gust").length
			actor.anim.get_animation_library("").add_animation("Cape_Gust", pose)
	else:
		label += "（替代模型）"
	_root.remove_child(actor)
	var index := add_source(label, actor)
	# The cape also has an AnimationPlayer and can precede the skeleton player.
	sources[index].player = actor.anim
	actor.anim.playback_default_blend_time = 0.0
	actor.anim.speed_scale = 1.0
	sources[index].kind = kind


func pick_font() -> Font:
	return preload("res://assets/fonts/jf-openhuninn-2.1.ttf")


## Only list the assembled characters, never props or raw animation donors.
func discover(_dir: String) -> Array[String]:
	return []


func _collect_clips(model: int) -> void:
	var kind: StringName = sources[model].get("kind", &"")
	clips.clear()
	_clip_list.clear()
	for key: String in _player.get_animation_list():
		if key == "RESET":
			continue
		var label := str(NAMES.get(key, key)) + (" · " + key if NAMES.has(key) else "")
		if key == "die" and kind == &"normal":
			label = "直接前倒 · die"
		if key == "walk":
			label = "奇行步態 · Zombie" if kind == &"abnormal" else "自然步行 · Walk"
		if key == "giant/strike":
			label = SPECIALS[kind]
		var length := _player.get_animation(key).length
		clips.append({"key": key, "label": label, "length": length})
		_clip_list.add_item("%s   %.2f s" % [label, length])


func select_model(row: int) -> void:
	chain_mode = false
	_clip = -1
	super.select_model(row)
	if clips.is_empty():
		return
	var preferred := "glide" if _model is Hero else "giant/strike"
	for i: int in clips.size():
		if clips[i].key == preferred:
			select_clip(i)
			break
	# Bone attachments have no reliable bounds until the first skeleton update.
	var frame_height := 2.55 if _model is Hero else _measure_height(_model) * display_scale
	distance = frame_height * 1.77
	pivot = Vector3.UP * frame_height * 0.5
	_place_camera()


func set_playing(on: bool) -> void:
	super.set_playing(on)
	if _model is Hero:
		_model.preview_sway = on
		if not _segments.is_empty():
			_apply()


func _process(delta: float) -> void:
	if _model is Hero:
		_model.preview_sway = playing
	if playing and _model is Hero and _model.cape and _current != "Cape_Gust":
		# Let the wind finish a full cycle even during short looping poses.
		_model.cape.advance(delta * SPEEDS[_speed.selected])
	super._process(delta)


func _apply() -> void:
	# Clamping the timeline to a shorter clip can seek to its end and stop playback.
	if _player and not _player.is_playing():
		_current = ""
	super._apply()
	if not _segments.is_empty():
		%PoseEditor.sync(self)
	if _model is Hero and _model.cape and _current == "Cape_Gust":
		_model.cape.seek(time - float(_segment_at(time).start), true)
