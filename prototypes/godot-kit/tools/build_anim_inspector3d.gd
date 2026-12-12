extends SceneTree
## Authoring tool: saves addons/proto_kit/anim_inspector3d.tscn (the 3D animation preview page). The saved scene is
## the editable source; re-running skips it unless `-- --force` (check `git diff` first).
##   timeout 120 godot --headless --path prototypes/godot-kit --script res://tools/build_anim_inspector3d.gd [-- --force]

const B = preload("res://addons/proto_kit/scene_builder.gd")


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var root := Control.new()
	root.name = "AnimInspector3D"
	root.set_script(load("res://addons/proto_kit/anim_inspector3d.gd"))
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := _add(root, ColorRect.new(), "Background") as ColorRect
	bg.color = Color(0.11, 0.12, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := _add(root, MarginContainer.new(), "Margin") as MarginContainer
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	var cols := _add(margin, HBoxContainer.new(), "Columns") as HBoxContainer
	cols.add_theme_constant_override("separation", 10)

	# Left: models, clips, chain.
	var left := _vbox(cols, "Left", 6)
	left.custom_minimum_size = Vector2(320, 0)
	_label(left, "ModelTitle", "模型（有骨架的 FBX／GLB）")
	var models := _add(left, ItemList.new(), "ModelList", true) as ItemList
	models.custom_minimum_size = Vector2(0, 130)
	_label(left, "ClipTitle", "動作（點一下播放，雙擊加入串接）")
	var clips := _add(left, ItemList.new(), "ClipList", true) as ItemList
	clips.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_label(left, "ChainTitle", "串接（依序播放）")
	var chain := _add(left, ItemList.new(), "ChainList", true) as ItemList
	chain.custom_minimum_size = Vector2(0, 110)
	var chain_buttons := _add(left, HBoxContainer.new(), "ChainButtons") as HBoxContainer
	for spec: Array in [["ChainAdd", "＋ 加入"], ["ChainRemove", "－ 移除"], ["ChainPlay", "▶ 播放串接"]]:
		var b := _add(chain_buttons, Button.new(), spec[0], true) as Button
		b.text = spec[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	var carry := _add(left, CheckBox.new(), "ChainCarry", true) as CheckBox
	carry.text = "下一段接在上一段結束的位置"
	carry.button_pressed = true
	var hint := _label(left, "DropHint", "把 FBX／GLB 拖進視窗就能載入（專案外的檔案也可以）。空白鍵播放，←→ 逐格")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(1, 1, 1, 0.6)

	# Middle: the 3D view and the transport.
	var mid := _vbox(cols, "Middle", 6)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var container := _add(mid, SubViewportContainer.new(), "ViewContainer", true) as SubViewportContainer
	container.stretch = true
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var viewport := _add(container, SubViewport.new(), "Viewport", true) as SubViewport
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	var camera := _add(viewport, Camera3D.new(), "Camera", true) as Camera3D
	camera.fov = 40.0
	camera.position = Vector3(2.5, 2.2, 3.5)
	var sun := _add(viewport, DirectionalLight3D.new(), "Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	var env_node := _add(viewport, WorldEnvironment.new(), "Environment") as WorldEnvironment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.68, 0.75)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.65, 0.7)
	env_node.environment = env
	var ground := _add(viewport, MeshInstance3D.new(), "Ground") as MeshInstance3D
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var grid := ShaderMaterial.new()
	grid.shader = load("res://addons/proto_kit/anim_inspector3d_grid.gdshader")
	ground.material_override = grid
	var pole := _add(viewport, MeshInstance3D.new(), "Pole", true) as MeshInstance3D  # height reference, 1.6 m
	var box := BoxMesh.new()
	box.size = Vector3(0.04, 1.6, 0.04)
	pole.mesh = box
	pole.position = Vector3(0.9, 0.8, 0)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.9, 0.25, 0.25)
	pole.material_override = pole_mat
	_add(viewport, Node3D.new(), "ModelRoot", true)
	var trail := _add(viewport, MeshInstance3D.new(), "Trail", true) as MeshInstance3D
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.albedo_color = Color(1.0, 0.85, 0.2)
	trail_mat.no_depth_test = true
	trail.material_override = trail_mat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var transport := _add(mid, HBoxContainer.new(), "Transport") as HBoxContainer
	for spec: Array in [["PrevButton", "◀ 上一格"], ["PlayButton", "暫停"], ["NextButton", "下一格 ▶"]]:
		var b := _add(transport, Button.new(), spec[0], true) as Button
		b.text = spec[1]
		b.custom_minimum_size = Vector2(100, 36)
		b.focus_mode = Control.FOCUS_NONE
	var timeline := _add(transport, HSlider.new(), "Timeline", true) as HSlider
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	timeline.focus_mode = Control.FOCUS_NONE
	var time_label := _label(transport, "TimeLabel", "0.00 / 0.00 s", true)
	time_label.custom_minimum_size = Vector2(210, 0)

	# Right: camera, playback options, readout, checks.
	var right := _vbox(cols, "Right", 6)
	right.custom_minimum_size = Vector2(320, 0)
	var cam_title := _label(right, "CamTitle", "鏡頭（左鍵拖曳旋轉，右鍵平移，滾輪縮放）")
	cam_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cams := _add(right, GridContainer.new(), "CamButtons") as GridContainer
	cams.columns = 5
	for spec: Array in [["CamFront", "前"], ["CamSide", "側"], ["CamBack", "後"], ["CamTop", "上"], ["CamThreeQuarter", "斜"]]:
		var b := _add(cams, Button.new(), spec[0], true) as Button
		b.text = spec[1]
		b.custom_minimum_size = Vector2(56, 32)
		b.focus_mode = Control.FOCUS_NONE
	_label(right, "SpeedTitle", "速度")
	_add(right, OptionButton.new(), "Speed", true)
	for spec: Array in [["LoopCheck", "循環（L）", true], ["FollowCheck", "鏡頭跟著腰部（F）", true],
			["InPlaceCheck", "原地播放，去掉水平位移（P）", false], ["TrailCheck", "腰部軌跡（黃線）", true]]:
		var c := _add(right, CheckBox.new(), spec[0], true) as CheckBox
		c.text = spec[1]
		c.button_pressed = spec[2]
		c.focus_mode = Control.FOCUS_NONE
	var info := _label(right, "Info", "選一個模型", true)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(0, 150)
	_label(right, "IssuesTitle", "檢查（點一列跳到那一刻）")
	var issues := _add(right, ItemList.new(), "Issues", true) as ItemList
	issues.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var result: Dictionary = B.save_scene(root, "res://addons/proto_kit/anim_inspector3d.tscn",
		{"overwrite": "--force" in OS.get_cmdline_user_args()})
	print("anim_inspector3d: ", "skipped (exists)" if result.get("skipped", false) else ("ok" if result.ok else result.error))
	quit(0 if result.ok else 1)


func _add(parent: Node, child: Node, node_name: String, unique: bool = false) -> Node:
	if unique:
		B.unique(child)
	return B.add(parent, child, node_name)


func _vbox(parent: Node, node_name: String, gap: int) -> VBoxContainer:
	var v := _add(parent, VBoxContainer.new(), node_name) as VBoxContainer
	v.add_theme_constant_override("separation", gap)
	return v


func _label(parent: Node, node_name: String, text: String, unique: bool = false) -> Label:
	var l := _add(parent, Label.new(), node_name, unique) as Label
	l.text = text
	return l
