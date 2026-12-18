extends "res://addons/proto_kit/test_kit.gd"
## L1: pure formulas and the combat clock. No scene tree.

const Rules = preload("res://scripts/combat_rules.gd")
const Clock = preload("res://scripts/combat_clock.gd")


func _init() -> void:
	var cfg := CombatConfig.new()

	var cable := Rules.Swing.new()
	var initial := Vector2(100, 0)
	cable.attach(Vector2.ZERO)
	var travel := cable.advance(initial, Vector2(0, 500), 0.06, false, cfg)
	var swung := initial + travel
	_expect(absf(swung.length() - 100.0) < 0.001 and travel.x < 0.0, "taut line bends motion at constant radius")
	_expect(absf(cable.velocity.dot(swung.normalized())) < 0.01, "velocity remains tangent")
	_expect(is_equal_approx(cable.velocity.length(), 500.0), "tension alone cannot add speed")
	var boosted := Rules.Swing.new()
	boosted.attach(Vector2.ZERO)
	boosted.advance(initial, Vector2(0, 500), 0.06, true, cfg)
	_expect(boosted.velocity.length() > 500.0 and boosted.turned > cable.turned, "gas increases tangential speed")
	var released := swung + cable.advance(swung, cable.velocity, 0.12, false, cfg)
	var exit_v := cable.velocity
	_expect(cable.point == Vector2.INF and is_equal_approx(exit_v.angle(), PI/2 + deg_to_rad(cfg.release_angle_deg)), "release keeps arc tangent")
	_expect(cable.advance(released, exit_v, 0.05, false, cfg).is_equal_approx(exit_v * 0.05), "coast after release")

	# Launch mapping: drag vector is anchor - pointer, so dragging left launches right.
	var right := Rules.launch_velocity(Vector2(100, 0), cfg)
	_expect(right.x > 0.0 and is_zero_approx(right.y), "drag left launches right")
	_expect(Rules.launch_velocity(Vector2(cfg.drag_dead_zone, 0), cfg) == Vector2.ZERO, "dead zone cancels")
	var last := 0.0
	var monotonic := true
	for d: float in [11.0, 30.0, 60.0, 100.0, 149.0, 150.0, 400.0]:
		var s := Rules.launch_velocity(Vector2(0, d), cfg).length()
		monotonic = monotonic and s >= last
		last = s
	_expect(monotonic, "drag length maps monotonically to speed")
	_expect(is_equal_approx(last, cfg.max_launch_speed), "overdrag clamps to max speed")
	_expect(Rules.launch_velocity(Vector2(0, 10.5), cfg).length() >= cfg.min_launch_speed, "just past dead zone >= min speed")

	# Reflection: tangential kept, normal reversed, restitution applied, only when moving into surface.
	var v := Vector2(300, -400)
	var r := Rules.reflect(v, Vector2(0, 1), cfg.wall_restitution, cfg.speed_cap)
	_expect(r.is_equal_approx(Vector2(300, 400) * cfg.wall_restitution), "wall reflection mirrors normal component")
	_expect(Rules.reflect(Vector2(300, 400), Vector2(0, 1), 0.92, 1400) == Vector2(300, 400), "moving away is not reflected")
	_expect(Rules.reflect(Vector2(0, -1390), Vector2(0, 1), 1.08, 1400).length() <= 1400.001, "bumper boost respects speed cap")

	# Swept hit: fast traversal of a thin target registers; misses and start-inside behave.
	var t := Rules.sweep_hit(Vector2.ZERO, Vector2(1000, 0), Vector2(500, 2), 3.0)
	_expect(t > 0.49 and t < 0.5, "thin target hit mid-segment (t=%.3f)" % t)
	_expect(Rules.sweep_hit(Vector2.ZERO, Vector2(1000, 0), Vector2(500, 10), 3.0) < 0.0, "passing wide misses")
	_expect(Rules.sweep_hit(Vector2.ZERO, Vector2(10, 0), Vector2(500, 0), 3.0) < 0.0, "target beyond segment end misses")
	_expect(Rules.sweep_hit(Vector2(1, 0), Vector2(100, 0), Vector2.ZERO, 3.0) == 0.0, "start inside hits at t=0")

	# Damage: a titan (30 HP) never dies to one hit from a launch, but two fast hits kill it.
	var titan_hp := 30.0
	_expect(Rules.damage(cfg.max_launch_speed, cfg) < titan_hp, "max launch does not one-shot a titan")
	_expect(Rules.damage(cfg.max_launch_speed, cfg) * 2.0 >= titan_hp, "two max-speed hits kill a titan")
	_expect(Rules.damage(cfg.min_launch_speed, cfg) > 0.0 and Rules.damage(cfg.min_launch_speed, cfg) < Rules.damage(cfg.max_launch_speed, cfg), "faster hits deal more damage")
	_expect(is_equal_approx(Rules.damage(5000, cfg), cfg.base_damage * 2.0), "speed multiplier capped at 2x")

	# Damping is frame-rate independent.
	var a := Rules.damp(Vector2(1000, 0), cfg.damping, 1.0)
	var b := Vector2(1000, 0)
	for i: int in 60:
		b = Rules.damp(b, cfg.damping, 1.0 / 60.0)
	_expect(a.is_equal_approx(b), "damping independent of step size")

	_clock_tests(cfg)
	_armory_tests()
	_finish("RULES")


## Equipment without the save file: merging, equipping, stats, drop rarity odds.
func _armory_tests() -> void:
	const Armory := preload("res://scripts/armory.gd")
	var a := Armory.new()
	a.add(&"goggles", 0, 2)
	_expect(not a.merge(&"goggles", 0) and a.count(&"goggles", 0) == 2, "two copies cannot merge")
	a.add(&"goggles", 0)
	_expect(a.merge(&"goggles", 0) and a.count(&"goggles", 0) == 0 and a.count(&"goggles", 1) == 1, "three N merge into one R")
	a.add(&"goggles", 3, 3)
	_expect(not a.can_merge(&"goggles", 3), "UR is the top rarity")
	_expect(a.equip(&"goggles", 1) and a.count(&"goggles", 1) == 0 and a.equipped[&"head"].rarity == 1, "equipping moves the item into its slot")
	a.add(&"helm", 0)
	_expect(a.equip(&"helm", 0) and a.count(&"goggles", 1) == 1 and a.equipped[&"head"].id == &"helm", "equipping the same slot returns the old item to the backpack")
	_expect(not a.equip(&"bandana", 0), "cannot equip an item you do not have")
	a.unequip(&"head")
	_expect(not a.equipped.has(&"head") and a.count(&"helm", 0) == 1, "unequip returns the item")
	a.add(&"twin_blades", 2)
	a.equip(&"twin_blades", 2)
	a.add(&"long_sword", 0)
	_expect(is_equal_approx(a.stat(&"damage"), 0.05 * 3.5), "SR twin blades: damage +17.5%")
	a.add(&"goggles", 1)
	a.equip(&"goggles", 1)
	_expect(is_equal_approx(a.stat(&"reach"), 3.0), "only equipped items count toward a stat")
	_expect(Armory.describe(&"twin_blades", 2) == "傷害 +17.5%" and Armory.describe(&"leather", 1) == "最大血量 +1", "stat text")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tally := [0, 0, 0, 0]
	var rarities: RefCounted = Armory.rarity_bag()
	var items: RefCounted = Armory.item_bag()
	var seen := {}
	for i: int in 400:
		var drop: Dictionary = Armory.roll(rng, items, rarities)
		tally[drop.rarity] += 1
		if i < Armory.ITEMS.size():
			seen[drop.id] = true
	_expect(tally == [300, 80, 18, 2], "rarity bag pays exactly N/R/SR/UR per 200 drops %s" % [tally])
	_expect(seen.size() == Armory.ITEMS.size(), "item bag hands out every item once before repeating")
	var LootBag: Variant = preload("res://scripts/loot_bag.gd")
	for p: Variant in [0.04, 0.12, 0.3, 0.36, 0.5]:
		var bag: RefCounted = LootBag.chance(p)
		var size: int = bag.counts[true] + bag.counts[false]
		var hits := 0
		for i: Variant in size * 3:
			hits += int(bag.draw(rng))
		_expect(hits == bag.counts[true] * 3 and absf(float(bag.counts[true]) / size - p) <= p * 0.02,
			"chance bag %.2f: %d/%d per refill, never more" % [p, bag.counts[true], size])


func _clock_tests(cfg: CombatConfig) -> void:
	var clock := Clock.new()
	clock.cfg = cfg
	var dt := 1.0 / 60.0
	_expect(is_equal_approx(clock.tick(dt), dt), "normal combat time")
	clock.aiming = true
	_expect(is_equal_approx(clock.tick(dt), dt * cfg.aim_time_scale), "aiming slows combat time")
	clock.aiming = false
	clock.hit_stop(0.05)
	clock.hit_stop(0.02)
	_expect(is_equal_approx(clock.hit_stop_left, 0.05), "simultaneous hit-stops coalesce to the longest")
	clock.hit_stop(10.0)
	_expect(clock.hit_stop_left <= cfg.hit_stop_max, "hit-stop capped")
	var frozen := 0
	while clock.tick(dt) == 0.0 and frozen < 100:
		frozen += 1
	_expect(frozen > 0 and frozen <= ceili(cfg.hit_stop_max / dt), "hit-stop ends on real time (%d frozen ticks)" % frozen)
	clock.hit_stop(0.05)
	_expect(clock.hit_stop_left == 0.0, "cooldown blocks an immediate re-freeze")
	clock.paused = true
	clock.aiming = true
	_expect(clock.tick(dt) == 0.0, "pause wins over aiming")
	clock.focus_left = clock.focus_seconds
	clock.tick(dt)
	_expect(clock.focus_left == clock.focus_seconds, "pause preserves the full focus interval")
	clock.paused = false
	clock.aiming = false
	clock.slow_motion(0.1, 0.1)
	_expect(is_equal_approx(clock.tick(dt), dt * 0.1), "stronger spin cut-in wins")
	for i: int in 8:
		clock.tick(dt)
	_expect(is_equal_approx(clock.tick(dt), dt * clock.focus_scale), "focus resumes after spin")
	for i: int in 30:
		clock.tick(dt)
	_expect(is_equal_approx(clock.tick(dt), dt), "focus eases back to normal speed")
	clock.free()
