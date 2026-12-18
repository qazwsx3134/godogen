extends "res://addons/proto_kit/test_kit.gd"


## UiAnim attaches one-shots to the viewport. Fixed FPS advances simulation
## faster than the mixer, so a SceneTreeTimer cannot guarantee completion.
func _drain_ui_audio() -> void:
	await process_frame
	var deadline := Time.get_ticks_msec() + 3000
	while root.get_children().any(func(n): return n is AudioStreamPlayer):
		if Time.get_ticks_msec() >= deadline:
			_expect(false, "UI one-shots still attached after three seconds")
			return
		OS.delay_msec(5)
		await process_frame
