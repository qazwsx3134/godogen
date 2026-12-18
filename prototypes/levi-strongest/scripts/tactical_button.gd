@tool
class_name TacticalButton
extends JuicyButton
## Survey Corps tactical interactive button following godot-ui conventions:
## crisp visual-only offset_transform hover stretch + subtle press squish + TRANS_BACK snap release,
## never reflowing Containers or shrinking hitboxes.


func _init() -> void:
	squash = Vector2(0.08, 0.14)
	rot_degrees = 1.6
	press_scale = 0.92
	width_full_rot = 140.0
	shadow_offset = 4.0
