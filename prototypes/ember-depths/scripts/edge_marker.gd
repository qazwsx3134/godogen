extends Control
## Points at something that is off screen (an open door, the floor boss): the arrow sits on the screen edge where
## the line from the screen centre to the target leaves it, turned toward the target, with a tag beside it. It hides
## while the target is in view. `target` is a node to follow (the marker frees itself when that node goes);
## otherwise `point` is a fixed world position.

## How far the arrow stays in from the left, top, right and bottom edge (the HUD panels sit in the margins).
const MARGIN := Vector4(90.0, 170.0, 90.0, 200.0)
const SEEN_PAD: float = 30.0  ## a target this far inside the screen needs no arrow

var target: Variant = null  ## Node2D or null; Variant because the node may be freed under us
var point: Vector2 = Vector2.ZERO

var _time: float = 0.0

@onready var _arrow: Node2D = %Arrow
@onready var _tag: Label = %Tag


func show_for(text: String, color: Color, node: Node2D = null, world_point: Vector2 = Vector2.ZERO) -> void:
	_tag.text = text
	_arrow.modulate = color
	target = node
	point = world_point


func _process(delta: float) -> void:
	var world: Vector2 = point
	if target != null:
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			queue_free()
			return
		world = target.global_position
	var screen: Vector2 = get_viewport().get_canvas_transform() * world
	var view: Rect2 = get_viewport_rect()
	visible = not view.grow(-SEEN_PAD).has_point(screen)
	if not visible:
		return
	var center: Vector2 = view.size * 0.5
	var dir: Vector2 = (screen - center).normalized()
	var box := Rect2(Vector2(MARGIN.x, MARGIN.y), view.size - Vector2(MARGIN.x + MARGIN.z, MARGIN.y + MARGIN.w))
	var reach_x: float = INF
	if absf(dir.x) > 0.0001:
		reach_x = ((box.end.x if dir.x > 0.0 else box.position.x) - center.x) / dir.x
	var reach_y: float = INF
	if absf(dir.y) > 0.0001:
		reach_y = ((box.end.y if dir.y > 0.0 else box.position.y) - center.y) / dir.y
	position = center + dir * minf(reach_x, reach_y)
	_time += delta
	_arrow.rotation = dir.angle() + PI * 0.5
	_arrow.scale = Vector2.ONE * (1.3 + 0.18 * sin(_time * 6.0))
	# the tag sits beside the arrow on the side facing the screen centre, so it never leaves the screen
	var tag_size: Vector2 = _tag.get_combined_minimum_size()
	var side: float = 1.0 if position.x < center.x else -1.0
	_tag.size = tag_size
	_tag.position = Vector2(side * (44.0 + tag_size.x * 0.5) - tag_size.x * 0.5, -tag_size.y * 0.5)
