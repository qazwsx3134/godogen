@tool
class_name DragScroll
extends ScrollContainer
## ScrollContainer with hidden scrollbars and direct mouse/touch drag-to-scroll.
## Supports vertical-only or full 2D panning without exposing ugly platform scrollbars.

@export var allow_horizontal := false
@export var allow_vertical := true
@export var drag_threshold := 6.0

var _dragging := false
var _drag_moved := false
var _last_pos := Vector2.ZERO


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER


func was_dragged() -> bool:
	return _drag_moved


func clear_drag_flag() -> void:
	_drag_moved = false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var local_pos := get_local_mouse_position()
			if Rect2(Vector2.ZERO, size).has_point(local_pos):
				_dragging = true
				_drag_moved = false
				_last_pos = event.position
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var delta: Vector2 = event.position - _last_pos
		if delta.length() > drag_threshold * 0.35:
			_drag_moved = true
		_last_pos = event.position
		if allow_horizontal:
			scroll_horizontal -= roundi(delta.x)
		if allow_vertical:
			scroll_vertical -= roundi(delta.y)
	elif event is InputEventScreenDrag:
		var local_pos := get_local_mouse_position()
		if Rect2(Vector2.ZERO, size).has_point(local_pos):
			_drag_moved = true
			if allow_horizontal:
				scroll_horizontal -= roundi(event.relative.x)
			if allow_vertical:
				scroll_vertical -= roundi(event.relative.y)
