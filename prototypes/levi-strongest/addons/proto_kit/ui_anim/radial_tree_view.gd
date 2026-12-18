@tool
class_name RadialTreeView
extends DragScroll
## Reusable center-radiating star/talent tree canvas with free 2D drag panning, hidden scrollbars,
## concentric radar rings, glowing conduits, and a central emblem medallion.

@export var canvas_size := Vector2(1560.0, 1460.0)
@export var center_offset := Vector2(780.0, 680.0)
@export var first_radius := 178.0
@export var step_radius := 152.0
@export var node_size := Vector2(156.0, 92.0)
@export var core_icon: Texture2D
@export var core_bg_color := Color(0.08, 0.13, 0.10, 0.98)
@export var accent_color := Color(0.82, 0.69, 0.41, 0.96)
@export var unlocked_line_color := Color(0.62, 0.56, 0.38, 0.85)
@export var locked_line_color := Color(0.22, 0.27, 0.25, 0.7)

var canvas: Control
var _backdrop: _RadialBackdrop
var _edges: Array[Dictionary] = []
var _nodes := {}  # id -> Control


class _RadialBackdrop extends Control:
	var center := Vector2(780.0, 680.0)
	var branch_angles: PackedFloat32Array = PackedFloat32Array()
	var edges: Array[Dictionary] = []
	var owned_set := {}
	var unlocked_set := {}
	var core_icon: Texture2D
	var core_bg := Color(0.08, 0.13, 0.10, 0.98)
	var accent := Color(0.82, 0.69, 0.41, 0.96)
	var unlocked_col := Color(0.62, 0.56, 0.38, 0.85)
	var locked_col := Color(0.22, 0.27, 0.25, 0.7)

	func _draw() -> void:
		for r: float in [110.0, 178.0, 330.0, 482.0, 634.0]:
			draw_arc(center, r, 0.0, TAU, 72, Color(0.24, 0.31, 0.28, 0.28), 1.2, true)
		for deg: float in branch_angles:
			var dir := Vector2.from_angle(deg_to_rad(deg))
			draw_line(center + dir * 64.0, center + dir * 700.0, Color(0.24, 0.30, 0.27, 0.22), 1.5, true)
		for e: Dictionary in edges:
			var a: Vector2 = e.from
			var b: Vector2 = e.to
			var tid: Variant = e.target_id
			if owned_set.has(tid):
				draw_line(a, b, Color(accent.r, accent.g, accent.b, 0.35), 9.0, true)
				draw_line(a, b, accent.lightened(0.08), 3.0, true)
			elif unlocked_set.has(tid):
				draw_line(a, b, unlocked_col, 2.5, true)
			else:
				draw_line(a, b, locked_col, 2.0, true)
		var oct := PackedVector2Array()
		for i in 8:
			var ang := TAU * float(i) / 8.0 + PI / 8.0
			oct.append(center + Vector2.from_angle(ang) * 58.0)
		draw_colored_polygon(oct, core_bg)
		var oct_o := PackedVector2Array(oct)
		oct_o.append(oct[0])
		draw_polyline(oct_o, accent, 2.5, true)
		draw_arc(center, 66.0, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.55), 1.5, true)
		if core_icon:
			draw_texture_rect(core_icon, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false, Color.WHITE)


func _ready() -> void:
	allow_horizontal = true
	allow_vertical = true
	super._ready()
	_ensure_canvas()


func _ensure_canvas() -> void:
	if canvas != null:
		return
	canvas = get_node_or_null("Canvas") as Control
	if canvas == null:
		canvas = Control.new()
		canvas.name = "Canvas"
		add_child(canvas)
	canvas.custom_minimum_size = canvas_size
	canvas.mouse_filter = Control.MOUSE_FILTER_PASS


## Builds a center-radiating tree.
## branches: Array of {"label": String, "angle_deg": float, "plaque_offset": Vector2, "nodes": Array}
## node_factory: Callable(id) -> Control
func build_radial(branches: Array, node_factory: Callable) -> Dictionary:
	_ensure_canvas()
	for child in canvas.get_children():
		child.queue_free()
	_nodes.clear()
	_edges.clear()

	_backdrop = _RadialBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.center = center_offset
	_backdrop.core_icon = core_icon
	_backdrop.core_bg = core_bg_color
	_backdrop.accent = accent_color
	_backdrop.unlocked_col = unlocked_line_color
	_backdrop.locked_col = locked_line_color
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_backdrop)

	var angles := PackedFloat32Array()
	for b_idx in branches.size():
		var branch: Dictionary = branches[b_idx]
		var deg: float = branch.get("angle_deg", -90.0 + 360.0 * float(b_idx) / maxf(float(branches.size()), 1.0))
		angles.append(deg)
		var dir := Vector2.from_angle(deg_to_rad(deg))
		var perp := Vector2(-dir.y, dir.x)

		var label_txt: String = str(branch.get("label", ""))
		if not label_txt.is_empty():
			var plaque := Label.new()
			plaque.text = label_txt
			plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plaque.add_theme_font_size_override("font_size", 14)
			plaque.add_theme_color_override("font_color", accent_color)
			plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var p_off: Vector2 = branch.get("plaque_offset", dir * 100.0)
			plaque.position = center_offset + p_off - Vector2(60.0, 12.0)
			plaque.size = Vector2(120.0, 24.0)
			canvas.add_child(plaque)

		var prev := center_offset
		var node_ids: Array = branch.get("nodes", [])
		for i in node_ids.size():
			var id: Variant = node_ids[i]
			var dist := first_radius + step_radius * float(i)
			var side_shift := 0.0 if i == 0 else (22.0 if i % 2 == 1 else -22.0)
			var pos := center_offset + dir * dist + perp * side_shift
			_edges.append({"from": prev, "to": pos, "target_id": id})
			prev = pos

			var node: Control = node_factory.call(id)
			node.position = pos - node_size * 0.5
			node.size = node_size
			canvas.add_child(node)
			_nodes[id] = node

	_backdrop.branch_angles = angles
	_backdrop.edges = _edges
	_backdrop.queue_redraw()
	return _nodes


func set_node_states(owned_set: Dictionary, unlocked_set: Dictionary) -> void:
	if _backdrop:
		_backdrop.owned_set = owned_set
		_backdrop.unlocked_set = unlocked_set
		_backdrop.queue_redraw()


func center_view(vertical_bias := 0.46) -> void:
	var view_size := size
	if view_size.x <= 1.0:
		view_size = Vector2(540.0, 680.0)
	scroll_horizontal = maxi(roundi(center_offset.x - view_size.x * 0.5), 0)
	scroll_vertical = maxi(roundi(center_offset.y - view_size.y * vertical_bias), 0)
