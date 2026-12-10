extends RefCounted
## In-run skills (docs/chapter-flow.md): each run level-up (EXP banked at stage clear) offers three of these; they
## last for this run only. Draws come from the kit's CardDraft (weighted, rank caps). Effects are read by build_stats.gd;
## one-off effects (heal, refill, spare blades) are applied by RunDirector when picked.

const CardDraft = preload("res://addons/proto_kit/card_draft.gd")

const DEFS := {
	"sharp": {"name": "鋒利", "desc": "傷害 +20%", "max": 3},
	"reach": {"name": "刀長", "desc": "斬擊範圍 +4", "max": 3},
	"tank": {"name": "備用氣瓶", "desc": "瓦斯上限 +25%，並補滿瓦斯", "max": 2},
	"blades": {"name": "刀匣補給", "desc": "備用刀 +2 組", "max": 3},
	"heart": {"name": "強心", "desc": "最大血量 +1，並回 1 顆心", "max": 3},
	"focus": {"name": "集中", "desc": "氣力累積 +30%", "max": 2},
	"spin": {"name": "長迴旋", "desc": "迴旋時間 +1 秒", "max": 2},
	"power": {"name": "強力發射", "desc": "發射速度 +10%", "max": 2},
	"rush": {"name": "殺意", "desc": "斬殺時多加速 4%", "max": 2},
	"pursuit": {"name": "追擊", "desc": "斬殺後射出鋼索勾住最近的巨人，加速衝過去砍它", "max": 1},
	"heal": {"name": "包紮", "desc": "回 2 顆心", "max": 99, "weight": 0.5},
}
## Run EXP needed for run level n -> n+1.
const LEVEL_EXP := [4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32]

var draft: RefCounted
var exp := 0
var level := 1
var picked: Array[String] = []


## `owned_pursuit`: the permanent talent already gives pursuit, so the card is never offered.
func _init(rng: RandomNumberGenerator, owned_pursuit := false) -> void:
	var pool: Array[Dictionary] = []
	for id: String in DEFS:
		var def: Dictionary = DEFS[id]
		var weight: float = def.get("weight", 1.0)
		if id == "pursuit" and owned_pursuit:
			weight = 0.0
		pool.append({"id": id, "weight": weight, "max_level": def.max})
	draft = CardDraft.new(pool, rng)


func rank(id: String) -> int:
	return draft.level(id)


func exp_to_next() -> int:
	return LEVEL_EXP[mini(level - 1, LEVEL_EXP.size() - 1)]


## Adds EXP; returns how many run levels were gained (each one is a three-choice draft).
func add_exp(amount: int) -> int:
	exp += amount
	var gained := 0
	while exp >= exp_to_next():
		exp -= exp_to_next()
		level += 1
		gained += 1
	return gained


func offer(count := 3) -> Array:
	return draft.offer(count)


func pick(id: String) -> bool:
	if not draft.pick(id):
		return false
	picked.append(id)
	return true


func names() -> Array[String]:
	var out: Array[String] = []
	for id: String in DEFS:
		if rank(id) > 0 and id != "heal":
			out.append("%s %s" % [DEFS[id].name, "★".repeat(rank(id))])
	return out
