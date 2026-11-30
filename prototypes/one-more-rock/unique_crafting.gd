extends RefCounted
## Unique-mineral relic crafting system for One More Rock.
## Unique minerals (e.g. 虹晶石心, at most once per run) can be forged into permanent run relics.

const CORE_MATERIAL := &"prismatic_core"
const MATERIAL_NAMES := {
	&"prismatic_core": "虹晶石心",
}

const RECIPES: Array[Dictionary] = [
	{
		"id": &"prismatic_hammer",
		"name": "虹光共鳴槌",
		"material": &"prismatic_core",
		"cost": 1,
		"summary": "完美時窗 +0.16 秒、每次敲擊品相 +0.12、敲擊附帶虹光爆閃",
	},
	{
		"id": &"prism_charm",
		"name": "幸運棱鏡護符",
		"material": &"prismatic_core",
		"cost": 1,
		"summary": "亮面機率 +25%、稀有寶石機率 ×2、所有加工品售價 ×1.35",
	},
	{
		"id": &"astral_core",
		"name": "星界震波核心",
		"material": &"prismatic_core",
		"cost": 1,
		"summary": "原石耐久 -1（至少 3 擊）、採掘額外 +1 掉礦、礦震冷卻減半",
	},
]

var materials: Dictionary[StringName, int] = {}
var crafted: Dictionary[StringName, bool] = {}


func add_material(material_id: StringName, amount: int = 1) -> void:
	if amount <= 0:
		return
	materials[material_id] = materials.get(material_id, 0) + amount


func material_count(material_id: StringName) -> int:
	return materials.get(material_id, 0)


func total_materials() -> int:
	var sum := 0
	for qty in materials.values():
		sum += int(qty)
	return sum


func has_crafted(recipe_id: StringName) -> bool:
	return crafted.get(recipe_id, false)


func get_recipe(recipe_id: StringName) -> Dictionary:
	for recipe in RECIPES:
		if recipe.id == recipe_id:
			return recipe
	return {}


func can_craft(recipe_id: StringName) -> bool:
	if crafted.has(recipe_id):
		return false
	var recipe := get_recipe(recipe_id)
	if recipe.is_empty():
		return false
	return material_count(recipe.material) >= int(recipe.cost)


func craft(recipe_id: StringName) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe := get_recipe(recipe_id)
	var mat_id: StringName = recipe.material
	materials[mat_id] = material_count(mat_id) - int(recipe.cost)
	crafted[recipe_id] = true
	return true

