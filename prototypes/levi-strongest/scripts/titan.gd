extends Node2D
## A titan. Three kinds (see the README "敵人" table):
## - normal: pierce type. Not solid; Levi cuts through it.
## - abnormal: moving bumper. Solid (EnemySolid) body that wanders fast; Levi bounces off and hits it on contact.
## - armored: reflect type. Solid body that turns to face Levi; the armored front bounces him unless he is fast enough
##   or comes from the side/back (the player then ignores the body and the swept slash cuts it).
## - weak / nape: boss targets (boss.gd places them). Stationary, never attack, not solid.
## Owns HP, dead state and its telegraphed contact attack; WaveDirector drives tick().
## Hit reactions are drawn only: the hit circle never moves for them.

signal fell
signal windup
signal footstep
signal dart_started
signal attack_struck(titan: Node2D)

enum Act { WALK, WINDUP, RECOVER }

const Look = preload("res://scripts/look.gd")
const HP_BAR_W := 34.0
const DEATH_TIME := 0.28
const SPAWN_TIME := 0.35

@export var radius := 20.0
@export var max_hp := 30.0
@export var speed := 22.0
@export var kind := &"normal"

var id := 0
var skin_key := ""
var visual_height := 7.0
var hp := 0.0
var dead := false
## Where the titan looks and walks; it turns slowly, so its back (the nape) can be flanked. Armored: the plate side.
var facing := Vector2.DOWN
var act := Act.WALK
var act_left := 0.0
var cfg: CombatConfig

var _grace := 0.0
var _flash := 0.0
var _punch := 0.0
var _knock := Vector2.ZERO
var _death := 0.0
var _spawn := SPAWN_TIME
var _shown_hp := 0.0
var _walk_phase := 0.0
var walk_speed := 0.0
var _strike_dir := Vector2.DOWN
var _stride_left := 0.0
var _stride_length := 0.0
var _flank := 0.0
var dash_lean := 0.0
var _rng := RandomNumberGenerator.new()

@onready var body: StaticBody2D = %Body


func setup(config: CombatConfig, titan_kind: StringName, hp_scale := 1.0) -> void:
	cfg = config
	kind = titan_kind
	visual_height = Look.HEIGHT.get(kind, 7.0)
	match kind:
		&"weak":
			max_hp = cfg.boss_weak_hp
			speed = 0.0
			radius = 16.0
		&"nape":
			max_hp = 1.0
			speed = 0.0
			radius = 24.0
			hp_scale = 1.0
		&"abnormal":
			max_hp = cfg.abnormal_hp
			speed = cfg.abnormal_speed
			radius = 18.0
		&"armored":
			max_hp = cfg.armored_hp
			speed = cfg.armored_speed
			radius = 24.0
		_:
			max_hp = cfg.normal_hp
			speed = cfg.normal_speed
			radius = 20.0
	max_hp *= hp_scale
	hp = max_hp
	_shown_hp = max_hp
	_grace = cfg.spawn_grace


func _ready() -> void:
	if hp <= 0.0:
		hp = max_hp
		_shown_hp = max_hp
	_rng.seed = id
	var solid := kind == &"abnormal" or kind == &"armored"
	var shape := body.get_node("Shape") as CollisionShape2D
	shape.shape = shape.shape.duplicate()  # the scene's circle is shared by every instance
	shape.shape.radius = radius
	shape.disabled = not solid
	body.collision_layer = 8 if solid else 0  # layer 4: EnemySolid


## Contact attack reach from this titan's center to Levi's center.
func attack_range() -> float:
	var reach := radius + cfg.attack_reach + cfg.body_radius
	return reach * (1.85 if kind == &"abnormal" else 1.32 if kind == &"armored" else 1.0)


func windup_time() -> float:
	return cfg.attack_windup * (0.78 if kind == &"abnormal" else 1.5 if kind == &"armored" else 1.0)


## Local footprint, locked when the telegraph starts. One source for damage and drawing.
func attack_shape() -> PackedVector2Array:
	var direction := _strike_dir if act == Act.RECOVER else facing
	var reach := attack_range()
	if kind == &"abnormal":
		var side := direction.orthogonal() * (cfg.body_radius + radius * 0.68)
		var tip := direction * reach
		return PackedVector2Array([-side, tip - side, tip + side, side])
	var circle := kind == &"armored"
	var half := PI if circle else deg_to_rad(cfg.titan_attack_half_angle_deg)
	var polygon := PackedVector2Array()
	if not circle:
		polygon.append(Vector2.ZERO)
	for i: int in range(40 if circle else 41):
		polygon.append(direction.rotated(half * (i / 20.0 - 1.0)) * reach)
	return polygon


func attack_contains(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at - global_position, attack_shape())


## Combat-time step: walk toward `target`, wind up when close, strike after the telegraph.
func tick(dt: float, target: Vector2) -> void:
	if dead or dt <= 0.0 or is_boss_part():
		return
	walk_speed = 0.0
	dash_lean = 0.0
	var to := target - position
	if _grace > 0.0:  # spawns looking at Levi
		_grace -= dt
		if to.length() > 1.0:
			facing = to.normalized()
		return
	if kind != &"abnormal" and act != Act.WINDUP and to.length() > 1.0:
		var turn := (cfg.armored_turn_speed if kind == &"armored" else cfg.titan_turn_speed) * dt
		facing = facing.rotated(clampf(facing.angle_to(to), -turn, turn))
	var step_before := floori(_walk_phase / PI)
	match act:
		Act.WALK:
			var ahead := kind != &"normal" or facing.dot(to.normalized()) >= cos(deg_to_rad(cfg.titan_attack_half_angle_deg))
			if to.length() <= attack_range() and ahead:
				if kind == &"abnormal" and not to.is_zero_approx():
					facing = to.normalized()
					_stride_left = 0.0
				_strike_dir = facing
				act = Act.WINDUP
				windup.emit()
				act_left = windup_time()
			elif kind == &"abnormal":
				_dart(dt, to)
			elif to.length() > attack_range() * 0.8:
				# Walks where it looks; slows while still turning toward Levi.
				walk_speed = speed * clampf(facing.dot(to.normalized()), 0.3, 1.0)
				position += facing * walk_speed * dt
				_walk_phase += dt * speed * 0.25
		Act.WINDUP:
			act_left -= dt
			if act_left <= 0.0:
				act = Act.RECOVER
				act_left = cfg.attack_cooldown
				attack_struck.emit(self)
		Act.RECOVER:
			act_left -= dt
			if act_left <= 0.0:
				act = Act.WALK
	if floori(_walk_phase / PI) != step_before and to.length() < 340.0:
		footstep.emit()
	queue_redraw()


## Commit to each diagonal, brake, then cut back. Windup takes priority in range.
func _dart(dt: float, to: Vector2) -> void:
	if _stride_left <= 0.0:
		dart_started.emit()
		_stride_length = _rng.randf_range(0.48, 0.74)
		_stride_left = _stride_length
		_flank = -_flank if _flank != 0.0 else (-1.0 if id % 2 else 1.0)
		var spread := deg_to_rad(_rng.randf_range(30.0, 58.0)) * clampf(to.length() / 230.0, 0.35, 1.0)
		facing = to.normalized().rotated(spread * _flank)
	var phase := 1.0 - _stride_left / _stride_length
	var burst := smoothstep(0.08, 0.26, phase) * (1.0 - smoothstep(0.68, 0.95, phase))
	dash_lean = _flank * burst
	walk_speed = speed * lerpf(0.18, 2.25, burst)
	position += facing * walk_speed * dt
	_walk_phase += dt * walk_speed * 0.25
	_stride_left -= dt


func is_boss_part() -> bool:
	return kind == &"weak" or kind == &"nape"


## Returns true only on the hit that kills. Dead titans ignore further hits.
## `direction` = Levi's travel direction, used for the knock-back look.
func take_hit(amount: float, direction := Vector2.ZERO) -> bool:
	if dead:
		return false
	hp = maxf(hp - amount, 0.0)
	_flash = 1.0
	_punch = 1.0
	_knock = direction.normalized() * 9.0
	if hp > 0.0:
		return false
	dead = true
	_death = death_duration()
	body.collision_layer = 0
	(body.get_node("Shape") as CollisionShape2D).set_deferred(&"disabled", true)
	return true


## Gone at once, no death animation (tests and resets).
func remove() -> void:
	dead = true
	_death = 0.0
	queue_free()


func death_duration() -> float:
	if is_boss_part() or not Look.in_3d:
		return DEATH_TIME
	return 0.50 if kind == &"normal" else 0.76


func _process(delta: float) -> void:
	if dead and _death <= 0.0:
		queue_free()
		return
	_flash = maxf(_flash - delta * 7.0, 0.0)
	_punch = maxf(_punch - delta * 6.0, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, delta * 60.0)
	var impact := death_duration() * 0.21
	if dead and not is_boss_part() and _death > impact and _death - delta <= impact:
		fell.emit()
	_death = maxf(_death - delta, 0.0)
	_spawn = maxf(_spawn - delta, 0.0)
	if _shown_hp > hp:
		_shown_hp = maxf(_shown_hp - max_hp * delta * 1.5, hp)
	queue_redraw()


## Original placeholder giants seen from above. Normal: broad and fleshy. Abnormal: lean, pale, dark-striped.
## The outline circle is the hit size.
func _draw() -> void:
	if dead and _death <= 0.0:
		return
	if is_boss_part():
		_draw_boss_part()
		return
	if act == Act.RECOVER and not dead and act_left > cfg.attack_cooldown - 0.16:
		var fade := clampf(1.0 - (cfg.attack_cooldown - act_left) / 0.16, 0.0, 1.0)
		var edge := attack_shape()
		edge.append(edge[0])
		draw_polyline(edge, Color(1.0, 0.78, 0.45, fade), 4.0 * fade, true)
	if act == Act.WINDUP and not dead:
		var progress := clampf(1.0 - act_left / windup_time(), 0.0, 1.0)
		var outline := attack_shape()
		var col := Color("ffa443") if kind == &"abnormal" else Color("ff5947") if kind == &"armored" else Color("ff8264")
		draw_colored_polygon(outline, Color(col, 0.14 + 0.18 * progress))
		outline.append(outline[0])
		draw_polyline(outline, col, 2.5, true)
		if progress > 0.01:
			draw_polyline(Transform2D.IDENTITY.scaled(Vector2.ONE * progress) * outline, Color("fff2c9"), 1.6, true)
	var k := _death / death_duration() if dead else 1.0 - _spawn / SPAWN_TIME * 0.6
	if not Look.bodies_2d:
		_draw_ground_marks(k)
		return
	var bob := sin(_walk_phase) * 1.5
	var squash := Vector2(1.0 + 0.25 * _punch, 1.0 - 0.2 * _punch) * (0.6 + 0.4 * k)
	draw_set_transform(_knock + Vector2(0, bob), _knock.angle() if _knock != Vector2.ZERO else 0.0, squash)
	var abnormal := kind == &"abnormal"
	var armored := kind == &"armored"
	var base := Color(0.74, 0.76, 0.66) if abnormal else (Color(0.62, 0.58, 0.6) if armored else Color(0.78, 0.6, 0.5))
	var skin := base.lerp(Color.WHITE, _flash)
	skin.a = k
	draw_circle(Vector2(0, radius * 0.2), radius, Color(0, 0, 0, 0.3 * k))
	draw_circle(Vector2.ZERO, radius, skin.darkened(0.25))
	draw_circle(Vector2(0, -radius * 0.1), radius * 0.55, skin)
	if abnormal:
		for x: float in [-0.45, 0.45]:
			draw_line(Vector2(radius * x, -radius * 0.7), Vector2(radius * x * 1.3, radius * 0.6), Color(0.2, 0.22, 0.18, k), 2.0)
	draw_circle(Vector2(0, radius * 0.25), radius * 0.18, Color(0.95, 0.85, 0.75, k))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.3, 0.18, 0.14, k), 1.5)
	if abnormal:
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 28, Color(0.95, 0.9, 0.5, 0.6 * k), 2.0)  # bumper rim
	draw_set_transform(Vector2.ZERO)
	if armored:
		# Pale crystalline plate over the front sector: hits from here bounce.
		var half := deg_to_rad(cfg.armored_front_half_angle_deg)
		var a := facing.angle()
		draw_arc(Vector2.ZERO, radius + 3.0, a - half, a + half, 20, Color(0.82, 0.9, 0.95, k), 6.0)
		draw_arc(Vector2.ZERO, radius + 6.0, a - half * 0.6, a + half * 0.6, 14, Color(1, 1, 1, 0.6 * k), 2.0)
	if not dead:
		_draw_nape_mark(k)
	if dead:
		return
	if act == Act.WINDUP:
		draw_string(ThemeDB.fallback_font, Vector2(-5, -radius - 16), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(1, 0.35, 0.25))
	if hp >= max_hp:
		return
	var top := Vector2(-HP_BAR_W / 2.0, -radius - 12.0)
	draw_rect(Rect2(top - Vector2(1, 1), Vector2(HP_BAR_W + 2, 6)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(top, Vector2(HP_BAR_W * _shown_hp / max_hp, 4)), Color(1.0, 0.95, 0.8))
	draw_rect(Rect2(top, Vector2(HP_BAR_W * hp / max_hp, 4)), Color(0.9, 0.25, 0.2))


## The nape sector behind the titan: a red arc on the ground (cuts from here are criticals).
func _draw_nape_mark(k: float) -> void:
	var half := deg_to_rad(cfg.nape_half_angle_deg)
	var back := (-facing).angle()
	draw_arc(Vector2.ZERO, radius + 2.0, back - half, back + half, 14, Color(1.0, 0.25, 0.2, 0.55 * k), 3.0)


## Battle views: the body is a model or sprite; the ground keeps the armour arc, the nape arc and a contact ring.
func _draw_ground_marks(k: float) -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0, 0, 0, 0.25 * k), 2.0)
	if not dead:
		_draw_nape_mark(k)
	if kind == &"armored":
		var half := deg_to_rad(cfg.armored_front_half_angle_deg)
		var a := facing.angle()
		draw_arc(Vector2.ZERO, radius + 4.0, a - half, a + half, 20, Color(0.82, 0.9, 0.95, 0.9 * k), 5.0)
	elif kind == &"abnormal":
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 28, Color(0.95, 0.9, 0.5, 0.6 * k), 2.0)


## Weak point: glowing orange core with an HP bar. Nape: pulsing red target ring.
func _draw_boss_part() -> void:
	var k := _death / death_duration() if dead else 1.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
	var core := Color(1.0, 0.55, 0.2) if kind == &"weak" else Color(1.0, 0.2, 0.25)
	core = core.lerp(Color.WHITE, _flash)
	core.a = k
	if not Look.bodies_2d:  # the 2.5D overlay draws the orb; the ground keeps a ring
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(core, 0.8), 3.0)
		return
	draw_circle(Vector2.ZERO, radius + 4.0 + 3.0 * pulse, Color(core, 0.25 * k))
	draw_circle(Vector2.ZERO, radius * (1.0 + 0.2 * _punch), core)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.25, 0.08, 0.05, k), 2.0)
	if kind == &"nape":
		draw_arc(Vector2.ZERO, radius + 10.0 + 4.0 * pulse, 0.0, TAU, 32, Color(1, 0.9, 0.9, 0.8 * k), 2.5)
		draw_string(ThemeDB.fallback_font, Vector2(-14, -radius - 16), "後頸", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1, 0.9, 0.9, k))
		return
	if dead or hp >= max_hp:
		return
	var top := Vector2(-HP_BAR_W / 2.0, -radius - 12.0)
	draw_rect(Rect2(top - Vector2(1, 1), Vector2(HP_BAR_W + 2, 6)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(top, Vector2(HP_BAR_W * _shown_hp / max_hp, 4)), Color(1.0, 0.95, 0.8))
	draw_rect(Rect2(top, Vector2(HP_BAR_W * hp / max_hp, 4)), Color(1.0, 0.6, 0.2))
