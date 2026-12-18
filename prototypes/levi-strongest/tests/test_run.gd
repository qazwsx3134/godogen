extends "res://addons/proto_kit/test_kit.gd"
## L2: run flow (docs/chapter-flow.md): stages, run EXP and the three-choice draft, the angel, the gate, revive, the
## boss, results and account EXP, the hub (stamina, chapters, tabs), plus the 2026-12-08 combat rules (enemy attacks,
## carried-over gas and blades, drops, spin, pursuit, air turn, abnormal / armored titans, talents and gear saves).

const MAIN := "res://scenes/main.tscn"
const HUB := "res://scenes/hub.tscn"
const SPAWN := Vector2(270, 880)
const MainScript = preload("res://scripts/main.gd")
const Talents = preload("res://scripts/talents.gd")
const Armory = preload("res://scripts/armory.gd")
const Profile = preload("res://scripts/profile.gd")
const Chapters = preload("res://scripts/chapters.gd")
const SAVE := "user://test_run_talents.json"
const GEAR_SAVE := "user://test_run_armory.json"
const PROFILE_SAVE := "user://test_run_profile.json"

var main: Node2D
var levi: CharacterBody2D


func _init() -> void:
	Talents.save_path = SAVE  # never touch the player's real saves
	Armory.save_path = GEAR_SAVE
	Profile.save_path = PROFILE_SAVE
	MainScript.autostart = false
	MainScript.view_3d = false
	_wipe_save()
	_run.call_deferred()


func _wipe_save() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".old"]:
		for path: String in [SAVE, GEAR_SAVE, PROFILE_SAVE]:
			DirAccess.remove_absolute(path + suffix)


func _run() -> void:
	root.size = Vector2i(540, 960)
	if "--loot-audio" in OS.get_cmdline_user_args():
		await _test_combat_audio()
		await _test_drops()
		await _test_gear()
		await _test_stage_clear_auto_advance()
		await _test_boss()
		await _test_enemy_attack()
		await _test_view_3d()
		_wipe_save()
		_finish("LOOT AUDIO")
		return
	await _test_stage_one()
	await _test_pending_keeps_stage()
	await _test_titan_freed_while_paused()
	await _test_stage_clear_auto_advance()
	await _test_angel()
	await _test_enemy_attack()
	await _test_titan_shapes()
	await _test_giant_variation()
	await _test_aim_slows_enemies()
	await _test_revive_and_defeat()
	await _test_boss()
	await _test_resources()
	await _test_combat_audio()
	await _test_drops()
	await _test_pursuit()
	await _test_spin()
	await _test_nape_critical()
	await _test_titan_turning()
	await _test_surface_cracks()
	await _test_air_turn()
	await _test_abnormal()
	await _test_armored()
	await _test_talent_save()
	await _test_profile()
	await _test_gear()
	await _test_hub()
	await _test_large_chapter_fields()
	await _test_iso_view()
	await _test_view_3d()
	await _test_levi_h3d()
	_wipe_save()
	_finish("RUN")


func _fresh(start := true) -> void:
	if main:
		main.queue_free()
		await _frames(2)
	_wipe_save()
	MainScript.chapter = 0
	main = (load(MAIN) as PackedScene).instantiate()
	main.run_seed = 1234
	root.add_child(main)
	current_scene = main
	await _frames(1)
	levi = main.player
	if start:
		main.begin_run()
		await physics_frame


func _ticks(n: int) -> void:
	for i: Variant in n:
		await physics_frame


func _kill_all() -> void:
	for t: Variant in main.wave.titans:
		t.take_hit(9999.0)


func _test_stage_one() -> void:
	await _fresh(false)
	_expect(main.state == main.Run.READY and levi.state == levi.State.DISABLED, "nothing runs before begin_run")
	main.begin_run()
	await physics_frame
	_expect(main.state == main.Run.STAGE_ACTIVE and main.stage == 1, "a run starts on stage 1")
	var def: WaveDefinition = Chapters.stage(0, 1)
	_expect(main.wave.titans.size() == def.normal and def.normal == 4, "stage 1 spawns its 4 titans")
	_expect(main.hud.get_node("%StageLabel").text.ends_with("1／10"), "the HUD shows the stage (%s)" % main.hud.get_node("%StageLabel").text)
	var safe := true
	for t: Variant in main.wave.titans:
		safe = safe and t.position.distance_to(SPAWN) >= main.config.spawn_safety_radius
		for b: Node2D in main.bumpers.get_children():
			safe = safe and t.position.distance_to(b.global_position) > b.radius() + t.radius
	_expect(safe, "spawns keep clear of Levi and the trees")
	_expect(not main.gate.visible, "the gate is closed while titans remain")
	_expect(Chapters.is_boss(0, 10) and not Chapters.is_boss(0, 9) and Chapters.stage(0, 5).armored == 2, "chapter 1: elite stage 5, boss stage 10")


func _test_pending_keeps_stage() -> void:
	await _fresh()
	main.wave.pending.append(&"normal")
	main.wave._spawn_left = 999.0
	_kill_all()
	await physics_frame
	_expect(not main.wave.cleared() and main.state == main.Run.STAGE_ACTIVE, "no titans alive but a pending spawn: stage stays active")


## A titan killed right before a pause frees itself during the pause (its _process keeps running, the wave tick does
## not). Resuming must drop it from the shared list instead of reading the freed body ("previously freed" in tick).
func _test_titan_freed_while_paused() -> void:
	await _fresh()
	var victim: Node2D = main.wave.titans[0]
	victim.take_hit(9999.0)
	main.set_paused(true)
	var victim_ref: WeakRef = weakref(victim)  # a lambda capturing the node itself errors once it is freed
	await _until(func() -> bool: return victim_ref.get_ref() == null, "the killed titan frees itself while paused")
	main.set_paused(false)
	await _ticks(2)
	_expect(main.wave.titans.all(func(t: Variant) -> bool: return is_instance_valid(t)), "resuming drops the freed titan from the list")
	_expect(is_same(levi.titans, main.wave.titans), "Levi still shares the wave's list")


## Clear -> bank EXP -> level-up draft (game paused, no launches) -> gate -> fly in -> stage 2.
func _test_stage_clear_auto_advance() -> void:
	await _fresh()
	main.hp = 3
	main.stage_exp = 4  # exactly one run level
	_kill_all()
	await physics_frame
	_expect(main.state == main.Run.SKILL_CHOICE and main.hud.choice_panel.visible, "clearing with a full EXP bar opens the draft")
	_expect(main.hp == 3, "stages do not heal")
	_expect(main.build.run.level == 2 and main.build.run.exp == 0, "stage EXP is banked into a run level")
	var cards: Array = main.hud.get_node("%Cards").get_children()
	_expect(cards.size() == 3, "the draft offers three skills")
	await _drag(SPAWN, SPAWN + Vector2(0, 100), 0.05)
	_expect(levi.shot_id == 0, "no shot under the draft")
	var first: Button = cards[0]
	var picked: String = first.id
	await _press(first)
	_expect(main.build.run.rank(picked) == 1, "pressing a card takes that skill (%s)" % picked)
	_expect(main.state == main.Run.STAGE_CLEAR and not main.gate.visible and levi.state == levi.State.DISABLED, "after the draft no gate or launch is required")
	main._on_choice(picked)
	_expect(main.build.run.rank(picked) == 1, "a stale second pick is ignored")
	main.set_paused(true)
	await _ticks(36)
	_expect(main.stage == 1, "pause freezes the transition")
	main.set_paused(false)
	await _until(func() -> bool: return main.stage == 2, "automatic stage advance", 3.0)
	_expect(main.state == main.Run.STAGE_ACTIVE and levi.global_position == SPAWN and not main.gate.visible, "stage 2 starts at the spawn point, gate closed")
	_expect(not levi.anchored and levi.hook_target == null and levi.hook_wait == 0.0, "stage entry releases the previous grapple")
	for cable: Variant in main.feedback._cables:
		_expect(cable.get_point_count() == 0, "no cable spans the gate and the new spawn")


func _test_angel() -> void:
	await _fresh()
	main._start_stage(2)
	main.hp = 1
	_kill_all()
	await physics_frame
	_expect(main.state == main.Run.SKILL_CHOICE and main.hud.get_node("%ChoiceHeader").text.begins_with("天使"), "stage 2 ends with the angel")
	var cards: Array = main.hud.get_node("%Cards").get_children()
	_expect(cards.size() == 2 and cards[0].id == "angel_heal", "the angel offers a heal and one skill")
	await _press(cards[0])
	_expect(main.hp == 1 + main.config.angel_heal and main.state == main.Run.STAGE_CLEAR, "the heal restores hearts, then the stage advances")
	await _until(func() -> bool: return main.stage == 3, "angel reward triggers next wave")


func _test_enemy_attack() -> void:
	await _fresh()
	main.wave.clear_all()
	main.wave.frozen = false
	var titan: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(45, 0))
	main.wave.pending.append(&"normal")
	main.wave._spawn_left = 999.0  # no extra spawns during this test
	var hp: int = main.hp
	var telegraphed := false
	for i: int in 150:  # 2.5 s: 1 s grace + 0.6 s wind-up
		await physics_frame
		telegraphed = telegraphed or titan.act == titan.Act.WINDUP
	_expect(telegraphed, "the attack is telegraphed before it lands")
	_expect(main.hp == hp - 1, "a telegraphed contact attack costs 1 HP (hp %d)" % main.hp)
	_expect(main.invulnerable_left > 0.0, "taking damage grants invulnerability")
	titan.act = titan.Act.WINDUP
	titan.act_left = 0.01
	await _ticks(2)
	_expect(main.hp == hp - 1, "no damage while invulnerable")
	main.invulnerable_left = 0.0
	_mouse(SPAWN, true)
	await _frames(1)
	titan.act = titan.Act.WINDUP
	titan.act_left = 0.001
	await _ticks(3)
	_mouse(SPAWN, false)
	await _frames(1)
	_expect(main.hp == hp - 1, "no damage while aiming")


func _test_titan_shapes() -> void:
	await _fresh()
	main.wave.clear_all()
	var origin := SPAWN + Vector2.UP * 140.0
	for kind: Variant in [&"normal", &"abnormal", &"armored"]:
		var t: Node2D = main.wave.spawn_at(kind, origin)
		var hits: Array[int] = []
		t.attack_struck.connect(func(source: Node2D) -> void: hits.append(source.id))
		var target := origin + Vector2.DOWN * 45.0
		t.tick(main.config.spawn_grace + 0.01, target)
		t.tick(0.01, target)
		_expect(t.act == t.Act.WINDUP and t.attack_contains(target), "%s telegraphs the target" % kind)
		_expect(t.attack_contains(origin + Vector2(37, 30)) == (kind != &"abnormal"), "line can be sidestepped: %s" % kind)
		_expect(t.attack_contains(origin + Vector2.UP * 45) == (kind == &"armored"), "stomp hits behind: %s" % kind)
		_expect(t.attack_contains(origin + Vector2.DOWN * 95) == (kind == &"abnormal"), "only the line reaches far: %s" % kind)
		t.tick(t.windup_time() - 0.01, origin + Vector2.LEFT * 45)
		_expect(hits.is_empty() and t.facing.is_equal_approx(Vector2.DOWN), "locked telegraph waits: %s" % kind)
		t.tick(0.02, target)
		t.tick(0.02, target)
		_expect(hits == [t.id] and t.act == t.Act.RECOVER, "single strike then recovery: %s" % kind)


func _test_giant_variation() -> void:
	await _fresh()
	main.wave.clear_all()
	var origin := Vector2(840, 1260)
	# Complete the current draw bag before sampling full sets.
	while not main.wave._skins.is_empty():
		main.wave.spawn_at(&"normal", origin)
	for kind: Variant in [&"normal", &"abnormal", &"armored"]:
		var skins := {}
		var bands := {}
		for i: int in 3:
			var titan: Variant = main.wave.spawn_at(kind, origin)
			skins[titan.skin_key] = true
			bands[floori((titan.visual_height - 7.0) / 1.75)] = true
			_expect(titan.visual_height >= 7.0 and titan.visual_height <= 11.5, "height in range")
		_expect(skins.size() == 3 and bands.size() == 3, "three faces and heights for " + kind)
	var odd: Variant = main.wave.spawn_at(&"abnormal", origin)
	var target := origin + Vector2.DOWN * 540.0
	odd.tick(main.config.spawn_grace + 0.01, target)
	var peak := 0.0
	var left := false
	var right := false
	for i: int in 90:
		odd.tick(1.0 / 60.0, target)
		peak = maxf(peak, odd.walk_speed)
		left = left or odd.dash_lean < -0.8
		right = right or odd.dash_lean > 0.8
	_expect(left and right and peak > main.config.normal_speed * 3.0, "abnormal bursts alternate flanks")
	_expect(odd.position.distance_to(target) < 500.0, "pursuit works outside chapter one")


func _test_aim_slows_enemies() -> void:
	await _fresh()
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	main.wave.frozen = false
	main.wave._spawn_left = 999.0
	var titan: Node2D = main.wave.spawn_at(&"normal", Vector2(270, 300))
	titan._grace = 0.0
	var start: Vector2 = titan.position
	await _ticks(30)
	var normal_move := titan.position.distance_to(start)
	_mouse(SPAWN, true)
	await _frames(1)
	start = titan.position
	await _ticks(30)
	var aim_move := titan.position.distance_to(start)
	_mouse(SPAWN, false)
	await _frames(1)
	_expect(normal_move > 5.0 and absf(aim_move / normal_move - main.config.aim_time_scale) < 0.03,
		"aiming slows titans to the aim time scale (%.2f vs %.2f px)" % [aim_move, normal_move])


## Zero HP: one free revive; the second death ends the run. Zero HP also wins over a clear in the same tick.
func _test_revive_and_defeat() -> void:
	await _fresh()
	main.hp = 0
	_kill_all()
	main._evaluate()
	_expect(main.state == main.Run.REVIVE and main.hud.revive_panel.visible, "zero HP offers a revive, even when the stage clears in the same tick")
	await _press(main.hud.get_node("%ReviveButton"))
	_expect(main.state == main.Run.STAGE_CLEAR and main.hp == main.max_hp() and main.invulnerable_left > 0.0, "revive restores full HP with invulnerability, then the cleared stage goes on")
	await _until(func() -> bool: return main.stage == 2, "revive advances after clear")
	levi.run_kills = 3  # account EXP = kills + 5 per cleared stage
	main.hp = 0
	main._evaluate()
	_expect(main.state == main.Run.DEFEAT and levi.state == levi.State.DISABLED, "the second death ends the run")
	await _until(func() -> bool: return main.hud.results_panel.visible, "results appear after the banner", 3.0)
	var shown: String = main.hud.get_node("%ResultStats").text
	_expect(shown.contains("到達 第 2／10 關"), "results show the stage reached (%s)" % shown)
	main._finish(main.Run.VICTORY, "x")
	_expect(main.state == main.Run.DEFEAT, "the run result is decided once")
	var p := Profile.new()
	p.load_save(0)
	_expect(p.best_stage(0) == 2 and p.exp == 8 and p.unlocked == 1, "a lost run still records the best stage and pays account EXP")
	var count: int = main.wave.titans.size()
	await _ticks(60)
	_expect(main.wave.titans.size() <= count, "no spawns after the run ends")


## Boss stage: solid body, three weak points, then the nape; one nape hit wins. The slam is telegraphed.
func _test_boss() -> void:
	await _fresh()
	main._start_stage(10)
	await physics_frame
	var boss: Node2D = main.boss
	_expect(boss != null and boss.parts.size() == 3 and main.wave.titans.size() == 3, "the boss stage spawns the boss with three weak points")
	_expect(main.hud.get_node("%StageLabel").text.ends_with("10／10"), "the HUD shows the boss stage")
	# The body is solid: a shot straight up from below bounces off it.
	main.wave.frozen = true
	levi.global_position = Vector2(270, 440)  # above the middle tree
	levi.launch(Vector2(0, -900))
	await _until(func() -> bool: return levi.velocity.y > 0.0, "the boss body bounces Levi", 3.0)
	_expect(boss.phase == 1 and not boss.is_defeated, "bouncing on the body does no damage")
	levi.force_stop()
	await _ticks(10)
	levi._last_hit.clear()  # the eyes were cut on the way up
	for part: Node2D in boss.parts:
		levi.velocity = Vector2(0, -900)
		part.hp = 1.0
		levi._hit_titan(part, part.global_position)
		await _ticks(30)  # parts broken earlier free themselves after the death animation (the boss stayed unkillable)
	_expect(boss.phase == 2 and boss.nape != null and not main.wave.cleared(), "breaking all weak points exposes the nape")
	await physics_frame
	_expect(main.state == main.Run.STAGE_ACTIVE, "the fight goes on until the nape is cut")
	# Two launch spots reach the nape (left and right of the kneeling body).
	for from: Vector2 in [Vector2(60, 178), Vector2(480, 178)]:
		var p := PhysicsRayQueryParameters2D.create(from, boss.nape.global_position, 1 | 8)
		var hit: Dictionary = levi.get_world_2d().direct_space_state.intersect_ray(p)
		_expect(hit.is_empty(), "the nape is reachable from %s" % from)
	# Slam: telegraphed, then hits a standing Levi inside the circle.
	main.wave.frozen = false
	var hp: int = main.hp
	levi.global_position = Vector2(270, 600)
	boss._attack_left = 0.01
	await _until(func() -> bool: return boss.telegraphing(), "the slam is telegraphed first", 2.0)
	await _until(func() -> bool: return main.hp < hp, "the slam lands on a standing Levi", 3.0)
	main.invulnerable_left = 0.0
	levi.velocity = Vector2(0, -900)
	boss.nape.hp = 1.0
	levi._hit_titan(boss.nape, boss.nape.global_position)
	await _until(func() -> bool: return main.state == main.Run.VICTORY, "boss loot before victory", 2.5)
	_expect(main.state == main.Run.VICTORY and boss.is_defeated, "one nape hit wins the chapter")
	var p := Profile.new()
	p.load_save(0)
	_expect(p.unlocked == 2 and p.best_stage(0) == 10, "victory unlocks chapter 2 and records stage 10")
	_expect(main.gear_found >= 1, "the boss always leaves gear")


## Gas and blades carry over between shots; out of gas still launches (weakly); dull blades cut less.
func _test_resources() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	levi.launch(Vector2(0, -900))
	await _ticks(30)
	var after_shot: float = levi.gas
	_expect(after_shot < levi.gas_capacity(), "flight burns gas")
	levi.force_stop()
	await _ticks(10)
	levi.launch(Vector2(0, -400))
	_expect(levi.gas == after_shot, "a new launch does not refill gas")
	levi.force_stop()
	await _ticks(10)
	levi.gas = 0.0
	_expect(is_equal_approx(levi.launch_velocity_for(Vector2(0, 150)).length(), main.config.min_launch_speed), "out of gas: launch is min power only")
	_expect(levi.launch_velocity_for(Vector2(0, 5)) == Vector2.ZERO, "out of gas: a tap still cancels")

	var titan: Node2D = main.wave.spawn_at(&"normal", Vector2(270, 300))
	titan.hp = 9999.0
	titan.max_hp = 9999.0
	levi.sharpness = 1.0
	levi.spare_blades = 1
	var sharp_damage := []
	var hit_once := func(_id: int, d: float, _p: Vector2) -> void: sharp_damage.append(d)
	levi.enemy_hit.connect(hit_once)
	for i: int in 12:
		levi._hit_titan(titan, titan.global_position)
		levi._last_hit.clear()
	_expect(levi.spare_blades == 0 and levi.sharpness < 1.0, "a worn-out blade is swapped for a spare")
	for i: int in 12:
		levi._hit_titan(titan, titan.global_position)
		levi._last_hit.clear()
	_expect(levi.sharpness == 0.0 and levi.spare_blades == 0, "no spares left: the blade stays dull")
	_expect(is_equal_approx(sharp_damage[-1] / sharp_damage[0], main.config.dull_damage_multiplier), "a dull blade deals 40%% damage (%.2f)" % (sharp_damage[-1] / sharp_damage[0]))
	levi.enemy_hit.disconnect(hit_once)

	# A tree without gas is just a wall.
	levi.gas = 0.0
	var tree: Node2D = main.bumpers.get_child(2)
	levi.global_position = tree.global_position + Vector2(0, 120)
	levi.launch(Vector2(0, -600))
	var speeds := []
	levi.bounced.connect(func(_p: Vector2, _b: bool) -> void: speeds.append(levi.velocity.length()), CONNECT_ONE_SHOT)
	await _ticks(20)
	_expect(not speeds.is_empty() and speeds[0] < 600.0, "out of gas: no tree boost (%s)" % [speeds])


func _test_combat_audio() -> void:
	await _fresh()
	main.wave.frozen = true
	var bank: Variant = main.feedback.sfx
	var events := []
	bank.played.connect(func(key: Variant) -> void: events.append(key))
	for key: Variant in bank._streams:
		_expect(bank.stream_for(key).get_length() > 0, "audible placeholder " + str(key))
	levi.launch(Vector2.UP * 750.0)
	levi.titan_anchor = null
	levi.anchored = true
	levi.anchor = levi.position + Vector2.UP * 100
	levi.anchor_wood = false
	levi.hook_wait = 0.0
	levi.hook_fired.emit(levi.anchor)
	main.feedback._process(0.08)
	main.feedback._process(0.08)
	_expect(events.count(&"jet") == 1 and events.count(&"catch_wall") == 1 and events.has(&"hook_fire") and events.has(&"reel"), "fire, wall latch and continuous jet %s" % [events])
	levi.anchor_wood = true
	levi.hook_fired.emit(levi.anchor)
	main.feedback._process(0.08)
	_expect(events.has(&"catch_wood") and events.has(&"release"), "wood latch after release")
	main.set_paused(true)
	main.feedback._process(0.1)
	_expect(not bank._jet.playing, "pause stops the jet")
	main.set_paused(false)
	levi.force_stop()
	main.feedback._process(0.1)
	_expect(events.has(&"land") and not bank._jet.playing, "landing stops the jet")


func _test_drops() -> void:
	await _fresh()
	main.wave.frozen = true
	levi.gas = 1.0
	main._drop(&"gas", levi.global_position + Vector2(10, 0))
	main._drop(&"blade", levi.global_position + Vector2(-10, 0))
	main._drop(&"gas", Vector2(100, 100))
	await _ticks(2)
	_expect(is_equal_approx(levi.gas, 1.0 + main.config.gas_pickup_amount) and levi.spare_blades == main.config.spare_blades + 1,
		"touching drops refills gas and adds a spare blade")
	_expect(main.pickups.get_children().filter(func(p: Node) -> bool: return not p.is_queued_for_deletion()).size() == 1, "far drops stay on the ground")
	main.wave.pending.clear()
	var events := []
	main.feedback.sfx.played.connect(func(key: Variant) -> void: events.append(key))
	_kill_all()
	await _ticks(20)
	_expect(main.state == main.Run.COLLECTING and main.pickups.get_child(0).progress > 0.0, "visible pull before next room")
	main.set_paused(true)
	var frozen: Vector2 = main.pickups.get_child(0).position
	await _ticks(4)
	_expect(main.pickups.get_child(0).position == frozen, "pause holds the pull")
	main.set_paused(false)
	await _until(func() -> bool: return main.state == main.Run.STAGE_CLEAR, "settle remaining supplies", 2.0)
	_expect(events.filter(func(key: Variant) -> bool: return key != &"fall") == [&"magnet", &"pickup", &"collected", &"clear"], "sweep and chime before clear %s" % [events])
	_expect(is_equal_approx(levi.gas, 1.0 + 2.0 * main.config.gas_pickup_amount), "wave clear collects the remaining drops")
	var rolls := 0
	for i: int in 200:
		var before: int = main.pickups.get_child_count()
		main._on_enemy_killed(-1, 0, Vector2(270, 400))
		rolls += main.pickups.get_child_count() - before
	_expect(rolls > 40 and rolls < 120, "normal titans drop something about 40%% of the time (%d / 200)" % rolls)


func _test_pursuit() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	main.talents.ranks[&"chain_pursuit"] = 1
	# Kill one titan straight ahead; the nearest other titan sits behind-right of the kill, the intended target further ahead.
	var first: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(0, -80))
	first.hp = 1.0
	main.wave.spawn_at(&"normal", SPAWN + Vector2(60, -30))
	var target: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(0, -210))
	target.hp = 9999.0
	target.max_hp = 9999.0
	var pursued: Array = []
	levi.pursued.connect(func(_from: Vector2, to: Vector2) -> void: pursued.append(to))
	levi.launch(Vector2(0, -900))
	for i: int in 20:
		await physics_frame
		if not pursued.is_empty():
			break
	_expect(pursued.size() == 1 and pursued[0] == target.global_position, "pursuit ignores the closer titan behind")
	_expect(levi.hook_target == target and levi.velocity.length() >= main.config.pursuit_min_speed * main.config.pursuit_speed_boost - 1.0,
		"the grapple reels Levi in faster (%d px/s)" % levi.velocity.length())
	await _until(func() -> bool: return target.hp < target.max_hp, "forward pursuit reaches the next body through slow motion", 2.0)
	_expect(target.hp < target.max_hp and levi.hook_target == null, "the grapple carries Levi into the hooked titan, then lets go")

	# A tree between the kill and the only candidate blocks pursuit.
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	main.talents.ranks[&"chain_pursuit"] = 1
	var tree: Node2D = main.bumpers.get_child(2)  # (270, 500)
	levi.global_position = tree.global_position + Vector2(0, 200)
	var near: Node2D = main.wave.spawn_at(&"normal", tree.global_position + Vector2(0, 110))
	near.hp = 1.0
	main.wave.spawn_at(&"normal", tree.global_position + Vector2(0, -60))
	var blocked: Array = []
	levi.pursued.connect(func(_from: Vector2, to: Vector2) -> void: blocked.append(to))
	levi.launch(Vector2(0, -600))
	await _until(func() -> bool: return not is_instance_valid(near) or near.dead, "hit before checking blocked pursuit", 1.0)
	_expect(near.dead and blocked.is_empty(), "pursuit never targets through a tree")

	# Caps: at most pursuit_max_per_shot per shot.
	_expect(levi.cfg.pursuit_max_per_shot == 5, "pursuit cap is 5 per shot")


## Spin is a skill: needs a full energy bar and flight; widens the slash and pierces without losing speed.
func _test_spin() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	_expect(not levi.activate_spin(), "no spin while standing")
	levi.launch(Vector2(0, -1000))
	await physics_frame
	_expect(not levi.activate_spin(), "no spin without full energy")
	levi.force_stop()
	await _ticks(10)

	# A titan 40 px beside the path: outside the basic slash (20 + 15) but inside the spin (20 + 28).
	var side: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(40, -250))
	levi.launch(Vector2(0, -1000))
	await _ticks(20)
	_expect(side.hp == side.max_hp, "basic slash misses a titan 40 px to the side")
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	side = main.wave.spawn_at(&"normal", SPAWN + Vector2(40, -250))
	side.hp = 9999.0  # the spin now kills a fresh titan, which frees it
	side.max_hp = 9999.0
	levi.energy = main.config.energy_max
	levi.launch(Vector2(0, -1000))
	await physics_frame
	await _frames(1)  # the button's enabled state updates on the next process frame
	await _press(main.hud.skill)
	_expect(levi.spinning() and levi.energy == 0.0, "the skill button starts the spin and spends the energy")
	_expect(levi.shot_id == 1, "pressing the skill button never launches")
	var burst: float = levi.velocity.length()
	_expect(burst > 1000.0 * 1.25 and levi.velocity.normalized().is_equal_approx(Vector2.UP),
		"the spin bursts forward along the current path (%d px/s)" % burst)
	_expect(main.clock.slow_left > 0.0 and main.hud.get_children().any(func(n: Node) -> bool: return n.name == "SpinCutIn"),
		"the spin plays the cut-in banner in slow motion")
	await _ticks(60)
	_expect(side.hp < side.max_hp, "spin slash reaches a titan 40 px to the side")
	_expect(levi.spinning() and levi.velocity.length() > burst * 0.9, "the spin keeps its speed (%d px/s)" % levi.velocity.length())

	# Piercing a normal titan: basic slash loses speed, the spin keeps it.
	var losses := []
	for spin: bool in [false, true]:
		await _fresh()
		main.wave.frozen = true
		main.wave.clear_all()
		main.wave.pending.append(&"normal")
		var t: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(0, -120))
		t.hp = 9999.0
		t.max_hp = 9999.0
		levi.launch(Vector2(0, -1000))
		if spin:
			levi.energy = main.config.energy_max
			levi.activate_spin()
		var before := [0.0]  # lambdas capture locals by value: use a box
		levi.enemy_hit.connect(func(_id: int, _d: float, _p: Vector2) -> void: before[0] = levi.velocity.length(), CONNECT_ONE_SHOT)
		for i: int in 90:  # the spin starts in the cut-in's slow motion
			await physics_frame
			if before[0] > 0.0:
				break
		var after: float = levi.velocity.length()
		losses.append(1.0 - after / before[0] if before[0] > 0.0 else -1.0)
	_expect(losses[0] > 0.08 and losses[1] < 0.03, "basic pierce costs speed, spin pierce does not (%s)" % [losses])


## A cut entering from behind a titan's neck is a critical: nape_damage_multiplier, and the nape_struck signal.
func _test_nape_critical() -> void:
	var dealt := []
	var napes := []
	for facing: Variant in [Vector2.DOWN, Vector2.UP]:  # DOWN: faces Levi (front hit); UP: back turned (nape hit)
		await _fresh()
		main.wave.frozen = true
		main.wave.clear_all()
		main.wave.pending.append(&"normal")
		var t: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(0, -200))
		t.hp = 9999.0
		t.max_hp = 9999.0
		t.facing = facing
		levi.nape_struck.connect(func(_id: int, _p: Vector2) -> void: napes.append(facing))
		levi.enemy_hit.connect(func(_id: int, d: float, _p: Vector2) -> void: dealt.append(d), CONNECT_ONE_SHOT)
		levi.launch(Vector2(0, -700))
		await _ticks(25)
		_expect((main.clock.focus_left > 0.0) == (facing == Vector2.UP), "only nonlethal nape hits trigger focus")
		if facing == Vector2.UP:
			_expect(levi.combo == 0 and levi.relay.window_left > 0.0, "nape opens a turn without awarding a kill")
			levi.air_turns_left = 1
			_mouse(Vector2(100, 600), true)
			await _frames(1)
			_move(Vector2(200, 600))
			_mouse(Vector2(200, 600), false)
			await _frames(1)
			_expect(levi.velocity.x < -300.0 and levi.air_turns_left == 1, "nape turn preserves the talent charge")
			_expect(main.clock.focus_left == 0.0 and levi.relay.remaining == 0.0, "turn ends focus without inventing a streak")
	_expect(dealt.size() == 2 and absf(dealt[1] / dealt[0] - main.config.nape_damage_multiplier) < 0.05,
		"a hit from behind the neck deals x%.1f (%s)" % [main.config.nape_damage_multiplier, dealt])
	_expect(napes == [Vector2.UP], "only the hit from behind is a nape critical (%s)" % [napes])
	_expect(levi.is_nape_hit(main.wave.titans[0], main.wave.titans[0].global_position + Vector2(40, 0)) == false, "a side hit is no nape hit")


## Titans chase along their facing and turn slowly; they only wind up on Levi in front of them.
func _test_titan_turning() -> void:
	await _fresh()
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	main.wave.frozen = false
	main.wave._spawn_left = 999.0
	var t: Node2D = main.wave.spawn_at(&"normal", SPAWN + Vector2(0, -40))  # inside attack range, back to Levi
	t._grace = 0.0
	t.facing = Vector2.UP
	await _ticks(30)
	var turned := absf(Vector2.UP.angle_to(t.facing))
	_expect(turned > 0.1 and turned <= main.config.titan_turn_speed * 0.5 + 0.05, "a titan turns slowly (%.2f rad in 0.5 s)" % turned)
	_expect(t.act == t.Act.WALK, "no attack on Levi behind it")
	await _until(func() -> bool: return t.act == t.Act.WINDUP, "it winds up once it has turned to face Levi", 4.0)
	_expect(t.facing.dot((levi.global_position - t.global_position).normalized()) > cos(deg_to_rad(main.config.titan_attack_half_angle_deg)) - 0.01,
		"the wind-up starts with Levi in front")


## Walls and trees report impacts (presentation: cracks); titans never do. The ground crack pool stays capped.
func _test_surface_cracks() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	var hits := []
	levi.surface_hit.connect(func(_at: Vector2, _n: Vector2, speed: float, tree: Node2D) -> void: hits.append([speed, tree]))
	levi.launch(Vector2(-1000, 0))
	await _ticks(26)  # 16 ticks of travel plus the grapple's creep
	_expect(not hits.is_empty() and hits[0][1] == null and hits[0][0] > 250.0, "hitting the wall reports a wall impact (%s)" % [hits])
	_expect(main.feedback._cracks.size() == 1, "a wall impact leaves one ground crack")
	levi.force_stop()
	await _ticks(10)
	hits.clear()
	var tree: Node2D = main.bumpers.get_child(2)
	levi.global_position = tree.global_position + Vector2(0, 120)
	levi.launch(Vector2(0, -800))
	await _ticks(15)
	_expect(not hits.is_empty() and hits[0][1] == tree, "hitting a tree reports that tree")
	for i: int in 30:
		main.feedback.crack(Vector2(270, 480), Vector2.UP, 900.0, null)
	_expect(main.feedback._cracks.size() == main.feedback.CRACK_POOL, "cracks reuse a capped pool (%d)" % main.feedback._cracks.size())


## Abnormal titan: a moving bumper. Levi bounces off it and hits it; a kill gives gas and speed.
func _test_abnormal() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	var t: Node2D = main.wave.spawn_at(&"abnormal", SPAWN + Vector2(0, -150))
	await physics_frame
	levi.gas = 1.0
	var hits := []
	levi.enemy_hit.connect(func(id: int, _d: float, _p: Vector2) -> void: hits.append(id))
	levi.launch(Vector2(0, -900))
	for i: int in 20:
		await physics_frame
		if not hits.is_empty():
			break
	await physics_frame
	_expect(hits == [t.id] and levi.velocity.y > 0.0, "Levi bounces off an abnormal titan and hits it")
	levi.force_stop()
	await _ticks(10)
	t.hp = 1.0
	levi._last_hit.clear()
	levi.gas = 1.0
	var speed_before := 500.0
	levi.velocity = Vector2(0, -speed_before)
	levi.state = levi.State.FLYING
	levi._hit_titan(t, t.global_position)
	_expect(t.dead and is_equal_approx(levi.gas, 1.0 + main.config.abnormal_kill_gas), "killing an abnormal titan restores gas")
	_expect(levi.velocity.length() > speed_before * 1.1, "killing an abnormal titan speeds Levi up")


## Armored titan: its front bounces a slow blade without damage; side/back or a fast blade cuts through.
func _test_armored() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	var t: Node2D = main.wave.spawn_at(&"armored", SPAWN + Vector2(0, -200))
	t.facing = Vector2.DOWN  # armor faces Levi
	await physics_frame
	var blocks := []
	levi.blocked.connect(func(_p: Vector2) -> void: blocks.append(1))
	levi.launch(Vector2(0, -700))
	await _ticks(25)
	_expect(not blocks.is_empty() and t.hp == t.max_hp and levi.velocity.y > 0.0, "slow hit on the armored front bounces off, no damage")
	levi.force_stop()
	await _ticks(10)

	t.facing = Vector2.UP  # armor faces away: Levi comes from behind
	levi.global_position = SPAWN
	levi.launch(Vector2(0, -700))
	await _until(func() -> bool: return levi.global_position.y < t.global_position.y, "pass armored target after reel acceleration", 1.0)
	_expect(t.hp < t.max_hp and levi.global_position.y < t.global_position.y, "from behind the blade cuts and passes through")
	levi.force_stop()
	await _ticks(10)

	t.hp = t.max_hp
	t.facing = Vector2.DOWN
	levi.global_position = SPAWN
	levi.launch(Vector2(0, -1300))
	await _ticks(25)
	_expect(t.hp < t.max_hp, "a fast enough blade cuts the armored front")


func _test_talent_save() -> void:
	_wipe_save()
	var a := Talents.new()
	a.points = 3
	_expect(a.buy(&"focus") and a.buy(&"long_spin") and not a.buy(&"wide_spin"), "buying follows the branch order")
	_expect(a.save() == OK, "talents save")
	var b := Talents.new()
	b.load_save()
	_expect(b.points == 1 and b.rank(&"focus") == 1 and b.rank(&"long_spin") == 1, "talents load back")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string('{"points": -5, "ranks": {"focus": 99, "bogus": 3}}')
	f.close()
	var c := Talents.new()
	c.load_save()
	_expect(c.points == 0 and c.rank(&"focus") == 2 and not c.ranks.has(&"bogus"), "an edited save is clamped and unknown ids ignored")
	_wipe_save()


## Gear: crates drop and are saved at once; equipped gear changes the fight; the equipment screen equips and merges.
func _test_gear() -> void:
	await _fresh()
	main.wave.frozen = true
	main._drop(&"gear", levi.global_position + Vector2(8, 0), {"id": &"leather", "rarity": 1})
	await _ticks(2)
	_expect(main.armory.count(&"leather", 1) == 0, "equipment waits for the sweep")
	main.wave.pending.clear()
	_kill_all()
	await _until(func() -> bool: return main.gear_found == 1, "gear reaches Levi", 1.5)
	_expect(main.state == main.Run.COLLECTING, "hold while the chime plays")
	await _until(func() -> bool: return main.stage == 2, "auto advance after collection", 2.0)
	_expect(main.armory.count(&"leather", 1) == 1, "gear paid exactly once")
	var saved := Armory.new()
	saved.load_save()
	_expect(saved.count(&"leather", 1) == 1, "picked-up gear is saved at once")

	var hp_before: int = main.max_hp()
	main.armory.equip(&"leather", 1)
	_expect(main.max_hp() == hp_before + 1, "R leather adds a heart")

	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	var t: Node2D = main.wave.spawn_at(&"normal", Vector2(270, 300))
	t.hp = 9999.0
	t.max_hp = 9999.0
	var dealt := []
	levi.enemy_hit.connect(func(_id: int, d: float, _p: Vector2) -> void: dealt.append(d))
	levi.velocity = Vector2(0, -750)
	levi._hit_titan(t, t.global_position)
	levi._last_hit.clear()
	levi.sharpness = 1.0
	main.armory.add(&"twin_blades", 3)
	main.armory.equip(&"twin_blades", 3)
	levi._hit_titan(t, t.global_position)
	_expect(dealt.size() == 2 and is_equal_approx(dealt[1] / dealt[0], 1.3), "UR twin blades deal +30%% damage (%s)" % [dealt])

	# Equipment tab on the hub: select, merge three copies, equip, unequip.
	main.armory.add(&"goggles", 0, 3)
	main.armory.save()
	var hub: Control = (load(HUB) as PackedScene).instantiate()
	root.add_child(hub)
	await _frames(2)
	await _press(hub.get_node("%GearTab"))
	var inv: Control = hub.gear_page
	_expect(inv.visible and not hub.get_node("%ChapterPage").visible, "the 裝備 tab shows the equipment screen")
	_expect(not inv.get_node("%CloseButton").visible, "no close button inside the hub")
	await _frames(2)
	var card: Button = inv.get_node("%Bag").get_children().filter(func(c: Node) -> bool: return c.item_key == "goggles:0")[0]
	await _press(card)
	_expect(not inv.get_node("%MergeButton").disabled, "three copies can be merged from the screen")
	await _press(inv.get_node("%MergeButton"))
	_expect(hub.armory.count(&"goggles", 0) == 0 and hub.armory.count(&"goggles", 1) == 1, "merge button: 3 N -> 1 R")
	await _frames(1)
	await _press(inv.get_node("%EquipButton"))
	_expect(hub.armory.equipped.get(&"head", {}).get("id") == &"goggles", "equip button puts the merged R goggles on")
	await _press(inv.get_node("%SlotHead"))
	_expect(not hub.armory.equipped.has(&"head") and hub.armory.count(&"goggles", 1) == 1, "pressing a slot unequips it")
	hub.queue_free()
	saved = Armory.new()
	saved.load_save()
	_expect(saved.count(&"goggles", 1) == 1 and saved.equipped.get(&"weapon", {}).get("rarity") == 3, "screen changes are saved")
	var f := FileAccess.open(GEAR_SAVE, FileAccess.WRITE)
	f.store_string('{"backpack": {"goggles:9": 2, "nope:0": 1, "helm:1": -3, "cloak:2": 4}, "equipped": {"head": "cloak:2", "feet": "jet_boots:1"}}')
	f.close()
	var bad := Armory.new()
	bad.load_save()
	_expect(bad.backpack.keys() == ["cloak:2"] and not bad.equipped.has(&"head") and bad.equipped[&"feet"].rarity == 1,
		"an edited gear save drops bad items, rarities, counts and slots")
	_wipe_save()


## Air turn talent: during a flight, press anywhere and drag to re-aim once; cancel restores the incoming velocity.
func _test_air_turn() -> void:
	await _fresh()
	main.wave.frozen = true
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	levi.launch(Vector2(0, -700))
	await _ticks(3)
	await _drag(Vector2(100, 600), Vector2(160, 600), 0.05)
	_expect(levi.state == levi.State.FLYING and levi.velocity.y < 0.0, "without the talent a press in flight does nothing")
	levi.force_stop()
	await _ticks(10)
	main.talents.ranks[&"air_turn"] = 1
	levi.launch(Vector2(0, -700))
	await _ticks(3)
	_expect(levi.air_turns_left == 1, "the talent gives one air turn per shot")
	var combo_before: int = levi.combo
	var shot: int = levi.shot_id
	_mouse(Vector2(100, 600), true)
	await _frames(1)
	_expect(levi.state == levi.State.REAIM and main.clock.aiming and levi.velocity == Vector2.ZERO, "pressing in flight hangs Levi and slows time")
	_expect(not levi.is_vulnerable(), "no damage while re-aiming")
	_move(Vector2(200, 600))
	await _frames(1)
	_mouse(Vector2(200, 600), false)
	await _frames(1)
	_expect(levi.state == levi.State.FLYING and levi.velocity.x < -300.0 and levi.air_turns_left == 0, "release re-launches toward the new aim (%s)" % levi.velocity)
	_expect(levi.shot_id == shot and levi.combo == combo_before and not main.clock.aiming, "the air turn keeps the shot and combo")
	var v: Vector2 = levi.velocity
	_mouse(Vector2(100, 600), true)
	await _frames(1)
	_expect(levi.state == levi.State.FLYING, "no second turn without charges")
	_mouse(Vector2(100, 600), false)
	await _frames(1)
	levi.force_stop()
	await _ticks(10)
	levi.launch(Vector2(0, -700))
	await _ticks(2)
	v = levi.velocity
	_mouse(Vector2(100, 600), true)
	await _frames(1)
	levi.cancel_aim()
	_expect(levi.state == levi.State.FLYING and levi.velocity == v and levi.air_turns_left == 1, "cancel restores the flight and keeps the charge")
	main.talents.ranks[&"air_turn"] = 0


func _test_profile() -> void:
	_wipe_save()
	var p := Profile.new()
	p.load_save(1000)
	_expect(p.stamina == Profile.STAMINA_MAX and p.level == 1 and p.unlocked == 1, "a new profile: full stamina, level 1, one chapter")
	_expect(p.spend_stamina(1000) and p.stamina == 15, "a run costs 5 stamina")
	p.regen(1000 + 719)
	_expect(p.stamina == 15, "no point before 12 minutes")
	p.regen(1000 + 720 * 2 + 5)
	_expect(p.stamina == 17 and p.next_stamina_in(1000 + 720 * 2 + 5) == 715, "one point per 12 minutes, the remainder carries")
	p.stamina = 4
	_expect(not p.spend_stamina(1000 + 1445) or p.stamina >= 0, "spending never goes negative")
	p.stamina = 3
	p.stamina_since = 100000
	_expect(not p.spend_stamina(100000), "too little stamina: no run")
	_expect(p.add_exp(20) == 1 and p.level == 2 and p.add_exp(29) == 0 and p.add_exp(1) == 1, "account levels need 20, 30, ... EXP")
	_expect(p.record(0, 4, false) and not p.record(0, 3, false) and p.best_stage(0) == 4, "best stage only goes up")
	p.record(0, 10, true)
	_expect(p.unlocked == 2, "clearing a chapter unlocks the next")
	_expect(p.save() == OK, "profile saves")
	var f := FileAccess.open(PROFILE_SAVE, FileAccess.WRITE)
	f.store_string('{"level": -3, "stamina": 999, "stamina_since": 999999999, "unlocked": 0, "best": 5}')
	f.close()
	var bad := Profile.new()
	bad.load_save(5000)
	_expect(bad.level == 1 and bad.stamina == Profile.STAMINA_MAX and bad.unlocked == 1 and bad.best.is_empty(), "an edited profile is clamped")
	_wipe_save()


## Hub: opens on the chapter tab, five tabs switch pages, locked chapters cannot start, Start spends stamina.
func _test_hub() -> void:
	if main:
		main.queue_free()
		main = null
		await _frames(2)
	_wipe_save()
	var p := Profile.new()
	p.load_save(Time.get_unix_time_from_system())
	p.save()
	var hub: Control = (load(HUB) as PackedScene).instantiate()
	root.add_child(hub)
	await _frames(2)
	_expect(hub.tab == "Chapter" and hub.get_node("%ChapterPage").visible and hub.get_node("%ChapterTab").button_pressed, "the hub opens on the 戰役 tab")
	_expect(hub.get_node("%StaminaLabel").text == "20/20" and hub.get_node("%LevelLabel").text == "LV.01", "top bar shows level and stamina")
	for t: String in ["Shop", "Talent", "Settings", "Chapter"]:
		await _press(hub.get_node("%" + t + "Tab"))
		_expect(hub.get_node("%" + t + "Page").visible and hub.get_node("%" + t + "Tab").button_pressed, "the %s tab shows its page" % t)
	_expect(not hub.talent_page.get_node("%CloseButton").visible, "the talent tab has no close button")
	await _press(hub.get_node("%NextButton"))
	_expect(hub.profile.chapter == 1 and hub.get_node("%StartButton").disabled, "chapter 2 is locked at first")
	_expect(not hub.start(), "a locked chapter cannot start")
	await _press(hub.get_node("%PrevButton"))
	_expect(not hub.get_node("%StartButton").disabled, "chapter 1 can start")
	hub.profile.stamina = 4
	await _frames(1)
	_expect(hub.get_node("%StartButton").disabled and not hub.start(), "not enough stamina: Start is disabled")
	hub.profile.stamina = 20
	MainScript.autostart = true
	_expect(hub.start(), "Start opens the battle")
	await _frames(4)
	hub.queue_free()  # added by hand, not the current scene: the scene change does not free it
	_expect(current_scene.get_script() == MainScript and current_scene.state == current_scene.Run.STAGE_ACTIVE, "the battle starts stage 1 at once")
	var saved := Profile.new()
	saved.load_save(Time.get_unix_time_from_system())
	_expect(saved.stamina == 15, "starting saves the spent stamina")
	current_scene.to_hub()
	await _frames(4)
	_expect(current_scene.get_script() == preload("res://scripts/hub.gd"), "results' 繼續 returns to the hub")
	MainScript.autostart = false
	current_scene.queue_free()
	await _frames(2)


## Chapters 2–3: full-size world geometry, camera framing, boundaries, spawn/gate positions and map-specific bumpers.
func _test_large_chapter_fields() -> void:
	MainScript.view_3d = true
	for chapter: Variant in [1, 2]:
		if main:
			main.queue_free()
			main = null
			await _frames(2)
		MainScript.chapter = chapter
		main = (load(MAIN) as PackedScene).instantiate()
		main.run_seed = 1234
		root.add_child(main)
		current_scene = main
		await _frames(2)
		var map_name := "巨木之森" if chapter == 1 else "瑪利亞之牆"
		var expected_bumpers := 22 if chapter == 1 else 62  # Anchor markers in giant_forest.tscn / maria.tscn
		_expect(main.playfield.size == Vector2(1080, 1920), "%s has a doubled 1080×1920 playable field" % map_name)
		_expect(main.wave.field == main.playfield, "%s wave spawns use the expanded bounds" % map_name)
		_expect(main.bumpers.get_child_count() == expected_bumpers, "%s instantiates %d map collision anchors" % [map_name, expected_bumpers])
		var narrow := _narrow_gaps(main)
		_expect(narrow.is_empty(), "%s: solids and walls either touch or leave >= 80 px (%s)" % [map_name, narrow])
		_expect(main.player.position.is_equal_approx(Vector2(540, 1760)) and main.gate.position.is_equal_approx(Vector2(540, 60)),
			"%s rebases the player spawn and gate to the enlarged field" % map_name)
		_expect(main.get_node("Walls/Top").shape.size == Vector2(1120, 40) and main.get_node("Walls/Left").shape.size == Vector2(40, 1920),
			"%s has matching expanded collision boundaries" % map_name)
		_expect(main.get_node("Camera").zoom.is_equal_approx(Vector2(0.5, 0.5)), "%s fallback camera frames the full field" % map_name)
		var view: Node3D = main.get_node("View3D")
		var ground := view.get_node("Ground") as MeshInstance3D
		_expect((ground.mesh as PlaneMesh).size == Vector2(135, 240), "%s 3D ground and decal plane cover the whole world" % map_name)
		view.set_top_down(true)
		_expect(view.camera.position.is_equal_approx(Vector3(0, 250, 0)), "%s top-down camera stays centred over the expanded world" % map_name)
		if chapter == 1:
			var forest := view.get_node("GiantForest")
			for node: Variant in forest.get_children():
				if node.name.begins_with("Tree_") or node.name.begins_with("Tree-"):
					_expect(absf(node.global_position.x) > 67.5 or absf(node.global_position.z) > 120.0, "decorative trunks remain beyond playable bounds")
			var ring: Array[Vector2] = []
			for node: Variant in forest.get_children():
				if node.name.begins_with("Tree_") or node.name.begins_with("Rock_"):
					ring.append(Vector2(node.global_position.x, node.global_position.z))
			var gap := INF
			for i: Variant in expected_bumpers:
				for j: Variant in i:
					gap = minf(gap, main.bumpers.get_child(i).position.distance_to(main.bumpers.get_child(j).position) / 8.0)
			_expect(gap >= 26.0, "Poisson trunks stay at least 26 m apart (%.1f m)" % gap)
			var widest := 0.0  # walk the arena edge: the nearest ring tree or rock is never far
			for k: int in 200:
				var t := k / 200.0 * 4.0
				var side := int(t)
				var f := t - side
				var at: Vector2 = [Vector2(lerpf(-67.5, 67.5, f), -120), Vector2(67.5, lerpf(-120, 120, f)),
					Vector2(lerpf(67.5, -67.5, f), 120), Vector2(-67.5, lerpf(120, -120, f))][side]
				var near := INF
				for p: Variant in ring:
					near = minf(near, p.distance_to(at))
				widest = maxf(widest, near)
			_expect(widest < 26.0, "trees ring all four sides of the forest (widest gap %.1f m)" % widest)
			for i: Variant in expected_bumpers:
				_expect(view._trees[i].position.is_equal_approx(view.to3(main.bumpers.get_child(i).position)), "playable trees match collision shapes")
			var distant_canopies := forest.get_node("DistantCanopies") as MultiMeshInstance3D
			_expect(absf(forest.scale.x * forest.distant_positions()[0].x) > 67.5,
				"forest LOD trees start outside the playable width")
			_expect(not distant_canopies.visible, "top-down hides distant forest crowns")
		else:
			var maria := view.get_node("Maria")
			var houses := maria.get_node("Houses").get_children()
			var turns := {}
			for house: Node3D in houses:  # open ground floors included: the solid covers the model's whole footprint
				turns[roundi(rad_to_deg(house.rotation.y))] = true
				var covered: bool = main.bumpers.get_children().any(func(b: Node2D) -> bool:
					return b.get_node("Shape").shape is RectangleShape2D and _footprint_px(view, house).all(func(p: Vector2) -> bool: return b.clearance(p) < 1.0))
				_expect(covered, "%s is solid over its whole footprint" % house.name)
			_expect(houses.size() >= 50 and turns.size() >= 20, "Maria's houses stand at odds with each other (%d houses, %d angles)" % [houses.size(), turns.size()])
			for i: int in main.bumpers.get_child_count():
				var is_tree := maria.get_node("Anchor%d" % (i + 1)).has_meta(&"tree_obstacle")
				_expect((view._trees[i] != null) == is_tree, "only tree anchors add a 3D tree")
			for side: Variant in ["North", "South", "West", "East"]:
				var pieces := maria.get_node("GreatWall").get_children().filter(func(n: Node) -> bool: return n.name.begins_with(side))
				var top := 0.0
				var length := 0.0
				for piece: MeshInstance3D in pieces:
					var box: AABB = piece.global_transform * piece.get_aabb()
					top = maxf(top, box.end.y)
					length += box.size.x if side in ["North", "South"] else box.size.z
				_expect(top >= 50.0 and length >= (134.9 if side in ["North", "South"] else 239.9), "the %s wall is 50 m high and closed (%.0f m long)" % [side, length])
			_expect(maria.has_node("GreatWall/NorthGate") and maria.has_node("GreatWall/SouthGate"), "both gates stand in the wall")
		view.set_top_down(false)
		for number: int in range(1, 10):
			var def := Chapters.stage(chapter, number)
			var origin := Vector2(540, 1760)
			main.wave.frozen = true
			main.wave.start(def, 1234, origin)
			await _frames(2)
			main.wave.frozen = false
			_expect(main.wave.titans.size() == def.initial, "opening formation size")
			for i: int in main.wave.titans.size():
				_expect(main.wave.titans[i].position == def.formation[i], "%s %d slot %d is safe" % [map_name, number, i])
			for i: int in 2:
				var point := def.formation[i]
				_expect(main.wave.titans[i].kind == &"normal", "pass-through opening")
				_expect(main.player._torso_ahead(origin, point - origin) == main.wave.titans[i],
					"%s %d clear relay %d" % [map_name, number, i])
				origin = point
			if number in [2, 6, 7]:
				_expect(main.wave.titans.size() == 4 and not main.wave.pending.is_empty(), "recovery limits pressure")
				main.wave.titans[0].remove()
				main.wave.tick(2.6, Vector2(540, 1760))
				_expect(main.wave.titans.back().position.distance_to(def.formation[4]) < 100.0, "reserve enters next lane")
	if main:
		main.queue_free()
		main = null
		await _frames(2)
	MainScript.chapter = 0
	MainScript.view_3d = false


## The default 2D view (Isometric Miniature sprites): one sprite per titan, sprites sort by y, pressing Levi's upper
## body aims, and his sprite turns to the launch direction.
func _test_iso_view() -> void:
	await _fresh()
	main.wave.frozen = true
	await _frames(2)
	var iso: Node2D = main.get_node("%IsoView")
	_expect(not main.has_node("%View3D") or main.get_node("%View3D").is_queued_for_deletion(), "the 3D view is not used")
	_expect(not main.hud.get_node("%ViewButton").visible, "the 2D view has no camera button")
	_expect(iso.get_node("%Sprites").y_sort_enabled and iso.get_node("%Floor").get_used_cells().size() >= 50,
		"sprites sort by y over a tiled floor")
	_expect(iso._titans.size() == main.wave.titans.size(), "one sprite per titan (%d)" % iso._titans.size())
	_expect(iso._columns.size() == main.bumpers.get_child_count(), "a stone column on every bumper")
	var chest: Vector2 = levi.global_position - Vector2(0, 30)
	_mouse(chest, true)
	await _frames(1)
	_expect(levi.state == levi.State.AIMING, "pressing Levi's upper body starts aiming")
	_move(chest + Vector2(0, 120))
	await _frames(1)
	_mouse(chest + Vector2(0, 120), false)
	await _ticks(2)
	_expect(levi.state == levi.State.FLYING and iso._levi.frame / iso.COLS == 7,
		"launched up the arena, his sprite faces up (row %d)" % (iso._levi.frame / iso.COLS))


## The 2.5D view: screen <-> ground mapping, pressing Levi's body on screen aims, dragging down launches him up the
## arena, models follow the titans, and leaving the battle restores the root viewport.
## The Hunyuan3D + Mixamo Levi (scripts/levi_h3d.gd). Its files stay out of git, so the check skips without them.
func _test_levi_h3d() -> void:
	var LeviH3D := preload("res://scripts/levi_h3d.gd")
	if not LeviH3D.available():
		print("SKIP: assets/models/levi_h3d/ missing, the 3D view uses the Kenney Levi")
		return
	var a: Node3D = LeviH3D.new()
	root.add_child(a)
	var mesh: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	a.set_look(Vector2.UP, 0.0)
	var tall: float = preload("res://scripts/look.gd").HEIGHT[&"levi"]
	_expect(absf(mesh.get_aabb().size.y * a.model.scale.y - tall) < 0.01, "the 1.6 cm FBX is scaled to Levi's %.1f m" % tall)
	_expect(a.anim.current_animation == "idle" and a.anim.is_playing(), "Levi stands in his idle pose")
	if ResourceLoader.exists("res://assets/models/gust/levi-gust.res"):
		_expect(mesh.get_blend_shape_count() == 4 and a.cape.is_playing(), "gust morphs and skeleton play together")
		var changed := false
		for i: int in 12:
			a.cape.advance(0.08)
			for channel: int in 4:
				changed = changed or absf(mesh.get_blend_shape_value(channel)) > 0.001
		_expect(changed, "Cape_Gust drives visible blend weights")
	a.aim_power = 1.0
	a.play(&"holding-both")
	_expect(is_equal_approx(a.anim.current_animation_position, LeviH3D.AIM_DEPTH), "full aim power = the deepest crouch")
	a.play(&"sprint")
	_expect(a.anim.current_animation == "fly" and a.anim.speed_scale == 1.0, "launch plays the take-off")
	a.kick(Vector2.RIGHT)  # a wall on his left, its face toward +x
	a.set_look(Vector2.RIGHT, 0.0)
	_expect(a.anim.current_animation == "kick" and is_equal_approx(a.rotation.y, atan2(-1.0, 0.0)),
		"a wall bounce turns his feet to the wall")
	a.anim.advance(1.0)
	_expect(a.anim.current_animation == "glide", "after the kick he glides")
	a.play(&"idle")
	_expect(a.anim.current_animation == "land", "stopping plays the landing")
	a.anim.advance(1.5)
	_expect(a.anim.current_animation == "idle", "then he stands")
	var hips: int = a.anim.get_animation(&"fly").find_track(NodePath(LeviH3D.HIPS), Animation.TYPE_POSITION_3D)
	var end: Vector3 = a.anim.get_animation(&"fly").position_track_interpolate(hips, 1.4)
	_expect(end.x == 0.0 and end.z == 0.0 and end.y > 0.01, "root motion is cut, the rise stays (%s)" % end)
	a.slash()
	for i: int in 8:
		a.anim.advance(1.0 / 60.0)
		a._process(1.0 / 60.0)
		for trail: Node in a.trails:
			trail._process(1.0 / 60.0)
	_expect(a.trails.size() == 2 and a.trails.all(func(t: MeshInstance3D) -> bool: return t.point_count() >= 8 and t.mesh.get_surface_count() == 1),
		"a slash leaves a ribbon behind each blade")
	a.anim.advance(1.0)
	for i: int in 20:
		a._process(1.0 / 60.0)
		for trail: Node in a.trails:
			trail._process(1.0 / 60.0)
	_expect(a.trails.all(func(t: MeshInstance3D) -> bool: return t.point_count() == 0 and t.mesh.get_surface_count() == 0), "after the cut the ribbons fade out")
	a.spin_trails = true
	a._process(1.0 / 60.0)
	_expect(a.trails.all(func(t: Node) -> bool: return t.on), "the spin keeps both ribbons on")
	a.free()


func _test_view_3d() -> void:
	if main:
		main.queue_free()
		main = null
		await _frames(2)
	_wipe_save()
	MainScript.view_3d = true
	for ch: Variant in [1, 2]:
		MainScript.chapter = ch
		var battle := (load(MAIN) as PackedScene).instantiate()
		root.add_child(battle)
		battle.begin_run()
		await _frames(2)
		var view := battle.get_node("%View3D")
		var arena := view.get_node("GiantForest" if ch == 1 else "Maria")
		var chief: Variant = view._actor(&"boss")
		var expected := "female-titan" if ch == 1 else "colossal-titan"
		if ResourceLoader.exists("res://assets/models/gust/" + expected + ".res"):
			_expect(chief.skin_key == expected, "boss mesh matches chapter %d" % ch)
		chief.queue_free()
		var victim: Variant = battle.wave.titans.front()
		var victim_id: int = victim.get_instance_id()
		victim.take_hit(victim.max_hp)
		battle.wave.tick(0.0, battle.player.position)
		view._sync_titans(1.0)
		_expect(not battle.wave.titans.has(victim) and view._titans[victim_id].anim.current_animation == "die",
			"the dead giant keeps falling after target removal")
		_expect(not view.get_node("Walls").visible, "chapters 2-3 bring their own perimeter")
		for i: int in battle.bumpers.get_child_count():
			var anchor := arena.get_node("Anchor%d" % (i + 1))
			_expect(view.to3(battle.bumpers.get_child(i).position).is_equal_approx(anchor.global_position), "chapter bumper projection")
		battle.queue_free()
		await _frames(2)
	MainScript.chapter = 0
	main = (load(MAIN) as PackedScene).instantiate()
	main.run_seed = 1234
	root.add_child(main)
	current_scene = main
	await _frames(2)
	levi = main.player
	main.begin_run()
	main.wave.frozen = true
	await _frames(3)
	var view: Node3D = main.get_node("%View3D")
	_expect(root.canvas_cull_mask == 1 and not preload("res://scripts/look.gd").bodies_2d, "the 2.5D view hides the 2D bodies")
	var worst := 0.0
	for p: Vector2 in [Vector2(40, 60), Vector2(270, 480), Vector2(500, 900), SPAWN]:
		worst = maxf(worst, view.screen_to_world(view.world_to_screen(p)).distance_to(p))
	_expect(worst < 1.0, "screen <-> ground round trip within 1 px (%.3f)" % worst)
	_expect(view._titans.size() == main.wave.titans.size(), "one model per titan (%d)" % view._titans.size())
	_expect(view._levi.anim.current_animation == "idle" and view._levi.anim.is_playing(), "Levi's model plays its idle clip")
	_expect(view.get_node("%Walls").get_child_count() > 30, "the arena walls are built from Kenney mini pieces")
	var Look := preload("res://scripts/look.gd")
	var ground: Vector2 = (view.get_node("%Ground").mesh as PlaneMesh).size
	_expect(ground.is_equal_approx(main.playfield.size / Look.PX_PER_M), "the 3D ground matches the arena at Look.PX_PER_M (%s)" % ground)
	var sized := true
	for t: Variant in main.wave.titans:
		sized = sized and is_equal_approx(view._titans[t.get_instance_id()].height, t.visual_height)
	_expect(sized, "titan models use their assigned height (damage numbers sit on their heads)")
	levi.surface_hit.emit(Vector2(0, 500), Vector2.RIGHT, 1200.0, null)
	levi.surface_hit.emit(Vector2(250, 500), Vector2.LEFT, 1200.0, main.bumpers.get_child(2))
	var crack: Sprite3D = view._cracks[0]
	_expect(view._cracks.size() == 2 and absf(crack.position.x - view.to3(Vector2(0, 500)).x) < 0.05
		and crack.global_basis.z.normalized().is_equal_approx(Vector3.RIGHT), "a wall crack lies on the wall face, facing the arena")
	# A titan freed while still listed in wave.titans (killed between the wave prune and the view sync) must not raise
	# "Trying to assign invalid previously freed instance" in the view; run_tests.sh fails on that SCRIPT ERROR.
	var ghost: Node2D = main.wave.titans[0]
	ghost.free()
	view._process(0.016)
	for i: int in range(main.wave.titans.size() - 1, -1, -1):  # in place: Levi holds the same array
		if not is_instance_valid(main.wave.titans[i]):
			main.wave.titans.remove_at(i)
	_expect(view._titans.size() == main.wave.titans.size(), "a freed titan's model is removed (%d)" % view._titans.size())
	# Third person: the camera stands behind Levi, looking where he faces (up the arena at the start).
	var levi3: Vector3 = view.to3(levi.global_position)
	var back: Vector3 = view.camera.global_position - levi3
	var on_screen: Vector2 = view.world_to_screen(levi.global_position, 1.0)
	_expect(Vector2(back.x, back.z).dot(Vector2.UP) < -1.0 and back.y > 1.5, "the camera stands behind and above Levi (%s)" % back)
	_expect(on_screen.y > 480.0 and absf(on_screen.x - 270.0) < 120.0, "Levi sits in the lower middle of the screen (%s)" % on_screen)
	var body := Vector2(120, 300)  # nowhere near Levi
	_mouse(body, true)
	await _frames(1)
	_expect(levi.state == levi.State.AIMING, "pressing anywhere on screen starts aiming")
	_move(body + Vector2(-150, 10))  # pull left: aim right (east)
	await _frames(1)
	for i: int in 10:
		view._update_camera(0.1)
	_expect(view._cam_fwd.dot(Vector2.RIGHT) > 0.7 and view._drag_fwd.is_equal_approx(Vector2.UP),
		"charging turns the camera toward the aim while the drag mapping keeps the press view (%s)" % view._cam_fwd)
	_move(body + Vector2(0, 120))
	await _frames(1)
	_mouse(body + Vector2(0, 120), false)
	await _frames(1)
	_expect(levi.state == levi.State.FLYING and levi.velocity.y < -300.0 and absf(levi.velocity.x) < 60.0,
		"dragging down on screen launches Levi up the arena (%s)" % levi.velocity)
	if view._h3d:
		var hero: Variant = view._levi
		var initial: int = hero.air_phase
		_expect(initial in range(4) and hero.pose_revision == 1, "launch and initial anchor pick once")
		hero.play(&"sprint")
		hero.anim.advance(0.6)
		hero._process(1.6)
		_expect(hero.air_phase == initial and hero.stride_pose(&"glide", 0.0) == hero.AIR_POSES[initial], "hold selected pose between casts")
		hero.pose_rng.seed = 918
		levi.flight_time = 0.3
		var seen := {}
		for i: int in 20:
			var previous: int = hero.air_phase
			levi.hook_fired.emit(Vector2(210, 320))
			_expect(hero.air_phase != previous, "new cast changes pose")
			_expect(hero.pose_stamp(&"glide", 0.0) == 210 * hero.air_phase, "selected key matches cast")
			seen[hero.air_phase] = true
		_expect(seen.size() == 4, "all four authored poses are reachable")
		var before: int = hero.air_phase
		hero.slash()
		levi.pursued.emit(Vector2.ZERO, Vector2.UP)
		hero._process(0.3)
		_expect(hero.air_phase != before and hero.anim.assigned_animation == &"slash_right", "pursuit preserves slash and picks next pose")
	view._drag_fwd = Vector2.RIGHT  # pressed while the camera looked east: a drag down pulls west, launching east
	var pull: Vector2 = view.drag_to_world(Vector2(200, 300)) - view.drag_to_world(Vector2(200, 400))
	var side: Vector2 = view.drag_to_world(Vector2(300, 300)) - view.drag_to_world(Vector2(200, 300))
	_expect(pull.normalized().is_equal_approx(Vector2.RIGHT) and is_equal_approx(pull.length(), 100.0)
		and side.normalized().is_equal_approx(Vector2.DOWN), "drags map relative to the camera (%s, %s)" % [pull, side])
	var gauge := main.hud.get_node("%Gear") as Control
	gauge.show_gear(0.16, 0.72, 3)
	_expect(gauge.get_node("LowGas").visible and gauge.get_node("LowGas").text == "GAS 16%", "low gas includes percentage")
	gauge.show_gear(0.2, 0.72, 3)
	_expect(not gauge.get_node("LowGas").visible, "warning clears at twenty percent")
	var view_button: Button = main.hud.get_node("%ViewButton")
	_expect(not view_button.is_visible_in_tree() and view_button.text.ends_with("越肩") and not view.top_down, "the 3D view starts over the shoulder")
	main.set_paused(true)
	_expect(view_button.is_visible_in_tree() and main.hud.get_node("%ResumeButton").has_focus(), "pause exposes camera and focuses resume")
	view_button.pressed.emit()
	main.set_paused(false)
	var crown: MeshInstance3D = view._tree_meshes[0][0]
	_expect(crown.get_surface_override_material(1) == view.NO_LEAVES and crown.material_overlay == null,
		"top-down hides the tree crowns and their hit flash")
	for kind: Variant in [&"normal", &"abnormal", &"armored", &"boss"]:
		var actor: Variant = view._actor(kind)
		var key: String = view.CHAPTER_MODELS[0] if kind == &"boss" else view.PREVIEW_MODELS[kind]
		if ResourceLoader.exists("res://assets/models/gust/" + key + ".res"):
			_expect(actor.skin_key == key, "%s uses the new skin" % kind)
		actor.strike(kind, 1.0, 0.0)
		var contact: float = {&"normal": 0.6, &"abnormal": 0.1, &"armored": 0.2, &"boss": 0.6}[kind]
		_expect(is_equal_approx(actor.anim.current_animation_position, actor.anim.current_animation_length * contact),
			"%s samples its contact pose on the damage frame" % kind)
		_expect(actor.anim.current_animation == &"giant/strike", "%s attack plays on UAL" % kind)
		actor.queue_free()
	var titan_anim: AnimationPlayer = view._actor(&"normal").anim
	var clips := Array(titan_anim.get_animation_list())
	clips.sort()
	_expect(clips == ["attack-melee-right", "die", "giant/strike", "idle", "walk"], "titans carry their UAL base clips and one special attack (%s)" % [clips])
	_expect(view.top_down and view_button.text.ends_with("俯視") and view._levi.scale.x > 1.0,
		"the camera button switches to the top-down view")
	var saved: RefCounted = Profile.new()
	saved.load_save(0)
	_expect(saved.view == "top", "the camera choice is saved in the profile")
	var a: Vector2 = view.world_to_screen(Vector2(100, 200))
	var b: Vector2 = view.world_to_screen(Vector2(300, 200))
	var q := Vector2(200, 500)
	_expect(a.distance_to(b) > 100.0 and view.drag_to_world(view.world_to_screen(q)).distance_to(q) < 1.0,
		"top-down: the arena fills most of the screen and drags map to the ground under the finger (%.2f)" % a.distance_to(b))
	view_button.pressed.emit()
	_expect(not view.top_down and view._levi.scale.is_equal_approx(Vector3.ONE), "pressing again goes back over the shoulder at true scale")
	_expect(crown.get_surface_override_material(1) == null and crown.material_overlay != null, "the crowns come back over the shoulder")
	levi.force_stop()
	main.wave.clear_all()
	main._drop(&"gear", levi.global_position + Vector2(65, -60), {"id": &"leather", "rarity": 1})
	var key3d: int = main.pickups.get_child(-1).get_instance_id()
	await _ticks(25)
	_expect(view._pickups.has(key3d) and view._pickups[key3d].position.y > 1.0, "gear arcs up towards the 3D waist")
	await _until(func() -> bool: return main.gear_found > 0, "3D gear enters inventory", 2.0)
	await _frames(2)
	_expect(not view._pickups.has(key3d), "remove collected model")
	main.queue_free()
	main = null
	await _frames(2)
	# Fixed-FPS headless frames outrun the real-time WAV mixer after scene teardown.
	if DisplayServer.get_name() == "headless":
		OS.delay_msec(150)
	_expect(root.canvas_cull_mask != 1 or preload("res://scripts/look.gd").bodies_2d, "leaving the battle restores the 2D view")
	MainScript.view_3d = false


## Gaps between solids (bumpers and the four walls) that are open but narrower than 80 px: pinball pockets.
func _narrow_gaps(run: Node2D) -> Array[String]:
	var field: Rect2 = run.playfield
	var solids: Array = []  # [polygon, radius]
	for r: Rect2 in [Rect2(field.position.x - 40, field.position.y, 40, field.size.y), Rect2(field.end.x, field.position.y, 40, field.size.y),
			Rect2(field.position.x, field.position.y - 40, field.size.x, 40), Rect2(field.position.x, field.end.y, field.size.x, 40)]:
		solids.append([_corners(Transform2D(0.0, r.get_center()), r.size), 0.0])
	for b: Node2D in run.bumpers.get_children():
		var shape: Shape2D = b.get_node("Shape").shape
		solids.append([_corners(b.global_transform, shape.size), 0.0] if shape is RectangleShape2D else [PackedVector2Array([b.global_position]), shape.radius])
	var bad: Array[String] = []
	for i: int in solids.size():
		for j: Variant in i:
			var near := _gap(solids[i], solids[j])
			var gap: float = near[0]
			if gap <= 0.5 or gap >= 79.5:
				continue
			# a third building standing in the gap closes it
			var filled := range(solids.size()).any(func(k: int) -> bool: return k != i and k != j and solids[k][0].size() == 4 and Geometry2D.is_point_in_polygon(near[1], solids[k][0]))
			if not filled:
				bad.append("%d-%d %.0f px" % [i, j, gap])
	return bad


func _corners(at: Transform2D, size: Vector2) -> PackedVector2Array:
	var h := size * 0.5
	return at * PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])


## [distance between two solids (0 when they touch), middle of the gap].
func _gap(a: Array, b: Array) -> Array:
	var pa: PackedVector2Array = a[0]
	var pb: PackedVector2Array = b[0]
	if pa.size() == 4 and pb.size() == 4 and not Geometry2D.intersect_polygons(pa, pb).is_empty():
		return [0.0, pa[0]]
	if pa.size() == 1 and Geometry2D.is_point_in_polygon(pa[0], pb) or pb.size() == 1 and Geometry2D.is_point_in_polygon(pb[0], pa):
		return [0.0, pa[0]]
	var best := INF
	var mid := Vector2.ZERO
	for i: int in pa.size():
		for j: int in pb.size():
			var q := Geometry2D.get_closest_points_between_segments(pa[i], pa[(i + 1) % pa.size()], pb[j], pb[(j + 1) % pb.size()])
			if q[0].distance_to(q[1]) < best:
				best = q[0].distance_to(q[1])
				mid = (q[0] + q[1]) * 0.5
	return [best - a[1] - b[1], mid]


## The corners of a building model's ground footprint in 2D px.
func _footprint_px(view: Node3D, building: MeshInstance3D) -> Array[Vector2]:
	var box := building.get_aabb()
	var out: Array[Vector2] = []
	for corner: Variant in [Vector3(0, 0, 0), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var at: Vector3 = building.global_transform * (box.position + box.size * corner)
		out.append(view.origin + Vector2(at.x, at.z) * 8.0)
	return out
