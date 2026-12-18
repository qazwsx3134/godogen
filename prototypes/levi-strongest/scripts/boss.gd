extends Node2D
## Chapter boss (spec §8), an original placeholder giant seen from above.
## Phase 1 (DEFENDED): solid body (%Body, EnemySolid) with three weak points (left arm, right arm, eyes) placed outside
## it; they are titans of kind "weak" in WaveDirector, so the normal swept slash hits them.
## Phase 2 (EXPOSED): the boss kneels (smaller body) and the nape appears behind; one hit wins.
## Attack: every few seconds a red circle marks where Levi is, then the slam lands there (RunDirector applies damage).

const Look = preload("res://scripts/look.gd")

signal windup
signal attack_struck(center: Vector2, radius: float)
signal phase_changed(phase: int)
signal defeated

## Weak point offsets from the boss center: left arm, right arm, eyes (front faces the player at the bottom).
@export var weak_offsets: Array[Vector2] = [Vector2(-92, 28), Vector2(92, 28), Vector2(0, 84)]
@export var nape_offset := Vector2(0, -72)

var cfg: CombatConfig
var phase := 1
var parts: Array = []
var nape: Node2D
var is_defeated := false

var _attack_left := 0.0
var _windup_left := 0.0
var _target := Vector2.ZERO
var _sway := 0.0
var _wave: Node

@onready var shape: CollisionShape2D = %Body.get_node("Shape")


func setup(config: CombatConfig, wave: Node) -> void:
	cfg = config
	_attack_left = cfg.boss_attack_interval
	(shape.shape as CircleShape2D).radius = cfg.boss_body_radius
	for offset: Variant in weak_offsets:
		parts.append(wave.spawn_at(&"weak", global_position + offset))
	_wave = wave


func _ready() -> void:
	shape.shape = shape.shape.duplicate()


func telegraphing() -> bool:
	return _windup_left > 0.0


## Combat-time step, driven by RunDirector after the wave tick.
func tick(dt: float, levi_pos: Vector2) -> void:
	if is_defeated or dt <= 0.0:
		return
	_sway += dt
	if _windup_left > 0.0:
		_windup_left -= dt
		if _windup_left <= 0.0:
			_attack_left = cfg.boss_attack_interval
			attack_struck.emit(_target, cfg.boss_attack_radius)
	else:
		_attack_left -= dt
		if _attack_left <= 0.0:
			_target = levi_pos
			_windup_left = cfg.boss_attack_windup
			windup.emit()
	queue_redraw()


## RunDirector forwards every kill; only this boss's parts matter.
func part_killed(titan: Node2D) -> void:
	if titan == nape:
		is_defeated = true
		_windup_left = 0.0
		defeated.emit()
	# A broken part frees itself after its death animation: freed counts as broken.
	elif titan in parts and phase == 1 and parts.all(func(p: Variant) -> bool: return not is_instance_valid(p) or p.dead):
		phase = 2
		(shape.shape as CircleShape2D).radius = cfg.boss_kneel_radius
		nape = _wave.spawn_at(&"nape", global_position + nape_offset)
		phase_changed.emit(phase)
	queue_redraw()


func _draw() -> void:
	var r: float = cfg.boss_body_radius if phase == 1 else cfg.boss_kneel_radius
	var k := 0.0 if is_defeated else 1.0
	if telegraphing():
		var t := 1.0 - _windup_left / cfg.boss_attack_windup
		var c := to_local(_target)
		draw_circle(c, cfg.boss_attack_radius, Color(1.0, 0.1, 0.05, 0.1 + 0.2 * t))
		draw_arc(c, cfg.boss_attack_radius, 0.0, TAU, 48, Color(1.0, 0.3, 0.2, 0.9), 3.0)
		draw_arc(c, cfg.boss_attack_radius * t, 0.0, TAU, 48, Color(1.0, 0.6, 0.3, 0.8), 2.0)
	if not Look.bodies_2d:  # 2.5D: the billboard is the body; the ground shows its footprint
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0, 0, 0, 0.3), 3.0)
		return
	var skin := Color(0.55, 0.36, 0.3) if not is_defeated else Color(0.35, 0.3, 0.3)
	var bob := sin(_sway * 2.0) * 2.0 * k
	# Shadow, shoulders (arms reach toward the arm weak points), body, head.
	draw_circle(Vector2(0, r * 0.25), r * 1.1, Color(0, 0, 0, 0.3))
	if phase == 1:
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(side * r * 0.6, 0), weak_offsets[0 if side < 0 else 1], skin.darkened(0.2), 22.0)
	draw_circle(Vector2(0, bob), r, skin.darkened(0.25))
	draw_circle(Vector2(0, bob - r * 0.15), r * 0.6, skin)
	draw_arc(Vector2(0, bob), r, 0.0, TAU, 40, Color(0.2, 0.1, 0.08), 2.0)
	# Mane-like dark fur around the head marks the back (where the nape opens).
	draw_arc(Vector2(0, bob), r * 0.85, PI * 1.15, PI * 1.85, 20, Color(0.25, 0.15, 0.12), 8.0)
