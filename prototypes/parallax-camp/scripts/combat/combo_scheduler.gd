extends RefCounted
## A single buffered press survives startup and impact. Both modes use the same cursor and cancel gate.

const Move := preload("res://scripts/combat/skill_resource.gd")
const STEP_COUNT := 3
const CHAIN_IDLE_FRAMES := 48

var move: Move
var frame := -1
var next_slot := 0
var buffered := false
var _idle_frames := 0


func can_start() -> bool:
	return move == null or frame >= move.cancel_frame


func start(action: Move) -> void:
	move = action
	frame = 0
	next_slot = (next_slot + 1) % STEP_COUNT
	buffered = false
	_idle_frames = 0


func tick(automatic: bool) -> void:
	if move != null:
		frame += 1
		if frame >= move.end_frame:
			move = null
			frame = -1
	elif not automatic and not buffered and next_slot != 0:
		_idle_frames += 1
		if _idle_frames >= CHAIN_IDLE_FRAMES:
			next_slot = 0


func reset() -> void:
	move = null
	frame = -1
	next_slot = 0
	buffered = false
	_idle_frames = 0
