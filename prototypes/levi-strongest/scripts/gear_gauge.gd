extends Control
## Under the vitality bars: ODM gear gas pressure gauge, ultra-hard steel blade durability and slanted spare blade rack.
## Values come from RunDirector each frame.

@export var bar_width := 124.0
@export var gas_color := Color(0.72, 0.84, 0.85, 1.0)
@export var low_gas_color := Color(0.85, 0.42, 0.22, 1.0)
@export var blade_color := Color(0.86, 0.89, 0.87, 1.0)
@export var track_color := Color(0.06, 0.08, 0.07, 0.90)
@export var frame_color := Color(0.42, 0.48, 0.45, 0.90)
@export var max_spares := 4

var gas := 1.0  # 0..1 of capacity
var sharpness := 1.0
var spares := 4


func show_gear(gas_fraction: float, blade_sharpness: float, spare_blades: int) -> void:
	if is_equal_approx(gas, gas_fraction) and is_equal_approx(sharpness, blade_sharpness) and spares == spare_blades:
		return
	%LowGas.visible = gas_fraction < 0.2
	if %LowGas.visible:
		%LowGas.text = "GAS %d%%" % floori(clampf(gas_fraction, 0.0, 1.0) * 100)
	gas = gas_fraction
	sharpness = blade_sharpness
	spares = spare_blades
	queue_redraw()


func _draw() -> void:
	var low := gas < 0.2
	var g_col := low_gas_color if low else gas_color

	# Row 1: ODM gas canister silhouette + segmented pressure bar (25% ticks).
	_draw_canister(Vector2(2.0, 1.0), g_col, low)
	_draw_segmented_bar(Vector2(18.0, 3.0), gas, g_col, 4)

	# Row 2: Ultra-hard steel blade silhouette + tapered durability bar + slanted spare blade rack.
	_draw_blade_icon(Vector2(2.0, 19.0), blade_color)
	_draw_blade_bar(Vector2(18.0, 21.0), sharpness, blade_color if sharpness > 0.0 else Color(0.45, 0.36, 0.32, 0.9))

	var slots := maxi(max_spares, spares)
	var rack_x := 18.0 + bar_width + 8.0
	for i: int in slots:
		var sx := rack_x + i * 9.0
		var slot := PackedVector2Array([
			Vector2(sx + 2.5, 19.0),
			Vector2(sx + 7.5, 19.0),
			Vector2(sx + 5.0, 31.0),
			Vector2(sx, 31.0),
		])
		var active := i < spares
		draw_colored_polygon(slot, blade_color if active else track_color)
		var border := PackedVector2Array([slot[0], slot[1], slot[2], slot[3], slot[0]])
		draw_polyline(border, Color(0.95, 0.96, 0.94, 0.95) if active else frame_color, 1.2, true)


func _draw_canister(at: Vector2, color: Color, low: bool) -> void:
	# Nozzle + body outline so it reads as a pressurized ODM canister.
	draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(4.0, 2.5)), color)
	draw_rect(Rect2(at + Vector2(1.0, 2.5), Vector2(8.0, 10.5)), color if low else Color(color, 0.85))
	draw_line(at + Vector2(1.0, 6.0), at + Vector2(9.0, 6.0), track_color, 1.2)
	draw_rect(Rect2(at + Vector2(1.0, 2.5), Vector2(8.0, 10.5)), frame_color, false, 1.0)


func _draw_blade_icon(at: Vector2, color: Color) -> void:
	var blade := PackedVector2Array([
		at + Vector2(7.0, 0.0),
		at + Vector2(9.5, 2.0),
		at + Vector2(4.5, 12.0),
		at + Vector2(1.5, 12.0),
	])
	draw_colored_polygon(blade, color)
	draw_line(at + Vector2(1.0, 10.0), at + Vector2(6.0, 10.0), Color(0.72, 0.61, 0.37, 1.0), 1.5)


func _draw_segmented_bar(at: Vector2, fraction: float, color: Color, segments: int) -> void:
	var h := 8.0
	draw_rect(Rect2(at, Vector2(bar_width, h)), track_color)
	var fill_w := bar_width * clampf(fraction, 0.0, 1.0)
	if fill_w > 0.5:
		draw_rect(Rect2(at + Vector2(1.0, 1.0), Vector2(maxf(fill_w - 2.0, 0.0), h - 2.0)), color)
	for s: int in range(1, segments):
		var tx := at.x + bar_width * (float(s) / float(segments))
		draw_line(Vector2(tx, at.y + 1.0), Vector2(tx, at.y + h - 1.0), track_color, 1.5)
	draw_rect(Rect2(at, Vector2(bar_width, h)), frame_color, false, 1.2)


func _draw_blade_bar(at: Vector2, fraction: float, color: Color) -> void:
	var h := 8.0
	var tip := 5.0
	var bg := PackedVector2Array([
		at,
		at + Vector2(bar_width, 0.0),
		at + Vector2(bar_width - tip, h),
		at + Vector2(0.0, h),
	])
	draw_colored_polygon(bg, track_color)
	var fill_w := bar_width * clampf(fraction, 0.0, 1.0)
	if fill_w > 2.0:
		var inner_tip := minf(tip, fill_w * 0.4)
		var fg := PackedVector2Array([
			at + Vector2(1.0, 1.0),
			at + Vector2(fill_w - 1.0, 1.0),
			at + Vector2(fill_w - inner_tip, h - 1.0),
			at + Vector2(1.0, h - 1.0),
		])
		draw_colored_polygon(fg, color)
	var border := PackedVector2Array([bg[0], bg[1], bg[2], bg[3], bg[0]])
	draw_polyline(border, frame_color, 1.2, true)
