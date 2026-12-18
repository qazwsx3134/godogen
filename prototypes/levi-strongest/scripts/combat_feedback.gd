extends Node
## Presentation only (spec §10): listens to combat events and plays effects, damage numbers, combo popups, screen
## shake and sounds. Never decides damage or touches collision. Screen shake is kept for the big moments: kills,
## starting the spin, and taking damage. Phone buzz tiers: 0 launch/air turn, 1 kill/armour clang, 2 nape, spin,
## big combo, hurt, boss moments. `pop` squashes or stretches Levi's body in the 2.5D view.

const CameraShake = preload("res://addons/proto_kit/camera_shake.gd")
const Haptics = preload("res://addons/proto_kit/haptics.gd")
const KillFx = preload("res://scenes/kill_fx.tscn")
const FloatText = preload("res://scenes/float_text.tscn")
const DamageNumber = preload("res://scenes/damage_number.tscn")
const SlashTrail = preload("res://scenes/slash_trail.tscn")
const Look = preload("res://scripts/look.gd")
const Crack = preload("res://scripts/crack.gd")
## Height the grapple bites a wall, trunk or titan body (metres, 2.5D view).
const ANCHOR_LIFT := 5.0
## Impact cracks: a small reused pool; each fades out after CRACK_LIFE seconds.
const CRACK_POOL := 10
const CRACK_LIFE := 4.0
const COMBO_TIERS := [[20, Color(1.0, 0.35, 0.3)], [10, Color(1.0, 0.6, 0.25)], [5, Color(1.0, 0.85, 0.3)], [0, Color(1.0, 0.95, 0.8)]]
## Hits on the same titan within this window stack upward instead of overlapping (ms, real time).
const STACK_WINDOW_MS := 450
const STACK_STEP := 18.0  ## less than a digit's height, so stacked numbers overlap (newest on top)

var cfg: CombatConfig
var clock: Node
var player: CharacterBody2D
var wave: Node
var fx: Node2D
var hits: Node2D
var sfx: Node
var shake := CameraShake.new()
var haptics := Haptics.new()
## Levi's body: < 0 stretches along the flight (launch, air turn), > 0 squashes (landing). Springs back to 0.
## ponytail: only the 2.5D view (view3d.gd) reads it; the 2D views keep their own body drawing.
var pop := 0.0
var _pop_tween: Tween
## 2.5D view: numbers, popups and blade trails stand up in screen space instead of lying on the ground.
## `project(world_pos, lift_m) -> screen_pos`; unset = draw them in the 2D world (tests, plain 2D view).
var socket_screen: Callable
var project: Callable
var screen_layer: Node2D
var _stacks := {}  # titan id -> [stack index, last hit msec]
var _swing_side := 1.0
var _whirl_left := 0.0
var _cables: Array[Line2D] = []
var _cable_reach := 0.0
var relay_active := false
var _latched := false
var _tension := 0.0
@export var reduced_motion := false:
	set(value):
		reduced_motion = value
		shake.shake_scale = 0.0 if value else 1.0
var _cracks: Array[Sprite2D] = []
var _crack_next := 0


func setup(config: CombatConfig, combat_clock: Node, levi: CharacterBody2D, waves: Node, layer: Node2D,
		pixel_fx: Node2D, sounds: Node, camera: Camera2D) -> void:
	cfg = config
	clock = combat_clock
	player = levi
	wave = waves
	fx = layer
	hits = pixel_fx
	sfx = sounds
	shake.camera = camera
	shake.max_offset = Vector2(18, 13)
	shake.decay = 2.8
	player.enemy_hit.connect(_on_enemy_hit)
	player.enemy_killed.connect(_on_enemy_killed)
	player.bounced.connect(_on_bounced)
	player.pursued.connect(_on_pursued)
	player.hook_fired.connect(_fire.unbind(1))
	player.aim_started.connect(func() -> void: sfx.play(&"aim"))
	player.body_bumped.connect(func() -> void: sfx.play(&"body_bump"))
	player.blocked.connect(_on_blocked)
	player.blade_swapped.connect(func(left: int) -> void:
		popup(player.global_position + Vector2(0, -30), "換刀（剩 %d）" % left if left > 0 else "最後一把刀", Color(0.85, 0.92, 1.0), 22)
		sfx.play(&"blade"))
	player.spin_started.connect(_on_spin_started)
	player.nape_struck.connect(_on_nape_struck)
	player.surface_hit.connect(crack)
	player.shot_started.connect(_on_launched)
	player.shot_finished.connect(_on_landed)
	player.air_turned.connect(_on_air_turned)
	wave.spawned.connect(func(t: Node2D) -> void:
		t.fell.connect(func() -> void: sfx.play(&"fall", 0.15))
		t.windup.connect(func() -> void: sfx.play(&"warn", 0.22))
		t.footstep.connect(func() -> void: sfx.play(&"step", 0.17))
		t.dart_started.connect(func() -> void: sfx.play(&"dart", 0.25))
		hits.burst(t.position, &"smoke", 8, 40.0))


func _process(delta: float) -> void:
	shake.step(delta)
	_update_whirl(delta)
	sfx.jet(not clock.paused and player.state == player.State.FLYING and player.gas > 0.0)
	if not clock.paused:
		_update_cables(delta)
	var now := Time.get_ticks_msec() / 1000.0
	for c: Variant in _cracks:
		c.modulate.a = clampf(CRACK_LIFE - (now - c.get_meta(&"born", -INF)), 0.0, 1.0)


## Ultimate start (the HUD plays the cut-in banner): combat slows while it shows, then the spin bursts out.
func _on_spin_started() -> void:
	clock.slow_motion(cfg.spin_cut_in_time, cfg.spin_cut_in_scale)
	shake.add_trauma(0.6)
	hits.ring(player.global_position, 10.0, 90.0, &"ice", 0.4, 3)
	hits.ring(player.global_position, 6.0, 50.0, &"hit", 0.25, 2)
	hits.burst(player.global_position, &"ice", 14, 120.0)
	sfx.play(&"spin", 0.0)
	haptics.buzz(2)


## While spinning: wind rings left along the path.
func _update_whirl(delta: float) -> void:
	if not player.spinning():
		return
	_whirl_left -= delta
	if _whirl_left <= 0.0:
		_whirl_left = 0.06
		var r: float = player.attack_reach()
		hits.ring(player.global_position, r * 0.6, r * 1.3, &"ice", 0.2, 1)


## Grapple: a pair of steel cables (the ODM gear's two hooks, 1 m apart) to the anchor fired at each launch and
## bounce, or to the titan a pursuit hooked. They shoot out, hold while Levi reels and fade when he lets go.
## The anchor's cables reach it exactly when the reel starts (player.hook_wait); the pursuit's take 0.07 s.
func _fire() -> void:
	_reset_tension()
	sfx.play(&"hook_fire")


func _reset_tension() -> void:
	if _latched:
		sfx.play(&"release")
	_cable_reach = 0.0
	_latched = false
	_tension = 0.0


func clear_cables() -> void:
	_reset_tension()
	for cable: Variant in _cables:
		cable.clear_points()
		cable.modulate.a = 0.0


func _update_cables(delta: float) -> void:
	var target: Node2D = player.hook_target if is_instance_valid(player.hook_target) else null
	var on: bool = target != null or player.anchored
	if on:
		on = player.global_position.distance_to(target.global_position if target else player.anchor) <= cfg.rope_max_length
	if _cables.is_empty():
		if not on:
			return
		for i: int in 2:
			var c := Line2D.new()
			c.width = 3.0
			c.antialiased = true
			# ODM cables are dark braided steel; the pale hook spark carries the readability instead of a glowing rope.
			c.default_color = Color("26313a")
			(screen_layer if project.is_valid() else fx).add_child(c)
			_cables.append(c)
	if not on:
		_reset_tension()
		for c: Variant in _cables:
			c.modulate.a = maxf(c.modulate.a - delta * 6.0, 0.0)
		return
	var b: Vector2 = target.global_position if target else player.anchor
	var torso: Node2D = target if target else player.titan_anchor
	var lift: float = torso.visual_height * 0.75 if is_instance_valid(torso) else ANCHOR_LIFT
	_cable_reach = minf(_cable_reach + delta / 0.07, 1.0)
	var reach: float = _cable_reach if target else minf(_cable_reach, 1.0 - clampf(player.hook_wait / maxf(cfg.hook_fire_time, 0.001), 0.0, 1.0))
	_tension = maxf(0.0, _tension - delta / 0.14)
	if reach >= 1.0 and not _latched:
		_latched = true
		_tension = 1.0
		sfx.play(&"catch_body" if is_instance_valid(torso) else (&"catch_wood" if player.anchor_wood else &"catch_wall"))
		sfx.play(&"reel", 0.12)
	var glint := 0.0 if reduced_motion else _tension * _tension
	var a: Vector2 = player.global_position
	var side := (b - a).normalized().orthogonal() * Look.PX_PER_M * 0.5
	for i: int in 2:
		var tip := b + side * (i * 2 - 1)
		var from := a + side * (i * 2 - 1) * 0.48
		if project.is_valid():
			from = socket_screen.call(i * 2 - 1)
			tip = project.call(tip, lift)
		_cables[i].default_color = Color("ffd48a") if relay_active else Color("26313a").lerp(Color("94abb9"), glint)
		_cables[i].width = 3.0 + 1.1 * glint
		_cables[i].points = PackedVector2Array([from, from.lerp(tip, reach)])
		# The anchor can sit behind the 3D camera for a moment after a bounce (projected far off screen): hide it.
		_cables[i].modulate.a = 0.0 if tip.x < -5000.0 or from.x < -5000.0 else 1.0


## Ground crack where Levi hit a wall or tree, bigger for faster impacts (the 2.5D view adds one on the surface).
func crack(at: Vector2, _normal: Vector2, speed: float, _tree: Node2D) -> void:
	var wood: bool = _tree != null and not _tree.get_meta(&"building_obstacle", false)
	sfx.play((&"tree" if wood else &"masonry") if _tree else &"bounce", 0.08)
	if speed < 250.0:
		return
	var c: Sprite2D
	if _cracks.size() < CRACK_POOL:
		c = Sprite2D.new()
		c.texture = Crack.texture()
		c.z_as_relative = false
		c.z_index = -5  # on the ground: above the floor tiles, under bodies
		fx.add_child(c)
		_cracks.append(c)
	else:
		c = _cracks[_crack_next]
		_crack_next = (_crack_next + 1) % CRACK_POOL
	c.position = at
	c.rotation = randf() * TAU
	c.scale = Vector2.ONE * lerpf(0.45, 0.9, clampf(speed / cfg.speed_cap, 0.0, 1.0))
	c.set_meta(&"born", Time.get_ticks_msec() / 1000.0)


func popup(at: Vector2, text: String, color: Color, font_size: int, rise := 46.0, lift_m := 1.2) -> void:
	var label := FloatText.instantiate()
	_attach(label, at, lift_m)
	label.show_text(text, color, font_size, rise)


## Adds an effect at a world point: in the 2D world, or (2.5D) on the screen layer, lifted `lift_m` metres.
func _attach(node: Node2D, at: Vector2, lift_m: float, screen_offset := Vector2.ZERO) -> void:
	if project.is_valid():
		node.position = project.call(at, lift_m) + screen_offset
		screen_layer.add_child(node)
	else:
		node.position = at + screen_offset
		fx.add_child(node)


## Blade afterimage across the target; consecutive cuts alternate sides so they cross. Kills get the heavy version.
## Launch: dust kicked back from the feet, the body stretches out along the shot, a light tick.
func _on_launched(_shot_id: int, velocity: Vector2) -> void:
	sfx.play(&"launch" if player.gas > 0.0 else &"empty")
	hits.spark(player.global_position, -velocity.normalized(), &"smoke", 6)
	hits.ring(player.global_position, 6.0, 28.0, &"smoke", 0.2, 1)
	haptics.buzz(0)
	spring_pop(-0.8)


## The flight ran out: a small puff where he lands and a squash that settles.
func _on_landed(_shot_id: int, _kills: int, _reason: StringName) -> void:
	sfx.play(&"land")
	hits.burst(player.global_position, &"smoke", 5, 30.0)
	spring_pop(0.6)


## Draw in the active view's overlay coordinates, above the offset target.
func draw_relay_marker(layer: Node2D, top: Vector2, factor: float) -> void:
	var center := top - Vector2(0, 26) * factor
	var radius := 16.0 * factor
	var fraction: float = player.relay.window_left / player.relay.turn_seconds
	layer.draw_circle(center, radius, Color("162330d9"))
	layer.draw_arc(center, radius, -PI / 2.0, TAU * fraction - PI / 2.0, 36, Color("ffce70"), 3 * factor, true)
	layer.draw_polyline(PackedVector2Array([center + Vector2(-7, -3) * factor,
		center + Vector2(0, 4) * factor, center + Vector2(7, -3) * factor]), Color.WHITE, 3 * factor, true)


func relay_extended(seconds: float) -> void:
	sfx.play(&"relay")
	popup(player.global_position, "連斬 +%.1f 秒" % seconds, Color("ffd48a"), 22)


func _on_air_turned(velocity: Vector2) -> void:
	sfx.play(&"turn")
	hits.spark(player.global_position, -velocity.normalized(), &"ice", 8)
	hits.ring(player.global_position, 5.0, 42.0, &"ice", 0.16, 2)
	haptics.buzz(0)
	spring_pop(-0.6)


## Sets the body squash/stretch at once, then springs back to rest with an overshoot.
func spring_pop(amount: float) -> void:
	if _pop_tween:
		_pop_tween.kill()
	pop = amount
	_pop_tween = create_tween()
	_pop_tween.tween_property(self, "pop", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Boss moments (all weak points broken, boss slain): the largest shake, a freeze and a ring of steam.
func big_moment(at: Vector2) -> void:
	clock.hit_stop(cfg.hit_stop_max)
	shake.add_trauma(0.9)
	hits.ring(at, 12.0, 120.0, &"hit", 0.4, 3)
	hits.burst(at, &"smoke", 18, 140.0)
	haptics.buzz(2)


func slash(at: Vector2, target_radius: float, heavy: bool) -> void:
	_swing_side = -_swing_side
	var trail: Node2D = SlashTrail.instantiate()
	trail.direction = player.velocity.normalized() if player.velocity.length() > 1.0 else Vector2.UP
	trail.radius = target_radius + 16.0
	trail.side = _swing_side
	trail.heavy = heavy
	trail.dull = player.sharpness <= 0.0 and player.spare_blades <= 0
	_attach(trail, at, 0.9)


## A hit fast enough to one-shot a fresh normal titan (speed boosted past max launch) shows as critical.
func is_critical(damage: float) -> bool:
	return damage >= cfg.base_damage * 1.5


func _on_enemy_hit(target_id: int, damage: float, at: Vector2) -> void:
	var dir: Vector2 = player.velocity.normalized()
	var critical := is_critical(damage)
	clock.hit_stop(cfg.hit_stop_hit)
	hits.spark(at, dir, &"hit", 9 if critical else 5)
	if not reduced_motion:
		spring_pop(0.42 if critical else 0.22)
		if critical:
			shake.add_trauma(0.18, 0.55)
	hits.star(at, &"hit", critical)
	sfx.play(&"slash", 0.08)
	sfx.play(&"hit", 0.04)
	if critical:
		sfx.play(&"heavy")
	var now := Time.get_ticks_msec()
	var stack: Array = _stacks.get(target_id, [-1, -STACK_WINDOW_MS])
	stack = [stack[0] + 1 if now - stack[1] < STACK_WINDOW_MS else 0, now]
	_stacks[target_id] = stack
	var titan: Node2D = wave.by_id(target_id)
	slash(titan.global_position if titan else at, titan.radius if titan else 20.0, titan != null and titan.dead)
	var number := DamageNumber.instantiate()
	var stack_offset := Vector2(0, -18.0 - STACK_STEP * stack[0])
	if project.is_valid():
		_attach(number, titan.global_position if titan else at, titan.visual_height if titan else Look.HEIGHT[&"normal"], stack_offset)
	else:
		_attach(number, (titan.global_position + Vector2(0, -titan.radius)) if titan else at, 0.0, stack_offset)
	number.show_damage(roundi(damage), critical)


func _on_enemy_killed(_target_id: int, _shot_id: int, at: Vector2) -> void:
	var combo: int = player.combo
	clock.hit_stop(cfg.hit_stop_kill)
	var effect := KillFx.instantiate()
	effect.direction = player.velocity.normalized()
	_attach(effect, at, 1.2)
	hits.ring(at, 6.0, 46.0, &"hit", 0.19, 3)
	hits.spark(at, -player.velocity.normalized(), &"gold", mini(5 + combo, 10))
	hits.burst(at, &"smoke", 10, 70.0)
	shake.add_trauma({5: 0.5, 10: 0.65, 20: 0.8}.get(combo, 0.41), 0.8)
	sfx.play(&"kill", 0.045)
	haptics.buzz(2 if combo >= 10 else 1)
	if combo >= 2:
		var color: Color = COMBO_TIERS.filter(func(t: Array) -> bool: return combo >= t[0])[0][1]
		popup(at + Vector2(0, -44), "%d 連斬！" % combo, color, mini(34 + combo * 2, 60), 60.0)
		sfx.play(&"combo", 0.04)


func _on_bounced(at: Vector2, bumper: bool) -> void:
	hits.spark(at, player.velocity.normalized(), &"gold" if bumper else &"smoke", 3)


func _on_pursued(from: Vector2, to: Vector2) -> void:
	_fire()
	hits.spark(from, (from - to).normalized(), &"smoke", 5)
	hits.spark(from, (to - from).normalized(), &"ice", 4)
	sfx.play(&"pursuit", 0.0)


## Cut from behind into the nape: a critical. Its damage number follows from enemy_hit.
func _on_nape_struck(target_id: int, at: Vector2) -> void:
	sfx.play(&"critical")
	clock.hit_stop(cfg.hit_stop_max)
	shake.add_trauma(0.48)
	hits.star(at, &"fire", true)
	haptics.buzz(2)
	var titan: Node2D = wave.by_id(target_id)
	# Crossing the normal cut with a tighter second arc makes the weak spot distinct.
	if not reduced_motion:
		var cross_cut := SlashTrail.instantiate()
		cross_cut.direction = player.velocity.normalized().rotated(PI * 0.42)
		cross_cut.radius = (titan.radius if titan else 20.0) + 12.0
		cross_cut.heavy = true
		_attach(cross_cut, titan.global_position if titan else at, 0.9)
	# Above the damage number: 2D -> higher on screen; 2.5D -> lifted over the head.
	popup(at + Vector2(0, -84), "後頸！", Color(1.0, 0.35, 0.3), 30, 50.0, (titan.visual_height if titan else Look.HEIGHT[&"normal"]) + 1.3)


## Armored front: the blade glances off. No damage number, a hard metallic spark instead.
func _on_blocked(at: Vector2) -> void:
	hits.spark(at, -player.velocity.normalized(), &"ice", 6)
	hits.star(at, &"ice", true)
	popup(at + Vector2(0, -24), "鏘！", Color(0.8, 0.9, 1.0), 26, 30.0)
	sfx.play(&"clang", 0.0)
	haptics.buzz(1)


func picked(kind: StringName, at: Vector2) -> void:
	popup(at + Vector2(0, -20), "+瓦斯" if kind == &"gas" else "+刀刃", Color(0.75, 0.9, 1.0), 22, 30.0)
	sfx.play(&"pickup", 0.04)


func picked_gear(item: Dictionary, at: Vector2) -> void:
	var Armory := preload("res://scripts/armory.gd")
	popup(at + Vector2(0, -24), "+" + Armory.label(item.id, item.rarity), Armory.RARITY_COLORS[item.rarity], 24 + 4 * item.rarity, 40.0)
	sfx.play(&"gear", 0.04)


func player_hurt(at: Vector2) -> void:
	clock.hit_stop(cfg.hit_stop_kill)
	shake.add_trauma(0.7)
	haptics.buzz(2)
	hits.burst(at, &"fire", 10, 60.0)
	sfx.play(&"hurt", 0.0)
