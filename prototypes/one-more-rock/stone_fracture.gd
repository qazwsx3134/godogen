extends StaticBody3D
## Progressive raw-stone crust fracturing & inner mineral preview controller.
## Splits the active raw shell mesh into contiguous 3D crust chunks with inner thickness.
## As hits accumulate (and remaining hits drop), chunks fly off to open a real window
## revealing the actual 3D mineral model nested inside the stone.

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

@export_range(0.05, 0.25, 0.01) var crust_thickness := 0.15
@export_range(0.01, 0.08, 0.005) var crack_spread := 0.032

@onready var shell: MeshInstance3D = $Shell
@onready var hit_shape: CollisionShape3D = $HitShape
@onready var shell_shards: Node3D = %ShellShards
@onready var inner_core: Node3D = %InnerCore
@onready var crack_glow_light: OmniLight3D = %CrackGlowLight

var shard_nodes: Array[MeshInstance3D] = []
var shard_dirs: Array[Vector3] = []
var shard_broken: Array[bool] = []
var total_shards := 0
var broken_shards := 0
var remaining_shards := 0
var inner_preview_visible := false
var encased_tips_visible := false
var active_rarity_tier := 0
var active_glow_color := Color("ffe9a8")
var active_prismatic := false
var _inner_glow_mat: ShaderMaterial
var _encased_tips_node: Node3D
var _elapsed := 0.0
var _debris_parent: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261201


func _process(delta: float) -> void:
	if not visible or not inner_preview_visible:
		return
	_elapsed += delta
	if active_prismatic and crack_glow_light.visible:
		var hue := fposmod(_elapsed * 0.45, 1.0)
		var prism_col := Color.from_hsv(hue, 0.72, 1.0)
		crack_glow_light.light_color = prism_col
		_tint_crack_seams(prism_col, 2.2)


func prepare_stone(
	source_mesh: Mesh,
	source_material: Material,
	shell_yaw: float,
	durability: int,
	inner_template: Node3D,
	rarity_tier: int,
	glow_color: Color,
	prismatic: bool,
	debris_parent: Node3D,
	encased_mineral: bool = false
) -> void:
	_clear_shards()
	_clear_inner_core()
	_debris_parent = debris_parent
	active_rarity_tier = rarity_tier
	active_glow_color = glow_color
	active_prismatic = prismatic
	_elapsed = 0.0
	inner_preview_visible = false
	encased_tips_visible = false

	shell.visible = true
	shell_shards.visible = false
	shell_shards.rotation.y = shell_yaw
	inner_core.visible = false
	inner_core.rotation.y = shell_yaw * 0.5
	crack_glow_light.visible = false
	crack_glow_light.light_energy = 0.0

	var desired_shards := clampi(durability + 2, 6, 10)
	_build_shell_shards(source_mesh, source_material, desired_shards)
	_build_inner_preview(inner_template, rarity_tier, glow_color, prismatic, encased_mineral)
	_reset_cracks()


func apply_fracture(
	hits: int,
	durability: int,
	world_contact: Vector3,
	world_normal: Vector3,
	final: bool
) -> int:
	if shard_nodes.is_empty():
		return 0
	shell.visible = false
	shell_shards.visible = true
	inner_core.visible = true
	inner_preview_visible = true
	if is_instance_valid(_encased_tips_node):
		_encased_tips_node.hide()
		encased_tips_visible = false

	var fracture_ratio := clampf(float(hits) / float(maxi(1, durability)), 0.0, 1.0)
	var target_broken: int
	if final or hits >= durability:
		target_broken = total_shards
	else:
		# Break proportionally to progress toward durability, always chipping at least 1 new piece per hit
		# while keeping at least 1 crust piece clinging on until the final blow.
		var scaled := roundi(fracture_ratio * float(total_shards - 1))
		target_broken = clampi(maxi(broken_shards + 1, scaled), 1, maxi(1, total_shards - 1))

	var local_hit := shell_shards.to_local(world_contact)
	var newly_broken := 0
	while broken_shards < target_broken:
		var pick := _pick_next_shard(local_hit, final)
		if pick < 0:
			break
		shard_broken[pick] = true
		broken_shards += 1
		newly_broken += 1
		var shard := shard_nodes[pick]
		shard.visible = false
		_spawn_flying_shard(shard, shard_dirs[pick], world_normal, final)

	remaining_shards = total_shards - broken_shards

	# Slightly separate remaining crust pieces outward so widening fracture seams are clearly visible.
	for i in shard_nodes.size():
		if not shard_broken[i]:
			shard_nodes[i].position = shard_dirs[i] * (0.012 + crack_spread * fracture_ratio)

	# Update classic Crack1..3 nodes and illuminate inner crevices for rare/unique gems.
	var stage := mini(3, ceili(fracture_ratio * 3.0))
	for index in 3:
		var crack := get_node_or_null("Crack%d" % (index + 1)) as Node3D
		if crack:
			crack.visible = (index < stage) and not final

	if active_rarity_tier >= 1:
		var leak_strength := (0.45 + float(active_rarity_tier) * 0.42) * (0.35 + 0.65 * fracture_ratio)
		if _inner_glow_mat:
			_inner_glow_mat.set_shader_parameter(&"glow_strength", leak_strength)
		crack_glow_light.visible = not final
		crack_glow_light.light_color = active_glow_color.lightened(0.2)
		crack_glow_light.light_energy = (0.35 + float(active_rarity_tier) * 0.52) * fracture_ratio
		crack_glow_light.omni_range = 1.3 + float(active_rarity_tier) * 0.45
		if active_rarity_tier >= 2:
			_tint_crack_seams(active_glow_color, 0.8 + float(active_rarity_tier) * 0.45 * fracture_ratio)

	# Subtle breathing reveal scale on the interior mineral as crust falls away.
	var peek_scale := lerpf(0.62, 0.74, fracture_ratio)
	inner_core.scale = Vector3.ONE * peek_scale
	return newly_broken


func _pick_next_shard(local_hit: Vector3, final: bool) -> int:
	var best_idx := -1
	var best_score := -INF
	# Camera sits on +Z/+Y looking at the bench stone: biasing front/top shards to peel off first
	# guarantees the player gets an immediate clear window into the gem inside.
	var camera_bias_dir := Vector3(0.15, 0.48, 0.86).normalized()
	var hit_dir := local_hit.normalized() if local_hit.length_squared() > 0.0001 else camera_bias_dir
	for i in shard_nodes.size():
		if shard_broken[i]:
			continue
		if final:
			return i
		var dir := shard_dirs[i]
		var score := dir.dot(hit_dir) * 0.55 + dir.dot(camera_bias_dir) * 0.75
		if score > best_score:
			best_score = score
			best_idx = i
	return best_idx


func _build_shell_shards(source_mesh: Mesh, source_material: Material, shard_count: int) -> void:
	if source_mesh == null or source_mesh.get_surface_count() == 0:
		return
	var outer_mat: Material = source_material if source_material != null else source_mesh.surface_get_material(0)
	if outer_mat == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.48, 0.51, 0.52, 1.0)
		outer_mat = fallback
	var outer_double := outer_mat.duplicate() as BaseMaterial3D
	if outer_double:
		outer_double.cull_mode = BaseMaterial3D.CULL_DISABLED

	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color(0.24, 0.22, 0.21, 1.0)
	inner_mat.roughness = 0.94
	inner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var arrays := source_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()

	var tri_count := indices.size() / 3 if not indices.is_empty() else verts.size() / 3
	if tri_count <= 0:
		return

	# Deterministic Fibonacci sphere seeds for balanced spatial rock crust clusters.
	var seeds: Array[Vector3] = []
	var golden := PI * (3.0 - sqrt(5.0))
	for s in shard_count:
		var y := 1.0 - (float(s) / float(maxi(1, shard_count - 1))) * 1.65
		var rad := sqrt(maxf(0.0, 1.0 - y * y))
		var theta := golden * float(s) + 0.45
		seeds.append(Vector3(cos(theta) * rad, y, sin(theta) * rad).normalized())

	var buckets: Array[Array] = []
	for s in shard_count:
		buckets.append([])

	for t in tri_count:
		var i0 := indices[t * 3] if not indices.is_empty() else t * 3
		var i1 := indices[t * 3 + 1] if not indices.is_empty() else t * 3 + 1
		var i2 := indices[t * 3 + 2] if not indices.is_empty() else t * 3 + 2
		var v0 := verts[i0]
		var v1 := verts[i1]
		var v2 := verts[i2]
		var center := (v0 + v1 + v2) / 3.0
		var c_dir := center.normalized() if center.length_squared() > 0.0001 else Vector3.UP
		var best_s := 0
		var best_dot := -INF
		for s in shard_count:
			var d := c_dir.dot(seeds[s])
			if d > best_dot:
				best_dot = d
				best_s = s
		var n0 := normals[i0] if i0 < normals.size() else (v1 - v0).cross(v2 - v0).normalized()
		var n1 := normals[i1] if i1 < normals.size() else n0
		var n2 := normals[i2] if i2 < normals.size() else n0
		buckets[best_s].append([v0, v1, v2, n0, n1, n2])

	var inner_scale := 1.0 - crust_thickness
	for s in shard_count:
		var tris: Array = buckets[s]
		if tris.is_empty():
			continue
		var st_outer := SurfaceTool.new()
		st_outer.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_inner := SurfaceTool.new()
		st_inner.begin(Mesh.PRIMITIVE_TRIANGLES)
		var avg_center := Vector3.ZERO
		for tri in tris:
			var v0: Vector3 = tri[0]
			var v1: Vector3 = tri[1]
			var v2: Vector3 = tri[2]
			var n0: Vector3 = tri[3]
			var n1: Vector3 = tri[4]
			var n2: Vector3 = tri[5]
			avg_center += (v0 + v1 + v2) / 3.0
			st_outer.set_normal(n0)
			st_outer.add_vertex(v0)
			st_outer.set_normal(n1)
			st_outer.add_vertex(v1)
			st_outer.set_normal(n2)
			st_outer.add_vertex(v2)

			# Recessed inner fracture wall (reversed winding) gives visible crust thickness.
			var iv0 := v0 * inner_scale
			var iv1 := v1 * inner_scale
			var iv2 := v2 * inner_scale
			var inorm := (iv2 - iv0).cross(iv1 - iv0).normalized()
			st_inner.set_normal(inorm)
			st_inner.add_vertex(iv0)
			st_inner.set_normal(inorm)
			st_inner.add_vertex(iv2)
			st_inner.set_normal(inorm)
			st_inner.add_vertex(iv1)

		var shard_mesh := ArrayMesh.new()
		st_outer.commit(shard_mesh)
		shard_mesh.surface_set_material(0, outer_double if outer_double else outer_mat)
		st_inner.commit(shard_mesh)
		shard_mesh.surface_set_material(1, inner_mat)

		var node := MeshInstance3D.new()
		node.name = "Shard%d" % shard_nodes.size()
		node.mesh = shard_mesh
		shell_shards.add_child(node)
		avg_center /= float(tris.size())
		shard_nodes.append(node)
		shard_dirs.append(avg_center.normalized() if avg_center.length_squared() > 0.0001 else seeds[s])
		shard_broken.append(false)

	total_shards = shard_nodes.size()
	broken_shards = 0
	remaining_shards = total_shards


func _build_inner_preview(template: Node3D, rarity_tier: int, glow_color: Color, prismatic: bool, encased_mineral: bool = false) -> void:
	if template == null:
		return
	var clone := template.duplicate() as Node3D
	clone.name = "PreviewModel"
	clone.visible = true
	clone.position = Vector3(0.0, -0.34, 0.0)
	clone.rotation = Vector3.ZERO
	clone.scale = Vector3.ONE
	inner_core.add_child(clone)
	inner_core.scale = Vector3.ONE * 0.62

	_inner_glow_mat = null
	if rarity_tier >= 1:
		_inner_glow_mat = Vfez.crystal_glow_material(glow_color, 0.65 + float(rarity_tier) * 0.35, prismatic)
		for child in clone.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).material_overlay = _inner_glow_mat

	# When this boulder was mined from an exposed good mineral vein, show subtle embedded crystal tips
	# peeking from the intact encasing rock before the first strike, matching the boulder carried from the quarry.
	if encased_mineral:
		var tips := template.duplicate() as Node3D
		tips.name = "EncasedTips"
		tips.visible = true
		tips.position = Vector3(0.04, 0.16, 0.22)
		tips.rotation = Vector3(0.42, 0.25, -0.18)
		tips.scale = Vector3.ONE * 0.44
		if _inner_glow_mat:
			for child in tips.find_children("*", "MeshInstance3D", true, false):
				(child as MeshInstance3D).material_overlay = _inner_glow_mat
		add_child(tips)
		_encased_tips_node = tips
		encased_tips_visible = true


func _spawn_flying_shard(source: MeshInstance3D, dir: Vector3, world_normal: Vector3, explosive: bool) -> void:
	var host: Node3D = _debris_parent if is_instance_valid(_debris_parent) else get_parent() as Node3D
	if host == null:
		return
	var flying := MeshInstance3D.new()
	flying.mesh = source.mesh
	host.add_child(flying)
	flying.global_transform = source.global_transform

	var world_dir := (shell_shards.global_basis * dir).normalized()
	var launch := (world_dir * (1.25 if explosive else 0.85) + world_normal * 0.45 + Vector3.UP * (0.95 if explosive else 0.65))
	var start_pos := flying.global_position
	var end_pos := start_pos + launch * (0.95 if explosive else 0.68) + Vector3.DOWN * 0.55
	var spin := Vector3(
		_rng.randf_range(-7.5, 7.5),
		_rng.randf_range(-7.5, 7.5),
		_rng.randf_range(-7.5, 7.5)
	)
	var start_basis := flying.global_basis
	var dur := 0.46 if explosive else 0.36
	var tw := flying.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(flying):
			return
		var arc := Vector3.UP * (0.42 * 4.0 * t * (1.0 - t))
		flying.global_position = start_pos.lerp(end_pos, t) + arc
		flying.global_basis = Basis.from_euler(spin * t) * start_basis
		var s := lerpf(1.0, 0.08, t * t)
		flying.scale = Vector3.ONE * s
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(flying.queue_free)


func _tint_crack_seams(color: Color, emission_strength: float) -> void:
	for index in 3:
		var crack := get_node_or_null("Crack%d" % (index + 1)) as Node3D
		if crack == null:
			continue
		for child in crack.get_children():
			var mesh_node := child as MeshInstance3D
			if mesh_node == null:
				continue
			var mat := mesh_node.material_override as StandardMaterial3D
			if mat == null:
				continue
			var dup := mat.duplicate() as StandardMaterial3D
			dup.albedo_color = color
			dup.emission_enabled = emission_strength > 0.05
			dup.emission = color
			dup.emission_energy_multiplier = emission_strength
			mesh_node.material_override = dup


func _reset_cracks() -> void:
	var base_colors := [Color("292b2c"), Color("38313a"), Color("ffe9a8")]
	for index in 3:
		var crack := get_node_or_null("Crack%d" % (index + 1)) as Node3D
		if crack == null:
			continue
		crack.visible = false
		for child in crack.get_children():
			var mesh_node := child as MeshInstance3D
			if mesh_node == null:
				continue
			var mat := mesh_node.material_override as StandardMaterial3D
			if mat:
				var dup := mat.duplicate() as StandardMaterial3D
				dup.albedo_color = base_colors[index]
				dup.emission_enabled = false
				dup.emission_energy_multiplier = 0.0
				mesh_node.material_override = dup


func _clear_shards() -> void:
	for node in shard_nodes:
		if is_instance_valid(node):
			node.queue_free()
	shard_nodes.clear()
	shard_dirs.clear()
	shard_broken.clear()
	total_shards = 0
	broken_shards = 0
	remaining_shards = 0


func _clear_inner_core() -> void:
	for child in inner_core.get_children():
		child.queue_free()
	if is_instance_valid(_encased_tips_node):
		_encased_tips_node.queue_free()
	_encased_tips_node = null
	encased_tips_visible = false
	_inner_glow_mat = null

