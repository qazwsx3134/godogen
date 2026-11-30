extends "res://addons/proto_kit/sfx_bank.gd"

const Synth = preload("res://addons/proto_kit/synth.gd")


func _ready() -> void:
	_streams = {
		&"jump": Synth.ramp(205.0, 485.0, 0.15, 0.30, 0.0, 0.65),
		&"land": Synth.click(0.17, 0.52, 25.0),
		&"stoke": Synth.click(0.35, 0.60, 8.0),
		&"inspect": Synth.notes([330.0, 440.0, 587.0], 0.065, true),
		&"cook": Synth.click(0.52, 0.45, 6.0),
		&"hit": Synth.click(0.07, 0.45, 34.0),
		&"kill": Synth.ramp(520.0, 170.0, 0.18, 0.28, 0.0, 0.6),
		&"coin": Synth.notes([988.0, 1319.0], 0.05, true),
		&"levelup": Synth.notes([523.0, 659.0, 784.0, 1047.0], 0.08, true),
		&"hurt": Synth.ramp(300.0, 120.0, 0.12, 0.32, 0.0, 0.5),
		&"potion": Synth.notes([660.0, 880.0], 0.06, true),
		&"death": Synth.ramp(400.0, 70.0, 0.6, 0.35, 0.0, 0.5),
		&"swing": Synth.ramp(950.0, 320.0, 0.09, 0.16, 0.0, 0.4),
		&"crit": Synth.click(0.12, 0.62, 18.0),
		&"buff": Synth.notes([440.0, 660.0, 880.0], 0.06, true),
		&"job": Synth.notes([392.0, 523.0, 659.0, 784.0, 1047.0], 0.09, true),
	}
	super()
