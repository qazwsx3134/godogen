extends Control
## Interactive Paper-Doll Research Lab:
## Side-by-side comparison of real unpacked MapleStory WZ283 sprites (left) vs
## our modern Godot 4.7 Skeleton2D White-Model Rig (right).

const POSES: Array[StringName] = [
	&"idle", &"run", &"jump_up", &"jump_peak", &"jump_fall",
	&"swing_1", &"swing_2", &"swing_3", &"shoot", &"cast", &"mount_sit", &"downed",
]
const POSE_TO_WZ := {
	&"idle": "stand1/0",
	&"run": "walk1/0",
	&"jump_up": "jump/0",
	&"jump_peak": "jump/0",
	&"jump_fall": "jump/0",
	&"swing_1": "swingO1/2",
	&"swing_2": "swingO2/2",
	&"swing_3": "swingO3/2",
	&"shoot": "shoot1/1",
	&"cast": "heal/1",
	&"mount_sit": "sit/0",
	&"downed": "prone/0",
}
const HATS: Array[StringName] = [&"none", &"headband", &"full_helm"]
const WEAPONS: Array[StringName] = [&"sword", &"greatsword", &"bow", &"staff"]
const CJK_FONT := preload("res://assets/fonts/NotoSansTC.otf")
const LAB_SIZE := Vector2i(1440, 810)

@onready var _stage: Node2D = %Stage
@onready var _rig: Node2D = %Rig
@onready var _wz: Node2D = %WzPreview
@onready var _panel: Control = %InspectorPanel
@onready var _view_mode_opt: OptionButton = %ViewModeOption
@onready var _wz_pose_opt: OptionButton = %WzPoseOption
@onready var _wz_hair_opt: OptionButton = %WzHairOption
@onready var _wz_face_opt: OptionButton = %WzFaceOption
@onready var _wz_hat_opt: OptionButton = %WzHatOption
@onready var _wz_overall_opt: OptionButton = %WzOverallOption
@onready var _wz_weapon_opt: OptionButton = %WzWeaponOption
@onready var _pose_opt: OptionButton = %PoseOption
@onready var _hat_opt: OptionButton = %HatOption
@onready var _weapon_opt: OptionButton = %WeaponOption
@onready var _ratio_slider: HSlider = %RatioSlider
@onready var _ratio_val: Label = %RatioValue
@onready var _hue_slider: HSlider = %HueSlider
@onready var _overall_chk: CheckButton = %OverallCheck
@onready var _mount_chk: CheckButton = %MountCheck
@onready var _flip_chk: CheckButton = %FlipCheck
@onready var _anchor_chk: CheckButton = %AnchorCheck
@onready var _back_chk: CheckButton = %BackCheck
@onready var _info_lbl: Label = %InfoLabel

var _sim_run := false
var _wz_ids := {} # cat -> Array[int]


func _enter_tree() -> void:
	ThemeDB.fallback_font = CJK_FONT


func _ready() -> void:
	var win := get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_size = LAB_SIZE
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(1280, 720))

	for mode_name: String in ["並列對比 (WZ283 + 白模)", "僅 WZ283 楓之谷實圖", "僅 Skeleton2D 白模"]:
		_view_mode_opt.add_item(mode_name)
	_view_mode_opt.item_selected.connect(_on_view_mode)

	for p in POSES:
		_pose_opt.add_item(String(p))
	for h in HATS:
		_hat_opt.add_item(String(h))
	for w in WEAPONS:
		_weapon_opt.add_item(String(w))

	_setup_wz_controls()

	_pose_opt.item_selected.connect(_on_pose_selected)
	_hat_opt.item_selected.connect(func(i: int) -> void: _rig.hat_style = HATS[i]; _refresh_info())
	_weapon_opt.item_selected.connect(func(i: int) -> void: _rig.weapon_style = WEAPONS[i]; _refresh_info())
	_ratio_slider.value_changed.connect(_on_ratio_changed)
	_hue_slider.value_changed.connect(func(v: float) -> void: _rig.hair_hue_shift = v; _refresh_info())
	_overall_chk.toggled.connect(func(on: bool) -> void: _rig.mask_overall = on; _refresh_info())
	_mount_chk.toggled.connect(func(on: bool) -> void: _rig.mounted = on; _refresh_info())
	_flip_chk.toggled.connect(_on_flip_toggled)
	_anchor_chk.toggled.connect(_on_anchor_toggled)
	_back_chk.toggled.connect(func(on: bool) -> void:
		_rig.mask_back_facing = on
		if _wz.available:
			_wz.set_pose("ladder/0" if on else "stand1/0")
		_refresh_info()
	)
	resized.connect(_center_stage)

	_on_anchor_toggled(_anchor_chk.button_pressed)
	_on_ratio_changed(_ratio_slider.value)
	_on_view_mode(0 if _wz.available else 2)
	_center_stage()
	_refresh_info()


func _setup_wz_controls() -> void:
	if not _wz.available:
		_wz_pose_opt.add_item("(未偵測到 art/wz283_local/)")
		_wz_pose_opt.disabled = true
		for opt: OptionButton in [_wz_hair_opt, _wz_face_opt, _wz_hat_opt, _wz_overall_opt, _wz_weapon_opt]:
			opt.add_item("(無本地圖)")
			opt.disabled = true
		return

	for p: String in _wz.poses:
		_wz_pose_opt.add_item(p)
	var stand_idx: int = _wz.poses.find("stand1/0")
	if stand_idx >= 0:
		_wz_pose_opt.select(stand_idx)
	_wz_pose_opt.item_selected.connect(func(i: int) -> void:
		_wz.set_pose(_wz.poses[i])
		_refresh_info()
	)

	_fill_wz_cat("hair", _wz_hair_opt, false)
	_fill_wz_cat("face", _wz_face_opt, false)
	_fill_wz_cat("hat", _wz_hat_opt, true)
	_fill_wz_cat("overall", _wz_overall_opt, true)
	_fill_wz_cat("weapon", _wz_weapon_opt, true)


func _fill_wz_cat(cat: String, opt: OptionButton, allow_none: bool) -> void:
	var ids: Array[int] = []
	if allow_none:
		opt.add_item("無 (None)")
		ids.append(0)
	var items: Array = _wz.categories.get(cat, [])
	for it: Variant in items:
		var iid := int(it.id)
		var vslot := String(it.get("vslot", ""))
		var label := "%d (%s)" % [iid, vslot] if vslot != "" else str(iid)
		opt.add_item(label)
		ids.append(iid)
	_wz_ids[cat] = ids
	var cur := int(_wz.equipped.get(cat, 0))
	var sel := ids.find(cur)
	if sel >= 0:
		opt.select(sel)
	opt.item_selected.connect(func(i: int) -> void:
		_wz.set_slot(cat, _wz_ids[cat][i])
		_refresh_info()
	)


func _on_view_mode(idx: int) -> void:
	_view_mode_opt.select(idx)
	match idx:
		0: # Side-by-side
			_wz.visible = _wz.available
			_rig.visible = true
			_wz.position = Vector2(-34, 0)
			_rig.position = Vector2(34, 0)
		1: # WZ283 only
			_wz.visible = _wz.available
			_rig.visible = false
			_wz.position = Vector2.ZERO
		2: # Skeleton2D only
			_wz.visible = false
			_rig.visible = true
			_rig.position = Vector2.ZERO
	_refresh_info()


func _center_stage() -> void:
	if _stage == null or _panel == null:
		return
	var left_w := maxf(240.0, size.x - _panel.size.x - 48.0)
	_stage.position = Vector2(left_w * 0.5, size.y * 0.72)


func _process(delta: float) -> void:
	if _sim_run and not _rig.mounted:
		_rig.advance_run_distance(162.0 * delta)


func _on_pose_selected(idx: int) -> void:
	var pose := POSES[idx]
	_sim_run = (pose == &"run")
	if not _sim_run:
		_rig.play_pose(pose)
	if _wz.available and POSE_TO_WZ.has(pose):
		var wz_p: String = POSE_TO_WZ[pose]
		_wz.set_pose(wz_p)
		var wi: int = _wz.poses.find(wz_p)
		if wi >= 0:
			_wz_pose_opt.select(wi)
	_refresh_info()


func _on_flip_toggled(on: bool) -> void:
	_rig.facing_left = on
	_wz.facing_left = on
	_refresh_info()


func _on_anchor_toggled(on: bool) -> void:
	_rig.show_debug_anchors = on
	_wz.show_debug_anchors = on


func _on_ratio_changed(v: float) -> void:
	_rig.head_ratio = v
	_ratio_val.text = "%.2f 頭身" % v
	_refresh_info()


func _refresh_info() -> void:
	var ws: Vector2 = _rig.get_weapon_socket_local_position()
	var wz_info := "WZ parts:%d (%s)" % [_wz.get_resolved_part_count(), _wz.current_pose] if _wz.available else "WZ:未解包"
	_info_lbl.text = "%s\nRig FeetY: %.1f | Wpn:(%.1f,%.1f)" % [
		wz_info, _rig.get_feet_y_local(), ws.x, ws.y
	]
