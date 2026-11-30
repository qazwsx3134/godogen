extends SceneTree
## Authoring tool: builds editable .tscn scenes for godot_vfx/layers/* and scenes/vfx_lab_demo.tscn.
## Existing scenes are preserved unless --overwrite is passed.

const SceneBuilder := preload("res://addons/proto_kit/scene_builder.gd")
const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

const GEM_AURA_PATH := "res://addons/godot_vfx/layers/gem_aura_3d.tscn"
const SKY_BEAM_PATH := "res://addons/godot_vfx/layers/sky_beam_3d.tscn"
const IMPACT_BURST_PATH := "res://addons/godot_vfx/layers/impact_burst_3d.tscn"
const DEMO_PATH := "res://scenes/vfx_lab_demo.tscn"


func _initialize() -> void:
	_build_all.call_deferred()


func _build_all() -> void:
	var overwrite := OS.get_cmdline_user_args().has("--overwrite")
	var opts := {"overwrite": overwrite}

	var r1 := SceneBuilder.save_scene(_make_gem_aura(), GEM_AURA_PATH, opts)
	var r2 := SceneBuilder.save_scene(_make_sky_beam(), SKY_BEAM_PATH, opts)
	var r3 := SceneBuilder.save_scene(_make_impact_burst(), IMPACT_BURST_PATH, opts)
	var r4 := SceneBuilder.save_scene(_make_demo(), DEMO_PATH, {
		"overwrite": overwrite,
		"expected_refs": [GEM_AURA_PATH, SKY_BEAM_PATH, IMPACT_BURST_PATH],
	})
	var ok := bool(r1.ok) and bool(r2.ok) and bool(r3.ok) and bool(r4.ok)
	print("build_vfez_scenes: ", "OK" if ok else "FAIL", " ", [r1.nodes, r2.nodes, r3.nodes, r4.nodes])
	quit(0 if ok else 1)


func _spark_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.032
	m.height = 0.064
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	return m


func _make_radial_laser_mesh() -> CylinderMesh:
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = 0.028
	cyl.top_radius = 0.135
	cyl.height = 1.0
	cyl.radial_segments = 12
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	return cyl


func _make_gem_aura() -> Node3D:
	var root := Node3D.new()
	root.name = "GemAura3D"
	root.set_script(load("res://addons/godot_vfx/layers/gem_aura_3d.gd"))

	var core := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.45, 1.45)
	core.mesh = quad
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.material_override = Vfez.halo_billboard_material(Color("b975ff"), 2, false)
	core.position = Vector3(0, 0.28, 0)
	SceneBuilder.add(root, SceneBuilder.unique(core), "CoreHalo")

	# 16 radiating 3D laser shafts pointing outward across upper/side 3D directions
	var radial_host := Node3D.new()
	radial_host.position = Vector3(0, 0.28, 0)
	SceneBuilder.add(root, SceneBuilder.unique(radial_host), "RadialBeams")

	var shared_ray_mesh := _make_radial_laser_mesh()
	var total_beams := 16
	var golden_angle := 2.399963229728653 # ~137.5 deg
	for i in total_beams:
		var pivot := Node3D.new()
		# Distribute elevations from horizontal-diagonal (16 deg) up to steep skyward (76 deg)
		var elev_deg := lerpf(16.0, 76.0, fposmod(float(i) * 0.37 + 0.12, 1.0))
		var azim := float(i) * golden_angle
		var elev := deg_to_rad(elev_deg)
		var dir := Vector3(cos(azim) * cos(elev), sin(elev), sin(azim) * cos(elev)).normalized()
		pivot.basis = Basis(Quaternion(Vector3.UP, dir))
		SceneBuilder.add(radial_host, pivot, "Beam%d" % i)

		var ray := MeshInstance3D.new()
		ray.mesh = shared_ray_mesh
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ray.position = Vector3(0, 0.5, 0) # Base sits at pivot origin, laser shoots out along +Y
		ray.material_override = Vfez.laser_ray_material(Color("b975ff"), 2, false, float(i) / float(total_beams))
		SceneBuilder.add(pivot, ray, "Ray")

	var star := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.75, 1.75)
	star.mesh = plane
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.material_override = Vfez.aura_material(Color("b975ff"), 2, false)
	star.position = Vector3(0, 0.06, 0)
	SceneBuilder.add(root, SceneBuilder.unique(star), "StarburstRing")

	var corona := MeshInstance3D.new()
	var corona_plane := PlaneMesh.new()
	corona_plane.size = Vector2(2.15, 2.15)
	corona.mesh = corona_plane
	corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corona.material_override = Vfez.aura_material(Color("ff6b7a"), 3, false)
	corona.position = Vector3(0, 0.14, 0)
	SceneBuilder.add(root, SceneBuilder.unique(corona), "OuterCorona")

	var ribbon := MeshInstance3D.new()
	var ribbon_plane := PlaneMesh.new()
	ribbon_plane.size = Vector2(1.95, 1.95)
	ribbon.mesh = ribbon_plane
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.material_override = Vfez.aura_material(Color.WHITE, 4, true)
	ribbon.position = Vector3(0, 0.34, 0)
	ribbon.rotation = Vector3(0.55, 0.0, 0.25)
	SceneBuilder.add(root, SceneBuilder.unique(ribbon), "PrismRibbon")

	var sparkles := CPUParticles3D.new()
	sparkles.emitting = false
	sparkles.amount = 32
	sparkles.lifetime = 1.15
	sparkles.explosiveness = 0.12
	sparkles.mesh = _spark_mesh()
	sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkles.emission_sphere_radius = 0.45
	sparkles.direction = Vector3(0, 1, 0)
	sparkles.spread = 42.0
	sparkles.gravity = Vector3(0, 0.48, 0)
	sparkles.initial_velocity_min = 0.50
	sparkles.initial_velocity_max = 1.45
	sparkles.scale_amount_min = 0.45
	sparkles.scale_amount_max = 1.25
	sparkles.position = Vector3(0, 0.22, 0)
	SceneBuilder.add(root, SceneBuilder.unique(sparkles), "Sparkles")

	var light := OmniLight3D.new()
	light.light_color = Color("d8a8ff")
	light.light_energy = 1.8
	light.omni_range = 3.6
	light.position = Vector3(0, 0.45, 0.18)
	SceneBuilder.add(root, SceneBuilder.unique(light), "AuraLight")

	return root


func _make_sky_beam() -> Node3D:
	var root := Node3D.new()
	root.name = "SkyBeam3D"
	root.set_script(load("res://addons/godot_vfx/layers/sky_beam_3d.gd"))

	var height := 26.0

	# Layer 1: Wide outer sky-piercing sheath (much thicker than radial laser rays)
	var outer_cyl := CylinderMesh.new()
	outer_cyl.bottom_radius = 1.15
	outer_cyl.top_radius = 1.55
	outer_cyl.height = height
	outer_cyl.radial_segments = 28
	outer_cyl.rings = 2
	outer_cyl.cap_top = false
	outer_cyl.cap_bottom = false

	var outer := MeshInstance3D.new()
	outer.mesh = outer_cyl
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer.material_override = Vfez.beam_material(Color("c982ff"), false, false)
	outer.position = Vector3(0, height * 0.5, 0)
	SceneBuilder.add(root, SceneBuilder.unique(outer), "OuterBeam")

	# Layer 2: High-speed spiraling laser energy jacket
	var sheath_cyl := CylinderMesh.new()
	sheath_cyl.bottom_radius = 0.85
	sheath_cyl.top_radius = 1.05
	sheath_cyl.height = height
	sheath_cyl.radial_segments = 24
	sheath_cyl.rings = 2
	sheath_cyl.cap_top = false
	sheath_cyl.cap_bottom = false

	var sheath := MeshInstance3D.new()
	sheath.mesh = sheath_cyl
	sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheath.material_override = Vfez.beam_material(Color("e6b0ff"), false, false)
	sheath.position = Vector3(0, height * 0.5, 0)
	SceneBuilder.add(root, SceneBuilder.unique(sheath), "LaserSheath")

	# Layer 3: Blazing white-hot laser core pillar
	var core_cyl := CylinderMesh.new()
	core_cyl.bottom_radius = 0.56
	core_cyl.top_radius = 0.66
	core_cyl.height = height
	core_cyl.radial_segments = 22
	core_cyl.rings = 2
	core_cyl.cap_top = false
	core_cyl.cap_bottom = false

	var core := MeshInstance3D.new()
	core.mesh = core_cyl
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.material_override = Vfez.beam_material(Color("ffffff"), false, true)
	core.position = Vector3(0, height * 0.5, 0)
	SceneBuilder.add(root, SceneBuilder.unique(core), "InnerCore")

	var shock := MeshInstance3D.new()
	var shock_plane := PlaneMesh.new()
	shock_plane.size = Vector2(2.6, 2.6)
	shock.mesh = shock_plane
	shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shock.material_override = Vfez.aura_material(Color("c982ff"), 4, false)
	shock.position = Vector3(0, 0.05, 0)
	SceneBuilder.add(root, SceneBuilder.unique(shock), "ShockwaveRing")

	var motes := CPUParticles3D.new()
	motes.emitting = false
	motes.one_shot = true
	motes.amount = 44
	motes.lifetime = 1.5
	motes.explosiveness = 0.25
	motes.mesh = _spark_mesh()
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_radius = 0.85
	motes.emission_ring_inner_radius = 0.25
	motes.emission_ring_height = 0.25
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 10.0
	motes.gravity = Vector3(0, 2.2, 0)
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 8.5
	motes.scale_amount_min = 0.55
	motes.scale_amount_max = 1.5
	motes.position = Vector3(0, 0.15, 0)
	SceneBuilder.add(root, SceneBuilder.unique(motes), "AscendMotes")

	var light := OmniLight3D.new()
	light.light_color = Color("f0d4ff")
	light.light_energy = 4.5
	light.omni_range = 7.5
	light.position = Vector3(0, 1.3, 0.2)
	SceneBuilder.add(root, SceneBuilder.unique(light), "BeamLight")

	return root


func _make_impact_burst() -> Node3D:
	var root := Node3D.new()
	root.name = "ImpactBurst3D"
	root.set_script(load("res://addons/godot_vfx/layers/impact_burst_3d.gd"))

	var flash := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	flash.mesh = quad
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.material_override = Vfez.halo_billboard_material(Color("ffe699"), 2, false)
	SceneBuilder.add(root, SceneBuilder.unique(flash), "FlashQuad")

	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.material_override = Vfez.aura_material(Color("ffe699"), 2, false)
	SceneBuilder.add(root, SceneBuilder.unique(ring), "RingQuad")

	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 16
	sparks.lifetime = 0.42
	sparks.explosiveness = 1.0
	sparks.mesh = _spark_mesh()
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 65.0
	sparks.gravity = Vector3(0, -6.5, 0)
	sparks.initial_velocity_min = 1.8
	sparks.initial_velocity_max = 4.2
	sparks.scale_amount_min = 0.35
	sparks.scale_amount_max = 0.85
	SceneBuilder.add(root, SceneBuilder.unique(sparks), "Sparks")

	return root


func _make_demo() -> Node3D:
	var root := Node3D.new()
	root.name = "VfxLabDemo"
	root.set_script(load("res://scenes/vfx_lab_demo.gd"))

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.13, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.68, 1.0)
	e.ambient_light_energy = 0.65
	env.environment = e
	SceneBuilder.add(root, env, "Environment")

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_energy = 1.1
	SceneBuilder.add(root, sun, "Sun")

	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 5.2)
	cam.rotation_degrees = Vector3(-16, 0, 0)
	cam.current = true
	SceneBuilder.add(root, cam, "Camera")

	var floor_mesh := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(14, 14)
	floor_mesh.mesh = fp
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.14, 0.15, 0.19, 1.0)
	floor_mesh.material_override = fm
	SceneBuilder.add(root, floor_mesh, "Floor")

	var crystal := MeshInstance3D.new()
	var cm := PrismMesh.new()
	cm.size = Vector3(0.75, 1.15, 0.75)
	crystal.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("a262f5")
	cmat.roughness = 0.22
	cmat.metallic = 0.15
	crystal.material_override = cmat
	crystal.position = Vector3(0, 0.65, 0)
	SceneBuilder.add(root, SceneBuilder.unique(crystal), "DemoCrystal")

	var aura := SceneBuilder.instance(GEM_AURA_PATH)
	aura.position = Vector3(0, 0.35, 0)
	SceneBuilder.add(root, SceneBuilder.unique(aura), "GemAura3D")

	var beam := SceneBuilder.instance(SKY_BEAM_PATH)
	beam.position = Vector3(0, 0.1, 0)
	SceneBuilder.add(root, SceneBuilder.unique(beam), "SkyBeam3D")

	var burst := SceneBuilder.instance(IMPACT_BURST_PATH)
	burst.position = Vector3(0, 0.65, 0)
	SceneBuilder.add(root, SceneBuilder.unique(burst), "ImpactBurst3D")

	var hud := CanvasLayer.new()
	SceneBuilder.add(root, hud, "HUD")

	var bar := VBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 20
	bar.offset_top = 16
	bar.offset_right = -20
	SceneBuilder.add(hud, bar, "TopBar")

	var status := Label.new()
	status.text = "Godot VFX Lab · 四射雷射光束 ＋ 直衝天際粗光柱"
	SceneBuilder.add(bar, SceneBuilder.unique(status), "StatusLabel")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	SceneBuilder.add(bar, row, "Buttons")

	for spec in [
		["Tier1Btn", "Tier 1 微光"],
		["Tier2Btn", "Tier 2 紫晶四射光束"],
		["Tier3Btn", "Tier 3 星鑽強雷射"],
		["UniqueBtn", "Tier 4 七彩雷射＋粗光柱"],
		["BeamBtn", "發射直衝天際粗光束"],
		["BurstBtn", "觸發撞擊爆閃"],
	]:
		var btn := Button.new()
		btn.text = spec[1]
		SceneBuilder.add(row, SceneBuilder.unique(btn), spec[0])

	return root
