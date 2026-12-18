extends Node
## Driven by combat time, including the slowed interval while aiming.
signal window_changed(open: bool)
signal extended(seconds: float)
signal expired(shot_id: int)

@export_range(0.5, 5.0, 0.05) var chain_seconds := 1.35
@export_range(0.1, 1.0, 0.05) var turn_seconds := 0.45
@export_range(0.1, 2.0, 0.05) var bonus_seconds := 0.8

var remaining := 0.0
var window_left := 0.0
var _shot := -1
var _seen := {}


func begin(id: int, _velocity: Vector2) -> void:
	reset()
	_shot = id


func reset() -> void:
	_shot = -1
	_seen.clear()
	remaining = 0.0
	_close()


func finish(id: int, _kills: int, _reason: StringName) -> void:
	if id == _shot:
		reset()


func killed(target: int, id: int) -> void:
	if id != _shot or _shot < 0 or _seen.has(target):
		return
	_seen[target] = true
	remaining = maxf(remaining, chain_seconds)
	open_turn(id)


## Nonlethal nape strikes also grant a turn without starting a kill streak.
func open_turn(id: int) -> void:
	if id != _shot or id < 0:
		return
	window_left = turn_seconds
	window_changed.emit(true)


func turn(_velocity: Vector2) -> void:
	if window_left <= 0.0:
		return
	_close()
	if remaining > 0.0:
		remaining += bonus_seconds
		extended.emit(bonus_seconds)


func advance(dt: float) -> void:
	if dt <= 0.0:
		return
	if window_left > 0.0:
		if dt >= window_left:
			_close()
		else:
			window_left -= dt
	if remaining > 0.0:
		remaining = maxf(0.0, remaining - dt)
		if remaining <= 0.0:
			expired.emit(_shot)


func _close() -> void:
	if window_left > 0.0:
		window_left = 0.0
		window_changed.emit(false)
