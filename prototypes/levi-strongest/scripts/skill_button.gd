extends Button
## Spin skill button (bottom right). Fills like a dial as energy builds; glows and becomes pressable when full and
## Levi is in flight. The press is handled as UI, so it never starts a launch underneath.

@export var radius := 44.0
@export var fill_color := Color(0.7, 0.88, 1.0)
@export var ready_color := Color(1.0, 0.85, 0.35)

const ICON = preload("res://assets/art/icons/spin.png")

var fraction := 0.0
var usable := false
var active := 0.0  # 0..1 of the running spin
var _t := 0.0


func show_energy(energy_fraction: float, can_use: bool, spin_fraction: float) -> void:
	fraction = energy_fraction
	usable = can_use
	active = spin_fraction
	disabled = not can_use


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	draw_circle(c, radius, Color(0, 0, 0, 0.55))
	if active > 0.0:
		draw_arc(c, radius - 5.0, -PI / 2.0, -PI / 2.0 + TAU * active, 40, ready_color, 8.0)
	else:
		draw_arc(c, radius - 5.0, -PI / 2.0, -PI / 2.0 + TAU * fraction, 40, ready_color if fraction >= 1.0 else fill_color, 8.0)
	if usable:
		draw_arc(c, radius + 3.0 + 2.0 * sin(_t * 8.0), 0.0, TAU, 40, Color(ready_color, 0.8), 3.0)
	var icon_size := radius * 1.25
	draw_texture_rect(ICON, Rect2(c - Vector2.ONE * icon_size / 2.0, Vector2.ONE * icon_size), false,
		Color.WHITE if usable or active > 0.0 else Color(0.6, 0.6, 0.7, 0.8))
