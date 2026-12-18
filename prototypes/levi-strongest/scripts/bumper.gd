extends StaticBody2D
## Tree or building bumper: solid, reflects with a boost. The collision shape is the size source; the drawing follows
## it. Trees are circles; buildings are rectangles covering the whole footprint, turned with the
## house (main.gd, from the anchor's size_px and rotation).

const Look = preload("res://scripts/look.gd")

var cooldown_left := 0.0
var _flash := 0.0

@onready var shape: CollisionShape2D = %Shape


## Circle radius; for a building rectangle, half its longer side (draw size, crack size, canopy fade).
func radius() -> float:
	if shape.shape is RectangleShape2D:
		var size: Vector2 = shape.shape.size
		return maxf(size.x, size.y) * 0.5
	return (shape.shape as CircleShape2D).radius


## Distance from `p` to the solid's surface (negative inside).
func clearance(p: Vector2) -> float:
	var local := shape.global_transform.affine_inverse() * p
	if shape.shape is RectangleShape2D:
		var q: Vector2 = local.abs() - shape.shape.size * 0.5
		return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
	return local.length() - radius()


## `p` moved just far enough that a circle of radius `r` there does not overlap the solid.
func push_out(p: Vector2, r: float) -> Vector2:
	var local := shape.global_transform.affine_inverse() * p
	if shape.shape is RectangleShape2D:
		var half: Vector2 = shape.shape.size * 0.5 + Vector2(r, r)
		if absf(local.x) >= half.x or absf(local.y) >= half.y:
			return p  # ponytail: square-cornered push, fine for titans brushing a building
		if half.x - absf(local.x) < half.y - absf(local.y):
			local.x = signf(local.x if local.x != 0.0 else 1.0) * half.x
		else:
			local.y = signf(local.y if local.y != 0.0 else 1.0) * half.y
		return shape.global_transform * local
	var need := radius() + r
	if local.length() >= need:
		return p
	return shape.global_transform * ((local.normalized() if local.length() > 0.01 else Vector2.DOWN) * need)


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
	if shape.shape is RectangleShape2D:
		draw_rect(Rect2(shape.position - shape.shape.size * 0.5, shape.shape.size), Color(0.45, 0.4, 0.34).lerp(Color.WHITE, _flash * 0.5))
		return
	var r := radius()
	draw_circle(Vector2(0, r * 0.25), r, Color(0.05, 0.06, 0.04, 0.5))
	draw_circle(Vector2.ZERO, r, Color(0.2, 0.28, 0.16).lerp(Color(0.9, 1.0, 0.7), _flash * 0.6))
	draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.55, Color(0.3, 0.4, 0.22))
	draw_circle(Vector2(-r * 0.15, -r * 0.1), r * 0.18, Color(0.36, 0.26, 0.17))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.62, 0.7, 0.45, 0.8), 2.0)
