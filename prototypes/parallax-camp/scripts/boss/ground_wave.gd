class_name GroundWavePattern
extends Node2D
## Telegraphs a short ground wave.  The player can avoid it by being airborne when
## the active window reaches their feet.  Damage is reported to the owner; this node
## only owns the warning, timing and contact geometry.

signal contacted(cast_id: int)
signal finished(cast_id: int)

const WARNING := 0
const ACTIVE := 1

@export var warning_seconds := 0.62
@export var active_seconds := 0.34
@export var wave_speed := 250.0
@export var contact_radius := 15.0

var cast_id := -1
var source: Node2D
var player: Node2D
var phase := -1
var wave_origin := Vector2.ZERO
var wave_direction := 1.0
var wave_distance := 0.0
var elapsed := 0.0
var did_contact := false


func start(id: int, boss: Node2D, target: Node2D) -> void:
	cast_id = id
	source = boss
	player = target
	phase = WARNING
	elapsed = 0.0
	wave_distance = 0.0
	did_contact = false
	wave_origin = boss.global_position + Vector2(0.0, 2.0)
	wave_direction = signf(target.global_position.x - wave_origin.x) if is_instance_valid(target) else 1.0
	if is_zero_approx(wave_direction):
		wave_direction = 1.0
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
		wave_distance = 0.0
	if phase != ACTIVE:
		return
	wave_distance += wave_speed * delta
	if not did_contact and is_instance_valid(player) and not player.get("downed"):
		var player_delta := player.global_position - (wave_origin + Vector2(wave_direction * wave_distance, 0.0))
		# A jump is the intended answer to this warning; do not use the body's
		# collision mask, because a double jump can be between physics contacts.
		var grounded: bool = player.has_method("is_on_floor") and player.is_on_floor()
		if grounded and absf(player_delta.x) <= contact_radius and absf(player_delta.y) <= 18.0:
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
	var origin := to_local(wave_origin)
	var direction := Vector2(wave_direction, 0.0)
	if phase == WARNING:
		var pulse := 0.72 + 0.18 * sin(elapsed * 11.0)
		# Cover the complete active travel plus the contact radius; warning and
		# hit geometry therefore cannot disagree when tuning speed or duration.
		var warning_length := wave_speed * active_seconds + contact_radius
		var start := origin + Vector2.UP * 5.0
		var end := start + direction * warning_length
		draw_line(start, end, Color("582233"), 6.0)
		draw_line(start, end, Color(1.0, 0.47, 0.08, pulse), 4.0)
		for step in range(6, int(warning_length), 13):
			var tip := start + direction * step
			var back := tip - direction * 3.0
			draw_polyline(PackedVector2Array([back + Vector2.UP * 3, tip, back + Vector2.DOWN * 3]), Color("fff4af"), 1.5)

	else:
		var tip := origin + direction * wave_distance
		var glow := Color(1.0, 0.62, 0.28, 0.72)
		draw_line(tip + Vector2(0, -12), tip + Vector2(0, 12), glow, 5.0, true)
		draw_line(tip + Vector2(-8 * wave_direction, -7), tip + Vector2(0, 0), Color(1.0, 0.95, 0.55, 0.85), 2.0, true)
		draw_line(tip + Vector2(-8 * wave_direction, 7), tip + Vector2(0, 0), Color(1.0, 0.95, 0.55, 0.85), 2.0, true)
