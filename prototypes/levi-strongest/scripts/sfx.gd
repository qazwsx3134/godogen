extends "res://addons/proto_kit/sfx_bank.gd"
## Placeholder sounds made by Synth. Drop assets/sfx/<event>.ogg or .wav to replace one without code changes.

const Synth = preload("res://addons/proto_kit/synth.gd")


func _ready() -> void:
	_streams = {
		&"catch_body": Synth.ramp(280.0, 92.0, 0.075, 0.27, 0.09),
		&"catch_wood": Synth.ramp(1250.0, 530.0, 0.055, 0.18, 0.08),
		&"heavy": Synth.ramp(160.0, 48.0, 0.105, 0.33, 0.04),
		&"launch": Synth.ramp(240.0, 900.0, 0.18, 0.25, 0.05, 0.7),
		&"hit": Synth.click(0.07, 0.45, 38.0),
		&"kill": Synth.ramp(1400.0, 300.0, 0.16, 0.35, 0.0, 1.6),
		&"bounce": Synth.click(0.05, 0.25, 55.0),
		&"tree": Synth.ramp(160.0, 420.0, 0.12, 0.35, 0.05),
		&"combo": Synth.notes([784.0, 1046.5], 0.06),
		&"pursuit": Synth.ramp(500.0, 1500.0, 0.1, 0.3, 0.1),
		&"hurt": Synth.ramp(220.0, 90.0, 0.25, 0.5, 0.1),
		&"warn": Synth.notes([880.0], 0.05),
		&"clear": Synth.notes([523.25, 659.25, 783.99, 1046.5], 0.09),
		&"unlock": Synth.notes([659.25, 987.77, 1318.5], 0.1),
		&"defeat": Synth.notes([392.0, 311.13, 261.63], 0.18, true),
		&"clang": Synth.notes([1760.0, 2349.3], 0.04),
		&"blade": Synth.ramp(900.0, 1300.0, 0.08, 0.3, 0.1),
		&"spin": Synth.ramp(300.0, 1200.0, 0.3, 0.2, 0.45, 0.8),
		&"pickup": Synth.notes([987.77, 1318.5], 0.05),
		&"gear": Synth.notes([783.99, 987.77, 1174.66, 1567.98], 0.06),
	}
	super()
