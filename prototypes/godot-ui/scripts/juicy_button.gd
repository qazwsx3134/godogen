@tool
extends JuicyButton
## godot-ui 的預設音效。元件本體在 godot-kit 的 addons/proto_kit/ui_anim/juicy_button.gd。


func _init() -> void:
	hover_sound = preload("res://assets/sfx/drop_003.ogg")
	unhover_sound = preload("res://assets/sfx/unhover.ogg")
	press_sound = preload("res://assets/sfx/press.ogg")
