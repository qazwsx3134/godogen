extends RefCounted

const CHARGE := 100
const CARD_CAP := 5
const BOSSES := {
	"trail": ["blue_snail", "藍殼蝸王"], "ridge": ["piglet", "野豬山主"],
	"mushwood": ["spike_shroom", "巨型刺菇王"], "ruins": ["axe_stump", "枯木巨妖"],
	"starfall": ["wing_monkey", "星翼長老"],
}
const QUESTS := {
	"piglet": ["驅逐小野豬", 200, 2800, "wscroll_60"],
	"spirit_dew": ["採集水靈露", 100, 3600, "ascroll_60"],
	"enhance": ["三次強化成功", 3, 5000, "wscroll_10"],
}


static func book(s: Dictionary) -> Dictionary:
	if not s.has("journal"):
		s.journal = {"kills": {}, "cards": {}, "charge": {}, "wins": {}, "quests": {}, "claimed": {}}
	return s.journal


## Each successive card has a seeded geometric waiting time (1% per kill). Comparing lifetime counts
## against those thresholds gives identical cards whether a day is processed individually or in batches.
static func record(s: Dictionary, counts: Dictionary, dew: int) -> void:
	var b := book(s)
	var total := 0
	for id: Variant in counts:
		var kills: int = counts[id]
		if kills <= 0:
			continue
		total += kills
		b.kills[id] = int(b.kills.get(id, 0)) + kills
		var rank: int = b.cards.get(id, 0)
		if rank == CARD_CAP:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(s.seed), id])
		var threshold := 0
		for i in CARD_CAP:
			threshold += 1 + floori(log(maxf(0.0000001, 1.0 - rng.randf())) / log(0.99))
			if int(b.kills[id]) < threshold:
				break
			b.cards[id] = i + 1
	if BOSSES.has(s.map):
		b.charge[s.map] = mini(3 * CHARGE, int(b.charge.get(s.map, 0)) + total)
	b.quests.piglet = mini(200, int(b.quests.get("piglet", 0)) + int(counts.get("piglet", 0)))
	b.quests.spirit_dew = mini(100, int(b.quests.get("spirit_dew", 0)) + dew)


static func bonus_hp(s: Dictionary) -> int:
	var count := 0
	for rank: Variant in s.get("journal", {}).get("cards", {}).values():
		count += int(rank)
	return floori(count / 3.0) * 2


static func can_summon_boss(s: Dictionary, map_id: String) -> bool:
	if not BOSSES.has(map_id):
		return false
	return int(book(s).charge.get(map_id, 0)) >= CHARGE


static func spend_boss_charge(s: Dictionary, map_id: String) -> bool:
	if not can_summon_boss(s, map_id):
		return false
	var b := book(s)
	b.charge[map_id] = int(b.charge.get(map_id, 0)) - CHARGE
	return true


static func record_boss_win(s: Dictionary, map_id: String) -> Dictionary:
	var b := book(s)
	var first: bool = int(b.wins.get(map_id, 0)) == 0
	b.wins[map_id] = int(b.wins.get(map_id, 0)) + 1
	return {"first": first, "wins": b.wins[map_id]}


static func quest_ready(s: Dictionary, id: String) -> bool:
	if not QUESTS.has(id):
		return false
	var b := book(s)
	if b.claimed.get(id, false):
		return false
	return int(b.quests.get(id, 0)) >= int(QUESTS[id][1])


static func claim_quest(s: Dictionary, id: String) -> Dictionary:
	if not quest_ready(s, id):
		return {}
	var b := book(s)
	b.claimed[id] = true
	var q: Array = QUESTS[id]
	return {"meso": int(q[2]), "item": String(q[3])}
