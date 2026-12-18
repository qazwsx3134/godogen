extends SceneTree
## Lays out the walled district of chapter 3 (scenes/maria.tscn), in metres with the root unscaled.
##   - Streets: a bent main street from the spawn square over the market plaza to the breached gate, and one lane on
##     each side (the lanes of Chapters.STREETS run on them), with crooked cross alleys.
##   - Houses: rows along the street fronts below, each house with its own setback, angle, size and roof. A relaxation
##     pass then closes or opens every gap: solids touch or leave GAP metres, and keep clear of the lanes.
##   - The 50 m wall, its gates and corner towers (tools/great_wall.gd) around it.
##   - The street mask the ground shader paves with (assets/art/ui/maria_streets.png).
## It overwrites the whole scene; commit hand edits first and read the diff. Applied 2026-12-18.
##   godot --headless --path . --script res://tools/maria_layout.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const Chapters = preload("res://scripts/chapters.gd")
const PATH := "res://scenes/maria.tscn"
const MASK := "res://assets/art/ui/maria_streets.png"
const VILLAGE := "res://scenes/props/village/"
const WALL := "res://scenes/props/wall/"
const ROOFS := ["rust", "brick", "ochre", "umber", "rust", "brick"]
const HALF := Vector2(67.5, 120.0)
const GAP := 10.0  # narrowest open gap between solids (4 Levi widths)
const SEED := 845
const MAX_SEEDS := 60

## Street fronts, walked so that the houses stand on the right. `back`: the line is the rear of the row instead (it
## leans on the wall). Models by short name: s/l = small and long town house, k = blacksmith, i = inn, g = garrison house.
const ROWS := [
	# Main street, west side (walking south), then the same blocks' backs along the west lane (walking north).
	{"from": Vector2(-5, -24), "to": Vector2(-3, 4), "houses": "lsl"},
	{"from": Vector2(-5, 15), "to": Vector2(-11, 36), "houses": "sks"},
	{"from": Vector2(-31, 6), "to": Vector2(-29, -20), "houses": "sls"},
	{"from": Vector2(-24, 34), "to": Vector2(-28, 18), "houses": "s"},
	# Main street, east side (walking north), and the east lane (walking south).
	{"from": Vector2(7, 46), "to": Vector2(11, 20), "houses": "sls"},
	{"from": Vector2(15, 8), "to": Vector2(14, -22), "houses": "ksl"},
	{"from": Vector2(31, -16), "to": Vector2(31, 2), "houses": "ss"},
	# Market plaza: the bell tower on its west side, a short row on the east.
	{"from": Vector2(-19, -56), "to": Vector2(-19, -46), "houses": "t"},
	{"from": Vector2(22, -38), "to": Vector2(24, -64), "houses": "sls"},
	# The blocks in front of the gate.
	{"from": Vector2(-15, -100), "to": Vector2(-17, -82), "houses": "lk"},
	{"from": Vector2(13, -80), "to": Vector2(12, -100), "houses": "sl"},
	# Leaning on the west wall (walking north), with open ground between the groups.
	{"from": Vector2(-67, 104), "to": Vector2(-67, 78), "houses": "lsk", "back": true},
	{"from": Vector2(-67, 58), "to": Vector2(-67, 22), "houses": "slis", "back": true},
	{"from": Vector2(-67, 4), "to": Vector2(-67, -18), "houses": "gl", "back": true},
	{"from": Vector2(-67, -36), "to": Vector2(-67, -72), "houses": "slks", "back": true},
	{"from": Vector2(-67, -92), "to": Vector2(-67, -108), "houses": "ls", "back": true},
	# Leaning on the east wall (walking south).
	{"from": Vector2(67, -106), "to": Vector2(67, -76), "houses": "isl", "back": true},
	{"from": Vector2(67, -58), "to": Vector2(67, -34), "houses": "sks", "back": true},
	{"from": Vector2(67, -14), "to": Vector2(67, 24), "houses": "lsls", "back": true},
	{"from": Vector2(67, 42), "to": Vector2(67, 60), "houses": "gs", "back": true},
	{"from": Vector2(67, 78), "to": Vector2(67, 108), "houses": "ils", "back": true},
]
const MODELS := {"s": "house_1", "l": "house_2", "k": "blacksmith", "i": "inn", "g": "house_3", "t": "bell_tower"}
const TREES := [Vector2(-38, 92), Vector2(44, 70), Vector2(-27, -68), Vector2(46, -24), Vector2(-46, 12)]
const WELL := Vector2(-28, 104)
## Centre lines (metres) and half widths of what is paved.
const STREET_LINES := [
	[8.5, [Vector2(0, 120), Vector2(0, 100), Vector2(-2, 71), Vector2(-4, 42), Vector2(4, 12), Vector2(5, -8), Vector2(1, -35), Vector2(0, -57), Vector2(-2, -90), Vector2(0, -120)]],
	[6.5, [Vector2(0, 100), Vector2(-12, 76), Vector2(-24, 52), Vector2(-38, 18), Vector2(-40, -5), Vector2(-35, -45), Vector2(-40, -80), Vector2(-42, -106), Vector2(-14, -112), Vector2(0, -110)]],
	[6.5, [Vector2(0, 100), Vector2(14, 76), Vector2(28, 52), Vector2(40, 30), Vector2(42, 5), Vector2(38, -40), Vector2(36, -70), Vector2(32, -96), Vector2(14, -110), Vector2(0, -110)]],
	[5.0, [Vector2(-67, 14), Vector2(-38, 12), Vector2(-16, 10), Vector2(3, 9)]],
	[5.0, [Vector2(4, 14), Vector2(22, 12), Vector2(42, 15), Vector2(56, 33), Vector2(67, 34)]],
	[5.0, [Vector2(-67, -27), Vector2(-38, -30), Vector2(0, -32), Vector2(38, -28), Vector2(67, -24)]],
	[5.0, [Vector2(-67, -83), Vector2(-40, -78), Vector2(0, -74), Vector2(35, -72), Vector2(67, -67)]],
	[5.0, [Vector2(-67, 68), Vector2(-40, 62), Vector2(-20, 58)]],
	[5.0, [Vector2(26, 58), Vector2(48, 68), Vector2(67, 69)]],
]
const SQUARES := [[Vector2(0, 98), 22.0], [Vector2(0, -55), 21.0], [Vector2(0, -112), 15.0], [Vector2(-28, 100), 9.0]]

var rng := RandomNumberGenerator.new()
var items: Array[Dictionary] = []  # at, turn (radians, 3D yaw), half (Vector2, or radius for a circle), scale, model
var keep: Array = []  # [point, metres] the solids stay clear of
var rays: Array = []  # [from, to] opening shots


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	for lane: Array in Chapters.STREETS:
		for p: Vector2 in lane:
			keep.append([_m(p), 5.2])
		rays.append([Vector2(0, 100), _m(lane[1])])
	keep.append_array([[Vector2(0, 100), 15.0], [Vector2(0, -57.5), 17.5], [Vector2(0, -112.5), 10.5]])
	var left := 999
	for s: int in MAX_SEEDS:
		rng.seed = SEED + s
		_place()
		left = _relax()
		print("seed %d: %d solids, %d unresolved" % [SEED + s, items.size(), left])
		if left == 0:
			break
	if left > 0:
		push_error("no seed settles: loosen ROWS")
		for line: Variant in _problems():
			print("  ", line)
		quit(1)
		return
	_paint_streets()
	_save()
	quit()


func _m(px: Vector2) -> Vector2:
	return (px - Vector2(540, 960)) / 8.0


func _place() -> void:
	items.clear()
	for t: Vector2 in TREES:
		items.append({"at": t, "turn": 0.0, "half": 1.25, "scale": 1.0, "model": "tree"})
	items.append({"at": WELL, "turn": 0.4, "half": 1.75, "scale": 1.0, "model": "well"})
	for row: Dictionary in ROWS:
		var along: Vector2 = (row.to - row.from).normalized()
		var right := Vector2(-along.y, along.x)
		var total := 0.0
		var group: Array[Dictionary] = []
		for letter: String in row.houses:
			var model: String = MODELS[letter]
			var sample := (load(VILLAGE + model + ".tscn") as PackedScene).instantiate() as MeshInstance3D
			var box := sample.get_aabb()
			sample.free()
			var size := rng.randf_range(0.9, 1.12)
			group.append({"half": Vector2(box.size.x, box.size.z) * 0.5 * size, "scale": size, "model": model})
			total += box.size.x * size - 0.5
		var s: float = row.from.distance_to(row.to) * 0.5 - total * 0.5  # centred on the line
		for item: Variant in group:
			var half: Vector2 = item.half
			var setback := rng.randf_range(0.0, 2.4)
			var reach := half.y - setback * 0.4 if row.get("back", false) else half.y + setback
			var spot: Vector2 = row.from + along * (s + half.x)
			item.at = spot - right * reach if row.get("back", false) else spot + right * reach
			var front := -right  # the door side, local +Z
			item.turn = atan2(front.x, front.y) + deg_to_rad(rng.randf_range(-9.0, 9.0))
			s += half.x * 2.0 - 0.5
			items.append(item)


func _poly(item: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(item.at + (item.half * c).rotated(-item.turn))
	return out


## [signed distance, unit vector from a to b, middle of the gap]: a point has no size, a rectangle is its polygon.
func _between(a: PackedVector2Array, b: PackedVector2Array) -> Array:
	var pa := Vector2.ZERO
	var pb := Vector2.ZERO
	if a.size() == 4 and b.size() == 4:
		var deep := -INF
		var axis := Vector2.ZERO
		for pair: Array in [[a, b, 1.0], [b, a, -1.0]]:
			for i: int in 4:
				var n: Vector2 = (pair[0][(i + 1) % 4] - pair[0][i]).orthogonal().normalized()
				if n.dot(pair[0][(i + 2) % 4] - pair[0][i]) > 0.0:
					n = -n
				var low := INF
				for v: Vector2 in pair[1]:
					low = minf(low, n.dot(v - pair[0][i]))
				if low > deep:
					deep = low
					axis = n * pair[2]
		if deep <= 0.0:
			return [deep, axis, a[0]]
	var best := INF
	for i: int in a.size():
		for j: int in b.size():
			var q := Geometry2D.get_closest_points_between_segments(a[i], a[(i + 1) % a.size()], b[j], b[(j + 1) % b.size()])
			var d := q[0].distance_to(q[1])
			if d < best:
				best = d
				pa = q[0]
				pb = q[1]
	if a.size() == 1 and Geometry2D.is_point_in_polygon(a[0], b) or b.size() == 1 and Geometry2D.is_point_in_polygon(b[0], a):
		return [-best, (pa - pb).normalized(), pa]
	if best < 0.01:  # a line through the polygon: out along its centre
		return [0.0, ((b[0] + b[b.size() / 2]) * 0.5 - a[0]).slide((a[1] - a[0]).normalized()).normalized() if a.size() == 2 else Vector2.ZERO, pa]
	return [best, (pb - pa).normalized(), (pa + pb) * 0.5]


func _shape(item: Dictionary) -> PackedVector2Array:
	return PackedVector2Array([item.at]) if item.half is float else _poly(item)


func _size(item: Dictionary) -> float:
	return item.half if item.half is float else 0.0


## How far to move along the gap (+ closes it): touching, or GAP apart.
func _fix(gap: float, house_pair: bool) -> float:
	if gap > 0.05 and gap < GAP + 0.1:
		return gap + 0.5 if house_pair and gap < 4.5 else gap - GAP - 0.2
	if gap < -1.6:
		return gap + 1.0
	return 0.0


func _relax() -> int:
	for step: int in 300:
		var moved := _step(0.5)
		if moved == 0:
			return _problems().size()
	return _problems().size()


func _step(rate: float) -> int:
	var shapes := items.map(_shape)
	var push: Array[Vector2] = []
	push.resize(items.size())
	var count := 0
	for i: int in items.size():
		for j: Variant in i:
			if items[i].at.distance_to(items[j].at) > 36.0:
				continue
			var r := _between(shapes[j], shapes[i])
			var gap: float = r[0] - _size(items[i]) - _size(items[j])
			var f := _fix(gap, not items[i].half is float and not items[j].half is float)
			if f != 0.0 and not (gap > 0.0 and _filled(r[2], shapes, i, j)):
				count += 1
				push[i] -= r[1] * f * rate
				push[j] += r[1] * f * rate
		for side: Array in _walls(shapes[i], _size(items[i])):
			var f := _fix(side[0], not items[i].half is float)
			if f != 0.0:
				count += 1
				push[i] += side[1] * f
		for k: Array in keep:
			var r := _between(PackedVector2Array([k[0]]), shapes[i])
			var short: float = k[1] + _size(items[i]) - r[0]
			if short > 0.0:
				count += 1
				push[i] += r[1] * (short + 0.2)
		for ray: Array in rays:
			var r := _between(PackedVector2Array(ray), shapes[i])
			var short: float = 3.2 + _size(items[i]) - r[0]
			if short > 0.0:
				count += 1
				push[i] += r[1] * (short + 0.2)
	for i: int in items.size():
		items[i].at += push[i].limit_length(3.0)
	return count


## Another house stands in the middle of the gap between i and j, so nobody flies through it.
func _filled(at: Vector2, shapes: Array, i: int, j: int) -> bool:
	for k: int in shapes.size():
		if k != i and k != j and shapes[k].size() == 4 and Geometry2D.is_point_in_polygon(at, shapes[k]):
			return true
	return false


## [gap, outward normal] to each arena edge within reach.
func _walls(shape: PackedVector2Array, radius: float) -> Array:
	var out := []
	for n: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var far := -INF
		for v: Variant in shape:
			far = maxf(far, v.dot(n))
		out.append([absf(n.x) * HALF.x + absf(n.y) * HALF.y - far - radius, n])
	return out


func _problems() -> Array[String]:
	var bad: Array[String] = []
	var shapes := items.map(_shape)
	for i: int in items.size():
		for j: Variant in i:
			var r := _between(shapes[j], shapes[i])
			var gap: float = r[0] - _size(items[i]) - _size(items[j])
			if gap > 0.05 and gap < GAP and not _filled(r[2], shapes, i, j) or gap < -2.2:
				bad.append("%s %s - %s %s: %.1f m" % [items[i].model, items[i].at.round(), items[j].model, items[j].at.round(), gap])
		for side: Array in _walls(shapes[i], _size(items[i])):
			if side[0] > 0.05 and side[0] < GAP or side[0] < -3.0:
				bad.append("%s %s - wall %s: %.1f m" % [items[i].model, items[i].at.round(), side[1], side[0]])
		for k: Array in keep:
			if _between(PackedVector2Array([k[0]]), shapes[i])[0] - _size(items[i]) < k[1] - 0.3:
				bad.append("%s %s covers %s" % [items[i].model, items[i].at.round(), k[0]])
		for ray: Array in rays:
			if _between(PackedVector2Array(ray), shapes[i])[0] - _size(items[i]) < 3.0:
				bad.append("%s %s blocks the shot to %s" % [items[i].model, items[i].at.round(), ray[1]])
	return bad


## Distance in metres to the nearest paved edge (negative on the paving), 4 px per metre; 0.5 grey = the edge, 2 m to
## either side fit in the range.
func _paint_streets() -> void:
	var image := Image.create_empty(540, 960, false, Image.FORMAT_L8)
	for y: int in 960:
		for x: int in 540:
			var p := Vector2(x + 0.5, y + 0.5) / 4.0 - HALF
			var d := INF
			for street: Array in STREET_LINES:
				for i: int in street[1].size() - 1:
					d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, street[1][i], street[1][i + 1])) - street[0])
			for square: Array in SQUARES:
				d = minf(d, p.distance_to(square[0]) - square[1])
			for house: Variant in items:  # an apron around every house: streets run up to the doorsteps
				if d > -0.5 and not house.half is float and house.at.distance_to(p) < 18.0:
					var q: Vector2 = ((p - house.at).rotated(house.turn)).abs() - house.half
					d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() - 2.2)
			var v := clampf(0.5 + d / 4.0, 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v, v))
	image.save_png(MASK)


func _save() -> void:
	var root := Node3D.new()
	root.name = "Maria"
	var wall := SB.add(root, Node3D.new(), "GreatWall") as Node3D
	_wall_side(wall, "North", 5, Vector3(0, 0, -HALF.y - 1.0), 0.0, 27.0, "gate_breached")
	_wall_side(wall, "South", 5, Vector3(0, 0, HALF.y + 1.0), PI, 27.0, "gate_closed")
	_wall_side(wall, "West", 10, Vector3(-HALF.x - 1.0, 0, 0), PI / 2, 24.0)
	_wall_side(wall, "East", 10, Vector3(HALF.x + 1.0, 0, 0), -PI / 2, 24.0)
	for c: Array in [["NorthWest", -1, -1], ["NorthEast", 1, -1], ["SouthWest", -1, 1], ["SouthEast", 1, 1]]:
		_add(wall, WALL + "wall_tower.tscn", "Tower" + c[0], Vector3(c[1] * (HALF.x + 6.2), 0, c[2] * (HALF.y + 6.2)), 0.0)
	var houses := SB.add(root, Node3D.new(), "Houses") as Node3D
	var props := SB.add(root, Node3D.new(), "Props") as Node3D
	var counts := {}
	var bag: Array = []
	for i: int in items.size():
		var item := items[i]
		var anchor := Marker3D.new()
		anchor.position = Vector3(item.at.x, 0, item.at.y)
		anchor.rotation.y = item.turn
		SB.add(root, anchor, "Anchor%d" % (i + 1))
		if item.half is float:
			anchor.set_meta(&"radius_px", item.half * 8.0)
			anchor.set_meta(&"tree_obstacle" if item.model == "tree" else &"building_obstacle", true)
			if item.model == "well":
				_add(props, VILLAGE + "well.tscn", "Well", anchor.position, item.turn)
			continue
		anchor.set_meta(&"building_obstacle", true)
		anchor.set_meta(&"size_px", (item.half * 16.0).snappedf(0.1))
		counts[item.model] = counts.get(item.model, 0) + 1
		# House1 stands on the anchor after the last tree and the well, and so on.
		var house := _add(houses, VILLAGE + item.model + ".tscn", "House%d" % (i - TREES.size()), anchor.position, item.turn, item.scale) as MeshInstance3D
		if house.mesh.get_surface_count() > 1:
			if bag.is_empty():
				bag = ROOFS.duplicate()
			house.set_surface_override_material(1, load("res://assets/models/medieval-village/roof_%s.tres" % bag.pop_at(rng.randi_range(0, bag.size() - 1))))
	_dress(props)
	print(counts)
	SB.save_scene(root, PATH, {"overwrite": true})


func _wall_side(parent: Node, side: String, count: int, centre: Vector3, turn: float, length: float, gate := "") -> void:
	var along := Vector3.RIGHT.rotated(Vector3.UP, turn)
	for i: int in count:
		var k := i - (count - 1) * 0.5
		if gate and is_zero_approx(k):
			_add(parent, WALL + gate + ".tscn", side + "Gate", centre, turn)
			continue
		var piece := _add(parent, WALL + "wall_segment.tscn", "%s%d" % [side, i + 1], centre + along * k * length, turn)
		piece.scale.x = length / 24.0


func _add(parent: Node, path: String, node_name: String, at: Vector3, turn: float, size := 1.0) -> Node3D:
	var node := SB.instance(path) as Node3D
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
	SB.add(parent, node, node_name)
	return node


## Loose goods against the house fronts and stalls around the plaza: low, no collision, out of the flight lines.
func _dress(props: Node) -> void:
	var n := 0
	for item: Variant in items:
		if item.half is float or rng.randf() < 0.35:
			continue
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var at: Vector2 = item.at + Vector2(side * item.half.x * rng.randf_range(0.45, 0.8), item.half.y + rng.randf_range(0.5, 1.2)).rotated(-item.turn)
		if absf(at.x) > HALF.x - 1.0 or absf(at.y) > HALF.y - 1.0 or items.any(func(o: Dictionary) -> bool: return o.half is Vector2 and Geometry2D.is_point_in_polygon(at, _poly(o))):
			continue
		var plaza := at.distance_to(Vector2(0, -55)) < 34.0
		var pick: String = ["marketstand_1", "marketstand_2"][n % 2] if plaza else ["crate", "barrel", "hay", "cart", "barrel", "crate"][n % 6]
		n += 1
		_add(props, VILLAGE + pick + ".tscn", "Goods%d" % n, Vector3(at.x, 0, at.y), item.turn + rng.randf_range(-0.3, 0.3))
