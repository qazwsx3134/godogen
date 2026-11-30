@tool
extends JuicyButton
## One More Rock 的按鈕手感：石頭與木作坊，擠壓較重、木頭敲擊聲。
## 元件本體在 godot-kit 的 addons/proto_kit/ui_anim/juicy_button.gd；單顆按鈕可在 Inspector 覆寫。


func _init() -> void:
	squash = Vector2(0.24, 0.4)
	rot_degrees = 4.0
	press_scale = 0.86
	hover_sound = preload("res://assets/sfx/ui_hover.ogg")
	press_sound = preload("res://assets/sfx/ui_press.ogg")
