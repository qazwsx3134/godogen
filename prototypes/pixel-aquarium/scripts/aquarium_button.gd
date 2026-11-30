@tool
extends JuicyButton
## 像素水族箱的按鈕手感：安靜的手帳風，擠壓輕、不旋轉（像素木框旋轉會鋸齒），水滴聲。
## 元件本體在 godot-kit 的 addons/proto_kit/ui_anim/juicy_button.gd；單顆按鈕可在 Inspector 覆寫。


func _init() -> void:
	squash = Vector2(0.1, 0.16)
	rot_degrees = 0.0
	press_scale = 0.92
	pitch_jitter = 0.05
	sfx_bus = &"Effects"  # 跟著聲音設定的音效音量
	hover_sound = preload("res://assets/audio/ui_hover.ogg")
	press_sound = preload("res://assets/audio/ui_press.ogg")
