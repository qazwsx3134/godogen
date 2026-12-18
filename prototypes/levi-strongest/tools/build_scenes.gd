extends SceneTree
## One-off generator for the first version of every scene. Applied 2026-12-07; main/hud/float_text regenerated the
## same day for the full-screen arena, and again for M3 (titans become spawn slots; title, results, hearts and the
## upgrade panel join the HUD), and on 2026-12-08 for the resource / talent redesign (titan body, pickups, gear gauge,
## skill button, talent tree replaces the upgrade panel). Each time the old files were deleted first after checking
## they were never hand-edited. Also 2026-12-08: equipment (item_card, inventory; talent_tree and hud regenerated), then
## the Archero-style chapter flow (hub, boss, choice_card added; hud and main regenerated). After it has run, the .tscn files are
## the source: edit them in the editor. Existing files are skipped (SceneBuilder default), so a re-run never overwrites edits.
##   godot --headless --path . --script res://tools/build_scenes.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")

const VIEW := Vector2(540, 960)
const FIELD := Rect2(0, 0, 540, 960)
const BUMPERS := [Vector2(120, 300), Vector2(420, 300), Vector2(270, 500), Vector2(110, 700), Vector2(430, 700)]
const TITANS := [
	Vector2(70, 100), Vector2(200, 130), Vector2(340, 110), Vector2(450, 130),
	Vector2(270, 250), Vector2(60, 450), Vector2(170, 420), Vector2(380, 420),
	Vector2(480, 450), Vector2(200, 600), Vector2(350, 610), Vector2(270, 760),
]
const SPAWN := Vector2(270, 880)
const BOSS_SPOT := Vector2(270, 250)
const GATE := Vector2(270, 30)

var _ok := true


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_save(_kill_fx(), "res://scenes/kill_fx.tscn")
	_save(_titan(), "res://scenes/titan.tscn")
	_save(_bumper(), "res://scenes/bumper.tscn")
	_save(_levi(), "res://scenes/levi.tscn")
	_save(_float_text(), "res://scenes/float_text.tscn")
	_save(_damage_number(), "res://scenes/damage_number.tscn")
	_save(_slash_trail(), "res://scenes/slash_trail.tscn")
	_save(_pickup(), "res://scenes/pickup.tscn")
	_save(_talent_node(), "res://scenes/talent_node.tscn")
	_save(_talent_tree(), "res://scenes/talent_tree.tscn")
	_save(_item_card(), "res://scenes/item_card.tscn")
	_save(_inventory(), "res://scenes/inventory.tscn")
	_save(_choice_card(), "res://scenes/choice_card.tscn")
	_save(_boss(), "res://scenes/boss.tscn")
	_save(_hud(), "res://scenes/hud.tscn")
	_save(_billboard(), "res://scenes/billboard.tscn")
	_save(_mini_actor(MINI_D + "character-human.glb", 1.7, Color.WHITE, MINI_D + "weapon-sword.glb"), "res://scenes/actors/levi.tscn")
	_save(_mini_actor(MINI_D + "character-orc.glb", 2.5), "res://scenes/actors/normal.tscn")
	_save(_mini_actor("res://assets/models/mini-shop/character-employee.glb", 2.9, Color(0.95, 0.8, 0.75)), "res://scenes/actors/abnormal.tscn")
	_save(_mini_actor(MINI_D + "character-orc.glb", 2.7, Color(0.62, 0.7, 0.85)), "res://scenes/actors/armored.tscn")
	_save(_mini_actor(MINI_D + "character-orc.glb", 5.2, Color(1.0, 0.7, 0.62)), "res://scenes/actors/boss.tscn")
	_save(_view3d(), "res://scenes/view3d.tscn")
	_save(_main(), "res://scenes/main.tscn", ["res://scenes/bumper.tscn", "res://scenes/levi.tscn", "res://scenes/hud.tscn", "res://scenes/view3d.tscn"])
	_save(_hub(), "res://scenes/hub.tscn", ["res://scenes/talent_tree.tscn", "res://scenes/inventory.tscn"])
	quit(0 if _ok else 1)


func _save(root: Node, path: String, refs: Array = []) -> void:
	var result: Dictionary = SB.save_scene(root, path, {"expected_refs": refs})
	print("%s: %s" % [path, "skipped (exists)" if result.skipped else ("ok, %d nodes" % result.nodes if result.ok else result.error)])
	_ok = _ok and result.ok


func _kill_fx() -> Node:
	var root := Node2D.new()
	root.name = "KillFx"
	root.script = load("res://scripts/kill_fx.gd")
	root.z_index = 5
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 70.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 70.0
	p.damping_min = 40.0
	p.damping_max = 60.0
	p.scale_amount_min = 5.0
	p.scale_amount_max = 10.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.85))
	fade.set_color(1, Color(0.85, 0.9, 0.9, 0.0))
	p.color_ramp = fade
	SB.add(root, SB.unique(p), "Steam")
	return root


func _titan() -> Node:
	var root := Node2D.new()
	root.name = "Titan"
	root.script = load("res://scripts/titan.gd")
	# Solid body for abnormal / armored titans; titan.gd enables it per kind.
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	SB.add(root, SB.unique(body), "Body")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	shape.disabled = true
	SB.add(body, shape, "Shape")
	return root


func _bumper() -> Node:
	var root := StaticBody2D.new()
	root.name = "Bumper"
	root.script = load("res://scripts/bumper.gd")
	root.collision_layer = 1
	root.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	SB.add(root, SB.unique(shape), "Shape")
	return root


func _levi() -> Node:
	var root := CharacterBody2D.new()
	root.name = "Levi"
	root.script = load("res://scripts/player_controller.gd")
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	root.collision_layer = 2
	root.collision_mask = 1 | 8  # WorldSolid + EnemySolid
	root.z_index = 10
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	SB.add(root, shape, "Body")
	return root


func _float_text() -> Node:
	var root := Node2D.new()
	root.name = "FloatText"
	root.script = load("res://scripts/float_text.gd")
	root.z_index = 20
	var l := _label("0", 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.03))
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(l), "Text")
	return root


func _damage_number() -> Node:
	var root := Node2D.new()
	root.name = "DamageNumber"
	root.script = load("res://scripts/damage_number.gd")
	root.z_index = 21
	return root


func _hud() -> Node:
	var root := CanvasLayer.new()
	root.name = "Hud"
	root.script = load("res://scripts/hud.gd")
	root.layer = 2  # above the 2.5D view's screen-space overlay (layer 1)

	var flash := ColorRect.new()
	flash.color = Color(0.9, 0.05, 0.05, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(flash), "DamageFlash")

	var hearts := Control.new()
	hearts.script = load("res://scripts/hearts.gd")
	hearts.position = Vector2(14, 20)
	hearts.size = Vector2(150, 24)
	hearts.modulate = Color(1, 1, 1, 0.85)
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(hearts), "Hearts")

	var gear := Control.new()
	gear.script = load("res://scripts/gear_gauge.gd")
	gear.position = Vector2(14, 52)
	gear.size = Vector2(200, 36)
	gear.modulate = Color(1, 1, 1, 0.85)
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(gear), "Gear")

	var skill := Button.new()
	skill.script = load("res://scripts/skill_button.gd")
	skill.flat = true
	skill.focus_mode = Control.FOCUS_NONE
	skill.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skill.offset_left = -124
	skill.offset_top = -124
	skill.offset_right = -20
	skill.offset_bottom = -20
	SB.add(root, SB.unique(skill), "SkillButton")

	var pause := Button.new()
	pause.text = "II"
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -64
	pause.offset_top = 12
	pause.offset_right = -12
	pause.offset_bottom = 60
	pause.modulate = Color(1, 1, 1, 0.55)
	pause.add_theme_font_size_override("font_size", 22)
	pause.focus_mode = Control.FOCUS_NONE
	SB.add(root, SB.unique(pause), "PauseButton")

	var banner := _label("全滅！", 36)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 420
	banner.offset_left = -250
	banner.offset_right = 250
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	banner.add_theme_constant_override("outline_size", 8)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(banner), "Banner")

	var run_exp := ProgressBar.new()
	run_exp.show_percentage = false
	run_exp.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	run_exp.offset_bottom = 8
	run_exp.max_value = 4
	run_exp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.85, 0.4)
	run_exp.add_theme_stylebox_override("fill", fill)
	SB.add(root, SB.unique(run_exp), "RunExp")
	var run_level := _label("Lv 1", 18)
	run_level.position = Vector2(176, 14)
	run_level.add_theme_color_override("font_color", Color(0.6, 0.95, 0.55))
	run_level.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	run_level.add_theme_constant_override("outline_size", 5)
	run_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(run_level), "RunLevel")
	var stage := _label("第 1 章　1／10", 17)
	stage.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stage.offset_left = -170
	stage.offset_right = 170
	stage.offset_top = 96
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.modulate = Color(1, 1, 1, 0.7)
	stage.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	stage.add_theme_constant_override("outline_size", 5)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(stage), "StageLabel")

	var pause_panel := _screen(root, "PausePanel", Color(0, 0, 0, 0.6))
	var menu: VBoxContainer = pause_panel.get_node("Center/Frame/Pad/Box")
	var title := _label("暫停", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(menu, title, "Title")
	var best := _label("最高 0 連斬", 22)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(menu, SB.unique(best), "BestLabel")
	var skills := _label("本局技能", 20)
	skills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skills.add_theme_color_override("font_color", Color(0.7, 0.95, 1.0))
	SB.add(menu, SB.unique(skills), "SkillList")
	SB.add(menu, SB.unique(_button("繼續", 240)), "ResumeButton")
	SB.add(menu, SB.unique(_button("放棄這局", 240)), "QuitButton")

	var choice := _screen(root, "ChoicePanel", Color(0, 0, 0, 0.72))
	var choice_box: VBoxContainer = choice.get_node("Center/Frame/Pad/Box")
	var header := _label("升級！選一個技能", 34)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	SB.add(choice_box, SB.unique(header), "ChoiceHeader")
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 10)
	SB.add(choice_box, SB.unique(cards), "Cards")

	var revive := _screen(root, "RevivePanel", Color(0.15, 0, 0, 0.75))
	var revive_box: VBoxContainer = revive.get_node("Center/Frame/Pad/Box")
	var dead := _label("倒下了……", 44)
	dead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(revive_box, dead, "Title")
	var ask := _label("要復活嗎？（每局一次）", 22)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(revive_box, ask, "Ask")
	var rev := _button("復活", 240)
	rev.theme_type_variation = &"GreenButton"
	SB.add(revive_box, SB.unique(rev), "ReviveButton")
	SB.add(revive_box, SB.unique(_button("放棄", 240)), "GiveUpButton")

	var results := _screen(root, "ResultsPanel", Color(0, 0, 0, 0.75))
	var results_box: VBoxContainer = results.get_node("Center/Frame/Pad/Box")
	var result_title := _label("通關！", 44)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	SB.add(results_box, SB.unique(result_title), "ResultTitle")
	var stats := _label("斬殺 0", 22)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(results_box, SB.unique(stats), "ResultStats")
	var cont := _button("繼續", 260)
	cont.theme_type_variation = &"PrimaryButton"
	SB.add(results_box, SB.unique(cont), "ContinueButton")
	return root


## Full-screen shade that blocks input, with a centered column `Center/Box`.
func _screen(parent: Node, node_name: String, color: Color) -> ColorRect:
	var shade := ColorRect.new()
	shade.color = color
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	SB.add(parent, SB.unique(shade), node_name)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SB.add(shade, center, "Center")
	var frame := PanelContainer.new()
	SB.add(center, frame, "Frame")
	var pad := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 22)
	SB.add(frame, pad, "Pad")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	SB.add(pad, box, "Box")
	return shade


func _button(text: String, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 64)
	b.add_theme_font_size_override("font_size", 28)
	return b


func _slash_trail() -> Node:
	var root := Node2D.new()
	root.name = "SlashTrail"
	root.script = load("res://scripts/slash_trail.gd")
	root.z_index = 14
	return root


func _pickup() -> Node:
	var root := Node2D.new()
	root.name = "Pickup"
	root.script = load("res://scripts/pickup.gd")
	root.z_index = 4
	return root


func _talent_node() -> Node:
	var root := Button.new()
	root.name = "TalentNode"
	root.script = load("res://scripts/talent_node.gd")
	root.custom_minimum_size = Vector2(156, 92)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -4
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, row, "Row")
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(row, SB.unique(icon), "Icon")
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(row, box, "Box")
	for r: Array in [["Name", "天賦", 18, Color(1, 0.9, 0.5)], ["Rank", "○○", 14, Color(0.7, 0.95, 1.0)], ["Desc", "說明", 12, Color(0.95, 0.95, 0.9)]]:
		var l := _label(r[1], r[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", r[3])
		l.add_theme_constant_override("outline_size", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SB.add(box, SB.unique(l), r[0])
	return root


func _talent_tree() -> Node:
	var root := ColorRect.new()
	root.name = "TalentTree"
	root.script = load("res://scripts/talent_tree.gd")
	root.color = Color(0.03, 0.04, 0.03, 0.92)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	SB.add(root, margin, "Margin")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	SB.add(margin, box, "Box")
	var header := _label("天賦樹", 34)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	SB.add(box, SB.unique(header), "Header")
	var points := _label("天賦點 0", 24)
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points.add_theme_color_override("font_color", Color(0.7, 0.95, 1.0))
	SB.add(box, SB.unique(points), "Points")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	SB.add(box, SB.unique(columns), "Columns")
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	SB.add(box, buttons, "Buttons")
	SB.add(buttons, SB.unique(_button("重置", 120)), "ResetButton")
	SB.add(buttons, SB.unique(_button("裝備", 120)), "GearButton")
	SB.add(buttons, SB.unique(_button("關閉", 200)), "CloseButton")
	return root


func _item_card() -> Node:
	var root := Button.new()
	root.name = "ItemCard"
	root.script = load("res://scripts/item_card.gd")
	root.custom_minimum_size = Vector2(112, 112)
	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 14
	icon.offset_top = 10
	icon.offset_right = -14
	icon.offset_bottom = -18
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(icon), "Icon")
	var rarity := _label("N", 18)
	rarity.position = Vector2(8, 2)
	rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(rarity), "Name")
	var count := _label("×1", 18)
	count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	count.offset_left = -50
	count.offset_top = -30
	count.offset_right = -8
	count.offset_bottom = -4
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(count), "Count")
	return root


## Equipment screen in Archero's layout: hero in the middle, two gear slots on each side, actions, then the backpack
## as a grid of square item tiles.
func _inventory() -> Node:
	var root := ColorRect.new()
	root.name = "Inventory"
	root.script = load("res://scripts/inventory.gd")
	root.color = Color(0.08, 0.1, 0.2, 0.94)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	SB.add(root, margin, "Margin")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	SB.add(margin, box, "Box")
	var header := _label("裝備", 30)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	SB.add(box, header, "Header")
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	SB.add(box, top, "Top")
	var cols := {}
	for col: String in ["Left", "Right"]:
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_theme_constant_override("separation", 12)
		cols[col] = c
	SB.add(top, cols["Left"], "Left")
	var hero := PanelContainer.new()
	hero.theme_type_variation = &"CardPanel"
	SB.add(top, hero, "Hero")
	var preview := TextureRect.new()
	preview.texture = load("res://assets/art/chars/levi.png")
	preview.custom_minimum_size = Vector2(190, 236)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(hero, SB.unique(preview), "Preview")
	SB.add(top, cols["Right"], "Right")
	for pair: Array in [["Head", "Left"], ["Body", "Left"], ["Weapon", "Right"], ["Feet", "Right"]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(104, 112)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 60)
		b.add_theme_font_size_override("font_size", 16)
		SB.add(cols[pair[1]], SB.unique(b), "Slot" + pair[0])
	var detail := _label("點背包裡的裝備查看；點左右的裝備欄卸下", 18)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(0, 72)
	SB.add(box, SB.unique(detail), "Detail")
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	SB.add(box, actions, "Actions")
	var equip := _button("裝備", 160)
	equip.theme_type_variation = &"PrimaryButton"
	SB.add(actions, SB.unique(equip), "EquipButton")
	var merge := _button("三合一", 160)
	merge.theme_type_variation = &"GreenButton"
	SB.add(actions, SB.unique(merge), "MergeButton")
	var bag_title := _label("背包", 22)
	bag_title.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	SB.add(box, bag_title, "BagTitle")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	SB.add(box, scroll, "Scroll")
	var bag := GridContainer.new()
	bag.columns = 4
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag.add_theme_constant_override("h_separation", 8)
	bag.add_theme_constant_override("v_separation", 8)
	SB.add(scroll, SB.unique(bag), "Bag")
	var empty := _label("背包是空的：打倒巨人會掉落裝備箱", 18)
	empty.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
	SB.add(box, SB.unique(empty), "Empty")
	SB.add(box, SB.unique(_button("關閉", 240)), "CloseButton")
	return root


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _main() -> Node:
	var root := Node2D.new()
	root.name = "Main"
	root.script = load("res://scripts/main.gd")

	var ground := ColorRect.new()
	ground.position = FIELD.position
	ground.size = FIELD.size
	ground.color = Color(0.19, 0.22, 0.16)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, ground, "Ground")

	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	SB.add(root, walls, "Walls")
	var t := 40.0
	var sides := {
		"Top": Rect2(FIELD.position.x - t, FIELD.position.y - t, FIELD.size.x + 2 * t, t),
		"Bottom": Rect2(FIELD.position.x - t, FIELD.end.y, FIELD.size.x + 2 * t, t),
		"Left": Rect2(FIELD.position.x - t, FIELD.position.y, t, FIELD.size.y),
		"Right": Rect2(FIELD.end.x, FIELD.position.y, t, FIELD.size.y),
	}
	for side: String in sides:
		var r: Rect2 = sides[side]
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		SB.add(walls, shape, side)

	var bumpers := Node2D.new()
	SB.add(root, SB.unique(bumpers), "Bumpers")
	for i: int in BUMPERS.size():
		var b := SB.instance("res://scenes/bumper.tscn") as Node2D
		b.position = BUMPERS[i]
		SB.add(bumpers, b, "Tree%d" % (i + 1))

	var slots := Node2D.new()
	SB.add(root, SB.unique(slots), "SpawnSlots")
	for i: int in TITANS.size():
		var slot := Marker2D.new()
		slot.position = TITANS[i]
		SB.add(slots, slot, "Slot%d" % (i + 1))
	SB.add(root, SB.unique(Node2D.new()), "Pickups")
	SB.add(root, SB.unique(Node2D.new()), "Titans")
	var boss_spot := Marker2D.new()
	boss_spot.position = BOSS_SPOT
	SB.add(root, SB.unique(boss_spot), "BossSpot")
	var gate := Node2D.new()
	gate.script = load("res://scripts/gate.gd")
	gate.position = GATE
	gate.z_index = 3
	SB.add(root, SB.unique(gate), "Gate")

	var levi := SB.instance("res://scenes/levi.tscn") as Node2D
	levi.position = SPAWN
	SB.add(root, SB.unique(levi), "Levi")

	var fx := Node2D.new()
	fx.z_index = 15
	SB.add(root, SB.unique(fx), "Fx")
	var hit_fx := Node2D.new()
	hit_fx.script = load("res://addons/proto_kit/pixel_vfx.gd")
	hit_fx.z_index = 12
	SB.add(root, SB.unique(hit_fx), "HitFx")
	var camera := Camera2D.new()
	camera.position = FIELD.get_center()
	SB.add(root, SB.unique(camera), "Camera")
	var sfx := Node.new()
	sfx.script = load("res://scripts/sfx.gd")
	SB.add(root, SB.unique(sfx), "Sfx")
	var clock := Node.new()
	clock.script = load("res://scripts/combat_clock.gd")
	SB.add(root, SB.unique(clock), "Clock")
	var waves := Node.new()
	waves.script = load("res://scripts/wave_director.gd")
	SB.add(root, SB.unique(waves), "WaveDirector")
	var feedback := Node.new()
	feedback.script = load("res://scripts/combat_feedback.gd")
	SB.add(root, SB.unique(feedback), "Feedback")
	SB.add(root, SB.unique(SB.instance("res://scenes/hud.tscn")), "Hud")
	SB.add(root, SB.unique(SB.instance("res://scenes/view3d.tscn")), "View3D")
	return root


func _choice_card() -> Node:
	var root := Button.new()
	root.name = "ChoiceCard"
	root.script = load("res://scripts/choice_card.gd")
	root.custom_minimum_size = Vector2(156, 236)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_right = -8
	box.offset_top = 10
	box.offset_bottom = -12
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, box, "Box")
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(box, SB.unique(icon), "Icon")
	for row: Array in [["Name", "技能", 24, Color(1, 0.9, 0.5)], ["Desc", "說明", 16, Color.WHITE]]:
		var l := _label(row[1], row[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", row[3])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SB.add(box, SB.unique(l), row[0])
	return root


func _boss() -> Node:
	var root := Node2D.new()
	root.name = "Boss"
	root.script = load("res://scripts/boss.gd")
	var body := StaticBody2D.new()
	body.collision_layer = 8  # EnemySolid
	body.collision_mask = 0
	SB.add(root, SB.unique(body), "Body")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 58.0
	shape.shape = circle
	SB.add(body, shape, "Shape")
	return root


func _hub() -> Node:
	var root := Control.new()
	root.name = "Hub"
	root.script = load("res://scripts/hub.gd")
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.09, 0.18)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SB.add(root, bg, "Background")
	# The shown chapter's illustration fills the screen behind everything, dimmed.
	var backdrop := TextureRect.new()
	backdrop.texture = load("res://assets/art/ui/chapter1.png")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.45, 0.48, 0.6)
	SB.add(root, SB.unique(backdrop), "Backdrop")

	var top := MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 84
	for side: String in ["left", "right", "top"]:
		top.add_theme_constant_override("margin_" + side, 12)
	SB.add(root, top, "TopBar")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	SB.add(top, row, "Row")
	var star := _icon_rect("star", 56)
	SB.add(row, star, "LevelIcon")
	var level_box := VBoxContainer.new()
	level_box.add_theme_constant_override("separation", 2)
	level_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SB.add(row, level_box, "LevelBox")
	var level := _label("Lv 1", 24)
	level.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	SB.add(level_box, SB.unique(level), "LevelLabel")
	var exp_bar := ProgressBar.new()
	exp_bar.show_percentage = false
	exp_bar.custom_minimum_size = Vector2(150, 16)
	SB.add(level_box, SB.unique(exp_bar), "ExpBar")
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SB.add(row, gap, "Gap")
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"Pill"
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SB.add(row, pill, "StaminaPill")
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 4)
	SB.add(pill, pill_row, "Row")
	SB.add(pill_row, _icon_rect("energy", 36), "EnergyIcon")
	var stamina := VBoxContainer.new()
	stamina.add_theme_constant_override("separation", -4)
	SB.add(pill_row, stamina, "Stamina")
	var stamina_label := _label("20/20", 24)
	SB.add(stamina, SB.unique(stamina_label), "StaminaLabel")
	var timer := _label("", 14)
	timer.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	SB.add(stamina, SB.unique(timer), "StaminaTimer")

	var pages := Control.new()
	pages.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pages.offset_top = 90
	pages.offset_bottom = -108
	SB.add(root, pages, "Pages")
	for pair: Array in [["ShopPage", "商店"], ["SettingsPage", "設定"]]:
		var page := CenterContainer.new()
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		SB.add(pages, SB.unique(page), pair[0])
		var panel := PanelContainer.new()
		SB.add(page, panel, "Panel")
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size = Vector2(300, 220)
		SB.add(panel, col, "Column")
		var title := _label(pair[1], 34)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		SB.add(col, title, "Title")
		var lock := _icon_rect("lock", 72)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		SB.add(col, lock, "Lock")
		var l := _label("尚未開放", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SB.add(col, l, "Label")
	# Instances saved under a plain Control get a `layout_mode = 0` override that drops their anchors, unless the
	# instance itself is set to anchors mode (LESSONS.md).
	var gear := SB.instance("res://scenes/inventory.tscn") as Control
	gear.set("layout_mode", 1)  # LAYOUT_MODE_ANCHORS
	gear.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SB.add(pages, SB.unique(gear), "GearPage")
	var talent := SB.instance("res://scenes/talent_tree.tscn") as Control
	talent.set("layout_mode", 1)
	talent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SB.add(pages, SB.unique(talent), "TalentPage")

	var chapter := CenterContainer.new()
	chapter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SB.add(pages, SB.unique(chapter), "ChapterPage")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	SB.add(chapter, box, "Box")
	var chapter_name := _label("第 1 章", 34)
	chapter_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_name.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	chapter_name.add_theme_constant_override("outline_size", 10)
	SB.add(box, SB.unique(chapter_name), "ChapterName")
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 8)
	SB.add(box, nav, "Nav")
	var prev := _button("<", 56)
	prev.custom_minimum_size = Vector2(56, 90)
	prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SB.add(nav, SB.unique(prev), "PrevButton")
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	SB.add(nav, card, "Card")
	var art := TextureRect.new()
	art.texture = load("res://assets/art/ui/chapter1.png")
	art.custom_minimum_size = Vector2(300, 420)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	SB.add(card, SB.unique(art), "ChapterArt")
	var locked := CenterContainer.new()
	SB.add(card, SB.unique(locked), "LockedCover")
	var lock_icon := _icon_rect("lock", 110)
	SB.add(locked, lock_icon, "LockIcon")
	var next := _button(">", 56)
	next.custom_minimum_size = Vector2(56, 90)
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SB.add(nav, SB.unique(next), "NextButton")
	var best := _label("還沒挑戰過", 22)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SB.add(box, SB.unique(best), "BestLabel")
	var start := _button("開始　5", 320)
	start.theme_type_variation = &"PrimaryButton"
	start.custom_minimum_size = Vector2(320, 88)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.add_theme_font_size_override("font_size", 38)
	start.icon = load("res://assets/art/icons/energy.png")
	start.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	start.expand_icon = true
	start.add_theme_constant_override("icon_max_width", 44)
	SB.add(box, SB.unique(start), "StartButton")

	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -104
	bar.add_theme_constant_override("separation", 0)
	SB.add(root, bar, "BottomBar")
	for t: Array in [["ShopTab", "商店", "shop"], ["GearTab", "裝備", "equipment"], ["ChapterTab", "戰役", "battle"], ["TalentTab", "天賦", "talents"], ["SettingsTab", "設定", "settings"]]:
		var b := Button.new()
		b.text = t[1]
		b.theme_type_variation = &"TabButton"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.icon = load("res://assets/art/icons/%s.png" % t[2])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 64 if t[0] == "ChapterTab" else 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.3 if t[0] == "ChapterTab" else 1.0
		SB.add(bar, SB.unique(b), t[0])
	return root


func _icon_rect(icon: String, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/art/icons/%s.png" % icon)
	r.custom_minimum_size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _billboard() -> Node:
	var root := Node3D.new()
	root.name = "Billboard"
	root.script = load("res://scripts/billboard.gd")
	var sprite := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	sprite.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/billboard.gdshader")
	sprite.material_override = mat
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SB.add(root, SB.unique(sprite), "Sprite")
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	shadow.mesh = plane
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = load("res://addons/proto_kit/sprite3d_shadow.gdshader")
	shadow_mat.set_shader_parameter(&"color", Color(0.1, 0.18, 0.05))
	shadow_mat.set_shader_parameter(&"strength", 0.45)
	shadow.material_override = shadow_mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SB.add(root, SB.unique(shadow), "Shadow")
	return root


const MINI_D := "res://assets/models/mini-dungeon/"
const MINI_F := "res://assets/models/mini-forest/"
## [model, position (m), yaw (deg), scale] on the playfield. Trees stand at BUMPERS (made at run time by view3d.gd).
const GROUND_DECO := [
	["patch-grass", Vector3(4.5, 0, -8.5), 70.0, 1.2], ["patch-grass", Vector3(-5, 0, -1.5), 0.0, 1.2],
	["patch-grass", Vector3(-1.5, 0, 8.5), 45.0, 1.2],
	["patch-dirt", Vector3(1.5, 0, -6), 30.0, 1.6], ["patch-dirt", Vector3(-3, 0, 2.5), 80.0, 1.4],
	["patch-dirt", Vector3(3, 0, 9), 10.0, 1.5], ["plant", Vector3(-5.8, 0, -10.5), 0.0, 2.0],
	["plant", Vector3(5.8, 0, -6), 60.0, 2.0], ["plant", Vector3(-5.8, 0, 8), 120.0, 2.0],
	["plant", Vector3(1, 0, -2.5), 200.0, 1.8], ["stones", Vector3(-6, 0, 4), 30.0, 0.9],
	["stones", Vector3(6, 0, 1), 200.0, 0.9],
]
const OUTSIDE_DECO := [
	["tent", Vector3(-4.6, 0, -15.6), 20.0, 2.0], ["flag", Vector3(-2.4, 0, -14.4), 0.0, 2.0],
	["target", Vector3(3.6, 0, -14.6), -15.0, 1.8], ["rocks-high", Vector3(7.4, 0.65, -15.8), 0.0, 1.3],
	["tree-high", Vector3(-7.6, 0, -16.5), 0.0, 1.6], ["tree", Vector3(0.8, 0, -17.6), 0.0, 1.6],
	["tree-high", Vector3(5.6, 0, -18), 40.0, 1.6], ["tree", Vector3(-2.2, 0, -18.4), 0.0, 1.5],
	["tree-high", Vector3(-9.2, 0, -9), 0.0, 1.6], ["tree", Vector3(9.2, 0, -7), 0.0, 1.6],
	["tree-high", Vector3(-9.4, 0, -1), 0.0, 1.6], ["rocks-low", Vector3(9.3, 0, 1), 0.0, 1.8],
	["tree-high", Vector3(9.4, 0, 6), 0.0, 1.6], ["tree", Vector3(-9.2, 0, 7), 0.0, 1.6],
	["fence", Vector3(-6.6, 0, -14.1), 0.0, 1.5], ["fence", Vector3(6.6, 0, -14.1), 0.0, 1.5],
]
## Kenney Isometric Miniature farm / dungeon props (art_src/export_iso.py) as billboards: [image, position, height m].
const ISO_PROPS := [
	["hayBalesStacked", Vector3(-6.2, 0, -15.0), 1.4], ["hayBales", Vector3(-1.0, 0, -14.6), 1.2],
	["sacksCrate", Vector3(-3.4, 0, -14.4), 1.1], ["barrelsStacked", Vector3(1.6, 0, -14.4), 1.4],
	["woodenCrates", Vector3(5.4, 0, -14.5), 1.2], ["fenceLow", Vector3(2.4, 0, -16.2), 0.8],
	["hayBales", Vector3(4.0, 0, -16.4), 1.2], ["fenceLow", Vector3(-0.6, 0, -16.0), 0.8],
	["barrels", Vector3(-8.6, 0, -12.2), 1.4], ["woodenPile", Vector3(8.7, 0, -11.2), 1.2],
	["chestClosed", Vector3(-1.9, 0, -14.3), 0.7], ["sack", Vector3(0.3, 0, -14.2), 0.6],
]


func _prop(parent: Node, name: String, model: String, at: Vector3, yaw_deg: float, size: float) -> void:
	var node := (load(model + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw_deg
	node.scale = Vector3.ONE * size
	SB.add(parent, node, name)


## One 2.5D character (scripts/mini_actor.gd): a rigged Kenney mini model, scaled to `height` metres.
func _mini_actor(model: String, height: float, tint := Color.WHITE, weapon := "") -> Node:
	var root := Node3D.new()
	root.name = "MiniActor"
	root.script = load("res://scripts/mini_actor.gd")
	root.set("height", height)
	root.set("tint", tint)
	if weapon != "":
		root.set("weapon", load(weapon))
	var body := (load(model) as PackedScene).instantiate() as Node3D
	body.scale = Vector3.ONE * height / 0.78
	SB.add(root, SB.unique(body), "Model")
	return root


## 2.5D view (scripts/view3d.gd). Arena 13.5 x 24 m centred on the origin, north = -Z (top of the screen).
func _view3d() -> Node:
	const W := 13.5
	const D := 24.0
	const PIECE := 1.5  # Kenney mini pieces are 1 m; scaled up
	var root := Node3D.new()
	root.name = "View3D"
	root.script = load("res://scripts/view3d.gd")
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.position = Vector3(0, 32.0, 17.5)  # frames the arena between the HUD and the bottom edge
	cam.rotation_degrees = Vector3(-60.0, 0, 0)
	cam.current = true
	SB.add(root, SB.unique(cam), "Camera")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0)
	sun.light_energy = 0.5
	sun.shadow_enabled = true
	SB.add(root, sun, "Sun")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.62, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.97, 0.92)
	e.ambient_light_energy = 0.12
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	SB.add(root, env, "Environment")

	var grass: Texture2D = load("res://assets/art/ui/grass.png")
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(W, D)
	ground.mesh = plane
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/ground.gdshader")
	gmat.set_shader_parameter(&"grass", grass)
	gmat.set_shader_parameter(&"grass_tint", Color(0.55, 0.65, 0.45))
	ground.material_override = gmat
	SB.add(root, SB.unique(ground), "Ground")
	var outside := MeshInstance3D.new()
	var big := PlaneMesh.new()
	big.size = Vector2(60, 60)
	outside.mesh = big
	outside.position = Vector3(0, -0.02, 0)
	var omat := StandardMaterial3D.new()
	omat.albedo_texture = grass
	omat.albedo_color = Color(0.62, 0.72, 0.55)
	omat.uv1_scale = Vector3(10, 10, 1)
	outside.material_override = omat
	SB.add(root, outside, "Outside")

	var walls := Node3D.new()
	SB.add(root, SB.unique(walls), "Walls")
	var n := 0
	var side_x := W / 2.0 + PIECE / 2.0
	var z := -D / 2.0 + PIECE / 2.0
	while z < D / 2.0:  # side walls, a banner on the inner face every fourth block
		for sx: float in [-1.0, 1.0]:
			n += 1
			_prop(walls, "Wall%d" % n, MINI_D + "wall", Vector3(sx * side_x, 0, z), 0.0, PIECE)
			if n % 8 < 2:
				_prop(walls, "Banner%d" % n, MINI_D + "banner", Vector3(sx * side_x, 0, z), 90.0 * sx, PIECE)
		z += PIECE
	var top_z := -D / 2.0 - PIECE / 2.0
	var x := -W / 2.0 - PIECE / 2.0
	while x < W / 2.0 + PIECE:  # top wall with the gate (the stage exit) in the middle
		n += 1
		var mid := absf(x) < 0.01
		_prop(walls, "GateOpening" if mid else "Wall%d" % n, MINI_D + ("wall-opening" if mid else "wall"), Vector3(x, 0, top_z), 0.0, PIECE)
		x += PIECE
	_prop(walls, "Gate", MINI_D + "gate", Vector3(0, 0, top_z), 0.0, PIECE)
	for cx: float in [-PIECE, PIECE]:
		_prop(walls, "GateColumn%d" % (2 if cx > 0 else 1), MINI_D + "column", Vector3(cx * 0.62, 0, top_z + 0.95), 0.0, PIECE)

	# Flat dressing on the playfield (walked through, never blocks): grass and dirt patches, small plants.
	var ground_deco := Node3D.new()
	SB.add(root, ground_deco, "GroundDeco")
	for i: int in GROUND_DECO.size():
		var d: Array = GROUND_DECO[i]
		_prop(ground_deco, "%s%d" % [d[0].capitalize().replace(" ", ""), i + 1], MINI_F + d[0], d[1], d[2], d[3])

	# Outside the walls (seen above the top wall and at the screen edges): a camp and a farm.
	var outside_deco := Node3D.new()
	SB.add(root, outside_deco, "OutsideDeco")
	for i: int in OUTSIDE_DECO.size():
		var d: Array = OUTSIDE_DECO[i]
		_prop(outside_deco, "%s%d" % [d[0].capitalize().replace(" ", ""), i + 1], MINI_F + d[0], d[1], d[2], d[3])
	var board: PackedScene = load("res://scenes/billboard.tscn")
	for i: int in ISO_PROPS.size():
		var d: Array = ISO_PROPS[i]
		var b := board.instantiate() as Node3D
		b.set("texture", load("res://assets/art/iso/%s.png" % d[0]))
		b.set("height", d[2])
		b.set("lean", 1.0)  # rendered from the front at an angle already
		b.set("shadow_scale", 0.6)
		b.position = d[1]
		SB.add(outside_deco, b, "%s%d" % [d[0].capitalize().replace(" ", ""), i + 1])
	SB.add(root, SB.unique(Node3D.new()), "Trees")
	SB.add(root, SB.unique(Node3D.new()), "Actors")

	var decals := SubViewport.new()
	decals.size = Vector2i(540, 960)
	decals.transparent_bg = true
	decals.disable_3d = true
	decals.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	SB.add(root, SB.unique(decals), "Decals")
	var overlay := CanvasLayer.new()
	overlay.layer = 1
	SB.add(root, overlay, "Overlay")
	SB.add(overlay, SB.unique(Node2D.new()), "OverlayDraw")
	SB.add(overlay, SB.unique(Node2D.new()), "ScreenFx")
	return root
