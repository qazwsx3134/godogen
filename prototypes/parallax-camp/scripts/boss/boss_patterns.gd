class_name BossPatterns
extends Node2D
## Owns one active boss pattern at a time.  Patterns emit contact events; this
## coordinator gates them by cast id so a lingering warning cannot damage twice.

signal skill_hit(cast_id: int, kind: StringName)
signal warning_started(cast_id: int, kind: StringName)
signal finished(cast_id: int)

const GROUND_WAVE: StringName = &"ground_wave"
const IMPACT_ZONE: StringName = &"impact_zone"

@export var first_delay := 0.55
@export var repeat_delay := 0.72

@onready var ground_wave: Node = $GroundWave
@onready var impact_zone: Node = $ImpactZone

var boss: Node2D
var player: Node2D
var running := false
var active_cast_id := -1
var active_kind: StringName = &""
var _next_kind: StringName = GROUND_WAVE
var _cooldown := 0.0
var _serial := 0
var _hit_cast := false


func _ready() -> void:
	ground_wave.connect("contacted", _on_pattern_contacted)
	ground_wave.connect("finished", _on_pattern_finished)
	impact_zone.connect("contacted", _on_pattern_contacted)
	impact_zone.connect("finished", _on_pattern_finished)
	hide()


func start(boss_node: Node2D, player_node: Node2D) -> void:
	cancel_all()
	boss = boss_node
	player = player_node
	running = is_instance_valid(boss) and is_instance_valid(player)
	_next_kind = GROUND_WAVE
	_cooldown = first_delay
	if running:
		show()
	else:
		hide()
func cancel_all() -> void:
	_serial += 1
	running = false
	active_cast_id = -1
	active_kind = &""
	_hit_cast = false
	_cooldown = 0.0
	ground_wave.call("cancel")
	impact_zone.call("cancel")
	hide()


func stop() -> void:
	cancel_all()


func is_pattern_active() -> bool:
	return active_cast_id >= 0


func _physics_process(delta: float) -> void:
	if not running:
		return
	if not is_instance_valid(boss) or not boss.get("alive") or not is_instance_valid(player) or player.get("downed"):
		cancel_all()
		return
	if active_cast_id >= 0:
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_launch_next()


func _launch_next() -> void:
	_serial += 1
	active_cast_id = _serial
	active_kind = _next_kind
	_hit_cast = false
	if active_kind == GROUND_WAVE:
		ground_wave.call("start", active_cast_id, boss, player)
		_next_kind = IMPACT_ZONE
	else:
		impact_zone.call("start", active_cast_id, boss, player)
		_next_kind = GROUND_WAVE
	warning_started.emit(active_cast_id, active_kind)


func _on_pattern_contacted(cast_id: int) -> void:
	if cast_id != active_cast_id or _hit_cast:
		return
	_hit_cast = true
	skill_hit.emit(cast_id, active_kind)


func _on_pattern_finished(cast_id: int) -> void:
	if cast_id != active_cast_id:
		return
	active_cast_id = -1
	active_kind = &""
	_hit_cast = false
	_cooldown = repeat_delay
	finished.emit(cast_id)
