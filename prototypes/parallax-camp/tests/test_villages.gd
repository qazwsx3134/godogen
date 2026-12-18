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
		var village: bool = id in ["town", "summit"]
		for id_button in ["PotionSlot", "BlueSlot", "AutoButton"]:
			_expect(field.get_node("%"+id_button).visible != village, id + " contextual " + id_button)
		var menu: Button = field.get_node("%MenuButton")
		var resting := menu.get_global_rect().get_center()
		var back := InputEventAction.new()
		back.action = "ui_cancel"
		back.pressed = true
		root.push_input(back,true)
		await _frames(2)
		_expect(menu.get_global_rect().get_center().is_equal_approx(resting), "menu stays under the finger")
		_expect(field.get_node("%BagButton").has_focus(), "keyboard menu starts on the bag")
		_expect(field.get_node("%MenuItems").visible and field.get_node("%BagButton").is_visible_in_tree(), "keyboard cancel opens the menu row")
		root.push_input(back,true)
		_expect(not field.get_node("%MenuItems").visible, "cancel collapses the menu")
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
				pair[0].grab_focus()
				if id == "summit":
					var accept := InputEventAction.new()
					accept.action = "ui_accept"
					accept.pressed = true
					root.push_input(accept,true)
				else:
					pair[0].gui_input.emit(event)
				if pair[1].name != "Waystone":
					var talk := field.get_node("%Conversation")
					_expect(talk.visible and talk.get_node("%Speaker").text == pair[0].text, "talk to resident")
					_expect(talk.get_node("%Service").has_focus() and not field.get_node("Hud/Ui/Safe").visible, "dialogue owns focus and hides background HUD")
					await _press(talk.get_node("%Service"))
				var target: String = {"Shop": "%ShopOverlay", "Instructor": "%JobOverlay", "Waystone": "%MapOverlay"}[pair[1].name]
				var panel := field.get_node(target)
				_expect(panel.visible, id + target)
				_expect(panel.is_ancestor_of(root.gui_get_focus_owner()), "focus inside top window")
				field._close(panel)
				_expect(pair[0].has_focus(), "return focus to resident")
				await _frames(20)
		else:
			_expect(field.get_node("%Mobs").get_child_count() > 0, id + " spawns")
	field._go("town")
	field.save.meso = 5000
	field.save.bag["potion"] = 0
	await _frames(5)
	root.gui_release_focus()
	await _pad(JOY_BUTTON_DPAD_UP)
	var resident := root.gui_get_focus_owner()
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	var goods := field.get_node("%ShopList")
	var index: int = field.SHOP_HEAD + field._shop_index("potion")
	_expect(goods.is_ancestor_of(root.gui_get_focus_owner()) and field.save.meso == 5000, "shop starts on an action without spending")
	for step in range(index + 1):
		if goods.get_child(index).get_node("%Action").has_focus():
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(goods.get_child(index).get_node("%Action").has_focus(), "D-pad reaches potion pack")
	await _pad(JOY_BUTTON_A)
	_expect(field.save.meso == 5000 - Sim.SHOP[field._shop_index("potion")][2] and field.save.bag.potion == Sim.SHOP[field._shop_index("potion")][1], "A buys exactly one pack")
	_expect(goods.get_child(index).get_node("%Action").has_focus(), "purchase keeps focus on product")
	await _pad(JOY_BUTTON_B)
	_expect(resident != null and resident.has_focus(), "B returns to resident")
	field._go("trail")
	var toggle := field.get_node("%AutoButton") as Button
	await _press(toggle)
	# Leave the hovered button while its exit sound can still finish.
	var away := InputEventMouseMotion.new()
	away.position = Vector2(5, 5)
	Input.parse_input_event(away)
	await _frames(25)
	_expect(not field.auto and not toggle.has_focus(), "manual controls own the jump key")
	var player := field.get_node("%Player") as CharacterBody2D
	var jump := InputEventKey.new()
	jump.physical_keycode = KEY_SPACE
	jump.keycode = KEY_SPACE
	jump.pressed = true
	Input.parse_input_event(jump)
	await _frames(4)
	_expect(player.velocity.y < 0 and not field.auto, "Space jumps without toggling auto")
	jump.pressed = false
	Input.parse_input_event(jump)
	await _frames(90)
	var city: Node = field.get_node("%BellCity")
	var wins := {"ridge": 1}
	_expect(city.sync(wins) == 0 and city.lit == 2, "out of order victory lights its own floor")
	for id in city.FLOORS:
		wins[id] = 1
	_expect(city.sync(wins) == 5 and city.lit == 31, "all five bells unlock the return")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(wins))
	_expect(city.sync(restored) == 5 and city.VOICES[5].contains("廣場"), "restored wins keep the ending")
	_expect(city.sync({}) == 0 and city.lit == 0, "fresh journal starts in the first chapter")
	var book := preload("res://scripts/sim/field_journal.gd").book(field.save)
	book.wins = restored
	field._set_guide_tab("quests")
	var rows: VBoxContainer = field.get_node("%FieldGuide").get_node("%GuideRows")
	_expect(rows.get_child(0).get_node("%Title").text.contains("歸城"), "handbook records the ending")
	for i in city.FLOORS.size():
		_expect(rows.get_child(i + 1).get_node("%Detail").text == city.TRACES[i], "caravan clues sorted in floor order")
	field.queue_free()
	await _frames(2)
	_finish("VILLAGES")


func _pad(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		root.push_input(event, true)
		await _frames(2)
