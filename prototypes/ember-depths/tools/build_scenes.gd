extends SceneTree
## One-time authoring tool: builds the theme and every scene of the blockout.
##   godot --headless --path . --script res://tools/build_scenes.gd            (skips files that exist)
##   godot --headless --path . --script res://tools/build_scenes.gd -- --overwrite
## Once a scene has been edited in the Godot editor, do not overwrite it: edit the .tscn instead.

const SceneBuilder = preload("res://addons/proto_kit/scene_builder.gd")
const ARENA := Vector2(2000, 1300)
const START := Vector2(1000, 1200)  # battle.gd START
const FIRST_LAYOUT: Array = [Vector2(500, 380), Vector2(1500, 380), Vector2(1000, 650), Vector2(500, 920), Vector2(1500, 920), Vector2(-600, -600)]
const TILT := 38.0  # view3d.gd TILT_DEG
const MODELS := "res://assets/models/"

var _ok: bool = true
var _overwrite: bool = "--overwrite" in OS.get_cmdline_user_args()


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_theme()
	_save(_item_card(), "res://scenes/item_card.tscn")
	_save(_skill_button(), "res://scenes/skill_button.tscn")
	_save(_float_text(), "res://scenes/float_text.tscn")
	_save(_pickup(), "res://scenes/pickup.tscn")
	_save(_projectile(), "res://scenes/projectile.tscn")
	_save(_telegraph(), "res://scenes/telegraph.tscn")
	_save(_shatter(), "res://scenes/shatter.tscn")
	_save(_player(), "res://scenes/player.tscn")
	_save(_enemy(), "res://scenes/enemy.tscn")
	_save(_door(), "res://scenes/door.tscn")
	_save(_legacy_card(), "res://scenes/legacy_card.tscn")
	_save(_actor("mini-characters/character-knight.glb", "", ""), "res://scenes/actors/hero.tscn")  # view3d.gd arms it
	_save(_actor("mini-characters/character-zombie.glb", "", ""), "res://scenes/actors/mob_zombie.tscn")
	_save(_actor("mini-characters/character-raider.glb", "mini-characters/weapon-bow.glb", "arm-left"), "res://scenes/actors/mob_raider.tscn")
	_save(_actor("mini-dungeon/character-orc.glb", "mini-characters/weapon-sword.glb", "arm-right"), "res://scenes/actors/mob_orc.tscn")
	# One actor per model the acts use (view3d.gd THEMES picks them per act).
	for mob: Array in [["alien", "mini-characters/character-alien.glb", "", ""],
			["robot", "mini-characters/character-robot.glb", "mini-characters/weapon-sword.glb", "arm-right"],
			["soldier", "mini-characters/character-soldier.glb", "mini-characters/weapon-bow.glb", "arm-left"],
			["worker", "mini-characters/character-worker.glb", "", ""],
			["sailor", "mini-characters/character-male-c.glb", "", ""],
			["mystic", "mini-characters/character-female-b.glb", "mini-characters/weapon-bow.glb", "arm-left"],
			["human", "mini-dungeon/character-human.glb", "mini-characters/weapon-spear.glb", "arm-right"],
			["archer", "mini-forest/character-archer.glb", "mini-characters/weapon-bow.glb", "arm-left"],
			["knight", "mini-characters/character-knight.glb", "mini-characters/weapon-spear.glb", "arm-right"]]:
		_save(_actor(mob[1], mob[2], mob[3]), "res://scenes/actors/mob_%s.tscn" % mob[0])
	_save(_view3d(), "res://scenes/view3d.tscn")
	_save(_star_node(), "res://scenes/star_node.tscn")
	_save(_star_map(), "res://scenes/star_map.tscn")
	_save(_battle(), "res://scenes/battle.tscn")
	_save(_hub(), "res://scenes/hub.tscn")
	quit(0 if _ok else 1)


func _save(root: Node, path: String) -> void:
	var result: Dictionary = SceneBuilder.save_scene(root, path, {"overwrite": _overwrite})
	print(path, " -> ", result)
	_ok = _ok and result.ok


# --- helpers ----------------------------------------------------------------

func _add(parent: Node, child: Node, node_name: String, unique: bool = false) -> Node:
	if unique:
		SceneBuilder.unique(child)
	return SceneBuilder.add(parent, child, node_name)


func _circle(r: float, points: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in points:
		out.append(Vector2.from_angle(TAU * i / points) * r)
	return out


func _poly(points: PackedVector2Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = color
	return p


func _label(text: String, size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	return l


func _outline(l: Label, width: int = 6) -> Label:
	l.add_theme_constant_override("outline_size", width)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	return l


func _button(text: String, min_size: Vector2, font: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font)
	return b


func _bar(height: float, fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.show_percentage = false
	bar.value = 100
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _box(color: Color, radius: int = 16, margin: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


# --- theme ------------------------------------------------------------------

func _theme() -> void:
	var path := "res://assets/ui_theme.tres"
	if ResourceLoader.exists(path) and not _overwrite:
		print("skip (exists): ", path)
		return
	var theme := Theme.new()
	theme.default_font = load("res://assets/fonts/jf-openhuninn-2.1.ttf")
	theme.default_font_size = 26
	theme.set_stylebox("panel", "PanelContainer", _box(Color(0.12, 0.11, 0.15, 0.96)))
	theme.set_stylebox("panel", "Panel", _box(Color(0.12, 0.11, 0.15, 0.96)))
	theme.set_stylebox("normal", "Button", _box(Color(0.24, 0.22, 0.3), 12, 10))
	theme.set_stylebox("hover", "Button", _box(Color(0.3, 0.28, 0.38), 12, 10))
	theme.set_stylebox("pressed", "Button", _box(Color(0.42, 0.3, 0.22), 12, 10))
	theme.set_stylebox("disabled", "Button", _box(Color(0.16, 0.15, 0.19), 12, 10))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.55))
	_ok = _ok and ResourceSaver.save(theme, path) == OK


# --- small scenes -----------------------------------------------------------

func _item_card() -> Node:
	var card := _button("", Vector2(150, 118), 20)
	card.name = "ItemCard"
	card.set_script(load("res://scripts/item_card.gd"))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin: MarginContainer = _add(card, _full(MarginContainer.new()), "Margin")
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	var box: VBoxContainer = _add(margin, VBoxContainer.new(), "Box")
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	for row: Array in [["NameLabel", "灰燼長槍 +2", 22], ["StatLabel", "攻擊 +12", 20], ["RarityLabel", "稀有・3 級", 17]]:
		var l: Label = _add(box, _label(row[1], row[2], HORIZONTAL_ALIGNMENT_CENTER), row[0], true)
		l.clip_text = true
	return card


func _skill_button() -> Node:
	var b := _button("", Vector2(140, 140), 24)
	b.name = "SkillButton"
	b.set_script(load("res://scripts/skill_button.gd"))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE  # touch_pad fires it, per finger
	b.add_to_group(&"pad_button", true)
	b.add_theme_stylebox_override("normal", _box(Color(0.25, 0.3, 0.45, 0.85), 70, 0))
	b.add_theme_stylebox_override("disabled", _box(Color(0.2, 0.22, 0.3, 0.85), 70, 0))
	var cd: ProgressBar = _add(b, _full(_bar(0, Color(0, 0, 0, 0.6))), "Cooldown", true)
	cd.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	cd.value = 0
	cd.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	cd.add_theme_stylebox_override("fill", _box(Color(0, 0, 0, 0.6), 70, 0))
	_add(b, _outline(_full(_label("衝刺斬", 26, HORIZONTAL_ALIGNMENT_CENTER))), "SkillLabel", true)
	var time: Label = _add(b, _outline(_label("", 22, HORIZONTAL_ALIGNMENT_CENTER)), "TimeLabel", true)
	time.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	time.offset_top = -44
	time.offset_bottom = -12
	time.offset_left = -50
	time.offset_right = 50
	return b


func _float_text() -> Node:
	var root := Node2D.new()
	root.name = "FloatText"
	root.z_index = 50
	root.set_script(load("res://scripts/float_text.gd"))
	var l: Label = _add(root, _outline(_label("123", 30, HORIZONTAL_ALIGNMENT_CENTER)), "Label", true)
	l.position = Vector2(-100, -22)
	l.size = Vector2(200, 44)
	return root


func _pickup() -> Node:
	var root := Node2D.new()
	root.name = "Pickup"
	root.z_index = 40
	root.set_script(load("res://scripts/pickup.gd"))
	_add(root, _poly(PackedVector2Array([Vector2(0, -14), Vector2(11, 0), Vector2(0, 14), Vector2(-11, 0)]), Color.WHITE), "Body", true)
	return root


func _projectile() -> Node:
	var root := Node2D.new()
	root.name = "Projectile"
	root.set_script(load("res://scripts/projectile.gd"))
	_add(root, _poly(_circle(1.0, 12), Color.WHITE), "Body", true)
	return root


func _telegraph() -> Node:
	var root := Node2D.new()
	root.name = "Telegraph"
	root.set_script(load("res://scripts/telegraph.gd"))
	return root


func _shatter() -> Node:
	var root := Node2D.new()
	root.name = "Shatter"
	root.z_index = 45
	root.set_script(load("res://scripts/shatter.gd"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in 12:
		var tri := PackedVector2Array()
		for corner: int in 3:
			tri.append(Vector2.from_angle(TAU * corner / 3.0 + rng.randf_range(-0.5, 0.5)) * rng.randf_range(3.0, 6.0))
		_add(root, _poly(tri, Color(0.8, 0.95, 1.0)), "Shard%d" % i)
	return root


func _player() -> Node:
	var root := CharacterBody2D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player.gd"))
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	root.collision_layer = 2
	root.collision_mask = 1
	root.add_to_group(&"hero", true)
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 22
	_add(root, shape, "Shape")
	_add(root, _poly(_circle(26), Color(0, 0, 0, 0.3)), "Shadow").position = Vector2(0, 8)
	var slash: Polygon2D = _add(root, _poly(_arc(40, 135, 140), Color(1, 1, 1, 0.55)), "Slash", true)
	slash.visible = false
	_add(root, _poly(_circle(22), Color("7fc8ff")), "Body", true)
	var pointer: Node2D = _add(root, Node2D.new(), "Pointer", true)
	_add(pointer, _poly(PackedVector2Array([Vector2(26, -9), Vector2(42, 0), Vector2(26, 9)]), Color("e8f6ff")), "Tip")
	return root


func _arc(inner: float, outer: float, degrees: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var half: float = deg_to_rad(degrees) * 0.5
	for i: int in 13:
		out.append(Vector2.from_angle(lerpf(-half, half, i / 12.0)) * outer)
	for i: int in 13:
		out.append(Vector2.from_angle(lerpf(half, -half, i / 12.0)) * inner)
	return out


func _enemy() -> Node:
	var root := CharacterBody2D.new()
	root.name = "Enemy"
	root.set_script(load("res://scripts/enemy.gd"))
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	root.collision_layer = 4
	root.collision_mask = 5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18
	circle.resource_local_to_scene = true  # setup() resizes it per kind
	shape.shape = circle
	_add(root, shape, "Shape", true)
	_add(root, _poly(_circle(1.15), Color(0, 0, 0, 0.3)), "Shadow").scale = Vector2(18, 18)
	_add(root, _poly(_circle(1.0), Color("6fae5a")), "Body", true).scale = Vector2(18, 18)
	var bar: ProgressBar = _add(root, _bar(7, Color("e04a3a")), "HpBar", true)
	bar.position = Vector2(-18, -32)
	bar.size = Vector2(36, 7)
	return root


# --- battle -----------------------------------------------------------------

func _battle() -> Node:
	var root := Node2D.new()
	root.name = "Battle"
	root.set_script(load("res://scripts/battle.gd"))
	var world: Node2D = _add(root, Node2D.new(), "World")

	var arena: ColorRect = _add(world, ColorRect.new(), "Arena", true)
	arena.size = ARENA
	arena.color = Color("2a2730")
	arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var marks: Node2D = _add(world, Node2D.new(), "FloorMarks", true)
	for i: int in 70:
		var mark: Polygon2D = _add(marks, _poly(_circle(rng.randf_range(6, 22), 6), Color(1, 1, 1, rng.randf_range(0.03, 0.07))), "Mark%d" % i)
		mark.position = Vector2(rng.randf_range(30, ARENA.x - 30), rng.randf_range(30, ARENA.y - 30))
		mark.scale.y = 0.6

	var walls: StaticBody2D = _add(world, StaticBody2D.new(), "Walls")
	var wall_looks: Node2D = _add(world, Node2D.new(), "WallLooks", true)
	for wall: Array in [["Top", Rect2(-60, -60, ARENA.x + 120, 60)], ["Bottom", Rect2(-60, ARENA.y, ARENA.x + 120, 60)],
			["Left", Rect2(-60, 0, 60, ARENA.y)], ["Right", Rect2(ARENA.x, 0, 60, ARENA.y)]]:
		var r: Rect2 = wall[1]
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		cs.shape = rect
		cs.position = r.get_center()
		_add(walls, cs, wall[0])
		var look: ColorRect = _add(wall_looks, ColorRect.new(), wall[0] + "Look")
		look.position = r.position
		look.size = r.size
		look.color = Color("120f16")
		look.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pillars: Node2D = _add(world, Node2D.new(), "Pillars")
	for i: int in 6:
		var at: Vector2 = FIRST_LAYOUT[i]
		var pillar: StaticBody2D = _add(pillars, StaticBody2D.new(), "Pillar%d" % i)
		pillar.position = at
		pillar.add_to_group(&"pillar", true)
		var cs := CollisionShape2D.new()
		cs.shape = CircleShape2D.new()
		(cs.shape as CircleShape2D).radius = 52
		_add(pillar, cs, "Shape")
		_add(pillar, _poly(_circle(56, 8), Color("4a4452")), "Look")
		_add(pillar, _poly(_circle(40, 8), Color("5a5464")), "Top")

	_add(world, Node2D.new(), "Doors", true)
	_add(world, Node2D.new(), "Telegraphs", true)
	_add(world, Node2D.new(), "Enemies", true)
	var player: Node2D = _add(world, SceneBuilder.instance("res://scenes/player.tscn"), "Player", true)
	player.position = START
	_add(world, Node2D.new(), "Projectiles", true)
	_add(world, Node2D.new(), "Effects", true)
	var cam: Camera2D = _add(world, Camera2D.new(), "Camera", true)
	cam.position = player.position
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.limit_left = -80
	cam.limit_top = -330  # the top wall and its doors stay below the HUD (2D y is squashed in 3D view)
	cam.limit_right = int(ARENA.x) + 80
	cam.limit_bottom = int(ARENA.y) + 200  # CAMERA_LEAD keeps the hero above the thumb zone at the bottom wall

	_battle_hud(root)
	return root


func _battle_hud(root: Node) -> void:
	var hud: CanvasLayer = _add(root, CanvasLayer.new(), "HUD")
	var pad: Control = _add(hud, _full(Control.new()), "Pad", true)
	pad.set_script(load("res://scripts/touch_pad.gd"))
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base: Panel = _add(pad, Panel.new(), "Base", true)
	base.size = Vector2(190, 190)
	base.position = Vector2(110, 470)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.12), 95, 0))
	var knob: Panel = _add(base, Panel.new(), "Knob", true)
	knob.size = Vector2(84, 84)
	knob.position = Vector2(53, 53)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.35), 42, 0))

	var col: VBoxContainer = _add(hud, VBoxContainer.new(), "Column")
	col.position = Vector2(40, 20)
	col.size = Vector2(440, 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = _add(col, HBoxContainer.new(), "StageRow")
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(row, _outline(_label("第 1 層　1/5 戰鬥", 26)), "StageLabel", true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var corner: HBoxContainer = _add(hud, HBoxContainer.new(), "Corner")
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -40
	corner.offset_top = 20
	corner.add_theme_constant_override("separation", 12)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crystal: Button = _add(corner, _button("結晶 ×2", Vector2(140, 56), 22), "CrystalButton", true)
	crystal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crystal.add_to_group(&"pad_button", true)
	crystal.add_theme_stylebox_override("normal", _box(Color(0.45, 0.2, 0.38), 12, 10))
	var pause: Button = _add(corner, _button("暫停", Vector2(100, 56), 24), "PauseButton", true)
	pause.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause.add_to_group(&"pad_button", true)
	var hp: ProgressBar = _add(col, _bar(26, Color("d0423a")), "HpBar", true)
	_add(hp, _outline(_full(_label("100 / 100", 20, HORIZONTAL_ALIGNMENT_CENTER)), 4), "HpText", true)
	var xp_row: HBoxContainer = _add(col, HBoxContainer.new(), "XpRow")
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(xp_row, _outline(_label("Lv 1", 22)), "LevelLabel", true)
	var xp: ProgressBar = _add(xp_row, _bar(12, Color("e0c040")), "XpBar", true)
	xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var boss: VBoxContainer = _add(hud, VBoxContainer.new(), "BossBox", true)
	_center(boss, 0.38, 0.0, 0.72, 0.0)
	boss.offset_top = 20
	boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(boss, _outline(_label("狗頭人領主・伊爾方　HP ×4", 26, HORIZONTAL_ALIGNMENT_CENTER)), "BossName", true)
	_add(boss, _bar(22, Color("ff7a30")), "BossBar", true)

	var route: Control = _add(hud, Control.new(), "RouteMap", true)
	route.set_script(load("res://scripts/route_map.gd"))
	route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route.anchor_left = 1.0
	route.anchor_right = 1.0
	route.offset_left = -200
	route.offset_right = -40
	route.offset_top = 96
	route.offset_bottom = 296

	var banner: Label = _add(hud, _outline(_label("第 1 層\n溪畔迴廊", 44, HORIZONTAL_ALIGNMENT_CENTER), 10), "Banner", true)
	banner.anchor_right = 1.0
	banner.anchor_top = 0.22
	banner.anchor_bottom = 0.22
	banner.offset_bottom = 140
	banner.modulate.a = 0.0

	var skills: HBoxContainer = _add(hud, HBoxContainer.new(), "Skills", true)
	skills.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skills.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skills.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skills.offset_right = -40
	skills.offset_bottom = -36
	skills.add_theme_constant_override("separation", 14)
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for skill_name: String in ["SkillSlot1", "SkillSlot2", "SkillSlot3"]:
		_add(skills, SceneBuilder.instance("res://scenes/skill_button.tscn"), skill_name, true)

	var fade: ColorRect = _add(hud, _full(ColorRect.new()), "Fade", true)
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pause_panel: PanelContainer = _add(hud, PanelContainer.new(), "PausePanel", true)
	_center(pause_panel, 0.32, 0.25, 0.68, 0.75)
	pause_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var pause_col: VBoxContainer = _add(pause_panel, VBoxContainer.new(), "Column")
	pause_col.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_col.add_theme_constant_override("separation", 20)
	_add(pause_col, _label("暫停", 44, HORIZONTAL_ALIGNMENT_CENTER), "Title")
	_add(pause_col, _button("繼續", Vector2(0, 90), 32), "ResumeButton", true)
	_add(pause_col, _button("轉移結晶撤退（保留收穫）", Vector2(0, 90), 28), "RetreatButton", true)

	var result: PanelContainer = _add(hud, PanelContainer.new(), "ResultPanel", true)
	_center(result, 0.14, 0.08, 0.86, 0.92)
	var res_col: VBoxContainer = _add(result, VBoxContainer.new(), "Column")
	res_col.add_theme_constant_override("separation", 16)
	_add(res_col, _label("第 1 層　攻略完成！", 44, HORIZONTAL_ALIGNMENT_CENTER), "ResultTitle", true)
	var res_text: Label = _add(res_col, _label("經驗 +0　金幣 +0", 26, HORIZONTAL_ALIGNMENT_CENTER), "ResultText", true)
	res_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll: ScrollContainer = _add(res_col, ScrollContainer.new(), "Scroll")
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = _add(scroll, GridContainer.new(), "LootGrid", true)
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var buttons: HBoxContainer = _add(res_col, HBoxContainer.new(), "Buttons")
	buttons.add_theme_constant_override("separation", 20)
	_add(buttons, _button("回主城", Vector2(0, 96), 32), "TownButton", true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(buttons, _button("下一層", Vector2(0, 96), 32), "NextButton", true).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _center(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b


# --- hub --------------------------------------------------------------------

func _hub() -> Node:
	var root: Control = _full(Control.new())
	root.name = "Hub"
	root.set_script(load("res://scripts/hub.gd"))
	var bg: ColorRect = _add(root, _full(ColorRect.new()), "Background")
	bg.color = Color("1b1820")
	var margin: MarginContainer = _add(root, _full(MarginContainer.new()), "Margin")
	for side: Array in [["left", 40], ["right", 40], ["top", 20], ["bottom", 20]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	var page: VBoxContainer = _add(margin, VBoxContainer.new(), "Page")
	page.add_theme_constant_override("separation", 8)

	var head: HBoxContainer = _add(page, HBoxContainer.new(), "Header")
	head.add_theme_constant_override("separation", 24)
	_add(head, _label("第 1 代攀登者　Lv 1", 30), "HeroLabel", true)
	var stats: Label = _add(head, _label("攻擊 10　生命 100　暴擊 5%", 20), "StatsLabel", true)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add(head, _label("0 金幣", 26), "GoldLabel", true).modulate = Color(1, 0.85, 0.35)
	_add(head, _label("0 碎晶", 26), "ShardLabel", true).modulate = Color(0.6, 0.85, 1.0)
	_add(page, _bar(10, Color("e0c040")), "XpBar", true)

	var cols: HBoxContainer = _add(page, HBoxContainer.new(), "Columns")
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	var left: VBoxContainer = _add(cols, VBoxContainer.new(), "Left")
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	var right: VBoxContainer = _add(cols, VBoxContainer.new(), "Right")
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)

	var gear: HBoxContainer = _add(left, HBoxContainer.new(), "GearRow")
	gear.add_theme_constant_override("separation", 10)
	for slot_name: String in ["WeaponSlot", "ArmorSlot", "CharmSlot"]:
		_add(gear, SceneBuilder.instance("res://scenes/item_card.tscn"), slot_name, true)
	_add(left, _label("單手劍　熟練 0　技能槽位 3 / 3（點選裝上或卸下）", 20), "SkillTitle", true).modulate = Color(0.75, 0.75, 0.8)
	var skill_row: HBoxContainer = _add(left, HBoxContainer.new(), "SkillRow", true)
	skill_row.add_theme_constant_override("separation", 8)
	for i: int in 5:
		var b: Button = _add(skill_row, _button("斜劈", Vector2(0, 64), 19), "Skill%d" % i)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("pressed", _box(Color(0.22, 0.38, 0.6), 12, 6))
	var tools_row: HBoxContainer = _add(left, HBoxContainer.new(), "ToolsRow")
	tools_row.add_theme_constant_override("separation", 10)
	_add(tools_row, _label("回復結晶 ×2", 20), "CrystalLabel", true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add(tools_row, _button("購買 20 金幣", Vector2(0, 56), 19), "BuyCrystal", true)
	var star_button: Button = _add(tools_row, _button("天賦星圖", Vector2(0, 56), 22), "StarButton", true)
	star_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	star_button.add_theme_stylebox_override("normal", _box(Color("2c3a5a"), 12, 8))
	var info: Label = _add(left, _label("溪畔迴廊\n晨霧平原　推薦 Lv 1\n守層者：牧野巨狼", 19, HORIZONTAL_ALIGNMENT_CENTER), "FloorInfo", true)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.modulate = Color(0.8, 0.82, 0.9)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var stage_row: HBoxContainer = _add(left, HBoxContainer.new(), "StageRow")
	stage_row.add_theme_constant_override("separation", 10)
	_add(stage_row, _button("下樓", Vector2(96, 70), 22), "PrevStage", true)
	var stage_label: Label = _add(stage_row, _label("第 1 層", 30, HORIZONTAL_ALIGNMENT_CENTER), "StageLabel", true)
	stage_label.custom_minimum_size.x = 130
	stage_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add(stage_row, _button("上樓", Vector2(96, 70), 22), "NextStage", true)
	var start: Button = _add(stage_row, _button("轉移門・出發", Vector2(0, 70), 30), "StartButton", true)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.add_theme_stylebox_override("normal", _box(Color("8a3a26"), 14, 10))
	start.add_theme_stylebox_override("hover", _box(Color("a04830"), 14, 10))

	var bag_row: HBoxContainer = _add(right, HBoxContainer.new(), "BagRow")
	var bag_label: Label = _add(bag_row, _label("背包　0 / 40", 20), "BagLabel", true)
	bag_label.modulate = Color(0.75, 0.75, 0.8)
	bag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var monument: Button = _add(bag_row, _button("英魂碑　英魂 0", Vector2(0, 44), 19), "MonumentButton", true)
	monument.add_theme_stylebox_override("normal", _box(Color("3a2c4a"), 10, 6))
	var scroll: ScrollContainer = _add(right, ScrollContainer.new(), "Scroll")
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = _add(scroll, GridContainer.new(), "Grid", true)
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var detail: PanelContainer = _add(right, PanelContainer.new(), "Detail")
	var d_col: VBoxContainer = _add(detail, VBoxContainer.new(), "Column")
	d_col.add_theme_constant_override("separation", 4)
	_add(d_col, _label("點選裝備查看", 24), "DetailName", true)
	var d_stats: Label = _add(d_col, _label("", 19), "DetailStats", true)
	d_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var d_buttons: HBoxContainer = _add(d_col, HBoxContainer.new(), "Buttons")
	d_buttons.add_theme_constant_override("separation", 8)
	for b: Array in [["EquipButton", "裝備"], ["EnhanceButton", "強化"], ["RerollButton", "重鑄"], ["KeepButton", "保管"], ["SalvageButton", "分解"]]:
		_add(d_buttons, _button(b[1], Vector2(0, 56), 20), b[0], true).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var stars: Control = _add(root, SceneBuilder.instance("res://scenes/star_map.tscn"), "StarMap", true)
	stars.visible = false

	var legacy: PanelContainer = _add(root, PanelContainer.new(), "LegacyPanel", true)
	_center(legacy, 0.0, 0.0, 1.0, 1.0)  # covers the gate: a new life picks before it can leave
	legacy.add_theme_stylebox_override("panel", _box(Color(0.1, 0.09, 0.13, 0.97), 0, 40))
	var l_col: VBoxContainer = _add(legacy, VBoxContainer.new(), "Column")
	l_col.add_theme_constant_override("separation", 18)
	_add(l_col, _label("英魂碑", 40, HORIZONTAL_ALIGNMENT_CENTER), "Heading")
	var l_title: Label = _add(l_col, _label("第 1 代攀登者（Lv 5）倒在第 3 層。\n第 2 代攀登者在黎明之城甦醒，選擇一項傳承：", 22, HORIZONTAL_ALIGNMENT_CENTER), "LegacyTitle", true)
	l_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pick: HBoxContainer = _add(l_col, HBoxContainer.new(), "WeaponPick", true)
	pick.alignment = BoxContainer.ALIGNMENT_CENTER
	pick.add_theme_constant_override("separation", 12)
	_add(pick, _label("擇器・起手武器：", 22), "PickLabel").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for w: Array in [["sword", "單手劍"], ["blades", "雙刃"], ["great", "大劍"]]:
		var wb: Button = _add(pick, _button(w[1], Vector2(150, 56), 22), w[0])
		wb.toggle_mode = true
		wb.add_theme_stylebox_override("pressed", _box(Color(0.22, 0.38, 0.6), 12, 6))
	var l_list: HBoxContainer = _add(l_col, HBoxContainer.new(), "LegacyList", true)
	l_list.add_theme_constant_override("separation", 16)
	for i: int in 3:  # editor preview; hub.gd fills the real offers
		var card: Control = _add(l_list, SceneBuilder.instance("res://scenes/legacy_card.tscn"), "Preview%d" % i)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legacy.visible = false

	# The monument: spend souls on what every later life keeps (Game.UPGRADES; cards named by upgrade id).
	var souls: PanelContainer = _add(root, PanelContainer.new(), "SoulPanel", true)
	_center(souls, 0.0, 0.0, 1.0, 1.0)
	souls.add_theme_stylebox_override("panel", _box(Color(0.09, 0.08, 0.13, 0.98), 0, 36))
	var s_col: VBoxContainer = _add(souls, VBoxContainer.new(), "Column")
	s_col.add_theme_constant_override("separation", 14)
	_add(s_col, _label("英魂碑", 38, HORIZONTAL_ALIGNMENT_CENTER), "Heading")
	var s_info: Label = _add(s_col, _label("英魂 0　檢查點：第 1 層　已刻 0 名", 22, HORIZONTAL_ALIGNMENT_CENTER), "SoulLabel", true)
	s_info.modulate = Color(0.85, 0.8, 1.0)
	var s_grid: GridContainer = _add(s_col, GridContainer.new(), "UpgradeGrid", true)
	s_grid.columns = 3
	s_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s_grid.add_theme_constant_override("h_separation", 14)
	s_grid.add_theme_constant_override("v_separation", 14)
	for id: String in ["armory", "vault", "insight", "lore", "pack", "aegis"]:
		var card: Button = _add(s_grid, SceneBuilder.instance("res://scenes/legacy_card.tscn"), id)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 130)
	var stones: Label = _add(s_col, _label("（還沒有人倒下）", 18, HORIZONTAL_ALIGNMENT_CENTER), "StoneList", true)
	stones.modulate = Color(0.7, 0.7, 0.75)
	var s_close: Button = _add(s_col, _button("返回主城", Vector2(260, 60), 24), "SoulClose", true)
	s_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	souls.visible = false
	return root


## One star of the talent map. star_map.gd names it by star id and paints it lit / reachable / dark.
func _star_node() -> Node:
	var root: Button = _button("劍之心", Vector2(92, 50), 18)
	root.name = "StarNode"
	root.add_theme_stylebox_override("normal", _box(Color(0.16, 0.16, 0.22), 25, 4))
	return root


## The talent star map: three weapon regions around the core. Move stars in the editor; lines follow the links in
## Game.STARS.
func _star_map() -> Node:
	var root: Control = _full(Control.new())
	root.name = "StarMap"
	root.set_script(load("res://scripts/star_map.gd"))
	var bg: ColorRect = _add(root, _full(ColorRect.new()), "Backdrop")
	bg.color = Color(0.04, 0.04, 0.09)
	var lines: Control = _add(root, _full(Control.new()), "Lines", true)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder: Control = _add(root, _full(Control.new()), "Stars", true)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := Vector2(470, 300)
	var arms: Dictionary = {"s": -160.0, "b": -20.0, "g": 90.0}
	var ids: Array = ["core"]
	var spots: Dictionary = {"core": center}
	for key: String in arms:
		var a: float = deg_to_rad(arms[key])
		var radial := Vector2.from_angle(a)
		var side := radial.orthogonal()
		spots[key + "1"] = center + radial * 95.0
		spots[key + "2"] = center + radial * 190.0 + side * 62.0
		spots[key + "3"] = center + radial * 190.0 - side * 62.0
		spots[key + "4"] = center + radial * 285.0
		spots[key + "5"] = center + radial * 375.0
		spots[key + "6"] = center + radial * 200.0 + side * 165.0
		spots[key + "7"] = center + radial * 200.0 - side * 165.0
		spots[key + "8"] = center + radial * 370.0 + side * 118.0
		for i: int in range(1, 9):
			ids.append(key + str(i))
	for id: String in ids:
		var star: Button = _add(holder, SceneBuilder.instance("res://scenes/star_node.tscn"), id)
		star.position = spots[id] - Vector2(46, 25)
	var side_panel: VBoxContainer = _add(root, VBoxContainer.new(), "Side")
	side_panel.anchor_left = 1.0
	side_panel.anchor_right = 1.0
	side_panel.anchor_bottom = 1.0
	side_panel.offset_left = -380
	side_panel.offset_right = -40
	side_panel.offset_top = 30
	side_panel.offset_bottom = -30
	side_panel.add_theme_constant_override("separation", 12)
	_add(side_panel, _label("天賦星圖", 34), "Title")
	var hint: Label = _add(side_panel, _label("用哪種武器升級，就得到那一區的星點。點亮的天賦對所有武器都有效。", 18), "Hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.75, 0.75, 0.85)
	_add(side_panel, _label("單手劍　可用 ★0", 22), "PointsLabel", true)
	var detail: Label = _add(side_panel, _label("點選星星查看", 22), "StarDetail", true)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add(side_panel, _button("點亮", Vector2(0, 70), 28), "LightButton", true)
	_add(side_panel, _button("關閉", Vector2(0, 60), 24), "CloseButton", true)
	return root


# --- rooms, legacy, 3D ------------------------------------------------------------

func _door() -> Node:
	var root := Area2D.new()
	root.name = "Door"
	root.set_script(load("res://scripts/door.gd"))
	root.collision_layer = 0
	root.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150, 80)
	shape.shape = rect
	_add(root, shape, "Shape")
	_add(root, _poly(PackedVector2Array([Vector2(-75, -30), Vector2(75, -30), Vector2(75, 30), Vector2(-75, 30)]), Color(0.35, 0.5, 0.75)), "Look", true)
	var label: Label = _add(root, _outline(_label("精英", 30, HORIZONTAL_ALIGNMENT_CENTER)), "Label", true)
	label.position = Vector2(-110, -110)
	label.size = Vector2(220, 44)
	label.pivot_offset = Vector2(110, 44)
	return root


func _legacy_card() -> Node:
	var root := Button.new()
	root.name = "LegacyCard"
	root.set_script(load("res://scripts/legacy_card.gd"))
	root.custom_minimum_size = Vector2(0, 220)
	var margin: MarginContainer = _add(root, _full(MarginContainer.new()), "Margin")
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var col: VBoxContainer = _add(margin, VBoxContainer.new(), "Column")
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = _add(col, _label("天賦：疾風之足", 30), "Title", true)
	title.modulate = Color(1, 0.85, 0.45)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text: Label = _add(col, _label("移動速度 +15%", 22), "Text", true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


func _actor(model: String, weapon: String, bone: String) -> Node:
	var root := Node3D.new()
	root.name = "Actor"
	root.set_script(load("res://scripts/actor3d.gd"))
	if not weapon.is_empty():
		root.set("weapon", load(MODELS + weapon))
		root.set("weapon_bone", bone)
	_add(root, SceneBuilder.instance(MODELS + model), "Model")
	return root


func _view3d() -> Node:
	var root := Node3D.new()
	root.name = "View3D"
	root.set_script(load("res://scripts/view3d.gd"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("121016")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we: WorldEnvironment = _add(root, WorldEnvironment.new(), "Environment")
	we.environment = env
	var sun: DirectionalLight3D = _add(root, DirectionalLight3D.new(), "Sun")
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	var cam: Camera3D = _add(root, Camera3D.new(), "Camera3D", true)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 7.2  # metres of screen height = 720 px at 100 px per metre (view3d.gd)
	cam.rotation_degrees.x = -TILT
	cam.position = Vector3(6, 0, START.y / 100.0) + cam.basis.z * 40.0
	cam.far = 100.0
	cam.current = true

	var floor_mesh: MeshInstance3D = _add(root, MeshInstance3D.new(), "Floor", true)
	var plane := PlaneMesh.new()
	plane.size = ARENA / 100.0
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(ARENA.x, 0, ARENA.y) / 200.0
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(MODELS + "textures/floor_stone_pattern.png")
	mat.albedo_color = Color(0.75, 0.72, 0.8)
	mat.uv1_scale = Vector3(ARENA.x / 100.0, ARENA.y / 100.0, 1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	floor_mesh.material_override = mat

	var walls: Node3D = _add(root, Node3D.new(), "Walls", true)
	var w: int = int(ARENA.x / 100.0)
	var h: int = int(ARENA.y / 100.0)
	var spots: Array = []
	for x: int in range(-1, w + 1):
		spots.append([Vector3(x + 0.5, 0, -0.5), 1.0])
		spots.append([Vector3(x + 0.5, 0, h + 0.5), 0.3])  # low near wall: it would hide the hero at the bottom
	for z: int in h:
		spots.append([Vector3(-0.5, 0, z + 0.5), 1.0])
		spots.append([Vector3(w + 0.5, 0, z + 0.5), 1.0])
	for i: int in spots.size():
		var wall: Node3D = _add(walls, SceneBuilder.instance(MODELS + "mini-dungeon/wall.glb"), "Wall%d" % i)
		wall.position = spots[i][0]
		wall.scale = Vector3(1, spots[i][1], 1)

	var pillars: Node3D = _add(root, Node3D.new(), "Pillars3D", true)
	for i: int in FIRST_LAYOUT.size():
		var col: Node3D = _add(pillars, SceneBuilder.instance(MODELS + "mini-dungeon/column.glb"), "Column%d" % i)
		col.position = Vector3(FIRST_LAYOUT[i].x, 0, FIRST_LAYOUT[i].y) / 100.0
		col.scale = Vector3(1.9, 1.3, 1.9)
		col.visible = FIRST_LAYOUT[i].x >= 0
	_add(root, Node3D.new(), "Props", true)
	_add(root, Node3D.new(), "Actors", true)
	var hero: Node3D = _add(root, SceneBuilder.instance("res://scenes/actors/hero.tscn"), "Hero", true)
	hero.position = Vector3(START.x, 0, START.y) / 100.0
	return root
