extends SceneTree
## Generator for the idle hunting scenes: map scenes (scenes/maps/), mob, damage number, list row, name tag,
## hunt field, and the theme font.
## godot --headless --path . --script res://tools/build_hunt.gd [-- --overwrite]
## Applied 2026-12-01 (fifth pass: bag with the equipment column, ranged monster shot). Existing files are
## skipped; the scenes are the source now. Pass --overwrite only when nobody has edited them by hand.

const SceneBuilder = preload("res://addons/proto_kit/scene_builder.gd")
const GROUND_Y := 214.0
const PLATFORM_Y := 152.0  # 62 px up: needs the double jump (one tier only: no ladders, spec §4.5)
# Per map: width, platforms [left x, width], spawns [x, 0 ground | 1 platform] (the map uses the first N, N =
# its monster count), and town NPCs [node, name tag, prop, x, scale].
const LAYOUTS := {
	"town": {"w": 720, "platforms": [], "spawns": [], "start": 110,
		"npcs": [["Shop", "道具商", "item_rack", 240, 0.9], ["Instructor", "轉職教官", "tent", 400, 1.0],
			["Cook", "", "cook_rack", 560, 0.62]]},
	"trail": {"w": 1440, "platforms": [[380, 280], [900, 280]],
		"spawns": [[250, 0], [470, 1], [780, 0], [1000, 1], [1300, 0], [590, 1], [330, 0], [1110, 1], [850, 0]]},
	"ridge": {"w": 1440, "platforms": [[240, 220], [640, 260], [1080, 240]],
		"spawns": [[170, 0], [330, 1], [560, 0], [700, 1], [1000, 0], [840, 1], [1380, 0], [1190, 1]]},
	"mushwood": {"w": 1600, "platforms": [[300, 300], [760, 220], [1150, 300]],
		"spawns": [[200, 0], [380, 1], [650, 0], [860, 1], [1050, 0], [1300, 1], [1500, 0], [520, 1], [930, 0]]},
	"ruins": {"w": 1600, "platforms": [[200, 260], [620, 360], [1180, 260]],
		"spawns": [[140, 0], [300, 1], [520, 0], [700, 1], [1080, 0], [1300, 1], [1520, 0], [880, 1], [1000, 0]]},
	"starfall": {"w": 1760, "platforms": [[260, 280], [700, 280], [1140, 280], [1500, 200]],
		"spawns": [[180, 0], [380, 1], [620, 0], [820, 1], [1060, 0], [1260, 1], [1600, 1], [1700, 0], [1400, 0]]},
}
const BUTTON := "res://scenes/fantasy_button.tscn"
const SLOT := "res://scenes/fantasy_slot.tscn"
const THEME := "res://scenes/fantasy_theme.tres"

var overwrite := "--overwrite" in OS.get_cmdline_user_args()
var font: Font


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	font = load("res://assets/fonts/NotoSansTC.otf")
	var ok := _theme_font() and _maps() and _mob() and _number() and _list_row() and _name_tag() and _field()
	quit(0 if ok else 1)


func _save(root: Node, path: String, refs := []) -> bool:
	var r := SceneBuilder.save_scene(root, path, {"overwrite": overwrite, "expected_refs": refs})
	print(path, " ", r)
	return r.ok


## The godot-ui fantasy theme ships without a font; give it Noto Sans TC (CJK) once.
func _theme_font() -> bool:
	var theme: Theme = load(THEME)
	if theme.default_font == font:
		return true
	theme.default_font = font
	var err := ResourceSaver.save(theme, THEME)
	print(THEME, " font ", err)
	return err == OK


func _flat(color: Color, radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s


func _maps() -> bool:
	for id: String in LAYOUTS:
		var l: Dictionary = LAYOUTS[id]
		var map := Node2D.new()
		map.name = "Map"
		map.set_meta("width", float(l.w))
		var ground := StaticBody2D.new()
		ground.position = Vector2(0, GROUND_Y)
		SceneBuilder.add(ground, _surface(l.w, 120), "Surface")
		SceneBuilder.add(ground, _box_shape(Vector2(l.w, 115), Vector2(l.w / 2.0, 57.5)), "CollisionShape2D")
		SceneBuilder.add(map, ground, "Ground")
		var platforms := Node2D.new()
		for i: int in l.platforms.size():
			var p: Array = l.platforms[i]
			var body := StaticBody2D.new()
			body.position = Vector2(p[0], PLATFORM_Y)
			body.collision_layer = 2  # player.gd PLATFORM_LAYER: one-way, can drop through
			body.collision_mask = 0
			SceneBuilder.add(body, _surface(p[1], 26), "Surface")
			var shape := _box_shape(Vector2(p[1], 8), Vector2(p[1] / 2.0, 4))
			shape.one_way_collision = true
			SceneBuilder.add(body, shape, "CollisionShape2D")
			SceneBuilder.add(platforms, body, "Platform%d" % (i + 1))
		SceneBuilder.add(map, platforms, "Platforms")
		var walls := StaticBody2D.new()
		for side: Array in [["West", -10.0], ["East", l.w + 10.0]]:
			SceneBuilder.add(walls, _box_shape(Vector2(20, 500), Vector2(side[1], 0)), side[0])
		SceneBuilder.add(map, walls, "Walls")
		var start := Marker2D.new()
		start.position = Vector2(l.get("start", 120), GROUND_Y)
		SceneBuilder.add(map, start, "Start")
		var spawns := Node2D.new()
		for i: int in l.spawns.size():
			var m := Marker2D.new()
			m.position = Vector2(l.spawns[i][0], PLATFORM_Y if l.spawns[i][1] == 1 else GROUND_Y)
			SceneBuilder.add(spawns, m, "Spawn%d" % (i + 1))
		SceneBuilder.add(map, spawns, "Spawns")
		var npcs := Node2D.new()
		for n: Array in l.get("npcs", []):
			var npc := Node2D.new()
			npc.position = Vector2(n[3], GROUND_Y)
			npc.set_meta("tag", n[1])
			var art := Sprite2D.new()
			art.texture = load("res://art/final/props/%s.png" % n[2])
			art.scale = Vector2.ONE * n[4]
			art.position = Vector2(0, -art.texture.get_height() * n[4] / 2.0 + 4.0)
			SceneBuilder.add(npc, art, "Art")
			SceneBuilder.add(npcs, npc, n[0])
		SceneBuilder.add(map, npcs, "Npcs")
		if not _save(map, "res://scenes/maps/%s.tscn" % id):
			return false
	return true


## One row of a list overlay (maps, skills, shop): title and detail on the left, up to two buttons on the right.
func _list_row() -> bool:
	var row := HBoxContainer.new()
	row.name = "ListRow"
	row.custom_minimum_size = Vector2(780, 76)
	row.add_theme_constant_override("separation", 14)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	SceneBuilder.add(row, info, "Info")
	SceneBuilder.add(info, SceneBuilder.unique(_label("標題", "PanelHeader", 22)), "Title")
	var detail := _label("說明", "", 17)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SceneBuilder.add(info, SceneBuilder.unique(detail), "Detail")
	for b: String in ["Action2", "Action"]:
		var button := _button("動作")
		button.custom_minimum_size = Vector2(130, 60)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.visible = b == "Action"
		SceneBuilder.add(row, SceneBuilder.unique(button), b)
	return _save(row, "res://scenes/list_row.tscn", [BUTTON])


## NPC name tag, placed in UI space over the world each frame (like damage numbers).
func _name_tag() -> bool:
	var tag := Label.new()
	tag.name = "NameTag"
	tag.add_theme_font_override("font", font)
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_constant_override("outline_size", 7)
	tag.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.12))
	tag.add_theme_color_override("font_color", Color(1, 0.93, 0.7))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.text = "道具商"
	return _save(tag, "res://scenes/name_tag.tscn")


func _mob() -> bool:
	var mob := Node2D.new()
	mob.name = "Mob"
	mob.set_script(load("res://scripts/mob.gd"))
	var shadow := Polygon2D.new()
	shadow.color = Color(0, 0, 0, 0.28)
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 3.0))
	shadow.polygon = pts
	SceneBuilder.add(mob, SceneBuilder.unique(shadow), "Shadow")
	SceneBuilder.add(mob, SceneBuilder.unique(Sprite2D.new()), "Art")
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(-12, -30)
	bar.size = Vector2(24, 3)
	bar.custom_minimum_size = Vector2(24, 3)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat(Color(0.1, 0.05, 0.08), 1))
	bar.add_theme_stylebox_override("fill", _flat(Color(0.9, 0.25, 0.25), 1))
	SceneBuilder.add(mob, SceneBuilder.unique(bar), "HpBar")
	return _save(mob, "res://scenes/mob.tscn")


func _number() -> bool:
	var n := Label.new()
	n.name = "DamageNumber"
	n.set_script(load("res://scripts/damage_number.gd"))
	n.add_theme_font_override("font", font)
	n.add_theme_font_size_override("font_size", 38)  # UI pixels at 1440×810
	n.add_theme_constant_override("outline_size", 10)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.text = "128"
	return _save(n, "res://scenes/damage_number.tscn")


func _field() -> bool:
	var top := Node2D.new()
	top.name = "HuntField"
	top.set_script(load("res://scripts/hunt_field.gd"))

	# The pixel world renders natively at 480×270 in a SubViewport (same as camp / Ridge Run, so Parallax2D and
	# the camera behave identically) and is scaled 3× integer onto the 1440×810 non-pixel UI canvas.
	var screen := CanvasLayer.new()
	screen.layer = -1
	SceneBuilder.add(top, screen, "Screen")
	var view := SubViewportContainer.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.stretch_shrink = 3
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneBuilder.add(screen, SceneBuilder.unique(view), "View")
	var root := SubViewport.new()
	root.snap_2d_transforms_to_pixel = true
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.audio_listener_enable_2d = true
	SceneBuilder.add(view, SceneBuilder.unique(root), "World")

	# Parallax layers copied from Ridge Run so both maps share one look.
	var ridge: Node = load("res://scenes/ridge_run.tscn").instantiate()
	for layer: String in ["Sky", "Far", "Mid", "Near", "Closest"]:
		SceneBuilder.add(root, ridge.get_node(layer).duplicate(), layer)
	ridge.free()

	# The current map scene (scenes/maps/<id>.tscn) is instanced here at runtime: which map is save data.
	SceneBuilder.add(root, SceneBuilder.unique(Node2D.new()), "MapSlot")
	SceneBuilder.add(root, SceneBuilder.unique(Node2D.new()), "Mobs")

	var player := SceneBuilder.instance("res://scenes/player.tscn")
	player.position = Vector2(120, GROUND_Y)
	player.collision_mask = 3  # ground + one-way platforms
	SceneBuilder.add(root, SceneBuilder.unique(player), "Player")

	var slash := Polygon2D.new()
	slash.color = Color(1, 0.97, 0.82, 0.95)
	slash.polygon = PackedVector2Array([Vector2(-2, -14), Vector2(8, -10), Vector2(14, 0), Vector2(8, 10),
		Vector2(-2, 14), Vector2(5, 6), Vector2(8, 0), Vector2(5, -6)])
	slash.modulate = Color(1, 1, 1, 0)
	slash.z_index = 5
	SceneBuilder.add(root, SceneBuilder.unique(slash), "Slash")

	# Attack frames (spec §8.2): the weapon is shown only while swinging; sparks burst on the impact frame.
	var weapon := Sprite2D.new()
	weapon.texture = load("res://assets/items/short_sword_01.png")
	weapon.scale = Vector2(0.36, 0.36)
	weapon.offset = Vector2(14, -14)  # the icon's grip sits bottom-left: pivot there
	weapon.z_index = 3
	weapon.visible = false
	SceneBuilder.add(root, SceneBuilder.unique(weapon), "Weapon")
	var spark := CPUParticles2D.new()
	spark.emitting = false
	spark.one_shot = true
	spark.amount = 12
	spark.lifetime = 0.28
	spark.explosiveness = 1.0
	spark.spread = 180.0
	spark.gravity = Vector2(0, 160)
	spark.initial_velocity_min = 50.0
	spark.initial_velocity_max = 120.0
	spark.damping_min = 80.0
	spark.damping_max = 140.0
	spark.scale_amount_min = 1.0
	spark.scale_amount_max = 2.0
	spark.color = Color(1, 0.9, 0.6)
	spark.z_index = 6
	SceneBuilder.add(root, SceneBuilder.unique(spark), "Spark")
	# A ranged monster's shot (spec §4.4): flies from the monster to the player, then the hit lands.
	var shot := Polygon2D.new()
	var shot_pts := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		shot_pts.append(Vector2(cos(a), sin(a)) * 3.5)
	shot.polygon = shot_pts
	shot.color = Color(0.6, 0.85, 1.0)
	shot.visible = false
	SceneBuilder.add(root, SceneBuilder.unique(shot), "Shot")

	var rig := SceneBuilder.instance("res://scenes/camera_rig.tscn")
	rig.process_priority = 20
	rig.position = Vector2(240, 170)
	rig.set("limits", Rect2(0, -80, 1440, 413))  # set per map at runtime
	rig.set("look_ahead_distance", 60.0)
	SceneBuilder.add(root, SceneBuilder.unique(rig), "CameraRig")
	var sfx := Node.new()
	sfx.set_script(load("res://scripts/sfx.gd"))
	SceneBuilder.add(top, SceneBuilder.unique(sfx), "Sfx")

	var hud := CanvasLayer.new()
	SceneBuilder.add(top, hud, "Hud")
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = load(THEME)
	SceneBuilder.add(hud, ui, "Ui")
	# Damage numbers float in UI space over the world (crisp, non-pixel), under every panel.
	var floaters: Control = _ignore(Control.new())
	floaters.set_anchors_preset(Control.PRESET_FULL_RECT)
	SceneBuilder.add(ui, SceneBuilder.unique(floaters), "Numbers")
	var tags: Control = _ignore(Control.new())
	tags.set_anchors_preset(Control.PRESET_FULL_RECT)
	SceneBuilder.add(ui, SceneBuilder.unique(tags), "Tags")
	_hud(ui)
	SceneBuilder.add(top, SceneBuilder.instance("res://addons/proto_kit/orientation_guard.tscn"), "OrientationGuard")
	return _save(top, "res://scenes/hunt_field.tscn", ["res://scenes/player.tscn", "res://scenes/camera_rig.tscn",
		"res://addons/proto_kit/orientation_guard.tscn", BUTTON, SLOT])


func _round(color: Color, radius: int) -> StyleBoxFlat:
	var s := _flat(color, radius)
	s.set_border_width_all(3)
	s.border_color = Color(1, 1, 1, 0.35)
	return s


## Manual play (auto off): a floating stick on the left, jump and attack on the right (spec §4.6).
func _manual(ui: Control) -> void:
	var manual: Control = _ignore(Control.new())
	manual.set_anchors_preset(Control.PRESET_FULL_RECT)
	manual.visible = false
	SceneBuilder.add(ui, SceneBuilder.unique(manual), "ManualControls")
	var stick := Control.new()
	stick.anchor_top = 0.3
	stick.anchor_right = 0.45
	stick.anchor_bottom = 0.86
	stick.set_script(load("res://addons/proto_kit/floating_stick.gd"))
	SceneBuilder.add(manual, SceneBuilder.unique(stick), "Stick")
	var base := Panel.new()
	base.size = Vector2(200, 200)
	base.add_theme_stylebox_override("panel", _round(Color(0.1, 0.1, 0.15, 0.35), 100))
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneBuilder.add(stick, SceneBuilder.unique(base), "Base")
	var knob := Panel.new()
	knob.size = Vector2(90, 90)
	knob.position = Vector2(55, 55)
	knob.add_theme_stylebox_override("panel", _round(Color(1, 0.95, 0.85, 0.6), 45))
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneBuilder.add(base, SceneBuilder.unique(knob), "Knob")
	var pad := HBoxContainer.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pad.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pad.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pad.offset_right = -60
	pad.offset_bottom = -120
	pad.alignment = BoxContainer.ALIGNMENT_END
	pad.add_theme_constant_override("separation", 22)
	SceneBuilder.add(manual, pad, "Pad")
	var jump := _button("跳")
	jump.custom_minimum_size = Vector2(120, 120)
	jump.size_flags_vertical = Control.SIZE_SHRINK_END
	SceneBuilder.add(pad, SceneBuilder.unique(jump), "JumpButton")
	var attack := _button("攻擊")
	attack.custom_minimum_size = Vector2(160, 160)
	SceneBuilder.add(pad, SceneBuilder.unique(attack), "AttackButton")


func _surface(width: float, height: float) -> Sprite2D:
	var surface := Sprite2D.new()
	surface.texture = load("res://art/final/ground.png")
	surface.centered = false
	surface.region_enabled = true
	surface.region_rect = Rect2(0, 0, width, height)
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return surface


func _box_shape(size: Vector2, at: Vector2) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	c.position = at
	return c


func _label(text: String, variation := "", size := 0) -> Label:
	var l := Label.new()
	l.text = text
	if variation:
		l.theme_type_variation = variation
	if size:
		l.add_theme_font_size_override("font_size", size)
	return l


func _button(text: String, toggle := false) -> Button:
	var b: Button = SceneBuilder.instance(BUTTON)
	b.text = text
	b.toggle_mode = toggle
	b.button_pressed = toggle
	b.custom_minimum_size = Vector2(150, 64)  # spec §5: ≥120×64 thumb target at 1440×810
	b.focus_mode = Control.FOCUS_NONE
	return b


func _slot() -> Button:
	var s: Button = SceneBuilder.instance(SLOT)
	s.toggle_mode = false
	s.focus_mode = Control.FOCUS_NONE
	return s


func _bar(fill: Color, min_size: Vector2, text: String, label_name: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = min_size
	bar.value = 60
	bar.add_theme_stylebox_override("background", _flat(Color(0.08, 0.07, 0.1, 0.85)))
	bar.add_theme_stylebox_override("fill", _flat(fill))
	var label := _label(text, "", 18)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	SceneBuilder.add(bar, SceneBuilder.unique(label), label_name)
	return bar


func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _hud(ui: Control) -> void:
	var safe: MarginContainer = _ignore(MarginContainer.new())
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		safe.add_theme_constant_override("margin_" + side, 48)  # spec §5: notch / rounded corners
	for side: String in ["top", "bottom"]:
		safe.add_theme_constant_override("margin_" + side, 20)
	SceneBuilder.add(ui, safe, "Safe")
	var column: VBoxContainer = _ignore(VBoxContainer.new())
	SceneBuilder.add(safe, column, "Column")

	var top: HBoxContainer = _ignore(HBoxContainer.new())
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	SceneBuilder.add(column, top, "Top")
	var status: PanelContainer = _ignore(PanelContainer.new())
	status.theme_type_variation = &"FantasyPanel"
	status.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	SceneBuilder.add(top, status, "Status")
	var rows: VBoxContainer = _ignore(VBoxContainer.new())
	rows.add_theme_constant_override("separation", 6)
	SceneBuilder.add(status, rows, "Rows")
	var level := _label("Lv.1 旅人", "PanelHeader")
	level.set_script(load("res://addons/proto_kit/ui_anim/tween_once.gd"))
	SceneBuilder.add(rows, SceneBuilder.unique(level), "Level")
	SceneBuilder.add(rows, SceneBuilder.unique(_bar(Color(0.86, 0.24, 0.24), Vector2(320, 26), "HP 50 / 50", "HpText")), "HpBar")
	SceneBuilder.add(rows, SceneBuilder.unique(_bar(Color(0.3, 0.5, 0.95), Vector2(320, 20), "MP 14 / 14", "MpText")), "MpBar")
	SceneBuilder.add(rows, SceneBuilder.unique(_bar(Color(0.95, 0.78, 0.3), Vector2(320, 18), "EXP 0%", "XpText")), "XpBar")
	var money: HBoxContainer = _ignore(HBoxContainer.new())
	SceneBuilder.add(rows, money, "Money")
	var coin := TextureRect.new()
	coin.texture = load("res://assets/items/gold-coin_pile-S_01.png")
	coin.custom_minimum_size = Vector2(28, 28)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	SceneBuilder.add(money, coin, "Coin")
	var meso := _label("楓幣 0")
	meso.add_theme_color_override("font_color", Color(1, 0.86, 0.4))
	meso.set_script(load("res://addons/proto_kit/ui_anim/tween_once.gd"))
	SceneBuilder.add(money, SceneBuilder.unique(meso), "Meso")

	var gap: Control = _ignore(Control.new())
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SceneBuilder.add(top, gap, "Gap")
	var map_panel: PanelContainer = _ignore(PanelContainer.new())
	map_panel.theme_type_variation = &"FantasyPanel"
	map_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	SceneBuilder.add(top, map_panel, "MapPanel")
	var mv: VBoxContainer = _ignore(VBoxContainer.new())
	SceneBuilder.add(map_panel, mv, "Rows")
	var map_name := _label("營地外林道", "PanelTitle")
	map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SceneBuilder.add(mv, SceneBuilder.unique(map_name), "MapName")
	var rate := _label("約 0 經驗／時", "", 16)
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SceneBuilder.add(mv, SceneBuilder.unique(rate), "Rate")

	var toast := _label("", "BannerSmall", 28)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.size_flags_vertical = Control.SIZE_EXPAND_FILL
	toast.add_theme_constant_override("outline_size", 8)
	toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.12))
	SceneBuilder.add(column, SceneBuilder.unique(_ignore(toast)), "Toast")

	var bottom: HBoxContainer = _ignore(HBoxContainer.new())
	bottom.add_theme_constant_override("separation", 14)
	SceneBuilder.add(column, bottom, "Bottom")
	var potion := _slot()
	potion.icon = load("res://assets/items/potion_red_01.png")
	potion.tooltip_text = "紅藥水（點一下喝）"
	SceneBuilder.add(bottom, SceneBuilder.unique(potion), "PotionSlot")
	var blue := _slot()
	blue.icon = load("res://assets/items/potion_blue_01.png")
	blue.tooltip_text = "藍藥水（點一下喝）"
	SceneBuilder.add(bottom, SceneBuilder.unique(blue), "BlueSlot")
	var bgap: Control = _ignore(Control.new())
	bgap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SceneBuilder.add(bottom, bgap, "Gap")
	for b: Array in [["ShopButton", "商店", false], ["JobButton", "轉職", false], ["AutoButton", "自動中", true],
			["MapButton", "地圖", false], ["SkillButton", "技能", false], ["StatsButton", "能力", false], ["BagButton", "背包", false]]:
		var button := _button(b[1], b[2])
		button.custom_minimum_size.x = 130
		button.size_flags_vertical = Control.SIZE_SHRINK_END
		SceneBuilder.add(bottom, SceneBuilder.unique(button), b[0])

	_manual(ui)

	# Overlays, bottom to top; the report covers everything (death screen included) on return.
	var death := _overlay(ui, "DeathOverlay", "倒下了")
	SceneBuilder.add(death, SceneBuilder.unique(_label("你倒下了。")), "DeathText")
	SceneBuilder.add(death, SceneBuilder.unique(_button("回營地復活")), "ReviveButton")

	var bag := _overlay(ui, "BagOverlay", "背包")
	SceneBuilder.add(bag, SceneBuilder.unique(_label("力量 12　敏捷 5", "", 18)), "BagStats")
	# Worn gear on the left (tap: details), the bag on the right (tap gear: wear it).
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	SceneBuilder.add(bag, body, "Body")
	var worn := VBoxContainer.new()
	worn.add_theme_constant_override("separation", 8)
	SceneBuilder.add(body, SceneBuilder.unique(worn), "Worn")
	SceneBuilder.add(worn, _label("裝備中", "PanelHeader", 20), "Caption")
	for e: Array in [["WornWeapon", "武器"], ["WornHat", "帽子"], ["WornTop", "衣服"], ["WornShoes", "鞋子"]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		SceneBuilder.add(worn, line, e[0] + "Line")
		SceneBuilder.add(line, SceneBuilder.unique(_slot()), e[0])
		var info := _label(e[1], "", 16)
		info.custom_minimum_size = Vector2(150, 0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		SceneBuilder.add(line, SceneBuilder.unique(info), e[0] + "Text")
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	SceneBuilder.add(body, side, "Side")
	SceneBuilder.add(side, SceneBuilder.unique(_label("背包 1 / 16 格", "PanelHeader", 20)), "BagCap")
	var bag_scroll := ScrollContainer.new()
	bag_scroll.custom_minimum_size = Vector2(700, 350)
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	SceneBuilder.add(side, bag_scroll, "Scroll")
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in 48:  # Sim.BAG_MAX; slots past the bag's size show locked
		SceneBuilder.add(grid, _slot(), "Slot%d" % (i + 1))
	SceneBuilder.add(bag_scroll, SceneBuilder.unique(grid), "BagGrid")
	SceneBuilder.add(bag, SceneBuilder.unique(preload("res://scenes/ui/bag_supplies.tscn").instantiate()), "BagSupplies")
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	SceneBuilder.add(bag, actions, "Actions")
	var buy := _button("買 10 瓶紅藥水（250 楓幣）")
	buy.custom_minimum_size.x = 300
	SceneBuilder.add(actions, SceneBuilder.unique(buy), "BuyButton")
	SceneBuilder.add(actions, SceneBuilder.unique(_button("強化")), "EnhanceButton")
	var auto_blue := _button("自動藍水：開", true)
	auto_blue.custom_minimum_size.x = 210
	SceneBuilder.add(actions, SceneBuilder.unique(auto_blue), "AutoBlue")
	SceneBuilder.add(actions, SceneBuilder.unique(_button("關閉")), "BagClose")

	var stats := _overlay(ui, "StatsOverlay", "能力")
	var stats_text := _label("力量 12　敏捷 5", "", 20)
	stats_text.set_script(load("res://addons/proto_kit/ui_anim/tween_once.gd"))
	SceneBuilder.add(stats, SceneBuilder.unique(stats_text), "StatsText")
	var manual := HBoxContainer.new()
	manual.add_theme_constant_override("separation", 12)
	SceneBuilder.add(stats, manual, "Manual")
	for b: Array in [["PlusStr", "＋力量"], ["PlusDex", "＋敏捷"]]:
		SceneBuilder.add(manual, SceneBuilder.unique(_button(b[1])), b[0])
	SceneBuilder.add(stats, _label("自動配點（升級時與離線都會套用）", "PanelHeader", 20), "PlanTitle")
	SceneBuilder.add(stats, SceneBuilder.unique(_button("自動配點：開", true)), "PlanAuto")
	var dex_row := HBoxContainer.new()
	dex_row.add_theme_constant_override("separation", 12)
	SceneBuilder.add(stats, dex_row, "DexRow")
	var dex_label := _label("先把敏捷補到", "", 20)
	dex_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SceneBuilder.add(dex_row, dex_label, "Caption")
	var down := _button("−5")
	down.custom_minimum_size = Vector2(72, 56)
	SceneBuilder.add(dex_row, SceneBuilder.unique(down), "DexDown")
	var target := _label("15", "PanelTitle")
	target.custom_minimum_size = Vector2(60, 0)
	target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	target.set_script(load("res://addons/proto_kit/ui_anim/tween_once.gd"))
	SceneBuilder.add(dex_row, SceneBuilder.unique(target), "DexTarget")
	var up := _button("+5")
	up.custom_minimum_size = Vector2(72, 56)
	SceneBuilder.add(dex_row, SceneBuilder.unique(up), "DexUp")
	SceneBuilder.add(stats, SceneBuilder.unique(_button("其餘點數：力量")), "RestButton")
	var stats_close := _button("關閉")
	stats_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SceneBuilder.add(stats, SceneBuilder.unique(stats_close), "StatsClose")

	_list_overlay(ui, "Map", "地圖")
	var skill := _list_overlay(ui, "Skill", "技能")
	var skill_head := HBoxContainer.new()
	skill_head.add_theme_constant_override("separation", 16)
	SceneBuilder.add(skill, skill_head, "Head")
	skill.move_child(skill_head, 1)
	var sp := _label("SP 0", "PanelHeader", 22)
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sp.set_script(load("res://addons/proto_kit/ui_anim/tween_once.gd"))
	SceneBuilder.add(skill_head, SceneBuilder.unique(sp), "SpLabel")
	var skill_auto := _button("自動學習：開", true)
	skill_auto.custom_minimum_size.x = 220
	SceneBuilder.add(skill_head, SceneBuilder.unique(skill_auto), "SkillAuto")
	var shop := _list_overlay(ui, "Shop", "道具商")
	var shop_meso := _label("楓幣 0", "PanelHeader", 22)
	SceneBuilder.add(shop, SceneBuilder.unique(shop_meso), "ShopMeso")
	shop.move_child(shop_meso, 1)
	var enhance := _list_overlay(ui, "Enhance", "裝備強化")
	var enhance_info := _label("每張卷軸用掉一次強化次數；失敗只扣次數", "", 18)
	SceneBuilder.add(enhance, SceneBuilder.unique(enhance_info), "EnhanceInfo")
	enhance.move_child(enhance_info, 1)

	var job := _overlay(ui, "JobOverlay", "轉職教官")
	var job_text := _label("目前職業：初心者", "", 20)
	job_text.custom_minimum_size.x = 640
	job_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SceneBuilder.add(job, SceneBuilder.unique(job_text), "JobText")
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 14)
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	SceneBuilder.add(job, options, "Options")
	for b: String in ["JobA", "JobB"]:
		var button := _button("轉職")
		button.custom_minimum_size.x = 260
		SceneBuilder.add(options, SceneBuilder.unique(button), b)
	var job_close := _button("關閉")
	job_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SceneBuilder.add(job, SceneBuilder.unique(job_close), "JobClose")

	var report := _overlay(ui, "ReportOverlay", "離線收益")
	SceneBuilder.add(report, SceneBuilder.unique(_label("離開了 0 小時 0 分")), "ReportText")
	var claim := _button("領取")
	claim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SceneBuilder.add(report, SceneBuilder.unique(claim), "ReportClaim")


## Overlay with a scrolling list (rows are list_row.tscn instances added at runtime from data) and a close
## button: %<name>Overlay, %<name>List, %<name>Close. Returns the rows container.
func _list_overlay(ui: Control, base: String, title: String) -> VBoxContainer:
	var rows := _overlay(ui, base + "Overlay", title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	SceneBuilder.add(rows, scroll, "Scroll")
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	list.set_script(load("res://addons/proto_kit/ui_anim/container_tween.gd"))
	list.set("trigger", 2)  # ContainerTween.Trigger.MANUAL: play() after the rows are filled
	SceneBuilder.add(scroll, SceneBuilder.unique(list), base + "List")
	var close := _button("關閉")
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SceneBuilder.add(rows, SceneBuilder.unique(close), base + "Close")
	return rows


## Full-screen overlay: Dim (ColorRect, alpha set when opened) + centered FantasyPanel whose rows appear in
## order (ContainerTween on visibility). Returns the rows container to fill.
func _overlay(ui: Control, overlay_name: String, title: String) -> VBoxContainer:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	SceneBuilder.add(ui, SceneBuilder.unique(overlay), overlay_name)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0)
	SceneBuilder.add(overlay, dim, "Dim")
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"FantasyPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(520, 0)
	SceneBuilder.add(overlay, panel, "Panel")
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	rows.set_script(load("res://addons/proto_kit/ui_anim/container_tween.gd"))
	rows.set("trigger", 1)  # ContainerTween.Trigger.VISIBILITY
	rows.set("appear_sound", load("res://assets/sfx/appear.ogg"))
	SceneBuilder.add(panel, rows, "Rows")
	var heading := _label(title, "PanelTitle", 30)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SceneBuilder.add(rows, heading, "Title")
	return rows
