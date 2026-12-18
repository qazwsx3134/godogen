extends "res://addons/proto_kit/sfx_bank.gd"
## Placeholder sounds made by Synth. Drop assets/sfx/<event>.ogg or .wav to replace one without code changes.

const Synth = preload("res://addons/proto_kit/synth.gd")


var _jet: AudioStreamPlayer


func _ready() -> void:
	_streams = {
		&"aim": Synth.ramp(470, 630, 0.07, 0.12, 0.01),
		&"hook_fire": Synth.ramp(1850, 420, 0.09, 0.22, 0.01),
		&"catch_wall": Synth.ramp(2450, 1050, 0.08, 0.21, 0.01),
		&"reel": Synth.ramp(390, 1080, 0.16, 0.09, 0.01),
		&"release": Synth.click(0.07, 0.22, 42),
		&"jet": _air(),
		&"empty": Synth.click(0.12, 0.35, 30),
		&"turn": Synth.ramp(420, 1440, 0.12, 0.19, 0.02),
		&"land": Synth.ramp(140, 42, 0.14, 0.25, 0.01),
		&"masonry": Synth.ramp(205, 70, 0.09, 0.28, 0.03),
		&"body_bump": Synth.ramp(105, 50, 0.13, 0.27, 0.01),
		&"slash": Synth.click(0.14, 0.26, 18),
		&"critical": Synth.ramp(1920, 830, 0.16, 0.24, 0.02),
		&"relay": Synth.notes([880, 1320], 0.045, true),
		&"step": Synth.ramp(95, 46, 0.14, 0.13, 0.01),
		&"dart": Synth.click(0.18, 0.21, 15),
		&"swipe": Synth.click(0.23, 0.35, 11),
		&"rush_hit": Synth.ramp(460, 85, 0.17, 0.26, 0.01),
		&"stomp": Synth.ramp(118, 40, 0.28, 0.38, 0.02),
		&"fall": Synth.ramp(132, 38, 0.37, 0.24, 0.01),
		&"boss_warn": Synth.notes([330, 440, 330], 0.12, true),
		&"boss_slam": Synth.ramp(180, 32, 0.43, 0.44, 0.01),
		&"boss_phase": Synth.notes([196, 294, 392], 0.12),
		&"drop": Synth.ramp(1050, 550, 0.13, 0.15, 0.01),
		&"gear_drop": Synth.notes([1319, 880], 0.085, true),
		&"magnet": Synth.ramp(220, 1046, 0.62, 0.06, 0.16),
		&"collected": Synth.notes([1046, 1318, 1568, 2093], 0.075, true),
		&"revive": Synth.notes([392, 523, 784, 1046], 0.1, true),
		&"transition": Synth.click(0.23, 0.15, 9),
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
	_jet = AudioStreamPlayer.new()
	add_child(_jet)
	_jet.stream = stream_for(&"jet")


func _exit_tree() -> void:
	_jet.stop()
	for voice: Variant in _players:
		voice.stop()


func jet(active: bool) -> void:
	if active == _jet.playing:
		return
	if active:
		played.emit(&"jet")
		_jet.volume_db = volume_db
		_jet.play()
	else:
		_jet.stop()


# Filtered noise with a private seed keeps audio independent of encounter rolls.
func _air() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	var bytes := PackedByteArray()
	bytes.resize(Synth.RATE * 2)
	var low := 0.0
	for i: Variant in Synth.RATE:
		var sample := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, sample, 0.42)
		bytes.encode_s16(i * 2, int(low * 4100.0))
	var air := Synth.to_stream(bytes)
	air.loop_end = Synth.RATE
	air.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return air
