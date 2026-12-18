extends "res://addons/proto_kit/test_kit.gd"
## L2: verifies all 4 procedural VFX shaders, all 18 Sword/Bow/Mage effects, and the VFX gallery scene.
## godot --headless --fixed-fps 60 --script res://tests/test_skill_vfx.gd

const VfxLib := preload("res://scripts/vfx/skill_vfx_library.gd")
const PLAYER_SCENE := preload("res://scenes/vfx/skill_vfx_player.tscn")
const GALLERY_SCENE := preload("res://scenes/vfx/skill_vfx_gallery.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 1. Verify shader uniform compilation on all 4 shaders.
	for sh in [VfxLib.SHADER_SLASH, VfxLib.SHADER_BEAM, VfxLib.SHADER_MAGIC, VfxLib.SHADER_RING]:
		var uniforms: Array = sh.get_shader_uniform_list()
		_expect(uniforms.size() >= 4, "shader %s exposes compiled uniforms (%d)" % [sh.resource_path, uniforms.size()])

	# 2. Verify catalog has 18 effects: 6 Sword, 6 Bow, 6 Mage.
	_expect(VfxLib.CATALOG.size() == 18, "catalog contains 18 skill VFX (got %d)" % VfxLib.CATALOG.size())
	var counts := {"劍士": 0, "弓手": 0, "法師": 0}
	for item in VfxLib.CATALOG:
		counts[item.role] = counts.get(item.role, 0) + 1
	_expect(counts["劍士"] == 6 and counts["弓手"] == 6 and counts["法師"] == 6,
		"balanced 6/6/6 class split: %s" % str(counts))

	# 3. Fire every single effect on SkillVfxPlayer and verify child spawn + ground snapping + cleanup.
	var fx: Node2D = PLAYER_SCENE.instantiate()
	fx.ground_probe = func(_x: float, _ref_y: float) -> float: return 214.0
	root.add_child(fx)
	fx.play_effect("sword_holy_pillar", Vector2(200, 110), 1.0, 1.0)
	var snapped := false
	for child in fx.get_children():
		if child is MeshInstance2D and absf(child.global_position.y - 212.0) < 6.0:
			snapped = true
	_expect(snapped, "ground-touching VFX snaps from mid-air (y=110) down to probed ground (y=214)")
	fx.clear()
	await _frames(1)
	for item in VfxLib.CATALOG:
		fx.play_effect(item.id, Vector2(200, 200), 1.0, 1.0)
		_expect(fx.get_child_count() > 0, "%s spawns active VFX layers" % item.id)
		fx.clear()
		await _frames(1)
	fx.queue_free()
	await _frames(2)

	# 4. Verify standalone gallery scene loads with all 18 buttons.
	var gallery: Node2D = GALLERY_SCENE.instantiate()
	root.add_child(gallery)
	await _frames(2)
	var grid: GridContainer = gallery.get_node("%EffectGrid")
	_expect(grid.get_child_count() == 18, "VFX gallery populates all 18 buttons (got %d)" % grid.get_child_count())
	gallery.queue_free()
	await _frames(2)

	_finish("SKILL VFX L2")
