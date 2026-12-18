extends Node2D
## Danger zone drawn on the floor: a circle (or a line when `length` > 0) whose fill grows until `duration`
## runs out, then it frees itself. The attacker owns the timing; this only shows it.
## With `flash` on it is instead a one-shot ring that expands and fades (hits, skill areas).

@export var color: Color = Color(1.0, 0.25, 0.2, 0.35)
@export var edge_color: Color = Color(1.0, 0.35, 0.25, 0.9)

var area: float = 100.0
var duration: float = 1.0
var length: float = 0.0  ## > 0: a line of this length along +x, `area` wide
var flash: bool = false
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_t / duration, 0.0, 1.0)
	if flash:
		draw_arc(Vector2.ZERO, area * (0.6 + 0.4 * k), 0.0, TAU, 48, Color(color, color.a * (1.0 - k)), 6.0)
	elif length > 0.0:
		draw_rect(Rect2(0, -area * 0.5, length, area), color)
		draw_rect(Rect2(0, -area * 0.5, length * k, area), Color(color, color.a * 1.6))
		draw_rect(Rect2(0, -area * 0.5, length, area), edge_color, false, 3.0)
	else:
		draw_circle(Vector2.ZERO, area, color)
		draw_circle(Vector2.ZERO, area * k, Color(color, color.a * 1.6))
		draw_arc(Vector2.ZERO, area, 0.0, TAU, 48, edge_color, 3.0)
