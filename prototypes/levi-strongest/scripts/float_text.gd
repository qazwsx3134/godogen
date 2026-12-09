extends Node2D
## Floating number / combo popup. Presentation only, real time: pops in, rises, fades, frees itself.

@onready var label: Label = %Text


func show_text(text: String, color: Color, font_size: int, rise := 46.0, life := 0.7) -> void:
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.reset_size()
	label.position = -label.size / 2.0
	scale = Vector2(1.8, 1.8)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "position:y", position.y - rise, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "modulate:a", 0.0, life * 0.4).set_delay(life * 0.6)
	t.tween_callback(queue_free)
