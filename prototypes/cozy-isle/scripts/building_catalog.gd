class_name BuildingCatalog
extends RefCounted

const MAX_ACTIVE_OMNI_LIGHTS: int = 16

const ITEMS: Array[Dictionary] = [
	{
		"id": "cottage",
		"name": "暖木小舍",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/cottage.tscn",
		"accent": Color(0.84, 0.42, 0.28),
		"hint": "2×2 · 門前踏石與暖光窗",
		"is_light": false,
	},
	{
		"id": "watchtower",
		"name": "石磚望樓",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/watchtower.tscn",
		"accent": Color(0.56, 0.62, 0.68),
		"hint": "2×2 · 高處瞭望與長斜影",
		"is_light": false,
	},
	{
		"id": "pine_grove",
		"name": "翠綠松木",
		"size": Vector2i(1, 1),
		"scene": "res://scenes/buildings/pine_grove.tscn",
		"accent": Color(0.32, 0.58, 0.36),
		"hint": "1×1 · 隨格微調高低與樹蔭",
		"is_light": false,
	},
	{
		"id": "wood_fence",
		"name": "木造圍籬",
		"size": Vector2i(1, 1),
		"scene": "res://scenes/buildings/wood_fence.tscn",
		"accent": Color(0.68, 0.50, 0.32),
		"hint": "1×1 · 相鄰自動連段與留門柱",
		"is_light": false,
	},
	{
		"id": "lantern_post",
		"name": "庭院暖燈",
		"size": Vector2i(1, 1),
		"scene": "res://scenes/buildings/lantern_post.tscn",
		"accent": Color(0.96, 0.76, 0.32),
		"hint": "1×1 · 預覽即時照亮鄰近門牆",
		"is_light": true,
	},
	{
		"id": "lighthouse",
		"name": "懸崖燈塔",
		"size": Vector2i(1, 1),
		"scene": "res://scenes/buildings/lighthouse.tscn",
		"accent": Color(0.90, 0.36, 0.30),
		"hint": "1×1 · 放懸崖邊自動長出包覆石基與旋轉暖光",
		"is_light": true,
	},
	{
		"id": "shrine",
		"name": "微縮神社",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/shrine.tscn",
		"accent": Color(0.86, 0.24, 0.20),
		"hint": "2×2 · 放下自動鋪設白砂石板參道與石砌台基",
		"is_light": false,
	},
	{
		"id": "torii",
		"name": "朱紅鳥居",
		"size": Vector2i(1, 1),
		"scene": "res://scenes/buildings/torii.tscn",
		"accent": Color(0.92, 0.28, 0.22),
		"hint": "1×1 · 插下自動補鋪前後白砂參道",
		"is_light": false,
	},
	{
		"id": "corner_shop",
		"name": "復古小店",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/corner_shop.tscn",
		"accent": Color(0.76, 0.48, 0.38),
		"hint": "2×2 · Kenney 都市套件組合（遮雨棚＋二樓陽台）",
		"is_light": false,
	},
	{
		"id": "hillside_home",
		"name": "山丘石木屋",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/hillside_home.tscn",
		"accent": Color(0.74, 0.48, 0.34),
		"hint": "2×2 · Quaternius 村屋模型與木石細節",
		"is_light": false,
	},
	{
		"id": "island_inn",
		"name": "雲端旅店",
		"size": Vector2i(3, 3),
		"scene": "res://scenes/buildings/island_inn.tscn",
		"accent": Color(0.64, 0.50, 0.40),
		"hint": "3×3 · 村落旅店與寬敞暖色屋頂",
		"is_light": false,
	},
	{
		"id": "windmill",
		"name": "山坡風車",
		"size": Vector2i(3, 3),
		"scene": "res://scenes/buildings/windmill.tscn",
		"accent": Color(0.76, 0.68, 0.49),
		"hint": "3×3 · 高塔風車成為遠方地標",
		"is_light": false,
	},
	{
		"id": "garden_pavilion",
		"name": "溪畔涼亭",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/garden_pavilion.tscn",
		"accent": Color(0.54, 0.69, 0.48),
		"hint": "2×2 · 涼亭、木椅與石井組成安靜角落",
		"is_light": false,
	},
	{
		"id": "ancient_grove",
		"name": "古樹林地",
		"size": Vector2i(3, 3),
		"scene": "res://scenes/buildings/ancient_grove.tscn",
		"accent": Color(0.36, 0.57, 0.39),
		"hint": "3×3 · Quaternius 雙層樹冠與林蔭",
		"is_light": false,
	},
	{
		"id": "timber_house",
		"name": "木骨民宅",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/timber_house.tscn",
		"accent": Color(0.62, 0.27, 0.18),
		"hint": "2×2 · Blender 建模：出挑木骨樓層與陡斜紅瓦",
		"is_light": false,
	},
	{
		"id": "bell_tower",
		"name": "石砌鐘樓",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/bell_tower.tscn",
		"accent": Color(0.27, 0.33, 0.38),
		"hint": "2×2 · Blender 建模：四面時鐘、鐘室與石板尖頂",
		"is_light": false,
	},
	{
		"id": "splat_bell_tower",
		"name": "點雲鐘樓",
		"size": Vector2i(2, 2),
		"scene": "res://scenes/buildings/splat_bell_tower.tscn",
		"accent": Color(0.78, 0.60, 0.26),
		"hint": "2×2 · 2.6 萬顆 Gaussian Splat 組成的同一座鐘樓",
		"is_light": false,
	},
]

static func get_def(item_id: String) -> Dictionary:
	for entry: Dictionary in ITEMS:
		if str(entry["id"]) == item_id:
			return entry
	return {}


static func get_size(item_id: String, rot_step: int = 0) -> Vector2i:
	var def: Dictionary = get_def(item_id)
	if def.is_empty():
		return Vector2i.ONE
	var base: Vector2i = def["size"]
	if (posmod(rot_step, 4) % 2) == 1:
		return Vector2i(base.y, base.x)
	return base


## 樣板 A：「夜歸的小屋」（溫暖低重心、南側圍籬留門＋門前暖燈、東南大片草坡留白）
static func template_night_cottage() -> Array[Dictionary]:
	return [
		{"id": "cottage", "gx": 3, "gz": 4, "rot": 0},
		{"id": "lantern_post", "gx": 5, "gz": 6, "rot": 0},
		{"id": "pine_grove", "gx": 2, "gz": 2, "rot": 0},
		{"id": "pine_grove", "gx": 3, "gz": 2, "rot": 1},
		{"id": "pine_grove", "gx": 5, "gz": 3, "rot": 2},
		{"id": "pine_grove", "gx": 1, "gz": 5, "rot": 0},
		{"id": "wood_fence", "gx": 2, "gz": 3, "rot": 0},
		{"id": "wood_fence", "gx": 3, "gz": 3, "rot": 0},
		{"id": "wood_fence", "gx": 4, "gz": 3, "rot": 0},
		{"id": "wood_fence", "gx": 2, "gz": 4, "rot": 0},
		{"id": "wood_fence", "gx": 2, "gz": 5, "rot": 0},
		{"id": "wood_fence", "gx": 2, "gz": 6, "rot": 0},
		{"id": "wood_fence", "gx": 2, "gz": 7, "rot": 0},
		{"id": "wood_fence", "gx": 3, "gz": 7, "rot": 0},
		{"id": "wood_fence", "gx": 6, "gz": 7, "rot": 0},
		{"id": "wood_fence", "gx": 6, "gz": 6, "rot": 0},
		{"id": "wood_fence", "gx": 6, "gz": 5, "rot": 0},
		{"id": "lantern_post", "gx": 7, "gz": 8, "rot": 0},
	]


## 樣板 B：「山頂守望台」（北側高聳石磚望樓為主視覺錨點，林間石燈與圍籬引領動線）
static func template_hilltop_watchtower() -> Array[Dictionary]:
	return [
		{"id": "watchtower", "gx": 5, "gz": 2, "rot": 0},
		{"id": "lantern_post", "gx": 4, "gz": 4, "rot": 0},
		{"id": "lantern_post", "gx": 7, "gz": 4, "rot": 0},
		{"id": "pine_grove", "gx": 3, "gz": 1, "rot": 0},
		{"id": "pine_grove", "gx": 4, "gz": 1, "rot": 2},
		{"id": "pine_grove", "gx": 7, "gz": 1, "rot": 1},
		{"id": "pine_grove", "gx": 8, "gz": 2, "rot": 3},
		{"id": "pine_grove", "gx": 3, "gz": 2, "rot": 1},
		{"id": "wood_fence", "gx": 4, "gz": 5, "rot": 0},
		{"id": "wood_fence", "gx": 4, "gz": 6, "rot": 0},
		{"id": "wood_fence", "gx": 4, "gz": 7, "rot": 0},
		{"id": "cottage", "gx": 6, "gz": 6, "rot": 3},
		{"id": "lantern_post", "gx": 5, "gz": 8, "rot": 0},
		{"id": "pine_grove", "gx": 9, "gz": 7, "rot": 0},
		{"id": "pine_grove", "gx": 8, "gz": 9, "rot": 2},
	]


## 效能測試場景 2：夜間密集燈群（20 盞庭院燈 + 6 棟小屋，測試 16 盞真光源上限）
static func stress_night_lights() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for bx: int in [1, 5, 9]:
		for bz: int in [1, 7]:
			list.append({"id": "cottage", "gx": bx, "gz": bz, "rot": 0})
	var count: int = 0
	for gx: int in range(0, 12, 2):
		for gz: int in [4, 5, 10, 11]:
			if count < 20:
				list.append({"id": "lantern_post", "gx": gx, "gz": gz, "rot": 0})
				count += 1
	return list


## 效能測試場景 3：12x12 滿格極限轉島（144 格填滿 1x1 物件）
static func stress_full_grid() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var pool: Array[String] = ["pine_grove", "wood_fence", "lantern_post", "pine_grove", "wood_fence"]
	for gz: int in range(12):
		for gx: int in range(12):
			var idx: int = (gx * 7 + gz * 13) % pool.size()
			list.append({"id": pool[idx], "gx": gx, "gz": gz, "rot": (gx + gz) % 4})
	return list
