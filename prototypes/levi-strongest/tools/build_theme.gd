extends SceneTree
## Writes assets/ui/theme.tres, the project theme (Attack on Titan Survey Corps tactical look: chamfered steel panels,
## muted corps-green and antique-brass borders, crisp sans-serif CJK + angular Chakra Petch numerals, subtle drop shadow
## instead of thick cartoon outlines).
## After it exists the .tres is the source: tune it in the editor. Re-running overwrites it only with --force.
##   godot --headless --path . --script res://tools/build_theme.gd [-- --force]

const PATH := "res://assets/ui/theme.tres"

const INK_BG := Color(0.08, 0.10, 0.09, 0.94)
const STEEL_BG := Color(0.13, 0.16, 0.15, 0.96)
const CARD_BG := Color(0.11, 0.14, 0.13, 0.96)
const CORPS_GREEN := Color(0.16, 0.27, 0.20, 1.0)
const CORPS_GREEN_DARK := Color(0.11, 0.19, 0.14, 1.0)
const CRIMSON := Color(0.42, 0.13, 0.14, 1.0)
const CRIMSON_EDGE := Color(0.72, 0.24, 0.25, 1.0)
const BRASS := Color(0.72, 0.61, 0.37, 1.0)
const BRASS_DIM := Color(0.46, 0.40, 0.27, 1.0)
const STEEL_EDGE := Color(0.36, 0.43, 0.40, 1.0)
const PARCHMENT := Color(0.93, 0.90, 0.84, 1.0)
const MUTED_TEXT := Color(0.55, 0.59, 0.56, 1.0)
const SHADOW := Color(0.03, 0.04, 0.04, 0.88)


func _initialize() -> void:
	if FileAccess.file_exists(PATH) and not "--force" in OS.get_cmdline_user_args():
		print("skip (exists): ", PATH)
		quit()
		return
	var t := Theme.new()
	var font := _build_tactical_font()
	t.default_font = font
	t.default_font_size = 20

	for type: String in ["Label", "Button"]:
		t.set_color("font_color", type, PARCHMENT)
		t.set_color("font_outline_color", type, SHADOW)
		t.set_constant("outline_size", type, 1)
		t.set_color("font_shadow_color", type, SHADOW)
		t.set_constant("shadow_offset_x", type, 0)
		t.set_constant("shadow_offset_y", type, 2)
		t.set_constant("shadow_outline_size", type, 1)

	t.set_color("font_disabled_color", "Button", MUTED_TEXT)
	t.set_color("font_hover_color", "Button", Color(0.98, 0.96, 0.90, 1.0))
	t.set_color("font_pressed_color", "Button", Color(0.86, 0.82, 0.74, 1.0))
	t.set_color("font_focus_color", "Button", PARCHMENT)

	_button(t, "Button", STEEL_BG, STEEL_EDGE)
	_variation(t, "PrimaryButton", CORPS_GREEN, BRASS, Color(0.97, 0.94, 0.86, 1.0))
	_variation(t, "GreenButton", CORPS_GREEN, Color(0.42, 0.62, 0.47, 1.0), PARCHMENT)
	_variation(t, "RedButton", CRIMSON, CRIMSON_EDGE, Color(0.96, 0.86, 0.84, 1.0))

	# Bottom tab bar: dark gunmetal cells, selected tab in Survey Corps green with brass top bar.
	t.add_type("TabButton")
	t.set_type_variation("TabButton", "Button")
	var tab := _chamfer(Color(0.08, 0.10, 0.09, 0.96), Color(0.18, 0.22, 0.20, 1.0), 0, 1)
	t.set_stylebox("normal", "TabButton", tab)
	t.set_stylebox("hover", "TabButton", _chamfer(Color(0.12, 0.15, 0.14, 0.96), STEEL_EDGE, 0, 1))
	var on := _chamfer(CORPS_GREEN_DARK, BRASS, 0, 0)
	on.border_width_top = 3
	t.set_stylebox("pressed", "TabButton", on)
	t.set_stylebox("hover_pressed", "TabButton", on)
	t.set_stylebox("focus", "TabButton", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "TabButton", tab)
	t.set_font_size("font_size", "TabButton", 17)

	# Panels: chamfered dark steel plates with fine brass trim; cards: gunmetal with dimmed brass edge.
	t.set_stylebox("panel", "Panel", _chamfer(INK_BG, BRASS_DIM, 8, 2))
	t.set_stylebox("panel", "PanelContainer", _chamfer(INK_BG, BRASS_DIM, 8, 2))
	t.add_type("CardPanel")
	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _chamfer(CARD_BG, BRASS_DIM, 6, 2))
	t.add_type("Pill")
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", _chamfer(Color(0.06, 0.08, 0.07, 0.82), STEEL_EDGE, 4, 1))

	# Progress bars: crisp angular gunmetal track, muted brass-gold fill.
	t.set_stylebox("background", "ProgressBar", _chamfer(Color(0.06, 0.08, 0.07, 0.9), Color(0.24, 0.29, 0.27, 0.9), 2, 1))
	t.set_stylebox("fill", "ProgressBar", _chamfer(BRASS, Color(0.86, 0.76, 0.52, 1.0), 1, 0))

	var err := ResourceSaver.save(t, PATH)
	print("saved ", PATH, " ", err)
	quit(err)


static func _build_tactical_font() -> FontVariation:
	var cjk := FontVariation.new()
	cjk.base_font = load("res://assets/fonts/NotoSansTC-Variable.ttf")
	cjk.variation_opentype = {"wght": 700}
	cjk.variation_embolden = 0.45

	var composite := FontVariation.new()
	composite.base_font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	composite.fallbacks = [cjk]
	return composite


## 45-degree chamfered steel plate (corner_detail = 1 produces crisp military bevels).
static func _chamfer(bg: Color, border: Color, bevel: int, border_w: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_corner_radius_all(bevel)
	b.corner_detail = 1
	b.set_border_width_all(border_w)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	b.anti_aliasing = true
	return b


static func _button(t: Theme, type: String, face: Color, edge: Color) -> void:
	t.set_stylebox("normal", type, _chamfer(face, edge, 6, 2))
	t.set_stylebox("hover", type, _chamfer(face.lightened(0.08), edge.lightened(0.15), 6, 2))
	var down := _chamfer(face.darkened(0.12), edge, 6, 2)
	down.content_margin_top = 10
	down.content_margin_bottom = 6
	t.set_stylebox("pressed", type, down)
	t.set_stylebox("hover_pressed", type, down)
	t.set_stylebox("disabled", type, _chamfer(Color(0.14, 0.16, 0.15, 0.75), Color(0.24, 0.27, 0.25, 0.75), 6, 1))
	var focus := _chamfer(Color(0, 0, 0, 0), BRASS, 6, 2)
	t.set_stylebox("focus", type, focus)


static func _variation(t: Theme, type: String, face: Color, edge: Color, text_color: Color) -> void:
	t.add_type(type)
	t.set_type_variation(type, "Button")
	_button(t, type, face, edge)
	t.set_color("font_color", type, text_color)
	t.set_color("font_hover_color", type, text_color.lightened(0.08))
	t.set_color("font_pressed_color", type, text_color.darkened(0.08))
	t.set_color("font_focus_color", type, text_color)
