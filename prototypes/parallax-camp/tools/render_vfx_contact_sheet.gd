extends SceneTree
## Renders a 3x2 contact sheet of 6 representative Sword / Bow / Mage VFX mid-action for visual inspection.
## xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --script res://tools/render_vfx_contact_sheet.gd

const PLAYER_SCENE := preload("res://scenes/vfx/skill_vfx_player.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.content_scale_size = Vector2i(1440, 810)
	root.size = Vector2i(1440, 810)
	var bg := Polygon2D.new()
	bg.color = Color(0.06, 0.07, 0.12, 1.0)
	bg.polygon = PackedVector2Array([Vector2(0, 0), Vector2(1440, 0), Vector2(1440, 810), Vector2(0, 810)])
	root.add_child(bg)

	var fx: Node2D = PLAYER_SCENE.instantiate()
	root.add_child(fx)

	var samples := [
		["sword_crescent", Vector2(210, 290)],
		["sword_holy_pillar", Vector2(680, 320)],
		["bow_arrow_rain", Vector2(1080, 310)],
		["bow_thunder_snipe", Vector2(150, 660)],
		["mage_meteor_fall", Vector2(650, 670)],
		["mage_void_vortex", Vector2(1080, 660)],
	]
	for s in samples:
		fx.play_effect(s[0], s[1], 1.0, 1.15)

	# Advance ~10 frames (0.16s) to peak impact & particle spray.
	for i in 10:
		await process_frame

	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
	img.save_png(ProjectSettings.globalize_path("res://captures/vfx-contact-sheet.png"))
	print("SAVED captures/vfx-contact-sheet.png")
	quit(0)
