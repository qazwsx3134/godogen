@tool
class_name BezelFrame
extends Control
## Decorative metallic double-line bezel overlay with 45-degree corner brackets and top specular highlight.
## Attach as a child of any Button or PanelContainer (mouse_filter = IGNORE) to upgrade flat StyleBoxFlat tiles
## into refined military / RPG equipment frames without affecting layout or hitboxes.

@export var accent_color := Color(0.76, 0.64, 0.38, 0.95):
	set(v):
		accent_color = v
		queue_redraw()
@export var inner_inset := 4.0:
	set(v):
		inner_inset = v
		queue_redraw()
@export var corner_len := 10.0:
	set(v):
		corner_len = v
		queue_redraw()
@export var bevel := 6.0:
	set(v):
		bevel = v
		queue_redraw()
@export var highlighted := false:
	set(v):
		highlighted = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 1


static func attach(parent: Control, color: Color, is_highlighted := false, corner_size := 10.0) -> BezelFrame:
	var frame := parent.get_node_or_null("_BezelFrame") as BezelFrame
	if frame == null:
		frame = BezelFrame.new()
		frame.name = "_BezelFrame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		parent.add_child(frame)
	frame.accent_color = color
	frame.highlighted = is_highlighted
	frame.corner_len = corner_size
	return frame


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 16.0 or h < 16.0:
		return
	var col := accent_color.lightened(0.22) if highlighted else accent_color
	var dim := Color(col.r, col.g, col.b, 0.32 if not highlighted else 0.62)
	var hi := Color(col.r, col.g, col.b, 0.85 if highlighted else 0.55)

	# 1. Recessed hairline inner chamfer frame.
	var m := inner_inset
	var b := maxf(bevel - 2.0, 2.0)
	var inner := PackedVector2Array([
		Vector2(m + b, m), Vector2(w - m - b, m),
		Vector2(w - m, m + b), Vector2(w - m, h - m - b),
		Vector2(w - m - b, h - m), Vector2(m + b, h - m),
		Vector2(m, h - m - b), Vector2(m, m + b),
		Vector2(m + b, m),
	])
	draw_polyline(inner, dim, 1.0, true)

	# 2. Top metallic specular glint bar.
	draw_line(Vector2(bevel + 6.0, 2.5), Vector2(w - bevel - 6.0, 2.5), hi, 1.4, true)

	# 3. Four crisp corner brackets following the 45-degree chamfer.
	var c := corner_len
	var bw := 2.0 if highlighted else 1.6
	var o := 1.5
	# Top-left
	draw_polyline(PackedVector2Array([Vector2(o, bevel + c), Vector2(o, bevel), Vector2(bevel, o), Vector2(bevel + c, o)]), col, bw, true)
	# Top-right
	draw_polyline(PackedVector2Array([Vector2(w - bevel - c, o), Vector2(w - bevel, o), Vector2(w - o, bevel), Vector2(w - o, bevel + c)]), col, bw, true)
	# Bottom-right
	draw_polyline(PackedVector2Array([Vector2(w - o, h - bevel - c), Vector2(w - o, h - bevel), Vector2(w - bevel, h - o), Vector2(w - bevel - c, h - o)]), col, bw, true)
	# Bottom-left
	draw_polyline(PackedVector2Array([Vector2(bevel + c, h - o), Vector2(bevel, h - o), Vector2(o, h - bevel), Vector2(o, h - bevel - c)]), col, bw, true)

	# 4. Tiny centered brass rivet ticks on top and bottom edges for high-craft detail.
	if w >= 96.0:
		var cx := w * 0.5
		draw_line(Vector2(cx - 8.0, 1.0), Vector2(cx + 8.0, 1.0), col, 2.2, true)
		draw_line(Vector2(cx - 5.0, h - 1.5), Vector2(cx + 5.0, h - 1.5), dim, 1.4, true)
