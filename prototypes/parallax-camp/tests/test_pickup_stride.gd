extends "res://addons/proto_kit/test_kit.gd"

const Sim := preload("res://scripts/idle_sim.gd")


func _initialize() -> void:
	_run.call_deferred()


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var field := preload("res://scenes/hunt_field.tscn").instantiate()
	field.save_path = "user://test_pickup_stride.json"
	field.fixed_now = 2000000000.0
	field.get_node("%Sfx").voices = 0
	root.add_child(field)
	field.set_physics_process(false)
	field.save = Sim.new_save(1234, field.fixed_now)
	field._go("trail")
	field.get_node("%Mobs").process_mode = Node.PROCESS_MODE_DISABLED
	var player := field.get_node("%Player") as CharacterBody2D
	player.auto_drive = true
	player.respawn_at(Vector2(140, 214))
	var drops := field.get_node("%Drops")
	var left: int = field.save.meso
	var slots: int = field.save.bag_slots
	field.save.sell_overflow = false
	field.save.bag_slots = Sim.slots_used(field.save)
	var loot := {"kills": 1, "xp": 1, "job_xp": 0, "meso": 37,
		"items": {"green_shell": 1}, "gear": [], "species": {"green_snail": 1}}
	field._award_kill(Vector2(340, 214), loot)
	await _ticks(75)
	_expect(field.save.kills == 1 and field.save.xp == 1, "kills and experience are immediate")
	_expect(drops.get_child_count() == 2 and field.save.meso == left and not field.save.bag.has("green_shell"), "distant loot stays on ground")
	player.respawn_at(Vector2(340, 214))
	var catches: Array[int] = []
	drops.get_child(0).collected.connect(func(): catches.append(1))
	await _ticks(5)
	_expect(catches.is_empty(), "pickup waits for the icon to arrive")
	await _ticks(27)
	_expect(catches.size() == 1, "one arrival per coin")
	field._rig.reduced_motion = true
	field._rig.on_landed(480)
	field._rig.play_zoom_punch()
	_expect(field._rig._zoom_punch == 0 and field._rig._punch == Vector2.ZERO, "steady camera")
	_expect(field.save.meso == left + 37 and drops.get_child_count() == 1, "coins collected once and full bag leaves item")
	field.save.bag_slots = slots
	await _ticks(105)
	_expect(drops.get_child_count() == 0 and field.save.bag.get("green_shell", 0) == 1 and field.save.meso == left + 37, "retry grants just the missing item")
	field._award_kill(Vector2(700, 214), loot)
	field._go("town")
	_expect(drops.get_child_count() == 0 and field.save.meso == left + 37, "no cross-map pickup")
	var doll := field.get_node("%HeroDoll")
	var art := player.get_node("%Art") as AnimatedSprite2D
	if doll.available:
		var previous := ""
		var last_x := 0.0
		var contacts := 0
		var max_drift := 0.0
		var signs := {}
		for axis in [1.0, 0.0, -1.0, 1.0, 0.0]:
			player.drive = axis
			for i in 26:
				await physics_frame
				if art.animation != &"run":
					previous = ""
					continue
				doll.follow(art, player.stride_distance, null, -1, "sword", 0.0)
				var foot_x: float = player.position.x + doll.foot_offset * doll.scale.x
				var pose: String = doll.current_pose + str(art.flip_h)
				if pose == previous:
					max_drift = maxf(max_drift, absf(foot_x - last_x))
					contacts += 1
					signs[art.flip_h] = true
				previous = pose
				last_x = foot_x
		print("Foot samples ", contacts, " max drift ", max_drift)
		_expect(signs.size() == 2 and contacts > 20 and max_drift < 0.1, "both directions keep the planted shoe stable through acceleration, braking and reversal")
	field.queue_free()
	await _frames(3)
	_finish("PICKUP AND STRIDE")
