extends Node
## Presentation only (spec §10): listens to combat events and plays effects, damage numbers, combo popups, screen
## shake and sounds. Never decides damage or touches collision. Screen shake is kept for the big moments: kills,
## starting the spin, and taking damage.

const CameraShake = preload("res://addons/proto_kit/camera_shake.gd")
const KillFx = preload("res://scenes/kill_fx.tscn")
const FloatText = preload("res://scenes/float_text.tscn")
const DamageNumber = preload("res://scenes/damage_number.tscn")
const SlashTrail = preload("res://scenes/slash_trail.tscn")
const Look = preload("res://scripts/look.gd")
const COMBO_TIERS := [[20, Color(1.0, 0.35, 0.3)], [10, Color(1.0, 0.6, 0.25)], [5, Color(1.0, 0.85, 0.3)], [0, Color(1.0, 0.95, 0.8)]]
## Hits on the same titan within this window stack upward instead of overlapping (ms, real time).
const STACK_WINDOW_MS := 450
const STACK_STEP := 30.0

var cfg: CombatConfig
var clock: Node
var player: CharacterBody2D
var wave: Node
var fx: Node2D
var hits: Node2D
var sfx: Node
var shake := CameraShake.new()
## 2.5D view: numbers, popups and blade trails stand up in screen space instead of lying on the ground.
## `project(world_pos, lift_m) -> screen_pos`; unset = draw them in the 2D world (tests, plain 2D view).
var project: Callable
var screen_layer: Node2D
var _stacks := {}  # titan id -> [stack index, last hit msec]
var _swing_side := 1.0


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
	player.enemy_hit.connect(_on_enemy_hit)
	player.enemy_killed.connect(_on_enemy_killed)
	player.bounced.connect(_on_bounced)
	player.pursued.connect(_on_pursued)
	player.blocked.connect(_on_blocked)
	player.blade_swapped.connect(func(left: int) -> void:
		popup(player.global_position + Vector2(0, -30), "換刀（剩 %d）" % left if left > 0 else "最後一把刀", Color(0.85, 0.92, 1.0), 22)
		sfx.play(&"blade"))
	player.spin_started.connect(func() -> void:
		shake.add_trauma(0.45)
		hits.ring(player.global_position, 10.0, 60.0, &"ice", 0.3, 2)
		popup(player.global_position + Vector2(0, -40), "迴旋斬！", Color(1, 0.85, 0.35), 32)
		sfx.play(&"spin", 0.0))
	player.shot_started.connect(func(_id: int, _v: Vector2) -> void: sfx.play(&"launch"))
	wave.spawned.connect(func(t: Node2D) -> void: hits.burst(t.position, &"smoke", 8, 40.0))


func _process(delta: float) -> void:
	shake.step(delta)


func popup(at: Vector2, text: String, color: Color, font_size: int, rise := 46.0) -> void:
	var label := FloatText.instantiate()
	_attach(label, at, 1.2)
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
	hits.spark(at, dir, &"hit", 6 if critical else 4)
	hits.star(at, &"hit", critical)
	sfx.play(&"hit", 0.0)
	var now := Time.get_ticks_msec()
	var stack: Array = _stacks.get(target_id, [-1, -STACK_WINDOW_MS])
	stack = [stack[0] + 1 if now - stack[1] < STACK_WINDOW_MS else 0, now]
	_stacks[target_id] = stack
	var titan: Node2D = wave.by_id(target_id)
	slash(titan.global_position if titan else at, titan.radius if titan else 20.0, titan != null and titan.dead)
	var number := DamageNumber.instantiate()
	var stack_offset := Vector2(0, -18.0 - STACK_STEP * stack[0])
	if project.is_valid():
		_attach(number, titan.global_position if titan else at, Look.HEIGHT.get(titan.kind if titan else &"normal", 1.5), stack_offset)
	else:
		_attach(number, (titan.global_position + Vector2(0, -titan.radius)) if titan else at, 0.0, stack_offset)
	number.show_damage(roundi(damage), critical)


func _on_enemy_killed(_target_id: int, _shot_id: int, at: Vector2) -> void:
	var combo: int = player.combo
	clock.hit_stop(cfg.hit_stop_kill)
	var effect := KillFx.instantiate()
	effect.position = at
	effect.direction = player.velocity.normalized()
	fx.add_child(effect)
	hits.ring(at, 8.0, 34.0, &"hit", 0.25, 2)
	hits.burst(at, &"smoke", 10, 70.0)
	shake.add_trauma({5: 0.5, 10: 0.65, 20: 0.8}.get(combo, 0.3), 0.8)
	sfx.play(&"kill", 0.0)
	if combo >= 2:
		var color: Color = COMBO_TIERS.filter(func(t: Array) -> bool: return combo >= t[0])[0][1]
		popup(at + Vector2(0, -44), "%d 連斬！" % combo, color, mini(34 + combo * 2, 60), 60.0)
		sfx.play(&"combo", 0.0)


func _on_bounced(at: Vector2, bumper: bool) -> void:
	hits.spark(at, player.velocity.normalized(), &"gold" if bumper else &"smoke", 3)
	sfx.play(&"tree" if bumper else &"bounce")


func _on_pursued(from: Vector2, to: Vector2) -> void:
	var cable := Line2D.new()
	cable.points = PackedVector2Array([from, to])
	cable.width = 2.0
	cable.default_color = Color(0.85, 0.9, 0.95, 0.9)
	fx.add_child(cable)
	create_tween().tween_property(cable, "modulate:a", 0.0, 0.25).finished.connect(cable.queue_free)
	hits.spark(from, (from - to).normalized(), &"smoke", 5)
	sfx.play(&"pursuit", 0.0)


## Armored front: the blade glances off. No damage number, a hard metallic spark instead.
func _on_blocked(at: Vector2) -> void:
	hits.spark(at, -player.velocity.normalized(), &"ice", 6)
	hits.star(at, &"ice", true)
	popup(at + Vector2(0, -24), "鏘！", Color(0.8, 0.9, 1.0), 26, 30.0)
	sfx.play(&"clang", 0.0)


func picked(kind: StringName, at: Vector2) -> void:
	popup(at + Vector2(0, -20), "+瓦斯" if kind == &"gas" else "+刀刃", Color(0.75, 0.9, 1.0), 22, 30.0)
	sfx.play(&"pickup", 0.0)


func picked_gear(item: Dictionary, at: Vector2) -> void:
	var Armory := preload("res://scripts/armory.gd")
	popup(at + Vector2(0, -24), "+" + Armory.label(item.id, item.rarity), Armory.RARITY_COLORS[item.rarity], 24 + 4 * item.rarity, 40.0)
	sfx.play(&"gear", 0.0)


func player_hurt(at: Vector2) -> void:
	shake.add_trauma(0.7)
	hits.burst(at, &"fire", 10, 60.0)
	sfx.play(&"hurt", 0.0)
