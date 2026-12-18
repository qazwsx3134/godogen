extends Node3D
const Meadow = preload("res://assets/flora/meadow.gd")
## Distant stand-ins keep the giant forest deep without multiplying the detailed interactive trees.
## The 5-sided trunks and crowns use MultiMesh and do not cast shadows; the nearer Quaternius trees stay in the scene.

const MULTIMESH_NAME := "DistantTrunks"
const CANOPY_NAME := "DistantCanopies"


func _ready() -> void:
	_add_distant_tree_lod()
	var meadow := $Meadow as Meadow
	meadow.reserve(24 * 40,AABB(Vector3(-49,-1,-83),Vector3(98,4,166)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8465
	for z: int in range(-20,20):
		for x: int in range(-12,12):
			var at := Vector3(x*3.8+rng.randf_range(-1.6,1.6),0.015,z*4+rng.randf_range(-1.6,1.6))
			if absf(at.x) < 4.0 or rng.randf() < 0.32:
				continue
			meadow.set_cell(Vector2i(x,z),at,3 if rng.randf() < 0.85 else rng.randi_range(0,2),rng.randf_range(0.6,1.0))


func distant_positions() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for z_index: int in range(11):
		var z: float = -100.0 + float(z_index) * 20.0
		for side: Variant in [-1.0, 1.0]:
			for row: int in range(3):
				var x: float = side * (52.0 + row * 15.0 + float((z_index * 7 + row * 3) % 5) * 1.8)
				spots.append(Vector3(x, 0.0, z + float((z_index + row) % 3) * 4.0))
	for end: Variant in [-1.0, 1.0]:
		for i: int in range(7):
			spots.append(Vector3(-54.0 + i * 18.0, 0.0, end * (112.0 + float(i % 3) * 6.0)))
	return spots


func _add_distant_tree_lod() -> void:
	var spots := distant_positions()
	_add_trunks(spots)
	_add_canopies(spots)


func _add_trunks(spots: Array[Vector3]) -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.radial_segments = 5
	trunk_mesh.height = 1.0
	trunk_mesh.top_radius = 0.68
	trunk_mesh.bottom_radius = 1.0
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("3a3024")
	bark.roughness = 1.0
	trunk_mesh.material = bark
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = trunk_mesh
	multimesh.instance_count = spots.size()
	for i: int in spots.size():
		var height := 72.0 + float((i * 17) % 24)
		var radius := 1.8 + float((i * 11) % 12) * 0.12
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(radius, height, radius)), spots[i] + Vector3(0.0, height * 0.5, 0.0)))
	var trunks := MultiMeshInstance3D.new()
	trunks.name = MULTIMESH_NAME
	trunks.multimesh = multimesh
	trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trunks.extra_cull_margin = 16.0
	add_child(trunks)


func _add_canopies(spots: Array[Vector3]) -> void:
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radial_segments = 5
	canopy_mesh.rings = 3
	canopy_mesh.radius = 1.0
	canopy_mesh.height = 2.0
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color("263725")
	leaves.roughness = 1.0
	canopy_mesh.material = leaves
	var transforms: Array[Transform3D] = []
	for i: int in spots.size():
		var height := 72.0 + float((i * 17) % 24)
		var radius := 11.0 + float((i * 7) % 8)
		for cluster: int in 3:
			var turn := float(i * 13 + cluster * 120) * PI / 180.0
			var offset := Vector3(cos(turn) * radius * 0.35, 0.0, sin(turn) * radius * 0.35)
			var scale := Vector3(radius * (1.0 if cluster == 0 else 0.78), 12.0 + float((i + cluster) % 5), radius * (1.0 if cluster == 0 else 0.78))
			var at := spots[i] + offset + Vector3(0.0, height * (0.82 + cluster * 0.055), 0.0)
			transforms.append(Transform3D(Basis.from_scale(scale), at))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = canopy_mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var canopies := MultiMeshInstance3D.new()
	canopies.name = CANOPY_NAME
	canopies.multimesh = multimesh
	canopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopies.extra_cull_margin = 24.0
	add_child(canopies)
