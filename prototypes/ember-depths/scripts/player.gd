extends CharacterBody2D
## The climber: moves by the touch pad, swings at the nearest enemy on its own (swing speed, arc and reach come
## from the weapon type in hand) and fires the skills in Game.slots() on command. A skill ends in a post-motion
## delay: the hero cannot move or swing until it passes, which makes big skills risky. Stats come from Game.
## Effects go through `battle`.

signal hp_changed(hp: float, max_hp: float)
signal died

@export var speed: float = 270.0
@export var radius: float = 22.0
@export var attack_range: float = 125.0
@export var attack_interval: float = 0.5
@export var swing_arc_deg: float = 140.0
@export var dash_distance: float = 280.0

var battle: Node  ## battle.gd: spawn_text / spawn_ring / hit_enemies / shake
var move_input: Vector2 = Vector2.ZERO
var max_hp: float = 100.0
var hp: float = 100.0
var atk: float = 10.0
var crit: float = 0.05
var god_mode: bool = false
var facing: Vector2 = Vector2.UP
var cooldowns: Dictionary = {}  ## skill id -> seconds left
var stun: float = 0.0  ## post-motion delay left
var dead: bool = false
var strikes: int = 0  ## swings and skills so far (the 3D view plays an attack clip when it grows)
var chill_on_hit: bool = false  ## act mod "chill": a hit slows the climber
var chill: float = 0.0  ## seconds of slow left

var _swing_timer: float = 0.0
var _invuln: float = 0.0
var _dash_time: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_hit: Dictionary = {}
var _dash_mult: float = 1.0
var _dash_length: float = 280.0

@onready var _body: Node2D = %Body
@onready var _pointer: Node2D = %Pointer
@onready var _slash: Polygon2D = %Slash


func apply_stats(new_max_hp: float, new_atk: float, new_crit: float, heal_full: bool) -> void:
	var ratio: float = hp / max_hp
	max_hp = new_max_hp
	hp = max_hp if heal_full else max_hp * ratio
	atk = new_atk
	crit = new_crit
	var arms: Dictionary = Game.weapon()
	attack_interval = Game.attack_interval()
	swing_arc_deg = arms.arc
	attack_range = arms.range
	hp_changed.emit(hp, max_hp)


func _physics_process(delta: float) -> void:
	if dead:
		return
	for id: String in cooldowns:
		cooldowns[id] = maxf(cooldowns[id] - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	_body.modulate = Color(1.0, 0.75, 0.5) if stun > 0.0 else Color.WHITE
	_body.modulate.a = 0.5 if _invuln > 0.0 and _dash_time <= 0.0 and fmod(_invuln, 0.16) < 0.08 else 1.0

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = _dash_dir * _dash_length / 0.18
		move_and_slide()
		for enemy: Node2D in battle.enemies_near(global_position, radius + 40.0):
			if not _dash_hit.has(enemy):
				_dash_hit[enemy] = true
				battle.damage_enemy(enemy, atk * Game.prof_mult() * _dash_mult, _roll_crit(), _dash_dir)
				Game.add_proficiency(1)
		return
	if stun > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	chill = maxf(chill - delta, 0.0)
	velocity = move_input * speed * (0.6 if chill > 0.0 else 1.0)
	move_and_slide()
	if move_input.length() > 0.1:
		facing = move_input.normalized()

	_swing_timer -= delta
	var target: Node2D = battle.nearest_enemy(global_position, attack_range)
	if target:
		facing = (target.global_position - global_position).normalized()
		if _swing_timer <= 0.0:
			_swing()
	_pointer.rotation = facing.angle()


func _swing() -> void:
	_swing_timer = attack_interval
	strikes += 1
	var half: float = deg_to_rad(swing_arc_deg) * 0.5
	for enemy: Node2D in battle.enemies_near(global_position, attack_range + 15.0):
		var to: Vector2 = enemy.global_position - global_position
		if to.length() < 30.0 or absf(facing.angle_to(to)) <= half:
			battle.damage_enemy(enemy, atk * Game.prof_mult(), _roll_crit(), facing)
			Game.add_proficiency(1)
	_show_slash(facing.angle(), Color(1, 1, 1, 0.55))


func _show_slash(angle: float, color: Color) -> void:
	_slash.rotation = angle
	_slash.color = color
	_slash.visible = true
	_slash.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_slash, "modulate:a", 0.0, 0.18)
	tween.tween_callback(_slash.hide)


func _roll_crit() -> bool:
	return Game.rng.randf() < crit


func skill_ready(id: String) -> bool:
	return cooldowns.get(id, 0.0) <= 0.0 and stun <= 0.0 and _dash_time <= 0.0 and not dead and Game.skill_unlocked(id)


func cast(id: String) -> bool:
	if not skill_ready(id):
		return false
	var skill: Dictionary = Game.SKILLS[id]
	cooldowns[id] = skill.cd * Game.cooldown_mult()
	strikes += 1
	var target: Node2D = battle.nearest_enemy(global_position, skill.get("reach", dash_distance) + 60.0)
	if target:
		facing = (target.global_position - global_position).normalized()
	Game.add_proficiency(3)
	battle.spawn_text(global_position + Vector2(0, -56), skill.name, Color(0.6, 0.9, 1.0))
	if skill.has("dash"):
		_dash_dir = move_input.normalized() if move_input.length() > 0.1 and not target else facing
		_dash_time = 0.18
		_dash_length = skill.dash
		_dash_mult = skill.mult * (1.0 + Game.stat("skill_dmg") / 100.0)
		_invuln = maxf(_invuln, 0.3)
		_dash_hit = {}
		stun = skill.delay + 0.18
		battle.spawn_ring(global_position, 40.0, Color(0.7, 0.9, 1.0, 0.6))
	else:
		stun = skill.hits * 0.1 + skill.delay
		_strike_combo(skill, facing)
	return true


## A skill's hits land 0.1 s apart along its arc; the post-motion delay starts after the last.
func _strike_combo(skill: Dictionary, dir: Vector2) -> void:
	var half: float = deg_to_rad(skill.arc) * 0.5
	for hit: int in skill.hits:
		if dead:
			return
		for enemy: Node2D in battle.enemies_near(global_position, skill.reach):
			var to: Vector2 = enemy.global_position - global_position
			if to.length() < 30.0 or absf(dir.angle_to(to)) <= half:
				battle.damage_enemy(enemy, atk * skill.mult * Game.prof_mult() * (1.0 + Game.stat("skill_dmg") / 100.0),
					_roll_crit(), dir, 1.4)
		_show_slash(dir.angle() + (0.35 if hit % 2 else -0.35) * float(skill.hits > 1), Color(0.55, 0.85, 1.0, 0.8))
		battle.shake(0.1)
		if hit < skill.hits - 1:
			await get_tree().create_timer(0.1, false).timeout


func take_damage(amount: float) -> void:
	if dead or _invuln > 0.0 or god_mode:
		return
	if Game.rng.randf() * 100.0 < Game.stat("dodge"):
		_invuln = 0.35
		battle.spawn_text(global_position + Vector2(0, -40), "閃避", Color(0.7, 0.95, 1.0))
		return
	amount *= 1.0 - minf(Game.stat("guard"), 60.0) / 100.0
	hp = maxf(hp - amount, 0.0)
	_invuln = 0.35
	hp_changed.emit(hp, max_hp)
	battle.spawn_text(global_position + Vector2(0, -40), str(int(amount)), Color(1, 0.35, 0.3))
	if chill_on_hit:
		chill = 1.2
		_body.modulate = Color(0.6, 0.85, 1.4)
		create_tween().tween_property(_body, "modulate", Color.WHITE, 1.2)
	battle.shake(0.25)
	if hp <= 0.0:
		dead = true
		_body.modulate = Color(0.4, 0.4, 0.4, 0.6)
		died.emit()


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)
