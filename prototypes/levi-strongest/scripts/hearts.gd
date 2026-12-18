extends Control
## Player HP as a row of slanted Survey Corps tactical armor bars (replaces cartoon hearts).
## Size and spacing remain exports so they can be tuned in the editor.

@export var heart_size := 22.0
@export var spacing := 5.0
@export var full_color := Color(0.66, 0.17, 0.18, 1.0)
@export var full_highlight := Color(0.86, 0.36, 0.34, 0.9)
@export var empty_color := Color(0.08, 0.10, 0.09, 0.85)
@export var border_color := Color(0.58, 0.50, 0.33, 0.95)
@export var empty_border_color := Color(0.30, 0.35, 0.32, 0.75)

var current := 5
var maximum := 5


func set_hp(value: int, max_value: int) -> void:
	if current == value and maximum == max_value:
		return
	current = value
	maximum = max_value
	custom_minimum_size = Vector2(maximum * (heart_size + spacing) + 6.0, heart_size * 0.65)
	queue_redraw()


func _draw() -> void:
	var h := heart_size * 0.58
	var w := heart_size
	var slant := 5.0
	var y0 := 3.0
	for i: int in maximum:
		var x0 := i * (w + spacing) + slant
		var poly := PackedVector2Array([
			Vector2(x0, y0),
			Vector2(x0 + w, y0),
			Vector2(x0 + w - slant, y0 + h),
			Vector2(x0 - slant, y0 + h),
		])
		var filled := i < current
		draw_colored_polygon(poly, full_color if filled else empty_color)
		if filled:
			# Crisp metallic top sheen inside each live bar.
			draw_line(Vector2(x0 + 1.0, y0 + 2.0), Vector2(x0 + w - 2.0, y0 + 2.0), full_highlight, 1.5, true)
		else:
			# Diagonal depleted hatch mark so lost HP reads clearly without relying on color alone.
			draw_line(Vector2(x0 + w * 0.3, y0 + 2.0), Vector2(x0 + w * 0.65 - slant, y0 + h - 2.0), empty_border_color, 1.2, true)
		var outline := PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]])
		draw_polyline(outline, border_color if filled else empty_border_color, 1.5, true)
