@tool
extends MeshInstance3D
## Shared edge samples keep all four sides and the closing cap watertight.
@export_range(0.18, 0.48, 0.01) var depth_ratio := 0.34:
	set(value):
		depth_ratio = value
		if is_inside_tree():
			rebuild(_side, _seed)

var _side := 40
var _seed := 20261211
const PROFILE := [1.0, 1.015, 1.006, 0.975, 0.93, 0.86, 0.71, 0.54, 0.32, 0.13]
const DEPTH := [0.0, 0.028, 0.085, 0.13, 0.32, 0.49, 0.63, 0.76, 0.84, 0.95]


func _ready() -> void:
	rebuild(_side, _seed)


func rebuild(side: int, seed_value: int) -> void:
	_side = side
	_seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = _seed
	noise.frequency = 0.31
	var half := side * 0.5
	var depth := side * depth_ratio
	var corners := [Vector3(-half,0,-half), Vector3(half,0,-half), Vector3(half,0,half), Vector3(-half,0,half)]
	var per_side := side * 2
	var perimeter := 4 * per_side
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for k in PROFILE.size():
		var ring := PackedVector3Array()
		for i in perimeter:
			var edge := i / per_side
			var t := float(i % per_side) / per_side
			var p: Vector3 = corners[edge].lerp(corners[(edge + 1) % 4], t)
			var rough := noise.get_noise_3d(p.x, k * 0.48, p.z)
			var cut := noise.get_noise_3d(p.x, k * 1.55 + 45.0, p.z)
			var fraction: float = DEPTH[k]
			var radius: float = PROFILE[k] + rough * minf(fraction * 0.66, 0.095)
			# Gradually round the corners below the grassy lip.
			var inset := p.lerp(p.normalized() * half, fraction)
			var drop := depth * fraction + cut * minf(1.1, fraction * 3.6)
			ring.append(inset * radius + Vector3.DOWN * (0.36 + drop))
		if k > 0:
			for i in perimeter:
				var j := (i + 1) % perimeter
				st.add_vertex(prev[i])
				st.add_vertex(ring[i])
				st.add_vertex(prev[j])
				st.add_vertex(prev[j])
				st.add_vertex(ring[i])
				st.add_vertex(ring[j])
		prev = ring
	for i in perimeter:
		st.add_vertex(prev[i])
		st.add_vertex(Vector3.DOWN * (depth + 0.6))
		st.add_vertex(prev[(i + 1) % perimeter])
	st.generate_normals()
	mesh = st.commit()
