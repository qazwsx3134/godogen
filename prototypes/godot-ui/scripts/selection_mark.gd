extends RefCounted
## Independent of keyboard focus and stack count.
static func paint(slot: Button) -> void:
	slot.draw_rect(Rect2(3,3,19,19), Color("f1cb79"))
	slot.draw_polyline(PackedVector2Array([Vector2(7,12),Vector2(11,16),Vector2(18,8)]),Color("172d2d"),2.5,true)
