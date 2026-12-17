extends SceneTree
## Kenney Retro Fantasy + Urban + Quaternius Medieval Village 組裝工具
## 讀取 res://data/building_recipes.json，將多個 GLB／FBX 零件拼成可編輯 .tscn，
## 自動套用 Nearest 像素濾鏡、統一暖微調色調、接觸暗影、高台石基與夜間暖光窗。
## Run: Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tools/assemble_kit_buildings.gd

const RECIPES_PATH := "res://data/building_recipes.json"
const BUILDING_SCRIPT := preload("res://scripts/building_item.gd")
const WARM_TINT := Color(1.0, 0.97, 0.92, 1.0)

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var text: String = FileAccess.get_file_as_string(RECIPES_PATH)
	if text.is_empty():
		push_error("Cannot read " + RECIPES_PATH)
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("Invalid JSON in " + RECIPES_PATH)
		quit(1)
		return
	var data: Dictionary = parsed
	var buildings: Array = data.get("buildings", [])
	for raw: Variant in buildings:
		if raw is Dictionary:
			_assemble_one(raw as Dictionary)

	if _failed == 0:
		print("ASSEMBLE KIT BUILDINGS PASSED (%d buildings)" % buildings.size())
		quit(0)
	else:
		push_error("ASSEMBLE KIT BUILDINGS FAILED: %d" % _failed)
		quit(1)


func _assemble_one(recipe: Dictionary) -> void:
	var item_id: String = str(recipe.get("id", ""))
	var out_path: String = str(recipe.get("scene", ""))
	var root_name: String = str(recipe.get("root_name", item_id.capitalize()))
	var scale_all: float = float(recipe.get("scale_all", 1.0))

	var root := Node3D.new()
	root.name = root_name
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", item_id)
	if bool(recipe.get("is_pine", false)):
		root.set("is_pine", true)

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	# 1. 接觸暗影
	var shadow_arr: Array = recipe.get("contact_shadow", [1.0, 1.0])
	visual.add_child(_make_contact_shadow(float(shadow_arr[0]), float(shadow_arr[1])))

	# 2. 跨高台自動石砌台基（預設隱藏，放高台邊緣時由 BuildingItem 展開）
	if recipe.has("skirt_size"):
		var sk: Array = recipe["skirt_size"]
		var skirt := _make_skirt(Vector3(float(sk[0]), float(sk[1]), float(sk[2])))
		visual.add_child(skirt)

	# 3. 拼裝 GLB／FBX 模型零件（掛在 KitAssembly 容器下並統一縮放對齊格寬）
	var assembly := Node3D.new()
	assembly.name = "KitAssembly"
	assembly.scale = Vector3(scale_all, scale_all, scale_all)
	visual.add_child(assembly)

	var parts: Array = recipe.get("parts", [])
	var idx: int = 0
	for p_raw: Variant in parts:
		if not (p_raw is Dictionary):
			continue
		var p: Dictionary = p_raw
		var model_path: String = str(p.get("glb", ""))
		var packed: PackedScene = load(model_path) as PackedScene
		if packed == null:
			push_error("Missing model part: " + model_path)
			_failed += 1
			continue
		var inst: Node3D = packed.instantiate() as Node3D
		inst.name = "%s_%02d" % [model_path.get_file().get_basename().replace("-", "_"), idx]
		var pos_a: Array = p.get("pos", [0.0, 0.0, 0.0])
		var rot_a: Array = p.get("rot", [0.0, 0.0, 0.0])
		var scl_a: Array = p.get("scale", [1.0, 1.0, 1.0])
		inst.position = Vector3(float(pos_a[0]), float(pos_a[1]), float(pos_a[2]))
		inst.rotation_degrees = Vector3(float(rot_a[0]), float(rot_a[1]), float(rot_a[2]))
		inst.scale = Vector3(float(scl_a[0]), float(scl_a[1]), float(scl_a[2]))
		_normalize_glb_materials(inst)
		assembly.add_child(inst)
		idx += 1

	# 4. 夜間暖光窗（掛 night_glow metadata，星夜自動亮起）
	var wins: Array = recipe.get("night_windows", [])
	var w_idx: int = 0
	for w_raw: Variant in wins:
		if not (w_raw is Dictionary):
			continue
		var w: Dictionary = w_raw
		var wp: Array = w.get("pos", [0.0, 0.5, 0.5])
		var ws: Array = w.get("size", [0.3, 0.3, 0.06])
		var w_mi := MeshInstance3D.new()
		w_mi.name = "NightWin_%02d" % w_idx
		var bm := BoxMesh.new()
		bm.size = Vector3(float(ws[0]), float(ws[1]), float(ws[2]))
		w_mi.mesh = bm
		w_mi.position = Vector3(float(wp[0]), float(wp[1]), float(wp[2]))
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.95, 0.88, 0.72, 0.92)
		wmat.emission_enabled = false
		wmat.emission = Color(1.0, 0.74, 0.34)
		wmat.emission_energy_multiplier = 2.0
		wmat.roughness = 0.65
		w_mi.material_override = wmat
		w_mi.set_meta("night_glow", true)
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(w_mi)
		w_idx += 1

	_save_scene(root, out_path)


## 強制把 Kenney GLB 內的材質改為 Nearest 像素濾鏡＋溫潤霧面＋柔和暖奶油色調
func _normalize_glb_materials(node: Node) -> void:
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var surf_count: int = mi.mesh.get_surface_count()
		for s: int in range(surf_count):
			var mat: Material = mi.get_active_material(s)
			if mat is StandardMaterial3D:
				var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				dup.roughness = maxf(dup.roughness, 0.88)
				dup.metallic = 0.0
				dup.albedo_color = dup.albedo_color * WARM_TINT
				mi.set_surface_override_material(s, dup)


func _make_contact_shadow(sx: float, sz: float) -> MeshInstance3D:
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


func _make_skirt(size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "FoundationSkirt"
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = Vector3(0.0, -size.y * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/textures/retro/wall_stone.png") as Texture2D
	if tex != null:
		mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.albedo_color = Color(0.92, 0.90, 0.86)
	mat.roughness = 0.92
	mi.material_override = mat
	mi.visible = false
	return mi


func _own_recursive(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty():
			_own_recursive(child, root)


func _save_scene(root: Node, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	_own_recursive(root, root)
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
		push_error("Failed to reload " + path)
		_failed += 1
		return
	var check: Node = reloaded.instantiate()
	check.free()
	print("assembled & verified: ", path)
