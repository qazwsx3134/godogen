extends Control
## Arcade / MapleStory-Style Exaggerated Damage Popup Renderer:
## - Uses open-source SIL OFL Lilita One (ultra-chunky display font) for numbers & ASCII callouts,
##   and NotoSansTC for CJK text (+EXP, +楓幣, skill names).
## - Normal damage: vivid orange-red -> golden-yellow vertical gradient + white border + dark rim.
## - Critical hit: massive electric crimson-red -> hot-pink -> candy-pink gradient + thick white border
##   + dark plum outer rim + explosive 2.15x slam-in + impact micro-shake + flaring 10-point starburst.
## - Smooth upward float and gradual alpha fade-out, fully object-pooled via CanvasItem._draw().

const DIGIT_SHADER := preload("res://shaders/maple_damage_digit.gdshader")
const FILL_SENTINEL := Color(1.0, 0.0, 1.0, 1.0)
const WHITE_BORDER := Color(1.0, 1.0, 1.0, 0.99)

const STYLES := {
	# Normal Damage (matches reference '4800'): top fiery orange-red -> mid golden-orange -> bottom bright gold
	"dmg": {
		"top": Color(1.00, 0.34, 0.00), "mid": Color(1.00, 0.64, 0.02), "bot": Color(1.00, 0.92, 0.24),
		"rim": Color(0.24, 0.06, 0.00), "size": 1.08, "overlap": 0.08, "lead": 1.20, "star": false, "white": true, "shake": 0.0,
	},
	# Critical Hit (matches reference '841R 260Q'): hot red-coral -> electric hot-pink -> bright candy pink-violet
	"crit": {
		"top": Color(1.00, 0.14, 0.28), "mid": Color(1.00, 0.24, 0.64), "bot": Color(1.00, 0.56, 0.95),
		"rim": Color(0.14, 0.01, 0.12), "size": 1.56, "overlap": 0.11, "lead": 1.28, "star": true, "white": true, "shake": 7.5,
	},
	"finisher": {
		"top": Color(1.00, 0.10, 0.45), "mid": Color(0.95, 0.20, 0.90), "bot": Color(1.00, 0.85, 1.00),
		"rim": Color(0.12, 0.00, 0.18), "size": 1.85, "overlap": 0.12, "lead": 1.32, "star": true, "white": true, "shake": 10.0,
	},
	# Skill Hit: blazing solar gold-amber (distinct from normal & crit)
	"skill": {
		"top": Color(1.00, 0.42, 0.00), "mid": Color(1.00, 0.78, 0.08), "bot": Color(1.00, 0.98, 0.56),
		"rim": Color(0.26, 0.07, 0.00), "size": 1.26, "overlap": 0.09, "lead": 1.24, "star": false, "white": true, "shake": 2.5,
	},
	# Player Hurt (Maple NoViolet)
	"hurt": {
		"top": Color(0.92, 0.78, 1.00), "mid": Color(0.64, 0.26, 0.98), "bot": Color(0.26, 0.04, 0.54),
		"rim": Color(0.14, 0.01, 0.26), "size": 1.05, "overlap": 0.08, "lead": 1.18, "star": false, "white": true, "shake": 3.0,
	},
	# Heal (Maple NoGreen)
	"heal": {
		"top": Color(0.84, 1.00, 0.54), "mid": Color(0.26, 0.88, 0.24), "bot": Color(0.06, 0.44, 0.10),
		"rim": Color(0.02, 0.16, 0.03), "size": 0.95, "overlap": 0.06, "lead": 1.12, "star": false, "white": true, "shake": 0.0,
	},
	"exp": {
		"top": Color(0.92, 0.98, 1.00), "mid": Color(0.56, 0.86, 1.00), "bot": Color(0.24, 0.56, 0.88),
		"rim": Color(0.04, 0.12, 0.24), "size": 0.72, "overlap": 0.0, "lead": 1.0, "star": false, "white": false, "shake": 0.0,
	},
	"meso": {
		"top": Color(1.00, 0.98, 0.72), "mid": Color(1.00, 0.78, 0.16), "bot": Color(0.76, 0.44, 0.02),
		"rim": Color(0.25, 0.14, 0.01), "size": 0.72, "overlap": 0.0, "lead": 1.0, "star": false, "white": false, "shake": 0.0,
	},
	"level": {
		"top": Color(1.00, 1.00, 0.82), "mid": Color(1.00, 0.86, 0.18), "bot": Color(0.86, 0.42, 0.00),
		"rim": Color(0.30, 0.12, 0.00), "size": 1.48, "overlap": 0.0, "lead": 1.0, "star": true, "white": true, "shake": 6.0,
	},
	"skillname": {
		"top": Color(1.00, 1.00, 0.96), "mid": Color(1.00, 0.94, 0.78), "bot": Color(0.82, 0.68, 0.42),
		"rim": Color(0.26, 0.12, 0.04), "size": 0.68, "overlap": 0.0, "lead": 1.0, "star": false, "white": false, "shake": 0.0,
	},
	"buff": {
		"top": Color(0.92, 1.00, 1.00), "mid": Color(0.52, 0.90, 1.00), "bot": Color(0.14, 0.56, 0.86),
		"rim": Color(0.02, 0.14, 0.28), "size": 0.72, "overlap": 0.0, "lead": 1.0, "star": false, "white": false, "shake": 0.0,
	},
	"heavy": {
		"top": Color(1.00, 0.78, 0.56), "mid": Color(0.98, 0.18, 0.14), "bot": Color(0.58, 0.00, 0.04),
		"rim": Color(0.22, 0.00, 0.02), "size": 1.46, "overlap": 0.09, "lead": 1.24, "star": true, "white": true, "shake": 6.0,
	},
	"poison": {
		"top": Color(0.90, 1.00, 0.64), "mid": Color(0.54, 0.92, 0.22), "bot": Color(0.14, 0.48, 0.04),
		"rim": Color(0.06, 0.18, 0.02), "size": 0.86, "overlap": 0.0, "lead": 1.0, "star": false, "white": true, "shake": 0.0,
	},
	"mana": {
		"top": Color(0.84, 0.96, 1.00), "mid": Color(0.26, 0.64, 1.00), "bot": Color(0.06, 0.22, 0.66),
		"rim": Color(0.02, 0.06, 0.22), "size": 0.92, "overlap": 0.06, "lead": 1.15, "star": false, "white": true, "shake": 0.0,
	},
}

@export var num_font: Font = preload("res://assets/fonts/LilitaOne-Regular.ttf")
@export var text_font: Font = preload("res://assets/fonts/NotoSansTC.otf")
@export var base_font_size := 46
@export var white_border_size := 9
@export var outer_rim_size := 17
@export var punch := 1.42
@export var crit_punch := 2.15
@export var pop_height := 18.0
@export var float_rise := 62.0
@export var hold := 0.36
@export var fade := 0.48

var text := ""
var anchor := Vector2.ZERO
var lift := 0.0
var burst_scale := 1.0
var burst_alpha := 1.0
var to_ui: Callable
var _style: Dictionary = STYLES["dmg"]
var _is_numeric := false
var _is_ascii := false
var _shake_amp := 0.0
var _on_done: Callable
var _tween: Tween
var _shader_mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_material()


func _ensure_material() -> void:
	if _shader_mat == null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = DIGIT_SHADER
		material = _shader_mat


func pop(value: String, at_world: Vector2, style := "dmg", delay := 0.0, mapper := Callable(), on_done := Callable()) -> void:
	_ensure_material()
	_style = STYLES.get(style, STYLES["dmg"])
	_on_done = on_done
	anchor = at_world
	to_ui = mapper
	text = value + "!" if (style == "crit" and not value.ends_with("!")) else value
	_is_numeric = _looks_numeric(value)
	_is_ascii = _is_pure_ascii(text)
	lift = 0.0
	burst_scale = 1.45 if bool(_style.star) else 1.0
	burst_alpha = 1.0
	_shake_amp = float(_style.shake)
	visible = true
	set_process(true)

	# Bind vertical gradient stops (bottom -> mid -> top)
	_shader_mat.set_shader_parameter(&"grad_bottom", _style.bot)
	_shader_mat.set_shader_parameter(&"grad_mid", _style.mid)
	_shader_mat.set_shader_parameter(&"grad_top", _style.top)

	if _tween and _tween.is_valid():
		_tween.kill()
	var base := Vector2.ONE * float(_style.size)
	var is_crit_pop := bool(_style.star)
	scale = base * (crit_punch if is_crit_pop else punch)
	modulate.a = 0.0
	rotation = randf_range(-0.16, 0.16) if is_crit_pop else 0.0
	_place()
	queue_redraw()

	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_property(self, "modulate:a", 1.0, 0.02)
	if is_crit_pop:
		# Exaggerated crit slam: huge 2.15x -> overshoot 0.92x -> settle 1.0x + flaring starburst
		_tween.parallel().tween_property(self, "scale", base * 0.92, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(self, "rotation", 0.0, 0.12)
		_tween.parallel().tween_property(self, "lift", pop_height * 1.35, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(self, "burst_scale", 0.95, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "scale", base, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(self, "burst_alpha", 0.0, 0.28).set_ease(Tween.EASE_IN)
	else:
		_tween.parallel().tween_property(self, "scale", base, 0.095).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(self, "lift", pop_height, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "lift", pop_height + float_rise * 0.42, hold).set_trans(Tween.TRANS_LINEAR)
	_tween.tween_property(self, "lift", pop_height + float_rise, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_finish)


func _finish() -> void:
	set_process(false)
	visible = false
	if _on_done.is_valid():
		_on_done.call(self)
	else:
		queue_free()


func _process(delta: float) -> void:
	if _shake_amp > 0.1:
		_shake_amp = maxf(0.0, _shake_amp - 48.0 * delta)
	if bool(_style.star) and burst_alpha > 0.01:
		queue_redraw()
	_place()


func _place() -> void:
	var at: Vector2 = to_ui.call(anchor) if to_ui.is_valid() else anchor
	var jitter := Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp)) if _shake_amp > 0.1 else Vector2.ZERO
	position = at - Vector2(0, lift) + jitter


func _looks_numeric(s: String) -> bool:
	if s.is_empty():
		return false
	var c := s.unicode_at(0)
	return c >= 48 and c <= 57


func _is_pure_ascii(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) > 127:
			return false
	return true


func _active_font() -> Font:
	return num_font if (_is_ascii and num_font != null) else text_font


func _draw() -> void:
	var f := _active_font()
	if f == null or text.is_empty():
		return
	var rim_col: Color = _style.rim
	var has_white: bool = bool(_style.white)
	var overlap: float = float(_style.overlap) if _is_numeric else 0.0
	var lead_mul: float = float(_style.lead) if _is_numeric else 1.0

	if not _is_numeric or text.length() <= 1:
		var sz := roundi(float(base_font_size) * lead_mul)
		var str_size := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
		var baseline_y := str_size.y * 0.32
		if _shader_mat:
			_shader_mat.set_shader_parameter(&"y_top", baseline_y - str_size.y * 0.78)
			_shader_mat.set_shader_parameter(&"y_bottom", baseline_y)
		if bool(_style.star) and burst_alpha > 0.02:
			_draw_starburst(Vector2(-str_size.x * 0.34, baseline_y - str_size.y * 0.45), str_size.y * 0.78 * burst_scale)
		var pos := Vector2(-str_size.x * 0.5, baseline_y)
		_draw_layered_glyph(f, pos, text, sz, rim_col, has_white)
		return

	# Tight arcade / MapleStory glyph layout: oversized lead digit + negative kerning + subtle wave
	var glyphs: Array[Dictionary] = []
	var total_w := 0.0
	var max_h := 0.0
	for i in text.length():
		var ch := text.substr(i, 1)
		var fsz := roundi(float(base_font_size) * (lead_mul if i == 0 else 1.0))
		var gsz := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var step := gsz.x * (1.0 - (overlap if i > 0 else 0.0))
		var x := total_w - (gsz.x * overlap if i > 0 else 0.0)
		var wave_y := 0.0 if i == 0 else (2.0 if (i % 2 == 1) else -1.5)
		glyphs.append({"ch": ch, "fsz": fsz, "x": x, "w": gsz.x, "h": gsz.y, "wy": wave_y})
		total_w += step
		max_h = maxf(max_h, gsz.y)

	var x_off := -total_w * 0.5
	var baseline := max_h * 0.32
	if _shader_mat:
		_shader_mat.set_shader_parameter(&"y_top", baseline - max_h * 0.78)
		_shader_mat.set_shader_parameter(&"y_bottom", baseline + 2.0)

	if bool(_style.star) and burst_alpha > 0.02:
		_draw_starburst(Vector2(x_off + glyphs[0].w * 0.14, baseline - max_h * 0.48), max_h * 0.88 * burst_scale)

	# Draw right-to-left so left digits cleanly overlap on top of right digits.
	for i in range(glyphs.size() - 1, -1, -1):
		var g: Dictionary = glyphs[i]
		var pt := Vector2(x_off + float(g.x), baseline + float(g.wy))
		_draw_layered_glyph(f, pt, g.ch, int(g.fsz), rim_col, has_white)


func _draw_layered_glyph(f: Font, pt: Vector2, ch: String, fsz: int, rim_col: Color, has_white: bool) -> void:
	# 1. Soft dark drop shadow below
	var shadow := Color(rim_col.r, rim_col.g, rim_col.b, 0.62)
	draw_string_outline(f, pt + Vector2(0, 3.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outer_rim_size, shadow)
	# 2. Heavy dark outer contour rim
	var rim := Color(rim_col.r, rim_col.g, rim_col.b, 0.99)
	draw_string_outline(f, pt, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outer_rim_size if has_white else white_border_size, rim)
	# 3. Crisp pure WHITE inner border
	if has_white:
		draw_string_outline(f, pt, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, white_border_size, WHITE_BORDER)
	# 4. Inner vertical gradient fill rendered via maple_damage_digit.gdshader
	draw_string(f, pt, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, FILL_SENTINEL)


func _draw_starburst(center: Vector2, outer_r: float) -> void:
	var spikes := 12
	var a := clampf(burst_alpha, 0.0, 1.0)
	draw_colored_polygon(_star_pts(center, spikes, outer_r * 1.12, outer_r * 0.44), Color(0.22, 0.01, 0.16, 0.85 * a))
	draw_colored_polygon(_star_pts(center, spikes, outer_r * 1.00, outer_r * 0.40), Color(1.0, 1.0, 1.0, 0.96 * a))
	draw_colored_polygon(_star_pts(center, spikes, outer_r * 0.84, outer_r * 0.34), Color(1.0, 0.34, 0.72, 0.94 * a))
	draw_colored_polygon(_star_pts(center, spikes, outer_r * 0.56, outer_r * 0.24), Color(1.0, 0.96, 0.55, 0.96 * a))


func _star_pts(center: Vector2, spikes: int, outer_r: float, inner_r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var ang := TAU * float(i) / float(spikes * 2) - 0.35
		var r := outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(ang) * r, sin(ang) * r))
	return pts
