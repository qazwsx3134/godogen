class_name IslandTerrain
extends RefCounted

const MIN_GRID_SIZE: int = 12
const GARDEN_SIZE := 24
const STARTER_GRID_SIZE := 40
const MAX_GRID_SIZE: int = 48
const EXPAND_STEP: int = 4
const ELEVATION_STEP: float = 0.55
const MAX_ELEVATION: int = 3

var grid_size: int = STARTER_GRID_SIZE
var terrain_seed: int = 20261211

## Vector2i(gx, gz) -> {base_type: "grass"|"water"|"cliff", elevation: 0..3, flora: "none"|"flower"|"tuft"|"pebble"|"tree"}
var cells: Dictionary = {}
## Vector2i(gx, gz) -> true（由盤面上的神社／鳥居自動鋪設的白砂石板參道）
var shrine_ground: Dictionary = {}


func _init(seed_value: int = 20261211, size: int = STARTER_GRID_SIZE) -> void:
	generate(seed_value, size)


func get_half_extent() -> float:
	return float(grid_size) * 0.5


func generate(seed_value: int, size: int = STARTER_GRID_SIZE) -> void:
	terrain_seed = seed_value
	grid_size = clampi(size, MIN_GRID_SIZE, MAX_GRID_SIZE)
	cells.clear()
	shrine_ground.clear()

	var height_noise := FastNoiseLite.new()
	height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	height_noise.seed = seed_value
	height_noise.frequency = 0.14

	var moisture_noise := FastNoiseLite.new()
	moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	moisture_noise.seed = seed_value ^ 0x51F2A3
	moisture_noise.frequency = 0.22

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# 水塘偏向東南／西南一側（刻意避開正中央 4x4 區，讓玩家開局正中間能輕鬆蓋主屋）
	var pond_x: float = float(grid_size) * rng.randf_range(0.62, 0.78)
	var pond_z: float = float(grid_size) * rng.randf_range(0.62, 0.78)
	var pond_center := Vector2(pond_x, pond_z)
	var cliff_center := Vector2(1.6, 1.6)

	var water_count: int = 0
	var cliff_count: int = 0

	for gz: int in range(grid_size):
		for gx: int in range(grid_size):
			var c := Vector2i(gx, gz)
			var data: Dictionary = _sample_generated_cell(gx, gz, pond_center, cliff_center, height_noise, moisture_noise, rng)
			if str(data["base_type"]) == "water":
				water_count += 1
			elif int(data["elevation"]) > 0:
				cliff_count += 1
			cells[c] = data

	if water_count < 4:
		var wx: int = grid_size - 4
		var wz: int = grid_size - 4
		for c_w: Vector2i in [Vector2i(wx, wz), Vector2i(wx + 1, wz), Vector2i(wx, wz + 1), Vector2i(wx + 1, wz + 1)]:
			cells[c_w] = {"base_type": "water", "elevation": 0, "flora": "none"}
	if cliff_count < 4:
		for c_h: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 0)]:
			cells[c_h] = {"base_type": "cliff", "elevation": 1, "flora": "tuft"}
		cells[Vector2i(0, 0)]["elevation"] = 2
	# A new island starts with a quiet, level heart where the first home can fit.
	# Older 12–20 cell saves keep their original terrain shape when loaded.
	if grid_size >= GARDEN_SIZE:
		var clear_size: int = 8
		var clear_start: int = (grid_size - clear_size) / 2
		for gz_clear: int in range(clear_start, clear_start + clear_size):
			for gx_clear: int in range(clear_start, clear_start + clear_size):
				cells[Vector2i(gx_clear, gz_clear)] = {
					"base_type": "grass",
					"elevation": 0,
					"flora": "none",
				}


func _sample_generated_cell(gx: int, gz: int, pond_center: Vector2, cliff_center: Vector2,
		height_noise: FastNoiseLite, moisture_noise: FastNoiseLite, rng: RandomNumberGenerator) -> Dictionary:
	var p := Vector2(float(gx) + 0.5, float(gz) + 0.5)
	var n: float = height_noise.get_noise_2d(float(gx), float(gz))
	var m: float = moisture_noise.get_noise_2d(float(gx), float(gz))

	var dist_pond: float = p.distance_to(pond_center) + n * 0.95
	var dist_cliff: float = p.distance_to(cliff_center) - n * 1.15
	var is_border: bool = (gx == 0 or gx == grid_size - 1 or gz == 0 or gz == grid_size - 1)

	var base_type: String = "grass"
	var elev: int = 0
	if not is_border and dist_pond < 2.15:
		base_type = "water"
		elev = 0
	elif dist_cliff < 3.4:
		base_type = "cliff"
		elev = 2 if dist_cliff < 2.0 else 1
	elif n > 0.38 and p.distance_to(pond_center) > 3.2:
		base_type = "cliff"
		elev = 1

	var flora: String = "none"
	if base_type != "water":
		var roll: float = rng.randf()
		if roll < 0.22 + maxf(0.0, m * 0.12):
			var kind_roll: float = rng.randf()
			if grid_size >= GARDEN_SIZE and kind_roll < 0.08:
				flora = "tree"
			elif kind_roll < 0.46:
				flora = "tuft"
			elif kind_roll < 0.80:
				flora = "flower"
			else:
				flora = "pebble"
	return {"base_type": base_type, "elevation": elev, "flora": flora}


## 向四周擴張島嶼（例如 24×24 -> 28×28 -> 32×32），原有地形保留於中央，外圈生成新的起伏丘陵、水塘與植披
func expand_island(extra_seed: int = -1) -> int:
	if grid_size >= MAX_GRID_SIZE:
		return 0
	var old_size: int = grid_size
	var new_size: int = mini(MAX_GRID_SIZE, grid_size + EXPAND_STEP)
	var shift: int = (new_size - old_size) / 2
	var old_cells := cells

	grid_size = new_size
	cells = {}
	var rand_seed: int = extra_seed if extra_seed >= 0 else int(Time.get_ticks_usec() & 0x7FFFFFFF)
	var rng := RandomNumberGenerator.new()
	rng.seed = rand_seed
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = rand_seed ^ 0x2F91B
	noise.frequency = 0.17

	# 外圈隨機挑一個方位有機會生成新水塘或高崖
	var side: int = rng.randi_range(0, 3)
	var extra_pond := Vector2(1.5, float(grid_size) * 0.5)
	match side:
		1: extra_pond = Vector2(float(grid_size) - 2.5, float(grid_size) * 0.5)
		2: extra_pond = Vector2(float(grid_size) * 0.5, 1.5)
		3: extra_pond = Vector2(float(grid_size) * 0.5, float(grid_size) - 2.5)

	for gz: int in range(grid_size):
		for gx: int in range(grid_size):
			var old_c := Vector2i(gx - shift, gz - shift)
			if old_cells.has(old_c):
				cells[Vector2i(gx, gz)] = old_cells[old_c]
			else:
				var p := Vector2(float(gx) + 0.5, float(gz) + 0.5)
				var n: float = noise.get_noise_2d(float(gx), float(gz))
				var is_border: bool = (gx == 0 or gx == grid_size - 1 or gz == 0 or gz == grid_size - 1)
				var base_type: String = "grass"
				var elev: int = 0
				if not is_border and p.distance_to(extra_pond) + n * 0.8 < 1.85:
					base_type = "water"
					elev = 0
				elif n > 0.36:
					base_type = "cliff"
					elev = 2 if n > 0.58 else 1
				var flora: String = "none"
				if base_type != "water":
					var roll: float = rng.randf()
					if n > 0.18 and roll < 0.25:
						flora = "tree"
					elif roll < 0.56:
						flora = "tuft" if roll < 0.35 else ("flower" if roll < 0.50 else "pebble")
				cells[Vector2i(gx, gz)] = {
					"base_type": base_type,
					"elevation": elev,
					"flora": flora,
				}
	return shift


## 玩家雕刻：抬高一格（水塘先填回草地，草地/高台最高升到 3 階）
func raise_cell(cell: Vector2i) -> bool:
	if not cells.has(cell):
		return false
	var d: Dictionary = cells[cell]
	if str(d["base_type"]) == "water":
		d["base_type"] = "grass"
		d["elevation"] = 0
		return true
	var cur_e: int = int(d["elevation"])
	if cur_e >= MAX_ELEVATION:
		return false
	d["elevation"] = cur_e + 1
	d["base_type"] = "cliff"
	return true


## 玩家雕刻：降低一格（高台逐階降回 0；平地再降則挖成水塘，若有建築則不允許挖水）
func lower_cell(cell: Vector2i, has_building: bool = false) -> bool:
	if not cells.has(cell):
		return false
	var d: Dictionary = cells[cell]
	if str(d["base_type"]) == "water":
		return false
	var cur_e: int = int(d["elevation"])
	if cur_e > 0:
		var next_e: int = cur_e - 1
		d["elevation"] = next_e
		d["base_type"] = "cliff" if next_e > 0 else "grass"
		return true
	if has_building:
		return false
	d["base_type"] = "water"
	d["elevation"] = 0
	d["flora"] = "none"
	return true


## 玩家雕刻：直接切換水塘／草地
func toggle_water_cell(cell: Vector2i, has_building: bool = false) -> bool:
	if not cells.has(cell):
		return false
	var d: Dictionary = cells[cell]
	if str(d["base_type"]) == "water":
		d["base_type"] = "grass"
		d["elevation"] = 0
		return true
	if has_building:
		return false
	d["base_type"] = "water"
	d["elevation"] = 0
	d["flora"] = "none"
	return true


func export_terrain_edits() -> Dictionary:
	var out: Dictionary = {}
	for c_var: Variant in cells.keys():
		var c: Vector2i = c_var
		var d: Dictionary = cells[c]
		out["%d,%d" % [c.x, c.y]] = [str(d["base_type"]), int(d["elevation"]), str(d["flora"])]
	return out


func load_terrain_edits(size: int, seed_val: int, saved_cells: Dictionary) -> void:
	generate(seed_val, size)
	if saved_cells.is_empty():
		return
	for key_var: Variant in saved_cells.keys():
		var parts: PackedStringArray = str(key_var).split(",")
		if parts.size() != 2:
			continue
		var c := Vector2i(int(parts[0]), int(parts[1]))
		if not cells.has(c):
			continue
		var arr: Variant = saved_cells[key_var]
		if arr is Array and (arr as Array).size() >= 2:
			var a: Array = arr
			cells[c] = {
				"base_type": str(a[0]),
				"elevation": clampi(int(a[1]), 0, MAX_ELEVATION),
				"flora": str(a[2]) if a.size() >= 3 else "none",
			}


func get_cell_data(cell: Vector2i) -> Dictionary:
	if cells.has(cell):
		return cells[cell]
	return {"base_type": "grass", "elevation": 0, "flora": "none"}


func is_water(cell: Vector2i) -> bool:
	return str(get_cell_data(cell)["base_type"]) == "water"


func get_elevation(cell: Vector2i) -> int:
	return int(get_cell_data(cell)["elevation"])


func get_surface_y(cell: Vector2i) -> float:
	if is_water(cell):
		return -0.22
	return float(get_elevation(cell)) * ELEVATION_STEP


func get_footprint_elevation(gx: int, gz: int, size: Vector2i) -> int:
	var max_e: int = 0
	for dz: int in range(size.y):
		for dx: int in range(size.x):
			var c := Vector2i(gx + dx, gz + dz)
			if cells.has(c):
				max_e = maxi(max_e, get_elevation(c))
	return max_e


func get_footprint_surface_y(gx: int, gz: int, size: Vector2i) -> float:
	return float(get_footprint_elevation(gx, gz, size)) * ELEVATION_STEP


func needs_foundation_skirt(gx: int, gz: int, size: Vector2i) -> bool:
	var max_e: int = get_footprint_elevation(gx, gz, size)
	if max_e <= 0:
		return false
	for dz: int in range(size.y):
		for dx: int in range(size.x):
			var c := Vector2i(gx + dx, gz + dz)
			if get_elevation(c) < max_e:
				return true
	return false


func is_cliff_site(gx: int, gz: int, size: Vector2i = Vector2i.ONE) -> bool:
	var base_e: int = get_footprint_elevation(gx, gz, size)
	for dz: int in range(size.y):
		for dx: int in range(size.x):
			var cx: int = gx + dx
			var cz: int = gz + dz
			if cx == 0 or cx == grid_size - 1 or cz == 0 or cz == grid_size - 1:
				return true
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nb := Vector2i(cx + dir.x, cz + dir.y)
				if not cells.has(nb):
					return true
				if base_e > get_elevation(nb) or (base_e >= 1 and is_water(nb)):
					return true
	return false


func is_shrine_ground(cell: Vector2i) -> bool:
	return shrine_ground.has(cell)


func recompute_shrine_grounds(items_list: Array[Dictionary]) -> void:
	shrine_ground.clear()
	for entry: Dictionary in items_list:
		var item_id: String = str(entry.get("id", ""))
		if item_id != "shrine" and item_id != "torii":
			continue
		var gx: int = int(entry.get("gx", 0))
		var gz: int = int(entry.get("gz", 0))
		var rot: int = posmod(int(entry.get("rot", 0)), 4)
		var size: Vector2i = BuildingCatalog.get_size(item_id, rot)
		for dz: int in range(size.y):
			for dx: int in range(size.x):
				_mark_shrine_cell(Vector2i(gx + dx, gz + dz))
		var fwd := Vector2i(0, 1)
		match rot:
			1: fwd = Vector2i(1, 0)
			2: fwd = Vector2i(0, -1)
			3: fwd = Vector2i(-1, 0)
		if item_id == "shrine":
			for step: int in [1, 2]:
				for dz: int in range(size.y):
					for dx: int in range(size.x):
						_mark_shrine_cell(Vector2i(gx + dx, gz + dz) + fwd * step)
		else:
			_mark_shrine_cell(Vector2i(gx, gz) + fwd)
			_mark_shrine_cell(Vector2i(gx, gz) - fwd)


func _mark_shrine_cell(cell: Vector2i) -> void:
	if not cells.has(cell) or is_water(cell):
		return
	shrine_ground[cell] = true


## 新島北側的參道與源頭。和玩家編輯共用格子資料，讀檔時不重種。
func plant_river_garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain_seed
	var stream := [7,7,6,6,6,5,4,4,5,6,8,10,12,13,13,14,15,15]
	for z in range(GARDEN_SIZE):
		for x in range(GARDEN_SIZE):
			var cell := Vector2i(x, z)
			var data: Dictionary = cells[cell]
			var hill := z < 8 and x >= 5 and x <= 19
			if hill:
				var level := clampi(8 - z, 1, 3) if x in [10,11,12] else clampi(10 - z - absi(x-11)/6, 1, 3)
				data = {"base_type":"grass", "elevation":level, "flora":"none"}
				cells[cell] = data
			if z >= 6 and absi(x - stream[z-6]) <= 1 and (z < 8 or z > 15 or x < 8):
				cells[cell] = {"base_type":"water", "elevation":0, "flora":"none"}
				continue
			if is_water(cell) or (x >= 8 and x <= 15 and z >= 8 and z <= 15):
				continue
			var roll := rng.randf()
			var woods := (hill and (x < 9 or x > 13)) or x < 3 or x > 20 or z >= 21
			if z == 7 and x in [8,9,13,14,15,16,17]:
				data.flora = "pebble"
			elif (x == 13 and z in [2,5]) or (x == 9 and z == 5):
				data.flora = "tree"
			elif woods and roll < 0.25:
				data.flora = "tree"
			elif woods and roll < 0.44:
				data.flora = "pebble"
			else:
				data.flora = "flower" if roll > 0.66 else "tuft"

## 把庭園放在大島中央，外圍以同一組種子接續林地和下游。
func grow_valley() -> int:
	var margin := (STARTER_GRID_SIZE - GARDEN_SIZE) / 2
	while grid_size < STARTER_GRID_SIZE:
		expand_island(terrain_seed + grid_size)
	var noise := FastNoiseLite.new()
	noise.seed = terrain_seed
	noise.frequency = 0.105
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain_seed + 1
	for c: Vector2i in cells:
		if Rect2i(margin, margin, GARDEN_SIZE, GARDEN_SIZE).has_point(c):
			continue
		var south := c.y - margin - GARDEN_SIZE
		var river_x := margin + 15.0 + 2.4 * sin(south * 0.55)
		if south >= 0 and absf(c.x - river_x) < 1.75 + 0.8 * sin(south * 0.5):
			cells[c] = {"base_type":"water", "elevation":0, "flora":"none"}
		elif not is_water(c):
			var sample := noise.get_noise_2d(c.x, c.y)
			var roll := rng.randf()
			if sample > 0.16 or c.y < margin:
				cells[c].elevation = clampi(roundi(1.2 + sample * 3), 0, 3)
				cells[c].flora = "tree" if roll < 0.21 else ("tuft" if roll < 0.8 else "flower")
			elif roll < 0.32:
				cells[c].flora = "flower" if sample < -0.2 else "tuft"
	return margin
