extends Node2D
## The exit gate at the top of the arena, shown after a stage is cleared. Flying (or standing) inside `zone()` moves to
## the next stage. Size is an export; drawn as an original placeholder.

@export var size := Vector2(150, 70)

var _t := 0.0


func zone() -> Rect2:
	return Rect2(global_position - Vector2(size.x / 2.0, size.y / 2.0), size)


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var half := size / 2.0
	var glow := 0.5 + 0.5 * sin(_t * 4.0)
	draw_rect(Rect2(-half, size), Color(0.95, 0.85, 0.45, 0.12 + 0.1 * glow))
	draw_rect(Rect2(Vector2(-half.x, -half.y), Vector2(12, size.y)), Color(0.45, 0.35, 0.25))
	draw_rect(Rect2(Vector2(half.x - 12, -half.y), Vector2(12, size.y)), Color(0.45, 0.35, 0.25))
	draw_rect(Rect2(-half, Vector2(size.x, 10)), Color(0.55, 0.42, 0.3))
	for i: int in 3:  # arrows pointing up into the gate
		var y := half.y - 8.0 - fmod(_t * 30.0 + i * 18.0, 54.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 8), Vector2(-9, y + 4), Vector2(9, y + 4)]), Color(1, 0.95, 0.7, 0.7))
