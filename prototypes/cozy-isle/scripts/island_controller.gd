class_name IslandController
extends Node3D
const Meadow = preload("res://assets/flora/meadow.gd")

signal sculpted(tool: String, water: bool)
signal state_changed
signal pending_changed(active: bool, info: Dictionary)
signal item_committed(item_id: String, is_move: bool)
signal item_landed(item_id: String, footprint_size: Vector2i)
signal item_removed(item_id: String)

const TREE_1_SCENE: PackedScene = preload("res://assets/models/trees/Tree_1.fbx")
const TREE_5_SCENE: PackedScene = preload("res://assets/models/trees/Tree_5.fbx")

@export var auto_rotate_enabled: bool = true
@export_range(0.0, 30.0, 0.5) var auto_rotate_speed_deg: float = 6.5
@export var always_show_grid: bool = false:
	set(value):
		always_show_grid = value
		_update_grid_overlay()

var grid: IslandGrid = IslandGrid.new()
var terrain: IslandTerrain = IslandTerrain.new(20261211, IslandTerrain.STARTER_GRID_SIZE)
var night_omni_enabled: bool = true

## 地形雕刻模式："none" | "raise" | "lower" | "water"
var sculpt_tool: String = "none"

## Pending 編輯狀態：mode = "none" | "new" | "move"
var pending_mode: String = "none"
var pending_item_id: String = ""
var pending_uid: int = -1
var pending_gx: int = 5
var pending_gz: int = 5
var pending_rot: int = 0
var pending_height_scale: float = 1.0
var pending_valid: bool = false

var _item_nodes: Dictionary = {} # uid -> BuildingItem
var _scene_cache: Dictionary = {} # item_id -> PackedScene
var _ghost_item: BuildingItem = null
var _origin_marker_node: BuildingItem = null
var _footprint_mesh: MeshInstance3D = null
var _footprint_mat: ShaderMaterial = null
var _grid_overlay_mat: ShaderMaterial = null

var _buildings_root: Node3D = null
var _ghost_root: Node3D = null
var _pick_area: StaticBody3D = null
var _terrain_dyn_root: Node3D = null
var _static_terrain_node: Node3D = null
var _grid_overlay_mesh: MeshInstance3D = null

var _flora_nodes: Dictionary = {} # Vector2i -> Node3D
var _shrine_patches_root: Node3D = null
var _water_mat: ShaderMaterial = null
var _shrine_sand_mat: ShaderMaterial = null
var _pond_bed_mat: StandardMaterial3D = null
var _cliff_grass_mat: Material = null
var _cliff_rock_mat: StandardMaterial3D = null
@onready var meadow := $Meadow as Meadow
var _patches: Dictionary = {}
var _ground_contact: ImageTexture
var _canopies: Dictionary = {}
var _dust_burst_count: int = 0

var _lamp_strength: float = 0.0
var _window_strength: float = 0.0
var _active_omni_count: int = 0


func _ready() -> void:
	grid.terrain = terrain
	grid.grid_size = terrain.grid_size
	_buildings_root = get_node_or_null("BuildingsRoot") as Node3D
	_ghost_root = get_node_or_null("GhostRoot") as Node3D
	_pick_area = get_node_or_null("PickArea") as StaticBody3D
	_terrain_dyn_root = get_node_or_null("TerrainDynamicRoot") as Node3D
	_static_terrain_node = get_node_or_null("IslandTerrain") as Node3D
	_grid_overlay_mesh = find_child("GridOverlay", true, false) as MeshInstance3D
	if _grid_overlay_mesh != null:
		_grid_overlay_mat = _grid_overlay_mesh.get_active_material(0) as ShaderMaterial
	# 隱藏舊版實心大草板，改由動態逐格草地＋真實凹陷水塘組成，避免水塘被蓋住
	if _static_terrain_node != null:
		var old_grass: Node3D = _static_terrain_node.get_node_or_null("GrassTop") as Node3D
		if old_grass != null:
			old_grass.visible = false
	_footprint_mesh = get_node_or_null("GhostRoot/FootprintBox") as MeshInstance3D
	if _footprint_mesh != null:
		_footprint_mat = _footprint_mesh.get_active_material(0) as ShaderMaterial
		_footprint_mesh.visible = false
	_init_terrain_materials()
	_sync_static_island_scale()
	_rebuild_terrain_visuals()
	_update_grid_overlay()


func _process(delta: float) -> void:
	if is_auto_rotating_now():
		rotation_degrees.y = wrapf(rotation_degrees.y + auto_rotate_speed_deg * delta, 0.0, 360.0)


func is_editing() -> bool:
	return pending_mode != "none"


func is_sculpting() -> bool:
	return sculpt_tool != "none"


## 編輯預覽態或地形雕刻時自動暫停自轉，避免點歪
func is_auto_rotating_now() -> bool:
	return auto_rotate_enabled and not is_editing() and not is_sculpting()


func rotate_manual(delta_deg: float) -> void:
	rotation_degrees.y = wrapf(rotation_degrees.y + delta_deg, 0.0, 360.0)


func set_auto_rotate(enabled: bool) -> void:
	auto_rotate_enabled = enabled
	state_changed.emit()


func point_at_cell(cell: Vector2i) -> void:
	var cursor := Vector2(cell) + Vector2(0.5, 0.5)
	_cliff_grass_mat.set_shader_parameter("cursor", cursor)
	_water_mat.set_shader_parameter("cursor", cursor)


func set_sculpt_tool(tool_name: String) -> void:
	point_at_cell(Vector2i(-2, -2))
	if tool_name != "none":
		cancel_pending(false)
	sculpt_tool = tool_name
	_update_grid_overlay()
	_emit_pending()
	state_changed.emit()


## 島嶼擴張，原有建築與地形平移保留於正中央
func expand_island() -> bool:
	cancel_pending(false)
	var shift: int = terrain.expand_island()
	if shift <= 0:
		return false
	grid.grid_size = terrain.grid_size
	grid.shift_all_items(shift)
	_sync_static_island_scale()
	_rebuild_terrain_visuals()
	_rebuild_all_nodes()
	_emit_pending()
	state_changed.emit()
	return true


## 玩家親手雕刻地形（raise / lower / water），並即時讓受影響的建築高度與懸崖／台基自適應！
func sculpt_at_cell(cell: Vector2i) -> bool:
	if not is_sculpting() or not IslandGrid.is_in_bounds(cell, grid.grid_size):
		return false
	var has_bldg: bool = (grid.get_uid_at(cell) != -1)
	var changed: bool = false
	match sculpt_tool:
		"raise":
			changed = terrain.raise_cell(cell)
		"lower":
			changed = terrain.lower_cell(cell, has_bldg)
		"water":
			changed = terrain.toggle_water_cell(cell, has_bldg)
	if not changed:
		return false
	_rebuild_terrain_visuals()
	# 即時同步場上所有建築高度與懸崖延伸基座（例如把燈塔腳下墊高→立刻長出懸崖石基！）
	for uid_var: Variant in _item_nodes.keys():
		_sync_node_transform(int(uid_var))
	_refresh_shrine_and_flora()
	var center: Vector3 = IslandGrid.cell_to_local_center(cell.x, cell.y, Vector2i.ONE, grid.grid_size)
	center.y = maxf(0.0, terrain.get_surface_y(cell))
	var water := terrain.is_water(cell)
	_spawn_landing_dust(center, Vector2i.ONE, water)
	sculpted.emit(sculpt_tool, water)
	state_changed.emit()
	return true


func set_terrain_seed(new_seed: int, prune_water_items: bool = true, target_size: int = -1) -> void:
	cancel_pending(false)
	var sz: int = terrain.grid_size if target_size <= 0 else target_size
	terrain.generate(new_seed, sz)
	grid.grid_size = terrain.grid_size
	grid.terrain = terrain
	if prune_water_items:
		var to_remove: Array[int] = []
		for uid_var: Variant in grid.items.keys():
			var uid: int = int(uid_var)
			var item: Dictionary = grid.items[uid]
			var cells_fp: Array[Vector2i] = IslandGrid.get_footprint_cells(int(item["gx"]), int(item["gz"]), str(item["id"]), int(item["rot"]))
			for c: Vector2i in cells_fp:
				if not IslandGrid.is_in_bounds(c, grid.grid_size) or terrain.is_water(c):
					to_remove.append(uid)
					break
		for uid: int in to_remove:
			grid.remove_item(uid, false)
	_sync_static_island_scale()
	_rebuild_terrain_visuals()
	_rebuild_all_nodes()
	_emit_pending()
	state_changed.emit()


func load_terrain_from_save(size: int, seed_val: int, saved_cells: Dictionary) -> void:
	cancel_pending(false)
	terrain.load_terrain_edits(size, seed_val, saved_cells)
	grid.grid_size = terrain.grid_size
	grid.terrain = terrain
	_sync_static_island_scale()
	_rebuild_terrain_visuals()


## 重新生成視覺地形；用於開局建立好的陸地 footprint 寫回高度資料後。
func refresh_terrain_visuals() -> void:
	grid.grid_size = terrain.grid_size
	_sync_static_island_scale()
	_rebuild_terrain_visuals()


## 岩層厚度和格線範圍與目前島寬同步。
func _sync_static_island_scale() -> void:
	$IslandBody.rebuild(terrain.grid_size, terrain.terrain_seed)
	var ratio: float = float(terrain.grid_size) / 12.0
	if _static_terrain_node != null:
		_static_terrain_node.scale = Vector3(ratio, 1.0, ratio)
	if _grid_overlay_mat != null:
		_grid_overlay_mat.set_shader_parameter("grid_cells", float(terrain.grid_size))
	var pick_shape := get_node_or_null("PickArea/PickShape") as CollisionShape3D
	if pick_shape != null and pick_shape.shape is BoxShape3D:
		var box := (pick_shape.shape as BoxShape3D).duplicate() as BoxShape3D
		box.size = Vector3(float(terrain.grid_size), box.size.y, float(terrain.grid_size))
		pick_shape.shape = box
	var particle_extent: float = float(terrain.grid_size) * 0.46
	for vfx_name: String in ["%FirefliesVFX", "%DayMotesVFX"]:
		var particles := get_node_or_null(vfx_name) as GPUParticles3D
		if particles == null or not (particles.process_material is ParticleProcessMaterial):
			continue
		var material := (particles.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		var extents: Vector3 = material.emission_box_extents
		extents.x = particle_extent
		extents.z = particle_extent
		material.emission_box_extents = extents
		particles.process_material = material


func set_lighting_levels(lamp_strength: float, window_strength: float) -> void:
	_lamp_strength = lamp_strength
	_window_strength = window_strength
	_refresh_lighting_budget()


func get_active_omni_count() -> int:
	return _active_omni_count


func get_item_count() -> int:
	return grid.items.size()


func start_new_preview(item_id: String, at_cell: Vector2i = Vector2i(-1, -1), rot: int = 0, height_scale: float = 1.0) -> void:
	if BuildingCatalog.get_def(item_id).is_empty():
		return
	sculpt_tool = "none"
	cancel_pending(false)
	pending_mode = "new"
	pending_item_id = item_id
	pending_uid = -1
	pending_rot = posmod(rot, 4)
	pending_height_scale = snappedf(clampf(height_scale, 0.6, 2.2), 0.05)
	var size: Vector2i = BuildingCatalog.get_size(item_id, pending_rot)
	var target_cell: Vector2i = at_cell
	if target_cell.x < 0:
		var mid: int = grid.grid_size / 2 - size.x / 2
		target_cell = Vector2i(mid, mid)
	var clamped: Vector2i = IslandGrid.clamp_origin_for_size(target_cell, size, grid.grid_size)
	pending_gx = clamped.x
	pending_gz = clamped.y
	_spawn_ghost()
	_refresh_pending_visual()
	_update_grid_overlay()
	_emit_pending()
	state_changed.emit()


## 直接點起島上既有物件進入「挪一格」預覽編輯態；原位留淡影參考
func start_move_existing(uid: int) -> bool:
	var item: Dictionary = grid.get_item(uid)
	if item.is_empty():
		return false
	cancel_pending(false)
	pending_mode = "move"
	pending_uid = uid
	pending_item_id = str(item["id"])
	pending_gx = int(item["gx"])
	pending_gz = int(item["gz"])
	pending_rot = int(item["rot"])
	pending_height_scale = float(item.get("height_scale", 1.0))

	if _item_nodes.has(uid):
		_origin_marker_node = _item_nodes[uid] as BuildingItem
		if _origin_marker_node != null:
			_origin_marker_node.set_origin_ghost(true)
			_origin_marker_node.visible = true

	_spawn_ghost()
	_refresh_pending_visual()
	_update_grid_overlay()
	_emit_pending()
	state_changed.emit()
	return true


func move_pending_to_cell(cell: Vector2i) -> void:
	if not is_editing():
		return
	var size: Vector2i = BuildingCatalog.get_size(pending_item_id, pending_rot)
	var clamped: Vector2i = IslandGrid.clamp_origin_for_size(cell, size, grid.grid_size)
	if clamped.x == pending_gx and clamped.y == pending_gz:
		return
	pending_gx = clamped.x
	pending_gz = clamped.y
	_refresh_pending_visual()
	if _ghost_item != null:
		_ghost_item.play_nudge_bounce()
	_emit_pending()


func rotate_pending() -> void:
	if not is_editing():
		return
	pending_rot = posmod(pending_rot + 1, 4)
	var size: Vector2i = BuildingCatalog.get_size(pending_item_id, pending_rot)
	var clamped: Vector2i = IslandGrid.clamp_origin_for_size(Vector2i(pending_gx, pending_gz), size, grid.grid_size)
	pending_gx = clamped.x
	pending_gz = clamped.y
	_refresh_pending_visual()
	if _ghost_item != null:
		_ghost_item.play_nudge_bounce()
	_emit_pending()


func adjust_pending_height(delta: float) -> void:
	if not is_editing() or pending_item_id != "pine_grove":
		return
	set_pending_height(pending_height_scale + delta)


func set_pending_height(value: float) -> void:
	if not is_editing() or pending_item_id != "pine_grove":
		return
	var clamped: float = snappedf(clampf(value, 0.6, 2.2), 0.1)
	if is_equal_approx(clamped, pending_height_scale):
		return
	pending_height_scale = clamped
	_refresh_pending_visual()
	if _ghost_item != null:
		_ghost_item.play_nudge_bounce()
	_emit_pending()


func is_cell_in_pending_footprint(cell: Vector2i) -> bool:
	if not is_editing():
		return false
	for fp: Vector2i in IslandGrid.get_footprint_cells(pending_gx, pending_gz, pending_item_id, pending_rot):
		if fp == cell:
			return true
	return false


func get_pending_world_anchor() -> Vector3:
	if not is_editing():
		return global_position
	var size: Vector2i = BuildingCatalog.get_size(pending_item_id, pending_rot)
	var local_center: Vector3 = IslandGrid.cell_to_local_center(pending_gx, pending_gz, size, grid.grid_size)
	local_center.y = terrain.get_footprint_surface_y(pending_gx, pending_gz, size)
	var lift_y: float = 2.6 if (pending_item_id == "watchtower" or pending_item_id == "lighthouse") else (1.9 if (pending_item_id == "cottage" or pending_item_id == "shrine" or pending_item_id == "corner_shop") else 1.5)
	return to_global(local_center + Vector3(0.0, lift_y, 0.0))


## 圍籬四向 [＋] 延長點的世界座標列表（僅當選中圍籬且位置有效時提供）
func get_fence_extend_handles() -> Array[Dictionary]:
	if not is_editing() or pending_item_id != "wood_fence" or not pending_valid:
		return []
	var ignore_uid: int = pending_uid if pending_mode == "move" else -1
	var candidates: Array[Dictionary] = grid.get_fence_extend_cells(pending_gx, pending_gz, ignore_uid)
	var out: Array[Dictionary] = []
	for c: Dictionary in candidates:
		var target: Vector2i = c["cell"]
		var surf_y: float = terrain.get_surface_y(target)
		var world_pos: Vector3 = to_global(IslandGrid.cell_to_local_center(target.x, target.y, Vector2i.ONE, grid.grid_size) + Vector3(0.0, surf_y + 0.38, 0.0))
		out.append({
			"key": str(c["key"]),
			"dir": c["dir"],
			"cell": target,
			"world_pos": world_pos,
		})
	return out


## 點擊四向 [＋]：先確認目前這格圍籬，再往該方向立即延展下一格並將焦點推進到新格
func extend_fence_in_direction(dir: Vector2i) -> bool:
	if not is_editing() or pending_item_id != "wood_fence" or not pending_valid:
		return false
	var target: Vector2i = Vector2i(pending_gx + dir.x, pending_gz + dir.y)
	var cur_mode: String = pending_mode
	var cur_uid: int = pending_uid
	var cur_gx: int = pending_gx
	var cur_gz: int = pending_gz
	var cur_rot: int = pending_rot

	# 先確認當前格落成或移位
	if cur_mode == "new":
		var placed_uid: int = grid.place_item(cur_gx, cur_gz, "wood_fence", cur_rot, true)
		if placed_uid == -1:
			return false
		_spawn_committed_node(placed_uid, true)
	elif cur_mode == "move":
		var existing: Dictionary = grid.get_item(cur_uid)
		if not existing.is_empty() and (int(existing["gx"]) != cur_gx or int(existing["gz"]) != cur_gz or int(existing["rot"]) != cur_rot):
			if not grid.move_item(cur_uid, cur_gx, cur_gz, cur_rot, true):
				return false
			_sync_node_transform(cur_uid)
		_restore_origin_marker()

	if not grid.can_place(target.x, target.y, "wood_fence", 0):
		cancel_pending(true)
		return false

	var new_uid: int = grid.place_item(target.x, target.y, "wood_fence", 0, true)
	if new_uid == -1:
		cancel_pending(true)
		return false
	_spawn_committed_node(new_uid, true)
	_refresh_all_fences()
	_refresh_lighting_budget()
	# 自動把焦點推進到剛延展出的圍籬，連點 [＋] 就能像畫線一樣拉長
	start_move_existing(new_uid)
	item_committed.emit("wood_fence", false)
	state_changed.emit()
	return true


func confirm_pending() -> bool:
	if not is_editing() or not pending_valid:
		return false
	if pending_mode == "new":
		var uid: int = grid.place_item(pending_gx, pending_gz, pending_item_id, pending_rot, true, pending_height_scale)
		if uid == -1:
			return false
		var placed_id: String = pending_item_id
		_spawn_committed_node(uid, true)
		_refresh_all_fences()
		_refresh_lighting_budget()
		cancel_pending(true)
		item_committed.emit(placed_id, false)
		return true
	elif pending_mode == "move":
		var uid: int = pending_uid
		var moved_id: String = pending_item_id
		var ok: bool = grid.move_item(uid, pending_gx, pending_gz, pending_rot, true, pending_height_scale)
		if not ok:
			return false
		_restore_origin_marker()
		_sync_node_transform(uid)
		if _item_nodes.has(uid):
			var moved_node: BuildingItem = _item_nodes[uid] as BuildingItem
			var moved_size: Vector2i = BuildingCatalog.get_size(moved_id, pending_rot)
			var land_pos: Vector3 = moved_node.position
			moved_node.play_drop_in(func() -> void:
				_spawn_landing_dust(land_pos, moved_size)
				item_landed.emit(moved_id, moved_size)
			)
		cancel_pending(true)
		_refresh_all_fences()
		_refresh_lighting_budget()
		item_committed.emit(moved_id, true)
		return true
	return false


func delete_pending_existing() -> bool:
	if pending_mode != "move" or pending_uid == -1:
		return false
	var uid: int = pending_uid
	var removed_id: String = pending_item_id
	_restore_origin_marker()
	cancel_pending(true)
	if not grid.remove_item(uid, true):
		return false
	if _item_nodes.has(uid):
		var node: Node = _item_nodes[uid]
		_item_nodes.erase(uid)
		if is_instance_valid(node):
			node.queue_free()
	_refresh_all_fences()
	_refresh_shrine_and_flora()
	_refresh_lighting_budget()
	item_removed.emit(removed_id)
	state_changed.emit()
	return true


func cancel_pending(emit_signals: bool = true) -> void:
	_restore_origin_marker()
	pending_mode = "none"
	pending_item_id = ""
	pending_uid = -1
	pending_valid = false
	if _ghost_item != null and is_instance_valid(_ghost_item):
		_ghost_item.queue_free()
	_ghost_item = null
	if _footprint_mesh != null:
		_footprint_mesh.visible = false
	_refresh_all_fences()
	_refresh_shrine_and_flora()
	_refresh_lighting_budget()
	_update_grid_overlay()
	if emit_signals:
		_emit_pending()
		state_changed.emit()


func clear_all_committed() -> bool:
	cancel_pending(false)
	if not grid.clear_all(true):
		return false
	_rebuild_all_nodes()
	_emit_pending()
	state_changed.emit()
	return true


func undo_last() -> bool:
	cancel_pending(false)
	if not grid.undo():
		return false
	_rebuild_all_nodes()
	_emit_pending()
	state_changed.emit()
	return true


func load_layout(items_list: Array, clear_undo: bool = true) -> void:
	cancel_pending(false)
	grid.load_snapshot(items_list, clear_undo)
	_rebuild_all_nodes()
	_emit_pending()
	state_changed.emit()


## 將世界射線命中點換算回島嶼區域格座標（無視島嶼自轉角度，零誤差）
func world_hit_to_cell(world_hit: Vector3) -> Vector2i:
	var local_pos: Vector3 = to_local(world_hit)
	return IslandGrid.local_to_cell(local_pos, grid.grid_size)


## 3D AABB 射線精準點選既有建築：無論建築放在島的最外緣還是高台上，點屋頂或牆面都能 100% 點中！
func pick_building_at_screen(camera: Camera3D, screen_pos: Vector2) -> int:
	if camera == null:
		return -1
	var ray_o_world: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_d_world: Vector3 = camera.project_ray_normal(screen_pos)
	var inv_xform: Transform3D = global_transform.affine_inverse()
	var ray_o: Vector3 = inv_xform * ray_o_world
	var ray_d: Vector3 = (inv_xform.basis * ray_d_world).normalized()

	var best_uid: int = -1
	var best_dist: float = INF
	for uid_var: Variant in grid.items.keys():
		var uid: int = int(uid_var)
		var item: Dictionary = grid.items[uid]
		var item_id: String = str(item["id"])
		var gx: int = int(item["gx"])
		var gz: int = int(item["gz"])
		var rot: int = int(item["rot"])
		var size: Vector2i = BuildingCatalog.get_size(item_id, rot)
		var center: Vector3 = IslandGrid.cell_to_local_center(gx, gz, size, grid.grid_size)
		var base_y: float = terrain.get_footprint_surface_y(gx, gz, size)
		var height: float = 2.1
		if item_id == "watchtower" or item_id == "lighthouse":
			height = 3.4
		elif item_id == "wood_fence":
			height = 0.85
		elif item_id == "lantern_post" or item_id == "torii":
			height = 1.65
		elif item_id == "pine_grove":
			height = 2.0 * float(item.get("height_scale", 1.0))
		var half_w: float = float(size.x) * 0.52
		var half_d: float = float(size.y) * 0.52
		var box := AABB(Vector3(center.x - half_w, base_y, center.z - half_d), Vector3(half_w * 2.0, height, half_d * 2.0))
		var hit_v: Variant = box.intersects_ray(ray_o, ray_d)
		if hit_v != null:
			var dist: float = ray_o.distance_to(hit_v as Vector3)
			if dist < best_dist:
				best_dist = dist
				best_uid = uid
	return best_uid


## 由高往低逐層求交地形高程面，高台上的格子選取零偏移
func screen_to_island_cell(camera: Camera3D, screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {"hit": false, "cell": Vector2i(-1, -1)}
	var ray_o_world: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_d_world: Vector3 = camera.project_ray_normal(screen_pos)
	var inv_xform: Transform3D = global_transform.affine_inverse()
	var ray_o: Vector3 = inv_xform * ray_o_world
	var ray_d: Vector3 = (inv_xform.basis * ray_d_world).normalized()
	if absf(ray_d.y) < 0.0001:
		return {"hit": false, "cell": Vector2i(-1, -1)}

	for elev: int in range(IslandTerrain.MAX_ELEVATION, 0, -1):
		var plane_y: float = float(elev) * IslandTerrain.ELEVATION_STEP
		var t_e: float = (plane_y - ray_o.y) / ray_d.y
		if t_e > 0.0:
			var hit_local: Vector3 = ray_o + ray_d * t_e
			var c_e: Vector2i = IslandGrid.local_to_cell(hit_local, grid.grid_size)
			if IslandGrid.is_in_bounds(c_e, grid.grid_size) and terrain.get_elevation(c_e) >= elev:
				return {"hit": true, "cell": c_e, "world_pos": to_global(hit_local)}

	var t0: float = (0.0 - ray_o.y) / ray_d.y
	if t0 < 0.0:
		return {"hit": false, "cell": Vector2i(-1, -1)}
	var hit0: Vector3 = ray_o + ray_d * t0
	var c0: Vector2i = IslandGrid.local_to_cell(hit0, grid.grid_size)
	return {
		"hit": IslandGrid.is_in_bounds(c0, grid.grid_size),
		"cell": c0,
		"world_pos": to_global(hit0),
	}


func _restore_origin_marker() -> void:
	if _origin_marker_node != null and is_instance_valid(_origin_marker_node):
		_origin_marker_node.set_origin_ghost(false)
	_origin_marker_node = null


func _spawn_ghost() -> void:
	if _ghost_item != null and is_instance_valid(_ghost_item):
		_ghost_item.queue_free()
		_ghost_item = null
	var scene: PackedScene = _get_building_scene(pending_item_id)
	if scene == null or _ghost_root == null:
		return
	_ghost_item = scene.instantiate() as BuildingItem
	_ghost_item.item_id = pending_item_id
	_ghost_item.is_preview = true
	_ghost_root.add_child(_ghost_item)


func _refresh_pending_visual() -> void:
	var ignore_uid: int = pending_uid if pending_mode == "move" else -1
	pending_valid = grid.can_place(pending_gx, pending_gz, pending_item_id, pending_rot, ignore_uid)
	var size: Vector2i = BuildingCatalog.get_size(pending_item_id, pending_rot)
	var center: Vector3 = IslandGrid.cell_to_local_center(pending_gx, pending_gz, size, grid.grid_size)
	var surf_y: float = terrain.get_footprint_surface_y(pending_gx, pending_gz, size)
	center.y = surf_y

	if _ghost_item != null:
		_ghost_item.gx = pending_gx
		_ghost_item.gz = pending_gz
		_ghost_item.rot_step = pending_rot
		_ghost_item.position = center
		_ghost_item.rotation_degrees.y = float(pending_rot) * 90.0
		_ghost_item.set_ghost_tint(true, pending_valid)
		_ghost_item.apply_terrain_adaptation(
			terrain.is_cliff_site(pending_gx, pending_gz, size),
			terrain.needs_foundation_skirt(pending_gx, pending_gz, size)
		)
		if _ghost_item.is_pine:
			_ghost_item.apply_pine_variation(pending_gx, pending_gz, pending_height_scale)
		if _ghost_item.is_fence:
			var c: Vector2i = Vector2i(pending_gx, pending_gz)
			var cn: bool = grid.has_fence_at(c + Vector2i(0, -1), ignore_uid)
			var ce: bool = grid.has_fence_at(c + Vector2i(1, 0), ignore_uid)
			var cs: bool = grid.has_fence_at(c + Vector2i(0, 1), ignore_uid)
			var cw: bool = grid.has_fence_at(c + Vector2i(-1, 0), ignore_uid)
			var gate: bool = grid.is_cottage_front_cell(c + Vector2i(0, -1), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(1, 0), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(0, 1), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(-1, 0), ignore_uid)
			_ghost_item.update_fence_connections(cn, ce, cs, cw, gate)

	if _footprint_mesh != null:
		_footprint_mesh.visible = true
		_footprint_mesh.position = Vector3(center.x, surf_y + 0.035, center.z)
		_footprint_mesh.scale = Vector3(float(size.x) + 0.16, 1.0, float(size.y) + 0.16)
		if _footprint_mat != null:
			_footprint_mat.set_shader_parameter("is_valid", pending_valid)
			_footprint_mat.set_shader_parameter("footprint_size", Vector2(float(size.x), float(size.y)))

	_refresh_all_fences()
	_refresh_shrine_and_flora()
	_refresh_lighting_budget()


func _spawn_committed_node(uid: int, animate: bool) -> void:
	var item: Dictionary = grid.get_item(uid)
	if item.is_empty() or _buildings_root == null:
		return
	var scene: PackedScene = _get_building_scene(str(item["id"]))
	if scene == null:
		return
	var node: BuildingItem = scene.instantiate() as BuildingItem
	node.uid = uid
	node.item_id = str(item["id"])
	_buildings_root.add_child(node)
	_item_nodes[uid] = node
	_sync_node_transform(uid)
	if animate:
		var item_id_str: String = str(item["id"])
		var fp_size: Vector2i = BuildingCatalog.get_size(item_id_str, int(item["rot"]))
		var land_pos: Vector3 = node.position
		node.play_drop_in(func() -> void:
			_spawn_landing_dust(land_pos, fp_size)
			item_landed.emit(item_id_str, fp_size)
		)


func _sync_node_transform(uid: int) -> void:
	if not _item_nodes.has(uid):
		return
	var item: Dictionary = grid.get_item(uid)
	if item.is_empty():
		return
	var node: BuildingItem = _item_nodes[uid] as BuildingItem
	var gx: int = int(item["gx"])
	var gz: int = int(item["gz"])
	var rot: int = int(item["rot"])
	var size: Vector2i = BuildingCatalog.get_size(str(item["id"]), rot)
	node.gx = gx
	node.gz = gz
	node.rot_step = rot
	var pos: Vector3 = IslandGrid.cell_to_local_center(gx, gz, size, grid.grid_size)
	pos.y = terrain.get_footprint_surface_y(gx, gz, size)
	node.position = pos
	node.rotation_degrees.y = float(rot) * 90.0
	node.apply_terrain_adaptation(
		terrain.is_cliff_site(gx, gz, size),
		terrain.needs_foundation_skirt(gx, gz, size)
	)
	if node.is_pine:
		node.apply_pine_variation(gx, gz, float(item.get("height_scale", 1.0)))


func _rebuild_all_nodes() -> void:
	for uid_var: Variant in _item_nodes.keys():
		var node: Node = _item_nodes[uid_var]
		if is_instance_valid(node):
			node.queue_free()
	_item_nodes.clear()
	for uid_var: Variant in grid.items.keys():
		_spawn_committed_node(int(uid_var), false)
	_refresh_all_fences()
	_refresh_shrine_and_flora()
	_refresh_lighting_budget()


func _refresh_all_fences() -> void:
	var ignore_uid: int = pending_uid if pending_mode == "move" else -1
	var pending_fence_cell: Vector2i = Vector2i(-99, -99)
	if is_editing() and pending_item_id == "wood_fence" and pending_valid:
		pending_fence_cell = Vector2i(pending_gx, pending_gz)
	for uid_var: Variant in _item_nodes.keys():
		var uid: int = int(uid_var)
		var node: BuildingItem = _item_nodes[uid] as BuildingItem
		if node == null or not is_instance_valid(node) or not node.is_fence:
			continue
		var c: Vector2i = Vector2i(node.gx, node.gz)
		var cn: bool = grid.has_fence_at(c + Vector2i(0, -1), ignore_uid, pending_fence_cell)
		var ce: bool = grid.has_fence_at(c + Vector2i(1, 0), ignore_uid, pending_fence_cell)
		var cs: bool = grid.has_fence_at(c + Vector2i(0, 1), ignore_uid, pending_fence_cell)
		var cw: bool = grid.has_fence_at(c + Vector2i(-1, 0), ignore_uid, pending_fence_cell)
		var gate: bool = grid.is_cottage_front_cell(c + Vector2i(0, -1), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(1, 0), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(0, 1), ignore_uid) or grid.is_cottage_front_cell(c + Vector2i(-1, 0), ignore_uid)
		node.update_fence_connections(cn, ce, cs, cw, gate)


## 嚴格執行 16 盞真實 OmniLight3D 上限；預覽中的庭院燈享有最高優先權，確保「挪一格」永遠即時照亮鄰牆
func _refresh_lighting_budget() -> void:
	var budget: int = BuildingCatalog.MAX_ACTIVE_OMNI_LIGHTS if night_omni_enabled else 0
	var used: int = 0

	# 1. 預覽中的物件優先取得真實燈光（挪燈時永遠看得見鄰牆受光）
	if _ghost_item != null and is_instance_valid(_ghost_item):
		var ghost_is_emitter: bool = _ghost_item.is_lantern or _ghost_item.is_lighthouse
		var ghost_lamp: float = maxf(_lamp_strength, 0.55) if ghost_is_emitter else _lamp_strength
		var allow_ghost_omni: bool = ghost_is_emitter and used < budget
		_ghost_item.set_lighting_state(ghost_lamp, _window_strength, allow_ghost_omni)
		if allow_ghost_omni and ghost_lamp > 0.02:
			used += 1

	# 2. 已擺放物件按 uid 穩定排序分配剩餘點光源額度
	var uids: Array = _item_nodes.keys()
	uids.sort()
	for uid_var: Variant in uids:
		var uid: int = int(uid_var)
		var node: BuildingItem = _item_nodes[uid] as BuildingItem
		if node == null or not is_instance_valid(node):
			continue
		if pending_mode == "move" and uid == pending_uid:
			node.set_lighting_state(0.0, 0.0, false)
			continue
		var is_emitter: bool = node.is_lantern or node.is_lighthouse
		var allow_omni: bool = is_emitter and (used < budget)
		node.set_lighting_state(_lamp_strength, _window_strength, allow_omni)
		if allow_omni and _lamp_strength > 0.02:
			used += 1
	_active_omni_count = used


# ------------------------------------------------------------------------------
# M2-B 動態微縮地形渲染（水塘 Shader、高低土台、白砂神社參道、自動避讓裝飾植披）
# ------------------------------------------------------------------------------

func _init_terrain_materials() -> void:
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://shaders/cozy_water.gdshader") as Shader
	_water_mat.set_shader_parameter("grid_cells", float(terrain.grid_size))

	_shrine_sand_mat = ShaderMaterial.new()
	_shrine_sand_mat.shader = load("res://shaders/shrine_sand.gdshader") as Shader

	_pond_bed_mat = StandardMaterial3D.new()
	_pond_bed_mat.albedo_color = Color(0.58, 0.52, 0.38)
	_pond_bed_mat.roughness = 0.95

	var cg_mat := ShaderMaterial.new()
	cg_mat.shader = load("res://shaders/cozy_grass.gdshader") as Shader
	cg_mat.set_shader_parameter("grid_cells", float(terrain.grid_size))
	cg_mat.set_shader_parameter("pixels_per_cell", 24.0)
	_cliff_grass_mat = cg_mat

	_cliff_rock_mat = StandardMaterial3D.new()
	_cliff_rock_mat.albedo_texture = load("res://assets/textures/retro/wall_rock.png") as Texture2D
	_cliff_rock_mat.albedo_color = Color(0.75, 0.84, 0.75)
	_cliff_rock_mat.uv1_triplanar = true
	_cliff_rock_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	_cliff_rock_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_cliff_rock_mat.roughness = 0.93




## 以平滑連續高度場網格（每格細分 2×2 頂點）建立真實有機地形＋連續自然水塘面（僅 2 個 Draw Call！）
func _rebuild_terrain_visuals() -> void:
	if _terrain_dyn_root == null:
		return
	for child: Node in _terrain_dyn_root.get_children():
		_terrain_dyn_root.remove_child(child)
		child.queue_free()
	_flora_nodes.clear()
	_patches.clear()
	var side := terrain.grid_size
	if meadow.capacity != side * side:
		meadow.reserve(side * side, AABB(Vector3(-side*0.5-1,-1,-side*0.5-1),Vector3(side+2,6,side+2)))

	_shrine_patches_root = Node3D.new()
	_shrine_patches_root.name = "ShrinePatches"
	_terrain_dyn_root.add_child(_shrine_patches_root)

	var gs: int = terrain.grid_size
	var half: float = float(gs) * 0.5
	if _cliff_grass_mat is ShaderMaterial:
		(_cliff_grass_mat as ShaderMaterial).set_shader_parameter("grid_cells", float(gs))
	if _water_mat != null:
		_water_mat.set_shader_parameter("grid_cells", float(gs))

	# 1. 建立平滑有機高度場網格（每格細分 2×2，相鄰高台與水塘自然柔和過渡成山坡與弧形水岸）
	var subdiv: int = 2
	var verts_per_side: int = gs * subdiv + 1
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(verts_per_side * verts_per_side)
	for vz: int in range(verts_per_side):
		for vx: int in range(verts_per_side):
			var fx: float = float(vx) / float(subdiv)
			var fz: float = float(vz) / float(subdiv)
			heights[vz * verts_per_side + vx] = _sample_smooth_height(fx, fz, gs)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vz: int in range(verts_per_side - 1):
		for vx: int in range(verts_per_side - 1):
			var p00 := _terrain_vertex(vx, vz, verts_per_side, subdiv, half, heights)
			var p10 := _terrain_vertex(vx + 1, vz, verts_per_side, subdiv, half, heights)
			var p01 := _terrain_vertex(vx, vz + 1, verts_per_side, subdiv, half, heights)
			var p11 := _terrain_vertex(vx + 1, vz + 1, verts_per_side, subdiv, half, heights)
			var uv00 := Vector2(float(vx) / float(verts_per_side - 1), float(vz) / float(verts_per_side - 1))
			var uv10 := Vector2(float(vx + 1) / float(verts_per_side - 1), float(vz) / float(verts_per_side - 1))
			var uv01 := Vector2(float(vx) / float(verts_per_side - 1), float(vz + 1) / float(verts_per_side - 1))
			var uv11 := Vector2(float(vx + 1) / float(verts_per_side - 1), float(vz + 1) / float(verts_per_side - 1))
			st.set_uv(uv00); st.add_vertex(p00)
			st.set_uv(uv10); st.add_vertex(p10)
			st.set_uv(uv11); st.add_vertex(p11)
			st.set_uv(uv00); st.add_vertex(p00)
			st.set_uv(uv11); st.add_vertex(p11)
			st.set_uv(uv01); st.add_vertex(p01)

	# 補上四邊外緣的垂直岩壁裙邊，讓高台邊緣自然銜接浮空島木框不破洞
	var skirt_bot: float = -0.36
	for i: int in range(verts_per_side - 1):
		# 北邊 (vz = 0)
		_add_skirt_quad(st,
			_terrain_vertex(i + 1, 0, verts_per_side, subdiv, half, heights),
			_terrain_vertex(i, 0, verts_per_side, subdiv, half, heights),
			skirt_bot)
		# 南邊 (vz = max)
		_add_skirt_quad(st,
			_terrain_vertex(i, verts_per_side - 1, verts_per_side, subdiv, half, heights),
			_terrain_vertex(i + 1, verts_per_side - 1, verts_per_side, subdiv, half, heights),
			skirt_bot)
		# 西邊 (vx = 0)
		_add_skirt_quad(st,
			_terrain_vertex(0, i, verts_per_side, subdiv, half, heights),
			_terrain_vertex(0, i + 1, verts_per_side, subdiv, half, heights),
			skirt_bot)
		# 東邊 (vx = max)
		_add_skirt_quad(st,
			_terrain_vertex(verts_per_side - 1, i + 1, verts_per_side, subdiv, half, heights),
			_terrain_vertex(verts_per_side - 1, i, verts_per_side, subdiv, half, heights),
			skirt_bot)

	st.generate_normals()
	var terrain_mesh: ArrayMesh = st.commit()
	var t_mi := MeshInstance3D.new()
	t_mi.name = "SmoothTerrainMesh"
	t_mi.mesh = terrain_mesh
	t_mi.material_override = _cliff_grass_mat
	_terrain_dyn_root.add_child(t_mi)

	# 2. 一整張連續清澈微縮水面（Y = -0.11）：凡是凹下去的水塘自動現出自然弧形岸線與細環波紋！
	var water_mi := MeshInstance3D.new()
	water_mi.name = "ContinuousWaterPlane"
	var w_plane := PlaneMesh.new()
	w_plane.size = Vector2(float(gs) - 0.08, float(gs) - 0.08)
	water_mi.mesh = w_plane
	water_mi.position = Vector3(0.0, -0.11, 0.0)
	water_mi.material_override = _water_mat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terrain_dyn_root.add_child(water_mi)

	# 3. 自動避讓裝飾植披（小花、碎草、鵝卵石）貼齊真實平滑地表高度
	for gz: int in range(gs):
		for gx: int in range(gs):
			var c := Vector2i(gx, gz)
			var data: Dictionary = terrain.get_cell_data(c)
			var base_type: String = str(data["base_type"])
			var flora: String = str(data["flora"])
			if base_type == "water" and gz > 0 and terrain.get_elevation(c + Vector2i.UP) >= 2:
				var height := terrain.get_surface_y(c + Vector2i.UP) + 0.04
				var fall := preload("res://scenes/cascade.tscn").instantiate() as MeshInstance3D
				fall.position = IslandGrid.cell_to_local_center(gx, gz, Vector2i.ONE, gs) + Vector3(0, (height - 0.11)*0.5, -0.41)
				fall.rotation.x = -atan2(1.1, height + 0.11)
				fall.scale = Vector3(1.0, Vector2(1.1, height + 0.11).length(), 1.0)
				_terrain_dyn_root.add_child(fall)
			if flora != "none" and base_type != "water":
				var center: Vector3 = IslandGrid.cell_to_local_center(gx, gz, Vector2i.ONE, gs)
				var sy: float = _sample_smooth_height(float(gx) + 0.5, float(gz) + 0.5, gs)
				if flora == "flower" or flora == "tuft":
					center.y = maxf(0.0, sy)
					_patches[c] = [center,3 if flora == "tuft" else (0 if gx % 4 else 2)]
					continue
				var f_node: Node3D = _make_flora_prop(flora, gx, gz)
				f_node.position = Vector3(center.x, maxf(0.0, sy), center.z)
				_terrain_dyn_root.add_child(f_node)
				_flora_nodes[c] = f_node

	_refresh_shrine_and_flora()


func _terrain_vertex(vx: int, vz: int, stride: int, subdiv: int, half: float, heights: PackedFloat32Array) -> Vector3:
	var x: float = -half + float(vx) / float(subdiv)
	var z: float = -half + float(vz) / float(subdiv)
	var y: float = heights[vz * stride + vx]
	return Vector3(x, y, z)


func _add_skirt_quad(st: SurfaceTool, a: Vector3, b: Vector3, bot_y: float) -> void:
	var a_bot := Vector3(a.x, bot_y, a.z)
	var b_bot := Vector3(b.x, bot_y, b.z)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b_bot)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b_bot)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(a_bot)


## 對格點周圍做 2×2 鄰域加權平滑：格中心保持平穩好放建築，格與格交界處柔和斜坡過渡，水塘自然下凹！
func _sample_smooth_height(fx: float, fz: float, gs: int) -> float:
	var total_w: float = 0.0
	var total_h: float = 0.0
	var min_gx: int = clampi(int(floor(fx - 0.55)), 0, gs - 1)
	var max_gx: int = clampi(int(floor(fx + 0.55)), 0, gs - 1)
	var min_gz: int = clampi(int(floor(fz - 0.55)), 0, gs - 1)
	var max_gz: int = clampi(int(floor(fz + 0.55)), 0, gs - 1)
	for gz: int in range(min_gz, max_gz + 1):
		for gx: int in range(min_gx, max_gx + 1):
			var cx: float = float(gx) + 0.5
			var cz: float = float(gz) + 0.5
			var dx: float = absf(fx - cx)
			var dz: float = absf(fz - cz)
			var w: float = maxf(0.0, 1.0 - dx) * maxf(0.0, 1.0 - dz)
			if w <= 0.0001:
				continue
			# 提高格心權重讓每格中央平台足夠平整，同時交界處平滑成有機山坡
			w = pow(w, 1.35)
			var c := Vector2i(gx, gz)
			var cell_h: float = -0.38 if terrain.is_water(c) else float(terrain.get_elevation(c)) * IslandTerrain.ELEVATION_STEP
			total_h += cell_h * w
			total_w += w
	if total_w <= 0.0001:
		return 0.0
	return total_h / total_w


func _make_flora_prop(kind: String, gx: int, gz: int) -> Node3D:
	var holder := Node3D.new()
	var h: int = posmod(gx * 37 + gz * 91, 100)
	var ox: float = (float(h % 9) - 4.0) * 0.055
	var oz: float = (float((h / 9) % 9) - 4.0) * 0.055
	if kind == "tree":
		var tree_scene: PackedScene = TREE_1_SCENE if h % 2 == 0 else TREE_5_SCENE
		var tree := tree_scene.instantiate() as Node3D
		if tree != null:
			tree.scale = Vector3.ONE * (0.36 + float(h % 5) * 0.055)
			if gx == 9 and gz == 5:
				tree.position.x -= 0.6
			tree.rotation_degrees.y = float(h * 13)
			for mesh: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
				if mesh.mesh.get_surface_count() < 2:
					continue
				var blossom := h % 7 == 0 or (gx == 9 and gz == 5)
				var tint := Color.WHITE if blossom else (Color("296254") if h % 3 == 0 else Color("407157"))
				var key := [tree_scene, tint]
				if not _canopies.has(key):
					var canopy := mesh.mesh.surface_get_material(1).duplicate() as StandardMaterial3D
					if blossom:
						var petals := ShaderMaterial.new()
						petals.shader = preload("res://shaders/blossom.gdshader")
						petals.set_shader_parameter("leaves", canopy.albedo_texture)
						_canopies[key] = petals
					else:
						canopy.albedo_color = tint
						_canopies[key] = canopy
				mesh.set_surface_override_material(1, _canopies[key])
			holder.add_child(tree)
	else:
		var peb := preload("res://assets/models/forest/stones.glb").instantiate() as Node3D
		peb.scale = Vector3.ONE * (0.58 + 0.11 * (h % 5))
		if terrain.get_elevation(Vector2i(gx,gz)) >= 2 and terrain.get_elevation(Vector2i(gx,gz+1)) == 0:
			peb.scale = Vector3(1.65, 2.4 + 0.22 * (h % 4), 1.72)
			peb.position = Vector3(ox, -1.22, 0.45)
		else:
			peb.position = Vector3(ox, -0.02, oz)
		for rock: MeshInstance3D in peb.find_children("*", "MeshInstance3D", true, false):
			rock.material_override = _cliff_rock_mat
		peb.rotation_degrees.y = float(h * 3)
		holder.add_child(peb)
	return holder


## 重算神社／鳥居自動鋪設的白砂參道，並隱藏被建築或參道蓋住的裝飾植披
func _refresh_shrine_and_flora() -> void:
	var all_items: Array[Dictionary] = grid.export_snapshot()
	if is_editing() and pending_valid and (pending_item_id == "shrine" or pending_item_id == "torii"):
		all_items.append({
			"id": pending_item_id,
			"gx": pending_gx,
			"gz": pending_gz,
			"rot": pending_rot,
		})
	terrain.recompute_shrine_grounds(all_items)
	# One texel per cell. Linear filtering softens the edge at the foundation.
	var mask := Image.create(grid.grid_size, grid.grid_size, false, Image.FORMAT_R8)
	for item in all_items:
		var extent := BuildingCatalog.get_size(item.id, item.rot)
		mask.fill_rect(Rect2i(Vector2i(item.gx, item.gz), extent), Color.WHITE)
	if _ground_contact == null or _ground_contact.get_width() != grid.grid_size:
		_ground_contact = ImageTexture.create_from_image(mask)
		_cliff_grass_mat.set_shader_parameter("ground_contact", _ground_contact)
	else:
		_ground_contact.update(mask)

	if _shrine_patches_root != null and is_instance_valid(_shrine_patches_root):
		for child: Node in _shrine_patches_root.get_children():
			child.queue_free()
		var patch_mesh := BoxMesh.new()
		patch_mesh.size = Vector3(1.01, 0.06, 1.01)
		for cell_var: Variant in terrain.shrine_ground.keys():
			var cell: Vector2i = cell_var
			var center: Vector3 = IslandGrid.cell_to_local_center(cell.x, cell.y, Vector2i.ONE, terrain.grid_size)
			var sy: float = terrain.get_surface_y(cell)
			var stepped := false
			for direction: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := cell + direction
				if not terrain.is_shrine_ground(next) or terrain.get_elevation(next) >= terrain.get_elevation(cell):
					continue
				var rise := sy - terrain.get_surface_y(next)
				for j in 4:
					var offset := float(j) / 4.0
					var slab := preload("res://assets/models/retro/floor-steps.glb").instantiate() as Node3D
					slab.position = center + Vector3(direction.x * offset, sy - rise * offset - 0.11, direction.y * offset)
					slab.scale = Vector3(0.91, 1.0, 0.29) if direction.x == 0 else Vector3(0.29, 1.0, 0.91)
					_shrine_patches_root.add_child(slab)
				stepped = true
			if stepped and terrain.is_shrine_ground(cell + Vector2i.UP) and terrain.get_elevation(cell + Vector2i.UP) > terrain.get_elevation(cell):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = patch_mesh
			mi.position = Vector3(center.x, sy + 0.015, center.z)
			mi.material_override = _shrine_sand_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_shrine_patches_root.add_child(mi)

	# 裝飾植披自動避讓：有建築或有神社白砂參道就隱藏，清空後自動長回
	for key: Vector2i in meadow.cells.keys():
		if not _patches.has(key) or grid.get_uid_at(key) != -1 or terrain.is_shrine_ground(key):
			meadow.erase_cell(key)
	for key: Vector2i in _patches:
		if grid.get_uid_at(key) == -1 and not terrain.is_shrine_ground(key):
			meadow.set_cell(key, _patches[key][0], _patches[key][1])
	for cell_var: Variant in _flora_nodes.keys():
		var cell: Vector2i = cell_var
		var fnode: Node3D = _flora_nodes[cell] as Node3D
		if fnode == null or not is_instance_valid(fnode):
			continue
		var occupied: bool = (grid.get_uid_at(cell) != -1) or terrain.is_shrine_ground(cell)
		fnode.visible = not occupied


func is_flora_visible_at(cell: Vector2i) -> bool:
	if meadow.cells.has(cell):
		return true
	if not _flora_nodes.has(cell):
		return false
	var fnode: Node3D = _flora_nodes[cell] as Node3D
	return fnode != null and is_instance_valid(fnode) and fnode.visible


func get_dust_burst_count() -> int:
	return _dust_burst_count


## /game-feel：建築物從上往下落地瞬間，於腳底四周噴出一圈柔和暖灰白「塵土飛揚」3D 粒子
func _spawn_landing_dust(local_pos: Vector3, footprint_size: Vector2i, water := false) -> void:
	if _buildings_root == null or UiAnim.motion_scale == 0.0:
		return
	_dust_burst_count += 1
	var is_large: bool = (footprint_size.x * footprint_size.y) >= 4
	var dust := preload("res://scenes/landing_dust.tscn").instantiate() as GPUParticles3D
	dust.position = local_pos + Vector3.UP * 0.08
	if water:
		var spray := dust.process_material as ParticleProcessMaterial
		spray.color = Color(0.42, 0.88, 1.0)
		spray.spread = 38.0
		spray.initial_velocity_max = 1.28
		spray.radial_velocity_max = 0.85
	if is_large:
		dust.amount = 34
		var proc := dust.process_material as ParticleProcessMaterial
		proc.emission_ring_radius = 0.92
		proc.emission_ring_inner_radius = 0.55
		proc.radial_velocity_min = 0.72
		proc.radial_velocity_max = 1.55
		proc.scale_min = 0.45
		proc.scale_max = 0.86
	_buildings_root.add_child(dust)
	dust.emitting = true

	var weak_dust: WeakRef = weakref(dust)
	get_tree().create_timer(0.75, true, false, true).timeout.connect(func() -> void:
		var ref_node: Node = weak_dust.get_ref() as Node
		if ref_node != null and is_instance_valid(ref_node):
			ref_node.queue_free()
	)


func _update_grid_overlay() -> void:
	if _grid_overlay_mat == null:
		return
	var target_opacity: float = 1.0 if (is_editing() or is_sculpting() or always_show_grid) else 0.0
	_grid_overlay_mat.set_shader_parameter("opacity", target_opacity)


func _get_building_scene(item_id: String) -> PackedScene:
	if _scene_cache.has(item_id):
		return _scene_cache[item_id] as PackedScene
	var def: Dictionary = BuildingCatalog.get_def(item_id)
	if def.is_empty():
		return null
	var packed: PackedScene = load(str(def["scene"])) as PackedScene
	if packed != null:
		_scene_cache[item_id] = packed
	return packed


func _emit_pending() -> void:
	var def: Dictionary = BuildingCatalog.get_def(pending_item_id)
	var info: Dictionary = {
		"mode": pending_mode,
		"id": pending_item_id,
		"name": str(def.get("name", "")),
		"gx": pending_gx,
		"gz": pending_gz,
		"rot": pending_rot,
		"height_scale": pending_height_scale,
		"valid": pending_valid,
	}
	pending_changed.emit(is_editing(), info)
