extends RefCounted
## Equipment (user design 2026-12-08): titans drop gear for four slots (head / body / weapon / feet), each item has
## a rarity N < R < SR < UR and one stat. Three copies of the same item at the same rarity merge into one copy of
## the next rarity. Backpack and equipped slots persist across runs (saved like the talents). Equipped gear also
## changes how the soldier looks (scripts/soldier_look.gd draws it; all designs are original placeholders).

const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const LootBag = preload("res://scripts/loot_bag.gd")
const VERSION := 1
## Tests point this elsewhere so they never touch the player's save.
static var save_path := "user://levi_armory.json"

const SLOTS: Array[StringName] = [&"head", &"body", &"weapon", &"feet"]
const SLOT_NAMES := {&"head": "頭", &"body": "身體", &"weapon": "武器", &"feet": "腳"}
const RARITIES := ["N", "R", "SR", "UR"]
const RARITY_COLORS := [Color(0.78, 0.78, 0.74), Color(0.45, 0.7, 1.0), Color(0.78, 0.5, 1.0), Color(1.0, 0.8, 0.3)]
## Stat value at rarity N; higher rarities multiply it.
const RARITY_SCALE := [1.0, 2.0, 3.5, 6.0]
## Chance of each rarity when a titan drops gear.
const RARITY_WEIGHTS := [0.75, 0.2, 0.045, 0.005]

## stat: key read by build_stats.gd; per: value at N; fmt: how to show it (%s gets the scaled number).
const ITEMS := {
	&"bandana": {"slot": &"head", "name": "頭巾", "stat": &"energy", "per": 0.06, "fmt": "氣力累積 +%s%%"},
	&"goggles": {"slot": &"head", "name": "護目鏡", "stat": &"reach", "per": 1.5, "fmt": "斬擊範圍 +%s"},
	&"helm": {"slot": &"head", "name": "鐵盔", "stat": &"spin_time", "per": 0.25, "fmt": "迴旋時間 +%s 秒"},
	&"cloak": {"slot": &"body", "name": "斗篷", "stat": &"gas_saving", "per": 0.04, "fmt": "瓦斯消耗 -%s%%"},
	&"leather": {"slot": &"body", "name": "皮甲", "stat": &"max_hp", "per": 0.5, "fmt": "最大血量 +%s"},
	&"plate": {"slot": &"body", "name": "輕鎧", "stat": &"blade_saving", "per": 0.05, "fmt": "刀刃耗損 -%s%%"},
	&"twin_blades": {"slot": &"weapon", "name": "雙刃", "stat": &"damage", "per": 0.05, "fmt": "傷害 +%s%%"},
	&"long_sword": {"slot": &"weapon", "name": "長刀", "stat": &"reach", "per": 2.0, "fmt": "斬擊範圍 +%s"},
	&"serrated": {"slot": &"weapon", "name": "鋸齒刃", "stat": &"kill_speed", "per": 0.015, "fmt": "斬殺加速 +%s%%"},
	&"light_boots": {"slot": &"feet", "name": "輕靴", "stat": &"launch", "per": 0.025, "fmt": "發射速度 +%s%%"},
	&"iron_boots": {"slot": &"feet", "name": "鐵靴", "stat": &"tree_speed", "per": 25.0, "fmt": "巨木借力 +%s"},
	&"jet_boots": {"slot": &"feet", "name": "推進靴", "stat": &"gas_max", "per": 0.05, "fmt": "瓦斯上限 +%s%%"},
}
const PERCENT_STATS: Array[StringName] = [&"energy", &"gas_saving", &"blade_saving", &"damage", &"kill_speed", &"launch", &"gas_max"]

## "item_id:rarity" -> count of unequipped copies.
var backpack := {}
## slot -> {"id": StringName, "rarity": int}, or absent when empty.
var equipped := {}


static func key(id: StringName, rarity: int) -> String:
	return "%s:%d" % [id, rarity]


static func parse(item_key: String) -> Dictionary:
	var parts := item_key.split(":")
	return {"id": StringName(parts[0]), "rarity": int(parts[1])}


static func value(id: StringName, rarity: int) -> float:
	return ITEMS[id].per * RARITY_SCALE[rarity]


static func describe(id: StringName, rarity: int) -> String:
	var v := value(id, rarity)
	var shown := v * 100.0 if ITEMS[id].stat in PERCENT_STATS else v
	var text := ("%.1f" % shown).trim_suffix(".0")
	return ITEMS[id].fmt % text


static func label(id: StringName, rarity: int) -> String:
	return "%s %s" % [RARITIES[rarity], ITEMS[id].name]


func count(id: StringName, rarity: int) -> int:
	return backpack.get(key(id, rarity), 0)


func add(id: StringName, rarity: int, amount := 1) -> void:
	var k := key(id, rarity)
	backpack[k] = backpack.get(k, 0) + amount


func _take(id: StringName, rarity: int, amount := 1) -> bool:
	var k := key(id, rarity)
	if backpack.get(k, 0) < amount:
		return false
	backpack[k] -= amount
	if backpack[k] == 0:
		backpack.erase(k)
	return true


func can_merge(id: StringName, rarity: int) -> bool:
	return rarity < RARITIES.size() - 1 and count(id, rarity) >= 3


## Three unequipped copies -> one copy of the next rarity. Returns false and changes nothing when not possible.
func merge(id: StringName, rarity: int) -> bool:
	if not can_merge(id, rarity):
		return false
	_take(id, rarity, 3)
	add(id, rarity + 1)
	return true


## Moves one copy from the backpack into its slot; whatever was there goes back to the backpack.
func equip(id: StringName, rarity: int) -> bool:
	if not _take(id, rarity):
		return false
	var slot: StringName = ITEMS[id].slot
	unequip(slot)
	equipped[slot] = {"id": id, "rarity": rarity}
	return true


func unequip(slot: StringName) -> void:
	if equipped.has(slot):
		add(equipped[slot].id, equipped[slot].rarity)
		equipped.erase(slot)


## Sum of one stat over the equipped items.
func stat(name: StringName) -> float:
	var total := 0.0
	for slot: StringName in equipped:
		var item: Dictionary = equipped[slot]
		if ITEMS[item.id].stat == name:
			total += value(item.id, item.rarity)
	return total


## Item keys in the backpack, sorted by slot, then item, then rarity (high first).
func sorted_keys() -> Array:
	var keys := backpack.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ia := parse(a)
		var ib := parse(b)
		var sa := SLOTS.find(ITEMS[ia.id].slot)
		var sb := SLOTS.find(ITEMS[ib.id].slot)
		if sa != sb:
			return sa < sb
		if ia.id != ib.id:
			return String(ia.id) < String(ib.id)
		return ia.rarity > ib.rarity)
	return keys


## A gear drop: item and rarity each come from their own shuffle bag (loot_bag.gd), never from dice.
## Without bags (tools, tests) it draws from fresh ones, which still follow the odds.
static func roll(rng: RandomNumberGenerator, items: RefCounted = null, rarities: RefCounted = null) -> Dictionary:
	items = items if items else item_bag()
	rarities = rarities if rarities else rarity_bag()
	return {"id": items.draw(rng), "rarity": rarities.draw(rng)}


## Every item once per refill.
static func item_bag() -> RefCounted:
	var c := {}
	for id: StringName in ITEMS:
		c[id] = 1
	return LootBag.new(c)


## RARITY_WEIGHTS as whole tokens: 150 N, 40 R, 9 SR, 1 UR per 200 drops.
static func rarity_bag() -> RefCounted:
	return LootBag.weighted(RARITY_WEIGHTS, 200)


# --- Save ------------------------------------------------------------------------

func save() -> Error:
	var old := _read(save_path)
	if not old.is_empty():
		var backup := AtomicFile.write_text(save_path + ".bak", JSON.stringify(old))
		if backup != OK:
			return backup
	var slots := {}
	for slot: StringName in equipped:
		slots[slot] = key(equipped[slot].id, equipped[slot].rarity)
	return AtomicFile.write_text(save_path, JSON.stringify({"version": VERSION, "backpack": backpack, "equipped": slots}))


## Loads the save (or its .bak). Unknown items, bad rarities, wrong slots and negative counts are dropped.
func load_save() -> void:
	var data := _read(save_path)
	if data.is_empty():
		data = _read(save_path + ".bak")
	if data.is_empty():
		return
	backpack.clear()
	equipped.clear()
	var bag: Dictionary = data.get("backpack", {}) if data.get("backpack") is Dictionary else {}
	for k: Variant in bag:
		var item := _valid(str(k))
		var n := int(bag[k])
		if not item.is_empty() and n > 0:
			add(item.id, item.rarity, n)
	var slots: Dictionary = data.get("equipped", {}) if data.get("equipped") is Dictionary else {}
	for slot: Variant in slots:
		var item := _valid(str(slots[slot]))
		if not item.is_empty() and ITEMS[item.id].slot == StringName(slot):
			equipped[StringName(slot)] = item


static func _valid(item_key: String) -> Dictionary:
	var parts := item_key.split(":")
	if parts.size() != 2 or not ITEMS.has(StringName(parts[0])) or not parts[1].is_valid_int():
		return {}
	var rarity := int(parts[1])
	if rarity < 0 or rarity >= RARITIES.size():
		return {}
	return {"id": StringName(parts[0]), "rarity": rarity}


static func _read(path: String) -> Dictionary:
	var text := AtomicFile.read_bytes(path).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	return parsed if parsed is Dictionary else {}
