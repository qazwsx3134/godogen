extends SceneTree
## L1 test for PlatformGraph auto-baking from real map .tscn scenes and 3-tier multi-platform pathfinding.

const PlatformGraphScript := preload("res://scripts/field/platform_graph.gd")
var _failures := 0


func _init() -> void:
	_test_bake_real_maps()
	_test_three_tier_pathfinding()
	if _failures > 0:
		push_error("PLATFORM GRAPH L1 FAILED: %d" % _failures)
		quit(1)
		return
	print("PLATFORM GRAPH L1 PASSED")
	quit(0)


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + msg)


func _test_bake_real_maps() -> void:
	for map_id: String in ["trail", "ridge", "mushwood", "ruins", "starfall"]:
		var scene: PackedScene = load("res://scenes/maps/%s.tscn" % map_id)
		var inst: Node2D = scene.instantiate()
		var g := PlatformGraphScript.bake_from_map(inst)
		_expect(g.nodes.size() >= 2, "%s should have ground + platforms, got %d" % [map_id, g.nodes.size()])
		var ground_node: Dictionary = g.nodes[0]
		_expect(not ground_node.one_way, "%s ground must not be one_way" % map_id)
		var plat_node: Dictionary = g.nodes[1]
		_expect(plat_node.one_way, "%s platform must be one_way" % map_id)
		var up_path: Array = g.find_path(Vector2(ground_node.x_min + 60.0, ground_node.y), Vector2((plat_node.x_min + plat_node.x_max) * 0.5, plat_node.y))
		_expect(up_path.size() == 1 and up_path[0].type == "jump_up", "%s expected jump_up edge, got %s" % [map_id, str(up_path)])
		var down_path: Array = g.find_path(Vector2((plat_node.x_min + plat_node.x_max) * 0.5, plat_node.y), Vector2((plat_node.x_min + plat_node.x_max) * 0.5, ground_node.y))
		_expect(down_path.size() == 1 and down_path[0].type == "drop_down", "%s expected drop_down edge, got %s" % [map_id, str(down_path)])
		inst.free()


func _test_three_tier_pathfinding() -> void:
	var rects: Array[Rect2] = [
		Rect2(0, 220, 1000, 100),   # id 0: ground
		Rect2(160, 150, 240, 8),    # id 1: tier 1
		Rect2(280, 80, 220, 8),     # id 2: tier 2
	]
	var g := PlatformGraphScript.from_rects(rects, 220.0, 96.0, 132.0)
	var up: Array = g.find_path(Vector2(60, 220), Vector2(400, 80))
	_expect(up.size() == 2, "Expected 2-hop climb ground->tier1->tier2, got %s" % str(up))
	_expect(up.size() == 2 and up[0].type == "jump_up" and up[0].to_id == 1, "First hop must be to tier 1")
	_expect(up.size() == 2 and up[1].type == "jump_up" and up[1].to_id == 2, "Second hop must be to tier 2")

	var s1: Dictionary = g.compute_steer(Vector2(60, 220), Vector2.ZERO, true, true, Vector2(400, 80))
	_expect(s1.drive > 0.0 and not s1.want_jump, "Should walk right toward tier 1 before jumping")
	var s2: Dictionary = g.compute_steer(Vector2(240, 220), Vector2.ZERO, true, true, Vector2(400, 80))
	_expect(s2.want_jump, "Should jump when positioned under tier 1")
	var s3: Dictionary = g.compute_steer(Vector2(350, 80), Vector2.ZERO, true, true, Vector2(350, 220))
	_expect(s3.want_drop, "Should drop down through one-way platform toward ground")
