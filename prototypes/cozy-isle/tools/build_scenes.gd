extends SceneTree
## One-time authoring tool that builds all editable .tscn scenes for Cozy Isle
## using PackedScene.pack() + ResourceSaver.save() and verifies reload & node counts.
## Run: Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tools/build_scenes.gd

const TEX_ROOT := "res://assets/textures/retro/"
const BUILDING_SCRIPT := preload("res://scripts/building_item.gd")
const CAMERA_SCRIPT := preload("res://scripts/diorama_camera.gd")
const ISLAND_SCRIPT := preload("res://scripts/island_controller.gd")
const CARD_SCRIPT := preload("res://scripts/building_card.gd")
const COZY_BTN_SCRIPT := preload("res://scripts/cozy_button.gd")
const HUD_SCRIPT := preload("res://scripts/hud.gd")
const MAIN_SCRIPT := preload("res://scripts/main.gd")

var _failed: int = 0


func _initialize() -> void:
	_build_all.call_deferred()


func _build_all() -> void:
	_save_scene(_make_cottage(), "res://scenes/buildings/cottage.tscn")
	_save_scene(_make_watchtower(), "res://scenes/buildings/watchtower.tscn")
	_save_scene(_make_pine_grove(), "res://scenes/buildings/pine_grove.tscn")
	_save_scene(_make_wood_fence(), "res://scenes/buildings/wood_fence.tscn")
	_save_scene(_make_lantern_post(), "res://scenes/buildings/lantern_post.tscn")
	_save_scene(_make_lighthouse(), "res://scenes/buildings/lighthouse.tscn")
	_save_scene(_make_shrine(), "res://scenes/buildings/shrine.tscn")
	_save_scene(_make_torii(), "res://scenes/buildings/torii.tscn")
	_save_scene(_make_island_terrain(), "res://scenes/island_12x12.tscn")
	_save_scene(_make_building_card(), "res://scenes/building_card.tscn")
	_save_scene(_make_hud(), "res://scenes/hud.tscn")
	_save_scene(_make_main(), "res://scenes/main.tscn")
	if _failed == 0:
		print("BUILD SCENES PASSED")
		quit(0)
	else:
		push_error("BUILD SCENES FAILED: %d" % _failed)
		quit(1)


# ------------------------------------------------------------------------------
# Material helpers (Pixel-Textured Low-Poly: Nearest filter + matte clay feel)
# ------------------------------------------------------------------------------

func _pixel_mat(tex_name: String, uv_scale: Vector3 = Vector3.ONE, tint: Color = Color.WHITE, roughness: float = 0.90) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex: Texture2D = load(TEX_ROOT + tex_name) as Texture2D
	if tex != null:
		mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = roughness
	mat.metallic = 0.0
	mat.uv1_scale = uv_scale
	return mat


func _flat_mat(color: Color, roughness: float = 0.88) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.0
	return mat


func _night_window_mat(tex_name: String, emit_color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = _pixel_mat(tex_name, Vector3.ONE, Color(1.0, 0.96, 0.90), 0.75)
	mat.emission_enabled = false
	mat.emission = emit_color
	mat.emission_energy_multiplier = 1.8
	return mat


func _contact_shadow_mesh(sx: float, sz: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "ContactShadow"
	var quad := PlaneMesh.new()
	quad.size = Vector2(sx, sz)
	mi.mesh = quad
	mi.position = Vector3(0.0, 0.008, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.12, 0.10, 0.30)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _box(node_name: String, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


func _prism_roof(node_name: String, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := PrismMesh.new()
	mesh.size = size
	mesh.left_to_right = 0.5
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


func _cylinder(node_name: String, top_r: float, bot_r: float, height: float, radial_seg: int, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = radial_seg
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	return mi


# ------------------------------------------------------------------------------
# 5 Miniature Buildings (Low-Poly + Nearest 64x64 pixel textures)
# ------------------------------------------------------------------------------

## 1. 暖木小舍 (2x2, 中高 2.1m)：明確正面木門 + 門前石踏板 + 紅瓦斜頂 + 夜間發光窗
func _make_cottage() -> Node3D:
	var root := Node3D.new()
	root.name = "Cottage"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "cottage")

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(1.88, 1.88))
	var stone_base_mat := _pixel_mat("wall_stone.png", Vector3(2.0, 0.5, 1.0), Color(0.95, 0.92, 0.88))
	var wall_mat := _pixel_mat("timber_square_clay.png", Vector3(2.0, 1.2, 1.0), Color(1.0, 0.97, 0.92))
	var roof_mat := _pixel_mat("roof_clay_red_center.png", Vector3(2.2, 1.4, 1.0), Color(0.98, 0.90, 0.85))
	var door_mat := _pixel_mat("door_wood_frame.png", Vector3.ONE)
	var step_mat := _pixel_mat("floor_stone_pattern.png", Vector3(1.0, 1.0, 1.0), Color(0.95, 0.93, 0.88))
	var win_mat := _night_window_mat("window_square_divided_lit.png", Color(1.0, 0.74, 0.34))
	var trim_mat := _pixel_mat("wall_timber.png", Vector3(1.0, 1.0, 1.0), Color(0.75, 0.62, 0.48))

	visual.add_child(_box("Foundation", Vector3(1.66, 0.24, 1.50), Vector3(0.0, 0.12, -0.05), stone_base_mat))
	var skirt := _box("FoundationSkirt", Vector3(1.74, 1.15, 1.58), Vector3(0.0, -0.57, -0.05), stone_base_mat)
	skirt.visible = false
	visual.add_child(skirt)
	visual.add_child(_box("Body", Vector3(1.56, 0.98, 1.40), Vector3(0.0, 0.72, -0.05), wall_mat))
	# 紅瓦雙坡屋頂（左右出簷）
	visual.add_child(_prism_roof("Roof", Vector3(1.68, 0.88, 1.86), Vector3(0.0, 1.62, -0.05), roof_mat, Vector3(0.0, 90.0, 0.0)))
	# 小煙囪
	visual.add_child(_box("Chimney", Vector3(0.28, 0.62, 0.28), Vector3(0.46, 1.82, -0.35), stone_base_mat))
	# 正面木門 (+Z 方向) 與門前雙層小踏石 + 小門簷
	visual.add_child(_box("FrontDoor", Vector3(0.42, 0.68, 0.08), Vector3(0.0, 0.56, 0.66), door_mat))
	visual.add_child(_box("DoorCanopy", Vector3(0.62, 0.09, 0.34), Vector3(0.0, 0.97, 0.76), roof_mat, Vector3(14.0, 0.0, 0.0)))
	visual.add_child(_box("DoorStep", Vector3(0.58, 0.08, 0.26), Vector3(0.0, 0.04, 0.82), step_mat))
	# 四處夜間發光窗（正面左右 + 兩側）
	var win_positions: Array[Array] = [
		["WinFrontL", Vector3(-0.48, 0.76, 0.66), Vector3(0.32, 0.32, 0.06)],
		["WinFrontR", Vector3(0.48, 0.76, 0.66), Vector3(0.32, 0.32, 0.06)],
		["WinSideL", Vector3(-0.79, 0.76, -0.05), Vector3(0.06, 0.34, 0.36)],
		["WinSideR", Vector3(0.79, 0.76, -0.05), Vector3(0.06, 0.34, 0.36)],
	]
	for w: Array in win_positions:
		var wmi: MeshInstance3D = _box(str(w[0]), w[2], w[1], win_mat)
		wmi.set_meta("night_glow", true)
		visual.add_child(wmi)
	# 轉角木柱增加微縮層次
	for sx: float in [-0.76, 0.76]:
		for sz: float in [-0.73, 0.63]:
			visual.add_child(_box("CornerPost_%d_%d" % [int(sx * 10), int(sz * 10)], Vector3(0.10, 1.0, 0.10), Vector3(sx, 0.72, sz), trim_mat))
	return root


## 2. 石磚望樓 (2x2, 高 3.55m)：垂直高聳主視覺錨點，長斜影 + 高處瞭望暖窗
func _make_watchtower() -> Node3D:
	var root := Node3D.new()
	root.name = "Watchtower"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "watchtower")

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(1.80, 1.80))
	var brick_mat := _pixel_mat("wall_brick_stone_center.png", Vector3(1.5, 2.2, 1.0), Color(0.92, 0.93, 0.96))
	var timber_mat := _pixel_mat("timber_square_clay_diagonal.png", Vector3(1.6, 1.0, 1.0), Color(0.98, 0.93, 0.86))
	var roof_mat := _pixel_mat("roof_clay_grey_center.png", Vector3(2.0, 1.6, 1.0), Color(0.86, 0.90, 0.96))
	var door_mat := _pixel_mat("door_wood_frame.png", Vector3.ONE)
	var win_mat := _night_window_mat("window_round_pane_lit.png", Color(1.0, 0.78, 0.38))

	visual.add_child(_box("BasePlinth", Vector3(1.56, 0.34, 1.56), Vector3(0.0, 0.17, 0.0), brick_mat))
	visual.add_child(_box("StoneShaft", Vector3(1.26, 1.78, 1.26), Vector3(0.0, 1.22, 0.0), brick_mat))
	visual.add_child(_box("TopGallery", Vector3(1.48, 0.74, 1.48), Vector3(0.0, 2.46, 0.0), timber_mat))
	visual.add_child(_cylinder("SpireRoof", 0.04, 1.18, 0.96, 4, Vector3(0.0, 3.30, 0.0), roof_mat))
	var spire: MeshInstance3D = visual.get_node("SpireRoof") as MeshInstance3D
	spire.rotation_degrees.y = 45.0
	# 正面拱門 (+Z)
	visual.add_child(_box("TowerDoor", Vector3(0.46, 0.74, 0.08), Vector3(0.0, 0.56, 0.65), door_mat))
	# 高處四面發光瞭望窗
	var top_wins: Array[Array] = [
		["TopWinF", Vector3(0.0, 2.48, 0.75), Vector3(0.40, 0.34, 0.06)],
		["TopWinB", Vector3(0.0, 2.48, -0.75), Vector3(0.40, 0.34, 0.06)],
		["TopWinL", Vector3(-0.75, 2.48, 0.0), Vector3(0.06, 0.34, 0.40)],
		["TopWinR", Vector3(0.75, 2.48, 0.0), Vector3(0.06, 0.34, 0.40)],
	]
	for tw: Array in top_wins:
		var mi: MeshInstance3D = _box(str(tw[0]), tw[2], tw[1], win_mat)
		mi.set_meta("night_glow", true)
		visual.add_child(mi)
	return root


## 3. 翠綠松木 (1x1, 中高 2.1m)：雙松樹不對稱微縮叢，依格座標自動微調高低
func _make_pine_grove() -> Node3D:
	var root := Node3D.new()
	root.name = "PineGrove"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "pine_grove")
	root.set("is_pine", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(0.92, 0.92))
	var trunk_mat := _pixel_mat("wall_timber.png", Vector3(1.0, 1.0, 1.0), Color(0.68, 0.52, 0.38))
	var foliage_dark := _pixel_mat("floor_ground_grass.png", Vector3(1.5, 1.5, 1.0), Color(0.42, 0.72, 0.46), 0.92)
	var foliage_light := _pixel_mat("floor_ground_grass.png", Vector3(1.2, 1.2, 1.0), Color(0.56, 0.84, 0.54), 0.92)

	# 主松樹（三層八角錐）
	visual.add_child(_cylinder("TrunkMain", 0.08, 0.12, 0.52, 6, Vector3(-0.08, 0.26, -0.05), trunk_mat))
	visual.add_child(_cylinder("Crown1", 0.06, 0.44, 0.66, 7, Vector3(-0.08, 0.74, -0.05), foliage_dark))
	visual.add_child(_cylinder("Crown2", 0.05, 0.36, 0.60, 7, Vector3(-0.08, 1.18, -0.05), foliage_light))
	visual.add_child(_cylinder("Crown3", 0.02, 0.25, 0.52, 7, Vector3(-0.08, 1.58, -0.05), foliage_light))
	# 旁側小松樹 + 小石頭點綴
	visual.add_child(_cylinder("TrunkSub", 0.05, 0.08, 0.34, 6, Vector3(0.24, 0.17, 0.20), trunk_mat))
	visual.add_child(_cylinder("SubCrown1", 0.04, 0.26, 0.48, 6, Vector3(0.24, 0.54, 0.20), foliage_light))
	visual.add_child(_cylinder("SubCrown2", 0.02, 0.17, 0.38, 6, Vector3(0.24, 0.86, 0.20), foliage_dark))
	return root


## 4. 木造圍籬 (1x1, 低 0.65m)：具 RailN/E/S/W 自動連段與門柱圓帽 PostCap
func _make_wood_fence() -> Node3D:
	var root := Node3D.new()
	root.name = "WoodFence"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "wood_fence")
	root.set("is_fence", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(0.70, 0.70))
	var wood_mat := _pixel_mat("floor_wood_planks.png", Vector3(1.0, 1.0, 1.0), Color(0.95, 0.86, 0.72))
	var cap_mat := _pixel_mat("wall_timber.png", Vector3(1.0, 1.0, 1.0), Color(1.0, 0.90, 0.74))

	visual.add_child(_box("CenterPost", Vector3(0.16, 0.58, 0.16), Vector3(0.0, 0.29, 0.0), wood_mat))
	visual.add_child(_box("PostCap", Vector3(0.22, 0.10, 0.22), Vector3(0.0, 0.62, 0.0), cap_mat))

	# 四向自動連段橫欄（各長 0.50m 剛好無縫接合相鄰格）
	var dirs: Array[Array] = [
		["RailN", Vector3(0.0, 0.0, -0.25), Vector3(0.08, 0.09, 0.50)],
		["RailS", Vector3(0.0, 0.0, 0.25), Vector3(0.08, 0.09, 0.50)],
		["RailE", Vector3(0.25, 0.0, 0.0), Vector3(0.50, 0.09, 0.08)],
		["RailW", Vector3(-0.25, 0.0, 0.0), Vector3(0.50, 0.09, 0.08)],
	]
	for d: Array in dirs:
		var holder := Node3D.new()
		holder.name = str(d[0])
		holder.add_child(_box("Upper", d[2], (d[1] as Vector3) + Vector3(0.0, 0.44, 0.0), wood_mat))
		holder.add_child(_box("Lower", d[2], (d[1] as Vector3) + Vector3(0.0, 0.22, 0.0), wood_mat))
		holder.visible = (str(d[0]) == "RailE" or str(d[0]) == "RailW")
		visual.add_child(holder)
	return root


## 5. 庭院暖燈 (1x1, 低中 1.25m)：懸臂燈籠 + 無陰影 OmniLight3D + 地面暖光貼花
func _make_lantern_post() -> Node3D:
	var root := Node3D.new()
	root.name = "LanternPost"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "lantern_post")
	root.set("is_lantern", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(0.58, 0.58))
	var stone_mat := _pixel_mat("wall_stone.png", Vector3.ONE, Color(0.90, 0.90, 0.92))
	var wood_mat := _pixel_mat("wall_timber.png", Vector3.ONE, Color(0.84, 0.72, 0.58))
	var iron_mat := _flat_mat(Color(0.22, 0.24, 0.28), 0.75)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.92, 0.72)
	core_mat.emission_enabled = false
	core_mat.emission = Color(1.0, 0.72, 0.28)
	core_mat.emission_energy_multiplier = 2.6
	core_mat.roughness = 0.5

	visual.add_child(_box("StoneBase", Vector3(0.34, 0.16, 0.34), Vector3(0.0, 0.08, 0.0), stone_mat))
	visual.add_child(_box("Pole", Vector3(0.11, 1.06, 0.11), Vector3(-0.04, 0.66, 0.0), wood_mat))
	visual.add_child(_box("CrossArm", Vector3(0.36, 0.08, 0.08), Vector3(0.10, 1.14, 0.0), wood_mat))
	visual.add_child(_box("LanternCap", Vector3(0.24, 0.08, 0.24), Vector3(0.20, 1.04, 0.0), iron_mat))
	var core: MeshInstance3D = _box("LanternCore", Vector3(0.18, 0.24, 0.18), Vector3(0.20, 0.89, 0.0), core_mat)
	core.set_meta("night_glow", true)
	visual.add_child(core)
	visual.add_child(_box("LanternBot", Vector3(0.20, 0.05, 0.20), Vector3(0.20, 0.75, 0.0), iron_mat))

	# 無陰影柔和點光源（遵守上限 16 盞與 shadow_enabled = false 預算）
	var light := OmniLight3D.new()
	light.name = "LampLight"
	light.position = Vector3(0.20, 0.92, 0.0)
	light.light_color = Color(1.0, 0.74, 0.38)
	light.light_energy = 2.8
	light.omni_range = 3.6
	light.omni_attenuation = 1.45
	light.shadow_enabled = false
	light.visible = false
	root.add_child(light)

	# 地面暖光貼花（超過 16 盞真光源上限時仍保留溫暖視覺提示）
	var halo := MeshInstance3D.new()
	halo.name = "LampHalo"
	var halo_mesh := PlaneMesh.new()
	halo_mesh.size = Vector2(2.2, 2.2)
	halo.mesh = halo_mesh
	halo.position = Vector3(0.15, 0.018, 0.0)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(1.0, 0.76, 0.36, 0.22)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.material_override = halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.visible = false
	root.add_child(halo)

	# 跳動火苗與飄升火星 3D 粒子 VFX（黃昏／星夜與拖曳預覽自動燃起）
	var flame := GPUParticles3D.new()
	flame.name = "FlameParticles"
	flame.position = Vector3(0.20, 0.90, 0.0)
	flame.amount = 14
	flame.lifetime = 0.72
	flame.randomness = 0.45
	flame.emitting = false
	var fproc := ParticleProcessMaterial.new()
	fproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	fproc.emission_sphere_radius = 0.055
	fproc.direction = Vector3(0.0, 1.0, 0.0)
	fproc.spread = 22.0
	fproc.gravity = Vector3(0.0, 0.35, 0.0)
	fproc.initial_velocity_min = 0.22
	fproc.initial_velocity_max = 0.55
	fproc.scale_min = 0.75
	fproc.scale_max = 1.25
	var fgrad := Gradient.new()
	fgrad.set_color(0, Color(1.0, 0.96, 0.62, 1.0))
	fgrad.add_point(0.45, Color(1.0, 0.54, 0.14, 0.92))
	fgrad.set_color(1, Color(0.85, 0.18, 0.06, 0.0))
	var fgrad_tex := GradientTexture1D.new()
	fgrad_tex.gradient = fgrad
	fproc.color_ramp = fgrad_tex
	flame.process_material = fproc
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(0.07, 0.07, 0.07)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.vertex_color_use_as_albedo = true
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.albedo_color = Color(1.4, 1.1, 0.7, 1.0)
	fmesh.material = fmat
	flame.draw_pass_1 = fmesh
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame)
	return root


## 6. 懸崖燈塔 (1x1, 高 3.2m)：放懸崖邊自動展開向下延伸石砌基座 CliffExtension + 旋轉暖光束 BeaconPivot
func _make_lighthouse() -> Node3D:
	var root := Node3D.new()
	root.name = "Lighthouse"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "lighthouse")
	root.set("is_lighthouse", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(0.95, 0.95))
	var stone_mat := _pixel_mat("wall_stone.png", Vector3(1.2, 1.8, 1.0), Color(0.88, 0.89, 0.92))
	var white_mat := _flat_mat(Color(0.96, 0.94, 0.88), 0.88)
	var red_mat := _flat_mat(Color(0.84, 0.30, 0.26), 0.85)
	var dark_mat := _flat_mat(Color(0.24, 0.26, 0.32), 0.72)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.95, 0.76)
	glow_mat.emission_enabled = false
	glow_mat.emission = Color(1.0, 0.82, 0.42)
	glow_mat.emission_energy_multiplier = 3.0

	# 標準底座與紅白條紋塔身
	visual.add_child(_cylinder("Base", 0.44, 0.48, 0.26, 8, Vector3(0.0, 0.13, 0.0), stone_mat))
	visual.add_child(_cylinder("Band1", 0.36, 0.42, 0.62, 8, Vector3(0.0, 0.56, 0.0), white_mat))
	visual.add_child(_cylinder("Band2", 0.31, 0.36, 0.58, 8, Vector3(0.0, 1.15, 0.0), red_mat))
	visual.add_child(_cylinder("Band3", 0.26, 0.31, 0.58, 8, Vector3(0.0, 1.72, 0.0), white_mat))
	visual.add_child(_cylinder("Gallery", 0.38, 0.34, 0.12, 8, Vector3(0.0, 2.06, 0.0), dark_mat))
	var lantern_room: MeshInstance3D = _cylinder("LanternRoom", 0.22, 0.22, 0.42, 8, Vector3(0.0, 2.33, 0.0), glow_mat)
	lantern_room.set_meta("night_glow", true)
	visual.add_child(lantern_room)
	visual.add_child(_cylinder("Dome", 0.04, 0.30, 0.32, 8, Vector3(0.0, 2.70, 0.0), red_mat))

	# 懸崖自適應延伸基座（僅在懸崖邊緣顯示：向下包覆崖壁 + 外沿石扶手）
	var cliff_ext := Node3D.new()
	cliff_ext.name = "CliffExtension"
	cliff_ext.visible = false
	cliff_ext.add_child(_cylinder("CliffPillar", 0.52, 0.64, 1.65, 8, Vector3(0.0, -0.78, 0.0), stone_mat))
	cliff_ext.add_child(_box("CliffButtressN", Vector3(0.24, 1.25, 0.24), Vector3(0.0, -0.55, -0.44), stone_mat))
	cliff_ext.add_child(_box("CliffButtressS", Vector3(0.24, 1.25, 0.24), Vector3(0.0, -0.55, 0.44), stone_mat))
	cliff_ext.add_child(_box("CliffDeck", Vector3(0.98, 0.14, 0.98), Vector3(0.0, 0.07, 0.0), stone_mat))
	visual.add_child(cliff_ext)

	# 夜間旋轉暖光錐（輕量半透明 Add 網格，零陰影開銷）
	var beacon := Node3D.new()
	beacon.name = "BeaconPivot"
	beacon.position = Vector3(0.0, 2.34, 0.0)
	beacon.visible = false
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.88, 0.52, 0.16)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam_l := _cylinder("BeamL", 0.08, 0.72, 3.6, 8, Vector3(0.0, 0.0, 1.85), beam_mat)
	beam_l.rotation_degrees.x = 90.0
	beam_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beam_r := _cylinder("BeamR", 0.08, 0.72, 3.6, 8, Vector3(0.0, 0.0, -1.85), beam_mat)
	beam_r.rotation_degrees.x = -90.0
	beam_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(beam_l)
	beacon.add_child(beam_r)
	root.add_child(beacon)

	var light := OmniLight3D.new()
	light.name = "LampLight"
	light.position = Vector3(0.0, 2.40, 0.0)
	light.light_color = Color(1.0, 0.82, 0.44)
	light.light_energy = 3.2
	light.omni_range = 4.6
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.visible = false
	root.add_child(light)
	return root


## 7. 微縮神社 (2x2)：朱紅木柱、千木入母屋頂、神前暖燈 + 自動鋪設白砂參道與石砌台基
func _make_shrine() -> Node3D:
	var root := Node3D.new()
	root.name = "Shrine"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "shrine")
	root.set("is_shrine_piece", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(1.92, 1.92))
	var stone_mat := _pixel_mat("wall_stone.png", Vector3(2.0, 0.8, 1.0), Color(0.88, 0.88, 0.86))
	var vermilion := _flat_mat(Color(0.84, 0.22, 0.18), 0.82)
	var cream_wall := _flat_mat(Color(0.95, 0.92, 0.84), 0.90)
	var roof_mat := _pixel_mat("roof_clay_grey_center.png", Vector3(2.2, 1.5, 1.0), Color(0.42, 0.44, 0.50))
	var gold_mat := _flat_mat(Color(0.92, 0.76, 0.34), 0.55)
	var glow_mat := _night_window_mat("window_square_divided_lit.png", Color(1.0, 0.76, 0.36))

	visual.add_child(_box("StonePlatform", Vector3(1.80, 0.28, 1.72), Vector3(0.0, 0.14, -0.04), stone_mat))
	var skirt := _box("FoundationSkirt", Vector3(1.86, 1.15, 1.78), Vector3(0.0, -0.57, -0.04), stone_mat)
	skirt.visible = false
	visual.add_child(skirt)
	visual.add_child(_box("Steps", Vector3(0.74, 0.18, 0.32), Vector3(0.0, 0.09, 0.88), stone_mat))
	visual.add_child(_box("SanctuaryWall", Vector3(1.32, 0.92, 1.10), Vector3(0.0, 0.74, -0.12), cream_wall))
	# 朱紅四柱
	for px: float in [-0.66, 0.66]:
		for pz: float in [-0.64, 0.52]:
			visual.add_child(_cylinder("Pillar_%d_%d" % [int(px * 10), int(pz * 10)], 0.08, 0.09, 1.02, 8, Vector3(px, 0.78, pz), vermilion))
	# 大坡屋頂 + 金色棟飾
	visual.add_child(_prism_roof("ShrineRoof", Vector3(1.72, 0.82, 1.98), Vector3(0.0, 1.62, -0.06), roof_mat, Vector3(0.0, 90.0, 0.0)))
	visual.add_child(_box("RidgeGold", Vector3(1.92, 0.10, 0.12), Vector3(0.0, 2.04, -0.06), gold_mat))
	# 神殿暖光門窗 + 賽錢箱
	var door_glow: MeshInstance3D = _box("ShrineDoor", Vector3(0.56, 0.64, 0.08), Vector3(0.0, 0.64, 0.44), glow_mat)
	door_glow.set_meta("night_glow", true)
	visual.add_child(door_glow)
	visual.add_child(_box("OfferingBox", Vector3(0.46, 0.24, 0.24), Vector3(0.0, 0.40, 0.68), vermilion))
	return root


## 8. 朱紅鳥居 (1x1)：插下自動鋪設前後白砂石板參道
func _make_torii() -> Node3D:
	var root := Node3D.new()
	root.name = "Torii"
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", "torii")
	root.set("is_shrine_piece", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	visual.add_child(_contact_shadow_mesh(0.92, 0.44))
	var vermilion := _flat_mat(Color(0.88, 0.24, 0.18), 0.80)
	var dark_cap := _flat_mat(Color(0.18, 0.18, 0.22), 0.78)
	var stone_mat := _pixel_mat("wall_stone.png", Vector3.ONE, Color(0.84, 0.84, 0.82))

	visual.add_child(_cylinder("BaseL", 0.11, 0.13, 0.18, 8, Vector3(-0.34, 0.09, 0.0), dark_cap))
	visual.add_child(_cylinder("BaseR", 0.11, 0.13, 0.18, 8, Vector3(0.34, 0.09, 0.0), dark_cap))
	visual.add_child(_cylinder("PillarL", 0.075, 0.09, 1.32, 8, Vector3(-0.34, 0.82, 0.0), vermilion))
	visual.add_child(_cylinder("PillarR", 0.075, 0.09, 1.32, 8, Vector3(0.34, 0.82, 0.0), vermilion))
	visual.add_child(_box("NukiBeam", Vector3(0.98, 0.10, 0.09), Vector3(0.0, 1.24, 0.0), vermilion))
	visual.add_child(_box("KasagiMain", Vector3(1.16, 0.11, 0.14), Vector3(0.0, 1.50, 0.0), vermilion))
	visual.add_child(_box("KasagiCap", Vector3(1.20, 0.06, 0.16), Vector3(0.0, 1.58, 0.0), dark_cap))
	visual.add_child(_box("Plaque", Vector3(0.14, 0.20, 0.06), Vector3(0.0, 1.36, 0.0), dark_cap))
	var skirt := _box("FoundationSkirt", Vector3(0.94, 0.85, 0.42), Vector3(0.0, -0.42, 0.0), stone_mat)
	skirt.visible = false
	visual.add_child(skirt)
	return root


# ------------------------------------------------------------------------------
# 12x12 Floating Island Terrain (Pixel Grass Top + Layered Cliff Base + Grid)
# ------------------------------------------------------------------------------

func _make_island_terrain() -> Node3D:
	var root := Node3D.new()
	root.name = "Island12x12"

	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = load("res://shaders/cozy_grass.gdshader") as Shader
	grass_mat.set_shader_parameter("grid_cells", 12.0)
	grass_mat.set_shader_parameter("pixels_per_cell", 24.0)
	var dirt_mat := _pixel_mat("floor_ground_dirt.png", Vector3(6.0, 1.2, 1.0), Color(0.86, 0.78, 0.68), 0.94)
	var rock_mat := _pixel_mat("wall_rock.png", Vector3(4.0, 2.0, 1.0), Color(0.76, 0.78, 0.80), 0.92)
	var rim_mat := _pixel_mat("wall_timber.png", Vector3(6.0, 1.0, 1.0), Color(0.74, 0.64, 0.52), 0.90)

	# 12x12 頂層草地平台（頂面嚴格在 Y = 0.0）
	root.add_child(_box("GrassTop", Vector3(12.0, 0.42, 12.0), Vector3(0.0, -0.21, 0.0), grass_mat))
	# 四週微縮模型盒木質包邊（強化桌上袖珍盒感）
	root.add_child(_box("RimN", Vector3(12.24, 0.24, 0.16), Vector3(0.0, -0.10, -6.08), rim_mat))
	root.add_child(_box("RimS", Vector3(12.24, 0.24, 0.16), Vector3(0.0, -0.10, 6.08), rim_mat))
	root.add_child(_box("RimE", Vector3(0.16, 0.24, 12.08), Vector3(6.08, -0.10, 0.0), rim_mat))
	root.add_child(_box("RimW", Vector3(0.16, 0.24, 12.08), Vector3(-6.08, -0.10, 0.0), rim_mat))

	# 層次浮空土石底座
	root.add_child(_box("DirtLayer", Vector3(11.3, 0.95, 11.3), Vector3(0.0, -0.88, 0.0), dirt_mat))
	var cliff := _cylinder("RockUnderside", 6.8, 1.9, 3.8, 8, Vector3(0.0, -3.25, 0.0), rock_mat)
	cliff.rotation_degrees.y = 22.5
	root.add_child(cliff)
	var tip := _cylinder("RockTip", 2.0, 0.35, 1.8, 6, Vector3(0.0, -5.8, 0.0), rock_mat)
	root.add_child(tip)

	# 12x12 柔和格線覆蓋層（編輯態淡入）
	var grid_overlay := MeshInstance3D.new()
	grid_overlay.name = "GridOverlay"
	var plane := PlaneMesh.new()
	plane.size = Vector2(12.0, 12.0)
	grid_overlay.mesh = plane
	grid_overlay.position = Vector3(0.0, 0.015, 0.0)
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/grid_overlay.gdshader") as Shader
	gmat.set_shader_parameter("grid_cells", 12.0)
	gmat.set_shader_parameter("line_width", 0.032)
	gmat.set_shader_parameter("line_color", Color(1.0, 0.97, 0.88, 0.38))
	gmat.set_shader_parameter("opacity", 0.0)
	grid_overlay.material_override = gmat
	grid_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(grid_overlay)
	return root


# ------------------------------------------------------------------------------
# UI Scenes (BuildingCard + Landscape HUD with Confirm / Undo / Zen / Modal)
# ------------------------------------------------------------------------------

func _panel_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_building_card() -> Control:
	var card := PanelContainer.new()
	card.name = "BuildingCard"
	card.set_script(CARD_SCRIPT)
	card.custom_minimum_size = Vector2(98, 66)
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.12, 0.14, 0.18, 0.72), Color(0.95, 0.90, 0.80, 0.42), 12))

	var stack := Control.new()
	stack.name = "Stack"
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(stack)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	stack.add_child(vbox)

	var swatch := ColorRect.new()
	swatch.name = "Swatch"
	swatch.unique_name_in_owner = true
	swatch.custom_minimum_size = Vector2(0, 8)
	swatch.color = Color(0.84, 0.42, 0.28)
	vbox.add_child(swatch)

	var title := Label.new()
	title.name = "TitleLabel"
	title.unique_name_in_owner = true
	title.text = "暖木小舍"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	vbox.add_child(title)

	var size_lbl := Label.new()
	size_lbl.name = "SizeLabel"
	size_lbl.unique_name_in_owner = true
	size_lbl.text = "2×2"
	size_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_lbl.add_theme_font_size_override("font_size", 11)
	size_lbl.modulate = Color(0.84, 0.86, 0.90, 0.85)
	vbox.add_child(size_lbl)

	var hit := Button.new()
	hit.name = "HitButton"
	hit.unique_name_in_owner = true
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.flat = true
	stack.add_child(hit)
	return card


func _make_btn(btn_name: String, label: String, min_w: float = 48.0, min_h: float = 36.0) -> Button:
	var btn := Button.new()
	btn.set_script(COZY_BTN_SCRIPT)
	btn.name = btn_name
	btn.unique_name_in_owner = true
	btn.text = label
	btn.custom_minimum_size = Vector2(min_w, min_h)
	btn.add_theme_font_size_override("font_size", 14)
	return btn


func _make_hud() -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.set_script(HUD_SCRIPT)

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	# --- HD-2D 歧路旅人柔和電影暗角（最底層，完全不擋滑鼠/觸控） ---
	var vig := ColorRect.new()
	vig.name = "VignetteOverlay"
	vig.unique_name_in_owner = true
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/hd2d_vignette.gdshader") as Shader
	vmat.set_shader_parameter("strength", 0.36)
	vmat.set_shader_parameter("softness", 0.55)
	vmat.set_shader_parameter("tint", Color(0.07, 0.05, 0.09, 1.0))
	vig.material = vmat
	root.add_child(vig)

	# --- 左上極簡膠囊：[↻ 自轉] + [☀ 晴晝] + [🎲 換島] + [＋擴島 12] ---
	var top_left := PanelContainer.new()
	top_left.name = "TopLeftBar"
	top_left.unique_name_in_owner = true
	top_left.offset_left = 16
	top_left.offset_top = 14
	top_left.offset_right = 376
	top_left.offset_bottom = 60
	top_left.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.16, 0.62), Color(0.95, 0.90, 0.80, 0.28), 16))
	root.add_child(top_left)

	var tl_hbox := HBoxContainer.new()
	tl_hbox.name = "TLHBox"
	tl_hbox.add_theme_constant_override("separation", 6)
	top_left.add_child(tl_hbox)
	tl_hbox.add_child(_make_btn("RotateBtn", "↻ 開", 60, 32))
	tl_hbox.add_child(_make_btn("TimeCycleBtn", "☀ 晴晝", 80, 32))
	var regen_btn := _make_btn("RegenTerrainBtn", "🎲 換島", 70, 32)
	regen_btn.tooltip_text = "隨機生成新的水塘、高台與植披地形"
	tl_hbox.add_child(regen_btn)
	var expand_btn := _make_btn("ExpandIslandBtn", "＋擴島 12", 94, 32)
	expand_btn.tooltip_text = "向外擴張浮空島（24×24 → 28×28 → 32×32）"
	tl_hbox.add_child(expand_btn)

	# --- 左側隱藏式地形雕刻抽屜（點底部 [⛰ 地形] 才彈出） ---
	var sculpt_drawer := PanelContainer.new()
	sculpt_drawer.name = "SculptDrawer"
	sculpt_drawer.unique_name_in_owner = true
	sculpt_drawer.anchor_left = 0.5
	sculpt_drawer.anchor_right = 0.5
	sculpt_drawer.anchor_top = 1.0
	sculpt_drawer.anchor_bottom = 1.0
	sculpt_drawer.offset_left = -148
	sculpt_drawer.offset_top = -126
	sculpt_drawer.offset_right = 148
	sculpt_drawer.offset_bottom = -74
	sculpt_drawer.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.16, 0.80), Color(0.95, 0.90, 0.80, 0.42), 16))
	sculpt_drawer.visible = false
	root.add_child(sculpt_drawer)

	var s_hbox := HBoxContainer.new()
	s_hbox.name = "SculptHBox"
	s_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	s_hbox.add_theme_constant_override("separation", 8)
	sculpt_drawer.add_child(s_hbox)
	var s_raise := _make_btn("SculptRaiseBtn", "⛰ 抬高", 84, 34)
	s_raise.tooltip_text = "點島面抬高地形（造山丘與懸崖）"
	s_hbox.add_child(s_raise)
	var s_lower := _make_btn("SculptLowerBtn", "⛏ 降低", 84, 34)
	s_lower.tooltip_text = "點島面降低地形（降到底會挖出水塘）"
	s_hbox.add_child(s_lower)
	var s_water := _make_btn("SculptWaterBtn", "💧 水塘", 84, 34)
	s_water.tooltip_text = "點島面直接挖水塘或填回草地"
	s_hbox.add_child(s_water)

	# --- 右上極簡膠囊：[↶] [👁] [清空] ---
	var top_right := PanelContainer.new()
	top_right.name = "TopRightBar"
	top_right.unique_name_in_owner = true
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -208
	top_right.offset_top = 14
	top_right.offset_right = -16
	top_right.offset_bottom = 60
	top_right.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.16, 0.62), Color(0.95, 0.90, 0.80, 0.28), 16))
	root.add_child(top_right)

	var tr_hbox := HBoxContainer.new()
	tr_hbox.name = "TRHBox"
	tr_hbox.alignment = BoxContainer.ALIGNMENT_END
	tr_hbox.add_theme_constant_override("separation", 6)
	top_right.add_child(tr_hbox)
	var undo_btn := _make_btn("UndoBtn", "↶", 40, 32)
	undo_btn.tooltip_text = "撤銷上一步"
	tr_hbox.add_child(undo_btn)
	var zen_btn := _make_btn("ZenBtn", "👁", 40, 32)
	zen_btn.tooltip_text = "欣賞模式（隱藏介面）"
	tr_hbox.add_child(zen_btn)
	tr_hbox.add_child(_make_btn("ClearBtn", "清空", 54, 32))

	# --- 圍籬四向漂浮 [＋] 延長圓鈕（執行期自動對齊 3D 相鄰空位） ---
	var plus_style := _panel_style(Color(0.24, 0.72, 0.52, 0.92), Color(0.95, 1.0, 0.96, 0.90), 18)
	plus_style.content_margin_left = 0
	plus_style.content_margin_right = 0
	plus_style.content_margin_top = 0
	plus_style.content_margin_bottom = 0
	for dir_key: String in ["N", "E", "S", "W"]:
		var pbtn := _make_btn("FencePlus" + dir_key, "＋", 34, 34)
		pbtn.add_theme_stylebox_override("normal", plus_style)
		pbtn.add_theme_font_size_override("font_size", 18)
		pbtn.tooltip_text = "往此方向延長圍籬"
		pbtn.visible = false
		root.add_child(pbtn)

	# --- 物件身邊的浮動小泡泡（自動對齊選中物件 3D 位置，含樹木高度列） ---
	var bubble := PanelContainer.new()
	bubble.name = "ItemBubble"
	bubble.unique_name_in_owner = true
	bubble.offset_left = 480
	bubble.offset_top = 260
	bubble.offset_right = 680
	bubble.offset_bottom = 312
	bubble.add_theme_stylebox_override("panel", _panel_style(Color(0.11, 0.14, 0.20, 0.86), Color(0.76, 0.96, 0.84, 0.65), 14))
	bubble.visible = false
	root.add_child(bubble)

	var b_vbox := VBoxContainer.new()
	b_vbox.name = "BubbleVBox"
	b_vbox.add_theme_constant_override("separation", 6)
	bubble.add_child(b_vbox)

	# 樹木專屬高度調節列（選中松木才顯示）
	var h_row := HBoxContainer.new()
	h_row.name = "HeightRow"
	h_row.unique_name_in_owner = true
	h_row.alignment = BoxContainer.ALIGNMENT_CENTER
	h_row.add_theme_constant_override("separation", 6)
	h_row.visible = false
	b_vbox.add_child(h_row)

	h_row.add_child(_make_btn("HeightMinusBtn", "−", 32, 28))
	var h_lbl := Label.new()
	h_lbl.name = "HeightValLabel"
	h_lbl.unique_name_in_owner = true
	h_lbl.text = "1.0×"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.custom_minimum_size = Vector2(46, 0)
	h_lbl.add_theme_font_size_override("font_size", 13)
	h_row.add_child(h_lbl)
	h_row.add_child(_make_btn("HeightPlusBtn", "＋", 32, 28))

	# 核心操作列：[✓] [↻] [🗑] [✕]
	var act_row := HBoxContainer.new()
	act_row.name = "ActionRow"
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 6)
	b_vbox.add_child(act_row)

	var c_btn := _make_btn("ConfirmBtn", "✓", 44, 34)
	c_btn.tooltip_text = "確認落成"
	act_row.add_child(c_btn)
	var r_btn := _make_btn("RotateItemBtn", "↻", 40, 34)
	r_btn.tooltip_text = "旋轉 90°"
	act_row.add_child(r_btn)
	var d_btn := _make_btn("DeleteItemBtn", "🗑", 40, 34)
	d_btn.tooltip_text = "拆除（可撤銷）"
	act_row.add_child(d_btn)
	var x_btn := _make_btn("CancelItemBtn", "✕", 36, 34)
	x_btn.tooltip_text = "取消"
	act_row.add_child(x_btn)

	# --- 建築清單抽屜（平常收起，點底部 [🏠 建造] 才帶著 Q 彈動畫展開） ---
	var build_drawer := PanelContainer.new()
	build_drawer.name = "BuildDrawer"
	build_drawer.unique_name_in_owner = true
	build_drawer.anchor_left = 0.5
	build_drawer.anchor_right = 0.5
	build_drawer.anchor_top = 1.0
	build_drawer.anchor_bottom = 1.0
	build_drawer.offset_left = -465
	build_drawer.offset_top = -156
	build_drawer.offset_right = 465
	build_drawer.offset_bottom = -74
	build_drawer.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.16, 0.82), Color(0.95, 0.90, 0.80, 0.42), 18))
	build_drawer.visible = false
	root.add_child(build_drawer)

	var scroll := ScrollContainer.new()
	scroll.name = "CardsScroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_drawer.add_child(scroll)

	var cards_row := HBoxContainer.new()
	cards_row.name = "CardsRow"
	cards_row.unique_name_in_owner = true
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 6)
	scroll.add_child(cards_row)

	# --- 底部極簡主按鈕列：平常只留 [🏠 建造] 與 [⛰ 地形] 兩顆 Q 彈縮放按鈕！ ---
	var bottom_bar := PanelContainer.new()
	bottom_bar.name = "BottomActionBar"
	bottom_bar.unique_name_in_owner = true
	bottom_bar.anchor_left = 0.5
	bottom_bar.anchor_right = 0.5
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_left = -126
	bottom_bar.offset_top = -64
	bottom_bar.offset_right = 126
	bottom_bar.offset_bottom = -14
	bottom_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.16, 0.72), Color(0.95, 0.90, 0.80, 0.36), 22))
	root.add_child(bottom_bar)

	var b_hbox := HBoxContainer.new()
	b_hbox.name = "BottomActionHBox"
	b_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_hbox.add_theme_constant_override("separation", 10)
	bottom_bar.add_child(b_hbox)
	b_hbox.add_child(_make_btn("BuildToggleBtn", "🏠 建造", 106, 36))
	b_hbox.add_child(_make_btn("SculptToggleBtn", "⛰ 地形", 106, 36))

	# --- 欣賞模式右下角退出按鈕 ---
	var zen_exit := _make_btn("ZenExitBtn", "👁", 44, 40)
	zen_exit.anchor_left = 1.0
	zen_exit.anchor_right = 1.0
	zen_exit.anchor_top = 1.0
	zen_exit.anchor_bottom = 1.0
	zen_exit.offset_left = -60
	zen_exit.offset_top = -56
	zen_exit.offset_right = -16
	zen_exit.offset_bottom = -16
	zen_exit.tooltip_text = "顯示介面"
	zen_exit.visible = false
	root.add_child(zen_exit)

	# --- 清空整島二次確認 Modal ---
	var clear_modal := ColorRect.new()
	clear_modal.name = "ClearModal"
	clear_modal.unique_name_in_owner = true
	clear_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clear_modal.color = Color(0.05, 0.06, 0.09, 0.58)
	clear_modal.visible = false
	root.add_child(clear_modal)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clear_modal.add_child(center)

	var dialog := PanelContainer.new()
	dialog.name = "Dialog"
	dialog.custom_minimum_size = Vector2(360, 144)
	dialog.add_theme_stylebox_override("panel", _panel_style(Color(0.14, 0.16, 0.22, 0.95), Color(0.95, 0.72, 0.56, 0.75), 14))
	center.add_child(dialog)

	var d_vbox := VBoxContainer.new()
	d_vbox.name = "DVBox"
	d_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	d_vbox.add_theme_constant_override("separation", 16)
	dialog.add_child(d_vbox)

	var d_lbl := Label.new()
	d_lbl.name = "ClearModalText"
	d_lbl.unique_name_in_owner = true
	d_lbl.text = "要收起島上全部擺設嗎？（清空後仍可撤銷）"
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 15)
	d_vbox.add_child(d_lbl)

	var d_btns := HBoxContainer.new()
	d_btns.name = "DBtns"
	d_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	d_btns.add_theme_constant_override("separation", 14)
	d_vbox.add_child(d_btns)

	d_btns.add_child(_make_btn("ClearNoBtn", "先不要", 104, 36))
	d_btns.add_child(_make_btn("ClearYesBtn", "確認清空", 104, 36))
	return hud


# ------------------------------------------------------------------------------
# Main Scene (Environment + Dual Lights + Diorama Camera + IslandPivot + HUD)
# ------------------------------------------------------------------------------

func _make_main() -> Node3D:
	var root := Node3D.new()
	root.name = "Main"
	root.set_script(MAIN_SCRIPT)

	# WorldEnvironment (Sky + AgX/ACES Warm Tonemap + Soft Glow)
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.68, 0.92)
	sky_mat.sky_horizon_color = Color(0.84, 0.92, 0.96)
	sky_mat.ground_horizon_color = Color(0.76, 0.84, 0.88)
	sky_mat.ground_bottom_color = Color(0.46, 0.58, 0.68)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.90, 0.94)
	env.fog_density = 0.0045
	env.fog_aerial_perspective = 0.35
	world_env.environment = env
	root.add_child(world_env)

	# SunLight (唯一的投影平行光)
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	root.add_child(sun)

	# FillLight (無陰影冷藍紫補光，防止背光面死黑)
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-28.0, -142.0, 0.0)
	fill.light_color = Color(0.68, 0.82, 1.0)
	fill.light_energy = 0.38
	fill.shadow_enabled = false
	root.add_child(fill)

	# Diorama CameraRig (FOV 18 deg + Tilt-Shift CameraAttributesPractical)
	var cam_rig := Node3D.new()
	cam_rig.name = "CameraRig"
	cam_rig.set_script(CAMERA_SCRIPT)
	cam_rig.set("distance", 64.0)
	cam_rig.set("dof_focus_band", 8.0)
	cam_rig.position = Vector3(0.0, 0.4, 0.0)
	root.add_child(cam_rig)

	var tilt := Node3D.new()
	tilt.name = "TiltPivot"
	tilt.rotation_degrees = Vector3(-32.0, 0.0, 0.0)
	cam_rig.add_child(tilt)

	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 18.0
	cam.near = 1.0
	cam.far = 140.0
	cam.position = Vector3(0.0, 0.0, 64.0)
	cam.current = true
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 72.0
	attrs.dof_blur_far_transition = 5.5
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 56.0
	attrs.dof_blur_near_transition = 5.0
	attrs.dof_blur_amount = 0.20
	cam.attributes = attrs
	tilt.add_child(cam)

	# 附圖同款：高精細 3D 像素細描邊＋柔色階全螢幕後製 Quad
	var post_quad := MeshInstance3D.new()
	post_quad.name = "PixelPostQuad"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, 2.0)
	qm.flip_faces = true
	post_quad.mesh = qm
	post_quad.extra_cull_margin = 16384.0
	post_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/pixel_diorama_post.gdshader") as Shader
	pmat.set_shader_parameter("pixel_size", 2.0)
	pmat.set_shader_parameter("outline_strength", 0.56)
	pmat.set_shader_parameter("depth_threshold", 0.0042)
	pmat.set_shader_parameter("luma_threshold", 0.16)
	pmat.set_shader_parameter("outline_color", Color(0.11, 0.14, 0.13, 1.0))
	pmat.set_shader_parameter("color_steps", 28.0)
	post_quad.material_override = pmat
	cam.add_child(post_quad)

	# IslandPivot (自轉與手動轉島的唯一旋轉軸)
	var pivot := Node3D.new()
	pivot.name = "IslandPivot"
	pivot.unique_name_in_owner = true
	pivot.set_script(ISLAND_SCRIPT)
	pivot.rotation_degrees = Vector3(0.0, 32.0, 0.0)
	root.add_child(pivot)

	var terrain_packed: PackedScene = load("res://scenes/island_12x12.tscn") as PackedScene
	var terrain_inst: Node = terrain_packed.instantiate()
	terrain_inst.name = "IslandTerrain"
	pivot.add_child(terrain_inst)

	var terrain_dyn := Node3D.new()
	terrain_dyn.name = "TerrainDynamicRoot"
	pivot.add_child(terrain_dyn)

	var pick_area := StaticBody3D.new()
	pick_area.name = "PickArea"
	var pick_shape := CollisionShape3D.new()
	pick_shape.name = "PickShape"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(12.0, 0.2, 12.0)
	pick_shape.shape = box_shape
	pick_shape.position = Vector3(0.0, -0.1, 0.0)
	pick_area.add_child(pick_shape)
	pivot.add_child(pick_area)

	var b_root := Node3D.new()
	b_root.name = "BuildingsRoot"
	pivot.add_child(b_root)

	# 島上氛圍粒子 1：星夜／黃昏暖黃螢火蟲 (FirefliesVFX)
	var fireflies := GPUParticles3D.new()
	fireflies.name = "FirefliesVFX"
	fireflies.unique_name_in_owner = true
	fireflies.position = Vector3(0.0, 1.6, 0.0)
	fireflies.amount = 38
	fireflies.lifetime = 4.6
	fireflies.preprocess = 2.0
	fireflies.randomness = 0.65
	fireflies.emitting = true
	var ff_proc := ParticleProcessMaterial.new()
	ff_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ff_proc.emission_box_extents = Vector3(11.0, 1.2, 11.0)
	ff_proc.direction = Vector3(0.0, 1.0, 0.0)
	ff_proc.spread = 180.0
	ff_proc.gravity = Vector3(0.0, 0.04, 0.0)
	ff_proc.initial_velocity_min = 0.12
	ff_proc.initial_velocity_max = 0.34
	ff_proc.turbulence_enabled = true
	ff_proc.turbulence_noise_strength = 0.65
	ff_proc.turbulence_noise_scale = 2.4
	ff_proc.scale_min = 0.65
	ff_proc.scale_max = 1.45
	var ff_grad := Gradient.new()
	ff_grad.set_color(0, Color(1.0, 0.90, 0.42, 0.0))
	ff_grad.add_point(0.25, Color(1.0, 0.88, 0.36, 1.0))
	ff_grad.add_point(0.75, Color(0.95, 0.98, 0.50, 0.95))
	ff_grad.set_color(1, Color(1.0, 0.84, 0.30, 0.0))
	var ff_grad_tex := GradientTexture1D.new()
	ff_grad_tex.gradient = ff_grad
	ff_proc.color_ramp = ff_grad_tex
	fireflies.process_material = ff_proc
	var ff_mesh := BoxMesh.new()
	ff_mesh.size = Vector3(0.085, 0.085, 0.085)
	var ff_mat := StandardMaterial3D.new()
	ff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ff_mat.vertex_color_use_as_albedo = true
	ff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ff_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ff_mat.albedo_color = Color(1.8, 1.55, 0.72, 1.0)
	ff_mesh.material = ff_mat
	fireflies.draw_pass_1 = ff_mesh
	fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(fireflies)

	# 島上氛圍粒子 2：晴晝陽光浮塵／微風孢子 (DayMotesVFX)
	var motes := GPUParticles3D.new()
	motes.name = "DayMotesVFX"
	motes.unique_name_in_owner = true
	motes.position = Vector3(0.0, 2.0, 0.0)
	motes.amount = 28
	motes.lifetime = 5.4
	motes.preprocess = 2.0
	motes.randomness = 0.6
	motes.emitting = false
	var dm_proc := ParticleProcessMaterial.new()
	dm_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dm_proc.emission_box_extents = Vector3(11.0, 1.6, 11.0)
	dm_proc.direction = Vector3(1.0, 0.15, 0.3)
	dm_proc.spread = 35.0
	dm_proc.gravity = Vector3(0.0, -0.02, 0.0)
	dm_proc.initial_velocity_min = 0.16
	dm_proc.initial_velocity_max = 0.42
	dm_proc.scale_min = 0.6
	dm_proc.scale_max = 1.2
	var dm_grad := Gradient.new()
	dm_grad.set_color(0, Color(1.0, 0.98, 0.88, 0.0))
	dm_grad.add_point(0.35, Color(1.0, 0.96, 0.84, 0.65))
	dm_grad.set_color(1, Color(1.0, 0.98, 0.88, 0.0))
	var dm_grad_tex := GradientTexture1D.new()
	dm_grad_tex.gradient = dm_grad
	dm_proc.color_ramp = dm_grad_tex
	motes.process_material = dm_proc
	var dm_mesh := BoxMesh.new()
	dm_mesh.size = Vector3(0.06, 0.06, 0.06)
	var dm_mat := StandardMaterial3D.new()
	dm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm_mat.vertex_color_use_as_albedo = true
	dm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm_mat.albedo_color = Color(1.15, 1.12, 0.95, 1.0)
	dm_mesh.material = dm_mat
	motes.draw_pass_1 = dm_mesh
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(motes)

	var g_root := Node3D.new()
	g_root.name = "GhostRoot"
	pivot.add_child(g_root)

	var fp := MeshInstance3D.new()
	fp.name = "FootprintBox"
	var fp_mesh := PlaneMesh.new()
	fp_mesh.size = Vector2(1.0, 1.0)
	fp.mesh = fp_mesh
	fp.position = Vector3(0.0, 0.035, 0.0)
	var fp_mat := ShaderMaterial.new()
	fp_mat.shader = load("res://shaders/footprint_box.gdshader") as Shader
	fp_mat.set_shader_parameter("is_valid", true)
	fp_mat.set_shader_parameter("footprint_size", Vector2(1.0, 1.0))
	fp_mat.set_shader_parameter("valid_color", Color(0.68, 0.98, 0.82, 0.88))
	fp_mat.set_shader_parameter("invalid_color", Color(0.98, 0.36, 0.32, 0.92))
	fp.material_override = fp_mat
	fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp.visible = false
	g_root.add_child(fp)

	# Audio players (Synth streams filled in _ready)
	var sfx_root := Node.new()
	sfx_root.name = "SfxPlayers"
	root.add_child(sfx_root)
	for sfx_name: String in ["SfxPlace", "SfxNudge", "SfxRemove"]:
		var asp := AudioStreamPlayer.new()
		asp.name = sfx_name
		asp.unique_name_in_owner = true
		asp.volume_db = -6.0
		sfx_root.add_child(asp)

	# HUD sub-scene instance
	var hud_packed: PackedScene = load("res://scenes/hud.tscn") as PackedScene
	var hud_inst: Node = hud_packed.instantiate()
	hud_inst.name = "Hud"
	hud_inst.unique_name_in_owner = true
	root.add_child(hud_inst)
	return root


# ------------------------------------------------------------------------------
# Pack + Save + Reload Verification
# ------------------------------------------------------------------------------

func _own_recursive(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty():
			_own_recursive(child, root)


func _count_nodes(node: Node) -> int:
	var n: int = 1
	if node.scene_file_path.is_empty() or node.owner == null:
		for child: Node in node.get_children():
			n += _count_nodes(child)
	return n


func _save_scene(root: Node, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	_own_recursive(root, root)
	var expected_nodes: int = _count_nodes(root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	root.free()
	if err != OK:
		push_error("Failed to save %s: %s" % [path, error_string(err)])
		_failed += 1
		return
	var reloaded: PackedScene = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if reloaded == null:
		push_error("Failed to reload %s" % path)
		_failed += 1
		return
	var check_inst: Node = reloaded.instantiate()
	var actual_nodes: int = _count_nodes(check_inst)
	check_inst.free()
	if actual_nodes < expected_nodes:
		push_error("Node count mismatch in %s: expected >= %d, got %d" % [path, expected_nodes, actual_nodes])
		_failed += 1
		return
	print("saved & verified: %s (%d nodes)" % [path, actual_nodes])
