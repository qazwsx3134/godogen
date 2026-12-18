extends SceneTree
## Lays out the giant forest (scenes/giant_forest.tscn) with Poisson disk sampling (Bridson):
##   - AnchorN: the playable trunks (2D bumpers) inside the arena, at least TRUNK_GAP apart, kept off the titan
##     formation points (chapters.gd FOREST), the spawn, gate, boss spot and the opening shot rays.
##   - Tree_N / Rock_N: a band of trees and rocks just outside all four sides, so the arena is ringed by forest.
## Applied 2026-12-14. It replaces every Anchor*, Tree_* and rocks-* node, so hand edits to those are lost on a
## re-run; everything else in the scene (Meadow, script) stays. Change SEED or the gaps, re-run, check the diff.
##   godot --headless --path . --script res://tools/forest_layout.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const Chapters = preload("res://scripts/chapters.gd")
const PATH := "res://scenes/giant_forest.tscn"
const TREES := ["res://assets/models/trees/Tree_1.fbx", "res://assets/models/trees/Tree_5.fbx"]
const ROCK := "res://assets/models/mini-forest/rocks-high.glb"

const SEED := 20261214
const PX_PER_LOCAL := 16.0  # 8 px per metre (look.gd) x the scene's scale 2
const CENTER := Vector2(540, 960)  # 1080x1920 field (chapters.gd field_scale 2)
const HALF := Vector2(33.75, 60.0)  # arena half size in scene units
const TRUNK_GAP := 13.0  # playable trunks: 26 m apart
const TRUNK_MARGIN := 6.5  # from the arena edge: the gap to the wall stays >= 80 px (no pinball slot)
const RING_GAP := 8.0  # perimeter trees
const RING_IN := 1.5  # band starts this far outside the edge...
const RING_OUT := 13.0  # ...and ends here
const ROCK_SHARE := 0.22


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var opened := SB.open_scene(PATH)
	var root: Node3D = opened.root
	for child: Variant in root.get_children():
		if child.name.begins_with("Anchor") or child.name.begins_with("Tree_") or child.name.begins_with("rocks-") \
				or child.name.begins_with("Rock_"):
			root.remove_child(child)
			child.free()
	var inner := Rect2(-HALF + Vector2.ONE * TRUNK_MARGIN, (HALF - Vector2.ONE * TRUNK_MARGIN) * 2.0)
	var trunks := poisson(inner, TRUNK_GAP, rng, _clear_of_play)
	trunks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y if absf(a.y - b.y) > 0.01 else a.x < b.x)
	for i: int in trunks.size():
		var anchor := Marker3D.new()
		anchor.position = Vector3(snappedf(trunks[i].x, 0.01), 0.0, snappedf(trunks[i].y, 0.01))
		SB.add(root, anchor, "Anchor%d" % (i + 1))
	var outer := Rect2(-HALF - Vector2.ONE * RING_OUT, (HALF + Vector2.ONE * RING_OUT) * 2.0)
	var ring := poisson(outer, RING_GAP, rng, _in_ring)
	var trees := 0
	var rocks := 0
	for p: Variant in ring:
		var node: Node3D
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if rng.randf() < ROCK_SHARE:
			rocks += 1
			node = SB.instance(ROCK)
			node.transform = Transform3D(turn.scaled(Vector3(rng.randf_range(3.5, 5.5), 4.0, rng.randf_range(3.5, 5.5))), Vector3(p.x, 0, p.y))
			SB.add(root, node, "Rock_%d" % rocks)
		else:
			trees += 1
			node = SB.instance(TREES[rng.randi() % TREES.size()])
			var w := rng.randf_range(4.2, 6.0)
			node.transform = Transform3D(turn.scaled(Vector3(w, rng.randf_range(12.0, 21.0), w)), Vector3(p.x, 0, p.y))
			SB.add(root, node, "Tree_%d" % trees)
	var refs: Array = opened.refs
	for path: Variant in TREES:
		if not refs.has(path):
			refs.append(path)
	print("trunks %d, ring trees %d, rocks %d" % [trunks.size(), trees, rocks])
	var result := SB.save_scene(root, PATH, {"overwrite": true, "expected_refs": refs})
	quit(0 if result.ok else 1)


## Bridson's Poisson disk sampling in `rect`: no two points closer than `gap`, `accept(point)` limits the shape.
## A new seed is darted in whenever the active list runs dry, so regions cut apart by `accept` fill too.
static func poisson(rect: Rect2, gap: float, rng: RandomNumberGenerator, accept: Callable, tries := 30) -> Array[Vector2]:
	var cell := gap / sqrt(2.0)
	var cols := int(ceil(rect.size.x / cell))
	var rows := int(ceil(rect.size.y / cell))
	var grid: Array[int] = []
	grid.resize(cols * rows)
	grid.fill(-1)
	var points: Array[Vector2] = []
	var active: Array[int] = []
	var fits := func(p: Vector2) -> bool:
		if not rect.has_point(p) or not accept.call(p):
			return false
		var c := Vector2i((p - rect.position) / cell)
		for y: int in range(maxi(c.y - 2, 0), mini(c.y + 3, rows)):
			for x: int in range(maxi(c.x - 2, 0), mini(c.x + 3, cols)):
				var other := grid[y * cols + x]
				if other >= 0 and points[other].distance_to(p) < gap:
					return false
		return true
	var place := func(p: Vector2) -> void:
		var c := Vector2i((p - rect.position) / cell)
		grid[c.y * cols + c.x] = points.size()
		active.append(points.size())
		points.append(p)
	var darts := 0
	while darts < 400:
		if active.is_empty():
			var p := rect.position + Vector2(rng.randf(), rng.randf()) * rect.size
			darts += 1
			if fits.call(p):
				place.call(p)
			continue
		var slot := rng.randi_range(0, active.size() - 1)
		var from := points[active[slot]]
		var found := false
		for t: Variant in tries:
			var p := from + Vector2.from_angle(rng.randf() * TAU) * gap * sqrt(rng.randf_range(1.0, 4.0))
			if fits.call(p):
				place.call(p)
				found = true
				break
		if not found:
			active[slot] = active.back()
			active.pop_back()
	return points


static func to_local(px: Vector2) -> Vector2:
	return (px - CENTER) / PX_PER_LOCAL


## Keeps playable trunks off where titans stand, where Levi starts and the rays of each lane's opening pair.
static func _clear_of_play(p: Vector2) -> bool:
	var spawn := to_local(Vector2(540, 1760))
	var spots := [[spawn, 14.0], [to_local(Vector2(540, 60)), 10.0], [to_local(Vector2(540, 500)), 11.0],
		[to_local(Vector2(650, 950)), 7.0]]
	for lane: Array in Chapters.FOREST:
		for at: Vector2 in lane:
			spots.append([to_local(at), 7.0])
		if Geometry2D.get_closest_point_to_segment(p, spawn, to_local(lane[1])).distance_to(p) < 5.0:
			return false
	# Stage 1's relay turn: from the second kill to the offset third target.
	if Geometry2D.get_closest_point_to_segment(p, to_local(Vector2(540, 1300)), to_local(Vector2(650, 950))).distance_to(p) < 5.0:
		return false
	for s: Array in spots:
		if p.distance_to(s[0]) < s[1]:
			return false
	return true


static func _in_ring(p: Vector2) -> bool:
	var out := maxf(absf(p.x) - HALF.x, absf(p.y) - HALF.y)
	return out >= RING_IN and out <= RING_OUT
