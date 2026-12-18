extends "res://addons/proto_kit/test_kit.gd"
## L2: real scenes (3D view on). Floors walked room by room through the doors to the boss and the result panel
## (with LA), chest and campfire rooms, sword skills and post-motion delay, multi-touch, crystals, death ending a
## life and the legacy pick in town, town.

var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.save_path = "user://test_battle_save.json"
	game.monument_path = "user://test_battle_monument.json"
	game.monument = []  # the autoload loaded the real profile before the test paths were set
	game.souls = 0
	game.upgrades = {}
	game.checkpoint = 1
	await _clear_stage(1, 12)
	await _clear_stage(25, 60)
	await _rooms()
	await _skills_and_touch()
	await _death()
	await _town()
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.monument_path)
	_finish("BATTLE")


func _open_battle(stage: int, level: int) -> Node:
	game.reset()
	game.level = level
	game.stage_max = stage
	game.stage = stage
	var battle: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(battle)
	current_scene = battle
	await _frames(2)
	return battle


func _close(node: Node) -> void:
	paused = false
	node.queue_free()
	await _frames(2)


## Bot: stand next to the nearest enemy every frame and let auto-attack work; when the doors open, take the last.
func _clear_stage(stage: int, level: int) -> void:
	var battle: Node = await _open_battle(stage, level)
	battle.player.god_mode = true
	var saw_rage: bool = false
	var deadline: int = Time.get_ticks_msec() + 90000
	while not battle.finished and Time.get_ticks_msec() < deadline:
		var target: Node2D = battle.nearest_enemy(battle.player.position, 99999.0)
		var doors: Array[Node] = battle.get_node("%Doors").get_children()
		if target:
			battle.player.position = target.position + Vector2(0, target.radius + 30.0)
		elif not doors.is_empty():
			battle.player.position = doors[-1].position
		if is_instance_valid(battle.boss):
			saw_rage = saw_rage or battle.boss.raging
		await physics_frame
	_expect(battle.finished and battle.get_node("%ResultPanel").visible, "stage %d reaches the result panel" % stage)
	_expect(battle.path.size() == battle.route.size() and battle.room_type == "boss", "floor %d walks one room per row to the boss" % stage)
	_expect(game.stage_max == stage + 1 and game.stage == stage + 1, "stage %d clear unlocks the next" % stage)
	_expect(game.gold > 0 and battle.xp_gained > 0, "floor %d pays gold and xp" % stage)
	_expect(battle.get_node("%LootGrid").get_child_count() == battle.loot.size(), "result lists every drop")
	_expect(saw_rage, "floor %d boss rages on its last bar" % stage)
	var la_name: String = game.floor_data(stage).la
	_expect(battle.loot.any(func(i: Dictionary) -> bool: return i.get("name", "") == la_name), "floor %d boss drops its LA bonus %s" % [stage, la_name])
	await _close(battle)


func _skills_and_touch() -> void:
	var battle: Node = await _open_battle(1, 6)
	game.proficiency = {"sword": 200}
	game.skill_slots = {"sword": ["cleave", "four_seals", "lunge"]}
	var player: Node2D = battle.player
	player.god_mode = true
	await create_timer(1.2).timeout  # first wave is out
	for enemy: Node2D in battle.enemies_near(player.position, 99999.0):
		enemy.frozen = true
		enemy.position = player.position + Vector2(-600, -600)
	var dummy: Node2D = battle.spawn_enemy("brute", player.position + Vector2(120, 0))
	dummy.frozen = true
	dummy.max_hp = 1e6
	dummy.hp = 1e6
	await _frames(20)
	var hp_before: float = dummy.hp
	_expect(player.cast("four_seals") and player.stun > 0.6, "四象連斬 starts with its post-motion delay")
	await create_timer(0.35).timeout
	_expect(dummy.hp < hp_before - player.atk * 3.0, "四象連斬 lands 4 hits")
	_expect(not player.cast("cleave"), "no other skill during the post-motion delay")
	var at: Vector2 = player.position
	player.move_input = Vector2.RIGHT
	battle.set_physics_process(false)
	await _frames(5)
	_expect(player.position.distance_to(at) < 1.0, "the hero cannot move during the post-motion delay")
	battle.set_physics_process(true)
	await create_timer(0.8).timeout

	# A finger on the third slot (疾刺) casts it: the button ignores the mouse, touch_pad routes the touch.
	var third: Button = battle.get_node("%SkillSlot3")
	_touch(0, third.get_global_rect().get_center(), true)
	_touch(0, third.get_global_rect().get_center(), false)
	await _frames(2)
	_expect(player.cooldowns.get("lunge", 0.0) > 0.0, "touching a skill button casts its slot")
	await create_timer(1.0).timeout

	# Steer with one finger while a second finger taps the first slot.
	var pad: Control = battle.get_node("%Pad")
	_touch(1, Vector2(200, 500), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(320, 500)
	root.push_input(drag, true)
	await _frames(2)
	_expect(pad.vector.x > 0.8, "stick finger steers right (%s)" % pad.vector)
	var first: Button = battle.get_node("%SkillSlot1")
	_touch(2, first.get_global_rect().get_center(), true)
	_touch(2, first.get_global_rect().get_center(), false)
	await _frames(2)
	_expect(player.cooldowns.get("cleave", 0.0) > 0.0 and pad.vector.x > 0.8, "second finger casts while the stick keeps steering")
	_touch(1, Vector2(320, 500), false)
	await _frames(2)
	_expect(pad.vector == Vector2.ZERO, "lifting the stick finger stops")
	await create_timer(0.8).timeout

	var start: Vector2 = player.position
	await _drag(Vector2(200, 600), Vector2(200, 480), 0.4)
	_expect(player.position.y < start.y - 30.0, "mouse drag moves the hero up on desktop")

	player.hp = player.max_hp * 0.3
	var crystals: int = game.crystals
	await _frames(2)
	var crystal: Button = battle.get_node("%CrystalButton")
	_touch(3, crystal.get_global_rect().get_center(), true)
	_touch(3, crystal.get_global_rect().get_center(), false)
	await _frames(2)
	_expect(game.crystals == crystals - 1 and player.hp > player.max_hp * 0.7, "a healing crystal heals half")

	battle.get_node("%PauseButton").pressed.emit()
	_expect(paused and battle.get_node("%PausePanel").visible, "pause stops the tree")
	await _press(battle.get_node("%ResumeButton"))
	_expect(not paused, "resume")
	await _close(battle)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	root.push_input(e, true)


func _death() -> void:
	var battle: Node = await _open_battle(10, 1)
	game.gold = 50
	var stones: int = game.monument.size()
	await _until(func() -> bool: return battle.finished, "hero dies on floor 10 at level 1", 40.0)
	_expect(battle.player.dead, "the hero falls")
	_expect(game.monument.size() == stones + 1 and game.generation == 2 and game.gold == 0 and game.checkpoint == 21
		and game.stage_max == 21 and game.level == game.expected_level(21) - 2,
		"HP 0 ends the life: carved on the monument; the next one starts at the act checkpoint (floor 25 was cleared)")
	_expect(game.pending_legacy.size() == 3, "the fallen life leaves three legacy offers")
	_expect(not battle.get_node("%NextButton").visible and battle.get_node("%TownButton").text == "重生", "no retry, only rebirth")
	_expect(battle.get_node("%ResultTitle").text.contains("HP 歸零"), "result says HP 0")
	await _close(battle)
	var hub: Node = load("res://scenes/hub.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	await _frames(3)
	var list: Node = hub.get_node("%LegacyList")
	_expect(hub.get_node("%LegacyPanel").visible and list.get_child_count() == 3, "town opens with the legacy pick")
	var offer: Dictionary = game.pending_legacy[0]
	await _press(list.get_child(0))
	_expect(game.pending_legacy.is_empty() and not hub.get_node("%LegacyPanel").visible, "picking %s closes the panel" % offer.kind)
	_expect(hub.get_node("%HeroLabel").text.begins_with("第 2 代"), "town shows the new generation")
	await _close(hub)


## Hand-made route: entry fight -> treasure or rest -> boss.
func _rooms() -> void:
	var battle: Node = await _open_battle(3, 8)
	var player: Node2D = battle.player
	player.god_mode = true
	await _frames(5)
	var doors: Node = battle.get_node("%Doors")
	_expect(battle.enemy_list().size() > 0 and doors.get_child_count() == 0, "the entry room is a fight with closed doors")
	battle.route = [[{"type": "fight", "next": [0, 1]}], [{"type": "treasure", "next": [0]}, {"type": "rest", "next": [0]}],
		[{"type": "boss", "next": []}]]
	for enemy: Node2D in battle.enemy_list():
		enemy.hit(enemy.hp + 1.0, Vector2.ZERO)
	await _frames(3)
	_expect(doors.get_child_count() == 2, "clearing the room opens one door per room ahead")
	player.position = doors.get_child(0).position
	await _until(func() -> bool: return battle.at == Vector2i(1, 0), "walking into the door goes on", 3.0)
	await create_timer(0.4).timeout
	_expect(battle.room_type == "treasure" and player.position.distance_to(battle.START) < 5.0, "the hero walks in at the bottom")
	_expect(battle.get_node("%RouteMap").at == Vector2i(1, 0), "the route map follows")
	var loot: int = battle.loot.size()
	player.position = battle.feature.position
	await _frames(4)
	_expect(battle.loot.size() == loot + 1 and doors.get_child_count() == 2, "the chest drops gear and the way on is open")
	battle._enter_room(1, 1)
	player.hp = player.max_hp * 0.3
	player.position = battle.feature.position
	await _frames(4)
	_expect(is_equal_approx(player.hp, player.max_hp * 0.7), "the campfire heals 40%")
	await _close(battle)


func _town() -> void:
	game.reset()
	game.gold = 5000
	var item: Dictionary = game.make_item("weapon", 3, 4)
	game.add_item(item)
	var hub: Node = load("res://scenes/hub.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	await _frames(3)
	var grid: GridContainer = hub.get_node("%Grid")
	_expect(grid.get_child_count() == 1, "bag shows the item")
	await _press(grid.get_child(0))
	_expect(hub.selected == item, "tapping a card selects it")
	await _press(hub.get_node("%EquipButton"))
	_expect(game.equipped.get("weapon") == item and grid.get_child_count() == 0, "equip button wears it")
	await _press(hub.get_node("%WeaponSlot"))
	await _press(hub.get_node("%EnhanceButton"))
	_expect(item.plus == 1 and game.gold < 5000, "enhance from the equipped slot")
	var slots: int = game.slots().size()
	await _press(hub.get_node("%SkillRow").get_child(0))
	_expect(game.slots().size() == slots - 1, "tapping a slotted skill takes it out")
	game.equip(game.make_item("weapon", 0, 1, "blades"))
	await _frames(2)
	_expect(hub.get_node("%SkillRow").get_child(0).text == "交叉斬", "a blade weapon brings the blade skills")
	var epic: Dictionary = game.make_item("charm", 3, 3)
	game.add_item(epic)
	game.shards = 50
	hub.refresh()
	await _frames(2)
	await _press(hub.get_node("%Grid").get_child(game.inventory.find(epic)))
	await _press(hub.get_node("%RerollButton"))
	_expect(game.shards == 50 - game.reroll_cost(epic), "reroll from the detail panel")
	game.souls = 50
	await _press(hub.get_node("%MonumentButton"))
	_expect(hub.get_node("%SoulPanel").visible, "the monument opens")
	await _press(hub.get_node("%UpgradeGrid/vault"))
	_expect(game.rank("vault") == 1 and game.souls == 38, "buy a vault rank at the monument")
	await _press(hub.get_node("%SoulClose"))
	await _press(hub.get_node("%Grid").get_child(game.inventory.find(epic)))
	await _press(hub.get_node("%KeepButton"))
	_expect(epic.get("kept", false) and hub.get_node("%SalvageButton").disabled, "keep a piece through death; kept gear cannot be salvaged")
	game.star_points = {"blades": 1}
	hub.refresh()
	await _press(hub.get_node("%StarButton"))
	var stars: Control = hub.get_node("%StarMap")
	_expect(stars.visible, "the star map opens")
	await _press(stars.get_node("%Stars/b1"))
	await _press(stars.get_node("%LightButton"))
	_expect(game.stars == {"b1": 1} and game.star_free("blades") == 0, "light a blade star")
	await _press(stars.get_node("%CloseButton"))
	_expect(not stars.visible, "close the star map")
	var crystals: int = game.crystals
	await _press(hub.get_node("%BuyCrystal"))
	_expect(game.crystals == crystals + 1, "buy a crystal in town")
	_expect(hub.get_node("%FloorInfo").text.contains(game.floor_data(1).boss), "teleport gate shows the floor keeper")
	await _press(hub.get_node("%StartButton"))
	await _frames(3)
	_expect(current_scene != null and current_scene.name == "Battle", "start goes to battle")
