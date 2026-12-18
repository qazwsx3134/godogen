extends "res://addons/proto_kit/test_kit.gd"
## L2: the playable arena. Spec §12 regression scenarios for M1–M2 (combat mechanics).
## Each case starts a run, freezes the wave (no walking, attacks or spawns) and keeps one pending spawn so killing
## the placed titans never ends the wave mid-test. Run flow (waves, upgrades, HP) is in test_run.gd.

const MAIN := "res://scenes/main.tscn"
const SPAWN := Vector2(270, 880)

var main: Node2D
var levi: CharacterBody2D
var kills := 0
var hit_damage: Array = []
var popups: Array = []  # texts of every float text spawned since _fresh()
var numbers: Array = []  # damage number nodes spawned since _fresh()
var trails: Array = []  # slash afterimages spawned since _fresh()
var kill_trauma := 0.0  # highest shake trauma right after a kill (main's handler runs first)
var warnings := 0


func _init() -> void:
	# Never touch the player's real talent save.
	preload("res://scripts/talents.gd").save_path = "user://test_play_talents.json"
	preload("res://scripts/armory.gd").save_path = "user://test_play_armory.json"
	preload("res://scripts/profile.gd").save_path = "user://test_play_profile.json"
	preload("res://scripts/main.gd").autostart = false
	preload("res://scripts/main.gd").view_3d = false
	for path: String in ["user://test_play_talents.json", "user://test_play_armory.json"]:
		DirAccess.remove_absolute(path)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(540, 960)
	_test_relay_clock()
	await _test_lethal_nape_turn()
	await _test_forest_relay()
	await _test_input()
	await _test_touch()
	await _test_ui_and_pause()
	await _test_ten_shots()
	await _test_preview_matches_flight()
	await _test_grapple_hook()
	await _test_hook_assist()
	await _test_torso_relay()
	await _test_kills()
	await _test_wall_shields()
	await _test_pinball_guard()
	await _test_launch_feel()
	main.queue_free()
	await _frames(3)
	for path: String in ["user://test_play_talents.json", "user://test_play_armory.json", "user://test_play_profile.json"]:
		for suffix: String in ["", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	_finish("PLAY")


func _fresh(keep_titans := true) -> void:
	if main:
		main.queue_free()
		await _frames(2)
	main = (load(MAIN) as PackedScene).instantiate()
	# Fixed-step combat fixtures exercise event signals without real-time audio voices.
	main.get_node("%Sfx").voices = 0
	root.add_child(main)
	main.begin_run()
	main.wave.frozen = true
	await physics_frame
	levi = main.player
	if not keep_titans:
		main.wave.clear_all()
	main.wave.pending.append(&"normal")
	kills = 0
	hit_damage = []
	popups = []
	numbers = []
	trails = []
	main.feedback.fx.child_entered_tree.connect(func(n: Node) -> void:
		if n.has_method(&"show_damage"):
			numbers.append(n)
		elif n.get_script() == preload("res://scripts/slash_trail.gd"):
			trails.append(n)
		elif n.has_method(&"show_text"):
			(func() -> void: popups.append(n.label.text)).call_deferred())
	kill_trauma = 0.0
	levi.enemy_killed.connect(func(_id: int, _shot: int, _pos: Vector2) -> void:
		kills += 1
		kill_trauma = maxf(kill_trauma, main.feedback.shake.trauma))
	levi.enemy_hit.connect(func(_id: int, damage: float, _pos: Vector2) -> void: hit_damage.append(damage))


## Clears the arena and places fresh titans at `spots`, optionally with low HP.
func _place(spots: Array, hp := -1.0) -> Array:
	main.wave.clear_all()
	main.wave.pending.append(&"normal")
	var placed: Array = []
	for at: Vector2 in spots:
		var t: Node2D = main.wave.spawn_at(&"normal", at)
		if hp >= 0.0:
			t.hp = hp
		placed.append(t)
	return placed


func _ticks(n: int) -> void:
	for i: Variant in n:
		await physics_frame


func _until_settled(limit := 1200) -> bool:
	for i: Variant in limit:
		await physics_frame
		if levi.state == levi.State.READY:
			return true
	return false


func _test_relay_clock() -> void:
	var window := preload("res://scripts/relay_window.gd").new()
	var events: Array[int] = []
	window.expired.connect(func(id: int) -> void: events.append(id))
	window.begin(7, Vector2.UP)
	window.killed(1, 7)
	window.killed(2, 7)
	window.advance(0.0)
	_expect(window.window_left == window.turn_seconds, "frozen combat time leaves relay open")
	window.turn(Vector2.LEFT)
	window.turn(Vector2.RIGHT)
	_expect(is_equal_approx(window.remaining, window.chain_seconds + window.bonus_seconds), "one extension per window")
	window.advance(3.0)
	window.killed(2, 7)
	window.advance(3.0)
	_expect(events == [7] and window.remaining == 0.0, "expiry fires once and duplicate kills do not restart the chain")
	window.begin(8, Vector2.UP)
	window.killed(3, 7)
	_expect(window.remaining == 0.0, "stale shot ignored")
	window.killed(4, 8)
	window.advance(window.turn_seconds)
	var left: float = window.remaining
	window.turn(Vector2.LEFT)
	_expect(left > 0.0 and window.remaining == left, "missed window does not end the combo or grant time")
	window.finish(8, 2, &"test")
	_expect(window.remaining == 0.0, "settlement closes the window")
	window.free()


func _test_lethal_nape_turn() -> void:
	await _fresh()
	var target: Node2D = _place([SPAWN + Vector2.UP * 180], 1.0)[0]
	target.facing = Vector2.UP
	var changes: Array[bool] = []
	levi.relay.window_changed.connect(func(open: bool) -> void: changes.append(open))
	levi.launch(Vector2.UP * levi.cfg.max_launch_speed)
	await _until(func() -> bool: return kills == 1, "lethal nape strike")
	_expect(changes == [true] and trails.size() == 2, "lethal nape grants one window and a crossing slash")
	_expect(main.clock.focus_left == main.clock.focus_seconds and main.clock.hit_stop_left > 0.0,
		"hit stop precedes the slow interval")
	levi.air_turns_left = 1
	_mouse(Vector2(180, 500), true)
	await _frames(1)
	_expect(levi.state == levi.State.REAIM, "accept drag during impact freeze")
	levi.step(levi.relay.turn_seconds)
	_mouse(Vector2(280, 500), false)
	_expect(changes == [true, false] and levi.state == levi.State.FLYING and levi.air_turns_left == 1,
		"holding beyond the window resumes flight without spending a talent")
	levi.force_stop()


func _test_forest_relay() -> void:
	var director := preload("res://scripts/main.gd")
	director.chapter = 1
	for manual: Variant in [false, true]:
		director.view_3d = manual
		await _fresh()
		if manual:
			main.get_node("View3D").set_top_down(false)
		main.wave.frozen = false
		var third: Node2D = main.wave.titans[2]
		var third_id: int = third.id
		var cut: Array[int] = []
		var awarded: Array[float] = []
		var totals: Array[int] = []
		levi.enemy_killed.connect(func(id: int, _shot: int, _at: Vector2) -> void: cut.append(id))
		levi.relay.extended.connect(func(seconds: float) -> void: awarded.append(seconds))
		levi.shot_finished.connect(func(_id: int, count: int, _why: StringName) -> void: totals.append(count))
		levi.launch(Vector2.UP * levi.cfg.max_launch_speed)
		await _until(func() -> bool: return cut.size() == 1, "first automatic kill")
		_expect(levi.relay.window_left > 0.0 and main.clock.focus_left > 0.0, "first kill opens free slow turn")
		await _until(func() -> bool: return cut.size() == 2, "forest opens a turn after two automatic kills")
		_expect(cut.size() == 2 and main.feedback.relay_active, "opening pair gives a visible cue")
		if manual and is_instance_valid(third):
			var view: Node3D = main.get_node("View3D")
			var at: Vector2 = view.world_to_screen(third.position, 5.0)
			_expect(root.get_visible_rect().grow(-30).has_point(at), "third target visible in portrait chase camera")
			await _ticks(12)
			_expect(is_equal_approx(view._levi.anim.speed_scale, main.clock.focus_scale * (1.0 if view._h3d else 1.6)), "flight animation follows combat slowdown")
			var start := Vector2(210, 540)
			_mouse(start, true)
			await _frames(2)
			var end := start - levi.position.direction_to(third.position) * 145.0
			_move(end)
			_mouse(end, false)
			await _until(func() -> bool: return cut.has(third_id), "manual turn reaches the offset target")
			_expect(awarded.size() == 1 and levi.best_combo >= 3 and levi.relay.window_left > 0.0, "manual turn extends chain and third kill reopens the window")
		else:
			await _until(func() -> bool: return levi.relay.window_left <= 0.0, "turn window passes")
			_expect(awarded.is_empty() and not cut.has(third_id) and levi.state == levi.State.FLYING, "missing the turn leaves flight active")
			levi.relay.advance(3.0)
			_expect(levi.combo == 0 and levi.shot_kills >= 2, "timeout only resets the streak")
			if is_instance_valid(third) and not third.dead:
				levi._hit_titan(third, third.position)
				_expect(levi.combo == 1 and levi.shot_kills == 3 and levi.best_combo == 2, "new streak keeps prior shot kills and peak")
		levi.force_stop()
		_expect(totals == [cut.size()] and not main.feedback.relay_active, "full shot paid once, no stale cue")
	director.chapter = 0
	director.view_3d = false


func _test_input() -> void:
	await _fresh()
	_expect(levi.energy == 0.0 and not levi.spin_ready() and not levi.abilities.has(&"chain_pursuit"),
		"run starts with no spin energy and no pursuit")

	await _tap(SPAWN)
	_expect(levi.shot_id == 0 and levi.state == levi.State.READY, "tap on Levi does not launch")

	await _drag(SPAWN + Vector2(80, 0), SPAWN + Vector2(80, 100), 0.05)
	_expect(levi.shot_id == 0, "press outside the hit radius does not capture")

	_mouse(SPAWN + Vector2(20, 0), true)  # offset press inside the 40 px hit area
	await _frames(1)
	_expect(levi.state == levi.State.AIMING and main.clock.aiming, "press near Levi starts aiming and slows time")
	_expect(levi.aim_vector() == Vector2.ZERO, "anchor is the press point: no phantom power")
	_move(SPAWN + Vector2(-80, 20))
	await _frames(1)
	_expect(levi.preview.size() >= 2, "aiming shows a predicted path")
	var gas_before: float = levi.gas
	await _ticks(10)
	_expect(levi.global_position == SPAWN and levi.gas == gas_before, "aiming keeps Levi fixed and spends no gas")
	_mouse(SPAWN + Vector2(-80, 20), false)
	await _frames(1)
	_expect(levi.shot_id == 1 and levi.state == levi.State.FLYING, "release launches")
	_expect(levi.velocity.x > 0.0 and levi.velocity.y < 0.0, "drag left-down launches right-up")
	_expect(not main.clock.aiming, "release restores normal time")

	_expect(await _until_settled(), "first shot settles")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	_mouse(levi.global_position, true)
	await _frames(1)
	_move(levi.global_position + Vector2(0, 120))
	await _frames(1)
	root.push_input(esc)
	await _frames(1)
	_mouse(levi.global_position + Vector2(0, 120), false)
	await _frames(1)
	_expect(levi.shot_id == 1 and levi.state == levi.State.READY, "Escape cancels aim without firing")

	_mouse(levi.global_position, true)
	await _frames(1)
	_move(levi.global_position + Vector2(0, 120))
	levi.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_mouse(levi.global_position + Vector2(0, 120), false)
	await _frames(1)
	_expect(levi.shot_id == 1 and not main.clock.aiming, "focus loss cancels aim without firing")


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = pressed
	root.push_input(t, true)
	# Godot's emulated mouse copy of the same touch must be ignored.
	var m := InputEventMouseButton.new()
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = at
	m.pressed = pressed
	root.push_input(m, true)


func _test_touch() -> void:
	await _fresh()
	_touch(0, SPAWN, true)
	await _frames(1)
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.position = SPAWN
	second.pressed = false
	root.push_input(second, true)  # another finger lifting must not fire
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = SPAWN + Vector2(0, 100)
	root.push_input(drag, true)
	await _frames(1)
	_expect(levi.shot_id == 0 and levi.state == levi.State.AIMING, "only the capturing finger controls the aim")
	_touch(0, SPAWN + Vector2(0, 100), false)
	await _frames(1)
	_expect(levi.shot_id == 1 and levi.velocity.y < 0.0, "touch drag down launches up exactly once")

	await _until_settled()
	_touch(0, levi.global_position, true)
	await _frames(1)
	var cancel := InputEventScreenTouch.new()
	cancel.index = 0
	cancel.canceled = true
	root.push_input(cancel, true)
	await _frames(1)
	_touch(0, levi.global_position + Vector2(0, 100), false)
	await _frames(1)
	_expect(levi.shot_id == 1 and levi.state == levi.State.READY, "touch cancel never launches")


func _test_ui_and_pause() -> void:
	await _fresh()
	await _press(main.hud.get_node("%PauseButton"))
	_expect(main.clock.paused and levi.shot_id == 0, "pause button pauses without firing")
	await _drag(SPAWN, SPAWN + Vector2(0, 100), 0.05)
	_expect(levi.shot_id == 0, "no shot under the pause panel")
	await _press(main.hud.get_node("%ResumeButton"))
	_expect(not main.clock.paused, "resume")

	levi.launch(Vector2(0, -900))
	await _ticks(5)
	main.set_paused(true)
	var pos: Vector2 = levi.global_position
	var gas: float = levi.gas
	var time: float = levi.flight_time
	await _ticks(30)
	_expect(levi.global_position == pos and levi.gas == gas and levi.flight_time == time, "pause freezes flight and gas")
	main.set_paused(false)
	await _ticks(2)
	_expect(levi.global_position != pos, "flight resumes after pause")


func _test_ten_shots() -> void:
	await _fresh()
	var inner: Rect2 = main.playfield.grow(-levi.cfg.body_radius + 0.5)
	var all_inside := true
	var all_settled := true
	var max_speed := 0.0
	for i: int in 10:
		var dir := Vector2.UP.rotated(TAU * i / 10.0 + 0.3)
		levi.launch(dir * levi.cfg.max_launch_speed)
		var start_shot: int = levi.shot_id
		for f: int in 1200:
			await physics_frame
			all_inside = all_inside and inner.has_point(levi.global_position)
			max_speed = maxf(max_speed, levi.velocity.length())
			if levi.state == levi.State.READY:
				break
		all_settled = all_settled and levi.state == levi.State.READY and levi.shot_id == start_shot
	_expect(all_settled, "10 consecutive max-power shots all settle")
	_expect(all_inside, "Levi never leaves the arena")
	_expect(max_speed <= levi.cfg.speed_cap + 0.01, "speed stays within cap (max %.0f)" % max_speed)
	_expect(levi.gas >= 0.0 and levi.gas <= levi.gas_capacity(), "gas stays in range")


func _test_preview_matches_flight() -> void:
	await _fresh(false)
	var v := Vector2(1000, -150)
	var old_length: float = levi.cfg.preview_length
	levi.cfg.preview_length = 940.0
	var predicted: PackedVector2Array = levi.predict(v)
	levi.cfg.preview_length = old_length
	_expect(predicted.size() >= 3, "preview finds a wall rebound")
	var contacts: Array = []
	levi.bounced.connect(func(_p: Vector2, _b: bool) -> void: contacts.append(levi.global_position))
	levi.launch(v)
	await _until_settled()
	_expect(contacts.size() >= 1 and contacts[0].distance_to(predicted[1]) < 1.0,
		"first predicted rebound matches real flight (%s vs %s)" % [predicted[1], contacts[0] if contacts else null])
	_expect(contacts.size() >= 2 and predicted.size() > 4, "preview samples the swing between two impacts")
	if contacts.size() >= 2:
		var miss := INF
		for point: Variant in predicted:
			miss = minf(miss, point.distance_to(contacts[1]))
		_expect(miss < 1.5, "predicted rebound after the swing matches real flight within 1.5 px, miss %f" % miss)


## ODM grapple (user 2026-12-11): the launch first fires a hook straight ahead onto the solid Levi will strike; he
## creeps until it lands, then changes anchors as he passes side trees on long crossings.
func _test_grapple_hook() -> void:
	await _fresh(false)
	var v := Vector2(1000, -150)
	var start := levi.global_position
	var fired: Array = []  # anchor of each hook
	var struck: Array = []  # Levi's center at each rebound
	levi.hook_fired.connect(func(at: Vector2) -> void:
		_expect(levi.global_position.distance_to(at) <= levi.cfg.rope_max_length, "every tether stays in range")
		fired.append(at)
	)
	levi.bounced.connect(func(_p: Vector2, _b: bool) -> void: struck.append(levi.global_position))
	levi.launch(v)
	var a: Vector2 = fired[0] if fired else start
	_expect(fired.size() == 1 and levi.anchored and (a - start).normalized().dot(v.normalized()) > 0.99,
		"the launch fires a hook straight ahead")
	var dt := 1.0 / Engine.physics_ticks_per_second
	await _ticks(1)
	var creep := levi.global_position.distance_to(start)
	_expect(creep > 0.0 and creep < v.length() * dt * 0.5, "Levi creeps while the hook flies out (%.1f px)" % creep)
	while levi.hook_wait > 0.0 and fired.size() == 1:
		await _ticks(1)
	var p0 := levi.global_position
	await _ticks(1)
	var first_pull := levi.global_position.distance_to(p0) / (levi.velocity.length() * dt)
	_expect(first_pull >= levi.cfg.hook_creep - 0.01 and first_pull < 0.6, "tension builds as the reel takes up the cable")
	await _frames(2)  # process_frame fires before the nodes' _process: wait for one full frame
	var cables: Array = main.feedback._cables
	_expect(cables.size() == 2 and cables[0].points.size() == 2 and cables[0].points[1].distance_to(a) <= 4.01
		and cables[0].modulate.a == 1.0, "a pair of cables reaches the anchor")
	await _until(func() -> bool: return struck.size() >= 2, "two rebounds", 3.0)
	var reach: float = levi.cfg.body_radius + 1.0
	_expect(struck.size() >= 2 and fired.size() >= 2 and fired[0].distance_to(struck[0]) <= reach,
		"first direct reel reaches the wall")
	if struck.size() >= 2:
		var straight := Vector2(-v.x, v.y).normalized()
		_expect(absf(straight.cross(struck[1] - struck[0])) > 10.0, "side hook bends the flight away from a straight bounce")
	var side_tree: Node2D = main.bumpers.get_child(3)
	_expect(fired.size() >= 2 and absf(fired[1].distance_to(side_tree.global_position) - side_tree.radius()) < 1.0,
		"an out-of-range wall uses the side tree to enter a swing")
	await _until_settled()
	_expect(not levi.anchored, "landing lets go of the hook")
	levi.global_position = SPAWN
	var saved_range: float = levi.cfg.rope_max_length
	levi.cfg.rope_max_length = 18.0
	var shots := fired.size()
	levi.launch(Vector2.UP * 500.0)
	_expect(not levi.anchored and shots == fired.size(), "no phantom hook in empty space")
	levi.cfg.rope_max_length = saved_range


func _test_hook_assist() -> void:
	await _fresh(false)
	var start: Vector2 = levi.position
	var bodies := _place([start + Vector2(29, -225), start + Vector2(0, -278)], 9999.0)
	_expect(levi._torso_ahead(start, Vector2.UP) == bodies[1], "direct line takes priority over a glancing target")
	bodies[1].position = start + Vector2(0, 70)
	_expect(levi._torso_ahead(start, Vector2.UP) == bodies[0], "gentle assist on a near miss")
	bodies[0].position = start + Vector2(38, -120)
	_expect(levi._torso_ahead(start, Vector2.UP) == null, "launch respects intentional off-axis aim")
	_expect(levi._torso_ahead(start, Vector2.UP, true) == bodies[0], "rebound can recover a nearby forward target")
	bodies[0].position = start + Vector2(38, 30)
	_expect(levi.pursuit_target(start, Vector2.UP) == null, "no pursuit U-turn when every target is behind")
	bodies[0].position = start + Vector2(40, -300)
	levi.launch(Vector2.UP * 900)
	await _until(func() -> bool: return not hit_damage.is_empty(), "assisted flight contacts the intended torso", 2.0)
	_expect(bodies[0].hp < 9999.0, "assist converts a near miss to a hit")
	levi.force_stop()


func _test_torso_relay() -> void:
	await _fresh(false)
	var near := SPAWN + Vector2.UP * 125
	var far := SPAWN + Vector2.UP * 290
	var bodies := _place([far, near], 9999.0)
	var fired: Array[Vector2] = []
	levi.hook_fired.connect(func(point: Vector2) -> void: fired.append(point))
	levi.launch(Vector2.UP * 850)
	_expect(levi.titan_anchor == bodies[1] and fired[0] == near, "nearest torso wins over the scenery without a talent")
	bodies[1].global_position.x += 3
	await _ticks(2)
	_expect(levi.anchor == bodies[1].global_position, "anchor follows the moving torso")
	await _until(func() -> bool: return levi.velocity.x > 0.05, "moving torso pulls the flight sideways", 0.4)
	await _until(func() -> bool: return main.feedback._latched, "cable bites on contact", 0.15)
	_expect(main.feedback._cables[0].width > 3.0, "tension glint")
	await _until(func() -> bool: return fired.size() >= 2, "relay after passing first torso", 1.0)
	_expect(levi.titan_anchor == bodies[0] and levi.hook_wait < 0, "next torso catches without slowing for another launch")
	await _until(func() -> bool: return fired.size() >= 3, "second torso relays to surroundings", 1.0)
	main.feedback.reduced_motion = true
	await _ticks(2)
	_expect(main.feedback._cables[0].width == 3.0 and main.feedback.shake.shake_scale == 0.0, "steady cable and camera")
	_expect(levi.titan_anchor == null and levi.anchored and not bodies[0].dead, "pass-through returns to terrain even without a kill")
	await _until_settled()


func _test_kills() -> void:
	# A fresh titan survives one max-power hit, shows the damage, and dies to the follow-up.
	await _fresh()
	var target: Node2D = _place([SPAWN + Vector2(0, -150)])[0]
	levi.launch(Vector2(0, -levi.cfg.max_launch_speed))
	await _until(func() -> bool: return not hit_damage.is_empty(), "first hit", 1.0)
	_expect(hit_damage.size() == 1 and not target.dead, "one max-power hit does not kill (dealt %s)" % [hit_damage])
	_expect(hit_damage.size() == 1 and is_equal_approx(target.hp, target.max_hp - hit_damage[0]), "hit lowers HP by the shown damage")
	_expect(hit_damage.size() == 1 and hit_damage[0] > 20.0, "fast hit deals boosted damage")
	_expect(numbers.size() == 1 and hit_damage.size() == 1 and numbers[0].text == str(roundi(hit_damage[0])),
		"damage number shows the dealt damage")
	_expect(trails.size() == 1 and not trails[0].heavy, "a hit leaves one blade afterimage across the titan")
	_expect(main.feedback.shake.trauma == 0.0, "an ordinary hit does not shake the screen")
	# Stacking uses a real-time window, so time two direct hits back to back instead of the flight's.
	main.feedback._on_enemy_hit(target.id, 12.0, target.global_position)
	main.feedback._on_enemy_hit(target.id, 13.0, target.global_position)
	_expect(numbers.size() == 3 and numbers[2].position.y < numbers[1].position.y - 12.0, "a quick second hit stacks above the first number")
	_expect(numbers[1].position.y - numbers[2].position.y < 24.0 and numbers[2].get_index() > numbers[1].get_index(),
		"stacked numbers overlap and the newer one draws on top")
	var n: Node2D = numbers[2]
	var peak := 0.0
	for i: int in 21:
		peak = maxf(peak, n.pop_scale(n.pop_time * i / 20.0))
	_expect(n.pop_scale(0.0) < 0.3 and peak > 1.15 and is_equal_approx(n.pop_scale(n.pop_time), 1.0),
		"a digit pops from small, overshoots (%.2f), then settles at full size" % peak)
	main.feedback._on_enemy_hit(target.id, levi.cfg.base_damage * 1.6, target.global_position)
	_expect(numbers.size() == 4 and numbers[3].critical and not numbers[2].critical, "boosted hit shows as critical")
	_expect(target.take_hit(99.0) and kills == 0, "a second hit kills (direct call, no player kill event)")

	# Piercing: three weakened titans in a line die to one shot; every death counted once.
	await _fresh()
	var line := _place([SPAWN + Vector2(0, -120), SPAWN + Vector2(0, -220), SPAWN + Vector2(0, -320)], 1.0)
	levi.launch(Vector2(0, -levi.cfg.max_launch_speed))
	await _until_settled()
	var dead: int = line.filter(func(t: Variant) -> bool: return not is_instance_valid(t) or t.dead).size()  # dead ones free themselves
	_expect(levi.shot_kills == 3 and kills == 3 and dead == 3 and levi.run_kills == 3, "one shot pierces three titans (shot %d, kills %d, dead %d, run %d)" % [levi.shot_kills, kills, dead, levi.run_kills])
	_expect(levi.best_combo == 3, "best combo tracked")
	_expect(trails.size() == 3 and trails.all(func(t: Variant) -> bool: return not is_instance_valid(t) or t.heavy), "each kill leaves a heavy afterimage")
	_expect(kill_trauma > 0.0, "kills shake the screen")
	_expect(popups.has("2 連斬！") and popups.has("3 連斬！"), "combo text pops up at each chained kill (%s)" % [popups])

	# Three titans inside one tick of travel: each counts once.
	await _fresh()
	var trio := _place([SPAWN + Vector2(0, -45), SPAWN + Vector2(0, -48), SPAWN + Vector2(0, -51)], 1.0)
	levi.launch(Vector2(0, -1000))
	levi.hook_wait = -levi.REEL_RAMP  # fully tensioned reel
	await _ticks(1)
	_expect(kills == 3 and levi.combo == 3, "three kills in one tick each count once (%d)" % kills)
	_expect(is_instance_valid(trio[0]) and not trio[0].take_hit(99.0) and kills == 3, "dead titan cannot be killed again")
	await _until_settled()
	var gas_now: float = levi.gas
	levi.launch(Vector2(0, -500))
	_expect(levi.combo == 0 and levi.gas == gas_now, "new launch resets the combo but gas carries over")


## A titan right behind a tree is shielded: the slash stops at the solid contact.
func _test_wall_shields() -> void:
	await _fresh()
	var tree: Node2D = main.bumpers.get_child(2)  # (270, 500)
	var titan: Node2D = _place([tree.global_position + Vector2(0, -75)], 1.0)[0]
	levi.global_position = tree.global_position + Vector2(0, 150)
	levi.launch(Vector2(0, -900))
	await _ticks(30)
	_expect(not titan.dead and kills == 0, "titan behind a tree is not hit through it")
	_expect(levi.velocity.y > 0.0, "tree reflects Levi")


## Two trees 40 px apart: shot straight across, Levi would ping between them (tree boosts keep his speed) until the
## 12 s cap. The pinball guard ends the shot in the pocket instead; with the guard off he is still bouncing.
func _test_pinball_guard() -> void:
	for guard: Variant in [false, true]:
		await _fresh(false)
		levi.cfg = levi.cfg.duplicate()
		if not guard:
			levi.cfg.trap_bounces = 100000
		var left: Node2D = main.bumpers.get_child(2)  # (270, 500), radius 22
		var right: Node2D = main.bumpers.get_child(0)
		right.global_position = left.global_position + Vector2(84, 0)
		levi.global_position = left.global_position + Vector2(42, 0)
		var why: Array[StringName] = []
		levi.shot_finished.connect(func(_id: int, _k: int, reason: StringName) -> void: why.append(reason))
		levi.launch(Vector2.RIGHT * levi.cfg.max_launch_speed)
		await _ticks(90)
		if guard:
			_expect(why == [&"trapped"] and levi.state != levi.State.FLYING, "pinball between two trees ends the shot (%s)" % [why])
		else:
			_expect(why.is_empty() and levi.state == levi.State.FLYING, "without the guard Levi keeps bouncing in the pocket")


## Launch stretches Levi and ticks the phone; landing squashes and both spring back; a kill buzzes harder; being
## hurt freezes combat for a moment.
func _test_launch_feel() -> void:
	await _fresh()
	var buzzes: Array[float] = []
	main.feedback.haptics.vibrated.connect(func(_ms: int, amp: float) -> void: buzzes.append(amp))
	_place([SPAWN + Vector2(0, -150)], 1.0)
	levi.launch(Vector2(0, -levi.cfg.max_launch_speed))
	_expect(main.feedback.pop < -0.5, "launch stretches the body (pop %.2f)" % main.feedback.pop)
	_expect(buzzes.size() >= 1 and buzzes[0] < 0.5, "launch is a light buzz (%s)" % [buzzes])
	await _until(func() -> bool: return kills > 0, "first kill", 1.0)
	_expect(kills == 1 and buzzes.size() >= 2 and buzzes[-1] > buzzes[0], "a kill buzzes harder than the launch (%s)" % [buzzes])
	var landed: Array[float] = []
	levi.shot_finished.connect(func(_id: int, _k: int, _r: StringName) -> void: landed.append(main.feedback.pop))
	await _until_settled()
	var landed_pop: float = landed[0] if landed.size() > 0 else 0.0
	_expect(landed_pop > 0.3, "landing squashes the body (pop %.2f)" % landed_pop)
	await create_timer(0.4).timeout
	_expect(absf(main.feedback.pop) < 0.01, "the body springs back to rest (pop %.3f)" % main.feedback.pop)
	await create_timer(0.2).timeout  # past the hit-stop cooldown
	main.feedback.player_hurt(levi.global_position)
	_expect(main.clock.hit_stop_left > 0.0, "being hurt freezes combat briefly")
