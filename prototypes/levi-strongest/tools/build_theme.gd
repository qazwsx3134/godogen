extends SceneTree
## Writes assets/ui/theme.tres, the project theme (Archero-like look: chunky rounded buttons with a thicker dark bottom
## edge, white text with a dark outline, navy panels with a warm border, a yellow primary button, dark tab bar).
## After it exists the .tres is the source: tune it in the editor. Re-running overwrites it only with --force.
##   godot --headless --path . --script res://tools/build_theme.gd [-- --force]

const PATH := "res://assets/ui/theme.tres"


func _initialize() -> void:
	if FileAccess.file_exists(PATH) and not "--force" in OS.get_cmdline_user_args():
		print("skip (exists): ", PATH)
		quit()
		return
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/jf-openhuninn-2.1.ttf")
	t.default_font_size = 22
	var ink := Color(0.1, 0.09, 0.2)
	for type: String in ["Label", "Button"]:
		t.set_color("font_outline_color", type, ink)
		t.set_constant("outline_size", type, 7)
		t.set_color("font_color", type, Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.85, 0.85, 0.85))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(0.95, 0.95, 0.95))
	t.set_color("font_focus_color", "Button", Color.WHITE)
	_button(t, "Button", Color(0.27, 0.55, 0.95), Color(0.12, 0.28, 0.62))
	_variation(t, "PrimaryButton", Color(1.0, 0.74, 0.16), Color(0.78, 0.4, 0.04), Color(0.42, 0.18, 0.0))
	_variation(t, "GreenButton", Color(0.36, 0.8, 0.32), Color(0.14, 0.5, 0.14), Color(0.05, 0.25, 0.05))
	_variation(t, "RedButton", Color(0.95, 0.38, 0.32), Color(0.6, 0.14, 0.12), Color(0.3, 0.05, 0.05))
	# Bottom tab bar: dark cells, the selected one lighter with a gold top edge.
	t.add_type("TabButton")
	t.set_type_variation("TabButton", "Button")
	var tab := _box(Color(0.12, 0.15, 0.3), Color(0.06, 0.08, 0.17), 0, 2, 2)
	t.set_stylebox("normal", "TabButton", tab)
	t.set_stylebox("hover", "TabButton", tab)
	var on := _box(Color(0.24, 0.38, 0.75), Color(1.0, 0.82, 0.3), 0, 0, 0)
	on.border_width_top = 5
	t.set_stylebox("pressed", "TabButton", on)
	t.set_stylebox("hover_pressed", "TabButton", on)
	t.set_stylebox("focus", "TabButton", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "TabButton", tab)
	t.set_font_size("font_size", "TabButton", 18)
	# Panels: navy with a warm border; cards: cream.
	t.set_stylebox("panel", "Panel", _box(Color(0.13, 0.17, 0.33, 0.96), Color(0.98, 0.84, 0.5), 22, 4, 4))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.13, 0.17, 0.33, 0.96), Color(0.98, 0.84, 0.5), 22, 4, 4))
	t.add_type("CardPanel")
	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _box(Color(0.98, 0.94, 0.84), Color(0.55, 0.36, 0.2), 18, 4, 7))
	t.add_type("Pill")
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", _box(Color(0.05, 0.07, 0.15, 0.7), Color(0, 0, 0, 0.0), 20, 0, 0))
	# Progress bars: rounded dark track, green fill.
	t.set_stylebox("background", "ProgressBar", _box(Color(0.05, 0.07, 0.15, 0.85), Color(0, 0, 0, 0.9), 8, 2, 2))
	t.set_stylebox("fill", "ProgressBar", _box(Color(0.42, 0.88, 0.3), Color(0.2, 0.55, 0.12), 8, 0, 2))
	var err := ResourceSaver.save(t, PATH)
	print("saved ", PATH, " ", err)
	quit(err)


static func _box(bg: Color, border: Color, radius: int, border_w: int, bottom: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_corner_radius_all(radius)
	b.set_border_width_all(border_w)
	b.border_width_bottom = bottom
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	b.anti_aliasing = true
	return b


## Chunky button: thick darker bottom edge; pressed sinks (thin edge, content moves down).
static func _button(t: Theme, type: String, face: Color, edge: Color) -> void:
	t.set_stylebox("normal", type, _box(face, edge, 18, 3, 8))
	t.set_stylebox("hover", type, _box(face.lightened(0.1), edge, 18, 3, 8))
	var down := _box(face.darkened(0.08), edge, 18, 3, 3)
	down.content_margin_top = 13
	t.set_stylebox("pressed", type, down)
	t.set_stylebox("hover_pressed", type, down)
	t.set_stylebox("disabled", type, _box(Color(0.45, 0.47, 0.52), Color(0.25, 0.26, 0.3), 18, 3, 8))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


static func _variation(t: Theme, type: String, face: Color, edge: Color, ink: Color) -> void:
	t.add_type(type)
	t.set_type_variation(type, "Button")
	_button(t, type, face, edge)
	t.set_color("font_outline_color", type, ink)
