extends CharacterBody2D
## One enemy of any kind. `setup(kind, stage)` picks stats and behaviour from KINDS:
##   slime  chases and hurts on contact
##   archer keeps its distance and shoots
##   brute  closes in, then slams the ground after a telegraph
##   boss   the floor boss: walks slowly and cycles slam / shard burst / call guards / charge. Its HP is split
##          into the floor's bars; on the last bar it rages (faster cycle, faster steps), like Illfang's sword swap.
## Commands go to `battle` (spawn_projectile, spawn_telegraph, spawn_enemy, ...).

signal died(enemy: Node2D)

## Base stats on floor 1; Game scales them per floor. Names come from the floor's act (data/world.json).
const KINDS: Dictionary = {
	"slime": {"name": 0, "hp": 32.0, "atk": 8.0, "speed": 95.0, "radius": 18.0, "color": Color("6fae5a")},
	"archer": {"name": 1, "hp": 24.0, "atk": 9.0, "speed": 80.0, "radius": 17.0, "color": Color("d8d0b0")},
	"brute": {"name": 2, "hp": 110.0, "atk": 20.0, "speed": 60.0, "radius": 30.0, "color": Color("8a6a50")},
	"boss": {"name": -1, "hp": 150.0, "atk": 22.0, "speed": 55.0, "radius": 56.0, "color": Color("b0402c")},
}

var battle: Node
var kind: String = "slime"
var display_name: String = ""
var max_hp: float = 1.0
var hp: float = 1.0
var atk: float = 1.0
var speed: float = 80.0
var radius: float = 18.0
var xp: int = 0
var gold: int = 0
var bars: int = 1  ## boss HP bars
var raging: bool = false
var frozen: bool = false  ## tests: stand still and do nothing
var strikes: int = 0  ## attacks started so far (the 3D view plays an attack clip when it grows)

var _contact_cd: float = 0.0
var _attack_cd: float = 1.5
var _state: String = "move"  ## move / windup / charge / recover
var _state_time: float = 0.0
var _windup_action: Callable
var _knock: Vector2 = Vector2.ZERO
var _charge_dir: Vector2 = Vector2.ZERO
var _boss_step: int = 0
var _telegraph: Node2D

@onready var _body: Polygon2D = %Body
@onready var _shape: CollisionShape2D = %Shape
@onready var _hp_bar: ProgressBar = %HpBar


func setup(new_kind: String, stage: int) -> void:
	kind = new_kind
	var data: Dictionary = KINDS[kind]
	var floor_info: Dictionary = Game.floor_data(stage)
	display_name = floor_info.boss if kind == "boss" else Game.act(stage).enemies[data.name]
	bars = int(floor_info.bars) if kind == "boss" else 1
	max_hp = data.hp * bars * Game.enemy_hp_scale(stage)
	hp = max_hp
	atk = data.atk * Game.enemy_atk_scale(stage)
	speed = data.speed
	radius = data.radius
	xp = Game.kill_xp(kind, stage)
	gold = Game.kill_gold(kind, stage)
	_body.scale = Vector2.ONE * radius
	_body.color = data.color
	(_shape.shape as CircleShape2D).radius = radius
	_hp_bar.position = Vector2(-radius, -radius - 14.0)
	_hp_bar.size.x = radius * 2.0
	_hp_bar.visible = false
	_attack_cd = Game.rng.randf_range(0.8, 2.0)


func _physics_process(delta: float) -> void:
	if frozen or battle.player.dead:
		velocity = Vector2.ZERO
		return
	var player: Node2D = battle.player
	var to: Vector2 = player.global_position - global_position
	var dist: float = to.length()
	_contact_cd = maxf(_contact_cd - delta, 0.0)
	_attack_cd -= delta
	_state_time -= delta

	var want := Vector2.ZERO
	match _state:
		"windup":
			if _state_time <= 0.0:
				_windup_action.call()
		"recover":
			if _state_time <= 0.0:
				_state = "move"
		"charge":
			want = _charge_dir * 900.0
			if _state_time <= 0.0:
				_enter("recover", 0.6)
		"move":
			want = _think(to, dist)

	if _state == "charge":
		velocity = want
	elif want != Vector2.ZERO:
		velocity = want.normalized() * speed
	else:
		velocity = Vector2.ZERO
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 1800.0 * delta)
	move_and_slide()

	if dist < radius + player.radius + 4.0 and _contact_cd <= 0.0 and kind != "archer":
		_contact_cd = 0.8
		strikes += 1
		player.take_damage(atk * (1.5 if _state == "charge" else 1.0))


## Movement direction while in "move"; may start an attack.
func _think(to: Vector2, dist: float) -> Vector2:
	match kind:
		"archer":
			if _attack_cd <= 0.0 and dist < 520.0:
				_attack_cd = 1.8
				strikes += 1
				var spread: Array = [-0.26, 0.0, 0.26] if battle.mods.has("volley") else [0.0]
				for turn: float in spread:
					battle.spawn_projectile(global_position, to.normalized().rotated(turn) * 330.0, atk, 9.0, Color("e8e0c0"))
			if dist < 230.0:
				return -to
			if dist > 340.0:
				return to
			return to.orthogonal() * 0.4
		"brute":
			if _attack_cd <= 0.0 and dist < 120.0:
				_attack_cd = 2.6
				_windup(0.8, 115.0, global_position, _slam.bind(115.0, 1.0))
			return to
		"boss":
			if _attack_cd <= 0.0:
				_attack_cd = 1.6 if raging else 2.4
				_boss_attack(to)
			return to if dist > 160.0 else Vector2.ZERO
		"slime":
			if battle.mods.has("blink") and _attack_cd <= 0.0 and dist > 280.0:
				_attack_cd = 3.5
				var dest: Vector2 = battle.player.global_position - to.normalized() * 130.0
				_windup(0.6, radius + 12.0, dest, func() -> void:
					global_position = dest
					_enter("recover", 0.3))
	return to


func _boss_attack(to: Vector2) -> void:
	_boss_step += 1
	match _boss_step % 4:
		1:
			_windup(1.0, 200.0, global_position, _slam.bind(200.0, 1.3))
		2:
			_windup(0.6, radius + 20.0, global_position, _bullet_ring)
		3:
			_windup(0.5, radius + 20.0, global_position, _summon)
		0:
			_charge_dir = to.normalized()
			_telegraph = battle.spawn_telegraph_line(global_position, _charge_dir, 520.0, radius * 2.0, 0.8)
			_state = "windup"
			_state_time = 0.8
			_windup_action = func() -> void: _enter("charge", 520.0 / 900.0)


func _windup(time: float, area: float, at: Vector2, action: Callable) -> void:
	strikes += 1
	_telegraph = battle.spawn_telegraph(at, area, time)
	_windup_action = action
	_enter("windup", time)


func _enter(state: String, time: float) -> void:
	_state = state
	_state_time = time


func _slam(area: float, mult: float) -> void:
	var player: Node2D = battle.player
	if player.global_position.distance_to(global_position) <= area + player.radius:
		player.take_damage(atk * mult * 1.4)
	battle.spawn_ring(global_position, area, Color(1, 0.5, 0.3, 0.8))
	battle.shake(0.35)
	_enter("recover", 0.6)


func _bullet_ring() -> void:
	var offset: float = Game.rng.randf() * TAU
	for i: int in 14:
		var dir: Vector2 = Vector2.from_angle(offset + TAU * i / 14.0)
		battle.spawn_projectile(global_position + dir * radius, dir * 260.0, atk * 0.8, 11.0, Color("ff7a4a"))
	_enter("recover", 0.4)


func _summon() -> void:
	for i: int in 3:
		battle.spawn_enemy("slime", global_position + Vector2.from_angle(TAU * i / 3.0) * (radius + 50.0))
	_enter("recover", 0.4)


## Boss HUD: how many HP bars are left (the current one counts) and how full the current one is.
func bars_left() -> int:
	return ceili(hp / (max_hp / bars))


func bar_fill() -> float:
	var per: float = max_hp / bars
	return (hp - (bars_left() - 1) * per) / per


func hit(amount: float, from_dir: Vector2, knock: float = 1.0) -> void:
	if hp <= 0.0:
		return
	hp -= amount
	_hp_bar.visible = kind != "boss"
	_hp_bar.value = hp / max_hp * 100.0
	if kind != "boss":
		_knock = from_dir * 260.0 * knock * (0.4 if kind == "brute" else 1.0)
	elif not raging and bars > 1 and hp <= max_hp / bars:
		raging = true
		speed *= 1.5
		_body.color = _body.color.lightened(0.25)
		battle.boss_rage(self)
	_body.modulate = Color(3, 3, 3)
	create_tween().tween_property(_body, "modulate", Color.WHITE, 0.12)
	if hp <= 0.0:
		if is_instance_valid(_telegraph):
			_telegraph.queue_free()
		died.emit(self)
		queue_free()
