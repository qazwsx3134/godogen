class_name ImpactZonePattern
extends Node2D
## Locks the player's current location during the warning, then checks a small
## active landing zone.  Moving out is the intended answer.

signal contacted(cast_id: int)
signal finished(cast_id: int)

const WARNING := 0
const ACTIVE := 1

@export var warning_seconds := 0.78
@export var active_seconds := 0.24
@export var radius := 24.0

var cast_id := -1
var source: Node2D
var player: Node2D
var phase := -1
var locked_position := Vector2.ZERO
var elapsed := 0.0
var did_contact := false


func start(id: int, boss: Node2D, target: Node2D) -> void:
	cast_id = id
	source = boss
	player = target
	phase = WARNING
	elapsed = 0.0
	did_contact = false
	locked_position = target.global_position if is_instance_valid(target) else boss.global_position
	show()
	queue_redraw()
func cancel() -> void:
	phase = -1
	cast_id = -1
	did_contact = false
	hide()
	queue_redraw()


func is_active() -> bool:
	return phase == ACTIVE


func is_warning() -> bool:
	return phase == WARNING


func _physics_process(delta: float) -> void:
	if phase < 0:
		return
	if not is_instance_valid(source) or not source.get("alive"):
		_finish()
		return
	elapsed += delta
	if phase == WARNING:
		if elapsed < warning_seconds:
			queue_redraw()
			return
		phase = ACTIVE
		elapsed = 0.0
	if phase != ACTIVE:
		return
	if not did_contact and is_instance_valid(player) and not player.get("downed"):
		if player.global_position.distance_to(locked_position) <= radius:
			did_contact = true
			contacted.emit(cast_id)
	if elapsed >= active_seconds:
		_finish()
	else:
		queue_redraw()


func _finish() -> void:
	var old_id := cast_id
	phase = -1
	cast_id = -1
	hide()
	queue_redraw()
	if old_id >= 0:
		finished.emit(old_id)


func _draw() -> void:
	if phase < 0:
		return
	var center := to_local(locked_position)
	var pulse := 0.5 + 0.22 * sin(elapsed * 9.0)
	if phase == WARNING:
		var remaining := 1.0 - clampf(elapsed / maxf(warning_seconds, 0.001), 0.0, 1.0)
		draw_circle(center, radius, Color(1.0, 0.07, 0.2, pulse * 0.46))
		draw_arc(center, radius, 0.0, TAU, 48, Color("691638"), 4.0, true)
		draw_arc(center, radius, 0.0, TAU, 48, Color("ff6876"), 2.0, true)
		draw_arc(center, radius * remaining, 0.0, TAU, 40, Color("fff2dc"), 1.5, true)
	else:
		draw_circle(center, radius, Color(1.0, 0.26, 0.25, 0.22))
		draw_arc(center, radius, 0.0, TAU, 32, Color(1.0, 0.84, 0.42, 0.95), 3.0, true)
