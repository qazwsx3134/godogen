extends "res://addons/proto_kit/sfx_bank.gd"

const Synth = preload("res://addons/proto_kit/synth.gd")


func _ready() -> void:
	_streams = {
		&"jump": Synth.ramp(205.0, 485.0, 0.15, 0.30, 0.0, 0.65),
		&"dash": Synth.ramp(720.0, 260.0, 0.11, 0.24, 0.0, 0.45),
		&"land": Synth.click(0.17, 0.52, 25.0),
		&"stoke": Synth.click(0.35, 0.60, 8.0),
		&"inspect": Synth.notes([330.0, 440.0, 587.0], 0.065, true),
		&"cook": Synth.click(0.52, 0.45, 6.0),
		&"hit": Synth.click(0.07, 0.45, 34.0),
		&"punch_low": Synth.ramp(150.0, 48.0, 0.11, 0.38, 0.0, 0.55),
		&"crit_ring": Synth.notes([1175.0, 1568.0], 0.045, true),
		&"kill": Synth.ramp(520.0, 170.0, 0.18, 0.28, 0.0, 0.6),
		&"gather": Synth.ramp(460.0, 720.0, 0.08, 0.18, 0.02),
		&"treasure": Synth.notes([784.0, 1175.0, 1568.0], 0.055, true),
		&"rare_drop": Synth.notes([587.0, 880.0, 1175.0], 0.055, true),
		&"epic_drop": Synth.notes([659.0, 880.0, 1175.0, 1568.0], 0.06, true),
		&"legendary_drop": Synth.notes([523.0, 659.0, 784.0, 1047.0, 1319.0, 1568.0], 0.07, true),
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


## Layered combat impact SFX: crisp hit + low body punch (+ metallic crit chime on crit/skill),
## with gentle combo pitch escalation so rapid multi-target cascades feel electric.
func play_impact(crit: bool, skill: bool, combo_hits := 0) -> void:
	var pitch := clampf(1.0 + minf(combo_hits, 15) * 0.012 + randf_range(-0.04, 0.04), 0.92, 1.24)
	_play_pitched(&"hit", pitch)
	_play_pitched(&"punch_low", pitch * 0.96)
	if crit:
		_play_pitched(&"crit", pitch)
		_play_pitched(&"crit_ring", pitch * 1.05)
	elif skill:
		_play_pitched(&"crit_ring", pitch)


func _play_pitched(id: StringName, pitch: float) -> void:
	if _players.is_empty() or not _streams.has(id):
		play(id)
		return
	var player: AudioStreamPlayer = _players[_next]
	player.pitch_scale = pitch
	play(id)
