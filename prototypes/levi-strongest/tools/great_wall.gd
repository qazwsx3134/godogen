extends SceneTree
## Bakes the pieces of Wall Maria's 50 m wall, in metres with the inner face at z = 0 looking along +Z: a 24 m segment
## with two ribs, the breached outer gate, the closed inner gate (27 m each) and a corner tower.
## maria_layout.gd places them 1 m outside the arena, so the plinth and the ribs stop right at its edge.
## Applied 2026-12-18; re-run after changing a profile here.
##   godot --headless --path . --script res://tools/great_wall.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const PROPS := "res://scenes/props/wall/"
const MESHES := "res://assets/models/great-wall/"
const THICK := -9.0
const TOP := 50.0
## Cross-section (z, y): plinth, face, cornice, parapet, walkway, outer face.
const PROFILE: Array[Vector2] = [Vector2(0.98, 0), Vector2(0.98, 2.4), Vector2(0.1, 4.0), Vector2(0, 44), Vector2(0.9, 45.2), Vector2(0.9, 46.6),
	Vector2(0.3, 47), Vector2(0.3, TOP), Vector2(-0.5, TOP), Vector2(-0.5, 48.4), Vector2(THICK, 48.4), Vector2(THICK, 0)]
const ARCH: Array[Vector2] = [Vector2(5.5, 0), Vector2(5.5, 9), Vector2(4.6, 12.5), Vector2(2.6, 15.4), Vector2(0, 17.2),
	Vector2(-2.6, 15.4), Vector2(-4.6, 12.5), Vector2(-5.5, 9), Vector2(-5.5, 0)]
## The Colossal Titan's kick: the arch torn open wider and higher.
const BREACH: Array[Vector2] = [Vector2(8.2, 0), Vector2(6.9, 2.6), Vector2(7.8, 5.5), Vector2(6.6, 8.2), Vector2(7.9, 11.4), Vector2(5.9, 14.6),
	Vector2(5.1, 18.4), Vector2(2.4, 19.2), Vector2(0.7, 21.6), Vector2(-2.2, 20.1), Vector2(-4.3, 20.8), Vector2(-5.2, 16.9),
	Vector2(-7.4, 14.1), Vector2(-6.4, 10.2), Vector2(-7.9, 6.8), Vector2(-6.7, 3.1), Vector2(-7.6, 0)]

var st: SurfaceTool
var stone: Material
var wood: Material
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MESHES)
	var shader := ShaderMaterial.new()
	shader.shader = load("res://shaders/stone_wall.gdshader")
	shader.set_shader_parameter(&"stone", Color("a89f8c"))
	shader.set_shader_parameter(&"mortar", Color("6f685b"))
	shader.set_shader_parameter(&"block", Vector2(2.2, 0.9))
	shader.set_shader_parameter(&"joint", 0.07)
	shader.set_shader_parameter(&"damp_height", 14.0)
	shader.set_shader_parameter(&"streaks", 0.4)
	ResourceSaver.save(shader, MESHES + "great_wall.tres")
	stone = load(MESHES + "great_wall.tres")
	var planks := StandardMaterial3D.new()
	planks.albedo_color = Color("4a3626")
	planks.roughness = 0.9
	ResourceSaver.save(planks, MESHES + "gate_wood.tres")
	wood = load(MESHES + "gate_wood.tres")
	rng.seed = 845

	_begin()
	_extrude_profile(-12.0, 12.0)
	for x: float in [-6.0, 6.0]:
		_rib(x)
	_save("wall_segment")

	_begin()
	_gatehouse(BREACH)
	for i: int in 16:  # what the kick left of the gate, heaped against the foot and inside the tunnel
		var s := rng.randf_range(0.7, 2.3)
		var side := -1.0 if i % 2 else 1.0
		_block(Vector3(side * rng.randf_range(3.2, 8.8), s * 0.3, rng.randf_range(-6.0, 0.4)), Vector3(s, s * 0.8, s * rng.randf_range(0.7, 1.3)),
			Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
	_save("gate_breached")

	_begin()
	_gatehouse(ARCH)
	var door := SurfaceTool.new()
	door.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := st
	st = door
	for i: int in 7:
		_block(Vector3(-4.8 + i * 1.6, 8.8, -1.6), Vector3(1.5, 17.6, 0.5), Vector3.ZERO)
	for y: float in [2.5, 7.0, 11.5]:
		_block(Vector3(0, y, -1.2), Vector3(11.0, 0.7, 0.5), Vector3.ZERO)
	st = wall
	_save("gate_closed", door)

	var tower := CylinderMesh.new()
	tower.top_radius = 7.0
	tower.bottom_radius = 7.8
	tower.height = 56.0
	tower.radial_segments = 12
	tower.rings = 0
	tower.material = stone
	var cap := CylinderMesh.new()
	cap.top_radius = 8.2
	cap.bottom_radius = 8.2
	cap.height = 3.0
	cap.radial_segments = 12
	cap.rings = 0
	cap.material = stone
	_begin()
	_merge(tower, Transform3D(Basis.IDENTITY, Vector3(0, 28, 0)))
	_merge(cap, Transform3D(Basis.IDENTITY, Vector3(0, 55.5, 0)))
	_save("wall_tower")
	quit()


func _begin() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _save(key: String, second: SurfaceTool = null) -> void:
	st.index()
	st.set_material(stone)
	var mesh := st.commit()
	if second:
		second.index()
		second.set_material(wood)
		mesh = second.commit(mesh)
	ResourceSaver.save(mesh, MESHES + key + ".res", ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = key.to_pascal_case()
	node.mesh = load(MESHES + key + ".res")
	SB.save_scene(node, PROPS + key + ".tscn", {"overwrite": true})


## Flat quad, corners in order around it; `out` is the side it is seen from.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_tri(a, b, c, out)
	_tri(a, c, d, out)


func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()  # Godot: clockwise is the front
	if n.dot(out) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


func _extrude_profile(x0: float, x1: float) -> void:
	for i: int in PROFILE.size() - 1:
		var p := PROFILE[i]
		var q := PROFILE[i + 1]
		var d := q - p
		_quad(Vector3(x0, p.y, p.x), Vector3(x1, p.y, p.x), Vector3(x1, q.y, q.x), Vector3(x0, q.y, q.x), Vector3(0, -d.x, d.y))


## Buttress: as deep as the plinth, with a sloped cap under the cornice.
func _rib(x: float) -> void:
	var z := 0.98
	var y := 41.0
	_quad(Vector3(x - 1.4, 0, z), Vector3(x + 1.4, 0, z), Vector3(x + 1.4, y, z), Vector3(x - 1.4, y, z), Vector3.BACK)
	_quad(Vector3(x - 1.4, y, z), Vector3(x + 1.4, y, z), Vector3(x + 1.0, y + 2.6, 0), Vector3(x - 1.0, y + 2.6, 0), Vector3(0, 1, 1))
	for s: float in [-1.0, 1.0]:
		_quad(Vector3(x + s * 1.4, 0, 0), Vector3(x + s * 1.4, 0, z), Vector3(x + s * 1.4, y, z), Vector3(x + s * 1.4, y, 0), Vector3(s, 0, 0))
		_tri(Vector3(x + s * 1.4, y, 0), Vector3(x + s * 1.4, y, z), Vector3(x + s * 1.0, y + 2.6, 0), Vector3(s, 0.3, 0))


## 27 m wide block, taller than the wall, with `hole` cut through its full depth, two towers and the wall's crest.
func _gatehouse(hole: Array[Vector2]) -> void:
	var front := 0.6
	var outline := PackedVector2Array([Vector2(-13.5, 0), Vector2(-13.5, 54), Vector2(13.5, 54), Vector2(13.5, 0)])
	outline.append_array(PackedVector2Array(hole))
	var tris := Geometry2D.triangulate_polygon(outline)
	for i: int in range(0, tris.size(), 3):
		for z: float in [front, THICK]:
			_tri(Vector3(outline[tris[i]].x, outline[tris[i]].y, z), Vector3(outline[tris[i + 1]].x, outline[tris[i + 1]].y, z),
				Vector3(outline[tris[i + 2]].x, outline[tris[i + 2]].y, z), Vector3(0, 0, signf(z)))
	for i: int in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		if p.y == 0.0 and q.y == 0.0:
			continue
		var out := Vector3(0, 1, 0)
		if i >= 4:  # inside the tunnel: toward its axis
			out = Vector3(-(p.x + q.x), 16.0 - (p.y + q.y), 0)
		elif p.x == q.x:
			out = Vector3(p.x, 0, 0)
		_quad(Vector3(p.x, p.y, front), Vector3(q.x, q.y, front), Vector3(q.x, q.y, THICK), Vector3(p.x, p.y, THICK), out)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(s * 11.4, 29.0, -1.0), Vector3(4.2, 58.0, 3.96), Vector3.ZERO)
		_block(Vector3(s * 11.4, 57.0, -1.0), Vector3(5.2, 2.4, 5.0), Vector3.ZERO)
	_block(Vector3(0, 45.0, 0.6), Vector3(18.6, 1.4, 0.7), Vector3.ZERO)
	_block(Vector3(0, 24.4, 0.6), Vector3(18.6, 1.0, 0.7), Vector3.ZERO)
	var ring := TorusMesh.new()  # the crest
	ring.inner_radius = 5.6
	ring.outer_radius = 6.8
	ring.rings = 28
	ring.ring_segments = 6
	_merge(ring, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 34.7, 0.6)))
	_crest([Vector2(0, 4.4), Vector2(3.4, 2.4), Vector2(2.9, -1.6), Vector2(0, -4.4), Vector2(-2.9, -1.6), Vector2(-3.4, 2.4)])


## SurfaceTool.append_from() would switch the surface to indices and drop every triangle added without one.
func _merge(mesh: Mesh, at: Transform3D) -> void:
	var a := mesh.surface_get_arrays(0)
	for i: int in a[Mesh.ARRAY_INDEX]:
		st.set_normal(at.basis * a[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(at * a[Mesh.ARRAY_VERTEX][i])


## A faceted shield in low relief.
func _crest(points: Array[Vector2]) -> void:
	var tip := Vector3(0, 34.9, 1.7)
	for i: int in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		_tri(Vector3(p.x, p.y + 34.7, 0.6), Vector3(q.x, q.y + 34.7, 0.6), tip, Vector3(p.x + q.x, p.y + q.y, 3.0))


func _block(at: Vector3, size: Vector3, turn: Vector3) -> void:
	var b := Basis.from_euler(turn)
	var h := size * 0.5
	for axis: int in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := n * h
			_quad(at + b * (c - u - v), at + b * (c + u - v), at + b * (c + u + v), at + b * (c - u + v), b * n)
