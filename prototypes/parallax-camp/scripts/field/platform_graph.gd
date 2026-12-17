class_name PlatformGraph
extends RefCounted
## Auto-baked 1D platform topology graph extracted from Godot map CollisionShape2D nodes.
## Replaces manual WZ Foothold authoring: designers drag StaticBody2D platforms in the editor,
## and this graph builds directed jump/drop/walk-off edges for multi-layer Auto-Hunt AI & Pets.

const EDGE_MARGIN := 14.0
const SAME_LEVEL_TOL := 8.0

## Each node: {id: int, x_min: float, x_max: float, y: float, one_way: bool}
var nodes: Array[Dictionary] = []
## Adjacency list: edges[from_id] = Array[Dictionary]
## Edge: {type: String, from_id: int, to_id: int, takeoff_x: float, land_x: float, cost: float}
var edges: Dictionary = {}
# One graph belongs to one hunter. Keep its takeoff decision through the apex.
var _landing := -1


static func bake_from_map(map_root: Node, max_jump_height := 68.0, max_jump_dx := 86.0):
	var g = new()
	if map_root == null:
		return g
	var ground := map_root.get_node_or_null("Ground")
	if ground:
		g._extract_body(ground, false)
	var plats := map_root.get_node_or_null("Platforms")
	if plats:
		for child in plats.get_children():
			g._extract_body(child, true)
	g.build_edges(max_jump_height, max_jump_dx)
	return g


static func from_rects(rects: Array[Rect2], ground_y := INF, max_jump_height := 68.0, max_jump_dx := 86.0):
	var g = new()
	for r in rects:
		var is_one_way := absf(r.position.y - ground_y) > 2.0
		g.add_platform(r.position.x, r.end.x, r.position.y, is_one_way)
	g.build_edges(max_jump_height, max_jump_dx)
	return g


func add_platform(x_min: float, x_max: float, y: float, one_way: bool) -> int:
	var id := nodes.size()
	nodes.append({
		"id": id,
		"x_min": minf(x_min, x_max),
		"x_max": maxf(x_min, x_max),
		"y": y,
		"one_way": one_way,
	})
	edges[id] = []
	return id


func _extract_body(body: Node, default_one_way: bool) -> void:
	for child in body.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			var rect_shape: RectangleShape2D = child.shape
			var half: Vector2 = rect_shape.size * 0.5
			var pos: Vector2 = _local_to_map(child)
			var one_way: bool = child.one_way_collision if default_one_way else false
			add_platform(pos.x - half.x, pos.x + half.x, pos.y - half.y, one_way)


func _local_to_map(node: Node2D) -> Vector2:
	var p := Vector2.ZERO
	var cur: Node = node
	while cur is Node2D and cur.name != "Map":
		p += (cur as Node2D).position
		cur = cur.get_parent()
	return p


func build_edges(max_jump_height := 68.0, max_jump_dx := 86.0) -> void:
	for i in nodes.size():
		edges[i] = []
	for i in nodes.size():
		var a: Dictionary = nodes[i]
		for j in nodes.size():
			if i == j:
				continue
			var b: Dictionary = nodes[j]
			var dy: float = a.y - b.y # > 0 means b is higher than a
			if (dy > 4.0 or (is_zero_approx(dy) and _horizontal_gap(a, b) > 0.0)) and dy <= max_jump_height:
				var gap := _horizontal_gap(a, b)
				if gap <= max_jump_dx:
					var overlap_lo := maxf(a.x_min, b.x_min + EDGE_MARGIN)
					var overlap_hi := minf(a.x_max, b.x_max - EDGE_MARGIN)
					var takeoff_x: float
					var land_x: float
					if overlap_lo <= overlap_hi:
						takeoff_x = (overlap_lo + overlap_hi) * 0.5
						land_x = takeoff_x
					elif b.x_min >= a.x_max:
						takeoff_x = maxf(a.x_min, a.x_max - EDGE_MARGIN)
						land_x = minf(b.x_max, b.x_min + EDGE_MARGIN)
					else:
						takeoff_x = minf(a.x_max, a.x_min + EDGE_MARGIN)
						land_x = maxf(b.x_min, b.x_max - EDGE_MARGIN)
					edges[i].append({
						"type": "jump_up",
						"from_id": i,
						"to_id": j,
						"takeoff_x": takeoff_x,
						"land_x": land_x,
						"target_y": b.y,
						"cost": 40.0 + dy + gap,
					})
			elif dy < -4.0:
				# b is lower than a: drop_down if overlapping & a is one_way, else walk_off
				var o_lo := maxf(a.x_min, b.x_min)
				var o_hi := minf(a.x_max, b.x_max)
				if a.one_way and o_lo + 8.0 < o_hi:
					var drop_x := (o_lo + o_hi) * 0.5
					edges[i].append({
						"type": "drop_down",
						"from_id": i,
						"to_id": j,
						"takeoff_x": drop_x,
						"land_x": drop_x,
						"target_y": b.y,
						"cost": 20.0 + absf(dy) * 0.5,
					})
				elif _horizontal_gap(a, b) <= max_jump_dx:
					var walk_x: float = a.x_max + 4.0 if b.x_min >= a.x_max - 4.0 else a.x_min - 4.0
					var land_x: float = clampf(walk_x, b.x_min + EDGE_MARGIN, b.x_max - EDGE_MARGIN)
					edges[i].append({
						"type": "walk_off",
						"from_id": i,
						"to_id": j,
						"takeoff_x": walk_x,
						"land_x": land_x,
						"target_y": b.y,
						"cost": 25.0 + absf(dy) * 0.5 + _horizontal_gap(a, b),
					})


func platform_at(at: Vector2, y_tol := SAME_LEVEL_TOL) -> int:
	var best := -1
	var best_dy := INF
	for n in nodes:
		if at.x >= n.x_min - 2.0 and at.x <= n.x_max + 2.0:
			var dy := absf(at.y - n.y)
			if dy <= y_tol and dy < best_dy:
				best_dy = dy
				best = n.id
	return best


func nearest_platform(at: Vector2) -> int:
	var best := -1
	var best_d := INF
	for n in nodes:
		var cx := clampf(at.x, n.x_min, n.x_max)
		var d := Vector2(at.x - cx, (at.y - n.y) * 2.0).length_squared()
		if d < best_d:
			best_d = d
			best = n.id
	return best


## Dijkstra shortest path on the 1D platform graph. Returns ordered edges to traverse.
func find_path(from_pos: Vector2, to_pos: Vector2) -> Array[Dictionary]:
	if nodes.is_empty():
		return []
	var start_id := platform_at(from_pos)
	if start_id < 0:
		start_id = nearest_platform(from_pos)
	var goal_id := platform_at(to_pos)
	if goal_id < 0:
		goal_id = nearest_platform(to_pos)
	if start_id < 0 or goal_id < 0 or start_id == goal_id:
		return []

	var dist := {}
	var prev_edge := {}
	var visited := {}
	for n in nodes:
		dist[n.id] = INF
	dist[start_id] = 0.0

	while true:
		var u := -1
		var u_dist := INF
		for n in nodes:
			if not visited.has(n.id) and dist[n.id] < u_dist:
				u_dist = dist[n.id]
				u = n.id
		if u < 0 or u == goal_id:
			break
		visited[u] = true
		for e in edges.get(u, []):
			var v: int = e.to_id
			if visited.has(v):
				continue
			var move_cost: float = absf(e.takeoff_x - (from_pos.x if u == start_id else prev_edge[u].land_x))
			var nd: float = u_dist + e.cost + move_cost * 0.25
			if nd < dist[v]:
				dist[v] = nd
				prev_edge[v] = e

	if not prev_edge.has(goal_id):
		return []
	var path: Array[Dictionary] = []
	var cur := goal_id
	while cur != start_id and prev_edge.has(cur):
		var e: Dictionary = prev_edge[cur]
		path.push_front(e)
		cur = e.from_id
	return path


## Computes steering output {drive, want_jump, want_drop} for a CharacterBody2D moving toward target_pos.
func compute_steer(pos: Vector2, vel: Vector2, on_floor: bool, can_air_jump: bool, target_pos: Vector2) -> Dictionary:
	var dx := target_pos.x - pos.x
	var dy := target_pos.y - pos.y
	if on_floor:
		_landing = -1
	elif _landing >= 0:
		var shelf := nodes[_landing]
		var aim := clampf(target_pos.x, shelf.x_min + EDGE_MARGIN, shelf.x_max - EDGE_MARGIN)
		var second_jump := can_air_jump and vel.y > -40.0 and (pos.y > float(shelf.y) - 3.0 or absf(aim - pos.x) > 40.0)
		return {"drive": signf(aim - pos.x) if absf(aim - pos.x) > 4 else 0.0, "want_jump": second_jump, "want_drop": false}
	if absf(dy) < SAME_LEVEL_TOL and platform_at(pos) == platform_at(target_pos):
		return {"drive": signf(dx) if absf(dx) > 4.0 else 0.0, "want_jump": false, "want_drop": false}

	var path := find_path(pos, target_pos)
	if path.is_empty():
		return {"drive": signf(dx) if absf(dx) > 4.0 else 0.0, "want_jump": false, "want_drop": false}

	var step: Dictionary = path[0]
	var to_plat: Dictionary = nodes[step.to_id]
	var from_plat: Dictionary = nodes[step.from_id]

	if step.type == "jump_up":
		# Choose closest valid takeoff X under or near the target platform for natural movement.
		var lo: float = maxf(from_plat.x_min, to_plat.x_min + EDGE_MARGIN)
		var hi: float = minf(from_plat.x_max, to_plat.x_max - EDGE_MARGIN)
		var gx: float = clampf(pos.x, lo, hi) if lo <= hi else step.takeoff_x
		if on_floor:
			if absf(gx - pos.x) > 4.0:
				return {"drive": signf(gx - pos.x), "want_jump": false, "want_drop": false}
			_landing = step.to_id
			return {"drive": signf(step.land_x - pos.x) if absf(step.land_x - pos.x) > 6.0 else 0.0, "want_jump": true, "want_drop": false}
		var air_dx: float = clampf(target_pos.x, to_plat.x_min + EDGE_MARGIN, to_plat.x_max - EDGE_MARGIN) - pos.x
		var want_air: bool = vel.y > -40.0 and can_air_jump and pos.y > float(to_plat.y) - 2.0
		return {"drive": signf(air_dx) if absf(air_dx) > 6.0 else 0.0, "want_jump": want_air, "want_drop": false}

	if step.type == "drop_down":
		var o_lo: float = maxf(from_plat.x_min, to_plat.x_min) + 6.0
		var o_hi: float = minf(from_plat.x_max, to_plat.x_max) - 6.0
		if on_floor and pos.x >= o_lo and pos.x <= o_hi:
			return {"drive": 0.0, "want_jump": false, "want_drop": true}
		var gx: float = clampf(target_pos.x, o_lo, o_hi)
		return {"drive": signf(gx - pos.x), "want_jump": false, "want_drop": false}

	# walk_off
	return {"drive": signf(step.land_x - pos.x), "want_jump": false, "want_drop": false}


static func _horizontal_gap(a: Dictionary, b: Dictionary) -> float:
	if a.x_max < b.x_min:
		return b.x_min - a.x_max
	if b.x_max < a.x_min:
		return a.x_min - b.x_max
	return 0.0
