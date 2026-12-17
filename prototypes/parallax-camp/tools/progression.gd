extends SceneTree
## A typical player, played forward with the closed form. Hunts the best unlocked map (by xp/hour) and comes
## back to town every CHECK seconds: takes warrior at Lv.10 and fighter at Lv.30, sells materials and spare
## gear, buys potions for the next stretch, upgrades gear, expands the bag when it costs under half its meso, and spends what
## is left on scrolls while saving for the next weapon. Pays for every potion (spec §4.9: meso stays tight).
## Used two ways:
##   godot --headless --path . --script res://tools/progression.gd      prints pace and the meso budget
##   preload + build_for(map_id)                                         a realistic build for that map (tests,
##                                                                       tools/calibrate_walk.gd)

const Sim = preload("res://scripts/idle_sim.gd")
const STEP := 600.0
const CHECK := 7200.0  # how often the player opens the game (hourly during the first EARLY seconds)
const EARLY := 6 * 3600.0


func _initialize() -> void:
	var s := Sim.new_save(1, 0.0)
	var t := 0.0
	var book := _book()
	var marks := {}
	var path := []
	while t < 5.0 * 86400.0 and s.lv < 32:
		step(s, t, book)
		t += STEP
		if not path or path[-1][1] != s.map:
			path.append([roundi(t / 60.0), s.map, s.lv])
		for lv: int in [5, 10, 15, 20, 22, 25, 30]:
			if s.lv >= lv and not marks.has(lv):
				marks[lv] = "%.1f h" % (t / 3600.0)
				print("Lv.%d at %.1f h: meso %d, %s, bag %d, spent %s" % [lv, t / 3600.0, s.meso, _gear(s), s.bag_slots, book.spent])
	print("time to level: ", marks)
	print("maps (minute, map, lv): ", path)
	print("earned: ", book.earned)
	print("spent: ", book.spent)
	print("gear first bought/worn (h): ", book.got)
	print("final: lv %d %s, str %d dex %d, meso %d, %s" % [s.lv, s.job, s.str, s.dex, s.meso, _gear(s)])
	quit()


static func _book() -> Dictionary:
	return {"earned": {"drops": 0, "materials": 0, "gear": 0}, "spent": {"potion": 0, "blue": 0, "gear": 0, "scroll": 0, "bag": 0},
		"got": {}, "lost": 0, "last_visit": -CHECK}


static func _gear(s: Dictionary) -> String:
	var parts := []
	for slot: String in Sim.EQUIP_SLOTS:
		if s.equip.has(slot):
			parts.append("%s+%d" % [Sim.ITEMS[s.equip[slot].id].name, s.equip[slot].plus])
	return " ".join(parts)


## STEP seconds of play; a town visit first when CHECK seconds have passed.
static func step(s: Dictionary, t: float, book: Dictionary) -> void:
	if t - book.last_visit >= (CHECK / 2.0 if t < EARLY else CHECK):
		book.last_visit = t
		visit(s, t, book)
	var best := "trail"
	for id: String in Sim.MAPS:
		if s.lv >= Sim.MAPS[id].min_lv and not Sim.MAPS[id].mobs.is_empty() and Sim.xp_rate(s, id) > Sim.xp_rate(s, best):
			best = id
	s.map = best
	s.saved_at = t
	var r := Sim.settle(s, STEP, t + STEP)
	book.earned.drops += r.meso
	for key: Variant in r.lost:
		book.lost += r.lost[key]
	for slot: Variant in s.equip:
		if not book.got.has(s.equip[slot].id):
			book.got[s.equip[slot].id] = snappedf(t / 3600.0, 0.1)
	if s.dead:
		Sim.revive(s)


static func visit(s: Dictionary, t: float, book: Dictionary) -> void:
	for o: Variant in Sim.job_options(s):
		if o.ok:
			Sim.advance(s, o.job)
			break
	book.earned.materials += Sim.sell_materials(s)
	while not s.gear.is_empty():
		book.earned.gear += Sim.sell_gear(s, 0)
	_buy_potions(s, book)
	# Gear: the strongest affordable piece per slot, weapon first.
	for slot: String in Sim.EQUIP_SLOTS:
		for i in range(Sim.SHOP.size() - 1, -1, -1):
			var row: Array = Sim.SHOP[i]
			if Sim.ITEMS[row[0]].kind == slot and Sim.gear_power(Sim.new_gear(row[0])) > Sim.gear_power(s.equip.get(slot, {"stat": 0, "plus": -999})) \
					and Sim.buy(s, i) == "":
				book.spent.gear += row[2]
				break
	if Sim.bag_price(s) > 0 and Sim.bag_price(s) <= s.meso / 2 and Sim.expand_bag(s) == "":
		book.spent.bag += Sim.bag_price(s) / 3
	book.lost = 0
	# Scrolls with what is left after saving for the next weapon within reach (req ≤ lv + 3).
	var save_for := 0
	for row: Array in Sim.SHOP:
		var item: Dictionary = Sim.ITEMS[row[0]]
		if item.kind == "weapon" and item.req <= s.lv + 3 and item.watk > Sim.ITEMS[Sim.weapon_id(s)].watk:
			save_for = row[2]
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(t)
	for slot: String in Sim.EQUIP_SLOTS:
		var key := "wscroll_60" if slot == "weapon" else "ascroll_60"
		var index := Sim.SHOP.find(Sim.SHOP.filter(func(r: Variant) -> bool: return r[0] == key)[0])
		while s.equip.has(slot) and s.equip[slot].slots > 0 and s.meso - Sim.SHOP[index][2] > save_for:
			Sim.buy(s, index)
			book.spent.scroll += Sim.SHOP[index][2]
			Sim.scroll(s, slot, key, rng)


## Enough red (and, once skills cost MP, blue) potions for the next visit plus a third, as far as meso and the
## bag allow.
static func _buy_potions(s: Dictionary, book: Dictionary) -> void:
	var map: String = s.map if not Sim.MAPS[s.map].mobs.is_empty() else "trail"
	var k := Sim.kill_rate(s, map)
	var red: int = ceili(k.rate * k.hp_per_kill * CHECK * 1.33 / Sim.POTION_HEAL) - s.bag.get("potion", 0)
	var held: int = s.bag.get("blue_potion", 0)
	s.bag.blue_potion = 1  # as if the player had some: how many would skills burn?
	var blue: int = ceili(Sim.kill_rate(s, map).blue_per_kill * k.rate * CHECK * 1.33) - held
	s.bag.blue_potion = held
	while red > 0 and Sim.buy(s, 0) == "":
		red -= 10
		book.spent.potion += Sim.SHOP[0][2]
	while blue > 0 and s.meso > Sim.SHOP[1][2] * 4 and Sim.buy(s, 1) == "":
		blue -= 10
		book.spent.blue += Sim.SHOP[1][2]


## A build that reached this map's level + 2 the usual way, standing on that map with full HP/MP.
static func build_for(map_id: String) -> Dictionary:
	var s := Sim.new_save(1, 0.0)
	var target: int = Sim.MAPS[map_id].min_lv + 2
	var t := 0.0
	var book := _book()
	while s.lv < target:
		step(s, t, book)
		t += STEP
	s.map = map_id
	s.bag.potion = 100000
	s.hp = float(Sim.max_hp(s))
	s.mp = float(Sim.max_mp(s))
	s.dead = false
	return s
