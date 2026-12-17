extends "res://addons/proto_kit/test_kit.gd"
## L2: the idle hunting field end to end (spec docs/parallex/spec.md §10).
## godot --headless --fixed-fps 60 --script res://tests/test_hunt_field.gd
## xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tests/test_hunt_field.gd -- --capture

const FIELD := preload("res://scenes/hunt_field.tscn")
const Sim = preload("res://scripts/idle_sim.gd")
const Progression = preload("res://tools/progression.gd")
const FontCheck = preload("res://addons/proto_kit/font_check.gd")
const SAVE := "user://test_hunt.json"
const T0 := 2000000000.0
const GROUND_Y := 214.0
const PLATFORM_Y := 152.0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	_run.call_deferred()


func _spawn(now: float, data := {}) -> Node2D:
	if not data.is_empty():
		FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify(data))
	var f: Node2D = FIELD.instantiate()
	f.save_path = SAVE
	f.fixed_now = now
	f.get_node("%Sfx").set("voices", 0)
	root.add_child(f)
	return f


func _physics(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func _shot(file: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png("res://captures/" + file) == OK, "captures " + file)


func _shop(key: String) -> int:
	for i in Sim.SHOP.size():
		if Sim.SHOP[i][0] == key:
			return i
	return -1


func _row_action(list_name: String, index: int, f: Node2D, second := false) -> Button:
	return f.get_node("%" + list_name).get_child(index).get_node("%Action2" if second else "%Action")


func _run() -> void:
	if capture:
		root.size = Vector2i(1440, 810)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var missing := FontCheck.missing_characters(load("res://assets/fonts/NotoSansTC.otf"))
	_expect(missing.is_empty(), "Noto Sans TC has every character the game writes (missing: %s)" % missing)
	var f := await _test_start_and_trail()
	await _test_maps(f)
	await _test_town(f)
	await _test_manual_and_frames(f)
	await _test_attack_patterns(f)
	await _test_bag_stats_death(f)
	await _test_offline(f)
	await _test_combo_tracks()
	await _test_map_pace()
	await _drain_ui_audio()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	_finish("HUNT FIELD L2")


## UiAnim attaches one-shots to the viewport. Fixed FPS advances simulation
## faster than the mixer, so a SceneTreeTimer cannot guarantee completion.
func _drain_ui_audio() -> void:
	await process_frame
	var deadline := Time.get_ticks_msec() + 3000
	while root.get_children().any(func(n): return n is AudioStreamPlayer):
		if Time.get_ticks_msec() >= deadline:
			_expect(false, "UI one-shots still attached after three seconds")
			return
		OS.delay_msec(5)
		await process_frame


func _test_start_and_trail() -> Node2D:
	var f: Node2D = _spawn(T0)
	var player: CharacterBody2D = f.get_node("%Player")
	await _frames(3)
	var guard_label: Label = f.get_node("OrientationGuard/Cover/Message")
	var guard_font := guard_label.get_theme_font("font")
	var guard_missing := ""
	for c in guard_label.text:
		if c != "\n" and not guard_font.has_char(c.unicode_at(0)):
			guard_missing += c
	_expect(guard_missing.is_empty() and guard_font == load("res://assets/fonts/NotoSansTC.otf"), "rotate-phone text renders in the CJK font")
	_expect(f.save.map == "trail" and f.get_node("%Mobs").get_child_count() == 18, "a new save starts on the trail with two groups of nine")
	_expect(not f.get_node("%BagButton").visible and not f.has_node("%ShopButton"), "low-frequency controls stay off the HUD")
	_expect(f.save.hp == Sim.max_hp(f.save) and f.save.mp == Sim.max_mp(f.save), "starts with full HP and MP")

	await _physics(6.0)
	_expect(f.save.kills >= 1, "auto hunt kills without input (kills %d)" % f.save.kills)
	# Verify field guide opens and summons a boss when charged, and loot drops spawn on kill.
	f.save.journal = f.save.get("journal", {"kills": {}, "cards": {}, "charge": {}, "wins": {}, "quests": {}, "claimed": {}})
	f.save.journal.charge["trail"] = 100
	await _press(f.get_node("%MenuButton"))
	await _press(f.get_node("%GuideButton"))
	await _physics(0.3)
	_expect(f.get_node("%FieldGuide").visible, "field guide overlay opens")
	var mobs_before: int = f.get_node("%Mobs").get_child_count()
	await _press(f.get_node("%FieldGuide").get_node("%GuideRows").get_child(0).get_node("%Action"))
	await _physics(0.3)
	_expect(f.get_node("%Mobs").get_child_count() == mobs_before + 1 and not f.get_node("%FieldGuide").visible, "summoning a boss spawns it on the field")
	var spawned_boss: Node2D = f._boss_mob
	f._on_kill(spawned_boss)
	_expect(f.get_node("%Drops").get_child_count() >= 1, "killing a monster spawns physical loot drops")
	spawned_boss.queue_free()
	f._boss_mob = null
	await _shot("hunt-field.png")
	var on_platform := false
	var back_down := false
	var lowest_hp := 1.0
	for i in 120 * 6:
		await _physics(1.0 / 6.0)
		if player.is_on_floor() and player.global_position.y < GROUND_Y - 10.0:
			on_platform = true
		elif on_platform and player.is_on_floor() and absf(player.global_position.y - GROUND_Y) < 2.0:
			back_down = true
		lowest_hp = minf(lowest_hp, f.save.hp / Sim.max_hp(f.save))
	_expect(on_platform and back_down, "auto hunt double-jumps onto a platform and comes back down")
	_expect(lowest_hp < 0.999, "monsters hit back")

	var slot: Button = f.get_node("%PotionSlot")
	f.save.hp = Sim.max_hp(f.save) / 2.0
	var before_potions: int = f.save.bag.potion
	await _press(slot)
	_expect(f.save.bag.potion == before_potions - 1 and f.save.hp > Sim.max_hp(f.save) / 2.0, "potion slot drinks one")
	return f


func _test_maps(f: Node2D) -> void:
	f.save.lv = 4
	await _press(f.get_node("%MapButton"))
	await _physics(0.3)
	var list: Container = f.get_node("%MapList")
	_expect(f.get_node("%MapOverlay").visible and list.get_child_count() == Sim.MAPS.size(), "map list shows every map")
	var ridge_index: int = Sim.MAPS.keys().find("ridge")
	_expect(_row_action("MapList", ridge_index, f).disabled and "Lv.5" in _row_action("MapList", ridge_index, f).text, "ridge is locked below Lv.5")
	await _shot("hunt-maps.png")
	await _press(f.get_node("%MapClose"))
	await _physics(0.3)
	f.save.lv = 5
	f.save.xp = 0
	await _press(f.get_node("%MapButton"))
	await _physics(0.3)
	_expect(f.get_node("%MapOverlay/Panel").modulate.a > 0.95, "reopened map panel is opaque")
	await _press(_row_action("MapList", ridge_index, f))
	await _physics(0.4)
	_expect(f.save.map == "ridge" and f.get_node("%Mobs").get_child_count() == 16 and not f.get_node("%MapOverlay").visible,
		"picking ridge loads its scene with 16 monsters")
	_expect(f.get_node("%MapSlot").get_child(0).get_node("Platforms").get_child_count() == 14, "ridge has its own platform layout")


func _visit(f: Node2D, role: String) -> void:
	for pair in f._npc_tags:
		if pair[1].name != role:
			continue
		var hit: Control = pair[0].get_node("BodyHit")
		var point: Vector2 = root.get_final_transform() * hit.get_global_rect().get_center()
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
		_expect(f.get_node("%Conversation").visible, role + " body opens dialogue")
		await _press(f.get_node("%Conversation").get_node("%Service"))
		return
	_expect(false, role + " missing")


func _test_town(f: Node2D) -> void:
	await _press(f.get_node("%MapButton"))
	await _physics(0.3)
	await _press(_row_action("MapList", Sim.MAPS.keys().find("town"), f))
	await _physics(0.4)
	_expect(f.in_town() and f.get_node("%Mobs").get_child_count() == 0 and not f.has_node("%JobButton"), "town uses NPC services")
	_expect(f.get_node("%Tags").get_child_count() == 3, "town NPCs and waystone get name tags")
	_expect(f.get_node("%MapSlot").get_child(0).has_node("TownFire"), "town has animated campfire")
	_expect(f.get_node("%DevPanel") != null, "F1 dev panel is mounted")
	await _shot("hunt-town.png")

	f.save.meso = 5000
	f.save.bag.red_shell = 120
	await _visit(f, "Shop")
	await _physics(0.3)
	# Rows: one-tap prep, sell materials, red / blue restock, expand bag (SHOP_HEAD), then the goods.
	var head: int = f.SHOP_HEAD
	_expect(f.get_node("%ShopOverlay").visible and f.get_node("%ShopList").get_child_count() == head + Sim.SHOP.size(), "shop lists its goods")
	var worth := 0
	for key: Variant in f.save.bag:
		if Sim.ITEMS[key].kind == "etc":
			worth += f.save.bag[key] * Sim.ITEMS[key].sell
	await _press(_row_action("ShopList", 1, f))
	_expect(not f.save.bag.has("red_shell") and f.save.meso == 5000 + worth, "sell row sells every material (%d, %d)" % [f.save.meso, worth])
	f.save.meso = 5000
	f._fill_shop()
	await _frames(3)  # lay the new rows out before scrolling to one
	await _press(_row_action("ShopList", head + _shop("iron_sword"), f))
	_expect(Sim.weapon_id(f.save) == "iron_sword" and f.save.meso == 5000 - Sim.SHOP[_shop("iron_sword")][2],
		"buying the iron sword equips it (lv %d, meso %d, %s, row %s)" % [f.save.lv, f.save.meso, Sim.weapon_id(f.save),
		f.get_node("%ShopList").get_child(head + _shop("iron_sword")).get_node("%Title").text])
	_expect(f.get_node("%ShopList").get_child(head + Sim.SHOP.size()).get_node("%Title").text.begins_with("賣出 木劍"), "the old sword can be sold back")
	_expect(_row_action("ShopList", head + _shop("steel_blade"), f).disabled, "the steel blade needs Lv.12")
	await _press(_row_action("ShopList", 4, f))
	_expect(f.save.bag_slots == Sim.BAG_START + Sim.BAG_STEP, "the bag row expands the bag")
	# Restock: change the red target, then one-tap prep sells materials and fills both potions.
	f.save.meso = 20000
	f.save.bag.blue_shell = 50
	f.save.restock = {"potion": 200, "blue_potion": 100}
	f._fill_shop()
	await _frames(3)
	await _press(_row_action("ShopList", 2, f, true))
	_expect(f.save.restock.potion == 300 and "300" in f.get_node("%ShopList").get_child(2).get_node("%Title").text, "the target button steps the red target")
	await _press(_row_action("ShopList", 0, f))
	_expect(f.save.bag.potion == 300 and f.save.bag.blue_potion == 100 and not f.save.bag.has("blue_shell"), "one-tap prep sells materials and restocks")
	await _shot("hunt-shop.png")
	await _press(f.get_node("%ShopClose"))
	await _physics(0.3)

	f.save.merge({"lv": 10, "str": 35, "job": "beginner", "sp": 0, "skills": {}, "main": ""}, true)
	f._refresh_hud()
	await _visit(f, "Instructor")
	await _physics(0.3)
	_expect(f.get_node("%JobOverlay").visible and not f.get_node("%JobA").disabled and "劍士" in f.get_node("%JobA").text, "instructor offers warrior")
	await _press(f.get_node("%JobA"))
	_expect(f.save.job == "warrior" and f.save.skills.get("power_strike") == 3 and "劍士" in f.get_node("%Level").text, "now a warrior with power strike")
	await _shot("hunt-job.png")
	await _press(f.get_node("%JobClose"))
	await _physics(0.3)

	f.save.sp = 2
	f.save.skill_auto = false
	await _press(f.get_node("%MenuButton"))
	await _press(f.get_node("%SkillButton"))
	await _physics(0.3)
	var skills := Sim.job_skills(f.save)
	_expect(f.get_node("%SkillList").get_child_count() == skills.size() and "SP 2" in f.get_node("%SpLabel").text, "skill list shows the warrior's skills and SP")
	await _press(_row_action("SkillList", skills.find("hp_boost"), f))
	_expect(f.save.skills.get("hp_boost") == 1 and f.save.sp == 1, "+1 learns a skill level")
	_expect(_row_action("SkillList", skills.find("power_strike"), f, true).text == "主攻中", "power strike is the main attack")
	await _shot("hunt-skills.png")
	await _press(f.get_node("%SkillClose"))
	await _physics(0.3)


func _test_manual_and_frames(f: Node2D) -> void:
	f.save.merge({"lv": 12, "mp": 60.0}, true)
	f.save.hp = float(Sim.max_hp(f.save))
	await _press(f.get_node("%MapButton"))
	await _physics(0.3)
	await _press(_row_action("MapList", Sim.MAPS.keys().find("trail"), f))
	await _physics(0.4)
	await _press(f.get_node("%AutoButton"))
	await _physics(0.2)
	var player: CharacterBody2D = f.get_node("%Player")
	_expect(not f.auto and f.get_node("%ManualControls").visible, "manual mode shows the stick, jump and attack")
	var attack_button: Button = f.get_node("%AttackButton")
	var bag_button: Button = f.get_node("%MenuButton")
	_expect(attack_button.get_global_rect().end.y < bag_button.get_global_rect().position.y, "attack pad clears the navigation row")
	var kills: int = f.save.kills
	await _physics(2.0)
	_expect(f.save.kills == kills, "manual mode does not hunt by itself")

	# Stand next to a monster on the ground, facing it, and press attack.
	var mob: Node2D
	for m in f.get_node("%Mobs").get_children():
		if m.alive and absf(m.position.y - GROUND_Y) < 2.0:
			mob = m
			break
	player.respawn_at(Vector2(mob.position.x - 18.0, GROUND_Y))
	player.face(false)
	await _physics(0.1)
	var hp_before: int = mob.hp
	await _press(attack_button)
	_expect(f._combo.move != null, "attack starts the swing")
	var saw_weapon := false
	var saw_hitstop := false
	for i in 40:
		await physics_frame
		saw_weapon = saw_weapon or f.get_node("%Weapon").visible or f.get_node("%HeroDoll").current_pose.begins_with("swing")
		saw_hitstop = saw_hitstop or f._hitstop > 0
	_expect(saw_weapon and saw_hitstop and (mob.hp < hp_before or not mob.alive), "the impact frame lands damage with the weapon out and a hitstop")
	_expect(f._combo.move == null and not f.get_node("%Weapon").visible, "recovery ends the swing")
	await _shot("hunt-manual.png")
	await _press(f.get_node("%AutoButton"))
	await _physics(0.2)
	_expect(f.auto and not f.get_node("%ManualControls").visible, "auto mode hides the manual controls")

	# Blue potions: out of MP for power strike, one is drunk automatically; the slot drinks one by hand.
	f.save.combo = [Sim.MAIN_SLOT, Sim.MAIN_SLOT, Sim.MAIN_SLOT]
	f.save.bag.blue_potion = 5
	f.save.mp = 0.0
	await _physics(0.1)
	_expect(f.save.bag.blue_potion == 4 and f.save.mp >= Sim.BLUE_HEAL - 6, "auto blue drinks when skills run dry")
	f.save.auto_blue = false
	f.save.mp = 0.0
	await _press(f.get_node("%BlueSlot"))
	_expect(f.save.bag.blue_potion <= 3 and f.get_node("%BlueSlot").get_node("%Count").text == str(f.save.bag.blue_potion), "blue slot drinks one and shows the count")
	f.save.auto_blue = true


func _mob_with(f: Node2D, pattern: String) -> Node2D:
	for m in f.get_node("%Mobs").get_children():
		if m.alive and Sim.MOBS[m.mob_id].pattern == pattern:
			return m
	return null


## Ranged shot, poison and the heavy wind-up in the live field (spec §4.4). Driven directly: waiting for the
## auto hunt to line these up would be slow and random.
func _test_attack_patterns(f: Node2D) -> void:
	f._go("mushwood")
	f.auto = false
	await _physics(0.3)
	var player: CharacterBody2D = f.get_node("%Player")
	f.save.bag.potion = 0
	f.save.hp = float(Sim.max_hp(f.save))
	# This fixture needs landed hits for all three patterns, including the poison application.
	var prev_dex: int = int(f.save.dex)
	f.save.dex = 5
	f.save.poison.clear()
	var spirit := _mob_with(f, "ranged")
	player.respawn_at(Vector2(spirit.position.x - 70.0, spirit.position.y - 4.0))
	await _physics(0.1)
	_expect(f._can_mob_attack(spirit) and not f._in_range(spirit), "the water spirit 70 px away outranges a sword")
	var hp: float = f.save.hp
	f._mob_attack(spirit, false)
	_expect(f.get_node("%Shot").visible and f.save.hp == hp, "a ranged attack fires a shot first")
	await _physics(0.3)
	_expect(not f.get_node("%Shot").visible and f.save.hp < hp, "the hit lands when the shot arrives")
	await _shot("hunt-ranged.png")

	var spike := _mob_with(f, "poison")
	f.save.hp = float(Sim.max_hp(f.save))
	f._mob_hits_player(spike)
	_expect(f.save.poison.size() == 1, "a spike mushroom hit poisons")
	hp = f.save.hp
	await _physics(3.3)
	_expect(f.save.poison.is_empty() and f.save.hp < hp - 1.0, "poison ticks for 3 s (%.1f → %.1f)" % [hp, f.save.hp])

	f._go("ridge")
	await _physics(0.3)
	var piglet := _mob_with(f, "heavy")
	player.respawn_at(Vector2(piglet.position.x - 16.0, piglet.position.y))
	await _physics(0.1)
	f.save.hp = float(Sim.max_hp(f.save))
	f.set_physics_process(false)  # the test drives the engagement; manual play would drop it every frame
	var prev_wander: float = piglet.wander_speed
	piglet.wander_speed = 0.0  # keep piglet in melee reach during isolated windup test
	f._engage(piglet, 0.0)
	f._next_heavy = true
	f._mob_cooldown = Sim.MOBS.piglet.atk  # a full beat before the heavy blow
	var wound := false
	var landed := false
	hp = f.save.hp
	for i in 150:
		f._engage(piglet, 1.0 / 60.0)
		await physics_frame
		wound = wound or piglet.scale.x > 1.05
		if f.save.hp < hp:
			landed = true
			break
	piglet.wander_speed = prev_wander
	f.save.dex = prev_dex
	f.set_physics_process(true)
	_expect(wound and landed, "a heavy attack winds up (the piglet swells) before it lands")
	_expect(f.get_node("%View").stretch_shrink == 1 and f.get_node("%World").size_2d_override == Vector2i(608, 342),
		"World SubViewport runs at native 1440x810 HD with 608x342 virtual override")
	_expect(f._platform_graph != null and f._platform_graph.nodes.size() >= 2,
		"PlatformGraph is auto-baked on map load")
	f.save.hp = float(Sim.max_hp(f.save))
	f.save.bag.potion = 50
	f.auto = true
	f._go("trail")
	await _physics(0.3)


func _test_bag_stats_death(f: Node2D) -> void:
	f.auto = false
	Sim.sell_materials(f.save)  # room for the potions whatever the hunt dropped
	await _press(f.get_node("%MenuButton"))
	await _press(f.get_node("%BagButton"))
	await _physics(0.3)
	_expect(f.get_node("%BagOverlay").visible and "鐵劍" in f.get_node("%WornWeaponText").text and "商店 24" in f.get_node("%WornWeaponText").text,
		"the bag shows the worn weapon beside the bag")
	# Isolate the purchase from delayed loot left by the preceding auto hunt.
	f.get_node("%Drops").process_mode = Node.PROCESS_MODE_DISABLED
	f.save.meso = 300
	var potions_before: int = f.save.bag.potion
	await _press(f.get_node("%BuyButton"))
	_expect(f.save.bag.potion == potions_before + 10 and f.save.meso == 50, "buys 10 potions for 250 meso (%d → %d, meso %d, %d / %d slots)" % [
		potions_before, f.save.bag.potion, f.save.meso, Sim.slots_used(f.save), f.save.bag_slots])
	f.get_node("%Drops").process_mode = Node.PROCESS_MODE_INHERIT
	var locked: Button = f.get_node("%BagGrid").get_child(f.save.bag_slots)
	_expect(locked.modulate.r < 0.5 and "%d / %d" % [Sim.slots_used(f.save), f.save.bag_slots] in f.get_node("%BagCap").text,
		"bag shows used / total slots and locks the rest")
	await _press(f.get_node("%AutoBlue"))
	_expect(not f.save.auto_blue and "關" in f.get_node("%AutoBlue").text, "auto blue toggles off")
	await _press(f.get_node("%AutoBlue"))

	# Enhance: a 100% scroll on the worn weapon.
	f.save.bag.erase("wscroll_10")
	f.save.bag.erase("wscroll_60")
	f.save.bag.wscroll_100 = 1
	var watk := Sim.watk(f.save)
	await _press(f.get_node("%EnhanceButton"))
	await _physics(0.3)
	_expect(f.get_node("%EnhanceOverlay").visible and f.get_node("%EnhanceList").get_child_count() >= 1, "enhance lists the worn gear")
	await _shot("hunt-enhance.png")
	await _press(_row_action("EnhanceList", 0, f))
	_expect(Sim.watk(f.save) == watk + 1 and f.save.equip.weapon.slots == 6 and not f.save.bag.has("wscroll_100"), "the scroll adds +1 attack and uses a slot")
	await _press(f.get_node("%EnhanceClose"))
	await _physics(0.3)
	# Tap gear in the bag to inspect and wear it: a dropped sword with a +2 roll.
	var dropped: Dictionary = Sim.new_gear("iron_sword")
	dropped.stat = 26
	f.save.gear.append(dropped)
	f._fill_bag()
	await _frames(3)
	var cell: int = -1
	for i: int in f._bag_cells.size():
		if f._bag_cells[i][0] == "gear" and is_same(f._bag_cells[i][1], dropped):
			cell = i
			break
	await _press(f.get_node("%BagGrid").get_child(cell))
	await _physics(0.3)
	await _press(_row_action("EnhanceList", 0, f))
	await _physics(0.3)
	_expect(f.save.equip.weapon.stat == 26 and "+2" in f.get_node("%WornWeaponText").text, "tapping a dropped sword opens compare and wears it with its roll")
	await _shot("hunt-bag.png")
	await _press(f.get_node("%BagClose"))
	await _physics(0.3)

	f.save.ap = 2
	f.save.plan = {"auto": false, "dex_to": f.save.dex, "rest": "keep"}
	f._refresh_hud()
	await _press(f.get_node("%MenuButton"))
	await _press(f.get_node("%StatsButton"))
	await _physics(0.3)
	var str_before: int = f.save.str
	await _press(f.get_node("%PlusStr"))
	_expect(f.save.str == str_before + 1 and f.save.ap == 1, "+STR spends one AP")
	await _shot("hunt-stats.png")
	await _press(f.get_node("%StatsClose"))
	await _physics(0.3)
	f.auto = true

	# Death: no potions, 1 HP, a monster hits (forced: a Lv.12 warrior one-shots trail monsters before they swing).
	f.save.bag.potion = 0
	f.save.hp = 1.0
	var mob: Node2D
	for m in f.get_node("%Mobs").get_children():
		if m.alive:
			mob = m
			break
	f._mob_hits_player(mob)
	var dead: bool = f.save.dead
	await _physics(0.3)
	_expect(dead and f.get_node("%Player").downed and f.get_node("%DeathOverlay").visible, "a hit at 1 HP with no potions kills")
	await _shot("hunt-death.png")
	await _press(f.get_node("%ReviveButton"))
	await _physics(0.4)
	_expect(not f.save.dead and f.in_town() and f.save.hp == Sim.max_hp(f.save), "revive returns to town with full HP")


func _test_offline(f: Node2D) -> void:
	var data := Progression.build_for("mushwood")
	data.saved_at = T0
	f.queue_free()
	await _frames(2)
	var g: Node2D = _spawn(T0 + 7200.0, data)
	await _physics(0.4)
	_expect(g.get_node("%ReportOverlay").visible and "2 小時" in g.get_node("%ReportText").text, "returning after 2 h shows the offline report")
	_expect(g.save.kills > data.kills and g.save.map == "mushwood", "offline kills are paid on the saved map")
	await _shot("hunt-report.png")
	await _press(g.get_node("%ReportClaim"))
	await _physics(0.3)
	_expect(not g.get_node("%ReportOverlay").visible, "claim closes the report")
	g.queue_free()
	await _frames(2)

	var weak := Sim.new_save(4, T0)
	weak.merge({"map": "ridge", "lv": 5, "str": 28, "dex": 9}, true)
	weak.hp = float(Sim.max_hp(weak))
	weak.bag = {"potion": 2}
	var h: Node2D = _spawn(T0 + 3600.0, weak)
	await _physics(0.4)
	_expect(h.last_report.died and h.save.dead and "倒下" in h.get_node("%ReportText").text, "offline report says the character fell")
	await _press(h.get_node("%ReportClaim"))
	await _physics(0.3)
	_expect(h.get_node("%DeathOverlay").visible and h.get_node("%Player").downed, "after the report, the death screen waits")
	h.queue_free()
	await _frames(2)

	var town := Sim.new_save(5, T0)
	town.map = "town"
	town.hp = 1.0
	var t: Node2D = _spawn(T0 + 3600.0, town)
	await _physics(0.4)
	_expect(t.in_town() and t.save.hp == Sim.max_hp(t.save) and "營地休息" in t.get_node("%ReportText").text, "time away in town refills HP")
	t.queue_free()
	await _frames(2)


func _test_combo_tracks() -> void:
	var build := Sim.new_save(47, T0)
	build.lv = 30
	build.dex = 20
	Sim.advance(build, "archer")
	Sim.advance(build, "wind_hunter")
	build.combo = ["", "wind_volley", ""]
	build.hp = float(Sim.max_hp(build))
	build.mp = float(Sim.max_mp(build))
	var f := _spawn(T0 + 1.0, build)
	await _press(f.get_node("%AutoButton"))
	f._reset_combat()
	await _press(f.get_node("%MenuButton"))
	await _press(f.get_node("%SkillButton"))
	await _frames(4)
	var first_slot: Button = f.get_node("%ComboSlots").get_node("Actions/Slot1")
	await _press(first_slot)
	_expect(f.save.combo[0] == Sim.MAIN_SLOT and "逐風連矢" in first_slot.text, "skill UI writes a slot to the shared plan")
	var persisted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_expect(persisted.combo == f.save.combo, "editing a slot writes the current save")
	await _press(f.get_node("%SkillClose"))
	f.save.combo[0] = ""

	var player: CharacterBody2D = f.get_node("%Player")
	var mob: Node2D = f.get_node("%Mobs").get_child(0)
	for other in f.get_node("%Mobs").get_children():
		other.wander_speed = 0.0
		if other != mob:
			other.alive = false
	mob.respawn()  # The closer first spawn can die before manual mode is selected.
	mob.hp = 4000
	player.respawn_at(mob.global_position - Vector2(68.0, 0))
	player.face(false)
	await _physics(0.1)
	var effect: Node2D = f.get_node("%CastEffect")
	var flight: MeshInstance2D = effect.get_node("%Flight")
	var hp: int = mob.hp
	f._manual_attack()
	await _physics(5.0 / 60.0)
	_expect(flight.visible and mob.hp == hp, "a bow projectile travels before it damages the target")
	f._manual_attack()
	await _physics(5.0 / 60.0)
	_expect(mob.hp < hp and f._combo.buffered and f._combo.next_slot == 1, "presses during the first attack buffer the second slot")
	await _until(func(): return f._combo.next_slot == 2, "cancel to the second slot", 1.0)
	_expect(f._cast_skill == "wind_volley" and f._combo.frame < 8, "the buffered slot opens its configured skill")
	hp = mob.hp
	await _until(func(): return f._combo.frame >= 9, "first volley strike", 1.0)
	var after_first: int = mob.hp
	await _until(func(): return f._combo.frame >= 16, "second volley strike", 1.0)
	_expect(after_first < hp and mob.hp < after_first, "the two volley strikes apply damage at separate frames")
	_expect(f._combo_hits == 3 and f.get_node("%ComboCount").text == "3 HIT COMBO!" and f.get_node("%ComboCount").visible,
		"the HUD counts confirmed hits across the two casts")
	await _shot("hunt-combo.png")
	f._on_auto_toggled(true)
	await _until(func(): return f._combo.next_slot == 0, "auto consumes the third slot", 1.0)
	_expect(f._cast_serial == 3 and f._cast_skill == "", "auto resumes on the next slot of the same rotation")
	var tracks: AnimationPlayer = effect.get_node("%Tracks")
	f._go("town")
	_expect(not flight.visible and not effect.get_node("%Back").visible and not effect.get_node("%Front").visible
		and not tracks.is_playing() and not f.get_node("%ComboCount").visible and f._combo.frame == -1,
		"changing map clears the pooled effect, queued attack and combo HUD")
	await _physics(1.1)
	_expect(f.get_node("%Numbers").get_child_count() == 0 and f._num_pool.is_empty(),
		"old damage number tweens cannot repopulate the pool after changing map")
	f.queue_free()
	await _frames(2)


## Live pace vs. the closed form on every hunting map, with the build a typical player brings there.
func _test_map_pace() -> void:
	for id: String in Sim.MAPS:
		if Sim.MAPS[id].mobs.is_empty():
			continue
		var build := Progression.build_for(id)
		build.saved_at = T0
		var f: Node2D = _spawn(T0 + 1.0, build)
		await _frames(2)
		var start: Dictionary = f.save.duplicate(true)
		await _physics(180.0)
		var live: int = f.save.kills - start.kills
		var predicted: float = Sim.settle(start.duplicate(true), 180.0, T0).kills
		var gap := absf(live - predicted) / predicted
		print("%s 3 min: live %d kills vs closed-form %.0f (gap %.0f%%), lv %d %s" % [id, live, predicted, gap * 100, start.lv, start.job])
		_expect(gap < 0.2, "%s: live kill pace within 20%% of the settlement rate" % id)
		f.queue_free()
		await _frames(2)
