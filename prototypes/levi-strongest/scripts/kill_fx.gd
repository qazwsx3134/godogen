extends Node2D
## Presentation only: the steam puff of a kill (the blade afterimage is slash_trail). Real time; frees itself.

const LIFE := 1.2

var direction := Vector2.RIGHT
var _age := 0.0

@onready var steam: CPUParticles2D = %Steam


func _ready() -> void:
	steam.emitting = true


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()

