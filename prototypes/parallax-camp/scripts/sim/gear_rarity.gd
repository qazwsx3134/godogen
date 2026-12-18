extends RefCounted
## Five-tier equipment rarity, random affixes, legendary traits, and smelting yields.
## Pure static helpers over gear Dictionaries so live play and closed-form settle() stay identical.

const ORDER := ["common", "uncommon", "rare", "epic", "legendary"]

const TIERS := {
	"common": {"name": "普通", "color": "e8e6e1", "affixes": 0, "weight": 55, "boss_weight": 0, "stardust": 1, "score": 0.0},
	"uncommon": {"name": "精良", "color": "5be38c", "affixes": 1, "weight": 28, "boss_weight": 0, "stardust": 3, "score": 2.0},
	"rare": {"name": "稀有", "color": "5ab4ff", "affixes": 2, "weight": 12, "boss_weight": 55, "stardust": 8, "score": 5.0},
	"epic": {"name": "史詩", "color": "d27bff", "affixes": 3, "weight": 4, "boss_weight": 35, "stardust": 20, "score": 10.0},
	"legendary": {"name": "傳說", "color": "ffaa33", "affixes": 3, "weight": 1, "boss_weight": 10, "stardust": 50, "score": 18.0},
}

## Affix pool: [stat, label, base_min, base_max, per_req, is_pct]
const AFFIX_POOL := {
	"weapon": [
		["watk", "攻擊", 1, 3, 0.14, false],
		["str", "力量", 1, 3, 0.16, false],
		["dex", "敏捷", 1, 3, 0.16, false],
		["crit", "暴擊率", 2, 4, 0.12, true],
		["crit_dmg", "暴擊傷害", 6, 14, 0.45, true],
	],
	"armor": [
		["def", "防禦", 1, 3, 0.16, false],
		["hp", "生命", 10, 24, 1.4, false],
		["str", "力量", 1, 2, 0.12, false],
		["dex", "敏捷", 1, 2, 0.12, false],
		["crit", "暴擊率", 1, 3, 0.08, true],
	],
}

## Unique passive traits rolled on Legendary gear.
const TRAITS := {
	"starfall_finisher": {"name": "星落", "desc": "第 3 段連段傷害 +25%", "finisher_mult": 0.25},
	"blood_surge": {"name": "狂血", "desc": "暴擊傷害 +35%", "crit_dmg": 0.35},
	"iron_bastion": {"name": "鐵壁", "desc": "受到傷害 -12%", "guard": 0.12},
	"wind_step": {"name": "疾風", "desc": "暴擊率 +6%・閃避 +4%", "crit": 0.06, "dodge": 0.04},
}
const TRAIT_KEYS := ["starfall_finisher", "blood_surge", "iron_bastion", "wind_step"]
const STARDUST_ENHANCE_COST := 10
const STARDUST_ENHANCE_PLUS := 2


static func tier_info(rarity: String) -> Dictionary:
	return TIERS.get(rarity, TIERS.common)


static func rarity_rank(rarity: String) -> int:
	return maxi(0, ORDER.find(rarity))


static func roll_rarity(rng: RandomNumberGenerator, boss := false) -> String:
	var key := "boss_weight" if boss else "weight"
	var total := 0
	for r in ORDER:
		total += int(TIERS[r][key])
	if total <= 0:
		return "common"
	var pick := rng.randi_range(1, total)
	var acc := 0
	for r in ORDER:
		acc += int(TIERS[r][key])
		if pick <= acc:
			return r
	return "common"


static func roll_affixes(kind: String, req: int, rarity: String, rng: RandomNumberGenerator) -> Array:
	var count: int = int(tier_info(rarity).affixes)
	if count <= 0:
		return []
	var bucket := "weapon" if kind == "weapon" else "armor"
	var pool: Array = AFFIX_POOL[bucket].duplicate()
	var tier_mult := 1.0 + 0.12 * maxi(0, rarity_rank(rarity) - 1)
	var out := []
	for i in mini(count, pool.size()):
		var idx := rng.randi_range(0, pool.size() - 1)
		var spec: Array = pool.pop_at(idx)
		var lo := maxi(1, roundi((float(spec[2]) + req * float(spec[4])) * tier_mult))
		var hi := maxi(lo, roundi((float(spec[3]) + req * float(spec[4]) * 1.4) * tier_mult))
		var val := rng.randi_range(lo, hi)
		out.append({"stat": String(spec[0]), "val": val})
	return out


static func roll_trait(rng: RandomNumberGenerator) -> String:
	return TRAIT_KEYS[rng.randi_range(0, TRAIT_KEYS.size() - 1)]


static func normalize_piece(g: Dictionary) -> void:
	if not g.has("rarity") or not TIERS.has(String(g.rarity)):
		g["rarity"] = "common"
	if not g.has("affixes") or not g.affixes is Array:
		g["affixes"] = []
	if not g.has("trait"):
		g["trait"] = ""


## Aggregates all bonuses from worn equipment affixes and legendary traits.
static func worn_bonuses(equip: Dictionary) -> Dictionary:
	var b := {"str": 0, "dex": 0, "watk": 0, "def": 0, "hp": 0,
		"crit": 0.0, "crit_dmg": 0.0, "guard": 0.0, "dodge": 0.0, "finisher_mult": 0.0}
	for slot in equip:
		var g: Dictionary = equip[slot]
		for aff in g.get("affixes", []):
			var stat: String = String(aff.get("stat", ""))
			var val: int = int(aff.get("val", 0))
			match stat:
				"str", "dex", "watk", "def", "hp":
					b[stat] += val
				"crit", "crit_dmg":
					b[stat] += val * 0.01
		var tr: String = String(g.get("trait", ""))
		if tr != "" and TRAITS.has(tr):
			var info: Dictionary = TRAITS[tr]
			for k in ["crit", "crit_dmg", "guard", "dodge", "finisher_mult"]:
				if info.has(k):
					b[k] += float(info[k])
	return b


## Extra power score used by auto-equip comparison so rare/affixed drops beat bare white gear of equal base.
static func bonus_score(g: Dictionary) -> float:
	var rarity: String = String(g.get("rarity", "common"))
	if rarity == "common" and g.get("affixes", []).is_empty():
		return 0.0
	var score: float = float(tier_info(rarity).score)
	for aff in g.get("affixes", []):
		var stat: String = String(aff.get("stat", ""))
		var val: float = float(aff.get("val", 0))
		match stat:
			"watk", "def":
				score += val
			"str", "dex":
				score += val * 0.35
			"hp":
				score += val * 0.05
			"crit":
				score += val * 0.6
			"crit_dmg":
				score += val * 0.25
	return score


## Stardust and meso returned when smelting a piece of gear.
static func smelt_yield(g: Dictionary, sell_price: int) -> Dictionary:
	var rarity: String = String(g.get("rarity", "common"))
	var dust: int = int(tier_info(rarity).stardust) + int(g.get("ups", 0))
	var meso := maxi(1, roundi(sell_price * 0.5))
	return {"stardust": dust, "meso": meso}


static func is_auto_smelt_tier(g: Dictionary) -> bool:
	var rarity: String = String(g.get("rarity", "common"))
	return rarity == "common" or rarity == "uncommon"


static func label_prefix(g: Dictionary) -> String:
	var rarity: String = String(g.get("rarity", "common"))
	if rarity == "common":
		return ""
	return "[%s] " % tier_info(rarity).name


static func format_affixes(g: Dictionary) -> String:
	var parts: Array[String] = []
	var labels := {"watk": "攻擊", "def": "防禦", "str": "力量", "dex": "敏捷", "hp": "生命", "crit": "暴擊率", "crit_dmg": "暴擊傷害"}
	for aff in g.get("affixes", []):
		var stat: String = String(aff.get("stat", ""))
		var val: int = int(aff.get("val", 0))
		var pct := "%" if stat in ["crit", "crit_dmg"] else ""
		parts.append("%s +%d%s" % [labels.get(stat, stat), val, pct])
	var tr: String = String(g.get("trait", ""))
	if tr != "" and TRAITS.has(tr):
		var info: Dictionary = TRAITS[tr]
		parts.append("【%s】%s" % [info.name, info.desc])
	return "・".join(parts)
