extends SceneTree
## Local, explicit offline bake. Inputs are the seven imported GLBs plus the original rigs.
const DIR := "res://assets/models/gust/"
# Normalized shoulder (half-width, height), outer hand position and hip height in source A-pose.
const FIT := {
	"titan_plain_textured": [0.27, 0.76, 0.68, 0.43, 0.43],
	"titan_odd_textured": [0.18, 0.70, 0.57, 0.46, 0.44],
	"titan_small_textured": [0.33, 0.65, 0.69, 0.36, 0.34],
	"beast-titan": [0.28, 0.77, 0.75, 0.22, 0.43],
	"female-titan": [0.20, 0.76, 0.58, 0.46, 0.49],
	"colossal-titan": [0.29, 0.79, 0.74, 0.42, 0.46],
}


func _initialize() -> void:
	var old := load("res://assets/models/levi_h3d/levi.fbx").instantiate() as Node
	var ual := load("res://assets/models/ual/UAL2_Standard.glb").instantiate() as Node
	for key: Variant in FIT.keys() + ["levi-gust"]:
		var hero: bool = key == "levi-gust"
		var source := (load(DIR + key + ".glb") as PackedScene).instantiate()
		var mesh: ArrayMesh = source.find_children("*", "MeshInstance3D", true, false)[0].mesh
		var rig: MeshInstance3D = (old if hero else ual).find_children("*", "MeshInstance3D", true, false)[0]
		var arrays := mesh.surface_get_arrays(0)
		var shapes := mesh.surface_get_blend_shape_arrays(0)
		var bounds := mesh.get_aabb()
		var scale := (0.016 if hero else 1.83) / bounds.size.y
		var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		# Cape morph bounds extend behind the actual body. Use the authored origin.
		if hero:
			center.z = 0.01283
		var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), -center * scale)
		arrays[Mesh.ARRAY_VERTEX] = xf * arrays[Mesh.ARRAY_VERTEX]
		var result := ArrayMesh.new()
		result.blend_shape_mode = mesh.blend_shape_mode
		for i: int in shapes.size():
			result.add_blend_shape(mesh.get_blend_shape_name(i))
			shapes[i][0] = xf * shapes[i][0]
		if hero:
			_transfer(arrays, rig.mesh.surface_get_arrays(0))
			var anim: Animation = source.find_children("*", "AnimationPlayer", true, false)[0].get_animation("Cape_Gust").duplicate()
			anim.loop_mode = Animation.LOOP_LINEAR
			for t: Variant in anim.get_track_count():
				anim.track_set_path(t, NodePath(".:" + str(anim.track_get_path(t).get_subname(0))))
			_save(anim, "cape")
		else:
			_bind_giant(arrays, rig.skin, FIT[key], key)
		var material := mesh.surface_get_material(0).duplicate() as Material
		if hero:
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			result.surface_set_material(0, material)
		else:
			var importer := ImporterMesh.new()
			importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
			importer.generate_lods(60.0, 25.0, [])
			print(key, " LODs: ", importer.get_surface_lod_count(0))
			result = importer.get_mesh()
		assert(result.get_surface_count() == 1)
		_save(result, key)
		source.free()
	old.free()
	ual.free()
	quit()


func _save(res: Resource, key: String) -> void:
	var err := ResourceSaver.save(res, DIR + key + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(err == OK)
	print("Baked ", key)


# Both Levi meshes have the same rest pose, but the new one has fewer vertices.
func _transfer(a: Array, old: Array) -> void:
	var grid := {}
	var points: PackedVector3Array = old[0]
	for i: int in points.size():
		var cell := Vector3i((points[i] * 5000.0).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(i)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var worst := 0.0
	for v: Vector3 in a[0]:
		var cell := Vector3i((v * 5000.0).floor())
		var best := -1
		var distance := INF
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				for z: int in range(-1, 2):
					for i: Variant in grid.get(cell + Vector3i(x,y,z), []):
						var d := v.distance_squared_to(points[i])
						if d < distance:
							distance = d
							best = i
		assert(best >= 0, "Rest poses no longer match")
		worst = maxf(worst, sqrt(distance))
		for k: int in 8:
			bones.append(old[Mesh.ARRAY_BONES][best * 8 + k])
			weights.append(old[Mesh.ARRAY_WEIGHTS][best * 8 + k])
	print("Largest weight transfer distance in metres: ", worst * 100.0)
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights


# Correct the A-pose in the inverse bind transforms. Keep the mesh in its source pose.
func _bind_giant(a: Array, skin: Skin, fit: Array, key: String) -> void:
	var bound := skin.duplicate() as Skin
	var ids := {}
	for i: Variant in skin.get_bind_count():
		ids[str(skin.get_bind_name(i))] = i
	var shoulder := Vector2(fit[0], fit[1] * 2.0)
	var hand := Vector2(fit[2], fit[3] * 2.0)
	var limb := hand - shoulder
	for sign_x: Variant in [-1, 1]:
		var suffix := "_l" if sign_x > 0 else "_r"
		var pivot := Vector3(sign_x * shoulder.x, shoulder.y, 0) * 0.915
		var rot := Basis(Vector3.BACK, -sign_x * limb.angle())
		# Move each rest elbow to the UAL elbow. Long forearms keep their
		# own length past it, with the wrist following the forearm.
		var axis := Vector3(sign_x, 0, 0)
		var reach := 0.275 / (limb.length() * 0.915 * 0.43)
		var stretch := Basis.from_scale(Vector3(reach, 1.0, 1.0)) * rot
		var shoulder_rest := Vector3(0.192 * sign_x, 1.441, -0.065)
		var correction := Transform3D(stretch, shoulder_rest - stretch * pivot)
		for bone: Variant in ["upperarm", "lowerarm"]:
			var idx: int = ids[bone + suffix]
			var bind := correction
			if bone == "lowerarm":
				bind = Transform3D(rot, shoulder_rest + axis * (0.275 - limb.length() * 0.915 * 0.43) - rot * pivot)
			bound.set_bind_pose(idx, skin.get_bind_pose(idx) * bind)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for v: Vector3 in a[0]:
		var pos := Vector2(absf(v.x), v.y) / 0.915
		var suffix := "_l" if v.x > 0.0 else "_r"
		var u := (pos - shoulder).dot(limb) / limb.length_squared()
		var boundary := lerpf(shoulder.x - 0.06, hand.x - 0.20, clampf((shoulder.y - pos.y) / -limb.y, 0.0, 1.0))
		var arm := smoothstep(boundary - 0.055, boundary + 0.055, pos.x) * (1.0 - smoothstep(shoulder.y + 0.06, shoulder.y + 0.18, pos.y))
		var h := pos.y / 2.0
		var hip: float = fit[4]
		var low := ["thigh"+suffix, "calf"+suffix] if h > hip * 0.30 else ["calf"+suffix, "foot"+suffix]
		var knee := hip * 0.54 if h > hip * 0.30 else hip * 0.13
		var body := low
		var blend := 1.0 - smoothstep(knee - 0.05, knee + 0.05, h)
		if h >= hip - 0.055:
			body = ["thigh"+suffix, "pelvis"]
			blend = smoothstep(hip - 0.055, hip + 0.035, h)
		if h >= hip + 0.035:
			body = ["pelvis", "spine_03"]
			blend = smoothstep(hip + 0.035, fit[1], h)
		if h >= fit[1]:
			body = ["spine_03", "Head"]
			blend = smoothstep(fit[1], fit[1] + 0.10, h)
		var elbow := smoothstep(0.32, 0.55, u)
		bones.append_array(PackedInt32Array([ids[body[0]], ids[body[1]], ids["upperarm"+suffix], ids["lowerarm"+suffix]]))
		weights.append_array(PackedFloat32Array([(1-arm)*(1-blend), (1-arm)*blend, arm*(1-elbow),arm*elbow]))
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	_save(bound, key + "-skin")
