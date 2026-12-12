extends "res://addons/proto_kit/test_kit.gd"

const Sim = preload("res://scripts/idle_sim.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var field := preload("res://scenes/hunt_field.tscn").instantiate()
	field.fixed_now = 2000000000.0
	field.save_path = "user://test_villages.json"
	field.get_node("%Sfx").set("voices", 0)
	root.add_child(field)
	for id in ["town", "summit", "trail", "ridge", "mushwood", "ruins"]:
		field._go(id)
		await _frames(3)
		var map := field.get_node("%MapSlot").get_child(0)
		if ResourceLoader.exists("res://art/placeholder_har/land_1180b.webp"):
			_expect(map.has_node("Landscape/Hills/Art"), id + " loads local scenery")
		if id in ["town", "summit"]:
			_expect(field.in_town() and field.get_node("%Mobs").get_child_count() == 0, id + " safe")
			_expect(Sim.kill_rate(field.save, id).rate == 0.0, id + " idle")
			for pair in field._npc_tags:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = true
				pair[0].gui_input.emit(event)
				var target: String = {"Shop": "%ShopOverlay", "Instructor": "%JobOverlay", "Waystone": "%MapOverlay"}[pair[1].name]
				var panel := field.get_node(target)
				_expect(panel.visible, id + target)
				field._close(panel)
				await _frames(20)
		else:
			_expect(field.get_node("%Mobs").get_child_count() > 0, id + " spawns")
	await _frames(90)
	field.queue_free()
	await _frames(2)
	_finish("VILLAGES")
