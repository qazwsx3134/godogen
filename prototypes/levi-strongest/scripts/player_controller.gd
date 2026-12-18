extends CharacterBody2D
## Levi: the only authority for player motion and shot state (spec §4.2).
## Input capture lives here too, including the air turn (talent): during a flight, press anywhere and drag to re-aim
## once per charge; Levi hangs in place (world slowed like aiming) and the release replaces his velocity.
## Main drives step(combat_dt) once per physics tick, after the clock.

signal shot_started(shot_id: int, initial_velocity: Vector2)
signal shot_finished(shot_id: int, kills: int, reason: StringName)
signal enemy_hit(target_id: int, damage: float, hit_position: Vector2)
signal enemy_killed(target_id: int, shot_id: int, hit_position: Vector2)
signal bounced(hit_position: Vector2, bumper: bool)
signal pursued(from: Vector2, to: Vector2)
signal blocked(hit_position: Vector2)  ## armored front bounced the blade
signal nape_struck(target_id: int, hit_position: Vector2)  ## emitted just before that hit's enemy_hit
## A wall or tree took an impact (presentation: cracks). `tree` is the bumper, null for a wall.
signal surface_hit(at: Vector2, normal: Vector2, speed: float, tree: Node2D)
signal blade_swapped(spares_left: int)
signal spin_started
signal air_turned(velocity: Vector2)
signal aim_started
signal body_bumped
signal hook_fired(anchor: Vector2)  ## launch, bounce and air turn: the grapple shoots straight ahead

enum State { READY, AIMING, FLYING, RECOVERING, DISABLED, REAIM }

const Rules = preload("res://scripts/combat_rules.gd")
const Talents = preload("res://scripts/talents.gd")
const Armory = preload("res://scripts/armory.gd")
const BuildStats = preload("res://scripts/build_stats.gd")
const SoldierLook = preload("res://scripts/soldier_look.gd")
const Look = preload("res://scripts/look.gd")
const MOUSE_POINTER := -100
const NO_POINTER := -1
const TRAIL_POINTS := 14

var cfg: CombatConfig
var clock: Node
var titans: Array = []
var bounds := Rect2(0, 100, 540, 760)

var state := State.READY
## Talents + equipped gear (scripts/build_stats.gd). Read-only here.
var abilities: RefCounted = BuildStats.new(Talents.new(), Armory.new())

var shot_id := 0
@onready var relay: Node = %RelayWindow
var shot_kills := 0
var _using_free_turn := false
var combo := 0
var best_combo := 0
var run_kills := 0
## Run resources that carry over between shots; RunDirector refills them at run start, drops top them up.
var gas := 10.0
var sharpness := 1.0
var spare_blades := 4
var energy := 0.0
var spin_left := 0.0
var flight_time := 0.0
var air_turns_left := 0
var preview: PackedVector2Array = []
## Pursuit grapple: the titan Levi is reeling toward (steers him until hit, lost, or `pursuit_hook_time` runs out).
var hook_target: Node2D = null
## Grapple anchor fired at each launch, bounce and air turn (cfg Grapple). The first choice is straight ahead; when
## there is no reachable surface on that line, a nearby surface supports an arc.
## Let go once Levi hits something, releases on the tangent, lands or a pursuit hooks a titan.
## A pass-through hook tracks the torso, independently of the pursuit talent.
var titan_anchor: Node2D = null
var anchor_wood := false
var anchor := Vector2.ZERO
var _swing := Rules.Swing.new()
var anchored := false
var hook_wait := 0.0  ## > 0 while the hook is still flying out (Levi creeps)

var _pointer := NO_POINTER
var _anchor := Vector2.ZERO
var _aim_point := Vector2.ZERO
var _recover_left := 0.0
var _last_hit := {}  # titan id -> flight_time of last hit (per shot)
var _trail: PackedVector2Array = []
var _impacts := PackedVector3Array()  # recent bounces this shot: x, y, flight_time (pinball guard)
var _next_hook_check := 0.0
var _probe := KinematicCollision2D.new()

var _facing := Vector2.UP
var _pursuits := 0
var _last_pursuit := -INF
var _spin_angle := 0.0
var _hook_left := 0.0
var _incoming := Vector2.ZERO  # velocity held during an air turn; restored on cancel
## 2.5D view (scripts/view3d.gd): screen -> ground point, and "does this press land on Levi's body". Unset = plain 2D.
var screen_to_world: Callable
var press_hits: Callable


func _ready() -> void:
	shot_started.connect(relay.begin)
	shot_finished.connect(relay.finish)
	air_turned.connect(relay.turn)
	enemy_killed.connect(func(target: int, id: int, _at: Vector2) -> void:
		relay.killed(target, id))
	relay.expired.connect(func(id: int) -> void:
		if id == shot_id:
			combo = 0)


func setup(config: CombatConfig, combat_clock: Node, targets: Array, arena: Rect2, build: RefCounted) -> void:
	cfg = config
	clock = combat_clock
	titans = targets
	bounds = arena
	abilities = build
	refill()


## Full gas and blades, no energy: the start of a run.
func refill() -> void:
	gas = gas_capacity()
	sharpness = 1.0
	spare_blades = cfg.spare_blades + abilities.spare_blade_bonus()
	energy = 0.0
	spin_left = 0.0


func gas_capacity() -> float:
	return cfg.gas_max * abilities.gas_max_multiplier()


func spin_ready() -> bool:
	return energy >= cfg.energy_max and state == State.FLYING and spin_left <= 0.0


## The spin skill: only from a full energy bar, only in flight. Returns true when it started.
func activate_spin() -> bool:
	if not spin_ready():
		return false
	energy = 0.0
	spin_left = cfg.spin_duration + abilities.spin_duration_bonus()
	# Ultimate: burst forward along the current path; _fly keeps that speed for the whole spin.
	velocity = velocity.normalized() * minf(maxf(velocity.length() * cfg.spin_speed_boost, cfg.spin_min_speed), cfg.speed_cap)
	spin_started.emit()
	return true


func blade_multiplier() -> float:
	return lerpf(cfg.dull_damage_multiplier, 1.0, sharpness)


func _wear_blade() -> void:
	sharpness -= cfg.blade_wear_per_hit * abilities.blade_wear_multiplier()
	if sharpness > 0.0:
		return
	if spare_blades > 0:
		spare_blades -= 1
		sharpness = 1.0
		blade_swapped.emit(spare_blades)
	else:
		sharpness = 0.0


func _gain_energy(amount: float) -> void:
	if spin_left <= 0.0:
		energy = minf(energy + amount * abilities.energy_multiplier(), cfg.energy_max)


## Gameplay input only during active waves. Disabling cancels any aim; a flight is left to force_stop().
func set_enabled(enabled: bool) -> void:
	if not enabled:
		cancel_aim()
		state = State.DISABLED
	elif state == State.DISABLED:
		state = State.READY
	queue_redraw()


## Between waves only: back to a safe spot, no motion.
func reset_to(at: Vector2) -> void:
	relay.reset()
	_using_free_turn = false
	global_position = at
	_swing.attach(Vector2.INF)
	anchored = false
	titan_anchor = null
	anchor = at
	hook_target = null
	hook_wait = 0.0
	_hook_left = 0.0
	velocity = Vector2.ZERO
	_trail = PackedVector2Array()
	if state != State.DISABLED:
		state = State.READY


## Stops a flight safely (wave clear). Counts as a normal shot end.
func force_stop() -> void:
	cancel_aim()
	if state == State.FLYING:
		_settle(&"wave_clear")


## Basic enemy attacks only land on a stationary Levi (spec §7.2): not while aiming or flying.
func is_vulnerable() -> bool:
	return state == State.READY or state == State.RECOVERING


func spinning() -> bool:
	return spin_left > 0.0 and state == State.FLYING


func attack_reach() -> float:
	if spinning():
		return cfg.spin_radius + abilities.spin_radius_bonus() + abilities.reach_bonus()
	return cfg.slash_reach + abilities.reach_bonus()


## Out of gas: the launch still works, but only at minimum power (no softlock).
func launch_velocity_for(drag: Vector2) -> Vector2:
	var v := Rules.launch_velocity(drag, cfg)
	if v == Vector2.ZERO:
		return v
	if gas <= 0.0:
		return v.normalized() * cfg.min_launch_speed
	return (v * abilities.launch_multiplier()).limit_length(cfg.speed_cap)


# --- Input ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		cancel_aim()
		return
	if clock == null or clock.paused:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Touch already arrives as ScreenTouch; skip the mouse copy Godot emulates from it.
		if mb.button_index != MOUSE_BUTTON_LEFT or mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_on_pointer(MOUSE_POINTER, mb.pressed, mb.position)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _pointer == MOUSE_POINTER and mm.device != InputEvent.DEVICE_ID_EMULATION:
			_on_drag(mm.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.canceled:
			if st.index == _pointer:
				cancel_aim()
			return
		_on_pointer(st.index, st.pressed, st.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _pointer:
			_on_drag(sd.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_aim()


func _to_world(screen: Vector2) -> Vector2:
	if screen_to_world.is_valid():
		return screen_to_world.call(screen)
	return get_canvas_transform().affine_inverse() * screen


func _on_pointer(id: int, pressed: bool, screen: Vector2) -> void:
	var world := _to_world(screen)
	var free_turn: bool = relay.window_left > 0.0
	if pressed and state == State.FLYING and (free_turn or air_turns_left > 0) and _pointer == NO_POINTER:
		_using_free_turn = free_turn
		_begin_air_turn(id, world)
		get_viewport().set_input_as_handled()
		return
	if pressed:
		if state != State.READY or _pointer != NO_POINTER:
			return
		var near: bool = press_hits.call(screen, global_position, cfg.input_hit_radius * 1.5) if press_hits.is_valid() \
			else world.distance_to(global_position) <= cfg.input_hit_radius
		if not near:
			return
		_pointer = id
		_anchor = world
		_aim_point = world
		state = State.AIMING
		aim_started.emit()
		clock.aiming = true
		_update_preview()
		get_viewport().set_input_as_handled()
	elif id == _pointer and state == State.REAIM:
		_aim_point = world
		var turn := launch_velocity_for(_anchor - _aim_point)
		if turn == Vector2.ZERO:
			cancel_aim()
		else:
			if not free_turn:
				if _using_free_turn or air_turns_left <= 0:
					cancel_aim()
					return
				air_turns_left -= 1
			hook_target = null
			velocity = turn
			state = State.FLYING
			_release_pointer()
			air_turned.emit(turn)
			_fire_hook()
		get_viewport().set_input_as_handled()
	elif id == _pointer:
		_aim_point = world
		var v := launch_velocity_for(_anchor - _aim_point)
		if v == Vector2.ZERO:
			cancel_aim()
		else:
			_release_pointer()
			launch(v)
		get_viewport().set_input_as_handled()


func _begin_air_turn(id: int, world: Vector2) -> void:
	_pointer = id
	_anchor = world
	_aim_point = world
	_incoming = velocity
	velocity = Vector2.ZERO
	anchored = false
	titan_anchor = null
	state = State.REAIM
	aim_started.emit()
	clock.aiming = true
	_update_preview()


func _on_drag(screen: Vector2) -> void:
	if state != State.AIMING and state != State.REAIM:
		return
	_aim_point = _to_world(screen)
	_update_preview()


## Escape, touch cancel, focus loss and pause all end a captured gesture without firing.
func cancel_aim() -> void:
	if state == State.AIMING:
		state = State.READY
	elif state == State.REAIM:
		velocity = _incoming
		state = State.FLYING
	_release_pointer()


func _release_pointer() -> void:
	_pointer = NO_POINTER
	preview = PackedVector2Array()
	if clock:
		clock.aiming = false
	queue_redraw()


func aim_vector() -> Vector2:
	return _anchor - _aim_point


# --- Shot -------------------------------------------------------------------

func launch(v: Vector2) -> void:
	shot_id += 1
	shot_kills = 0
	combo = 0
	flight_time = 0.0
	spin_left = 0.0
	_pursuits = 0
	_last_pursuit = -INF
	hook_target = null
	air_turns_left = abilities.air_turns()
	_last_hit.clear()
	_trail = PackedVector2Array([global_position])
	_impacts.clear()
	velocity = v
	state = State.FLYING
	shot_started.emit(shot_id, v)
	_fire_hook()


func _fire_hook(relay := false, rebound := false) -> void:
	_next_hook_check = flight_time + 0.12
	if not relay:
		hook_wait = cfg.hook_fire_time
	titan_anchor = _torso_ahead(global_position, velocity, rebound)
	_swing.attach(titan_anchor.global_position if titan_anchor else _find_anchor(global_position, velocity))
	anchored = _swing.point != Vector2.INF
	if anchored:
		anchor = _swing.point
		hook_fired.emit(anchor)


## Preserve intentional direct shots. Assist near misses only against pass-through
## bodies, so a slight miss cannot turn into an unwanted solid-body rebound.
func _torso_ahead(pos: Vector2, v: Vector2, rebound := false) -> Node2D:
	var dir := v.normalized()
	var best: Node2D = null
	var best_score := INF
	var cone := cos(deg_to_rad(cfg.rebound_assist_angle_deg if rebound else cfg.hook_assist_angle_deg))
	for titan: Variant in titans:
		if not is_instance_valid(titan) or titan.dead or titan.is_queued_for_deletion():
			continue
		var offset: Vector2 = titan.global_position - pos
		var distance := offset.length()
		var forward := offset.dot(dir)
		if forward <= 0.0 or distance > cfg.rope_max_length or distance <= titan.radius:
			continue
		var miss := absf(offset.cross(dir))
		var direct: bool = miss <= titan.radius
		if not direct and (titan.kind != &"normal" or forward < distance * cone or miss > cfg.hook_assist_width):
			continue
		var score := forward - sqrt(maxf(0.0, titan.radius * titan.radius - miss * miss)) if direct else cfg.rope_max_length + distance + 4.0 * miss
		if score > best_score or (is_equal_approx(score, best_score) and best != null and titan.id >= best.id):
			continue
		if test_move(Transform2D(0.0, pos), offset, _probe) and _probe.get_collider().get_parent() != titan:
			continue
		best_score = score
		best = titan
	return best


func _track_torso() -> void:
	if not anchored or is_same(titan_anchor, null):
		return
	if is_instance_valid(titan_anchor) and not titan_anchor.dead and not titan_anchor.is_queued_for_deletion():
		var offset := titan_anchor.global_position - global_position
		if offset.dot(velocity) > 0.0 and offset.length() <= cfg.rope_max_length:
			anchor = titan_anchor.global_position
			_swing.point = anchor
			return
	# Launch the next cable without resetting the rider's speed or creep timer.
	_fire_hook(true)


func _find_anchor(pos: Vector2, v: Vector2) -> Vector2:
	if v.is_zero_approx():
		return Vector2.INF
	var dir := v.normalized()
	var from := Transform2D(0.0, pos)
	for step: int in range(ceili(cfg.rope_side_angle_deg / 6.0) + 1):
		var angle := deg_to_rad(minf(step * 6.0, cfg.rope_side_angle_deg))
		for side: int in range(1 if step == 0 else 2):
			var ray := dir.rotated(angle if side == 0 else -angle)
			if not test_move(from, ray * cfg.rope_max_length, _probe):
				continue
			var surface := _probe.get_collider()
			if surface.get_meta(&"boundary_only", false) or (surface is CollisionObject2D and surface.collision_layer & 8):
				continue
			if step > 0 and pos.distance_to(_probe.get_position()) < cfg.body_radius * 5.0:
				continue
			var at := _probe.get_position()
			var offset := at - pos
			if offset.length() <= cfg.rope_max_length and offset.dot(v) > 0.0:
				anchor_wood = surface.has_method(&"bump") and not surface.get_meta(&"building_obstacle", false)
				return at
	return Vector2.INF


func jet_direction() -> Vector2:
	if anchored and hook_wait <= 0.0 and not _swing.jet.is_zero_approx():
		return _swing.jet
	return velocity.normalized()


## Share of the velocity Levi moves at: he creeps while the hook flies out, the reel then pulls at full speed.
const REEL_RAMP := 0.16


func _pace(wait: float) -> float:
	return lerpf(cfg.hook_creep, 1.0, clampf(-wait / REEL_RAMP, 0.0, 1.0))


func step(dt: float) -> void:
	if state == State.FLYING or state == State.REAIM:
		relay.advance(dt)
		# A held free gesture must never silently spend a talent charge.
		if state == State.REAIM and _using_free_turn and relay.window_left <= 0.0:
			cancel_aim()
	match state:
		State.FLYING:
			if dt > 0.0:
				_fly(dt)
		State.RECOVERING:
			_recover_left -= dt
			if _recover_left <= 0.0:
				state = State.READY
		State.REAIM:
			# The shot's time cap keeps running while Levi hangs in the air (spec §11).
			flight_time += dt
			if flight_time >= cfg.max_flight_time:
				cancel_aim()
				_settle(&"timeout")
		_:
			pass
	_update_sprite()
	queue_redraw()


func _fly(dt: float) -> void:
	flight_time += dt
	gas = maxf(gas - cfg.gas_drain * abilities.gas_drain_multiplier() * dt, 0.0)
	spin_left = maxf(spin_left - dt, 0.0)
	_spin_angle += dt * 42.0
	_steer_hook(dt)
	_track_torso()
	if not spinning() and hook_target == null:  # the spin and the grapple reel keep their speed
		velocity = Rules.damp(velocity, cfg.damping, dt)
	var seconds := dt * _pace(hook_wait)
	if anchored and is_instance_valid(titan_anchor) and hook_wait <= 0.0:
		velocity = Rules.torso_pull(velocity, anchor - global_position, seconds)
	var motion := velocity * seconds
	if anchored and titan_anchor == null and hook_wait <= 0.0:
		motion = _swing.advance(global_position, velocity, seconds, gas > 0.0, cfg)
		velocity = _swing.velocity
		if _swing.point == Vector2.INF:
			anchored = false
			titan_anchor = null
			_next_hook_check = flight_time + 0.12
	for i: Variant in cfg.max_impacts_per_tick:
		_update_armor_exceptions()
		var from := global_position
		var hit := move_and_collide(motion)
		_resolve_hits(from, global_position)
		if hit == null:
			break
		var left := hit.get_remainder().length() / maxf(motion.length(), 0.001)
		_collide(hit)
		motion = velocity * dt * left * _pace(hook_wait)
		if motion.length() < 0.01:
			break
	hook_wait -= dt
	_track_torso()
	if anchored and anchor.distance_to(global_position) > cfg.rope_max_length:
		anchored = false
		titan_anchor = null
	if not anchored and hook_target == null and flight_time >= _next_hook_check:
		_fire_hook(true)
	_keep_inside()
	_trail.append(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.remove_at(0)
	if velocity.length() < cfg.stop_speed:
		_settle(&"stopped")
	elif flight_time >= cfg.max_flight_time:
		_settle(&"timeout")
	elif _trapped():
		_settle(&"trapped")


## True when trap_bounces or more impacts in the last trap_window all lie within trap_radius of their centre.
func _trapped() -> bool:
	while not _impacts.is_empty() and _impacts[0].z < flight_time - cfg.trap_window:
		_impacts.remove_at(0)
	if _impacts.size() < cfg.trap_bounces:
		return false
	var centre := Vector2.ZERO
	for p: Variant in _impacts:
		centre += Vector2(p.x, p.y) / _impacts.size()
	for p: Variant in _impacts:
		if centre.distance_to(Vector2(p.x, p.y)) > cfg.trap_radius:
			return false
	return true


## Solid contact. Tree: speed bumper (restores speed, costs gas, no boost when out of gas). Abnormal titan: moving
## bumper that takes the hit. Armored front: plain bounce, no damage. Walls: plain bounce.
func _collide(hit: KinematicCollision2D) -> void:
	var collider := hit.get_collider()
	_impacts.append(Vector3(hit.get_position().x, hit.get_position().y, flight_time))
	var titan: Node2D = collider.get_parent() if collider is Node and collider.get_parent().has_method(&"take_hit") else null
	hook_target = null
	if titan == null and collider is CollisionObject2D and (collider.collision_layer & 8) == 0:  # not an enemy body
		surface_hit.emit(hit.get_position(), hit.get_normal(), velocity.length(), collider if collider.has_method(&"bump") else null)
	if (titan != null and titan.kind != &"armored") or (collider is CollisionObject2D and collider.collision_layer & 8 and titan == null):
		body_bumped.emit()
	var restitution := cfg.wall_restitution
	var bumper := false
	if collider != null and collider.has_method(&"bump"):
		if gas > 0.0 and collider.bump(cfg.bumper_cooldown):
			bumper = true
			gas = maxf(gas - cfg.tree_gas_cost, 0.0)
			var speed := minf(maxf(velocity.length() * cfg.bumper_restitution, cfg.tree_min_speed + abilities.tree_speed_bonus()), cfg.speed_cap)
			velocity = Rules.reflect(velocity, hit.get_normal(), 1.0, cfg.speed_cap).normalized() * speed
			bounced.emit(hit.get_position(), true)
			_fire_hook(false, true)
			return
	elif titan != null and titan.kind == &"abnormal":
		bumper = true
		restitution = cfg.bumper_restitution
		_hit_titan(titan, hit.get_position())
	elif titan != null and titan.kind == &"armored":
		blocked.emit(hit.get_position())
	velocity = Rules.reflect(velocity, hit.get_normal(), restitution, cfg.speed_cap)
	if titan == null or titan.kind != &"armored":
		bounced.emit(hit.get_position(), bumper)
	_fire_hook(false, true)


## Armored titans are solid only while Levi cannot cut them: when he is fast enough or comes from the side or back,
## the body lets him through and the swept slash damages it like any other titan.
func _update_armor_exceptions() -> void:
	for titan: Node2D in titans:
		if titan.kind != &"armored" or titan.dead:
			continue
		if can_cut_armor(titan):
			add_collision_exception_with(titan.body)
		else:
			remove_collision_exception_with(titan.body)


func can_cut_armor(titan: Node2D) -> bool:
	if velocity.length() >= cfg.armored_break_speed:
		return true
	var from_titan := (global_position - titan.global_position).normalized()
	return from_titan.dot(titan.facing) < cos(deg_to_rad(cfg.armored_front_half_angle_deg))


## Swept slash along one straight piece of the path: hits in path order, stable id for ties.
## Abnormal titans are hit by contact (they are bumpers); armored ones only while they can be cut.
func _resolve_hits(p0: Vector2, p1: Vector2) -> void:
	var hits: Array = []
	for titan: Node2D in titans:
		if titan.dead or titan.kind == &"abnormal":
			continue
		if titan.kind == &"armored" and not can_cut_armor(titan):
			continue
		if _last_hit.has(titan.id) and flight_time - _last_hit[titan.id] < cfg.rehit_cooldown:
			continue
		var t := Rules.sweep_hit(p0, p1, titan.global_position, titan.radius + attack_reach())
		if t >= 0.0:
			hits.append([t, titan.id, titan])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for h: Array in hits:
		var titan: Node2D = h[2]
		var killed := _hit_titan(titan, p0.lerp(p1, h[0]))
		# Basic slash pays speed for each normal titan it cuts through; the spin keeps full speed.
		if not killed and not spinning() and titan.kind == &"normal":
			velocity *= 1.0 - cfg.pierce_speed_loss


## One damaging hit: blade wear, energy, kill bookkeeping and rewards, pursuit. Returns true on a kill.
func _hit_titan(titan: Node2D, at: Vector2) -> bool:
	if _last_hit.has(titan.id) and flight_time - _last_hit[titan.id] < cfg.rehit_cooldown:
		return false
	var nape := is_nape_hit(titan, at)
	var amount := Rules.damage(velocity.length(), cfg, abilities.damage_multiplier()) * blade_multiplier()
	if spinning():
		amount *= cfg.spin_damage_multiplier
	if nape:
		amount *= cfg.nape_damage_multiplier
	_last_hit[titan.id] = flight_time
	if titan == hook_target:
		hook_target = null
	var killed: bool = titan.take_hit(amount, velocity)
	if nape:
		nape_struck.emit(titan.id, at)
	enemy_hit.emit(titan.id, amount, at)
	_wear_blade()
	_gain_energy(cfg.energy_per_hit)
	if not killed:
		if nape:
			relay.open_turn(shot_id)
		return false
	shot_kills += 1
	combo += 1
	run_kills += 1
	best_combo = maxi(best_combo, combo)
	_gain_energy(cfg.energy_per_kill)
	var boost: float = cfg.kill_speed_multiplier + abilities.kill_speed_bonus()
	if titan.kind == &"abnormal":
		gas = minf(gas + cfg.abnormal_kill_gas, gas_capacity())
		boost = cfg.abnormal_kill_speed_multiplier + abilities.kill_speed_bonus()
	velocity = (velocity * boost).limit_length(cfg.speed_cap)
	enemy_killed.emit(titan.id, shot_id, at)
	_try_pursuit(at)
	return true


## The back of the neck: a cut entering within `nape_half_angle_deg` of a titan's back (boss parts excluded).
func is_nape_hit(titan: Node2D, at: Vector2) -> bool:
	if titan.is_boss_part() or at.is_equal_approx(titan.global_position):
		return false
	return (at - titan.global_position).normalized().dot(-titan.facing) >= cos(deg_to_rad(cfg.nape_half_angle_deg))


## Grapple pursuit: after a kill, prefer the forward line over a nearby flank. The line must be
## not blocked by a solid; ties by id. Levi reels toward it faster and homes in (_steer_hook). No target = keep flying
## unchanged. Never teleports.
func _try_pursuit(from: Vector2) -> void:
	if not abilities.has(&"chain_pursuit") or _pursuits >= cfg.pursuit_max_per_shot:
		return
	if flight_time - _last_pursuit < cfg.pursuit_cooldown or velocity.length() < 1.0:
		return
	var target := pursuit_target(from, velocity.normalized())
	if target == null:
		return
	var dir := (target.global_position - from).normalized()
	var speed := minf(maxf(velocity.length(), cfg.pursuit_min_speed) * cfg.pursuit_speed_boost, cfg.speed_cap)
	velocity = dir * speed
	hook_target = target
	anchored = false
	titan_anchor = null
	_hook_left = cfg.pursuit_hook_time
	_pursuits += 1
	_last_pursuit = flight_time
	pursued.emit(from, target.global_position)


## Keeps heading for the hooked titan at the current speed; lets go when it is hit, dead or the reel times out.
func _steer_hook(dt: float) -> void:
	if hook_target == null:
		return
	_hook_left -= dt
	if not is_instance_valid(hook_target) or hook_target.dead or _hook_left <= 0.0:
		hook_target = null
		return
	var to := hook_target.global_position - global_position
	if to.dot(velocity) <= 0.0 or to.length() > cfg.rope_max_length:
		hook_target = null
	elif to.length() > 1.0:
		velocity = to.normalized() * velocity.length()


func pursuit_target(from: Vector2, forward: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	var space := get_world_2d().direct_space_state
	var cone := cos(deg_to_rad(cfg.pursuit_half_angle_deg))
	for titan: Variant in titans:
		if not is_instance_valid(titan) or titan.dead or titan.is_queued_for_deletion() or titan.kind == &"abnormal":
			continue
		var to: Vector2 = titan.global_position - from
		var d := to.length()
		if d > cfg.pursuit_radius or global_position.distance_to(titan.global_position) > cfg.rope_max_length or d < 0.01 or forward.dot(to / d) < cone:
			continue
		if titan.kind == &"armored" and not can_cut_armor(titan):
			continue
		var ray := PhysicsRayQueryParameters2D.create(global_position, titan.global_position, collision_mask, [get_rid(), titan.body.get_rid()])
		if not space.intersect_ray(ray).is_empty():
			continue
		var score := d + cfg.pursuit_radius * (1.0 - forward.dot(to / d)) * 1.8
		if score < best_d or (is_equal_approx(score, best_d) and titan.id < best.id):
			best = titan
			best_d = score
	return best


func _settle(reason: StringName) -> void:
	velocity = Vector2.ZERO
	state = State.RECOVERING
	_recover_left = cfg.recovery_time
	spin_left = 0.0
	hook_target = null
	anchored = false
	titan_anchor = null
	_trail = PackedVector2Array()
	shot_finished.emit(shot_id, shot_kills, reason)


## Safety net only: walls should already keep Levi inside.
func _keep_inside() -> void:
	var inner := bounds.grow(-cfg.body_radius)
	if not inner.has_point(global_position):
		push_warning("Levi left the arena at %s; clamped" % global_position)
		global_position = global_position.clamp(inner.position, inner.end)


# --- Preview (read-only, same solids and reflection rule as flight) ----------

func _update_preview() -> void:
	preview = predict(launch_velocity_for(aim_vector()))
	queue_redraw()


func predict(v: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([global_position])
	if v == Vector2.ZERO:
		return points
	var dt := 1.0 / Engine.physics_ticks_per_second
	var pos := global_position
	var travelled := 0.0
	var rebounds := 0
	var wait := cfg.hook_fire_time
	var swing := Rules.Swing.new()
	var torso := _torso_ahead(pos, v)
	swing.attach(Vector2.INF if torso else _find_anchor(pos, v))
	var retry := 0.12
	var fuel := gas
	var elapsed := 0.0
	while elapsed < cfg.max_flight_time and travelled < cfg.preview_length and rebounds <= cfg.preview_rebounds:
		elapsed += dt
		fuel = maxf(0.0, fuel - cfg.gas_drain * abilities.gas_drain_multiplier() * dt)
		v = Rules.damp(v, cfg.damping, dt)
		if v.length() < cfg.stop_speed:
			break
		var seconds := dt * _pace(wait)
		if wait <= 0.0 and torso != null:
			var incoming := v
			v = Rules.torso_pull(v, torso.global_position - pos, seconds)
			if absf(incoming.angle_to(v)) > 0.0005:
				points.append(pos)
		var motion := v * seconds
		if wait <= 0.0 and swing.point != Vector2.INF:
			var previous := v
			motion = swing.advance(pos, v, seconds, fuel > 0.0, cfg)
			v = swing.velocity
			if absf(previous.angle_to(v)) > 0.0005:
				points.append(pos)
			if swing.point == Vector2.INF:
				retry = elapsed + 0.12
		for i: Variant in cfg.max_impacts_per_tick:
			var from := Transform2D(0.0, pos)
			if not test_move(from, motion, _probe):
				pos += motion
				travelled += motion.length()
				break
			pos += _probe.get_travel()
			travelled += _probe.get_travel().length()
			points.append(pos)
			rebounds += 1
			var collider := _probe.get_collider()
			var left := _probe.get_remainder().length() / maxf(motion.length(), 0.001)
			if collider != null and collider.has_method(&"bump") and fuel > 0.0:
				fuel = maxf(fuel - cfg.tree_gas_cost, 0.0)
				var speed := minf(maxf(v.length() * cfg.bumper_restitution, cfg.tree_min_speed + abilities.tree_speed_bonus()), cfg.speed_cap)
				v = Rules.reflect(v, _probe.get_normal(), 1.0, cfg.speed_cap).normalized() * speed
			else:
				v = Rules.reflect(v, _probe.get_normal(), cfg.wall_restitution, cfg.speed_cap)
			wait = cfg.hook_fire_time
			torso = _torso_ahead(pos, v, true)
			swing.attach(Vector2.INF if torso else _find_anchor(pos, v))
			retry = elapsed + 0.12
			motion = v * dt * left * _pace(wait)
			if rebounds > cfg.preview_rebounds:
				break
		wait -= dt
		var passed := torso != null and (torso.global_position - pos).dot(v) <= 0.0
		if passed or (torso == null and swing.point == Vector2.INF and elapsed >= retry):
			torso = _torso_ahead(pos, v)
			swing.attach(Vector2.INF if torso else _find_anchor(pos, v))
			retry = elapsed + 0.12
	points.append(pos)
	return points


# --- Presentation -------------------------------------------------------------

func _update_sprite() -> void:
	if state == State.FLYING and velocity.length() > 1.0:
		_facing = velocity.normalized()
	elif (state == State.AIMING or state == State.REAIM) and aim_vector().length() > cfg.drag_dead_zone:
		_facing = aim_vector().normalized()


## Original placeholder soldier dressed in the equipped gear (scripts/soldier_look.gd); spin blades replace the swords.
func _draw_body() -> void:
	var f := _facing
	var flying := state == State.FLYING
	if not Look.bodies_2d:  # the battle view draws the body; keep the spin blades on the ground
		if spinning():
			_draw_whirl()
		return
	SoldierLook.draw(self, Vector2.ZERO, f, abilities.armory.equipped, flying, 1.0, not spinning())
	if spinning():
		_draw_whirl()


## Spin: three blades on the spin radius, each dragging fading afterimages, over a faint full ring.
func _draw_whirl() -> void:
	var r := attack_reach()
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.7, 0.9, 1.0, 0.25), 2.0)
	for i: int in 3:
		var a := _spin_angle + TAU * i / 3.0
		for k: int in 4:
			var tail := a - k * 0.35
			draw_arc(Vector2.ZERO, r - k * 1.5, tail - 0.9, tail, 10, Color(0.88, 0.97, 1.0, 0.9 - k * 0.2), 4.0 - k * 0.7)


func _draw() -> void:
	if state == State.READY:
		draw_arc(Vector2.ZERO, cfg.input_hit_radius if cfg else 40.0, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 1.5)
	if _trail.size() > 1:
		var local := PackedVector2Array()
		for p: Variant in _trail:
			local.append(to_local(p))
		if spinning():
			draw_polyline(local, Color(0.6, 0.9, 1.0, 0.7), 8.0, true)
		else:
			draw_polyline(local, Color(0.85, 0.95, 1.0, 0.45), 3.0, true)
	_draw_body()
	if state == State.FLYING and spinning():
		draw_arc(Vector2.ZERO, 14.0, -PI / 2.0, -PI / 2.0 + TAU * spin_left / (cfg.spin_duration + abilities.spin_duration_bonus()), 24,
			Color(1.0, 0.85, 0.4, 0.9), 2.5)
	if state == State.REAIM:
		draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 24, Color(0.6, 0.9, 1.0, 0.9), 2.0)
	if state != State.AIMING and state != State.REAIM:
		return
	var a := aim_vector()
	var strength := clampf((a.length() - cfg.drag_dead_zone) / (cfg.drag_max - cfg.drag_dead_zone), 0.0, 1.0)
	var color := Color(1.0, 0.95, 0.75).lerp(Color(1.0, 0.45, 0.25), strength)
	# Rubber band back to the finger, arrow forward from Levi's center.
	draw_line(Vector2.ZERO, to_local(_aim_point), Color(1, 1, 1, 0.25), 2.0)
	if a.length() <= cfg.drag_dead_zone:
		return
	var dir := a.normalized()
	var tip := dir * (26.0 + 50.0 * strength)
	draw_line(dir * 12.0, tip, color, 4.0)
	draw_colored_polygon(PackedVector2Array([tip + dir * 10.0, tip + dir.orthogonal() * 7.0, tip - dir.orthogonal() * 7.0]), color)
	# Dotted path through up to two predicted rebounds.
	var walked := 0.0
	for i: int in range(1, preview.size()):
		var p0 := to_local(preview[i - 1])
		var p1 := to_local(preview[i])
		var seg := p1 - p0
		var length := seg.length()
		var d := fmod(18.0 - fmod(walked, 18.0), 18.0)
		while d < length:
			draw_circle(p0 + seg * (d / length), 2.0, Color(color, 0.8))
			d += 18.0
		walked += length
