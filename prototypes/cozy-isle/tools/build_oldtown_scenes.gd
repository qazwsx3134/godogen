extends SceneTree
## Authoring tool for the old-town buildings made in Blender (tools/blender/build_oldtown.py).
## 1. Bakes each 3DGS PLY in tools/blender/out/ into a MultiMesh (.res, one surfel quad per splat).
## 2. Packs the editable building scenes (GLB mesh versions + splat version).
## Run with a real renderer, NOT --headless: the headless RenderingServer drops MultiMesh instance data,
## so the baked .res would hold all-zero transforms. Offscreen on WSL:
##   xvfb-run -a godot --path prototypes/cozy-isle --script res://tools/build_oldtown_scenes.gd
## Scenes are maintained source after this; re-running overwrites them (check the diff first).

const BUILDING_SCRIPT := preload("res://scripts/building_item.gd")
const SPLAT_SHADER := preload("res://shaders/splat_surfel.gdshader")
const MODEL_DIR := "res://assets/models/old-town/"
const SH_C0 := 0.28209479177387814

var _failed := 0


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	for n: String in ["timber_house", "bell_tower"]:
		_bake_splats("res://tools/blender/out/%s_splat.ply" % n, MODEL_DIR + n + "_splat.res")
	_save(_mesh_building("TimberHouse", "timber_house", 0.95, Vector2(1.9, 1.8)), "res://scenes/buildings/timber_house.tscn")
	_save(_mesh_building("BellTower", "bell_tower", 1.05, Vector2(1.8, 1.8)), "res://scenes/buildings/bell_tower.tscn")
	_save(_splat_building("SplatBellTower", "splat_bell_tower", "bell_tower", 1.05), "res://scenes/buildings/splat_bell_tower.tscn")
	print("OLDTOWN BUILD %s" % ("OK" if _failed == 0 else "FAILED (%d)" % _failed))
	quit(_failed)


## Reads an INRIA-layout binary PLY (float properties) and returns {count, props: name->index, data}.
static func read_ply(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var props: Dictionary = {}
	var count := 0
	while true:
		var line := f.get_line().strip_edges()
		if line.begins_with("element vertex"):
			count = int(line.split(" ")[2])
		elif line.begins_with("property float"):
			props[line.split(" ")[2]] = props.size()
		elif line == "end_header":
			break
	var data := f.get_buffer(count * props.size() * 4).to_float32_array()
	return {"count": count, "props": props, "data": data}


func _bake_splats(ply_path: String, out_path: String) -> void:
	var ply := read_ply(ply_path)
	if ply.is_empty() or int(ply["count"]) == 0:
		push_error("cannot read %s" % ply_path)
		_failed += 1
		return
	var p: Dictionary = ply["props"]
	var d: PackedFloat32Array = ply["data"]
	var stride: int = p.size()
	var count: int = ply["count"]
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SPLAT_SHADER
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = count
	# Blender Z-up -> Godot Y-up, same as the glTF exporter: (x, y, z) -> (x, z, -y).
	var axes := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	for i in count:
		var o := i * stride
		var pos := Vector3(d[o + p["x"]], d[o + p["y"]], d[o + p["z"]])
		var q := Quaternion(d[o + p["rot_1"]], d[o + p["rot_2"]], d[o + p["rot_3"]], d[o + p["rot_0"]]).normalized()
		# Quad spans ±2 sigma on each tangent axis; keep the normal axis at 1 so lighting stays sane.
		var b := Basis(q).scaled_local(Vector3(4.0 * exp(d[o + p["scale_0"]]), 4.0 * exp(d[o + p["scale_1"]]), 1.0))
		mm.set_instance_transform(i, Transform3D(axes * b, axes * pos))
		var srgb := Color(0.5 + SH_C0 * d[o + p["f_dc_0"]], 0.5 + SH_C0 * d[o + p["f_dc_1"]], 0.5 + SH_C0 * d[o + p["f_dc_2"]])
		var c := srgb.clamp().srgb_to_linear()
		c.a = 1.0 / (1.0 + exp(-d[o + p["opacity"]]))
		mm.set_instance_color(i, c)
	var err := ResourceSaver.save(mm, out_path)
	if err != OK:
		push_error("save %s: %s" % [out_path, error_string(err)])
		_failed += 1
		return
	print("baked %d splats -> %s (aabb %s)" % [count, out_path, mm.get_aabb()])


func _base(root_name: String, item_id: String, shadow_size: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = root_name
	root.set_script(BUILDING_SCRIPT)
	root.set("item_id", item_id)
	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	var plane := PlaneMesh.new()
	plane.size = shadow_size
	shadow.mesh = plane
	shadow.position.y = 0.008
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.08, 0.12, 0.10, 0.30)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow.material_override = sm
	visual.add_child(shadow)
	return root


func _mesh_building(root_name: String, model: String, s: float, shadow_size: Vector2) -> Node3D:
	var root := _base(root_name, model, shadow_size)
	var inst: Node3D = (load(MODEL_DIR + model + ".glb") as PackedScene).instantiate()
	inst.name = "Model"
	inst.scale = Vector3.ONE * s
	root.get_node("Visual").add_child(inst)
	return root


func _splat_building(root_name: String, item_id: String, model: String, s: float) -> Node3D:
	var root := _base(root_name, item_id, Vector2(1.8, 1.8))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Splats"
	mmi.multimesh = load(MODEL_DIR + model + "_splat.res") as MultiMesh
	mmi.scale = Vector3.ONE * s
	# Baked headless, the MultiMesh AABB is empty; give the instance real bounds so it is not culled.
	mmi.custom_aabb = AABB(Vector3(-1.0, -0.1, -1.0), Vector3(2.0, 7.2, 2.0))
	root.get_node("Visual").add_child(mmi)
	return root


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		# Children of an instanced GLB stay owned by that sub-scene.
		if c.scene_file_path.is_empty():
			_own(c, owner_node)


func _save(root: Node, path: String) -> void:
	_own(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	root.free()
	if err != OK or ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) == null:
		push_error("save %s failed" % path)
		_failed += 1
		return
	print("saved %s" % path)
