extends SceneTree

const Quarry = preload("res://quarry.gd")
const Rock = preload("res://rock_volume.gd")
var quarry: Quarry
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func seam_hit(marker: Label3D, direction: Vector3, shift := 0.0) -> Dictionary:
	var start := marker.global_position + Vector3(shift, -0.85, 0)
	return quarry.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(start, start + direction * 15, 4))


func run() -> void:
	quarry = preload("res://scenes/quarry.tscn").instantiate()
	root.add_child(quarry)
	await physics_frame
	await physics_frame
	check(quarry.player.footstep_sound.stream.resource_path.ends_with("walking_sound.ogg"), "腳步音檔")
	check(quarry.get_node("%MineSound").stream.resource_path.ends_with("axe-hit.ogg") and
		quarry.get_node("%MineralImpactSound").stream == quarry.get_node("%MineSound").stream, "岩面與礦片音檔")
	for path in ["%MineSound", "%RockBreakSound", "%OreFoundSound", "%CollapseSound", "%CrystalOreSound", "%MineralImpactSound"]:
		quarry.get_node(path).stream = null
	var north: Label3D = quarry.get_node("%NorthSeam")
	var south: Label3D = quarry.get_node("%SouthSeam")
	var hit := seam_hit(north, Vector3.FORWARD)
	var wall := hit.get("collider") as Rock
	if wall == null or wall.district != 1:
		push_error("鐵紋入口未對準可採岩壁")
		quit(1)
		return
	quarry._mine_impact(hit)
	check(wall.cracks.is_empty() and quarry.iron_cuts == 0, "交貨前封鎖鐵紋岩")
	quarry.bench.order_delivered = 3
	quarry._update_route()
	check(north.visible and not south.visible, "試單解鎖第二區")
	for blow in 3:
		quarry._mine_impact(hit)
		check(quarry.iron_cuts == int(blow == 2), "鐵紋岩需要三鎬")
	for i in 4:
		await physics_frame
		await physics_frame
		hit = seam_hit(north, Vector3.FORWARD, float(i) * 0.8)
		if hit.get("collider") is Rock:
			quarry._mine_impact(hit, true)
	quarry._update_route()
	check(south.visible and quarry._open_district() == 2, "五次有效破岩開放紫晶區")
	hit = seam_hit(south, Vector3.BACK)
	wall = hit.get("collider") as Rock
	check(wall != null and wall.district == 2, "紫晶入口對準第三區")
	if wall != null:
		var point: Vector3 = hit.position
		quarry.player.global_position = point + Vector3(0, -point.y, -1.2)
		quarry.player.eyes.look_at(point)
		var original := wall.solid.size()
		for blow in 4:
			quarry._mine_impact(hit)
			check((wall.solid.size() < original) == (blow == 3), "紫晶岩需要四鎬")
	await physics_frame
	await physics_frame
	await physics_frame
	var violet_crystals := quarry.exposed_minerals.values().filter(func(mineral):
		return mineral.get_parent().district == 2 and mineral.mineral == 3)
	check(not violet_crystals.is_empty(), "第三區可從挖口露出紫晶")
	if not violet_crystals.is_empty():
		var crystal: Node3D = violet_crystals.front()
		quarry._strike_mineral(crystal, crystal.global_position, 3)
		check(quarry.amethyst_recovered, "採下第三區紫晶完成目標")
	quarry.queue_free()
	await process_frame
	print("district_loop ", "FAIL" if failed else "PASS")
	quit(int(failed))
