class_name CollectionBook
extends Node

## Permanent progression for the small landscape-composition collection.
##
## The book only evaluates committed snapshots supplied by Main.  It never
## observes preview nodes, which keeps cancellation and pending saves free of
## accidental rewards.  IDs are stable strings so the same collection works
## after an island expansion or on a later island.

signal discovered(entry_id: StringName, reward: int)
signal balance_changed(balance: int)

const EXPANSION_COST: int = 4

const ENTRIES: Array[Dictionary] = [
	{
		"id": "warm_arrival",
		"title": "暖燈迎客",
		"teaser": "讓回家的路，在暮色裡留一點暖光。",
		"hint": "局部提示：暖木小舍門前，留一盞庭院暖燈。",
		"condition": "暖木小舍與庭院暖燈相鄰，暖燈位在小舍正門前。",
		"reward": 4,
	},
	{
		"id": "hilltop_watch",
		"title": "山丘守望",
		"teaser": "高處有風，也要有一雙安靜看島的眼睛。",
		"hint": "局部提示：把石磚望樓放上高地，讓翠綠松木靠近它。",
		"condition": "石磚望樓至少在一階高地，並與一株翠綠松木相鄰。",
		"reward": 2,
	},
	{
		"id": "river_guest",
		"title": "溪畔來客",
		"teaser": "水聲旁的一角，適合留給遠道而來的人。",
		"hint": "局部提示：涼亭與燈塔都靠近水邊。",
		"condition": "溪畔涼亭與懸崖燈塔同時存在，且其中一者鄰接水塘。",
		"reward": 3,
	},
	{
		"id": "first_expansion_goal",
		"title": "向外擴島",
		"teaser": "把收藏的景觀資源，換成一片可以慢慢長大的新土地。",
		"hint": "成長目標：景觀資源達 4 點後，在「島嶼」選單擴島。島邊長會增加 4 格。",
		"condition": "完成一次擴島，島邊長增加 4 格。",
		"reward": 0,
		"static_goal": true,
	},
]

var discovered_ids: Array[String] = []
var balance: int = 0
var _discovered_lookup: Dictionary = {}


func reset_progress() -> void:
	discovered_ids.clear()
	_discovered_lookup.clear()
	balance = 0


func get_entries() -> Array[Dictionary]:
	return ENTRIES.duplicate(true)


func get_entry(entry_id: String) -> Dictionary:
	for entry: Dictionary in ENTRIES:
		if str(entry.get("id", "")) == entry_id:
			return entry
	return {}


func has_discovered(entry_id: String) -> bool:
	return _discovered_lookup.has(entry_id)


func can_afford(cost: int) -> bool:
	return cost >= 0 and balance >= cost


func spend(cost: int) -> bool:
	if cost < 0 or balance < cost:
		return false
	balance -= cost
	balance_changed.emit(balance)
	return true


## Load only the collection block.  Unknown IDs are ignored so a newer save
## can still be opened by an older build without corrupting known progress.
func load_progress(data: Dictionary) -> void:
	reset_progress()
	if data.is_empty():
		balance_changed.emit(balance)
		return
	var known: Dictionary = {}
	for entry: Dictionary in ENTRIES:
		known[str(entry["id"])] = true
	var ids: Variant = data.get("discovered_ids", [])
	if ids is Array:
		for raw_id: Variant in ids:
			var entry_id: String = str(raw_id)
			if known.has(entry_id) and not _discovered_lookup.has(entry_id):
				discovered_ids.append(entry_id)
				_discovered_lookup[entry_id] = true
	balance = maxi(0, int(data.get("balance", 0)))
	balance_changed.emit(balance)


func export_progress() -> Dictionary:
	return {
		"discovered_ids": discovered_ids.duplicate(),
		"balance": balance,
	}


## Compare a committed layout against every undiscovered entry.  A reward is
## awarded exactly once per stable ID; removing, undoing, or moving objects
## later cannot revoke it.
func reconcile_layout(items: Array, terrain: IslandTerrain) -> Array[StringName]:
	var newly_found: Array[StringName] = []
	for entry: Dictionary in ENTRIES:
		var entry_id: String = str(entry["id"])
		if _discovered_lookup.has(entry_id):
			continue
		if not _matches_entry(entry_id, items, terrain):
			continue
		var reward: int = maxi(0, int(entry.get("reward", 0)))
		discovered_ids.append(entry_id)
		_discovered_lookup[entry_id] = true
		balance += reward
		var typed_id := StringName(entry_id)
		newly_found.append(typed_id)
		discovered.emit(typed_id, reward)
		balance_changed.emit(balance)
	return newly_found


func _matches_entry(entry_id: String, items: Array, terrain: IslandTerrain) -> bool:
	if entry_id == "first_expansion_goal":
		return false
	match entry_id:
		"warm_arrival":
			return _matches_warm_arrival(items)
		"hilltop_watch":
			return _matches_hilltop_watch(items, terrain)
		"river_guest":
			return _matches_river_guest(items, terrain)
	return false


func _matches_warm_arrival(items: Array) -> bool:
	for cottage: Dictionary in _items_with_id(items, "cottage"):
		var front_cells: Array[Vector2i] = _front_cells(cottage)
		for lantern: Dictionary in _items_with_id(items, "lantern_post"):
			var lantern_cell := Vector2i(int(lantern.get("gx", -1)), int(lantern.get("gz", -1)))
			if front_cells.has(lantern_cell):
				return true
	return false


func _matches_hilltop_watch(items: Array, terrain: IslandTerrain) -> bool:
	if terrain == null:
		return false
	for tower: Dictionary in _items_with_id(items, "watchtower"):
		var tower_cells := _footprint_cells(tower)
		var on_high_ground := false
		for cell: Vector2i in tower_cells:
			if terrain.get_elevation(cell) >= 1:
				on_high_ground = true
				break
		if not on_high_ground:
			continue
		for pine: Dictionary in _items_with_id(items, "pine_grove"):
			if _footprints_touch(tower, pine):
				return true
	return false


func _matches_river_guest(items: Array, terrain: IslandTerrain) -> bool:
	if terrain == null:
		return false
	var pavilions := _items_with_id(items, "garden_pavilion")
	var lighthouses := _items_with_id(items, "lighthouse")
	if pavilions.is_empty() or lighthouses.is_empty():
		return false
	var pavilion_near_water := false
	for pavilion: Dictionary in pavilions:
		if _item_touches_water(pavilion, terrain):
			pavilion_near_water = true
			break
	if not pavilion_near_water:
		return false
	for lighthouse: Dictionary in lighthouses:
		if _item_touches_water(lighthouse, terrain):
			return true
	return false


func _item_touches_water(item: Dictionary, terrain: IslandTerrain) -> bool:
	for cell: Vector2i in _footprint_cells(item):
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if terrain.is_water(cell + direction):
				return true
	return false


func _items_with_id(items: Array, item_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw: Variant in items:
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == item_id:
			result.append(raw)
	return result


func _footprint_cells(item: Dictionary) -> Array[Vector2i]:
	return IslandGrid.get_footprint_cells(
		int(item.get("gx", -1)),
		int(item.get("gz", -1)),
		str(item.get("id", "")),
		int(item.get("rot", 0))
	)


func _front_cells(cottage: Dictionary) -> Array[Vector2i]:
	var gx := int(cottage.get("gx", -1))
	var gz := int(cottage.get("gz", -1))
	var rot := posmod(int(cottage.get("rot", 0)), 4)
	match rot:
		0:
			return [Vector2i(gx, gz + 2), Vector2i(gx + 1, gz + 2)]
		1:
			return [Vector2i(gx + 2, gz), Vector2i(gx + 2, gz + 1)]
		2:
			return [Vector2i(gx, gz - 1), Vector2i(gx + 1, gz - 1)]
		3:
			return [Vector2i(gx - 1, gz), Vector2i(gx - 1, gz + 1)]
	return []


func _footprints_touch(first: Dictionary, second: Dictionary) -> bool:
	var second_cells: Dictionary = {}
	for cell: Vector2i in _footprint_cells(second):
		second_cells[cell] = true
	for cell: Vector2i in _footprint_cells(first):
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if second_cells.has(cell + direction):
				return true
	return false
