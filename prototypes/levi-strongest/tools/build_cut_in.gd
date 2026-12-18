extends SceneTree
## One-off: writes scenes/spin_cut_in.tscn (the spin ultimate banner). Edit the saved scene afterwards, not this file.
## godot --headless --path . -s tools/build_cut_in.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const Icons = preload("res://scripts/icons.gd")


func _initialize() -> void:
	var root := Control.new()
	root.name = "SpinCutIn"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_script(load("res://scripts/spin_cut_in.gd"))

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(dim), "Dim")

	var strip := Control.new()  # slanted band across the middle, wider than the screen so the tilt leaves no gaps
	strip.anchor_top = 0.5
	strip.anchor_bottom = 0.5
	strip.anchor_right = 1.0
	strip.offset_left = -120.0
	strip.offset_right = 120.0
	strip.offset_top = -80.0
	strip.offset_bottom = 80.0
	strip.rotation = deg_to_rad(-8.0)
	strip.pivot_offset = Vector2(390, 80)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(strip), "Strip")

	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/speed_lines.gdshader")
	back.material = mat
	SB.add(strip, back, "Back")
	for edge: Variant in [["EdgeTop", 0.0, 0.0, 6.0], ["EdgeBottom", 1.0, -6.0, 0.0]]:
		var line := ColorRect.new()
		line.anchor_top = edge[1]
		line.anchor_bottom = edge[1]
		line.anchor_right = 1.0
		line.offset_top = edge[2]
		line.offset_bottom = edge[3]
		line.color = Color(1.0, 0.82, 0.35)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SB.add(strip, line, edge[0])

	var icon := TextureRect.new()
	icon.texture = Icons.get_icon(Icons.RUN_SKILL["spin"])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = 150.0
	icon.offset_right = 260.0
	icon.offset_top = -55.0
	icon.offset_bottom = 55.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(strip, icon, "Icon")

	var title := Label.new()
	title.text = "迴旋斬"
	title.anchor_top = 0.5
	title.anchor_bottom = 0.5
	title.anchor_right = 1.0
	title.offset_left = 250.0
	title.offset_right = -110.0
	title.offset_top = -62.0
	title.offset_bottom = 30.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	title.add_theme_color_override("font_outline_color", Color(0.75, 0.25, 0.1))
	title.add_theme_constant_override("outline_size", 14)
	SB.add(strip, SB.unique(title), "Title")

	var sub := Label.new()
	sub.text = "— 人類最強・高速迴旋 —"
	sub.anchor_top = 0.5
	sub.anchor_bottom = 0.5
	sub.anchor_right = 1.0
	sub.offset_left = 250.0
	sub.offset_right = -110.0
	sub.offset_top = 30.0
	sub.offset_bottom = 62.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.8, 0.92, 1.0))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sub.add_theme_constant_override("outline_size", 6)
	SB.add(strip, sub, "Sub")

	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 1, 1, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SB.add(root, SB.unique(flash), "Flash")

	print(SB.save_scene(root, "res://scenes/spin_cut_in.tscn"))
	quit()
