extends SceneTree

const Quarry = preload("res://quarry.gd")
const RockVolume = preload("res://rock_volume.gd")
const Debris = preload("res://excavation_debris.gd")
var q: Quarry
var failures := 0
var rubble_batches := 0
var drops_per_hit: Array[int] = []


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func wait_physics() -> void:
	await physics_frame
	await physics_frame


func hit_wall(offset := Vector3.ZERO) -> Dictionary:
	var walk_up := q.mining_waypoint.position
	var from := Vector3(walk_up.x - 4.0, 0.52, walk_up.z) + offset
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.RIGHT * 30.0, 4)
	return q.get_world_3d().direct_space_state.intersect_ray(ray)


func check_repeated_opening() -> void:
	var from := Vector3(15.1, 1.35, 3.27)
	var space := q.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.RIGHT * 16.0, 4)
	var hit := space.intersect_ray(ray)
	var rock := hit.get("collider") as RockVolume
	expect(rock != null, "入口高處可打到岩山")
	if rock == null:
		return
	var previous_x: float = hit.position.x
	for cut in 3:
		var samples: Array[Dictionary] = []
		for y in range(-3, 4):
			for z in range(-3, 4):
				var start := from + Vector3(0, y * 0.09, z * 0.09)
				var probe := PhysicsRayQueryParameters3D.create(start, start + Vector3.RIGHT * 16.0, 4)
				var sample := space.intersect_ray(probe)
				if sample.get("collider") == rock:
					samples.append({"query": probe, "point": sample.position,
						"cell": rock._hit_cell(rock.to_local(sample.position - sample.normal * 0.01))})
		expect(rock.chip(hit.position, hit.normal, 1), "鎬尖真正挖除一段岩材")
		await wait_physics()
		expect(not rock.surface.visible and rock.collider.shape == null, "挖口只使用岩格網格及其碰撞")
		var advanced := 0
		for sample in samples:
			if rock.solid.has(sample.cell):
				continue
			var after := space.intersect_ray(sample.query)
			expect(after.is_empty() or after.position.x > sample.point.x + 0.005,
				"已移除岩格表面不可殘留碰撞")
			advanced += 1
		expect(advanced > 10, "檢查到至少十條穿過已移除岩格的探針")
		hit = space.intersect_ray(ray)
		if hit.is_empty():
			break
		expect(hit.position.x > previous_x + 0.05, "連挖時中心射線每次都有進深")
		previous_x = hit.position.x


func check_independent_cracks() -> void:
	var first := hit_wall(Vector3.UP * 0.8)
	var rock := first.get("collider") as RockVolume
	if rock == null:
		expect(false, "能瞄準裂痕測試岩壁")
		return
	var second: Dictionary = {}
	for shift in [2.0, -2.0, 2.8, -2.8]:
		second = hit_wall(Vector3(0, 0.8, shift))
		if second.get("collider") == rock:
			break
	expect(second.get("collider") == rock, "同塊岩壁有兩個相隔的落點")
	if second.get("collider") != rock:
		return
	expect(not rock.strike(first.position, first.normal, 1, false), "甲首鎬留痕")
	expect(not rock.strike(second.position, second.normal, 1, false), "乙首鎬留痕")
	expect(rock.cracks.size() == 2 and rock.cracks[0].patch.visible and rock.cracks[1].patch.visible,
		"甲乙兩個裂痕同時可見")
	expect(rock.strike(first.position, first.normal, 1, false), "回到甲只需補第二鎬")
	await wait_physics()
	expect(rock.cracks.size() == 1 and rock.cracks[0].point == second.position,
		"甲破裂之後，乙的裂痕與進度保留")
	expect(rock.strike(second.position, second.normal, 1, false), "回到乙也只需補第二鎬")


func check_exhausted_shell() -> void:
	var rock := RockVolume.new()
	rock.position = Vector3(11, 0, 12.0)
	rock.cell_origin = Vector3(-0.34, 0, -0.34)
	rock.solid_cells = PackedVector3Array([Vector3.ZERO])
	var skin_view := MeshInstance3D.new()
	skin_view.name = "Surface"
	var shell_mesh := BoxMesh.new()
	shell_mesh.size = Vector3(2.8, 0.5, 2.8)
	skin_view.mesh = shell_mesh
	skin_view.position.y = 0.25
	rock.add_child(skin_view)
	var collider := CollisionShape3D.new()
	collider.name = "RockShape"
	collider.shape = shell_mesh.create_trimesh_shape()
	rock.add_child(collider)
	q.add_child(rock)
	expect(rock.chip(rock.to_global(Vector3(-0.34, 0.25, 0.0)), Vector3.LEFT, 1), "挖去岩塊最後一格岩材")
	await wait_physics()
	expect(rock.solid.is_empty() and not skin_view.visible and collider.shape == null,
		"岩材挖空時整層舊岩皮和碰撞一併清除")
	rock.queue_free()


func create_support_fixture() -> RockVolume:
	var body := RockVolume.new()
	body.position = Vector3(10, 0, 12)
	body.collision_layer = 4
	body.cell_size = 0.54
	body.cut_material = StandardMaterial3D.new()
	var surface := MeshInstance3D.new()
	surface.name = "Surface"
	body.add_child(surface)
	var shape := CollisionShape3D.new()
	shape.name = "RockShape"
	body.add_child(shape)
	var data := PackedVector3Array()
	for x in 3:
		for z in 5:
			for y in 8:
				data.append(Vector3(x,y,z))
	body.solid_cells = data
	q.add_child(body)
	body._refresh_surface()
	body.detached.connect(q.excavation.spawn_section)
	return body


func run() -> void:
	q = load("res://scenes/quarry.tscn").instantiate()
	root.add_child(q)
	q.excavation.ore_landed.disconnect(q._landslide) # This fixture checks geometry and drops.
	await wait_physics()
	await check_exhausted_shell()
	var hit := hit_wall()
	var mountain := hit.get("collider") as RockVolume
	expect(mountain != null, "岩山正常入口的射線能打中原始岩體")
	if mountain:
		var previous := mountain.solid.size()
		var collider_before := mountain.collider.shape
		var previous_point: Vector3 = hit.position
		mountain.chipped.connect(func(_point: Vector3, _normal: Vector3, count: int): drops_per_hit.append(count))
		var sample_offsets: Array[Vector3] = [Vector3.UP * 0.12, Vector3.DOWN * 0.12,
			Vector3.BACK * 0.12, Vector3.FORWARD * 0.12]
		var original_depths: Array[float] = []
		for offset in sample_offsets:
			var sample := hit_wall(offset)
			original_depths.append(sample.get("position", Vector3.INF).x)
		for index in 2:
			var shot := hit_wall()
			var target := shot.get("collider") as RockVolume
			if target:
				target.chip(shot.position, shot.normal, 1)
				await wait_physics()
		var drilled := hit_wall()
		expect(mountain.solid.size() < previous and mountain.collider.shape != collider_before and not mountain.chunk_shapes.is_empty(), "除掉山體材料並改用分塊碰撞")
		expect(drilled.is_empty() or drilled.position.x > previous_point.x + 0.15, "同一條射線真的進到凹洞更深處")
		for index in sample_offsets.size():
			var sample := hit_wall(sample_offsets[index])
			expect(sample.is_empty() or sample.position.x > original_depths[index] + 0.12,
				"挖口鄰近射線不會卡在原來的薄面")
		expect(not mountain.surface.visible and mountain.collider.shape == null, "切削後只保留實體岩格表面與碰撞")
		expect(drops_per_hit == [1, 1], "普通敲擊只掉一顆原石")

	q.excavation.collapse_ore_chance = 1.0
	var test_rock := create_support_fixture()
	await wait_physics()
	var stability_sample := Vector3i(1, 7, 2)
	expect(test_rock.solid.has(stability_sample), "基座完整時保留上方岩層")
	test_rock.chip(test_rock.to_global(Vector3(0.015, 1.7, 0.25)), Vector3.LEFT, 1)
	expect(test_rock.solid.has(stability_sample), "先挖外側小凹口時，上層仍有足夠支撐")
	q.excavation.ore_landed.connect(func(_point: Vector3, count: int):
		expect(count <= 2, "單塊坍落最多掉兩顆原石")
		if count > 0:
			rubble_batches += 1
	)
	# Remove the lower layer progressively across the face of the supported volume.
	for z in [0.32, 0.82, 1.35, 1.88, 2.34]:
		for x in [0.03, 0.55, 1.12, 1.44]:
			test_rock.chip(test_rock.to_global(Vector3(x, 0.18, z)), Vector3.LEFT, 1)
			if not q.excavation.unstable.is_empty() and not test_rock.solid.has(stability_sample):
				break
		if not q.excavation.unstable.is_empty() and not test_rock.solid.has(stability_sample):
			break
	expect(not test_rock.solid.has(stability_sample), "底層去除足夠後上方失去支撐")
	expect(not q.excavation.unstable.is_empty() and q.excavation.falling.is_empty(), "失去支撐後先出現鬆動")
	await create_timer(0.20).timeout
	expect(q.excavation.falling.is_empty(), "預警期間岩塊還沒進入物理掉落")
	await create_timer(0.33).timeout
	expect(not q.excavation.falling.is_empty(), "鬆動後岩塊才成為獨立剛體")
	if not q.excavation.falling.is_empty():
		var body := q.excavation.falling.back() as Debris
		var from := body.global_position.y
		await create_timer(0.18).timeout
		expect(not is_instance_valid(body) or body.global_position.y < from, "岩塊真的受重力往下落")
	await create_timer(2.2).timeout
	expect(rubble_batches > 0, "落地碎裂後產生可拾取的碎岩")
	expect(q.excavation.loose.any(func(piece: Debris): return piece.usable()), "碎岩接觸地面並進入可拾取狀態")
	q.queue_free()
	await wait_physics()
	q = load("res://scenes/quarry.tscn").instantiate()
	root.add_child(q)
	q.excavation.ore_landed.disconnect(q._landslide) # This fixture checks geometry and drops.
	await wait_physics()
	await check_independent_cracks()
	q.queue_free()
	await wait_physics()
	q = load("res://scenes/quarry.tscn").instantiate()
	root.add_child(q)
	q.excavation.ore_landed.disconnect(q._landslide)
	await wait_physics()
	await check_repeated_opening()
	await create_timer(0.70).timeout
	q.queue_free()
	await wait_physics()
	print("excavation_loop ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
