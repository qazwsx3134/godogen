class_name IslandGrid
extends RefCounted

const GRID_SIZE: int = 12
const CELL_SIZE: float = 1.0
const MAX_UNDO_STEPS: int = 10

var grid_size: int = 12
## uid -> {uid, id, gx, gz, rot, height_scale}
var items: Dictionary = {}
## Vector2i(gx, gz) -> uid
var _cells: Dictionary = {}
var _next_uid: int = 1
var _undo_stack: Array[Array] = []
var terrain: IslandTerrain = null


static func local_to_cell(local_pos: Vector3, size_grid: int = GRID_SIZE) -> Vector2i:
	var half: float = float(size_grid) * CELL_SIZE * 0.5
	var gx: int = int(floor((local_pos.x + half) / CELL_SIZE))
	var gz: int = int(floor((local_pos.z + half) / CELL_SIZE))
	return Vector2i(gx, gz)


static func clamp_origin_for_size(cell: Vector2i, size: Vector2i, size_grid: int = GRID_SIZE) -> Vector2i:
	var cx: int = clampi(cell.x, 0, size_grid - size.x)
	var cz: int = clampi(cell.y, 0, size_grid - size.y)
	return Vector2i(cx, cz)


static func cell_to_local_center(gx: int, gz: int, size: Vector2i = Vector2i.ONE, size_grid: int = GRID_SIZE) -> Vector3:
	var half: float = float(size_grid) * CELL_SIZE * 0.5
	var x: float = -half + (float(gx) + float(size.x) * 0.5) * CELL_SIZE
	var z: float = -half + (float(gz) + float(size.y) * 0.5) * CELL_SIZE
	return Vector3(x, 0.0, z)


static func get_footprint_cells(gx: int, gz: int, item_id: String, rot_step: int) -> Array[Vector2i]:
	var size: Vector2i = BuildingCatalog.get_size(item_id, rot_step)
	var result: Array[Vector2i] = []
	for dz: int in range(size.y):
		for dx: int in range(size.x):
			result.append(Vector2i(gx + dx, gz + dz))
	return result


static func is_in_bounds(cell: Vector2i, size_grid: int = GRID_SIZE) -> bool:
	return cell.x >= 0 and cell.x < size_grid and cell.y >= 0 and cell.y < size_grid


func shift_all_items(delta: int) -> void:
	if delta == 0:
		return
	_cells.clear()
	for uid_var: Variant in items.keys():
		var uid: int = int(uid_var)
		var item: Dictionary = items[uid]
		item["gx"] = int(item["gx"]) + delta
		item["gz"] = int(item["gz"]) + delta
		for cell: Vector2i in get_footprint_cells(int(item["gx"]), int(item["gz"]), str(item["id"]), int(item["rot"])):
			_cells[cell] = uid


func can_place(gx: int, gz: int, item_id: String, rot_step: int, ignore_uid: int = -1) -> bool:
	return get_conflict_cells(gx, gz, item_id, rot_step, ignore_uid).is_empty()


func get_conflict_cells(gx: int, gz: int, item_id: String, rot_step: int, ignore_uid: int = -1) -> Array[Vector2i]:
	var conflicts: Array[Vector2i] = []
	for cell: Vector2i in get_footprint_cells(gx, gz, item_id, rot_step):
		if not is_in_bounds(cell, grid_size):
			conflicts.append(cell)
		elif terrain != null and terrain.is_water(cell):
			conflicts.append(cell)
		elif _cells.has(cell) and int(_cells[cell]) != ignore_uid:
			conflicts.append(cell)
	return conflicts


func get_uid_at(cell: Vector2i) -> int:
	if _cells.has(cell):
		return int(_cells[cell])
	return -1


func get_item(uid: int) -> Dictionary:
	if items.has(uid):
		return items[uid]
	return {}


func has_fence_at(cell: Vector2i, ignore_uid: int = -1, pending_fence_cell: Vector2i = Vector2i(-99, -99)) -> bool:
	if cell == pending_fence_cell:
		return true
	var uid: int = get_uid_at(cell)
	if uid == -1 or uid == ignore_uid:
		return false
	var item: Dictionary = items[uid]
	return str(item["id"]) == "wood_fence"


## 檢查該格是否緊鄰小屋正面門口（用來決定圍籬端點是否立圓柱門框）
func is_cottage_front_cell(cell: Vector2i, ignore_uid: int = -1) -> bool:
	for uid_var: Variant in items.keys():
		var uid: int = int(uid_var)
		if uid == ignore_uid:
			continue
		var item: Dictionary = items[uid]
		if str(item["id"]) != "cottage":
			continue
		var gx: int = int(item["gx"])
		var gz: int = int(item["gz"])
		var rot: int = posmod(int(item["rot"]), 4)
		# rot 0: 正面朝 +Z (gz+2); rot 1: 朝 +X (gx+2); rot 2: 朝 -Z (gz-1); rot 3: 朝 -X (gx-1)
		match rot:
			0:
				if cell.y == gz + 2 and (cell.x == gx or cell.x == gx + 1):
					return true
			1:
				if cell.x == gx + 2 and (cell.y == gz or cell.y == gz + 1):
					return true
			2:
				if cell.y == gz - 1 and (cell.x == gx or cell.x == gx + 1):
					return true
			3:
				if cell.x == gx - 1 and (cell.y == gz or cell.y == gz + 1):
					return true
	return false


func place_item(gx: int, gz: int, item_id: String, rot_step: int, record_undo: bool = true, height_scale: float = 1.0) -> int:
	if not can_place(gx, gz, item_id, rot_step):
		return -1
	if record_undo:
		_push_undo()
	var uid: int = _next_uid
	_next_uid += 1
	var clean_rot: int = posmod(rot_step, 4)
	var clean_h: float = snappedf(clampf(height_scale, 0.6, 2.2), 0.05)
	items[uid] = {
		"uid": uid,
		"id": item_id,
		"gx": gx,
		"gz": gz,
		"rot": clean_rot,
		"height_scale": clean_h,
	}
	for cell: Vector2i in get_footprint_cells(gx, gz, item_id, clean_rot):
		_cells[cell] = uid
	return uid


func move_item(uid: int, gx: int, gz: int, rot_step: int, record_undo: bool = true, height_scale: float = -1.0) -> bool:
	if not items.has(uid):
		return false
	var item: Dictionary = items[uid]
	var item_id: String = str(item["id"])
	var clean_rot: int = posmod(rot_step, 4)
	var prev_h: float = float(item.get("height_scale", 1.0))
	var clean_h: float = prev_h if height_scale <= 0.0 else snappedf(clampf(height_scale, 0.6, 2.2), 0.05)
	if not can_place(gx, gz, item_id, clean_rot, uid):
		return false
	if int(item["gx"]) == gx and int(item["gz"]) == gz and int(item["rot"]) == clean_rot and is_equal_approx(prev_h, clean_h):
		return true
	if record_undo:
		_push_undo()
	_clear_cells_for(uid)
	item["gx"] = gx
	item["gz"] = gz
	item["rot"] = clean_rot
	item["height_scale"] = clean_h
	for cell: Vector2i in get_footprint_cells(gx, gz, item_id, clean_rot):
		_cells[cell] = uid
	return true


## 回傳圍籬在 (gx, gz) 四個方向可延長的空位 [{dir: Vector2i, cell: Vector2i, key: String}]
func get_fence_extend_cells(gx: int, gz: int, ignore_uid: int = -1) -> Array[Dictionary]:
	var dirs: Array[Array] = [
		["N", Vector2i(0, -1)],
		["E", Vector2i(1, 0)],
		["S", Vector2i(0, 1)],
		["W", Vector2i(-1, 0)],
	]
	var out: Array[Dictionary] = []
	for entry: Array in dirs:
		var d: Vector2i = entry[1]
		var target: Vector2i = Vector2i(gx + d.x, gz + d.y)
		if can_place(target.x, target.y, "wood_fence", 0, ignore_uid):
			out.append({"key": str(entry[0]), "dir": d, "cell": target})
	return out


func remove_item(uid: int, record_undo: bool = true) -> bool:
	if not items.has(uid):
		return false
	if record_undo:
		_push_undo()
	_clear_cells_for(uid)
	items.erase(uid)
	return true


func clear_all(record_undo: bool = true) -> bool:
	if items.is_empty():
		return false
	if record_undo:
		_push_undo()
	items.clear()
	_cells.clear()
	return true


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func undo_count() -> int:
	return _undo_stack.size()


func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	var snapshot: Array = _undo_stack.pop_back()
	load_snapshot(snapshot, false)
	return true


func export_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var uids: Array = items.keys()
	uids.sort()
	for uid_var: Variant in uids:
		var item: Dictionary = items[int(uid_var)]
		var entry: Dictionary = {
			"uid": int(item["uid"]),
			"id": str(item["id"]),
			"gx": int(item["gx"]),
			"gz": int(item["gz"]),
			"rot": int(item["rot"]),
		}
		var h: float = float(item.get("height_scale", 1.0))
		if not is_equal_approx(h, 1.0):
			entry["height_scale"] = snappedf(h, 0.05)
		out.append(entry)
	return out


func load_snapshot(list: Array, clear_undo: bool = true) -> void:
	items.clear()
	_cells.clear()
	if clear_undo:
		_undo_stack.clear()
	var max_uid: int = 0
	for raw: Variant in list:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		var item_id: String = str(d.get("id", ""))
		if BuildingCatalog.get_def(item_id).is_empty():
			continue
		var gx: int = int(d.get("gx", 0))
		var gz: int = int(d.get("gz", 0))
		var rot: int = posmod(int(d.get("rot", 0)), 4)
		var h: float = snappedf(clampf(float(d.get("height_scale", 1.0)), 0.6, 2.2), 0.05)
		if not can_place(gx, gz, item_id, rot):
			continue
		var uid: int = int(d.get("uid", 0))
		if uid <= 0 or items.has(uid):
			uid = max_uid + 1
		max_uid = maxi(max_uid, uid)
		items[uid] = {
			"uid": uid,
			"id": item_id,
			"gx": gx,
			"gz": gz,
			"rot": rot,
			"height_scale": h,
		}
		for cell: Vector2i in get_footprint_cells(gx, gz, item_id, rot):
			_cells[cell] = uid
	_next_uid = max_uid + 1


func _clear_cells_for(uid: int) -> void:
	var to_erase: Array[Vector2i] = []
	for cell_var: Variant in _cells.keys():
		if int(_cells[cell_var]) == uid:
			to_erase.append(cell_var)
	for cell: Vector2i in to_erase:
		_cells.erase(cell)


func _push_undo() -> void:
	_undo_stack.append(export_snapshot())
	while _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()
