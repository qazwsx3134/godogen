extends "res://addons/proto_kit/test_kit.gd"
## L1: world data, hero formulas, floor scaling, route maps and rooms, weapons and per-weapon proficiency and
## skills, the talent star map, affixes and rerolls, loot bags, last-hit rewards, crystals, lives and legacies, save.

var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.save_path = "user://test_logic_save.json"
	game.monument_path = "user://test_logic_monument.json"
	_clear_profile()
	game.reset()
	game.rng.seed = 42
	_world()
	_gear()
	_routes()
	_weapons()
	_stars()
	_affixes()
	_lives_and_save()
	_light_roguelike()
	DirAccess.remove_absolute(game.save_path)
	DirAccess.remove_absolute(game.monument_path)
	_finish("LOGIC")


func _world() -> void:
	_expect(game.world.floors.size() == 100 and game.floor_data(1).boss == "牧野巨狼" and game.floor_data(1).bars == 3,
		"world data: 100 original floors, floor 1 keeper with 3 bars")
	_expect(not FileAccess.get_file_as_string("res://data/world.json").contains("Aincrad"), "no borrowed world data")
	_expect(game.expected_level(1) == 1 and game.expected_level(100) == 134, "expected level climbs 1..134")
	_expect(is_equal_approx(game.enemy_hp_scale(1), 1.0) and game.enemy_hp_scale(50) > game.enemy_hp_scale(10), "enemies grow per floor")
	_expect(game.price(1) == 40.0 and game.price(100) == 20000.0, "prices grow 40..20000")
	var floor_xp: int = 0
	for type: String in ["fight", "fight", "fight", "boss"]:
		for kind: String in game.room_plan(10, type):
			floor_xp += game.kill_xp(kind, 10)
	var per_floor: float = float(floor_xp) / game.xp_to_next(game.expected_level(10))
	_expect(per_floor > 0.8 and per_floor < 1.7, "a typical route in tier 1 pays about the levels it climbs (%.2f)" % per_floor)
	_expect(game.gain_xp(game.xp_to_next()) == 1 and game.level == 2 and game.xp == 0, "exact xp levels up once")
	game.reset()


func _gear() -> void:
	var base_atk: float = game.attack()
	var sword: Dictionary = game.make_item("weapon", 2, 5, "sword")
	game.add_item(sword)
	game.equip(sword)
	_expect(game.attack() > base_atk and game.inventory.is_empty(), "equipping a weapon raises attack and leaves the bag")
	var sword2: Dictionary = game.make_item("weapon", 0, 1, "sword")
	game.add_item(sword2)
	game.equip(sword2)
	_expect(game.inventory == [sword] and game.equipped.weapon == sword2, "equip swaps the old piece back into the bag")
	game.gold = 0
	_expect(not game.enhance(sword), "enhance needs gold")
	game.gold = game.enhance_cost(sword)
	_expect(game.enhance(sword) and game.gold == 0 and sword.plus == 1, "enhance spends gold, adds +1")
	game.salvage(sword)
	_expect(game.inventory.is_empty() and game.gold == game.salvage_value(sword) and game.shards == 3, "salvage gives gold and shards")
	var drops: int = 0
	for i: int in 100:
		if not game.roll_drop("slime", 1).is_empty():
			drops += 1
	_expect(drops == 10, "slime bag pays exactly 10%% over 100 kills (got %d)" % drops)
	var la: Dictionary = game.take_la_item(1)
	game.add_item(la)
	_expect(la.get("name") == game.floor_data(1).la and la.slot == game.floor_data(1).la_slot and la.rarity == 4 and la.affixes.size() == 4,
		"floor 1 keeper drops its named legendary with 4 affixes")
	_expect(game.take_la_item(1).is_empty() and game.take_la_item(2).is_empty(), "a last-hit reward drops once, only where named")
	game.gold = game.crystal_cost()
	var crystals: int = game.crystals
	_expect(game.buy_crystal() and game.crystals == crystals + 1 and game.gold == 0, "buy a healing crystal")


func _routes() -> void:
	var route: Array = game.floor_map(7)
	_expect(route.size() == 5 and route[0][0].type == "fight" and route[-1].size() == 1 and route[-1][0].type == "boss",
		"a route runs entry fight, three rows of rooms, boss")
	var linked: bool = true
	for row: int in route.size() - 1:
		for room: Dictionary in route[row]:
			linked = linked and not room.next.is_empty()
		for j: int in route[row + 1].size():
			linked = linked and route[row].any(func(room: Dictionary) -> bool: return room.next.has(j))
	_expect(linked, "every room has a way in and a way on")
	_expect(route[3].any(func(room: Dictionary) -> bool: return room.type == "rest"), "the row before the boss offers a rest")
	_expect(str(game.floor_map(7)) == str(route) and str(game.floor_map(8)) != str(route), "a seed fixes the route")
	_expect(game.room_plan(1, "treasure").is_empty() and game.room_plan(1, "boss").has("boss"), "room contents by type")
	_expect(game.roll_drop("elite", 3).rarity >= 1, "an elite always drops fine gear or better")


func _weapons() -> void:
	game.reset()
	var kinds: Dictionary = {}
	for i: int in 30:
		kinds[game.make_item("weapon", 0, 1).wtype] = true
	_expect(kinds.size() == 3, "weapon drops come in all three types")
	var blades: Dictionary = game.make_item("weapon", 0, 1, "blades")
	game.equip(blades)
	_expect(game.weapon_type() == "blades" and is_equal_approx(game.attack_interval(), 0.3), "the weapon in hand sets the swing")
	_expect(game.slots() == ["cross", "shadow_step", "whirl"] and game.skills_of("great").size() == 5, "each weapon has five skills, three slotted")
	game.add_proficiency(200)
	_expect(game.prof("blades") > 50 and game.prof("sword") == 0 and game.skill_unlocked("whirl") and not game.skill_unlocked("twin_moon"),
		"proficiency grows for the weapon in hand only")
	game.toggle_skill("crush")
	_expect(not game.slots().has("crush"), "only skills of the weapon in hand can be slotted")
	game.toggle_skill("whirl")
	game.toggle_skill("chain_lunge")
	_expect(game.slots().has("chain_lunge") and not game.slots().has("whirl"), "swap a skill into a freed slot")
	game.add_proficiency(1e7)
	_expect(game.prof("blades") == 1000 and is_equal_approx(game.prof_mult(), 1.5), "proficiency caps at 1000")


func _stars() -> void:
	game.reset()
	game.equip(game.make_item("weapon", 0, 1, "blades"))
	game.gain_xp(game.xp_to_next())
	game.gain_xp(game.xp_to_next())
	_expect(game.star_points.get("blades", 0) == 2 and game.star_free("sword") == 0, "levels with blades earn blade star points")
	_expect(game.can_light("b1") and not game.can_light("b2") and not game.can_light("s1"), "a star needs a lit neighbour and its region's point")
	_expect(game.light_star("b1") and is_equal_approx(game.speed_mult(), 1.08) and game.star_free("blades") == 1, "lighting 疾風 adds 8% move speed")
	game.light_star("b2")
	_expect(not game.light_star("b4") and game.star_free("blades") == 0, "out of points")
	var interval: float = game.attack_interval()
	game.equip(game.make_item("weapon", 0, 1, "great"))
	_expect(game.attack_interval() > interval and game.stat("haste") == 10, "lit stars still apply with another weapon")
	game.gain_xp(game.xp_to_next())
	_expect(game.can_light("g1") and not game.can_light("b4"), "levelling with the great sword lights the great sword region")
	game.star_points["great"] = 30
	for i: int in 30:
		for id: String in ["g1", "g2", "g3", "g4", "g5", "g6", "g7", "g8"]:
			game.light_star(id)
	_expect(game.star_rank("g8") == 10 and game.star_free("great") == 5 and game.stat("guard") == 20.0,
		"ranked stars take points: a region holds 25 (霸王之道 10 ranks)")


func _affixes() -> void:
	game.reset()
	var epic: Dictionary = game.make_item("armor", 3, 5)
	var ids: Array = epic.affixes.map(func(a: Dictionary) -> String: return a.id)
	_expect(ids.size() == 3 and ids.count(ids[0]) == 1 and ids.count(ids[1]) == 1, "rarity 3 rolls three different affixes %s" % [ids])
	var common: Dictionary = game.make_item("charm", 0, 5)
	_expect(common.affixes.is_empty(), "common gear has no affixes")
	game.equip(epic)
	var total: float = 0.0
	for a: Dictionary in epic.affixes:
		if a.id == "hp_pct":
			total += a.value
	_expect(game.stat("hp_pct") == total, "worn affixes count in stats")
	game.shards = 0
	_expect(not game.reroll(epic), "reroll needs shards")
	game.shards = game.reroll_cost(epic)
	_expect(game.reroll(epic) and game.shards == 0 and epic.affixes.size() == 3, "reroll spends shards, keeps the count")
	game.shards = 99
	_expect(not game.reroll(common), "common gear cannot be rerolled")


func _clear_profile() -> void:  # the autoload loaded the real profile before the test paths were set
	game.monument = []
	game.souls = 0
	game.upgrades = {}
	game.checkpoint = 1


func _lives_and_save() -> void:
	game.reset()
	game.level = 9
	game.proficiency = {"great": 300}
	game.gold = 1000
	var relic: Dictionary = game.make_item("armor", 3, 6)
	game.equipped.armor = relic
	game.fall(8)
	_expect(game.level == 1 and game.generation == 2 and game.equipped.keys() == ["weapon"] and game.equipped.weapon.rarity == 0
		and game.monument[-1].floor == 8, "HP 0 ends the life: next generation with a plain weapon, carved on the monument")
	var kinds: Array = game.pending_legacy.map(func(o: Dictionary) -> String: return o.kind)
	_expect(kinds.size() == 3 and kinds.count(kinds[0]) == 1 and kinds.count(kinds[1]) == 1, "three legacy offers of different kinds (%s)" % [kinds])
	var bare: Array = game.legacy_offers(1)
	_expect(bare.size() == 3 and bare.all(func(o: Dictionary) -> bool: return o.kind in ["estate", "bloodline"]), "a bare life still leaves three offers")
	game.pending_legacy = [{"kind": "relic", "item": relic.duplicate(true)}]
	game.choose_legacy(0)
	_expect(game.equipped.armor.rarity == 3 and game.equipped.armor.affixes.size() == 3 and game.pending_legacy.is_empty(), "relic: the fallen's gear comes back")
	game.pending_legacy = [{"kind": "memory", "weapon": "great", "proficiency": 150.0}]
	game.choose_legacy(0)
	_expect(game.prof("great") == 150, "memory: half the best proficiency")
	var hp_before: int = game.max_hp()
	var pct: float = game.stat("hp_pct")
	game.pending_legacy = [{"kind": "bloodline", "bloodline": "sturdy"}]
	game.choose_legacy(0)
	_expect(game.stat("hp_pct") == pct + 20.0 and game.max_hp() > hp_before, "bloodline: sturdy adds 20% HP (stacks with affixes)")
	game.light_star(game.weapon_type().left(1).replace("w", "s") + "1")
	game.save_game()
	var snapshot: String = JSON.stringify(game.to_dict())
	game.reset()
	game.load_game()
	_expect(JSON.stringify(game.to_dict()) == snapshot, "save round trip keeps everything")
	game.fall(2)
	_expect(game.bloodline == "" and game.stars.is_empty() and game.generation == 3, "bloodline and stars last one life")
	game.monument = []
	game.load_game()
	_expect(game.monument.size() == 2, "the monument survives reloads")


## Light roguelike: the profile (souls, upgrades, checkpoint, kept gear) outlives a death; act mechanics.
func _light_roguelike() -> void:
	_clear_profile()
	game.reset()
	game.start_life()
	_expect(game.mods(1).is_empty() and game.mods(15) == ["traps"] and game.mods(95).size() == 3, "acts add mechanics")
	game.complete_stage(1)
	var after_one: int = game.souls
	game.complete_stage(1)
	_expect(after_one == game.floor_souls(1) and game.souls == after_one, "a floor pays souls on its first clear in a life")
	game.stage_max = 10
	game.complete_stage(10)
	_expect(game.checkpoint == 11, "reaching a new act moves the checkpoint")
	game.souls = 0
	_expect(not game.buy_upgrade("vault"), "upgrades cost souls")
	var item: Dictionary = game.make_item("armor", 2, 5)
	game.add_item(item)
	_expect(not game.toggle_keep(item), "no vault, nothing can be kept")
	game.souls = 100
	_expect(game.buy_upgrade("vault") and game.souls == 100 - 12 and game.upgrade_cost("vault") == 24, "buy a vault rank; the next costs more")
	_expect(game.toggle_keep(item) and not game.toggle_keep(game.make_item("charm", 1, 5)) or game.kept_count() == 1, "one vault rank keeps one piece")
	game.buy_upgrade("lore")
	game.buy_upgrade("insight")
	game.proficiency = {"great": 400}
	game.level = 20
	var souls: int = game.souls
	game.fall(14)
	_expect(game.souls == souls + 10, "a fallen life pays half its level in souls")
	_expect(game.inventory.size() == 1 and game.inventory[0].rarity == 2 and game.inventory[0].kept, "kept gear survives the death")
	_expect(game.prof("great") == 60, "lore keeps 15% of each proficiency")
	_expect(game.stage == 11 and game.level == game.expected_level(11) - 2 and game.star_free(game.weapon_type()) == game.level - 1
		and game.equipped.has("armor"), "the next life starts at the checkpoint, caught up")
	_expect(game.pending_legacy.size() == 4, "insight: four legacy offers")
	_expect(game.upgrades == {"vault": 1, "lore": 1, "insight": 1}, "upgrades outlive the life")
	game.upgrades["armory"] = 1
	var points: int = game.star_free(game.weapon_type())
	var other: String = "great" if game.weapon_type() != "great" else "sword"
	game.choose_start_weapon(other)
	_expect(game.weapon_type() == other and game.star_free(other) == points and game.equipped.weapon.ilvl == 11, "armory: swap the starting weapon, star points follow")
	game.save_profile()
	var snapshot: Array = [game.souls, game.upgrades.duplicate(), game.checkpoint, game.monument.size()]
	_clear_profile()
	game.load_profile()
	_expect([game.souls, game.upgrades, game.checkpoint, game.monument.size()] == snapshot, "profile round trip")
