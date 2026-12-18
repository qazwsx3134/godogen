extends RefCounted
## Draws the soldier seen from above, dressed in the equipped gear. Shared by the in-game body and the equipment
## screen's preview. Every look is an original placeholder design (simple shapes); rarity tints the trim.

const Armory = preload("res://scripts/armory.gd")
const SKIN := Color(0.86, 0.82, 0.72)
const HAIR := Color(0.14, 0.13, 0.12)
const BLADE := Color(0.85, 0.92, 1.0)


static func rarity_color(look: Dictionary, slot: StringName) -> Color:
	return Armory.RARITY_COLORS[look[slot].rarity] if look.has(slot) else Color(0.5, 0.5, 0.5)


static func item(look: Dictionary, slot: StringName) -> StringName:
	return look[slot].id if look.has(slot) else &""


## `look` is Armory.equipped. `f` is the facing direction; `s` scales the whole figure (1 = in game).
static func draw(c: CanvasItem, at: Vector2, f: Vector2, look: Dictionary, flying: bool, s: float, blades := true) -> void:
	var side := f.orthogonal()
	_feet(c, at, f, side, look, s)
	_body(c, at, f, side, look, flying, s)
	c.draw_circle(at, 7.5 * s, SKIN)
	c.draw_circle(at + f * 2.0 * s, 4.0 * s, HAIR)
	_head(c, at, f, side, look, s)
	if blades:
		_weapon(c, at, f, look, flying, s)


static func _feet(c: CanvasItem, at: Vector2, f: Vector2, side: Vector2, look: Dictionary, s: float) -> void:
	var id := item(look, &"feet")
	if id == &"":
		return
	var color: Color = {&"light_boots": Color(0.55, 0.42, 0.3), &"iron_boots": Color(0.5, 0.52, 0.56), &"jet_boots": Color(0.3, 0.34, 0.4)}[id]
	for k: float in [-1.0, 1.0]:
		var p: Vector2 = at - f * 6.0 * s + side * 4.0 * k * s
		c.draw_circle(p, 3.2 * s, color)
		c.draw_arc(p, 3.2 * s, 0.0, TAU, 12, rarity_color(look, &"feet"), 1.0 * s)
		if id == &"jet_boots":
			c.draw_circle(p - f * 3.0 * s, 1.6 * s, Color(0.6, 0.85, 1.0, 0.8))


static func _body(c: CanvasItem, at: Vector2, f: Vector2, side: Vector2, look: Dictionary, flying: bool, s: float) -> void:
	var id := item(look, &"body")
	var trim := rarity_color(look, &"body")
	var cape_len := (16.0 if flying else 11.0) * s
	var cape := Color(0.24, 0.3, 0.22)
	var width := 7.0
	match id:
		&"cloak":
			cape = Color(0.36, 0.22, 0.2)
			cape_len *= 1.35
			width = 9.0
		&"leather":
			cape = Color(0.42, 0.3, 0.2)
		&"plate":
			cape = Color(0.4, 0.44, 0.48)
			cape_len *= 0.7
	var poly := PackedVector2Array([at + side * width * s, at - side * width * s,
		at - f * cape_len - side * 4.0 * s, at - f * cape_len + side * 4.0 * s])
	c.draw_colored_polygon(poly, cape)
	if id != &"":
		c.draw_polyline(poly + PackedVector2Array([poly[0]]), trim, 1.2 * s)
	if id == &"plate":
		c.draw_arc(at, 9.0 * s, f.angle() + PI - 1.2, f.angle() + PI + 1.2, 10, Color(0.7, 0.75, 0.8), 3.0 * s)


static func _head(c: CanvasItem, at: Vector2, f: Vector2, side: Vector2, look: Dictionary, s: float) -> void:
	var trim := rarity_color(look, &"head")
	match item(look, &"head"):
		&"bandana":
			c.draw_arc(at, 6.5 * s, f.angle() + PI * 0.35, f.angle() + PI * 1.65, 14, Color(0.75, 0.2, 0.2), 2.5 * s)
			c.draw_line(at - f * 6.0 * s, at - f * 11.0 * s + side * 3.0 * s, Color(0.75, 0.2, 0.2), 1.6 * s)
		&"goggles":
			for k: float in [-1.0, 1.0]:
				c.draw_circle(at + f * 4.5 * s + side * 3.0 * k * s, 2.2 * s, Color(0.5, 0.85, 0.95))
				c.draw_arc(at + f * 4.5 * s + side * 3.0 * k * s, 2.2 * s, 0.0, TAU, 10, trim, 0.8 * s)
		&"helm":
			c.draw_circle(at, 6.0 * s, Color(0.55, 0.57, 0.6))
			c.draw_arc(at, 6.0 * s, 0.0, TAU, 16, trim, 1.2 * s)
			c.draw_line(at - f * 5.0 * s, at + f * 5.0 * s, Color(0.75, 0.77, 0.8), 1.5 * s)
	if look.has(&"head"):
		c.draw_circle(at - f * 6.5 * s, 1.3 * s, trim)


static func _weapon(c: CanvasItem, at: Vector2, f: Vector2, look: Dictionary, flying: bool, s: float) -> void:
	var spread := 0.35 if flying else 0.7
	var trim := rarity_color(look, &"weapon")
	match item(look, &"weapon"):
		&"long_sword":
			c.draw_line(at + f * 8.0 * s, at + f * 27.0 * s, BLADE, 2.6 * s)
			c.draw_line(at + f * 7.0 * s - f.orthogonal() * 3.0 * s, at + f * 7.0 * s + f.orthogonal() * 3.0 * s, trim, 2.0 * s)
		&"serrated":
			for k: float in [-1.0, 1.0]:
				var d := f.rotated(spread * k)
				var pts := PackedVector2Array()
				for j: int in 7:
					var t := float(j) / 6.0
					pts.append(at + d * (8.0 + 12.0 * t) * s + d.orthogonal() * (1.5 if j % 2 == 0 else -1.5) * s)
				c.draw_polyline(pts, BLADE, 1.6 * s)
				c.draw_circle(at + d * 8.0 * s, 1.4 * s, trim)
		_:
			for k: float in [-1.0, 1.0]:
				var d := f.rotated(spread * k)
				c.draw_line(at + d * 8.0 * s, at + d * 19.0 * s, BLADE, 2.0 * s)
				if look.has(&"weapon"):
					c.draw_circle(at + d * 8.0 * s, 1.4 * s, trim)
