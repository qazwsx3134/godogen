extends Button

func _draw() -> void:
	if button_pressed:
		preload("res://scripts/selection_mark.gd").paint(self)
