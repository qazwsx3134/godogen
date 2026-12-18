extends Node2D
## Enemy bullet: flies straight, hurts the hero on touch, dies after `life` seconds or on hit.

var battle: Node
var velocity: Vector2 = Vector2.ZERO
var damage: float = 5.0
var radius: float = 9.0
var life: float = 3.5


func setup(at: Vector2, new_velocity: Vector2, new_damage: float, new_radius: float, color: Color) -> void:
	position = at
	velocity = new_velocity
	damage = new_damage
	radius = new_radius
	%Body.scale = Vector2.ONE * radius
	%Body.color = color


func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	var player: Node2D = battle.player
	if not player.dead and position.distance_to(player.global_position) < radius + player.radius:
		player.take_damage(damage)
		queue_free()
	elif life <= 0.0:
		queue_free()
