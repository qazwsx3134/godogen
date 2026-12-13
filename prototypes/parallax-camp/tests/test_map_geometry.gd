extends SceneTree
## Focused geometry regression for the expanded villages and five hunt fields.
## godot --headless --script res://tests/test_map_geometry.gd

const PlatformGraphScript := preload("res://scripts/field/platform_graph.gd")
const Sim := preload("res://scripts/idle_sim.gd")
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var field_ids := ["trail", "ridge", "mushwood", "ruins", "starfall"]
	var signatures := {}
	for map_id in ["town", "summit"] + field_ids:
		var packed := load("res://scenes/maps/%s.tscn" % map_id) as PackedScene
		_expect(packed != null, "%s scene loads" % map_id)
		if packed == null:
			continue
		var map := packed.instantiate() as Node2D
		var width := float(map.get_meta("width", 0.0))
		_expect(width >= 2500.0, "%s is substantially wider (%s)" % [map_id, width])
		var ground_shape: RectangleShape2D = map.get_node("Ground/CollisionShape2D").shape
		_expect(is_equal_approx(ground_shape.size.x, width), "%s ground collision spans its width" % map_id)
		_expect(is_equal_approx(map.get_node("Ground/Surface").region_rect.size.x, width), "%s ground art spans its width" % map_id)
		var stone: Node2D = map.get_node("Npcs/Waystone")
		_expect(stone.position.x > 0.0 and stone.position.x < width, "%s waystone remains inside the map" % map_id)

		if map_id in ["town", "summit"]:
			var start: Vector2 = map.get_node("Start").position
			var shop: Node2D = map.get_node("Npcs/Shop")
			var instructor: Node2D = map.get_node("Npcs/Instructor")
			var shop_resident: Node2D = shop.get_node("Resident")
			var instructor_resident: Node2D = instructor.get_node("Resident")
			var shop_distance := start.distance_to(shop.position)
			var instructor_distance := start.distance_to(instructor.position)
			_expect(shop_distance >= 75.0, "%s merchant leaves room beside the player" % map_id)
			_expect(shop_distance <= 178.0 and instructor_distance <= 178.0,
				"%s start is within 178px of both interactable residents" % map_id)
			_expect(start.distance_to(shop.position + shop_resident.position) <= 178.0
				and start.distance_to(instructor.position + instructor_resident.position) <= 178.0,
				"%s resident sprite offsets remain visible at entry" % map_id)
			_expect(map.get_node("Npcs").get_child_count() >= 4, "%s keeps its residents and waystone" % map_id)
			_expect(map.has_node("TownFire") and map.has_node("Scenery"), "%s keeps its props and added landmarks" % map_id)
			var village_graph = PlatformGraphScript.bake_from_map(map)
			_expect(village_graph.nodes.size() == 3, "%s has its own two-tier exploration route" % map_id)
			for node_index in range(1, village_graph.nodes.size()):
				var node: Dictionary = village_graph.nodes[node_index]
				var goal := Vector2((node.x_min + node.x_max) * 0.5, node.y)
				_expect(not village_graph.find_path(start, goal).is_empty(), "%s village ledge is reachable" % map_id)
				if node_index + 1 < village_graph.nodes.size():
					var next: Dictionary = village_graph.nodes[node_index + 1]
					var gap := maxf(0.0, maxf(float(node.x_min) - float(next.x_max), float(next.x_min) - float(node.x_max)))
					_expect(absf(float(node.y) - float(next.y)) <= 68.0 and gap <= 64.0,
						"%s village tiers have jump-sized height and gaps" % map_id)
		else:
			var markers: Array = map.get_node("Spawns").get_children()
			var mob_total := 0
			for count in Sim.MAPS[map_id].mobs.values():
				mob_total += int(count)
			_expect(markers.size() == 2 * mob_total, "%s has two groups (%d markers / %d mobs)" % [map_id, markers.size(), mob_total])
			var lamp_x := -1.0
			for prop in map.get_node("Scenery").get_children():
				if "Lamp" in prop.name:
					lamp_x = maxf(lamp_x, prop.position.x)
			_expect(lamp_x > 0, "%s has a trail light" % map_id)
			var early_ground := 0
			var early_near_start := 0
			for marker_index in mini(4, markers.size()):
				var early_pos: Vector2 = markers[marker_index].position
				if early_pos.x <= 500.0:
					early_near_start += 1
				if absf(early_pos.y - 214.0) <= 2.0:
					early_ground += 1
			_expect(early_near_start == mini(4, markers.size()), "%s clusters its first four monsters near the start" % map_id)
			_expect(early_ground >= 2, "%s keeps at least two early monsters on ground" % map_id)
			var graph = PlatformGraphScript.bake_from_map(map)
			_expect(graph.nodes.size() >= 8, "%s has a custom multi-shelf route" % map_id)
			for node_index in range(1, graph.nodes.size()):
				var node: Dictionary = graph.nodes[node_index]
				var goal := Vector2((node.x_min + node.x_max) * 0.5, node.y)
				var path: Array = graph.find_path(Vector2(80, 214), goal)
				_expect(not path.is_empty(), "%s shelf %d is reachable from ground" % [map_id, node_index])
				_expect(214.0 - float(node.y) > 96.0 or 214.0 - float(node.y) <= 68.0,
					"%s shelves use a reachable ground tier or a stepped route" % map_id)
				if node_index + 1 < graph.nodes.size():
					var next: Dictionary = graph.nodes[node_index + 1]
					var horizontal_gap := maxf(0.0, maxf(float(node.x_min) - float(next.x_max), float(next.x_min) - float(node.x_max)))
					_expect(absf(float(node.y) - float(next.y)) <= 68.0,
						"%s adjacent shelves change height by at most 68px" % map_id)
					_expect(horizontal_gap <= 64.0,
						"%s adjacent shelves leave a jump-sized horizontal gap" % map_id)
			for marker in markers:
				var pos: Vector2 = marker.position
				_expect(pos.x >= map.get_node("Start").position.x + 100, "%s entry runway" % map_id)
				if pos.y == 214.0:
					_expect(absf(pos.x - lamp_x) >= 180, "%s ground rest near lamp" % map_id)
				_expect(graph.platform_at(pos, 16.0) >= 0, "%s spawn %s rests on a platform" % [map_id, str(pos)])
			var signature := "%s:%s" % [str(width), str(graph.nodes)]
			_expect(not signatures.has(signature), "%s route differs from earlier maps" % map_id)
			signatures[signature] = map_id
			var highest := 214.0
			for node_index in range(1, graph.nodes.size()):
				highest = minf(highest, float(graph.nodes[node_index].y))
			_expect(214.0 - highest > 96.0, "%s has a distinct elevated route tier" % map_id)
		map.free()
	if _failures > 0:
		push_error("MAP GEOMETRY FAILED: %d checks" % _failures)
		quit(1)
		return
	print("MAP GEOMETRY PASSED")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
