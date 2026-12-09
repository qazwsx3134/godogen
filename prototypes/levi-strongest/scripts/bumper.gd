extends StaticBody2D
## Tree bumper: solid, reflects with a boost. The collision circle is the size source; the drawing follows it.

const Look = preload("res://scripts/look.gd")

var cooldown_left := 0.0
var _flash := 0.0

@onready var shape: CollisionShape2D = %Shape


func radius() -> float:
	return (shape.shape as CircleShape2D).radius


## Called by the player on contact. Returns true when the boost applies (not on cooldown).
func bump(cooldown: float) -> bool:
	if cooldown_left > 0.0:
		return false
	cooldown_left = cooldown
	_flash = 1.0
	queue_redraw()
	return true


func tick(dt: float) -> void:
	cooldown_left = maxf(cooldown_left - dt, 0.0)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		queue_redraw()


func _draw() -> void:
	if not Look.bodies_2d:  # the 2.5D view shows a tree model
		return
	var r := radius()
	draw_circle(Vector2(0, r * 0.25), r, Color(0.05, 0.06, 0.04, 0.5))
	draw_circle(Vector2.ZERO, r, Color(0.2, 0.28, 0.16).lerp(Color(0.9, 1.0, 0.7), _flash * 0.6))
	draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.55, Color(0.3, 0.4, 0.22))
	draw_circle(Vector2(-r * 0.15, -r * 0.1), r * 0.18, Color(0.36, 0.26, 0.17))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.62, 0.7, 0.45, 0.8), 2.0)
