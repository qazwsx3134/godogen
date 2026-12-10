extends Node2D
## MMO-style damage number (presentation only, real time): chunky digits drawn one by one, each with a white
## outline, alternately raised, slightly overlapping, filled with a vertical gradient that gets brighter toward the
## bottom (orange top -> pale yellow bottom; critical: red top -> pale pink bottom). Each digit pops in left to right
## from small to big with a springy overshoot (godot-ui rule 1: grow from the centre, TRANS_BACK-style, <= 0.2 s).
## Drifts up, then fades. combat_feedback.gd stacks quick hits: each newer number sits a little higher, overlaps the
## previous one and draws on top of it.
## The gradient runs in shaders/damage_number.gdshader. Every look value is an export: tune it in damage_number.tscn.

const GRADIENT := preload("res://shaders/damage_number.gdshader")
const NORMAL_FILL := Color(1, 0, 1)  # marker colours the shader replaces with the gradient
const CRITICAL_FILL := Color(0, 1, 1)

@export var font: Font = preload("res://assets/fonts/LilitaOne-Regular.ttf")
@export var font_size := 30
@export var critical_size := 38
@export var outline_size := 8
@export var outline_color := Color.WHITE
@export var overlap := 3.0
@export var stagger := 4.0
@export var rise := 40.0
@export var life := 1.0
@export var pop_delay := 0.035
@export var pop_time := 0.2  ## seconds for one digit to grow in
@export var pop_from := 0.2  ## starting scale of a digit
@export var pop_overshoot := 3.0  ## back-ease strength: 3 peaks about 25% past full size
@export var normal_top := Color("ff5a00")
@export var normal_bottom := Color("fff7b8")
@export var critical_top := Color("d4062b")
@export var critical_bottom := Color("ffd9e6")
@export var burst_color := Color("e60d33")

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
	# Digits sit on a baseline at 0.35 * size with a cap height of about 0.7 * size; staggered ones start higher.
	m.set_shader_parameter(&"gradient_top", size * 0.35 - size * 0.7 - stagger * 0.5)
	m.set_shader_parameter(&"gradient_bottom", size * 0.35)
	material = m
	queue_redraw()


func _size() -> int:
	return critical_size if critical else font_size


## Digit scale `t` seconds after it starts popping: pop_from -> overshoot -> 1 (back ease out).
func pop_scale(t: float) -> float:
	var u := clampf(t / pop_time, 0.0, 1.0) - 1.0
	return lerpf(pop_from, 1.0, 1.0 + (pop_overshoot + 1.0) * u * u * u + pop_overshoot * u * u)


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	# Holds while it pops, then floats up and fades out on the way.
	var k := clampf((_age - pop_time) / maxf(life - pop_time, 0.01), 0.0, 1.0)
	position.y = _start_y - rise * ease(k, 0.6)
	modulate.a = 1.0 - smoothstep(0.35, 1.0, k)
	queue_redraw()


func _draw() -> void:
	var size := _size()
	var widths: Array[float] = []
	var total := overlap
	for ch in text:
		var w := font.get_char_size(ch.unicode_at(0), size).x
		widths.append(w)
		total += w - overlap
	var x := -total / 2.0
	var baseline := size * 0.35
	if critical:
		_draw_burst(Vector2(x - 6.0, -size * 0.15), size * 0.62 * pop_scale(_age))
	for i in text.length():
		var w: float = widths[i]
		var t := _age - i * pop_delay
		if t < 0.0:
			break
		# Grow from the glyph's centre by drawing it at a scaled font size (no draw transform, so the shader's
		# local y stays true and the gradient keeps its place).
		var pop_size := maxi(roundi(size * pop_scale(t)), 1)
		var pw := font.get_char_size(text.unicode_at(i), pop_size).x
		var lift := -stagger if i % 2 == 1 else 0.0
		var at := Vector2(x + (w - pw) / 2.0, baseline + lift + (pop_size - size) * 0.35)
		draw_char_outline(font, at, text[i], pop_size, outline_size, outline_color)
		draw_char(font, at, text[i], pop_size, CRITICAL_FILL if critical else NORMAL_FILL)
		x += w - overlap


## Original spiky burst behind a critical number.
func _draw_burst(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var r := radius if i % 2 == 0 else radius * 0.55
		points.append(center + Vector2.from_angle(TAU * i / 20.0 + 0.2) * r)
	draw_colored_polygon(points, Color.WHITE)
	var inner := PackedVector2Array()
	for p in points:
		inner.append(center + (p - center) * 0.78)
	draw_colored_polygon(inner, burst_color)
