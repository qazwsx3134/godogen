extends Control
## The floor's route, bottom (entry) to top (boss): rooms as glyphs, lines to the rooms each one leads to. The
## current room glows, visited rooms are filled, the rooms the doors lead to are outlined.

@export var room_radius: float = 15.0
@export var font_size: int = 17

var route: Array = []
var at: Vector2i = Vector2i(-1, -1)
var visited: Array = []


func show_route(new_route: Array, current: Vector2i, path: Array) -> void:
	route = new_route
	at = current
	visited = path
	queue_redraw()


func room_point(row: int, index: int) -> Vector2:
	var rooms: int = route[row].size()
	return Vector2((index + 0.5) * size.x / rooms, size.y - (row + 0.5) * size.y / route.size())


func _draw() -> void:
	if route.is_empty():
		return
	for row: int in route.size():
		for i: int in route[row].size():
			for j: int in route[row][i].next:
				var lit: bool = visited.has(Vector2i(row, i)) and visited.has(Vector2i(row + 1, j))
				draw_line(room_point(row, i), room_point(row + 1, j), Color(1, 1, 1, 0.7 if lit else 0.22), 2.0)
	var font: Font = get_theme_default_font()
	var ahead: Array = route[at.x][at.y].next if at.x >= 0 else []
	for row: int in route.size():
		for i: int in route[row].size():
			var p: Vector2 = room_point(row, i)
			var here := Vector2i(row, i)
			var fill := Color(0.1, 0.1, 0.14, 0.75)
			if here == at:
				fill = Color(0.95, 0.75, 0.25)
			elif visited.has(here):
				fill = Color(0.45, 0.45, 0.5, 0.9)
			draw_circle(p, room_radius, fill)
			if row == at.x + 1 and ahead.has(i):
				draw_arc(p, room_radius + 3.0, 0.0, TAU, 20, Color.WHITE, 2.0)
			var mark: String = Game.ROOMS[route[row][i].type].mark
			draw_string(font, p + Vector2(-room_radius, font_size * 0.36), mark, HORIZONTAL_ALIGNMENT_CENTER,
				room_radius * 2.0, font_size, Color.BLACK if here == at else Color.WHITE)
