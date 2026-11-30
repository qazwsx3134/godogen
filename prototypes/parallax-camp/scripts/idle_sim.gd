extends RefCounted
## Idle hunting rules (spec: docs/parallex/spec.md §3–4). Pure functions over a save Dictionary: no nodes, no
## globals, no wall clock. Live play calls tick()/attack()/mob_damage()/kill_rewards()/gain() as things happen;
## offline time is paid by settle() in one call. settle() costs O(levels gained), not O(hits), so a server can
## run it on demand instead of ticking every player.

const ATTACK_INTERVAL := 0.72
const BASE_MASTERY := 0.1
const CRIT_CHANCE := 0.05
const CRIT_MULT := 1.5
const OFFLINE_CAP := 86400.0
const RESPAWN_SECONDS := 8.0
const MESO_CHANCE := 0.6
const POTION_HEAL := 50
const POTION_PRICE := 25
const POTION_AT := 0.4  # auto-drink below this share of max HP
const BLUE_HEAL := 30
const BLUE_PRICE := 30
const START_POTIONS := 30
const DEATH_XP_LOSS := 0.1  # share of this level's requirement
const SAVE_VERSION := 6
const AP_PER_LEVEL := 5
const SP_PER_LEVEL := 3
const REST_CHOICES := ["str", "dex", "keep"]  # where AP goes once DEX reaches the plan target
const ARMOR_FACTOR := 0.1  # each point of armor takes this much off every monster hit
const STACK := 100  # potions, scrolls and materials per bag slot
const BAG_START := 16
const BAG_STEP := 4
const BAG_MAX := 48
const BAG_PRICE := 3000  # first expansion; each next one costs 3× the last
const EQUIP_SLOTS := ["weapon", "hat", "top", "shoes"]
const DROP_SPREAD := 0.12  # dropped gear rolls its stat within ±12% of the shop value (triangular: extremes are rare)
const RESTOCK_STEPS := [0, 50, 100, 200, 300, 500, 1000]  # potion targets the shop's restock row cycles through
# Monster attack patterns (spec §4.4): melee hits when the player is in reach; heavy winds up (telegraphed) and
# hits ×HEAVY_MULT on HEAVY_CHANCE of its attacks; poison adds POISON_SHARE of the hit over POISON_SECONDS
# (each hit its own stack); ranged starts shooting RANGED_REACH px away, while the player is still walking in.
const HEAVY_CHANCE := 0.3
const HEAVY_MULT := 2
const POISON_SHARE := 0.5
const POISON_SECONDS := 3.0
const RANGED_REACH := 96.0
const MELEE_REACH := 30.0  # the player's attack reach (hunt_field ATTACK_RANGE)
const RUN_SPEED := 162.0  # player.gd run_speed: how long a ranged monster shoots before the player arrives

# Icons are MorbidEmber items (MIT), shared and told apart by tint until the real art lands. `sell` is what the
# shop pays. Gear: `req` level, `slots` for scrolls. Scrolls: `fits` weapon or armor, `rate` of success, `plus`.
const ITEMS := {
	"wood_sword": {"name": "木劍", "kind": "weapon", "watk": 17, "req": 1, "slots": 7, "sell": 10, "icon": "short_sword_01", "tint": "c8a27a"},
	"iron_sword": {"name": "鐵劍", "kind": "weapon", "watk": 24, "req": 5, "slots": 7, "sell": 100, "icon": "katana_01", "tint": "ffffff"},
	"steel_blade": {"name": "鋼刃劍", "kind": "weapon", "watk": 32, "req": 12, "slots": 7, "sell": 1000, "icon": "katana_01", "tint": "9fd4ff"},
	"broad_sword": {"name": "闊刃劍", "kind": "weapon", "watk": 42, "req": 18, "slots": 7, "sell": 5000, "icon": "short_sword_01", "tint": "ffd27a"},
	"star_sword": {"name": "星紋劍", "kind": "weapon", "watk": 55, "req": 24, "slots": 7, "sell": 20000, "icon": "katana_01", "tint": "d9a8ff"},
	"cloth_cap": {"name": "布帽", "kind": "hat", "def": 6, "req": 5, "slots": 5, "sell": 60, "icon": "pouch_LVL_01", "tint": "ffffff"},
	"cloth_shirt": {"name": "布衣", "kind": "top", "def": 12, "req": 5, "slots": 5, "sell": 120, "icon": "backpack_LVL_01", "tint": "ffffff"},
	"cloth_shoes": {"name": "布鞋", "kind": "shoes", "def": 6, "req": 5, "slots": 5, "sell": 60, "icon": "rope_01", "tint": "ffffff"},
	"leather_cap": {"name": "皮帽", "kind": "hat", "def": 16, "req": 15, "slots": 5, "sell": 600, "icon": "pouch_LVL_02", "tint": "ffffff"},
	"leather_armor": {"name": "皮甲", "kind": "top", "def": 28, "req": 15, "slots": 5, "sell": 1200, "icon": "backpack_LVL_02", "tint": "ffffff"},
	"leather_boots": {"name": "皮靴", "kind": "shoes", "def": 14, "req": 15, "slots": 5, "sell": 500, "icon": "rope_01", "tint": "c8946a"},
	"iron_helm": {"name": "鐵盔", "kind": "hat", "def": 30, "req": 25, "slots": 5, "sell": 6000, "icon": "pouch_LVL_03", "tint": "ffffff"},
	"iron_mail": {"name": "鎖子甲", "kind": "top", "def": 48, "req": 25, "slots": 5, "sell": 11000, "icon": "backpack_LVL_03", "tint": "ffffff"},
	"iron_boots": {"name": "鐵靴", "kind": "shoes", "def": 24, "req": 25, "slots": 5, "sell": 5000, "icon": "rope_01", "tint": "a0b0c8"},
	"potion": {"name": "紅藥水", "kind": "use", "sell": 6, "icon": "potion_red_01", "tint": "ffffff"},
	"blue_potion": {"name": "藍藥水", "kind": "use", "sell": 7, "icon": "potion_blue_01", "tint": "ffffff"},
	"wscroll_100": {"name": "武器攻擊卷軸 100%", "kind": "scroll", "fits": "weapon", "rate": 1.0, "plus": 1, "sell": 1200, "icon": "tome_01", "tint": "ffd0a0"},
	"wscroll_60": {"name": "武器攻擊卷軸 60%", "kind": "scroll", "fits": "weapon", "rate": 0.6, "plus": 2, "sell": 3500, "icon": "tome_01", "tint": "ff9a6a"},
	"wscroll_10": {"name": "武器攻擊卷軸 10%", "kind": "scroll", "fits": "weapon", "rate": 0.1, "plus": 5, "sell": 8000, "icon": "tome_01", "tint": "ff5a5a"},
	"ascroll_100": {"name": "防具防禦卷軸 100%", "kind": "scroll", "fits": "armor", "rate": 1.0, "plus": 1, "sell": 500, "icon": "book_01", "tint": "c8e0ff"},
	"ascroll_60": {"name": "防具防禦卷軸 60%", "kind": "scroll", "fits": "armor", "rate": 0.6, "plus": 2, "sell": 1500, "icon": "book_01", "tint": "88b0ff"},
	"ascroll_10": {"name": "防具防禦卷軸 10%", "kind": "scroll", "fits": "armor", "rate": 0.1, "plus": 4, "sell": 4000, "icon": "book_01", "tint": "5a70ff"},
	# Materials: every monster drops its own (spec §4.4); sold to the shop, the main reason to carry a big bag.
	"green_shell": {"name": "綠蝸殼", "kind": "etc", "sell": 1, "icon": "crystal_01", "tint": "a0e890"},
	"blue_shell": {"name": "藍蝸殼", "kind": "etc", "sell": 2, "icon": "crystal_01", "tint": "90b8ff"},
	"sprout_leaf": {"name": "菇芽葉", "kind": "etc", "sell": 2, "icon": "roots_01", "tint": "ffffff"},
	"red_shell": {"name": "紅蝸殼", "kind": "etc", "sell": 6, "icon": "crystal_01", "tint": "ff9080"},
	"pig_bristle": {"name": "豬鬃", "kind": "etc", "sell": 7, "icon": "wheat_grains_01", "tint": "e8b088"},
	"spirit_dew": {"name": "水靈露", "kind": "etc", "sell": 6, "icon": "magic_dust_01", "tint": "90d8ff"},
	"spike_cap": {"name": "刺菇傘", "kind": "etc", "sell": 11, "icon": "spider_eggs_01", "tint": "ffffff"},
	"dead_branch": {"name": "枯木枝", "kind": "etc", "sell": 22, "icon": "roots_01", "tint": "b0a090"},
	"rot_spore": {"name": "腐菇粉", "kind": "etc", "sell": 15, "icon": "magic_dust_01", "tint": "a8d080"},
	"boar_tusk": {"name": "黑豬牙", "kind": "etc", "sell": 17, "icon": "rice_panicles_01", "tint": "c0c0c0"},
	"stardust": {"name": "星屑", "kind": "etc", "sell": 14, "icon": "magic_dust_01", "tint": "fff080"},
	"imp_eye": {"name": "小魔之眼", "kind": "etc", "sell": 24, "icon": "eyeball_01", "tint": "ffffff"},
	"feather": {"name": "羽猴羽毛", "kind": "etc", "sell": 38, "icon": "feathers_01", "tint": "ffffff"},
	"gel": {"name": "黏液結晶", "kind": "etc", "sell": 2, "icon": "crystal_01", "tint": "ffffff"},  # old saves only
}

## Town shop: [item, quantity, price]. Gear rows unlock at the item's level.
const SHOP := [["potion", 10, 250], ["blue_potion", 10, 300], ["wscroll_100", 1, 5000], ["wscroll_60", 1, 14000],
	["ascroll_100", 1, 2000], ["ascroll_60", 1, 6000],
	["iron_sword", 1, 2000], ["cloth_cap", 1, 1200], ["cloth_shirt", 1, 2500], ["cloth_shoes", 1, 1200],
	["steel_blade", 1, 40000], ["leather_cap", 1, 24000], ["leather_armor", 1, 48000], ["leather_boots", 1, 20000],
	["broad_sword", 1, 200000], ["iron_helm", 1, 240000], ["iron_mail", 1, 440000], ["iron_boots", 1, 200000],
	["star_sword", 1, 900000]]

# Monster roles (spec §4.4, docs/research/maple-idle/monster-design-2026-12-01.md): fodder (weak, many), standard,
# tank (slow heavy hits on a big HP pool, high defense, pays more) and hitter (fast hard hits, little HP).
# `atk` is seconds between its attacks. Placeholder names; `art` points at the local-only HAR sprites
# (art/placeholder_har, gitignored). Each drops its own material, the map's gear and, rarely, scrolls.
const MOBS := {
	"green_snail": {"name": "綠殼蝸", "role": "fodder", "pattern": "melee", "lv": 1, "hp": 8, "xp": 3, "meso": [3, 5], "def": 0, "dmg": [2, 4], "atk": 1.8,
		"art": 100100, "drops": [["green_shell", 0.45], ["potion", 0.02]]},
	"blue_snail": {"name": "藍殼蝸", "role": "standard", "pattern": "melee", "lv": 2, "hp": 15, "xp": 4, "meso": [6, 10], "def": 0, "dmg": [3, 5], "atk": 1.8,
		"art": 100101, "drops": [["blue_shell", 0.45], ["potion", 0.02]]},
	"sprout": {"name": "小菇", "role": "hitter", "pattern": "melee", "lv": 3, "hp": 18, "xp": 5, "meso": [6, 10], "def": 0, "dmg": [4, 7], "atk": 1.4,
		"art": 120100, "drops": [["sprout_leaf", 0.45], ["potion", 0.03], ["cloth_cap", 0.00015]]},
	"red_snail": {"name": "紅殼蝸", "role": "tank", "pattern": "melee", "lv": 5, "hp": 60, "xp": 16, "meso": [18, 30], "def": 4, "dmg": [5, 8], "atk": 2.4,
		"art": 130101, "drops": [["red_shell", 0.45], ["potion", 0.04], ["cloth_shoes", 0.0002], ["iron_sword", 0.00015], ["ascroll_60", 0.002]]},
	"piglet": {"name": "小野豬", "role": "hitter", "pattern": "heavy", "lv": 7, "hp": 60, "xp": 18, "meso": [21, 35], "def": 4, "dmg": [7, 10], "atk": 1.4,
		"art": 1210100, "drops": [["pig_bristle", 0.45], ["potion", 0.05], ["cloth_shirt", 0.0002], ["wscroll_60", 0.001]]},
	"water_spirit": {"name": "水靈", "role": "fodder", "pattern": "ranged", "lv": 10, "hp": 95, "xp": 18, "meso": [18, 28], "def": 5, "dmg": [8, 12], "atk": 1.8,
		"art": 1210103, "drops": [["spirit_dew", 0.45], ["blue_potion", 0.04], ["leather_cap", 0.0001], ["ascroll_60", 0.002]]},
	"spike_shroom": {"name": "刺頂菇", "role": "hitter", "pattern": "poison", "lv": 13, "hp": 170, "xp": 35, "meso": [30, 48], "def": 9, "dmg": [15, 21], "atk": 1.4,
		"art": 2110200, "drops": [["spike_cap", 0.45], ["potion", 0.05], ["steel_blade", 0.00015], ["wscroll_60", 0.002], ["wscroll_10", 0.001]]},
	"axe_stump": {"name": "斧樁妖", "role": "tank", "pattern": "heavy", "lv": 16, "hp": 520, "xp": 58, "meso": [60, 90], "def": 20, "dmg": [15, 20], "atk": 2.4,
		"art": 2130100, "drops": [["dead_branch", 0.45], ["potion", 0.06], ["leather_armor", 0.00015], ["ascroll_60", 0.003], ["ascroll_10", 0.001]]},
	"rot_shroom": {"name": "腐菇", "role": "standard", "pattern": "poison", "lv": 16, "hp": 330, "xp": 44, "meso": [42, 66], "def": 12, "dmg": [17, 23], "atk": 1.8,
		"art": 2230101, "drops": [["rot_spore", 0.45], ["blue_potion", 0.05], ["leather_boots", 0.00015], ["broad_sword", 0.0001]]},
	"dark_boar": {"name": "黑鬃豬", "role": "hitter", "pattern": "melee", "lv": 18, "hp": 360, "xp": 52, "meso": [48, 74], "def": 13, "dmg": [25, 33], "atk": 1.4,
		"art": 2230102, "drops": [["boar_tusk", 0.45], ["potion", 0.07], ["broad_sword", 0.00015], ["wscroll_60", 0.002], ["wscroll_10", 0.001]]},
	"star_pixie": {"name": "星屑精", "role": "fodder", "pattern": "ranged", "lv": 22, "hp": 380, "xp": 44, "meso": [40, 60], "def": 12, "dmg": [20, 27], "atk": 1.8,
		"art": 3230200, "drops": [["stardust", 0.45], ["blue_potion", 0.05], ["iron_boots", 0.0001], ["ascroll_10", 0.001]]},
	"imp": {"name": "小魔", "role": "hitter", "pattern": "ranged", "lv": 24, "hp": 600, "xp": 78, "meso": [66, 98], "def": 18, "dmg": [36, 46], "atk": 1.4,
		"art": 3230306, "drops": [["imp_eye", 0.45], ["potion", 0.07], ["iron_helm", 0.0001], ["star_sword", 0.0001], ["wscroll_10", 0.002]]},
	"wing_monkey": {"name": "羽猴", "role": "tank", "pattern": "heavy", "lv": 26, "hp": 1400, "xp": 120, "meso": [110, 160], "def": 32, "dmg": [27, 35], "atk": 2.4,
		"art": 4230101, "drops": [["feather", 0.45], ["potion", 0.07], ["iron_mail", 0.00015], ["star_sword", 0.00015], ["ascroll_60", 0.004]]},
}

# `walk` is the average seconds spent moving between kills (walking, jumping onto platforms, dropping down).
# ponytail: calibrated with tools/calibrate_walk.gd against the live field; tests/test_hunt_field.gd guards the
# gap. Re-measure after changing a map scene, spawn points or run speed. `tint` grades the shared parallax.
const MAPS := {
	"town": {"name": "營地", "min_lv": 1, "walk": 0.0, "mobs": {}, "tint": "ffffff", "town": true},
	"trail": {"name": "營地外林道", "min_lv": 1, "walk": 0.84, "mobs": {"green_snail": 4, "blue_snail": 3, "sprout": 2},
		"tint": "ffffff"},
	"ridge": {"name": "高台草原", "min_lv": 5, "walk": 1.29, "mobs": {"red_snail": 4, "piglet": 4}, "tint": "fff0d8"},
	"mushwood": {"name": "菇菇深林", "min_lv": 10, "walk": 0.78, "mobs": {"water_spirit": 5, "spike_shroom": 4},
		"tint": "c8e8c8"},
	"ruins": {"name": "枯木遺跡", "min_lv": 15, "walk": 0.86, "mobs": {"axe_stump": 3, "rot_shroom": 3, "dark_boar": 3},
		"tint": "d8d0c8"},
	"starfall": {"name": "星光坡", "min_lv": 22, "walk": 0.88, "mobs": {"star_pixie": 3, "imp": 3, "wing_monkey": 3},
		"tint": "9aa0d8", "night": true},
}

const JOBS := {
	"beginner": {"name": "初心者", "tier": 0, "parent": ""},
	"warrior": {"name": "劍士", "tier": 1, "parent": "beginner", "lv": 10, "req": {"str": 35}},
	"fighter": {"name": "狂戰士", "tier": 2, "parent": "warrior", "lv": 30, "req": {}},
	"page": {"name": "騎士", "tier": 2, "parent": "warrior", "lv": 30, "req": {}},
}

# Values scale linearly with the skill level: [at level 0, per level]. Attack skills replace the basic swing when
# MP allows; buffs recast themselves when they run out; passives always apply.
const SKILLS := {
	"power_strike": {"name": "強力攻擊", "job": "warrior", "kind": "attack", "max": 20, "mult": [1.6, 0.05], "mp": [3, 0.1],
		"text": "單體攻擊，傷害 %d%%"},
	"iron_body": {"name": "鐵壁", "job": "warrior", "kind": "buff", "max": 10, "guard": [0.0, 0.02], "mp": [10, 0], "time": 120,
		"text": "受到傷害 -%d%%，%d 秒"},
	"hp_boost": {"name": "生命強化", "job": "warrior", "kind": "passive", "max": 10, "hp_pct": [0.0, 0.03],
		"text": "最大 HP +%d%%"},
	"hp_recovery": {"name": "恢復強化", "job": "warrior", "kind": "passive", "max": 10, "regen": [0.0, 0.3],
		"text": "每秒回復 HP +%.1f"},
	"rage": {"name": "憤怒之火", "job": "fighter", "kind": "buff", "max": 20, "watk": [0.0, 1.0], "mp": [20, 0], "time": 160,
		"text": "攻擊力 +%d，%d 秒"},
	"blade_mastery": {"name": "劍術精通", "job": "fighter", "kind": "passive", "max": 20, "mastery": [0.0, 0.025],
		"text": "熟練度 +%d%%（提高最低傷害）"},
	"final_attack": {"name": "終極攻擊", "job": "fighter", "kind": "passive", "max": 20, "extra": [0.0, 0.02],
		"text": "%d%% 機率追加一擊"},
	"power_guard": {"name": "神聖守護", "job": "page", "kind": "buff", "max": 20, "guard": [0.0, 0.015], "mp": [18, 0], "time": 120,
		"text": "受到傷害 -%d%%，%d 秒"},
	"guard_mastery": {"name": "劍盾精通", "job": "page", "kind": "passive", "max": 20, "mastery": [0.0, 0.025],
		"text": "熟練度 +%d%%（提高最低傷害）"},
	"spirit_regen": {"name": "鬥志回復", "job": "page", "kind": "passive", "max": 20, "regen": [0.0, 0.5],
		"text": "每秒回復 HP +%.1f"},
}
## Auto-learn order: each skill to its max before the next (skills not in the job line are skipped).
const SKILL_ORDER := ["power_strike", "hp_boost", "iron_body", "hp_recovery", "rage", "blade_mastery", "final_attack",
	"power_guard", "guard_mastery", "spirit_regen"]


static func new_save(seed: int, now: float) -> Dictionary:
	var s := {"v": SAVE_VERSION, "lv": 1, "xp": 0, "str": 12, "dex": 5, "meso": 0,
		"equip": {"weapon": new_gear("wood_sword")}, "gear": [], "bag": {"potion": START_POTIONS}, "bag_slots": BAG_START,
		"auto_blue": true, "restock": {"potion": 200, "blue_potion": 100}, "poison": [], "map": "trail", "kills": 0, "hp": 0.0, "dead": false,
		"ap": 0, "plan": default_plan(), "job": "beginner", "sp": 0, "skills": {}, "main": "", "skill_auto": true,
		"mp": 0.0, "buffs": {}, "seed": seed, "saved_at": now}
	s.hp = float(max_hp(s))
	s.mp = float(max_mp(s))
	return s


## Auto stat plan: raise DEX to `dex_to`, then put the rest into `rest` ("str", "dex" or "keep" for manual).
static func default_plan() -> Dictionary:
	return {"auto": true, "dex_to": 15, "rest": "str"}


## Upgrades an older save in place. Returns false when it cannot be read.
static func migrate(s: Dictionary) -> bool:
	if s.get("v") == 1:
		s.hp = float(base_hp(s.lv))
		s.dead = false
		s.bag["potion"] = s.bag.get("potion", 0) + START_POTIONS
		s.v = 2
	if s.get("v") == 2:
		s.ap = 0
		s.plan = default_plan()
		s.v = 3
	if s.get("v") == 3:
		s.merge({"job": "beginner", "sp": 0, "skills": {}, "main": "", "skill_auto": true, "mp": 0.0, "buffs": {}})
		s.mp = float(max_mp(s))
		s.v = 4
	if s.get("v") == 4:
		s.equip = {"weapon": new_gear(s.weapon)}
		s.erase("weapon")
		s.gear = []
		for key in s.bag.keys():
			if is_gear(key):
				for i in s.bag[key]:
					s.gear.append(new_gear(key))
				s.bag.erase(key)
		s.merge({"bag_slots": BAG_START, "auto_blue": true})
		s.v = 5
	if s.get("v") == 5:
		for g in s.gear + s.equip.values():
			g.stat = gear_base(g.id)
		s.merge({"restock": {"potion": 200, "blue_potion": 100}, "poison": []})
		s.v = 6
	return s.get("v") == SAVE_VERSION


static func xp_to_next(lv: int) -> int:
	# Cubic, steeper after Lv.10 so the later maps last; pace measured by tools/progression.gd (spec §4.2).
	return roundi(11.0 * pow(lv, 3.0) * maxf(1.0, pow(lv / 10.0, 1.2))) + 4


# --- jobs and skills ---------------------------------------------------------------------------------------

## Job ids from the beginner up to the current job.
static func lineage(job: String) -> Array:
	var line := []
	while job != "":
		line.push_front(job)
		job = JOBS[job].parent
	return line


## Skills of the character's job line, in SKILL_ORDER.
static func job_skills(s: Dictionary) -> Array:
	var line := lineage(s.job)
	return SKILL_ORDER.filter(func(id): return SKILLS[id].job in line)


static func skill_level(s: Dictionary, id: String) -> int:
	return s.skills.get(id, 0)


## A skill parameter at the character's level of that skill (0 when not learned).
static func skill_value(s: Dictionary, id: String, key: String) -> float:
	var lv := skill_level(s, id)
	if lv <= 0:
		return 0.0
	var v: Array = SKILLS[id][key]
	return v[0] + v[1] * lv


## Next jobs this character could take, each {"job", "ok", "why"}.
static func job_options(s: Dictionary) -> Array:
	var out := []
	for id in JOBS:
		var j: Dictionary = JOBS[id]
		if j.parent != s.job:
			continue
		var why := ""
		if s.lv < j.lv:
			why = "需要 Lv.%d" % j.lv
		for stat in j.req:
			if s[stat] < j.req[stat]:
				why = "需要 %s %d" % [{"str": "力量", "dex": "敏捷"}[stat], j.req[stat]]
		out.append({"job": id, "ok": why == "", "why": why})
	return out


static func advance(s: Dictionary, job: String) -> bool:
	for o in job_options(s):
		if o.job == job and o.ok:
			s.job = job
			s.sp += SP_PER_LEVEL
			apply_skill_plan(s)
			return true
	return false


## Manual +1 skill level. Returns false without SP, at max, or outside the job line.
static func learn(s: Dictionary, id: String) -> bool:
	if s.sp <= 0 or id not in job_skills(s) or skill_level(s, id) >= SKILLS[id].max:
		return false
	s.skills[id] = skill_level(s, id) + 1
	s.sp -= 1
	if s.main == "" and SKILLS[id].kind == "attack":
		s.main = id
	return true


static func apply_skill_plan(s: Dictionary) -> void:
	if not s.skill_auto:
		return
	for id in job_skills(s):
		while s.sp > 0 and skill_level(s, id) < SKILLS[id].max:
			learn(s, id)


# --- derived stats -----------------------------------------------------------------------------------------

static func base_hp(lv: int) -> int:
	return 50 + (lv - 1) * 18


static func max_hp(s: Dictionary) -> int:
	return roundi(base_hp(s.lv) * (1.0 + skill_value(s, "hp_boost", "hp_pct")))


static func max_mp(s: Dictionary) -> int:
	return 10 + s.lv * 4


## HP regenerated per second (always on, fighting or not).
static func regen(s: Dictionary) -> float:
	return 0.5 + 0.1 * s.lv + skill_value(s, "hp_recovery", "regen") + skill_value(s, "spirit_regen", "regen")


static func mp_regen(s: Dictionary) -> float:
	return 1.0 + 0.1 * s.lv


static func mastery(s: Dictionary) -> float:
	return BASE_MASTERY + skill_value(s, "blade_mastery", "mastery") + skill_value(s, "guard_mastery", "mastery")


## Buff ids the character has learned.
static func learned_buffs(s: Dictionary) -> Array:
	return job_skills(s).filter(func(id): return SKILLS[id].kind == "buff" and skill_level(s, id) > 0)


## Share of time each learned buff is up offline: buffs recast first, as far as MP regen (or blue potions) pays.
static func buff_uptime(s: Dictionary) -> float:
	var cost := _buff_cost(s)
	return 1.0 if cost <= 0.0 or uses_blue(s) else minf(1.0, mp_regen(s) / cost)


## True when auto blue potions are on and in the bag, and something spends MP: skills never run dry.
static func uses_blue(s: Dictionary) -> bool:
	return s.auto_blue and s.bag.get("blue_potion", 0) > 0 and (_main_cost(s) > 0.0 or not learned_buffs(s).is_empty())


static func _main_cost(s: Dictionary) -> float:
	return skill_value(s, s.main, "mp") if s.main != "" else 0.0


## Buff strength: live buffs when `live` (s.buffs has time left), else the offline average (uptime × value).
static func buff_value(s: Dictionary, key: String, live: bool) -> float:
	var total := 0.0
	var up := buff_uptime(s)
	for id in learned_buffs(s):
		if not SKILLS[id].has(key):
			continue
		if live:
			total += skill_value(s, id, key) if s.buffs.get(id, 0.0) > 0.0 else 0.0
		else:
			total += up * skill_value(s, id, key)
	return total


static func watk(s: Dictionary, live := true) -> float:
	return gear_power(s.equip.weapon) + buff_value(s, "watk", live)


static func weapon_id(s: Dictionary) -> String:
	return s.equip.weapon.id


## Armor points from the hat, top and shoes (base + scrolls); each takes ARMOR_FACTOR off every monster hit.
static func armor(s: Dictionary) -> int:
	var total := 0
	for slot in ["hat", "top", "shoes"]:
		if s.equip.has(slot):
			total += gear_power(s.equip[slot])
	return total


static func damage_range(s: Dictionary, live := true) -> Vector2i:
	var w := watk(s, live)
	var top := floori((s.str * 4 + s.dex) * w / 100.0)
	var low := floori((s.str * 4 * 0.9 * mastery(s) + s.dex) * w / 100.0)
	low = mini(maxi(1, low), maxi(1, top))
	return Vector2i(low, maxi(low, top))


# --- live combat -------------------------------------------------------------------------------------------

## Regen and buff timers for `dt` seconds; recasts buffs that ran out when MP allows. Returns the buff ids cast.
static func tick(s: Dictionary, dt: float) -> Array:
	var cast := []
	if s.dead:
		return cast
	s.hp = minf(max_hp(s), s.hp + regen(s) * dt)
	s.mp = minf(max_mp(s), s.mp + mp_regen(s) * dt)
	for id in learned_buffs(s):
		var left: float = s.buffs.get(id, 0.0) - dt
		if left <= 0.0 and s.mp >= skill_value(s, id, "mp"):
			s.mp -= skill_value(s, id, "mp")
			left = SKILLS[id].time
			cast.append(id)
		s.buffs[id] = maxf(0.0, left)
	return cast


## One attack on a monster: the main skill when MP allows, else the basic swing; final attack may add a hit.
## Returns {"hits": [{"dmg", "crit"}], "skill": id or ""}.
static func attack(s: Dictionary, mob_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var skill := ""
	var mult := 1.0
	if s.main != "" and skill_level(s, s.main) > 0 and s.mp - _buff_reserve(s) >= skill_value(s, s.main, "mp"):
		skill = s.main
		s.mp -= skill_value(s, skill, "mp")
		mult = skill_value(s, skill, "mult")
	var hits := [_roll(s, mob_id, mult, rng)]
	if rng.randf() < skill_value(s, "final_attack", "extra"):
		hits.append(_roll(s, mob_id, 1.0, rng))
	return {"hits": hits, "skill": skill}


## MP held back for buffs that run out within 5 s, so the main skill never starves them (buffs come first, as
## in the closed form's uptime model).
static func _buff_reserve(s: Dictionary) -> float:
	var reserve := 0.0
	for id in learned_buffs(s):
		if s.buffs.get(id, 0.0) < 5.0:
			reserve = maxf(reserve, skill_value(s, id, "mp"))
	return reserve


## Basic swing only (kept for tests and simple callers).
static func hit(s: Dictionary, mob_id: String, rng: RandomNumberGenerator) -> Dictionary:
	return _roll(s, mob_id, 1.0, rng)


static func _roll(s: Dictionary, mob_id: String, mult: float, rng: RandomNumberGenerator) -> Dictionary:
	var r := damage_range(s)
	var roll := float(rng.randi_range(r.x, r.y)) * mult
	var crit := rng.randf() < CRIT_CHANCE
	if crit:
		roll *= CRIT_MULT
	return {"dmg": maxi(1, floori(roll) - MOBS[mob_id].def), "crit": crit}


## One monster attack on the player, after live guard buffs and armor. `heavy` (decided ahead, so the live field
## can telegraph it: roll_heavy()) multiplies the roll. Poison is added separately: add_poison().
static func mob_damage(s: Dictionary, mob_id: String, rng: RandomNumberGenerator, heavy := false) -> int:
	var d: Array = MOBS[mob_id].dmg
	var roll := rng.randi_range(d[0], d[1]) * (HEAVY_MULT if heavy else 1)
	return _hurt(roll, 1.0 - buff_value(s, "guard", true), ARMOR_FACTOR * armor(s))


static func roll_heavy(mob_id: String, rng: RandomNumberGenerator) -> bool:
	return MOBS[mob_id].pattern == "heavy" and rng.randf() < HEAVY_CHANCE


## After a hit from a poisonous monster: POISON_SHARE of that hit, spread over POISON_SECONDS (stacks per hit).
static func add_poison(s: Dictionary, mob_id: String, dmg: int) -> void:
	var total := roundi(dmg * POISON_SHARE)
	if MOBS[mob_id].pattern == "poison" and total > 0:
		s.poison.append([total / POISON_SECONDS, POISON_SECONDS])


## Poison ticking for `dt` seconds. Returns the HP lost; true death goes through take_damage().
static func poison_tick(s: Dictionary, dt: float) -> float:
	if s.dead or s.poison.is_empty():
		return 0.0
	var lost := 0.0
	for p in s.poison:
		var t := minf(dt, p[1])
		lost += p[0] * t
		p[1] -= t
	s.poison = s.poison.filter(func(p): return p[1] > 0.0)
	if lost >= s.hp:
		take_damage(s, ceili(s.hp))
	else:
		s.hp -= lost
	return lost


## Seconds a monster attacks before the player is in melee reach (ranged monsters shoot while they walk in).
static func lead_time(mob_id: String) -> float:
	return (RANGED_REACH - MELEE_REACH) / RUN_SPEED if MOBS[mob_id].pattern == "ranged" else 0.0


static func _hurt(roll: int, guard_mult: float, armor_cut: float) -> int:
	return maxi(1, roundi(roll * guard_mult - armor_cut))


## Drinks a blue potion when MP can't pay for the main skill plus buffs about to recast (auto blue on).
## Returns the MP restored (0 when none was drunk).
static func auto_mana(s: Dictionary) -> int:
	if not s.auto_blue or s.dead:
		return 0
	var need := _main_cost(s) + _buff_reserve(s)
	if need <= 0.0 or s.mp >= need:
		return 0
	return drink_mana(s)


static func drink_mana(s: Dictionary) -> int:
	var top := max_mp(s)
	if s.dead or s.mp >= top or s.bag.get("blue_potion", 0) <= 0:
		return 0
	s.bag.blue_potion -= 1
	var before: float = s.mp
	s.mp = minf(top, s.mp + BLUE_HEAL)
	return roundi(s.mp - before)


# --- closed form -------------------------------------------------------------------------------------------

## Per-attack damage moments Vector2(mean, mean of squares) against a monster, mixing the main skill (used a
## share `f` of attacks) with the basic swing, plus final attack's chance of an extra basic hit.
static func attack_moments(s: Dictionary, mob_id: String, f: float) -> Vector2:
	var r := damage_range(s, false)
	var def: int = MOBS[mob_id].def
	var mult := skill_value(s, s.main, "mult") if s.main != "" else 1.0
	var basic := Vector2.ZERO
	var skill := Vector2.ZERO
	for d in range(r.x, r.y + 1):
		basic += _moments(d, 1.0, def)
		skill += _moments(d, mult, def)
	basic /= r.y - r.x + 1
	skill /= r.y - r.x + 1
	var main := basic.lerp(skill, f)
	var e := skill_value(s, "final_attack", "extra")
	return Vector2(main.x + e * basic.x, main.y + e * (basic.y + 2.0 * main.x * basic.x))


## Vector2(mean, mean of squares) of one roll `d` times `mult` with the crit chance, after defense.
static func _moments(d: int, mult: float, def: int) -> Vector2:
	var normal := maxi(1, floori(d * mult) - def)
	var crit := maxi(1, floori(d * mult * CRIT_MULT) - def)
	return Vector2((1.0 - CRIT_CHANCE) * normal + CRIT_CHANCE * crit,
		(1.0 - CRIT_CHANCE) * normal * normal + CRIT_CHANCE * crit * crit)


## Expected attacks to kill, with the renewal overshoot (the last hit overkills: E[X²] / 2E[X]²).
static func expected_hits(s: Dictionary, mob_id: String, f := 0.0) -> float:
	var m := attack_moments(s, mob_id, f)
	return maxf(1.0, MOBS[mob_id].hp / m.x + m.y / (2.0 * m.x * m.x))


## Everything the closed form needs for this map at the current build:
##   rate: kills per second; shares: each mob's share of kills; hp_per_kill: HP potions must cover per kill;
##   skill_share: share of attacks that use the main skill (MP-limited); blue_per_kill: blue potions per kill.
##
## HP wanders between the potion threshold and full: monster hits push it down, regen pushes it up and is
## wasted at full HP. Treating HP as a reflected random walk with drift μ and variance σ² per kill over the band
## D (threshold → full), the long-run push needed at the bottom is μ / (1 − e^(−2μD/σ²)) (σ²/2D when μ = 0).
## Skill use: MP regen left after buffs pays for the main skill; f = min(1, regen × cycle / (attacks × cost)),
## iterated because the attacks per kill depend on f. With blue potions f = 1 and the potions pay the MP that
## regen doesn't. Still O(1) per call.
static func kill_rate(s: Dictionary, map_id: String) -> Dictionary:
	var spawns: Dictionary = MAPS[map_id].mobs
	if spawns.is_empty():
		return {"rate": 0.0, "shares": {}, "hp_per_kill": 0.0, "skill_share": 0.0, "blue_per_kill": 0.0}
	var total := 0.0
	for id in spawns:
		total += spawns[id]
	var walk: float = MAPS[map_id].walk
	var cost := _main_cost(s)
	var blue := uses_blue(s)
	var spare := maxf(0.0, mp_regen(s) - _buff_cost(s) * buff_uptime(s))
	var f := 1.0 if cost > 0.0 else 0.0
	var attacks := 0.0
	var cycle := 0.0
	for i in 4:
		attacks = 0.0
		cycle = 0.0
		for id in spawns:
			var h := expected_hits(s, id, f)
			attacks += spawns[id] / total * h
			cycle += spawns[id] / total * (h * ATTACK_INTERVAL + walk)
		if cost > 0.0 and not blue:
			f = minf(1.0, spare * cycle / (attacks * cost))
	var blue_per_kill := 0.0
	if blue:
		blue_per_kill = maxf(0.0, attacks * cost + (_buff_cost(s) - mp_regen(s)) * cycle) / BLUE_HEAL
	var shares := {}
	var mean_time := 0.0
	var nets := {}
	var vars := {}
	var hp_regen := regen(s)
	var guard := 1.0 - buff_value(s, "guard", false)
	var cut := ARMOR_FACTOR * armor(s)
	for id in spawns:
		var ratio: float = ATTACK_INTERVAL / MOBS[id].atk
		shares[id] = spawns[id] / total
		var m := attack_moments(s, id, f)
		var hits := expected_hits(s, id, f)
		mean_time += shares[id] * (hits * ATTACK_INTERVAL + walk)
		var hits_var: float = MOBS[id].hp * maxf(0.0, m.y - m.x * m.x) / pow(m.x, 3.0)  # renewal CLT
		var d: Array = MOBS[id].dmg
		var pattern: String = MOBS[id].pattern
		var heavy := HEAVY_CHANCE if pattern == "heavy" else 0.0
		var poison := POISON_SHARE if pattern == "poison" else 0.0
		var dmg_mean := 0.0
		var dmg_sq := 0.0
		for roll in range(d[0], d[1] + 1):
			for h in [[1, 1.0 - heavy], [HEAVY_MULT, heavy]]:
				var x := float(_hurt(roll * h[0], guard, cut))
				x += roundi(x * poison)
				dmg_mean += h[1] * x
				dmg_sq += h[1] * x * x
		dmg_mean /= d[1] - d[0] + 1
		var dmg_var: float = dmg_sq / (d[1] - d[0] + 1) - dmg_mean * dmg_mean
		var mob_attacks: float = hits * ratio + lead_time(id) / MOBS[id].atk
		var mob_attacks_var := hits_var * ratio * ratio + 1.0 / 6.0  # + the fractional attack at the end
		var loss_var: float = mob_attacks * dmg_var + mob_attacks_var * dmg_mean * dmg_mean
		var regen_var := pow(hp_regen * ATTACK_INTERVAL, 2.0) * hits_var
		var cov := dmg_mean * ratio * hp_regen * ATTACK_INTERVAL * hits_var
		nets[id] = mob_attacks * dmg_mean
		vars[id] = maxf(0.0, loss_var + regen_var - 2.0 * cov)
	var rate := minf(1.0 / mean_time, total / RESPAWN_SECONDS)
	var mu := -hp_regen / rate
	var second := 0.0
	for id in spawns:
		mu += shares[id] * nets[id]
	for id in spawns:
		var net_i: float = nets[id] - hp_regen / rate
		second += shares[id] * (vars[id] + net_i * net_i)
	var sigma2 := maxf(1e-6, second - mu * mu)
	var band := max_hp(s) * (1.0 - POTION_AT)
	var x := 2.0 * mu * band / sigma2
	var hp_per_kill := 0.0
	if absf(x) < 1e-6:
		hp_per_kill = sigma2 / (2.0 * band)
	elif x > -60.0:
		hp_per_kill = mu / (1.0 - exp(-x))
	return {"rate": rate, "shares": shares, "hp_per_kill": hp_per_kill, "skill_share": f, "blue_per_kill": blue_per_kill}


static func _buff_cost(s: Dictionary) -> float:
	var cost := 0.0
	for id in learned_buffs(s):
		cost += skill_value(s, id, "mp") / SKILLS[id].time
	return cost


static func xp_rate(s: Dictionary, map_id: String) -> float:
	var k := kill_rate(s, map_id)
	var per_kill := 0.0
	for id in k.shares:
		per_kill += k.shares[id] * MOBS[id].xp
	return k.rate * per_kill * 3600.0


# --- rewards, stats, items ---------------------------------------------------------------------------------

## One kill's rewards. `items` counts everything (for reports); dropped gear also comes as rolled pieces in `gear`.
static func kill_rewards(mob_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var mob: Dictionary = MOBS[mob_id]
	var items := {}
	var gear := []
	for drop in mob.drops:
		if rng.randf() < drop[1]:
			items[drop[0]] = items.get(drop[0], 0) + 1
			if is_gear(drop[0]):
				gear.append(new_gear(drop[0], rng))
	var meso := rng.randi_range(mob.meso[0], mob.meso[1]) if rng.randf() < MESO_CHANCE else 0
	return {"kills": 1, "xp": mob.xp, "meso": meso, "items": items, "gear": gear}


## Applies rewards. Returns {"levels": gained, "equipped": item key or "", "lost": {item: count the full bag left}}.
## Gear comes as rolled pieces in r.gear; a gear key in r.items without r.gear gets the shop value.
static func gain(s: Dictionary, r: Dictionary) -> Dictionary:
	var before: int = s.lv
	s.kills += r.get("kills", 0)
	s.meso += r.meso
	s.xp += r.xp
	while s.xp >= xp_to_next(s.lv):
		s.xp -= xp_to_next(s.lv)
		s.lv += 1
		s.ap += AP_PER_LEVEL
		if JOBS[s.job].tier >= 1:
			s.sp += SP_PER_LEVEL
	apply_plan(s)
	apply_skill_plan(s)
	var out := {"levels": s.lv - before, "equipped": "", "lost": {}}
	if out.levels > 0:
		out.equipped = auto_equip(s)
	var pieces: Array = r.get("gear", [])
	for key in r.items:
		if is_gear(key) and r.has("gear"):
			continue
		if is_gear(key):
			for i in r.items[key]:
				pieces.append(new_gear(key))
			continue
		_add(out.lost, key, _take(s, key, r.items[key]))
	for g in pieces:
		if _better(s, g):
			_wear(s, g)
			out.equipped = g.id
		elif room_for(s, g.id) > 0:
			s.gear.append(g)
		else:
			_add(out.lost, g.id, 1)
	return out


# --- bag and gear ------------------------------------------------------------------------------------------

static func is_gear(key: String) -> bool:
	return ITEMS[key].kind in EQUIP_SLOTS


## A new piece: the shop value, or with `rng` (a drop) rolled within ±DROP_SPREAD, triangular.
static func new_gear(key: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var stat := gear_base(key)
	if rng:
		var spread := maxi(1, roundi(stat * DROP_SPREAD))
		stat = maxi(1, stat + roundi((rng.randf() + rng.randf() - 1.0) * (spread + 0.49)))
	return {"id": key, "slots": ITEMS[key].slots, "ups": 0, "plus": 0, "stat": stat}


## The shop value: attack for weapons, defense for armor.
static func gear_base(key: String) -> int:
	return ITEMS[key].get("watk", ITEMS[key].get("def", 0))


## Weapon attack or armor defense of this piece, its roll and scrolls included.
static func gear_power(g: Dictionary) -> int:
	return g.stat + g.plus


static func slots_used(s: Dictionary) -> int:
	var n: int = s.gear.size()
	for key in s.bag:
		n += ceili(s.bag[key] / float(STACK))
	return n


## How many of `key` still fit: the open stack's space plus free slots (one gear piece per slot).
static func room_for(s: Dictionary, key: String) -> int:
	var free := maxi(0, s.bag_slots - slots_used(s))
	if is_gear(key):
		return free
	var held: int = s.bag.get(key, 0)
	return (STACK - held % STACK) % STACK + free * STACK


## Wearable now and stronger than what that slot holds.
static func _better(s: Dictionary, g: Dictionary) -> bool:
	var slot: String = ITEMS[g.id].kind
	return ITEMS[g.id].req <= s.lv and (not s.equip.has(slot) or gear_power(g) > gear_power(s.equip[slot]))


## Wears gear `g`; the piece it replaces goes to the bag (even over capacity: worn gear is never destroyed).
static func _wear(s: Dictionary, g: Dictionary) -> void:
	var slot: String = ITEMS[g.id].kind
	if s.equip.has(slot):
		s.gear.append(s.equip[slot])
	s.equip[slot] = g


## Puts on the best wearable gear from the bag (after a level-up unlocks it). Returns the last item put on.
static func auto_equip(s: Dictionary) -> String:
	var worn := ""
	for g in s.gear.duplicate():
		if _better(s, g):
			s.gear.erase(g)
			_wear(s, g)
			worn = g.id
	return worn


## Puts potions, scrolls or materials in the bag as far as there is room. Returns how many didn't fit.
static func _take(s: Dictionary, key: String, n: int) -> int:
	var fit := mini(n, room_for(s, key))
	_add(s.bag, key, fit)
	return n - fit


## Wears the bag's piece at `index` (the worn one goes back to the bag). Returns "" or why not.
static func equip_from_bag(s: Dictionary, index: int) -> String:
	var g: Dictionary = s.gear[index]
	if ITEMS[g.id].req > s.lv:
		return "需要 Lv.%d" % ITEMS[g.id].req
	s.gear.remove_at(index)
	_wear(s, g)
	return ""


## Buys potions up to s.restock[key] as far as meso and the bag allow (shop only). Returns how many.
static func restock(s: Dictionary, key: String) -> int:
	var row: Array = SHOP[SHOP.find(SHOP.filter(func(r): return r[0] == key)[0])]
	var unit: float = float(row[2]) / row[1]
	var n := mini(mini(s.restock[key] - s.bag.get(key, 0), room_for(s, key)), floori(s.meso / unit))
	if n <= 0:
		return 0
	s.meso -= ceili(n * unit)
	_add(s.bag, key, n)
	return n


## Buys SHOP[index]. Returns "" on success, else why not.
static func buy(s: Dictionary, index: int) -> String:
	var row: Array = SHOP[index]
	var key: String = row[0]
	if ITEMS[key].get("req", 1) > s.lv:
		return "需要 Lv.%d" % ITEMS[key].req
	if s.meso < row[2]:
		return "楓幣不足（需要 %d）" % row[2]
	if room_for(s, key) < row[1] and not (is_gear(key) and _better(s, new_gear(key))):
		return "背包滿了"
	s.meso -= row[2]
	gain(s, {"xp": 0, "meso": 0, "items": {key: row[1]}})
	return ""


static func buy_potions(s: Dictionary, n: int) -> bool:
	if s.meso < n * POTION_PRICE or room_for(s, "potion") < n:
		return false
	s.meso -= n * POTION_PRICE
	_add(s.bag, "potion", n)
	return true


## Sells the whole stack of `key`. Returns the meso earned.
static func sell(s: Dictionary, key: String) -> int:
	var earned: int = s.bag.get(key, 0) * ITEMS[key].sell
	s.bag.erase(key)
	s.meso += earned
	return earned


static func sell_gear(s: Dictionary, index: int) -> int:
	var g: Dictionary = s.gear.pop_at(index)
	s.meso += ITEMS[g.id].sell
	return ITEMS[g.id].sell


## Sells every material. Returns the meso earned.
static func sell_materials(s: Dictionary) -> int:
	var earned := 0
	for key in s.bag.keys():
		if ITEMS[key].kind == "etc":
			earned += sell(s, key)
	return earned


## Price of the next bag expansion (×3 each time), or 0 at the cap.
static func bag_price(s: Dictionary) -> int:
	if s.bag_slots >= BAG_MAX:
		return 0
	return BAG_PRICE * roundi(pow(3.0, (s.bag_slots - BAG_START) / BAG_STEP))


static func expand_bag(s: Dictionary) -> String:
	var price := bag_price(s)
	if price == 0:
		return "背包已經最大了"
	if s.meso < price:
		return "楓幣不足（需要 %d）" % price
	s.meso -= price
	s.bag_slots += BAG_STEP
	return ""


## Reads a scroll onto the worn gear in `slot`: uses the scroll and one upgrade slot either way; on success adds
## its plus. Returns "success", "fail", or why it can't be used.
static func scroll(s: Dictionary, slot: String, key: String, rng: RandomNumberGenerator) -> String:
	if not s.equip.has(slot):
		return "沒有裝備"
	var g: Dictionary = s.equip[slot]
	if ITEMS[key].get("fits", "") != ("weapon" if slot == "weapon" else "armor"):
		return "卷軸不適用"
	if g.slots <= 0:
		return "沒有可強化次數了"
	if s.bag.get(key, 0) <= 0:
		return "沒有這張卷軸"
	s.bag[key] -= 1
	if s.bag[key] == 0:
		s.bag.erase(key)
	g.slots -= 1
	if rng.randf() >= ITEMS[key].rate:
		return "fail"
	g.ups += 1
	g.plus += ITEMS[key].plus
	return "success"


## Spends AP by the auto plan (also runs offline, inside gain()). Leaves AP alone when the plan is off.
static func apply_plan(s: Dictionary) -> void:
	var plan: Dictionary = s.plan
	if not plan.auto:
		return
	while s.ap > 0:
		if s.dex < plan.dex_to:
			s.dex += 1
		elif plan.rest == "keep":
			return
		else:
			s[plan.rest] += 1
		s.ap -= 1


## Manual +1 to "str" or "dex". Returns false when there is no AP left.
static func allocate(s: Dictionary, stat: String) -> bool:
	if s.ap <= 0 or stat not in ["str", "dex"]:
		return false
	s[stat] += 1
	s.ap -= 1
	return true


## Drinks one potion when HP is under the threshold. Returns the HP healed (0 when none was drunk).
static func auto_potion(s: Dictionary) -> int:
	if s.hp >= max_hp(s) * POTION_AT:
		return 0
	return drink_potion(s)


## Drinks one potion now (manual quick slot). Returns the HP healed (0 when full, dead or out of potions).
static func drink_potion(s: Dictionary) -> int:
	var top := max_hp(s)
	if s.dead or s.hp >= top or s.bag.get("potion", 0) <= 0:
		return 0
	s.bag.potion -= 1
	var before: float = s.hp
	s.hp = minf(top, s.hp + POTION_HEAL)
	return roundi(s.hp - before)


## Applies a monster hit. Returns true when it killed the player (XP penalty applied).
static func take_damage(s: Dictionary, amount: int) -> bool:
	s.hp = maxf(0.0, s.hp - amount)
	if s.hp > 0.0:
		return false
	s.dead = true
	s.xp = maxi(0, s.xp - roundi(xp_to_next(s.lv) * DEATH_XP_LOSS))
	return true


static func revive(s: Dictionary) -> void:
	s.dead = false
	s.poison = []
	s.hp = float(max_hp(s))
	s.mp = float(max_mp(s))


## Pays `seconds` of away time (capped at 24 h) in closed form. Deterministic for a given save.
## A dead character earns nothing; time in town only refills HP and MP. Running out of potions can kill the
## character partway; the rest of the time is lost. Blue potions keep skills up until they run out. Drops that
## don't fit the bag are lost.
## Returns {seconds, kills, xp, meso, items, lost, levels, equipped, potions, blues, died, died_after}.
static func settle(s: Dictionary, seconds: float, now: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, s.saved_at])
	var left := clampf(seconds, 0.0, OFFLINE_CAP)
	var report := {"seconds": left, "kills": 0, "xp": 0, "meso": 0, "items": {}, "lost": {}, "levels": 0, "equipped": "",
		"potions": 0, "blues": 0, "died": false, "died_after": 0.0}
	var carry := 0.0
	var guard := 0
	if MAPS[s.map].mobs.is_empty():
		if not s.dead and left > 0.0:
			s.hp = float(max_hp(s))
			s.mp = float(max_mp(s))
		left = 0.0
	while left > 0.0 and not s.dead and guard < 1000:
		guard += 1
		var k := kill_rate(s, s.map)
		var xp_per_kill := 0.0
		for id in k.shares:
			xp_per_kill += k.shares[id] * MOBS[id].xp
		# Run until the next level-up (stats change there) or until time runs out.
		var to_level: float = (xp_to_next(s.lv) - s.xp) / (k.rate * xp_per_kill)
		var dt := minf(left, maxf(1.0, to_level))
		# Blue potions: stop where they run out (skills fall back to MP regen after that).
		var blues: int = s.bag.get("blue_potion", 0)
		var blue_out := false
		if k.blue_per_kill > 0.0 and (k.rate * dt + carry) * k.blue_per_kill > blues:
			dt = maxf(0.0, (blues / k.blue_per_kill - carry) / k.rate)
			blue_out = true
		var kills_f: float = k.rate * dt + carry
		var kills := floori(kills_f)
		carry = kills_f - kills
		# HP: drain to the potion threshold, then drink to stay above it; die when HP and potions run out.
		var cost: float = kills * k.hp_per_kill
		var potions: int = s.bag.get("potion", 0)
		var budget: float = s.hp - 1.0 + potions * POTION_HEAL
		var died := cost > budget
		if died:
			kills = floori(budget / k.hp_per_kill)
			dt = kills / k.rate
			cost = kills * k.hp_per_kill
		var top := float(max_hp(s))
		var drink := 0 if died else mini(potions, ceili(maxf(0.0, cost - (s.hp - top * POTION_AT)) / POTION_HEAL))
		if died:
			drink = potions
		if k.hp_per_kill <= 0.0:
			s.hp = top
		else:
			s.hp = clampf(s.hp - cost + drink * POTION_HEAL, 1.0, top)
		s.bag["potion"] = potions - drink
		report.potions += drink
		if k.blue_per_kill > 0.0:
			var used := blues if blue_out and not died else mini(blues, roundi(kills * k.blue_per_kill))
			s.bag["blue_potion"] = blues - used
			report.blues += used
		left -= dt
		var r := _batch(kills, k.shares, rng)
		var g := gain(s, r)
		report.kills += r.kills
		report.xp += r.xp
		report.meso += r.meso
		report.levels += g.levels
		if g.equipped:
			report.equipped = g.equipped
		for key in r.items:
			_add(report.items, key, r.items[key] - g.lost.get(key, 0))
		for key in g.lost:
			_add(report.lost, key, g.lost[key])
		if died:
			take_damage(s, ceili(s.hp))
			report.died = true
			report.died_after = report.seconds - left
	if not s.dead:
		s.mp = float(max_mp(s))  # offline MP is spent as it regenerates (the uptime model); come back full
	s.poison = []
	s.seed = rng.randi()
	s.saved_at = now
	return report


static func _batch(kills: int, shares: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var r := {"kills": kills, "xp": 0, "meso": 0, "items": {}, "gear": []}
	var ids := shares.keys()
	var left := kills
	for i in ids.size():
		var id: String = ids[i]
		var n := left if i == ids.size() - 1 else _binomial(left, shares[id] / _remaining_share(shares, ids, i), rng)
		left -= n
		var mob: Dictionary = MOBS[id]
		r.xp += n * mob.xp
		var meso_kills := _binomial(n, MESO_CHANCE, rng)
		r.meso += roundi(meso_kills * (mob.meso[0] + mob.meso[1]) / 2.0)
		for drop in mob.drops:
			var got := _binomial(n, drop[1], rng)
			_add(r.items, drop[0], got)
			if is_gear(drop[0]):
				for j in got:
					r.gear.append(new_gear(drop[0], rng))
	return r


static func _remaining_share(shares: Dictionary, ids: Array, from: int) -> float:
	var total := 0.0
	for i in range(from, ids.size()):
		total += shares[ids[i]]
	return total


static func _binomial(n: int, p: float, rng: RandomNumberGenerator) -> int:
	if n <= 0 or p <= 0.0:
		return 0
	if p >= 1.0:
		return n
	if n < 64:
		var c := 0
		for i in n:
			if rng.randf() < p:
				c += 1
		return c
	var mean := n * p
	if mean < 12.0:  # Poisson (Knuth) for rare drops
		var limit := exp(-mean)
		var c := -1
		var prod := 1.0
		while prod > limit:
			prod *= rng.randf()
			c += 1
		return mini(c, n)
	return clampi(roundi(rng.randfn(mean, sqrt(mean * (1.0 - p)))), 0, n)


static func _add(bag: Dictionary, key: String, n: int) -> void:
	if n > 0:
		bag[key] = bag.get(key, 0) + n
