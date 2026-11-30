extends StaticBody3D

signal chipped(point: Vector3, normal: Vector3, count: int)
signal detached(mesh: ArrayMesh, base: Vector3, count: int, normal: Vector3)

const NORMALS: Array[Vector3i] = [
	Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD,
]
const VoronoiCells = preload("res://voronoi_cells.gd")
const ROCK_COLOR := Color("978770")
## Cut rock is meshed in CHUNK³-cell pieces so a hit only rebuilds the pieces it touched.
const CHUNK := 6

@export_range(0, 2) var district := 0


@export var cell_size := 0.68
@export var cell_origin := Vector3.ZERO
@export var solid_cells := PackedVector3Array()
@export var simulate_overhangs := true
@export var cut_material: Material

@onready var surface: MeshInstance3D = $Surface
@onready var collider: CollisionShape3D = $RockShape

var solid: Dictionary[Vector3i, bool] = {}
var cut_cells: Dictionary[Vector3i, bool] = {}
var highest := 0
var chunks: Dictionary[Vector3i, MeshInstance3D] = {}
var chunk_shapes: Dictionary[Vector3i, CollisionShape3D] = {}
var exposed_faces: Dictionary[Vector3i, int] = {}
var cracks: Array[Dictionary] = []
var chunked := false


func _ready() -> void:
	for cell in solid_cells:
		var key := Vector3i(cell)
		solid[key] = true
		highest = maxi(highest, key.y)


func strike(world_point: Vector3, normal: Vector3, power: int, instant: bool) -> bool:
	if not instant:
		var mark: Dictionary = {}
		var nearest := cell_size * 0.62
		for existing in cracks:
			var distance := world_point.distance_to(existing.point)
			if distance < nearest and normal.dot(existing.normal) > 0.4:
				mark = existing
				nearest = distance
		if mark.is_empty():
			var local := to_local(world_point - normal * 0.01)
			var anchor := _hit_cell(local)
			if not solid.has(anchor):
				return false
			var material := ShaderMaterial.new()
			material.shader = preload("res://assets/impact_crack.gdshader")
			var tangent := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
			material.set_shader_parameter("contact", world_point)
			material.set_shader_parameter("tangent", tangent)
			material.set_shader_parameter("bitangent", normal.cross(tangent))
			var patch := MeshInstance3D.new()
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.material_override = material
			patch.mesh = _mesh(solid, Vector3.ZERO, false, [anchor])
			add_child(patch)
			cracks.append({ "point": world_point, "normal": normal, "anchor": anchor, "hits": 1, "patch": patch })
			return false
		mark.hits += power
		if mark.hits < 2 + district:
			mark.patch.material_override.set_shader_parameter("spread", 1.0 + mark.hits * 0.22)
			return false
	return chip(world_point, normal, power)


func chip(world_point: Vector3, normal: Vector3, power: int) -> bool:
	if solid.is_empty():
		return false
	var point := to_local(world_point)
	var inward := -(global_basis.inverse() * normal).normalized()
	var removed: Array[Vector3i] = []
	var center := point + inward * cell_size * 0.53
	var key := Vector3i(((center - cell_origin) / cell_size).floor())
	var reach := clampi(power, 1, 3)
	var radius := [1.27, 1.63, 2.30][reach - 1] as float
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for z in range(-reach, reach + 1):
				var cell := key + Vector3i(x, y, z)
				if cut_cells.has(cell):
					continue
				var offset := (_center(cell) - center) / cell_size
				var depth := offset.dot(inward)
				var radial := offset - inward * depth
				# Round corners on a slightly squared footprint. Keep the interior cut
				# shallower than the surface spread so successive strikes can leave ledges.
				var edge := maxf(absf(radial.x), maxf(absf(radial.y), absf(radial.z)))
				var distance := lerpf(radial.length(), edge, 0.28)
				var rim := radius + float((hash(cell) & 15) - 7) * 0.008
				if distance * distance + depth * depth * (1.55 if depth > 0.0 else 0.58) > rim * rim:
					continue
				if solid.has(cell):
					removed.append(cell)
	var hit_cell := _hit_cell(point + inward * 0.01)
	if solid.has(hit_cell) and not removed.has(hit_cell):
		removed.append(hit_cell)
	if removed.is_empty():
		return false
	for cell in removed:
		solid.erase(cell)
		cut_cells[cell] = true
	var unsupported := _unsupported_above(removed) if simulate_overhangs else {}
	if simulate_overhangs and (not unsupported.is_empty() or removed.any(func(cell: Vector3i): return cell.y <= 1)):
		_strip_unrooted(unsupported, removed + unsupported.keys())
	for cell in unsupported:
		cut_cells[cell] = true
	for index in range(cracks.size() - 1, -1, -1):
		if not solid.has(cracks[index].anchor):
			cracks[index].patch.hide()
			cracks[index].patch.queue_free()
			cracks.remove_at(index)
	_refresh_surface(removed + unsupported.keys())
	chipped.emit(world_point, normal, 2 if power >= 3 else 1)
	if not unsupported.is_empty():
		_release_sections(unsupported, normal)
	return true


func _unsupported_above(removed: Array[Vector3i]) -> Dictionary:
	var affected: Dictionary[Vector2i, int] = {}
	for cell in removed:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var key := Vector2i(cell.x + dx, cell.z + dz)
				affected[key] = mini(affected.get(key, highest + 1), cell.y + 1)
	var fallen: Dictionary[Vector3i, bool] = {}
	var lowest := highest + 1
	for column in affected:
		lowest = mini(lowest, affected[column])
	# Recheck each layer against the current support underneath; a one-cell lip can span sideways.
	for height in range(lowest, highest + 1):
		var lost: Array[Vector3i] = []
		for column in affected:
			var cell := Vector3i(column.x, height, column.y)
			if height < affected[column] or not solid.has(cell) or solid.has(cell + Vector3i.DOWN):
				continue
			var braced := false
			for step in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				if solid.has(cell + step) and solid.has(cell + step + Vector3i.DOWN):
					braced = true
					break
			if not braced:
				lost.append(cell)
		for cell in lost:
			fallen[cell] = true
			solid.erase(cell)
	return fallen


## Drops pieces cut off from the ground. Only searches outward from the cells that just changed.
# ponytail: a search that passes ISLAND_LIMIT cells counts as rooted, so a giant floating slab stays up.
const ISLAND_LIMIT := 900

func _strip_unrooted(fallen: Dictionary, changed: Array) -> void:
	var rooted: Dictionary[Vector3i, bool] = {}
	for origin: Vector3i in changed:
		for step in NORMALS:
			var start := origin + step
			if not solid.has(start) or rooted.has(start):
				continue
			var queue: Array[Vector3i] = [start]
			var seen: Dictionary[Vector3i, bool] = {start: true}
			var grounded := false
			var cursor := 0
			while cursor < queue.size():
				var cell := queue[cursor]
				cursor += 1
				if cell.y == 0 or rooted.has(cell) or queue.size() > ISLAND_LIMIT:
					grounded = true
					break
				for next_step in NORMALS:
					var neighbor := cell + next_step
					if solid.has(neighbor) and not seen.has(neighbor):
						seen[neighbor] = true
						queue.append(neighbor)
			for cell in seen:
				if grounded:
					rooted[cell] = true
				else:
					fallen[cell] = true
					solid.erase(cell)


func _release_sections(fallen: Dictionary, normal: Vector3) -> void:
	while not fallen.is_empty():
		var start: Vector3i = fallen.keys()[0]
		var queue: Array[Vector3i] = [start]
		var section: Dictionary[Vector3i, bool] = {start: true}
		var sum := Vector3.ZERO
		fallen.erase(start)
		var cursor := 0
		while cursor < queue.size():
			var current := queue[cursor]
			cursor += 1
			sum += _center(current)
			for direction in NORMALS:
				var next := current + direction
				if fallen.erase(next):
					queue.append(next)
					section[next] = true
		var center := sum / section.size()
		detached.emit(_mesh(section, center), to_global(center), section.size(), normal)


func _hit_cell(point: Vector3) -> Vector3i:
	var base := Vector3i(((point - cell_origin) / cell_size).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var cell := base + Vector3i(x, y, z)
				var offset := (point - cell_origin) / cell_size - Vector3(cell)
				var inside := true
				for face: Array in _faces(cell):
					var normal: Vector3 = face[1]
					if normal.dot(offset - Vector3(face[2][0])) > 0.0001:
						inside = false
						break
				if inside:
					return cell
	return base


func _center(cell: Vector3i) -> Vector3:
	return cell_origin + (Vector3(cell) + Vector3.ONE * 0.5) * cell_size


## First cut replaces the baked volume with identical chunk geometry.
func _refresh_surface(changed: Array = []) -> void:
	var dirty: Dictionary[Vector3i, bool] = {}
	if not chunked or changed.is_empty():
		chunked = true
		surface.hide()
		collider.set_deferred("shape", null)
		exposed_faces.clear()
		for key: Vector3i in chunks.keys():
			_drop_chunk(key)
		for cell: Vector3i in solid:
			dirty[_chunk_of(cell)] = true
	else:
		for cell: Vector3i in changed:
			exposed_faces.erase(cell)
			dirty[_chunk_of(cell)] = true
			for face: Array in _faces(cell):
				var neighbor: Vector3i = cell + face[0]
				exposed_faces.erase(neighbor)
				dirty[_chunk_of(neighbor)] = true
	for key in dirty:
		_build_chunk(key)


func _chunk_of(cell: Vector3i) -> Vector3i:
	return Vector3i(floori(cell.x / float(CHUNK)), floori(cell.y / float(CHUNK)), floori(cell.z / float(CHUNK)))


func _build_chunk(key: Vector3i) -> void:
	var members: Array[Vector3i] = []
	var base := key * CHUNK
	for x in CHUNK:
		for y in CHUNK:
			for z in CHUNK:
				var cell := base + Vector3i(x, y, z)
				if solid.has(cell):
					members.append(cell)
	var geometry := _mesh(solid, Vector3.ZERO, true, members) if not members.is_empty() else null
	if geometry == null or geometry.get_surface_count() == 0:
		_drop_chunk(key)
		return
	if not chunks.has(key):
		var view := MeshInstance3D.new()
		view.material_override = cut_material
		add_child(view)
		chunks[key] = view
		var shape_node := CollisionShape3D.new()
		add_child(shape_node)
		chunk_shapes[key] = shape_node
	chunks[key].mesh = geometry
	var shape := geometry.create_trimesh_shape()
	shape.backface_collision = true
	chunk_shapes[key].set_deferred("shape", shape)


func _drop_chunk(key: Vector3i) -> void:
	if chunks.has(key):
		chunks[key].queue_free()
		chunk_shapes[key].queue_free()
		chunks.erase(key)
		chunk_shapes.erase(key)


func _faces(cell: Vector3i) -> Array:
	return VoronoiCells.FACES[(cell.x & 1) * 4 + (cell.y & 1) * 2 + (cell.z & 1)]


func _exposure(cell: Vector3i, faces: Array, cells: Dictionary) -> int:
	var mask := 0
	for index in faces.size():
		var neighbor: Vector3i = cell + faces[index][0]
		var open_face := not cells.has(neighbor)
		if open_face:
			mask |= 1 << index
	return mask


## Shared Voronoi faces stay hidden until either neighbor is removed.
func _mesh(cells: Dictionary, pivot: Vector3, terrain := false, members: Array = []) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for cell: Vector3i in (members if not members.is_empty() else cells.keys()):
		var faces := _faces(cell)
		var mask: int
		if terrain and exposed_faces.has(cell):
			mask = exposed_faces[cell]
		else:
			mask = _exposure(cell, faces, cells)
			if terrain:
				exposed_faces[cell] = mask
		if mask == 0:
			continue
		var offset := cell_origin + Vector3(cell) * cell_size - pivot
		var tint := ROCK_COLOR.darkened(float(hash(cell) & 7) * 0.008)
		tint.a = 1.0
		for index in faces.size():
			if mask & (1 << index) == 0:
				continue
			var face: Array = faces[index]
			var sliced := terrain and cut_cells.has(cell + face[0])
			var shade := tint.darkened(0.16) if sliced else tint
			var normal: Vector3 = face[1]
			var polygon: Array = face[2]
			var first := points.size()
			for vertex: Vector3 in polygon:
				points.append(offset + vertex * cell_size)
				normals.append(normal)
				colors.append(shade)
			for corner in range(2, polygon.size()):
				triangles.append(first)
				triangles.append(first + corner - 1)
				triangles.append(first + corner)
	var mesh := ArrayMesh.new()
	if points.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, cut_material)
	return mesh
