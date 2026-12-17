@tool
class_name CozyButton
extends JuicyButton


func _init() -> void:
	squash = Vector2(0.12, 0.20)
	rot_degrees = 2.5
	press_scale = 0.88
	hover_sound = null
	unhover_sound = null
	press_sound = null
