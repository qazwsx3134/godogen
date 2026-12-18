extends Button
## Spin skill button (bottom right). Styled as a Survey Corps tactical steel reticle dial; glows brass-gold when full
## and Levi is in flight. Only redraws when values change or while pulsing in the usable state.

@export var radius := 42.0
@export var fill_color := Color(0.72, 0.84, 0.85, 0.95)
@export var ready_color := Color(0.78, 0.66, 0.40, 1.0)
@export var plate_color := Color(0.08, 0.10, 0.09, 0.88)
@export var rim_color := Color(0.36, 0.43, 0.40, 0.92)

const ICON = preload("res://assets/art/icons/spin.png")

var fraction := 0.0
var usable := false
var active := 0.0  # 0..1 of the running spin
var _t := 0.0


func show_energy(energy_fraction: float, can_use: bool, spin_fraction: float) -> void:
	var changed := not is_equal_approx(fraction, energy_fraction) or usable != can_use or not is_equal_approx(active, spin_fraction)
	fraction = energy_fraction
	usable = can_use
	active = spin_fraction
	disabled = not can_use
	if changed:
		queue_redraw()


func _process(delta: float) -> void:
	if not usable:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	# Chamfered octagonal steel plate.
	var oct := PackedVector2Array()
	for i: int in 8:
		var ang := TAU * float(i) / 8.0 + PI / 8.0
		oct.append(c + Vector2.from_angle(ang) * radius)
	draw_colored_polygon(oct, plate_color)
	var oct_outline := PackedVector2Array(oct)
	oct_outline.append(oct[0])
	draw_polyline(oct_outline, ready_color if usable or active > 0.0 else rim_color, 2.0, true)

	# Cardinal reticle ticks.
	for i: int in 4:
		var dir := Vector2.from_angle(i * PI * 0.5)
		draw_line(c + dir * (radius - 6.0), c + dir * (radius - 1.0), rim_color, 1.5, true)

	# Crisp thin charge / active gauge ring.
	var ring_r := radius - 8.0
	draw_arc(c, ring_r, 0.0, TAU, 36, Color(0.18, 0.22, 0.20, 0.8), 3.0, true)
	if active > 0.0:
		draw_arc(c, ring_r, -PI / 2.0, -PI / 2.0 + TAU * active, 40, ready_color, 4.0, true)
	elif fraction > 0.0:
		draw_arc(c, ring_r, -PI / 2.0, -PI / 2.0 + TAU * fraction, 40, ready_color if fraction >= 1.0 else fill_color, 4.0, true)

	if usable:
		var pulse := 0.45 + 0.45 * sin(_t * 7.0)
		draw_arc(c, radius + 4.0, 0.0, TAU, 36, Color(ready_color, pulse), 2.0, true)

	var icon_size := radius * 1.18
	var tint := Color(0.98, 0.96, 0.90, 1.0) if usable or active > 0.0 else Color(0.76, 0.82, 0.80, 0.88)
	draw_texture_rect(ICON, Rect2(c - Vector2.ONE * icon_size / 2.0, Vector2.ONE * icon_size), false, tint)
