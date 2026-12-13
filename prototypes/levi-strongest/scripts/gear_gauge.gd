extends Control
## Under the hearts: gas gauge, current blade sharpness and spare blade pips. Values come from RunDirector each frame.

@export var bar_width := 120.0
@export var gas_color := Color(0.7, 0.88, 1.0)
@export var low_gas_color := Color("ffac88")
@export var blade_color := Color(0.92, 0.95, 1.0)

var gas := 1.0  # 0..1 of capacity
var sharpness := 1.0
var spares := 4


func show_gear(gas_fraction: float, blade_sharpness: float, spare_blades: int) -> void:
	if is_equal_approx(gas, gas_fraction) and is_equal_approx(sharpness, blade_sharpness) and spares == spare_blades:
		return
	%LowGas.visible = gas_fraction < 0.2
	if %LowGas.visible:
		%LowGas.text = "%d%%" % floori(clampf(gas_fraction, 0.0, 1.0) * 100)
	gas = gas_fraction
	sharpness = blade_sharpness
	spares = spare_blades
	queue_redraw()


func _draw() -> void:
	# Gas: small canister icon + bar.
	if gas < 0.2:
		draw_colored_polygon(PackedVector2Array([Vector2(4,0),Vector2(-3,14),Vector2(11,14)]),low_gas_color)
		draw_line(Vector2(4,5),Vector2(4,9),Color("182635"),2)
		draw_circle(Vector2(4,11.5),1,Color("182635"))
	else:
		draw_rect(Rect2(0, 2, 8, 12), Color(0.55, 0.7, 0.8))
	_bar(Vector2(14, 4), gas, low_gas_color if gas < 0.2 else gas_color)
	# Blade: blade icon + sharpness bar + spare pips.
	draw_colored_polygon(PackedVector2Array([Vector2(1, 32), Vector2(4, 32), Vector2(7, 20), Vector2(4, 18)]), blade_color)
	_bar(Vector2(14, 22), sharpness, blade_color if sharpness > 0.0 else Color(0.6, 0.5, 0.45))
	for i in spares:
		draw_rect(Rect2(Vector2(bar_width + 22 + i * 9, 20), Vector2(5, 12)), blade_color)


func _bar(at: Vector2, fraction: float, color: Color) -> void:
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(bar_width + 2, 10)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(bar_width * clampf(fraction, 0.0, 1.0), 8)), color)
