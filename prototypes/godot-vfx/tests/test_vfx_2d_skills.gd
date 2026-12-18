extends SceneTree
## L2: verifies the shared 2D skill_vfx module in godot-vfx (4 shaders, 18 effects, ground snap).
## godot --headless --path prototypes/godot-vfx --fixed-fps 60 --script res://tests/test_vfx_2d_skills.gd

const VfxLib := preload("res://addons/godot_vfx/2d/skill_vfx/skill_vfx_library.gd")
const PLAYER_SCENE := preload("res://addons/godot_vfx/2d/skill_vfx/skill_vfx_player.tscn")

var _failures := 0


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for sh in [VfxLib.SHADER_SLASH, VfxLib.SHADER_BEAM, VfxLib.SHADER_MAGIC, VfxLib.SHADER_RING]:
		var uniforms: Array = sh.get_shader_uniform_list()
		_expect(uniforms.size() >= 4, "shader %s exposes compiled uniforms" % sh.resource_path)

	_expect(VfxLib.CATALOG.size() == 18, "2D catalog contains 18 effects (got %d)" % VfxLib.CATALOG.size())
	var counts := {"劍士": 0, "弓手": 0, "法師": 0}
	for item in VfxLib.CATALOG:
		counts[item.role] = counts.get(item.role, 0) + 1
	_expect(counts["劍士"] == 6 and counts["弓手"] == 6 and counts["法師"] == 6, "balanced 6/6/6 roles")

	var fx: Node2D = PLAYER_SCENE.instantiate()
	fx.ground_probe = func(_x: float, _ref_y: float) -> float: return 240.0
	root.add_child(fx)
	fx.play_effect("sword_holy_pillar", Vector2(200, 120), 1.0, 1.0)
	var snapped := false
	for child in fx.get_children():
		if child is MeshInstance2D and absf(child.global_position.y - 238.0) < 6.0:
			snapped = true
	_expect(snapped, "ground-touching 2D VFX snaps from mid-air to probed ground")
	fx.clear()
	await process_frame

	for item in VfxLib.CATALOG:
		fx.play_effect(item.id, Vector2(200, 200), 1.0, 1.0)
		_expect(fx.get_child_count() > 0, "%s spawns active layers" % item.id)
		fx.clear()
		await process_frame

	fx.queue_free()
	await process_frame
	await process_frame
	if _failures == 0:
		print("GODOT-VFX 2D SKILLS L2 PASSED")
		quit(0)
	else:
		print("GODOT-VFX 2D SKILLS L2 FAILED: %d" % _failures)
		quit(1)
