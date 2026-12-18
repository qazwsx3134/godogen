extends Node2D
## Damage number / pickup text: rises, then fades and frees itself.


func show_text(at: Vector2, text: String, color: Color, big: bool = false) -> void:
	position = at + Vector2(Game.rng.randf_range(-10, 10), 0)
	%Label.text = text
	%Label.modulate = color
	scale = Vector2.ONE * (1.4 if big else 1.0)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 60.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.25).set_delay(0.35)
	tween.tween_callback(queue_free)
