extends SceneTree
## Fits the Wall Maria bumpers (scenes/maria.tscn) to the buildings. Applied 2026-12-14; re-run after moving a house.
##   - Every House*/Inn* anchor gets `size_px`: a rectangle over the model's whole footprint (main.gd builds it), so
##     Levi bounces off a building even where its ground floor is open and never flies through a corner.
##   - The outer rows reach the arena wall and close the alleys between their houses: no slot behind a house and
##     no dead-end alley for Levi to pinball in. The bounce line runs along the house fronts.
##   - The avenue trees move so that every gap to a house is at least MIN_GAP_PX.
## It rewrites the anchors' position, size_px and radius_px; everything else stays.
##   godot --headless --path . --script res://tools/maria_collision.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const PATH := "res://scenes/maria.tscn"
const PX_PER_M := 8.0
const HALF_M := Vector2(67.5, 120.0)  # arena half size, metres
const MIN_GAP_PX := 80.0  # narrowest open gap between solids (4 Levi widths); anything narrower is closed


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var opened := SB.open_scene(PATH)
	var root: Node3D = opened.root
	var px := root.scale.x * PX_PER_M  # scene units -> px
	var half := HALF_M / root.scale.x  # arena half size in scene units
	var anchors := {}  # Vector2i(x, z) -> Marker3D
	for node in root.get_children():
		if node is Marker3D and node.get_meta(&"building_obstacle", false):
			anchors[Vector2i(roundi(node.position.x), roundi(node.position.z))] = node
	var boxes := {}  # anchor -> Rect2 footprint in scene units (x, z)
	for node in root.get_children():
		if not (node.name.begins_with("House") or node.name.begins_with("Inn")):
			continue
		var anchor: Marker3D = anchors.get(Vector2i(roundi(node.position.x), roundi(node.position.z)))
		if anchor == null:
			push_error("no anchor under " + node.name)
			quit(1)
			return
		boxes[anchor] = _footprint(node)
	var inner_face := INF  # avenue side of the inner rows
	for anchor: Marker3D in boxes:
		var r: Rect2 = boxes[anchor]
		if absf(r.get_center().x) < half.x * 0.6:
			inner_face = minf(inner_face, minf(absf(r.position.x), absf(r.end.x)))
	for side in [-1.0, 1.0]:
		var row: Array = boxes.keys().filter(func(a: Marker3D) -> bool:
			return signf(a.position.x) == side and absf(boxes[a].get_center().x) >= half.x * 0.6)
		row.sort_custom(func(a: Marker3D, b: Marker3D) -> bool: return a.position.z < b.position.z)
		for i in row.size():
			var r: Rect2 = boxes[row[i]]
			var z0: float = -half.y - 1.0 if i == 0 else (row[i - 1].position.z + row[i].position.z) * 0.5
			var z1: float = half.y + 1.0 if i == row.size() - 1 else (row[i].position.z + row[i + 1].position.z) * 0.5
			var front: float = r.end.x if side < 0.0 else r.position.x
			var x0: float = -half.x - 1.0 if side < 0.0 else front
			var x1: float = front if side < 0.0 else half.x + 1.0
			boxes[row[i]] = Rect2(x0, z0, x1 - x0, z1 - z0)
	for anchor: Marker3D in boxes:
		var r: Rect2 = boxes[anchor]
		anchor.position = Vector3(snappedf(r.get_center().x, 0.01), 0.0, snappedf(r.get_center().y, 0.01))
		anchor.set_meta(&"size_px", (r.size * px).snappedf(0.1))
		anchor.remove_meta(&"radius_px")
	for node in root.get_children():
		if node is Marker3D and node.get_meta(&"tree_obstacle", false):
			var tree_r: float = node.get_meta(&"radius_px", 10.0) / px
			var x := inner_face - MIN_GAP_PX / px - tree_r
			node.position.x = snappedf(signf(node.position.x) * x, 0.01)
	print("inner face %.2f, avenue trees at ±%.2f (scene units)" % [inner_face, inner_face - MIN_GAP_PX / px - 10.0 / px])
	var result := SB.save_scene(root, PATH, {"overwrite": true, "expected_refs": opened.refs})
	quit(0 if result.ok else 1)


## XZ bounds of every mesh under `node`, in the scene root's units.
static func _footprint(node: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var xform := Transform3D.IDENTITY
		var at: Node = mesh
		while at != null and at != node.get_parent():
			xform = (at as Node3D).transform * xform
			at = at.get_parent()
		var aabb: AABB = xform * mesh.get_aabb()
		var r := Rect2(aabb.position.x, aabb.position.z, aabb.size.x, aabb.size.z)
		box = r if first else box.merge(r)
		first = false
	return box
