extends SceneTree
## Bakes Quaternius' Medieval Village Pack (CC0, model-assets library outside the repo) into light meshes for Wall
## Maria's district: metres, y up, centred on the footprint, the palette in vertex colours, two surfaces (body, roof)
## so a roof can be recoloured per house, and LODs that swap early for phones. Each mesh gets a prop scene whose root is the mesh.
## Applied 2026-12-18; re-run only to add a model.
##   godot --headless --path . --script res://tools/bake_village.gd

const PACK := "res://../../../model-assets/Medieval Village Pack/"
const MESHES := "res://assets/models/medieval-village/"
const PROPS := "res://scenes/props/village/"
const SB = preload("res://addons/proto_kit/scene_builder.gd")
## file: [folder, height in metres]. Two to three storeys, as tall as a mid-sized titan.
const MODELS := {
	"House_1": ["Buildings", 13.0], "House_2": ["Buildings", 12.5], "House_3": ["Buildings", 10.0],
	"Blacksmith": ["Buildings", 11.0], "Inn": ["Buildings", 14.0], "Bell_Tower": ["Buildings", 24.0],
	"Well": ["Props", 3.6], "MarketStand_1": ["Props", 3.2], "MarketStand_2": ["Props", 3.2], "Cart": ["Props", 2.4],
	"Crate": ["Props", 1.1], "Barrel": ["Props", 1.2], "Hay": ["Props", 1.2],
}


func _initialize() -> void:
	var body := StandardMaterial3D.new()
	body.vertex_color_use_as_albedo = true
	body.vertex_color_is_srgb = true
	body.roughness = 0.95
	body.metallic_specular = 0.2
	ResourceSaver.save(body, MESHES + "town_body.tres")
	body = load(MESHES + "town_body.tres")
	for tint: Array in [["rust", "7a4738"], ["brick", "6b3a30"], ["ochre", "86603f"], ["umber", "5d4436"]]:
		var roof := body.duplicate() as StandardMaterial3D
		roof.vertex_color_use_as_albedo = false
		roof.albedo_color = Color(tint[1])
		ResourceSaver.save(roof, MESHES + "roof_%s.tres" % tint[0])
	DirAccess.make_dir_recursive_absolute(PROPS)
	for key: String in MODELS:
		_bake(key, MODELS[key][0], MODELS[key][1], body, load(MESHES + "roof_rust.tres"))
	quit()


func _bake(key: String, folder: String, height: float, body: Material, roof: Material) -> void:
	var state := FBXState.new()
	var doc := FBXDocument.new()
	if doc.append_from_file(ProjectSettings.globalize_path(PACK + folder + "/FBX/" + key + ".fbx"), state) != OK:
		push_error("cannot read " + key)
		return
	var source: Node3D = doc.generate_scene(state)
	var tools := [SurfaceTool.new(), SurfaceTool.new()]
	var used := [false, false]
	for st: SurfaceTool in tools:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := AABB()
	var parts := []
	for mi: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = mi
		while node is Node3D:
			at = (node as Node3D).transform * at
			node = node.get_parent()
		parts.append([mi.mesh, at])
		var b := at * mi.get_aabb()
		box = b if parts.size() == 1 else box.merge(b)
	var size := height / box.size.y
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * size), -Vector3(box.get_center().x, box.position.y, box.get_center().z) * size)
	for part: Array in parts:
		var mesh: ArrayMesh = part[0]
		var xform: Transform3D = fit * part[1]
		var turn := xform.basis.orthonormalized()
		for s: Variant in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s) as StandardMaterial3D
			var to := 1 if mat.resource_name.begins_with("RoofTiles") else 0
			used[to] = true
			var a := mesh.surface_get_arrays(s)
			var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(a[0].size()))
			var tone := mat.albedo_color.lightened(0.28) if mat.resource_name in ["Plaster", "Beige"] else mat.albedo_color
			for i: Variant in order:
				tools[to].set_color(tone)
				tools[to].set_normal((turn * a[Mesh.ARRAY_NORMAL][i]).normalized())
				tools[to].add_vertex(xform * a[Mesh.ARRAY_VERTEX][i])
	source.free()
	var out := ImporterMesh.new()
	for to: int in 2:
		if used[to]:
			tools[to].index()
			out.add_surface(Mesh.PRIMITIVE_TRIANGLES, tools[to].commit_to_arrays(), [], {}, body if to == 0 else roof)
	out.generate_lods(60.0, 25.0, [])
	var baked := ArrayMesh.new()
	for s: Variant in out.get_surface_count():
		# The importer rates the error of these loose planks and tiles in metres, so it would never swap them. Nobody
		# misses a plank 45 m away: swap there, and again at 110 m.
		var lods := {}
		var full: int = out.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size()
		for i: Variant in out.get_surface_lod_count(s):
			var indices := out.get_surface_lod_indices(s, i)
			if lods.is_empty() and indices.size() < full * 0.5:
				lods[0.07] = indices
			elif lods.size() == 1 and indices.size() >= 100 * 3:
				lods[0.17] = indices
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.get_surface_arrays(s), [], lods)
		baked.surface_set_material(s, out.get_surface_material(s))
	var path := MESHES + key.to_lower() + ".res"
	ResourceSaver.save(baked, path, ResourceSaver.FLAG_COMPRESS)
	var prop := MeshInstance3D.new()
	prop.name = key.replace("_", "")
	prop.mesh = load(path)
	SB.save_scene(prop, PROPS + key.to_lower() + ".tscn", {"overwrite": true})
	var tris := 0
	for s: Variant in baked.get_surface_count():
		tris += baked.surface_get_array_index_len(s) / 3
	print("%-13s %s m, %d tris, %d KB" % [key, baked.get_aabb().size.snappedf(0.1), tris, FileAccess.get_file_as_bytes(path).size() / 1024])
