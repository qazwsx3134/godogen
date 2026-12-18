extends "res://addons/proto_kit/test_kit.gd"
## L1: idle rules and closed-form settlement (spec docs/parallex/spec.md §3–4).
## godot --headless --script res://tests/test_idle_sim.gd

const Sim = preload("res://scripts/idle_sim.gd")
const Journal = preload("res://scripts/sim/field_journal.gd")
const Rarity = preload("res://scripts/sim/gear_rarity.gd")
const Combo := preload("res://scripts/combat/combo_scheduler.gd")
const Move := preload("res://scripts/combat/skill_resource.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_formulas_and_growth()
	_test_jobs_and_skills()
	_test_combo()
	_test_ranged_and_cleave()
	_test_shop_and_town()
	_test_bag_gear_and_scrolls()
	_test_settlement_basics()
	_test_closed_form_matches_per_kill()
	_test_death_and_potions()
	_test_guardian_journal()
	_test_rarity_affixes_and_smelting()
	var started := Time.get_ticks_usec()
	var day := Sim.settle(Sim.new_save(5, 0.0), 86400.0, 86400.0)
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	print("24 h settle: %.2f ms, %d kills, lv %d" % [ms, day.kills, 1 + day.levels])
	_expect(ms < 50.0, "24 h settles in under 50 ms (cost follows levels, not hits)")
	_finish("IDLE SIM L1")


func _test_guardian_journal() -> void:
	var s := Sim.new_save(71, 0.0)
	var b := Journal.book(s)
	b.charge.trail = 99
	_expect(not Journal.can_summon_boss(s, "trail"), "guardian rejects 99 charge")
	b.charge.trail = 200
	_expect(Journal.spend_boss_charge(s, "trail") and b.charge.trail == 100 and b.trail_retry,
		"guardian pays the first 100 and opens retry")
	_expect(Journal.spend_boss_charge(s, "trail") and b.charge.trail == 100,
		"guardian retry does not spend remaining charge")
	Journal.record_boss_win(s, "trail")
	_expect(not b.trail_retry and Journal.boss_summon_cost(s, "trail") == Journal.CHARGE,
		"guardian first win clears retry and restores its charge cost")
	var old := Sim.new_save(72, 0.0)
	old.erase("journal")
	_expect(Sim.migrate(old) and not Journal.book(old).trail_retry, "old save gets a false retry field")


func _test_rarity_affixes_and_smelting() -> void:
	var shop_sword := Sim.new_gear("iron_sword")
	_expect(shop_sword.rarity == "common" and shop_sword.affixes.is_empty() and shop_sword.trait == "",
		"shop gear is always common with no affixes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var seen := {}
	for i in 600:
		var g := Sim.new_gear("steel_blade", rng)
		seen[g.rarity] = seen.get(g.rarity, 0) + 1
		_expect(g.affixes.size() == int(Rarity.tier_info(g.rarity).affixes), "affix count matches tier")
		if g.rarity == "legendary":
			_expect(g.trait in Rarity.TRAIT_KEYS, "legendary gear rolls a valid unique trait")
	_expect(seen.get("common", 0) > 200 and seen.get("uncommon", 0) > 100 and seen.get("rare", 0) > 30
		and seen.get("epic", 0) > 5 and seen.get("legendary", 0) >= 1,
		"normal drops cover all five rarity tiers: %s" % str(seen))
	for i in 40:
		var bg := Sim.new_gear("warden_crown", rng, true)
		_expect(bg.rarity in ["rare", "epic", "legendary"], "boss drops guarantee rare or higher")

	# Affixes & legendary traits affect both live stats and closed-form kill_rate.
	var base := Sim.new_save(99, 0.0)
	base.lv = 12
	base.str = 35
	base.equip.weapon = Sim.new_gear("steel_blade")
	var boosted := base.duplicate(true)
	boosted.equip.weapon = {"id": "steel_blade", "slots": 7, "ups": 0, "plus": 0, "stat": 32,
		"rarity": "legendary",
		"affixes": [{"stat": "watk", "val": 6}, {"stat": "crit", "val": 10}, {"stat": "crit_dmg", "val": 20}],
		"trait": "starfall_finisher"}
	_expect(Sim.watk(boosted) == Sim.watk(base) + 6.0, "weapon watk affix adds to watk")
	_expect(is_equal_approx(Sim.crit_chance(boosted), Sim.crit_chance(base) + 0.10), "crit affix adds to crit chance")
	_expect(is_equal_approx(Sim.crit_mult(boosted), Sim.CRIT_MULT + 0.20), "crit_dmg affix adds to crit mult")
	_expect(Sim.kill_rate(boosted, "mushwood").rate > Sim.kill_rate(base, "mushwood").rate,
		"affixed legendary weapon increases closed-form kill rate")

	# Smelting: single, bulk (respects locked & rare+), auto-smelt, and stardust enhance.
	var s := Sim.new_save(101, 0.0)
	s.lv = 10
	s.equip.weapon = Sim.new_gear("steel_blade")
	var w_common := Sim.new_gear("wood_sword")
	var w_uncommon := Sim.new_gear("iron_sword")
	w_uncommon.rarity = "uncommon"
	var w_locked := Sim.new_gear("wood_sword")
	w_locked.locked = true
	var w_rare := Sim.new_gear("iron_sword")
	w_rare.rarity = "rare"
	s.gear = [w_common, w_uncommon, w_locked, w_rare]
	var bulk := Sim.smelt_common_uncommon(s)
	_expect(bulk.count == 2 and bulk.stardust == 4 and s.stardust == 4 and s.gear.size() == 2,
		"bulk smelt dismantles unlocked common/uncommon only and grants stardust")
	_expect(Sim.smelt_gear(s, 0).is_empty(), "locked gear cannot be smelted")

	# Auto-smelt weak common/uncommon drops on pickup, keep rare drops.
	s.auto_smelt = true
	var weak_drop := Sim.new_gear("wood_sword")
	weak_drop.rarity = "uncommon"
	var rare_drop := Sim.new_gear("cloth_cap")
	rare_drop.rarity = "rare"
	var res := Sim.gain(s, {"xp": 0, "meso": 0, "items": {"wood_sword": 1, "cloth_cap": 1}, "gear": [weak_drop, rare_drop]})
	_expect(res.smelted == 1 and res.stardust == 3 and s.stardust == 7, "auto-smelt melts weak uncommon drop into stardust")
	_expect(s.equip.has("hat") and s.equip.hat.rarity == "rare", "auto-smelt still equips upgrades")

	# Stardust guaranteed enhancement.
	s.stardust = Rarity.STARDUST_ENHANCE_COST
	var prev_power := Sim.gear_power(s.equip.weapon)
	var prev_slots: int = s.equip.weapon.slots
	_expect(Sim.stardust_enhance(s, "weapon") == "success" and s.stardust == 0
		and Sim.gear_power(s.equip.weapon) == prev_power + Rarity.STARDUST_ENHANCE_PLUS
		and s.equip.weapon.slots == prev_slots - 1,
		"stardust enhance spends dust and one slot for guaranteed +2")

	# Legacy v8 save without rarity/stardust fields migrates cleanly.
	var legacy := Sim.new_save(102, 0.0)
	legacy.erase("stardust")
	legacy.erase("auto_smelt")
	legacy.equip.weapon.erase("rarity")
	legacy.equip.weapon.erase("affixes")
	legacy.equip.weapon.erase("trait")
	_expect(Sim.migrate(legacy) and legacy.stardust == 0 and not legacy.auto_smelt
		and legacy.equip.weapon.rarity == "common" and legacy.equip.weapon.affixes is Array,
		"legacy v8 save normalizes rarity and stardust fields")


func _test_formulas_and_growth() -> void:
	var s := Sim.new_save(7, 1000.0)
	_expect(Sim.damage_range(s) == Vector2i(1, 9), "starting damage 1~9 (STR 12, DEX 5, 木劍 17)")
	var classic := s.duplicate(true)
	classic.str = 23
	classic.dex = 4
	_expect(Sim.damage_range(classic) == Vector2i(2, 16), "classic sword formula matches the researched game (2~16)")
	_expect(Sim.xp_to_next(1) == 15, "level 1 needs 15 xp")
	_expect(s.hp == 50.0 and s.mp == float(Sim.max_mp(s)), "new character starts with full HP and MP")

	var g := Sim.gain(s, {"kills": 1, "xp": 20, "meso": 4, "items": {"green_shell": 2}})
	_expect(g.levels == 1 and s.lv == 2 and s.xp == 5 and s.ap == 0 and s.sp == 0, "level-up carries xp, spends AP, beginners get no SP")
	_expect(s.dex == 10 and s.str == 12, "default plan raises DEX toward 15 first")
	_expect(s.bag.green_shell == 2 and s.meso == 4, "items and meso land in the save")
	g = Sim.gain(s, {"xp": 0, "meso": 0, "items": {"iron_sword": 1}})
	_expect(Sim.weapon_id(s) == "wood_sword" and s.gear.size() == 1 and g.equipped == "", "gear above the character's level waits in the bag")
	s.lv = 4
	g = Sim.gain(s, {"xp": Sim.xp_to_next(4), "meso": 0, "items": {}})
	_expect(Sim.weapon_id(s) == "iron_sword" and s.gear[0].id == "wood_sword" and g.equipped == "iron_sword", "reaching Lv.5 puts on the iron sword, the old one goes to the bag")

	var planned := Sim.new_save(1, 0.0)
	planned.plan = {"auto": true, "dex_to": 7, "rest": "str"}
	Sim.gain(planned, {"xp": 15, "meso": 0, "items": {}})
	_expect(planned.dex == 7 and planned.str == 15 and planned.ap == 0, "plan fills DEX to the target, rest to STR")
	planned.plan = {"auto": true, "dex_to": 7, "rest": "keep"}
	planned.xp = 0
	Sim.gain(planned, {"xp": Sim.xp_to_next(2), "meso": 0, "items": {}})
	_expect(planned.ap == 5 and planned.str == 15, "rest = keep saves AP for manual use")
	_expect(Sim.allocate(planned, "str") and planned.str == 16 and planned.ap == 4, "manual +STR spends one AP")

	var old := {"v": 2, "lv": 3, "xp": 0, "str": 20, "dex": 7, "meso": 0, "weapon": "wood_sword", "bag": {},
		"map": "trail", "kills": 0, "hp": 80.0, "dead": false, "seed": 1, "saved_at": 0.0}
	old.bag = {"iron_sword": 1, "gel": 3}
	_expect(Sim.migrate(old) and old.v == Sim.SAVE_VERSION and old.plan.auto and old.job == "beginner" and old.mp > 0.0,
		"v2 saves migrate through the stat plan and jobs to gear")
	_expect(Sim.weapon_id(old) == "wood_sword" and old.gear[0].id == "iron_sword" and old.bag.gel == 3 and old.bag_slots == Sim.BAG_START,
		"v4 → v5: worn weapon becomes gear, bag weapons become pieces")


func _test_jobs_and_skills() -> void:
	var s := Sim.new_save(2, 0.0)
	s.lv = 10
	s.str = 30
	var opts := Sim.job_options(s)
	_expect(opts.size() == 3 and opts[0].job == "warrior" and not opts[0].ok and "力量 35" in opts[0].why, "warrior needs STR 35")
	_expect(not Sim.advance(s, "warrior") and s.job == "beginner", "cannot advance without the requirement")
	s.str = 35
	_expect(Sim.advance(s, "warrior") and s.job == "warrior", "Lv.10 STR 35 becomes a warrior")
	_expect(s.skills.get("power_strike") == 3 and s.main == "power_strike" and s.sp == 0, "advancing grants 3 SP, auto-learned into the first attack skill")
	Sim.gain(s, {"xp": Sim.xp_to_next(10), "meso": 0, "items": {}})
	_expect(s.lv == 11 and s.skills.power_strike == 3 and s.job_lv == 1, "base XP grants AP independently")
	Sim.gain(s, {"xp": 0, "job_xp": Sim.job_xp_to_next(1), "meso": 0, "items": {}})
	_expect(s.job_lv == 2 and s.skills.power_strike == 6, "job XP grants 3 SP independently")
	s.skill_auto = false
	s.sp = 1
	_expect(Sim.learn(s, "hp_boost") and Sim.max_hp(s) == roundi(Sim.base_hp(11) * 1.03), "hp boost raises max HP 3% per level")
	_expect(not Sim.learn(s, "rage"), "second-job skills are locked to warriors")

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	s.mp = 100.0
	var hit := Sim.attack(s, "piglet", rng)
	_expect(hit.skill == "power_strike" and s.mp < 100.0, "the main skill fires and costs MP")
	s.mp = 0.0
	_expect(Sim.attack(s, "piglet", rng).skill == "", "without MP the basic swing is used")

	s.sp = 5
	for i in 5:
		Sim.learn(s, "iron_body")
	s.mp = 50.0
	var cast := Sim.tick(s, 0.1)
	_expect(cast == ["iron_body"] and s.buffs.iron_body > 100.0, "a learned buff casts itself")
	var hurt := 0
	for i in 200:
		hurt += Sim.mob_damage(s, "piglet", rng)
	var bare_mean: float = (Sim.MOBS.piglet.dmg[0] + Sim.MOBS.piglet.dmg[1]) / 2.0
	_expect(hurt / 200.0 < bare_mean * 0.95, "iron body Lv.5 reduces damage taken (%.2f of %.1f)" % [hurt / 200.0, bare_mean])
	Sim.tick(s, 200.0)
	_expect(s.buffs.iron_body > 0.0, "an expired buff recasts while MP lasts")

	s.lv = 30
	s.skill_auto = true
	var two := Sim.job_options(s)
	_expect(two.size() == 2 and two.all(func(o: Variant) -> bool: return o.ok), "Lv.30 warrior chooses fighter or page")
	_expect(Sim.advance(s, "fighter") and "rage" in Sim.job_skills(s) and "power_guard" not in Sim.job_skills(s), "fighter line opens fighter skills only")
	_expect(s.main == "twin_slash", "advancing to tier 2 auto-upgrades main attack skill")

	var ov := Sim.new_save(9, 0.0)
	ov.sell_overflow = true
	ov.bag_slots = 1
	ov.bag = {"green_shell": Sim.STACK}
	var g_ov := Sim.gain(ov, {"kills": 1, "xp": 3, "job_xp": 2, "meso": 0, "items": {"green_shell": 4}, "gear": []})
	_expect(g_ov.sold_overflow.get("green_shell", 0) == 4 and g_ov.sale_meso == 2 and ov.meso == 2, "sell_overflow sells excess materials at half price without crashing")


func _test_ranged_and_cleave() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for job: String in ["mage", "archer", "warrior"]:
		var s := Sim.new_save(19, 0)
		s.lv = 10
		s.str = 35
		s.dex = 18
		_expect(Sim.advance(s, job), "advance to %s" % job)
		if job == "warrior":
			s.sp = 1
			_expect(Sim.learn(s, "cleave"), "learn three-target slash")
			s.main = "cleave"
		else:
			_expect(Sim.attack_reach(s) > 30, "ranged attack reach")
			_expect(Sim.weapon_id(s) == ("hunting_bow" if job == "archer" else "willow_staff"),
				"%s receives a weapon and keeps the old sword in reserve" % job)
			_expect(s.gear[0].id == "wood_sword" and Sim.equip_from_bag(s, 0) != "", "wrong weapon family is locked")
		s.mp = 100.0
		var result := Sim.attack(s, "green_snail", rng)
		var mp: float = s.mp
		Sim.secondary_hits(s, "blue_snail", result.skill, rng)
		_expect(result.skill == s.main and s.mp == mp, "secondary target shares the cast MP cost")
		if job == "warrior":
			_expect(Sim.max_targets(result.skill) == 6, "cleave caps targets at six")
			s.lv = 30
			Sim.advance(s, "fighter")
			s.main = "twin_slash"
			_expect(Sim.attack(s, "green_snail", rng).hits.size() == 2, "fighter active strikes twice")
		else:
			s.lv = 30
			var role := "wind_hunter" if job == "archer" else "star_mage"
			var active := "wind_volley" if job == "archer" else "starfall_burst"
			_expect(Sim.advance(s, role) and s.main == active, "%s advances and learns %s" % [job, active])
			_expect(Sim.attack_reach(s) > 30 and Sim.attack(s, "green_snail", rng).hits.size() == 2,
				"the second job keeps its ranged weapon and gains a two-strike cast")
	var old := Sim.new_save(5, 0)
	old.v = 6
	old.erase("job_lv")
	old.erase("job_xp")
	old.skills = {"power_strike": 9}
	old.job = "warrior"
	old.sp = 3
	_expect(Sim.migrate(old) and old.job_lv == 4 and old.job_xp == 0 and old.sp == 3, "v6 preserves earned skill points")
	var low_dex := Sim.new_save(5, 0)
	var high_dex := low_dex.duplicate(true)
	high_dex.dex = 80
	_expect(Sim.hit_chance(low_dex, "imp") < Sim.hit_chance(high_dex, "imp") and Sim.crit_chance(low_dex) < Sim.crit_chance(high_dex), "DEX improves accuracy and critical chance")


func _test_combo() -> void:
	var moves: Array = Sim.MOVES.basics.duplicate()
	moves.append_array(Sim.MOVES.skills.values())
	for move: Move in moves:
		var previous := move.launch_frame
		for frame in move.strike_frames:
			_expect(frame > previous, "%s has ordered strike frames after launch" % move.resource_name)
			previous = frame
		_expect(move.cancel_frame >= previous + 7 and move.end_frame > move.cancel_frame,
			"%s leaves time for final impact before cancellation" % move.resource_name)
	var queue := Combo.new()
	var first: Move = Sim.MOVES.basics[0]
	queue.start(first)
	queue.buffered = true
	for i in first.cancel_frame - 1:
		queue.tick(false)
	_expect(queue.buffered and not queue.can_start() and queue.next_slot == 1, "early input stays buffered until cancel opens")
	queue.tick(false)
	_expect(queue.can_start() and queue.move == first, "cancel gate opens during recovery")
	queue.start(Sim.MOVES.basics[1])
	_expect(not queue.buffered and queue.next_slot == 2, "starting the next stage consumes one buffered input")
	for i in queue.move.end_frame + Combo.CHAIN_IDLE_FRAMES:
		queue.tick(false)
	_expect(queue.next_slot == 0 and queue.move == null, "an idle manual chain returns to the first slot")

	var old := Sim.new_save(17, 0.0)
	old.merge({"v": 7, "lv": 20, "job": "mage", "skills": {"arc_bolt": 4}, "main": "arc_bolt"}, true)
	old.equip.weapon = Sim.new_gear("broad_sword")
	old.equip.weapon.merge({"stat": 44, "plus": 2, "slots": 6, "ups": 1, "locked": true}, true)
	var weapon: Dictionary = old.equip.weapon.duplicate()
	_expect(Sim.migrate(old) and old.v == 8 and old.combo == [Sim.MAIN_SLOT, Sim.MAIN_SLOT, Sim.MAIN_SLOT],
		"v7 retains its selected main skill in each migrated slot")
	weapon.id = "sun_staff"
	_expect(old.equip.weapon == weapon, "v7 mage's worn weapon transfers its exact roll and upgrades")
	old.combo = ["arc_bolt", "", Sim.MAIN_SLOT]
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(old))
	_expect(Sim.migrate(loaded) and loaded.combo == old.combo, "edited slots survive a save round trip")
	old.mp = 0.0
	_expect(Sim.begin_cast(old, 0).move == first, "an unaffordable skill uses its own slot's fallback")
	old.bag.blue_potion = 2
	_expect(Sim.auto_mana(old, 1) == 0 and Sim.auto_mana(old, 0) > 0, "blue potions budget for the next slot")
	var before: float = old.mp
	var cast := Sim.begin_cast(old, 0)
	_expect(cast.skill == "arc_bolt" and is_equal_approx(old.mp, before - Sim.skill_value(old, "arc_bolt", "mp")),
		"the selected cast spends MP exactly once")


func _test_shop_and_town() -> void:
	var s := Sim.new_save(3, 0.0)
	s.meso = 3100
	_expect("Lv.5" in Sim.buy(s, _shop("iron_sword")), "the iron sword needs Lv.5")
	s.lv = 5
	_expect(Sim.buy(s, _shop("iron_sword")) == "" and Sim.weapon_id(s) == "iron_sword" and s.meso == 3100 - Sim.SHOP[_shop("iron_sword")][2],
		"shop sells and equips the iron sword")
	s.meso = 0
	_expect("不足" in Sim.buy(s, _shop("cloth_shirt")), "not enough meso for the cloth shirt")
	s.meso = 250
	_expect(Sim.buy(s, _shop("potion")) == "" and s.bag.potion == Sim.START_POTIONS + 10, "potions are on sale")
	s.map = "town"
	s.hp = 1.0
	s.mp = 0.0
	var r := Sim.settle(s, 3600.0, 3600.0)
	_expect(r.kills == 0 and s.hp == Sim.max_hp(s) and s.mp == Sim.max_mp(s), "time in town earns nothing and refills HP/MP")
	_expect(Sim.kill_rate(s, "town").rate == 0.0, "town has no monsters")
	for id: String in Sim.MAPS:
		for mob: String in Sim.MAPS[id].mobs:
			_expect(Sim.MOBS.has(mob), "%s spawns a known monster %s" % [id, mob])


func _test_settlement_basics() -> void:
	var a := Sim.new_save(42, 5000.0)
	var b := Sim.new_save(42, 5000.0)
	var ra := Sim.settle(a, 7200.0, 12200.0)
	var rb := Sim.settle(b, 7200.0, 12200.0)
	_expect(ra == rb and a == b, "settlement is deterministic for the same save")
	_expect(a.saved_at == 12200.0 and a.seed != 42, "settlement stamps the save and advances the seed")
	_expect(Sim.settle(Sim.new_save(1, 0.0), 3 * 86400.0, 1.0).seconds == Sim.OFFLINE_CAP, "away time is capped at 24 h")
	_expect(Sim.settle(Sim.new_save(1, 0.0), 0.0, 1.0).kills == 0, "no time, no kills")


func _shop(key: String) -> int:
	for i in Sim.SHOP.size():
		if Sim.SHOP[i][0] == key:
			return i
	return -1


func _test_bag_gear_and_scrolls() -> void:
	var s := Sim.new_save(4, 0.0)
	s.lv = 5
	_expect(Sim.slots_used(s) == 1 and Sim.room_for(s, "potion") == 70 + 15 * Sim.STACK, "30 potions use one slot of 16")
	var g := Sim.gain(s, {"xp": 0, "meso": 0, "items": {"red_shell": 15 * Sim.STACK + 30}})
	_expect(s.bag.red_shell == 15 * Sim.STACK and g.lost.red_shell == 30 and Sim.room_for(s, "potion") == 70,
		"a full bag drops what doesn't fit")
	g = Sim.gain(s, {"xp": 0, "meso": 0, "items": {"cloth_cap": 1}})
	_expect(s.equip.hat.id == "cloth_cap" and Sim.armor(s) == Sim.ITEMS.cloth_cap.def and g.lost.is_empty(), "better gear is worn even with a full bag")
	_expect(Sim.sell_materials(s) == 15 * Sim.STACK * Sim.ITEMS.red_shell.sell and not s.bag.has("red_shell"), "materials sell to the shop")
	s.meso = 0
	_expect("不足" in Sim.expand_bag(s), "expanding the bag costs meso")
	s.meso = Sim.BAG_PRICE * 4
	_expect(Sim.expand_bag(s) == "" and s.bag_slots == Sim.BAG_START + Sim.BAG_STEP and Sim.bag_price(s) == Sim.BAG_PRICE * 3,
		"each expansion adds slots and the next costs 3×")
	s.bag_slots = Sim.BAG_MAX
	_expect(Sim.bag_price(s) == 0 and Sim.expand_bag(s) != "", "the bag stops at its cap")

	var hurt_bare := 0
	var hurt_armored := 0
	var rng := RandomNumberGenerator.new()
	var bare := Sim.new_save(4, 0.0)
	for i in 400:
		hurt_bare += Sim.mob_damage(bare, "dark_boar", rng)
		hurt_armored += Sim.mob_damage(s, "dark_boar", rng)
	_expect(hurt_bare - hurt_armored > 400 * Sim.ARMOR_FACTOR * Sim.armor(s) * 0.6, "armor takes ARMOR_FACTOR per point off each hit (%d vs %d)" % [hurt_bare, hurt_armored])

	rng.seed = 8
	s.bag.wscroll_60 = 30
	s.bag.ascroll_100 = 1
	_expect(Sim.scroll(s, "weapon", "ascroll_100", rng) != "success" and s.bag.ascroll_100 == 1, "armor scrolls don't fit weapons")
	_expect(Sim.scroll(s, "hat", "ascroll_100", rng) == "success" and Sim.armor(s) == Sim.ITEMS.cloth_cap.def + 1 and s.equip.hat.slots == 4, "a 100% scroll always lands")
	var wins := 0
	for i in 7:
		wins += 1 if Sim.scroll(s, "weapon", "wscroll_60", rng) == "success" else 0
	_expect(s.equip.weapon.slots == 0 and s.equip.weapon.plus == wins * 2 and s.bag.wscroll_60 == 23, "seven slots, +2 per success (%d)" % wins)
	_expect(Sim.watk(s) == 17 + wins * 2, "scrolled attack counts in damage")
	_expect(Sim.scroll(s, "weapon", "wscroll_60", rng) != "success" and s.bag.wscroll_60 == 23, "no slots left: the scroll is kept")

	# Shop gear is fixed; dropped gear rolls within ±12% (triangular), the rules use the rolled value.
	_expect(Sim.new_gear("broad_sword").stat == 42, "shop gear has the listed value")
	var rolls := {}
	for i in 2000:
		var piece: Dictionary = Sim.new_gear("broad_sword", rng)
		rolls[piece.stat] = rolls.get(piece.stat, 0) + 1
	var spread := roundi(42 * Sim.DROP_SPREAD)
	_expect(rolls.keys().min() == 42 - spread and rolls.keys().max() == 42 + spread, "drops roll 42 ± %d (%s)" % [spread, rolls])
	_expect(rolls[42] > rolls[42 + spread] * 3, "middle rolls are common, perfect rolls rare")
	var r := Sim.kill_rewards("dark_boar", rng)
	while not r.items.has("broad_sword"):
		r = Sim.kill_rewards("dark_boar", rng)
	_expect(r.gear.size() == 1 and r.gear[0].id == "broad_sword", "a gear drop comes as a rolled piece")

	# Equip from the bag (manual), restock in the shop.
	var hand := Sim.new_save(4, 0.0)
	hand.lv = 5
	hand.gear.append(Sim.new_gear("iron_sword"))
	_expect(Sim.equip_from_bag(hand, 0) == "" and Sim.weapon_id(hand) == "iron_sword" and hand.gear[0].id == "wood_sword",
		"tapping a bag piece wears it, the old one goes to the bag")
	hand.gear.append(Sim.new_gear("steel_blade"))
	_expect("Lv.12" in Sim.equip_from_bag(hand, 1), "can't wear gear above the level")
	hand.meso = 2000
	hand.restock = {"potion": 100, "blue_potion": 50}
	_expect(Sim.restock(hand, "potion") == 70 and hand.bag.potion == 100 and hand.meso == 2000 - 70 * Sim.POTION_PRICE, "restock fills red potions to the target")
	hand.meso = 1500
	_expect(Sim.restock(hand, "blue_potion") == 50 and hand.bag.blue_potion == 50 and hand.meso == 0, "and blue potions")
	hand.meso = 60
	hand.restock.potion = 200
	_expect(Sim.restock(hand, "potion") == 2 and hand.meso == 10, "restock stops when meso runs out")

	# Attack patterns.
	var heavies := 0
	for i in 2000:
		heavies += 1 if Sim.roll_heavy("axe_stump", rng) else 0
	_expect(absf(heavies / 2000.0 - Sim.HEAVY_CHANCE) < 0.04 and not Sim.roll_heavy("rot_shroom", rng), "heavy monsters wind up 30%% of attacks (%d)" % heavies)
	var sick := Sim.new_save(4, 0.0)
	sick.hp = 50.0
	Sim.add_poison(sick, "rot_shroom", 20)
	Sim.add_poison(sick, "dark_boar", 20)
	_expect(sick.poison.size() == 1, "only poisonous monsters poison")
	var lost := Sim.poison_tick(sick, 1.0) + Sim.poison_tick(sick, 5.0)
	_expect(is_equal_approx(lost, 10.0) and sick.poison.is_empty() and is_equal_approx(sick.hp, 40.0), "poison deals half the hit over 3 s")
	_expect(Sim.lead_time("water_spirit") > 0.3 and Sim.lead_time("spike_shroom") == 0.0, "ranged monsters shoot before the player arrives")


## Builds checked against the live rules, including a skilled warrior and a fighter with buffs. Each holds the best
## weapon its map drops: a lucky early drop (+40% damage) would swamp the comparison with noise.
func _builds() -> Array:
	var out := []
	out.append(["trail", Sim.new_save(9, 0.0)])
	var ridge := Sim.new_save(9, 0.0)
	ridge.merge({"map": "ridge", "lv": 5, "str": 28, "dex": 9}, true)
	_wear(ridge, ["iron_sword", "cloth_shirt"])
	out.append(["ridge", ridge])
	var warrior := Sim.new_save(9, 0.0)
	warrior.merge({"map": "ruins", "lv": 16, "str": 66, "dex": 15, "job": "warrior", "main": "power_strike",
		"skills": {"power_strike": 10, "iron_body": 5, "hp_boost": 5, "hp_recovery": 3}, "skill_auto": false}, true)
	_wear(warrior, ["broad_sword", "leather_cap", "leather_armor"])
	warrior.combo = ["power_strike", "", Sim.MAIN_SLOT]
	out.append(["ruins warrior", warrior])
	var mush := Sim.new_save(9, 0.0)
	mush.merge({"map": "mushwood", "lv": 12, "str": 45, "dex": 15, "job": "warrior", "main": "power_strike",
		"skills": {"power_strike": 6}, "skill_auto": false}, true)
	_wear(mush, ["steel_blade", "cloth_cap", "cloth_shirt"])
	out.insert(2, ["mushwood warrior", mush])
	var blue := warrior.duplicate(true)
	blue.bag.blue_potion = 100000
	out.append(["ruins warrior + blue", blue])
	var fighter := Sim.new_save(9, 0.0)
	fighter.merge({"map": "starfall", "lv": 30, "str": 136, "dex": 20, "job": "fighter", "main": "power_strike",
		"skills": {"power_strike": 20, "iron_body": 10, "hp_boost": 10, "hp_recovery": 10, "rage": 10, "blade_mastery": 10, "final_attack": 10},
		"skill_auto": false}, true)
	_wear(fighter, ["star_sword", "iron_helm", "iron_mail", "iron_boots"])
	fighter.skills.twin_slash = 4
	fighter.combo = ["power_strike", "", "twin_slash"]
	out.append(["starfall fighter", fighter])
	for b: Array in out:
		var s: Dictionary = b[1]
		s.bag.potion = 100000
		s.hp = float(Sim.max_hp(s))
		s.mp = float(Sim.max_mp(s))
	return out


func _wear(s: Dictionary, keys: Array) -> void:
	for key: Variant in keys:
		s.equip[Sim.ITEMS[key].kind] = Sim.new_gear(key)


## Closed form vs. a monster-by-monster simulation with the live rules (damage rolls, skills and MP, buffs,
## monster hits, regen, auto potions): the server shortcut must not drift. Several seeds: potions are noisy.
func _test_closed_form_matches_per_kill() -> void:
	for build: Array in _builds():
		var label: String = build[0]
		var base: Dictionary = build[1]
		var closed := base.duplicate(true)
		var k := Sim.kill_rate(closed, closed.map)
		var rep := Sim.settle(closed, 3600.0, 3600.0)
		var sum := {"kills": 0.0, "xp": 0.0, "potions": 0.0, "blues": 0.0, "lv": 0.0, "skill": 0.0}
		var seeds := [3, 11, 29, 41, 53, 67]
		var anyone_died := false
		for seed: int in seeds:
			var one := _per_kill_hour(base, seed)
			anyone_died = anyone_died or one.dead
			for key: Variant in sum:
				sum[key] += one[key] / float(seeds.size())
		var kill_gap: float = absf(rep.kills - sum.kills) / sum.kills
		var xp_gap: float = absf(rep.xp - sum.xp) / sum.xp
		print("%s 1h: closed %d kills / %d xp / %d potions / %d blue / skill %.0f%%, per-kill mean %.0f / %.0f / %.1f / %.1f / %.0f%% (gap %.1f%% / %.1f%%), lv %d vs %.1f" % [
			label, rep.kills, rep.xp, rep.potions, rep.blues, k.skill_share * 100, sum.kills, sum.xp, sum.potions, sum.blues, sum.skill * 100,
			kill_gap * 100, xp_gap * 100, closed.lv, sum.lv])
		_expect(kill_gap < 0.06 and xp_gap < 0.06, "%s: closed-form 1 h within 6%% of kill-by-kill" % label)
		_expect(absf(closed.lv - sum.lv) <= 1.0, "%s: same level after 1 h (±1)" % label)
		_expect(not anyone_died and not rep.died, "%s: nobody dies with plenty of potions" % label)
		# ponytail: when regen nearly cancels the damage (low levels) the reflected-walk model runs ~20% high; the
		# absolute error stays under 8 potions an hour (spec §3).
		_expect(absf(rep.potions - sum.potions) <= maxf(8.0, sum.potions * 0.15), "%s: potion use within 8 or 15%%" % label)
		_expect(absf(k.skill_share - sum.skill) < 0.1, "%s: skill share matches (MP-limited)" % label)
		_expect(absf(rep.blues - sum.blues) <= maxf(4.0, sum.blues * 0.15), "%s: blue potion use within 15%%" % label)


func _test_death_and_potions() -> void:
	# Running dry on a hard map kills the character partway; a dead character earns nothing until revived.
	var dry := Sim.new_save(3, 0.0)
	dry.merge({"map": "ridge", "lv": 5, "str": 28, "dex": 9}, true)
	dry.hp = float(Sim.max_hp(dry))
	dry.bag.potion = 2
	var dry_rep := Sim.settle(dry, 3600.0, 3600.0)
	print("dry ridge: died %s after %.0f s, %d kills" % [dry_rep.died, dry_rep.died_after, dry_rep.kills])
	_expect(dry_rep.died and dry.dead and dry.hp == 0.0 and dry_rep.potions >= 2, "out of potions on a hard map: drinks both, then dies offline")
	_expect(dry_rep.died_after > 0.0 and dry_rep.died_after < 3600.0, "death time lands inside the away window")
	_expect(Sim.settle(dry, 3600.0, 7200.0).kills == 0, "a dead character earns nothing offline")
	Sim.revive(dry)
	_expect(not dry.dead and dry.hp == Sim.max_hp(dry), "revive restores full HP")

	# Blue potions run out partway: skills drop back to MP regen, the rest of the time still pays.
	var thin: Dictionary = _builds()[4][1].duplicate(true)
	thin.bag.blue_potion = 50
	var thin_rep := Sim.settle(thin, 3600.0, 3600.0)
	_expect(thin_rep.blues >= 50 and thin.bag.blue_potion == 0 and thin_rep.kills > 0, "50 blue potions run out inside the hour (%d kills, %d drunk)" % [thin_rep.kills, thin_rep.blues])

	var hurt := Sim.new_save(1, 0.0)
	hurt.hp = 15.0
	_expect(Sim.auto_potion(hurt) == 35 and hurt.bag.potion == Sim.START_POTIONS - 1, "auto potion below 40%% heals up to max")
	_expect(Sim.auto_potion(hurt) == 0, "no potion above the threshold")
	hurt.xp = 10
	_expect(Sim.take_damage(hurt, 999) and hurt.dead and hurt.xp == 10 - roundi(Sim.xp_to_next(1) * Sim.DEATH_XP_LOSS), "death costs 10%% of the level's xp")
	hurt.meso = 60
	_expect(Sim.buy_potions(hurt, 2) and hurt.meso == 10 and not Sim.buy_potions(hurt, 1), "potions cost 25 meso")


## One hour, monster by monster, with the live rules: walk (regen ticks), then attack every interval (skill when
## MP allows, final attack, buffs recasting through tick()), monster hits at a random phase, auto potions.
func _per_kill_hour(base: Dictionary, seed: int) -> Dictionary:
	var s := base.duplicate(true)
	var map_id: String = s.map
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var t := 0.0
	var kills := 0
	var xp := 0
	var potions := 0
	var blues := 0
	var swings := 0
	var skilled := 0
	var slot := 0
	var bag := []
	var spawns: Dictionary = Sim.MAPS[map_id].mobs
	for id: String in spawns:
		for i: int in spawns[id]:
			bag.append(id)
	while true:
		var id: String = bag[rng.randi() % bag.size()]
		Sim.tick(s, Sim.MAPS[map_id].walk)
		potions += 1 if Sim.poison_tick(s, Sim.MAPS[map_id].walk) > 0.0 and Sim.auto_potion(s) > 0 else 0
		t += Sim.MAPS[map_id].walk
		var hp: int = Sim.MOBS[id].hp
		# A ranged monster gets its lead time of shots in while the player walks the last stretch.
		var phase: float = rng.randf() + Sim.lead_time(id, Sim.attack_reach(s)) / Sim.MOBS[id].atk
		while phase >= 1.0:
			phase -= 1.0
			potions += _mob_swing(s, id, rng)
		while hp > 0:
			blues += 1 if Sim.auto_mana(s, slot) > 0 else 0
			var a := Sim.attack(s, id, rng, slot)
			var interval: float = a.interval
			slot = (slot + 1) % Combo.STEP_COUNT
			swings += 1
			skilled += 1 if a.skill != "" else 0
			for h: Variant in a.hits:
				hp -= h.dmg
			phase += interval / Sim.MOBS[id].atk
			while phase >= 1.0:
				phase -= 1.0
				potions += _mob_swing(s, id, rng)
			Sim.tick(s, interval)
			potions += 1 if Sim.poison_tick(s, interval) > 0.0 and Sim.auto_potion(s) > 0 else 0
			t += interval
		if t > 3600.0:
			break
		var r := Sim.kill_rewards(id, rng, s)
		Sim.gain(s, r)
		kills += 1
		xp += r.xp
	return {"kills": kills, "xp": xp, "potions": potions, "blues": blues, "lv": s.lv, "dead": s.dead, "skill": float(skilled) / swings}


## One monster attack with its pattern (heavy roll, poison stack). Returns 1 when an auto potion was drunk.
func _mob_swing(s: Dictionary, id: String, rng: RandomNumberGenerator) -> int:
	var dmg := Sim.mob_damage(s, id, rng, Sim.roll_heavy(id, rng))
	Sim.take_damage(s, dmg)
	Sim.add_poison(s, id, dmg)
	return 1 if Sim.auto_potion(s) > 0 else 0
