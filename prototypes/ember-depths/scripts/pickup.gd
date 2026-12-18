extends Node2D
## Loot gem: pops out of a kill, then flies into the hero. Visual only — the item is credited on the kill.

var target: Node2D


func launch(at: Vector2, color: Color, hero: Node2D) -> void:
	position = at
	target = hero
	%Body.color = color
	var tween := create_tween()
	tween.tween_property(self, "position", at + Vector2(Game.rng.randf_range(-40, 40), -50), 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.25)
	tween.tween_method(_fly, 0.0, 1.0, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _fly(k: float) -> void:
	if is_instance_valid(target):
		position = position.lerp(target.global_position, k)
