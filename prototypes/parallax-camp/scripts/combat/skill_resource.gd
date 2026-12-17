class_name SkillResource
extends Resource
## Cast timing and damage on the same 60 Hz timeline for the field and settlement.

const FPS := 60.0

@export_range(0, 60) var launch_frame := 3
@export var strike_frames := PackedInt32Array([7])
@export_range(1, 120) var cancel_frame := 28
@export_range(1, 120) var end_frame := 40
@export var damage := Vector2(1.0, 0.0)  # base and per skill level
@export var mana := Vector2.ZERO
@export_range(1, 10) var targets := 1
@export var element := Color.WHITE
@export var strike_offsets := PackedVector2Array([Vector2(0, -15)])
@export var cast_variants := PackedFloat32Array([-10.0, 12.0])


func interval() -> float:
	return cancel_frame / FPS


func multiplier(level: int) -> float:
	return damage.x + damage.y * level


func mana_cost(level: int) -> float:
	return mana.x + mana.y * level
