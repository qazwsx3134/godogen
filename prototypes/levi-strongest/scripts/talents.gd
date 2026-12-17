extends RefCounted
## Permanent talent tree (user decision 2026-12-08: points and ranks persist across runs; spec §6.2's in-run
## upgrade choice and §14 "no meta progression" are replaced). Three branches, each a chain: a node needs the one
## above it at rank 1 or more. One point per rank. Points: +1 per account level (scripts/profile.gd).
## Saved as JSON through the kit's AtomicFile; a readable old file is kept as .bak.

const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const VERSION := 1
## Tests point this somewhere else so they never touch the player's save.
static var save_path := "user://levi_talents.json"

const BRANCHES := [
	{"name": "刃", "nodes": [&"whetstone", &"spare_rack", &"long_blade", &"chain_pursuit"]},
	{"name": "氣", "nodes": [&"big_tank", &"gas_saver", &"launch_power", &"scavenger", &"air_turn"]},
	{"name": "迴旋", "nodes": [&"focus", &"long_spin", &"kill_boost", &"wide_spin"]},
]
const DEFS := {
	&"whetstone": {"name": "磨刀石", "desc": "刀刃耗損 -25%", "max": 2},
	&"spare_rack": {"name": "刀匣", "desc": "備用刀 +1 組", "max": 2},
	&"long_blade": {"name": "長刃", "desc": "斬擊範圍 +5", "max": 2},
	&"chain_pursuit": {"name": "追擊", "desc": "斬殺後射出鋼索勾住最近的巨人，加速衝過去砍它", "max": 1},
	&"big_tank": {"name": "大氣瓶", "desc": "瓦斯上限 +20%", "max": 2},
	&"gas_saver": {"name": "省瓦斯", "desc": "瓦斯消耗 -20%", "max": 2},
	&"launch_power": {"name": "強力發射", "desc": "發射速度 +8%", "max": 2},
	&"scavenger": {"name": "拾荒", "desc": "巨人掉落機率 +30%", "max": 2},
	&"air_turn": {"name": "空中轉向", "desc": "飛行中按住畫面拖曳，重新瞄準一次（每級每發 +1 次）", "max": 2},
	&"focus": {"name": "蓄力", "desc": "氣力累積 +25%", "max": 2},
	&"long_spin": {"name": "長迴旋", "desc": "迴旋時間 +1 秒", "max": 2},
	&"kill_boost": {"name": "斬殺加速", "desc": "斬殺時多加速 3%", "max": 2},
	&"wide_spin": {"name": "大迴旋", "desc": "迴旋範圍 +8", "max": 1},
}

var points := 0
var ranks := {}


func _init() -> void:
	for id: StringName in DEFS:
		ranks[id] = 0


func rank(id: StringName) -> int:
	return ranks.get(id, 0)


func has(id: StringName) -> bool:
	return rank(id) > 0


func requirement(id: StringName) -> StringName:
	for branch: Dictionary in BRANCHES:
		var i: int = branch.nodes.find(id)
		if i > 0:
			return branch.nodes[i - 1]
	return &""


func can_buy(id: StringName) -> bool:
	var need := requirement(id)
	return DEFS.has(id) and points > 0 and rank(id) < DEFS[id].max and (need == &"" or has(need))


## Spends one point on one rank. Returns false and changes nothing when not allowed.
func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	points -= 1
	ranks[id] += 1
	return true


## Refunds every rank as points.
func reset() -> void:
	for id: StringName in ranks:
		points += ranks[id]
		ranks[id] = 0


func unlock_all() -> void:
	for id: StringName in DEFS:
		ranks[id] = DEFS[id].max


# --- Effects -------------------------------------------------------------------

func blade_wear_multiplier() -> float:
	return 1.0 - 0.25 * rank(&"whetstone")


func spare_blade_bonus() -> int:
	return rank(&"spare_rack")


func reach_bonus() -> float:
	return 5.0 * rank(&"long_blade")


func gas_max_multiplier() -> float:
	return 1.0 + 0.2 * rank(&"big_tank")


func gas_drain_multiplier() -> float:
	return pow(0.8, rank(&"gas_saver"))


func launch_multiplier() -> float:
	return 1.0 + 0.08 * rank(&"launch_power")


func drop_multiplier() -> float:
	return 1.0 + 0.3 * rank(&"scavenger")


func energy_multiplier() -> float:
	return 1.0 + 0.25 * rank(&"focus")


func spin_duration_bonus() -> float:
	return 1.0 * rank(&"long_spin")


func kill_speed_bonus() -> float:
	return 0.03 * rank(&"kill_boost")


func spin_radius_bonus() -> float:
	return 8.0 * rank(&"wide_spin")


func air_turns() -> int:
	return rank(&"air_turn")


# --- Save ------------------------------------------------------------------------

func save() -> Error:
	var old := _read(save_path)
	if not old.is_empty():
		var backup := AtomicFile.write_text(save_path + ".bak", JSON.stringify(old))
		if backup != OK:
			return backup
	return AtomicFile.write_text(save_path, JSON.stringify({"version": VERSION, "points": points, "ranks": ranks}))


## Loads the save (or its .bak). Unknown ids are ignored and ranks are clamped, so an edited file cannot break a run.
func load_save() -> void:
	var data := _read(save_path)
	if data.is_empty():
		data = _read(save_path + ".bak")
	if data.is_empty():
		return
	points = maxi(int(data.get("points", 0)), 0)
	var saved: Dictionary = data.get("ranks", {}) if data.get("ranks") is Dictionary else {}
	for key: Variant in saved:
		var id := StringName(key)
		if DEFS.has(id):
			ranks[id] = clampi(int(saved[key]), 0, DEFS[id].max)


static func _read(path: String) -> Dictionary:
	var text := AtomicFile.read_bytes(path).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	return parsed if parsed is Dictionary else {}
