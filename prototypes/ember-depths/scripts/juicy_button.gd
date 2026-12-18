@tool
extends JuicyButton
## godot-ui's JuicyButton (hover stretch, press squish, TRANS_BACK release) with this game's placeholder blips:
## synthesised, so no audio files. Every clickable Button in town and on the battle HUD uses it.

const Synth = preload("res://addons/proto_kit/synth.gd")

static var _hover: AudioStreamWAV
static var _press: AudioStreamWAV


func _init() -> void:
	if _press == null:
		_hover = Synth.ramp(520.0, 600.0, 0.04, 0.12, 0.0)
		_press = Synth.ramp(320.0, 210.0, 0.08, 0.3, 0.0)
	hover_sound = _hover
	press_sound = _press
