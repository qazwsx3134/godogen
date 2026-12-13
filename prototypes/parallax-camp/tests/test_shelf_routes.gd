extends SceneTree
## Traverse each uphill and level gap with the field controller at hunting speed.
const Graph = preload("res://scripts/field/platform_graph.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var field := preload("res://scenes/hunt_field.tscn").instantiate()
	var player: CharacterBody2D = field.get_node("%Player")
	player.get_parent().remove_child(player)
	field.free()
	root.add_child(player)
	player.auto_drive = true
	var failures := 0
	var checks := 0
	for id in ["trail", "ridge", "mushwood", "ruins", "starfall"]:
		var map := (load("res://scenes/maps/%s.tscn" % id) as PackedScene).instantiate()
		root.add_child(map)
		var graph = Graph.bake_from_map(map)
		for i in range(1, graph.nodes.size() - 1):
			for pair in [[i, i + 1], [i + 1, i]]:
				var a: Dictionary = graph.nodes[pair[0]]
				var b: Dictionary = graph.nodes[pair[1]]
				if a.y < b.y:
					continue
				var target := Vector2((b.x_min + b.x_max) * 0.5, b.y)
				player.drive = 0.0
				player.respawn_at(Vector2((a.x_min + a.x_max) * 0.5, a.y))
				await physics_frame
				await physics_frame
				checks += 1
				for tick in 210:
					if player.is_on_floor() and graph.platform_at(player.position) == b.id:
						break
					var cmd: Dictionary = graph.compute_steer(player.position, player.velocity,
						player.is_on_floor(), player.can_air_jump(), target)
					player.drive = cmd.drive
					if cmd.want_jump:
						player.request_jump()
					await physics_frame
				if not player.is_on_floor() or graph.platform_at(player.position) != b.id:
					push_error("%s shelf %s ended at %s" % [id, pair, player.position])
					failures += 1
		map.queue_free()
		await process_frame
	print("SHELF ROUTES: %d/%d" % [checks - failures, checks])
	quit(int(failures > 0))
