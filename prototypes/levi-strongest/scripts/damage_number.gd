extends Node2D
## Tactical steel damage number (presentation only, real time): angular Chakra Petch digits with a crisp dark ink
## outline, subtle vertical sheen (steel silver -> parchment for normal; crimson -> hot brass for nape criticals),
## tight spring-in and clean upward fade.

const GRADIENT := preload("res://shaders/damage_number.gdshader")
const NORMAL_FILL := Color(1, 0, 1)  # marker colours the shader replaces with the gradient
const CRITICAL_FILL := Color(0, 1, 1)

@export var font: Font = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
@export var font_size := 26
@export var critical_size := 34
@export var outline_size := 3
@export var outline_color := Color(0.05, 0.07, 0.06, 0.94)
@export var overlap := 1.5
@export var stagger := 2.0
@export var rise := 36.0
@export var life := 0.85
@export var pop_delay := 0.035
@export var pop_time := 0.2  ## seconds for one digit to grow in
@export var pop_from := 0.2  ## starting scale of a digit
@export var pop_overshoot := 3.0  ## back-ease strength: 3 peaks about 25% past full size
@export var normal_top := Color("f0ece0")
@export var normal_bottom := Color("9bb0ad")
@export var critical_top := Color("e6d4a3")
@export var critical_bottom := Color("a62629")
@export var burst_color := Color("9e2428")

var text := ""
var critical := false
var _age := 0.0
var _start_y := 0.0


func show_damage(amount: int, is_critical: bool) -> void:
	text = str(amount)
	critical = is_critical
	_start_y = position.y
	var size := _size()
	var m := ShaderMaterial.new()
	m.shader = GRADIENT
	m.set_shader_parameter(&"normal_top", normal_top)
	m.set_shader_parameter(&"normal_bottom", normal_bottom)
	m.set_shader_parameter(&"critical_top", critical_top)
	m.set_shader_parameter(&"critical_bottom", critical_bottom)
	m.set_shader_parameter(&"gradient_top", size * 0.35 - size * 0.7 - stagger * 0.5)
	m.set_shader_parameter(&"gradient_bottom", size * 0.35)
	material = m
	queue_redraw()


func _size() -> int:
	return critical_size if critical else font_size


func pop_scale(t: float) -> float:
	var u := clampf(t / pop_time, 0.0, 1.0) - 1.0
	return lerpf(pop_from, 1.0, 1.0 + (pop_overshoot + 1.0) * u * u * u + pop_overshoot * u * u)


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	var k := clampf((_age - pop_time) / maxf(life - pop_time, 0.01), 0.0, 1.0)
	position.y = _start_y - rise * ease(k, 0.6)
	modulate.a = 1.0 - smoothstep(0.4, 1.0, k)
	queue_redraw()


func _draw() -> void:
	var size := _size()
	var widths: Array[float] = []
	var total := overlap
	for ch: Variant in text:
		var w := font.get_char_size(ch.unicode_at(0), size).x
		widths.append(w)
		total += w - overlap
	var x := -total / 2.0
	var baseline := size * 0.35
	if critical:
		_draw_slash_mark(Vector2(0.0, -size * 0.05), (total * 0.65 + 14.0) * pop_scale(_age))
	for i: int in text.length():
		var w: float = widths[i]
		var t := _age - i * pop_delay
		if t < 0.0:
			break
		var pop_size := maxi(roundi(size * pop_scale(t)), 1)
		var pw := font.get_char_size(text.unicode_at(i), pop_size).x
		var lift := -stagger if i % 2 == 1 else 0.0
		var at := Vector2(x + (w - pw) / 2.0, baseline + lift + (pop_size - size) * 0.35)
		draw_char_outline(font, at, text[i], pop_size, outline_size, outline_color)
		draw_char(font, at, text[i], pop_size, CRITICAL_FILL if critical else NORMAL_FILL)
		x += w - overlap


## Sharp diagonal blade-cut accent behind nape critical numbers (replaces cartoon spiky starburst).
func _draw_slash_mark(center: Vector2, half_len: float) -> void:
	var dir := Vector2(1.0, -0.32).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var poly := PackedVector2Array([
		center - dir * half_len,
		center + perp * 4.5,
		center + dir * half_len,
		center - perp * 4.5,
	])
	draw_colored_polygon(poly, Color(burst_color, 0.85))
	draw_line(center - dir * half_len, center + dir * half_len, Color(0.95, 0.90, 0.78, 0.9), 1.5, true)
