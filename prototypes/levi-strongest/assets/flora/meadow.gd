extends MultiMeshInstance3D
## A single indexed surface shared by all species. Coordinates are local to this node.
const SHADER := preload("meadow.gdshader")
const SPECIES := ["fff5db", "ffbd42", "ff8198", "8cbf59"]
@export var plant_size := 0.27
@export var scatter := 0.32
@export_range(1, 512) var plants_per_cell := 7
var cells: Dictionary = {}
var indirect := false
var capacity := 0
var material := ShaderMaterial.new()
var geometry: ArrayMesh
var _slots: Array[Vector2i] = []
var _batch: RID


func _ready() -> void:
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	material.shader = SHADER
	_build_textures()


func _mesh() -> ArrayMesh:
	var template := PackedVector3Array([
		Vector3(-0.45,0,0),Vector3(0.45,0,0),Vector3(0.45,1,0),Vector3(-0.45,1,0),
		Vector3(0,0,-0.45),Vector3(0,0,0.45),Vector3(0,1,0.45),Vector3(0,1,-0.45),
		Vector3(-0.40,1,-0.40),Vector3(0.40,1,-0.40),Vector3(0.40,1,0.40),Vector3(-0.40,1,0.40)])
	# Bake the common pattern once. UV2 stores each plant's root so growth
	# and wind move the leaves without shifting the root within its cell.
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var offsets := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: Variant in plants_per_cell:
		var angle := float(i) * 2.39996323
		var offset := Vector2.from_angle(angle) * sqrt(float(i) / plants_per_cell)
		var turn := Basis(Vector3.UP, angle)
		for v: Variant in template:
			vertices.append(turn * v)
			offsets.append(offset)
		for face: int in 3:
			var u := 0.5 if face == 2 else 0.0
			uv.append_array([Vector2(u,1),Vector2(u+0.5,1),Vector2(u+0.5,0),Vector2(u,0)])
			for k: Variant in [0,1,2,0,2,3]:
				indices.append(12 * i + 4 * face + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = offsets
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_textures() -> void:
	# Left half of each layer is the stem, right half is the flower head.
	var layers: Array[Image] = []
	var table := Image.create(2, SPECIES.size(), false, Image.FORMAT_RGBAF)
	for kind: int in SPECIES.size():
		var img := Image.create(64,32,false,Image.FORMAT_RGBA8)
		var grass := kind == 3
		for y: int in 32:
			for x: int in 32:
				var p := (Vector2(x,y) - Vector2(15.5,15.5)) / 16.0
				var h := 0.5 - 0.5 * p.y
				var blade := absf(absf(p.x) - h * 0.78) < (1.0-h)*0.28
				var leaf := Vector2((absf(p.x)-0.35)*1.75, (p.y+absf(p.x)-0.55)*3.0)
				if absf(p.x) < 0.09 or (blade if grass else leaf.length() < 0.60):
					img.set_pixel(x,y,Color("87be4a") if x < 16 else Color("659947"))
				if not grass and p.length() < 0.72 + 0.22*cos(p.angle()*(5.0+kind)):
					img.set_pixel(x+32,y,Color("ef9131") if p.length() < 0.28 else Color(SPECIES[kind]))
		img.generate_mipmaps()
		layers.append(img)
		table.set_pixel(0,kind,Color([1.0,0.85,1.12,0.77][kind],1.45 if grass else 0.8,0.48,1.0))
		table.set_pixel(1,kind,Color(0.92,1.0,0.84) if grass else Color.WHITE)
	var species := Texture2DArray.new()
	species.create_from_images(layers)
	material.set_shader_parameter("species",species)
	material.set_shader_parameter("type_table",ImageTexture.create_from_image(table))


func reserve(cell_count: int, bounds: AABB) -> void:
	_release_batch()
	cells.clear()
	_slots.clear()
	capacity = cell_count
	if geometry == null or geometry.surface_get_array_len(0) != 12 * plants_per_cell:
		geometry = _mesh()
		geometry.surface_set_material(0, material)
	material.set_shader_parameter("plant_size", plant_size)
	material.set_shader_parameter("scatter", scatter)
	indirect = RenderingServer.get_rendering_device() != null
	multimesh = MultiMesh.new()
	_batch = multimesh.get_rid()
	RenderingServer.multimesh_allocate_data(_batch,capacity,RenderingServer.MULTIMESH_TRANSFORM_3D,false,true,indirect)
	RenderingServer.multimesh_set_mesh(_batch,geometry.get_rid())
	RenderingServer.multimesh_set_custom_aabb(_batch,bounds)
	RenderingServer.multimesh_set_visible_instances(_batch,0)


func set_cell(key: Vector2i, center: Vector3, kind: int, growth := 1.0) -> void:
	assert(kind >= 0 and kind < SPECIES.size())
	var entry: Dictionary = cells.get(key,{})
	if not entry.is_empty() and entry.center == center and entry.kind == kind and entry.growth == growth:
		return
	var added := entry.is_empty()
	var moved: bool = added or entry.center != center
	if added:
		assert(_slots.size() < capacity)
		entry.slot = _slots.size()
		_slots.append(key)
	entry.center = center
	entry.kind = kind
	entry.growth = growth
	cells[key] = entry
	_upload(key, moved)
	if added:
		RenderingServer.multimesh_set_visible_instances(_batch, _slots.size())


func erase_cell(key: Vector2i) -> void:
	if not cells.has(key):
		return
	var slot: int = cells[key].slot
	cells.erase(key)
	var last: Vector2i = _slots.pop_back()
	if last != key:
		_slots[slot] = last
		cells[last].slot = slot
		_upload(last, true)
	RenderingServer.multimesh_set_visible_instances(_batch, _slots.size())


func _upload(key: Vector2i, moved: bool) -> void:
	var entry: Dictionary = cells[key]
	# A stable seed survives swap-removal. Keep it exact in half-float custom data.
	var seed := hash(key) & 2047
	if moved:
		var turn := Basis(Vector3.UP, TAU * float(seed) / 2048.0)
		RenderingServer.multimesh_instance_set_transform(_batch, entry.slot, Transform3D(turn, entry.center))
	RenderingServer.multimesh_instance_set_custom_data(_batch, entry.slot, Color(entry.kind, entry.growth, seed, 0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_batch()


func _release_batch() -> void:
	if not _batch.is_valid():
		return
	# Godot 4.7.0 mesh_storage.cpp resets the command RID without freeing it
	# on destruction. Only apply this workaround to the tested engine build.
	var command := RID()
	if indirect and Engine.get_version_info().hash.begins_with("5b4e0cb0f"):
		command = RenderingServer.multimesh_get_command_buffer_rd_rid(_batch)
	multimesh = null
	_batch = RID()
	if command.is_valid():
		RenderingServer.call_on_render_thread(_free_command.bind(command))


static func _free_command(command: RID) -> void:
	RenderingServer.get_rendering_device().free_rid(command)
