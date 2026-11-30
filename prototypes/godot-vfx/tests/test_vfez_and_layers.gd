extends "res://addons/proto_kit/test_kit.gd"

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")
const GemAuraScene := preload("res://addons/godot_vfx/layers/gem_aura_3d.tscn")
const SkyBeamScene := preload("res://addons/godot_vfx/layers/sky_beam_3d.tscn")
const ImpactBurstScene := preload("res://addons/godot_vfx/layers/impact_burst_3d.tscn")
const DemoScene := preload("res://scenes/vfx_lab_demo.tscn")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_shaders_and_materials()
	await _test_gem_aura()
	await _test_sky_beam()
	await _test_impact_burst()
	await _test_demo_scene()
	print("VFEZ & LAYERS checks: ", checks)
	_finish("VFEZ LAYERS TESTS")


func _test_shaders_and_materials() -> void:
	for shader: Shader in [Vfez.AURA_SHADER, Vfez.HALO_SHADER, Vfez.BEAM_SHADER, Vfez.LASER_RAY_SHADER, Vfez.CRYSTAL_SHADER]:
		var uniforms: Array = shader.get_shader_uniform_list()
		_expect(uniforms.size() >= 5, "shader parses uniforms: %s" % shader.resource_path)
	var m1 := Vfez.aura_material(Color("b975ff"), 1, false)
	var m3 := Vfez.aura_material(Color("ff5c72"), 3, false)
	var m4 := Vfez.aura_material(Color.WHITE, 4, true)
	_expect(float(m3.get_shader_parameter(&"intensity")) > float(m1.get_shader_parameter(&"intensity")),
		"higher rarity tier produces brighter aura intensity")
	_expect(is_equal_approx(float(m4.get_shader_parameter(&"prismatic_mix")), 1.0),
		"prismatic aura enables 7-color rainbow shader mix")
	var bm := Vfez.beam_material(Color("c982ff"), true, true)
	_expect(is_equal_approx(float(bm.get_shader_parameter(&"prismatic_mix")), 1.0),
		"prismatic beam enables spectral shift")
	var lm := Vfez.laser_ray_material(Color("b975ff"), 3, true, 0.25)
	_expect(is_equal_approx(float(lm.get_shader_parameter(&"hue_offset")), 0.25),
		"radial laser ray supports per-shaft rainbow hue offset")
	var cm := Vfez.crystal_glow_material(Color("b975ff"), 1.6, false)
	_expect(is_equal_approx(float(cm.get_shader_parameter(&"glow_strength")), 1.6),
		"crystal glow material preserves requested strength")


func _test_gem_aura() -> void:
	var aura := GemAuraScene.instantiate()
	root.add_child(aura)
	await _frames(1)
	_expect(not aura.visible and not aura.is_active, "aura starts hidden")

	aura.play_tier(1, Color("f6c25b"), false)
	var energy1: float = aura.aura_light.light_energy
	var halo1: float = aura._halo_mat.get_shader_parameter(&"intensity")
	_expect(aura.visible and aura.active_tier == 1 and aura.active_beam_count == 4 and not aura.outer_corona.visible,
		"tier 1 shows subtle single halo and 4 short rays without outer corona")

	aura.play_tier(2, Color("b975ff"), false)
	var energy2: float = aura.aura_light.light_energy
	var halo2: float = aura._halo_mat.get_shader_parameter(&"intensity")
	_expect(energy2 > energy1 and halo2 > halo1 and aura.active_beam_count == 8 and aura.sparkles.emitting,
		"tier 2 rare aura fires 8 radiating laser beams and emits sparkles")

	aura.play_tier(3, Color("ff5c72"), false)
	var energy3: float = aura.aura_light.light_energy
	var halo3: float = aura._halo_mat.get_shader_parameter(&"intensity")
	_expect(energy3 > energy2 and halo3 > halo2 and aura.active_beam_count == 12 and aura.outer_corona.visible and aura.prism_ribbon.visible,
		"tier 3 epic rare aura fires 12 radiating laser beams and unlocks outer corona/ribbon")

	aura.play_tier(4, Color.WHITE, true)
	_expect(aura.is_prismatic and aura.active_beam_count == 16 and is_equal_approx(float(aura._halo_mat.get_shader_parameter(&"prismatic_mix")), 1.0),
		"tier 4 unique aura fires all 16 7-color prismatic laser beams")

	aura.stop_aura()
	_expect(not aura.visible and not aura.is_active and aura.active_beam_count == 0, "stop_aura hides and deactivates")
	aura.queue_free()
	await _frames(1)


func _test_sky_beam() -> void:
	var beam := SkyBeamScene.instantiate()
	beam.hold_duration = 0.08
	root.add_child(beam)
	await _frames(1)
	var done := [false]
	beam.beam_finished.connect(func(): done[0] = true)
	beam.fire(Color("b975ff"), true, 1.2)
	_expect(beam.visible and beam.is_firing and beam.is_prismatic and beam.fire_count == 1 and beam.effective_radius > 1.2,
		"thick sky-piercing beam activates in prismatic mode with wide pillar radius")
	await _until(func() -> bool: return done[0], "sky beam completes lifecycle", 3.0)
	_expect(done[0] and not beam.visible and not beam.is_firing, "sky beam hides after completion")
	beam.queue_free()
	await _frames(1)


func _test_impact_burst() -> void:
	var burst := ImpactBurstScene.instantiate()
	root.add_child(burst)
	await _frames(1)
	burst.trigger(Vector3(1, 2, 3), Vector3.UP, Color("ffe699"), 1.0, false)
	_expect(burst.visible and burst.global_position.is_equal_approx(Vector3(1, 2, 3)),
		"impact burst moves to hit position and shows")
	burst.queue_free()
	await _frames(1)


func _test_demo_scene() -> void:
	var demo := DemoScene.instantiate()
	root.add_child(demo)
	await _frames(2)
	demo.get_node("%UniqueBtn").pressed.emit()
	await _frames(2)
	_expect(demo.aura.is_prismatic and demo.beam.is_firing, "demo unique button activates prismatic aura and beam")
	demo.queue_free()
	await _frames(1)

