extends Node
## Autoload "Game": the climber of 百層浮城 (a 100-floor sky citadel, data/world.json, all original) — level, gold,
## gear, weapon proficiencies, skill slots, the talent star map, crystals, cleared floors, lives — and every
## formula: enemy scaling per floor, xp and gold per kill, loot. Pure data; scenes read it and call it.
## There are no classes: the weapon in hand decides the attack style and the five skills, and each level earned
## with a weapon type is a star point for that weapon's region of the star map (lit stars apply to every weapon).
## A floor is a route of rooms; HP 0 ends a life and the next one inherits one legacy (roguelike).
## A "stage" in code is a floor.

const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const LootBag = preload("res://scripts/loot_bag.gd")

const MAX_FLOOR: int = 100
const SLOTS: Array[String] = ["weapon", "armor", "charm"]
const SLOT_NAMES: Dictionary = {"weapon": "武器", "armor": "護甲", "charm": "飾品"}
const STAT_NAMES: Dictionary = {"weapon": "攻擊", "armor": "生命", "charm": "暴擊%"}
const NOUNS: Dictionary = {
	"armor": ["皮革胸甲", "鎖子甲", "鋼片輕甲", "黑皮大衣"],
	"charm": ["鐵指環", "狼牙項鍊", "結晶耳墜", "銀鍊護符"],
}
## Weapon types: how the basic attack swings (interval, arc, reach), a damage factor that evens out the
## damage per second, and the item names of that type.
const WEAPONS: Dictionary = {
	"sword": {"name": "單手劍", "interval": 0.5, "arc": 140.0, "range": 125.0, "atk": 1.0,
		"nouns": ["鍛鐵單手劍", "精鋼直劍", "銀紋長劍", "秘銀細劍"]},
	"blades": {"name": "雙刃", "interval": 0.3, "arc": 110.0, "range": 105.0, "atk": 0.62,
		"nouns": ["鐵製雙刃", "狼牙雙刃", "月影雙刃", "秘銀雙刃"]},
	"great": {"name": "大劍", "interval": 0.9, "arc": 180.0, "range": 145.0, "atk": 1.55,
		"nouns": ["鍛鐵大劍", "黑鋼巨劍", "斬骨大劍", "秘銀大劍"]},
}
const WEAPON_ORDER: Array[String] = ["sword", "blades", "great"]
## Skills of each weapon type. need: proficiency of that weapon; hits land 0.1 s apart; delay: post-motion delay
## (no moving or swinging); dash: a lunge of that many px instead of an arc.
const SKILLS: Dictionary = {
	"cleave": {"weapon": "sword", "name": "斜劈", "need": 0, "hits": 1, "delay": 0.3, "cd": 1.2, "mult": 1.6, "arc": 110.0, "reach": 145.0},
	"sweep": {"weapon": "sword", "name": "橫掃", "need": 0, "hits": 1, "delay": 0.33, "cd": 1.4, "mult": 1.3, "arc": 210.0, "reach": 135.0},
	"twin_moon": {"weapon": "sword", "name": "雙月斬", "need": 50, "hits": 2, "delay": 0.43, "cd": 2.2, "mult": 1.2, "arc": 70.0, "reach": 175.0},
	"lunge": {"weapon": "sword", "name": "疾刺", "need": 50, "hits": 1, "delay": 0.4, "cd": 3.0, "mult": 1.8, "dash": 280.0},
	"four_seals": {"weapon": "sword", "name": "四象連斬", "need": 150, "hits": 4, "delay": 0.6, "cd": 5.0, "mult": 1.15, "arc": 130.0, "reach": 155.0},
	"cross": {"weapon": "blades", "name": "交叉斬", "need": 0, "hits": 2, "delay": 0.2, "cd": 1.0, "mult": 1.3, "arc": 120.0, "reach": 120.0},
	"shadow_step": {"weapon": "blades", "name": "影步", "need": 0, "hits": 1, "delay": 0.15, "cd": 1.6, "mult": 1.6, "dash": 240.0},
	"whirl": {"weapon": "blades", "name": "旋刃", "need": 50, "hits": 3, "delay": 0.3, "cd": 2.5, "mult": 1.1, "arc": 360.0, "reach": 130.0},
	"chain_lunge": {"weapon": "blades", "name": "連環突", "need": 100, "hits": 1, "delay": 0.35, "cd": 3.5, "mult": 2.6, "dash": 360.0},
	"thousand": {"weapon": "blades", "name": "千刃亂舞", "need": 150, "hits": 6, "delay": 0.5, "cd": 6.0, "mult": 1.0, "arc": 160.0, "reach": 140.0},
	"crush": {"weapon": "great", "name": "崩山", "need": 0, "hits": 1, "delay": 0.45, "cd": 1.8, "mult": 1.3, "arc": 100.0, "reach": 175.0},
	"spin": {"weapon": "great", "name": "迴旋斬", "need": 0, "hits": 1, "delay": 0.5, "cd": 2.4, "mult": 0.9, "arc": 360.0, "reach": 160.0},
	"charge": {"weapon": "great", "name": "衝鋒", "need": 50, "hits": 1, "delay": 0.5, "cd": 3.5, "mult": 1.0, "dash": 260.0},
	"quake": {"weapon": "great", "name": "震地", "need": 100, "hits": 1, "delay": 0.6, "cd": 4.5, "mult": 1.5, "arc": 360.0, "reach": 210.0},
	"judgement": {"weapon": "great", "name": "斷罪", "need": 150, "hits": 2, "delay": 0.8, "cd": 6.0, "mult": 1.4, "arc": 120.0, "reach": 190.0},
}
## Every bonus stat, from affixes, stars and bloodlines, summed by stat(). Values are whole percents.
const STATS: Dictionary = {
	"atk_pct": "攻擊 +%d%%", "hp_pct": "生命 +%d%%", "crit": "暴擊率 +%d%%", "haste": "攻擊速度 +%d%%",
	"move": "移動速度 +%d%%", "cdr": "技能冷卻 -%d%%", "leech": "擊中吸血 %d%%", "dodge": "閃避 %d%%",
	"guard": "受到傷害 -%d%%", "knock": "擊退 +%d%%", "skill_dmg": "技能傷害 +%d%%", "boss_dmg": "對守層者傷害 +%d%%",
	"prof_gain": "熟練度成長 +%d%%",
}
## Affixes gear can roll (min, max). An item of rarity r has r affixes.
const AFFIXES: Dictionary = {"atk_pct": [4, 12], "hp_pct": [4, 12], "crit": [2, 6], "haste": [4, 12], "move": [3, 8],
	"cdr": [4, 12], "leech": [1, 3]}
## The talent star map. "core" is lit from the start; every other star sits in one weapon's region, costs one
## star point of that weapon per rank and needs a lit neighbour. `ranks` (default 1) lets a star take more points,
## `value` per rank, so each region can take 25 points. Positions live in scenes/star_map.tscn.
const STARS: Dictionary = {
	"core": {"region": "core", "name": "起點", "stat": "", "value": 0, "links": []},
	"s1": {"region": "sword", "name": "劍之心", "stat": "atk_pct", "value": 8, "links": ["core"]},
	"s2": {"region": "sword", "name": "穩步", "stat": "hp_pct", "value": 8, "links": ["s1"]},
	"s3": {"region": "sword", "name": "鋒銳", "stat": "crit", "value": 4, "links": ["s1"]},
	"s4": {"region": "sword", "name": "技藝", "stat": "cdr", "value": 10, "links": ["s2", "s3"]},
	"s5": {"region": "sword", "name": "破綻", "stat": "skill_dmg", "value": 25, "links": ["s4"]},
	"s6": {"region": "sword", "name": "劍壓", "stat": "atk_pct", "value": 2, "ranks": 5, "links": ["s2"]},
	"s7": {"region": "sword", "name": "護身", "stat": "hp_pct", "value": 2, "ranks": 5, "links": ["s3"]},
	"s8": {"region": "sword", "name": "劍聖之道", "stat": "skill_dmg", "value": 3, "ranks": 10, "links": ["s5"]},
	"b1": {"region": "blades", "name": "疾風", "stat": "move", "value": 8, "links": ["core"]},
	"b2": {"region": "blades", "name": "連擊", "stat": "haste", "value": 10, "links": ["b1"]},
	"b3": {"region": "blades", "name": "要害", "stat": "crit", "value": 6, "links": ["b1"]},
	"b4": {"region": "blades", "name": "嗜血", "stat": "leech", "value": 2, "links": ["b2", "b3"]},
	"b5": {"region": "blades", "name": "殘影", "stat": "dodge", "value": 15, "links": ["b4"]},
	"b6": {"region": "blades", "name": "輕身", "stat": "move", "value": 1, "ranks": 5, "links": ["b2"]},
	"b7": {"region": "blades", "name": "急所", "stat": "crit", "value": 1, "ranks": 5, "links": ["b3"]},
	"b8": {"region": "blades", "name": "影之道", "stat": "haste", "value": 2, "ranks": 10, "links": ["b5"]},
	"g1": {"region": "great", "name": "蠻力", "stat": "atk_pct", "value": 10, "links": ["core"]},
	"g2": {"region": "great", "name": "鐵骨", "stat": "hp_pct", "value": 12, "links": ["g1"]},
	"g3": {"region": "great", "name": "震懾", "stat": "knock", "value": 50, "links": ["g1"]},
	"g4": {"region": "great", "name": "厚甲", "stat": "guard", "value": 10, "links": ["g2", "g3"]},
	"g5": {"region": "great", "name": "巨人殺手", "stat": "boss_dmg", "value": 30, "links": ["g4"]},
	"g6": {"region": "great", "name": "壯體", "stat": "hp_pct", "value": 3, "ranks": 5, "links": ["g2"]},
	"g7": {"region": "great", "name": "重擊", "stat": "atk_pct", "value": 2, "ranks": 5, "links": ["g3"]},
	"g8": {"region": "great", "name": "霸王之道", "stat": "guard", "value": 1, "ranks": 10, "links": ["g5"]},
}
const RARITY_NAMES: Array[String] = ["普通", "精良", "稀有", "史詩", "傳說"]
const RARITY_COLORS: Array[Color] = [Color("c8c8c8"), Color("5fd35f"), Color("4aa3ff"), Color("b86bff"), Color("ffa630")]
const RARITY_MULT: Array[float] = [1.0, 1.3, 1.7, 2.3, 3.2]
const INVENTORY_CAP: int = 40
const SKILL_SLOTS: int = 3
const MAX_PROFICIENCY: int = 1000
## Odds per enemy kind: chance a kill drops gear, and which rarity table it rolls ("chest": a treasure room).
const DROP_CHANCE: Dictionary = {"slime": 0.1, "archer": 0.12, "brute": 0.3, "boss": 1.0, "chest": 1.0}
const RARITY_WEIGHTS: Dictionary = {"normal": [0.62, 0.27, 0.09, 0.02, 0.0], "boss": [0.0, 0.4, 0.4, 0.17, 0.03]}
## A floor is a route of rooms (Slay the Spire style): an entry fight, three rows of 2-3 rooms the hero picks
## between at the doors, then the boss room. `mark` is the glyph on the route map.
const ROOMS: Dictionary = {
	"fight": {"name": "戰鬥", "mark": "戰"},
	"elite": {"name": "精英", "mark": "精"},
	"treasure": {"name": "寶箱", "mark": "寶"},
	"rest": {"name": "營火", "mark": "火"},
	"boss": {"name": "守層者", "mark": "王"},
}
const ROOM_WEIGHTS: Dictionary = {"fight": 5, "elite": 2, "treasure": 1, "rest": 1}
const MIDDLE_ROWS: int = 3
const REST_HEAL: float = 0.4  ## share of max HP the campfire restores
## Bloodlines a new life can be born with (a legacy choice): one bonus stat for that life.
const BLOODLINES: Dictionary = {
	"swift": {"name": "疾風血脈", "stat": "move", "value": 15},
	"sturdy": {"name": "鋼鐵血脈", "stat": "hp_pct", "value": 20},
	"keen": {"name": "會心血脈", "stat": "crit", "value": 8},
	"prodigy": {"name": "天才血脈", "stat": "prof_gain", "value": 60},
}
## Act mechanics: each act after the first adds one or more twists (battle.gd / enemy.gd / player.gd read them).
const MODS: Dictionary = {
	"traps": {"name": "地刺", "text": "地面陷阱會週期刺出"},
	"volley": {"name": "散射", "text": "弓手一次射三箭"},
	"burst": {"name": "爆燃", "text": "雜魚倒下時會爆炸"},
	"chill": {"name": "寒氣", "text": "受擊後短暫減速"},
	"storm": {"name": "落雷", "text": "雷擊追著攀登者落下"},
	"blink": {"name": "幻影", "text": "近戰敵人會瞬移到身邊"},
}
const ACT_MODS: Array = [[], ["traps"], ["volley"], ["burst"], ["chill"], ["traps", "volley"], ["storm"], ["blink"],
	["burst", "blink"], ["storm", "traps", "chill"]]
## Light roguelike: what the profile keeps across lives. Souls (英魂) come from clearing floors and from each
## fallen life; the monument spends them. Options first, one small flat bonus (roguelike skill: flat boosts
## trivialise early acts). Next rank costs cost × (rank + 1).
const UPGRADES: Dictionary = {
	"armory": {"name": "擇器", "text": "新一代可以選起手武器的種類", "ranks": 1, "cost": 15},
	"vault": {"name": "保管箱", "text": "多 1 件「保管」的裝備換代時留下", "ranks": 3, "cost": 12},
	"insight": {"name": "傳承之眼", "text": "傳承多一張可選", "ranks": 1, "cost": 30},
	"lore": {"name": "武藝傳承", "text": "新一代保留各武器 15% 熟練度", "ranks": 3, "cost": 15},
	"pack": {"name": "行囊", "text": "每一代多 1 顆回復結晶", "ranks": 3, "cost": 8},
	"aegis": {"name": "英魂加護", "text": "生命 +5%", "ranks": 3, "cost": 20},
}
## How much each kind is worth in xp and gold, relative to the plain enemy.
const KILL_WEIGHT: Dictionary = {"slime": 1.0, "archer": 1.2, "brute": 3.0, "boss": 12.0}

signal changed

var level: int = 1
var xp: int = 0
var gold: int = 0
var shards: int = 0  ## crafting material from salvaged gear
var stage_max: int = 1  ## highest unlocked floor
var stage: int = 1  ## floor picked at the teleport gate
var inventory: Array = []  ## item dictionaries
var equipped: Dictionary = {}  ## slot -> item
var proficiency: Dictionary = {}  ## weapon type -> 0..1000
var prof_progress: Dictionary = {}  ## weapon type -> uses banked toward its next point
var skill_slots: Dictionary = {}  ## weapon type -> skill ids in its slots
var star_points: Dictionary = {}  ## weapon type -> star points earned by levelling with it
var stars: Dictionary = {}  ## lit star id -> rank (core is always lit)
var crystals: int = 2  ## healing crystals
var la_claimed: Array = []  ## floors whose last-hit reward is taken
var generation: int = 1  ## which life this is: HP 0 ends a life and the next climber takes over
var bloodline: String = ""  ## BLOODLINES id the life was born with, or ""
var pending_legacy: Array = []  ## offers left by the last fallen life, until the new one picks
var monument: Array = []  ## every fallen life
## Profile (own file, never reset by a death): souls, monument upgrades, the act checkpoint.
var souls: int = 0
var upgrades: Dictionary = {}  ## UPGRADES id -> rank
var checkpoint: int = 1  ## first floor of the highest act reached: a new life starts there
var seen: Dictionary = {}  ## first-run hints already shown ("battles": fights entered, "start": left town once)
var next_id: int = 1
var save_path: String = "user://save.json"
var monument_path: String = "user://monument.json"
var rng := RandomNumberGenerator.new()
var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
# One bag per drop kind (user rule: shuffle bags, never dice). ponytail: bags live for the session, not the save.
var reroll_undo: Dictionary = {}  ## {"id", "affixes"} of the last reroll, so the town can take it back once

var _bags: Dictionary = {}


func _ready() -> void:
	rng.randomize()
	reset()
	if not load_game():
		start_life()


# --- world ------------------------------------------------------------------

func mods(n: int) -> Array:
	return ACT_MODS[int(floor_data(n).act)]


func floor_data(n: int) -> Dictionary:
	return world.floors[clampi(n, 1, MAX_FLOOR) - 1]


func act(n: int) -> Dictionary:
	return world.acts[int(floor_data(n).act)]


## 0..1 position of floor n inside its act.
func _act_t(n: int) -> float:
	var span: Array = act(n).floors
	return 0.0 if span[1] == span[0] else float(n - span[0]) / (span[1] - span[0])


## The level the world expects a climber to have on floor n.
func expected_level(n: int) -> int:
	var levels: Array = act(n).levels
	return roundi(lerpf(levels[0], levels[1], _act_t(n)))


## The price anchor of floor n's economy (a night at its inn), in gold.
func price(n: int) -> float:
	var p: Array = act(n).price
	return lerpf(p[0], p[1], _act_t(n))


# --- hero stats -------------------------------------------------------------

## Sum of a bonus stat over affixes of worn gear, lit stars and the bloodline (whole percents).
func stat(id: String) -> float:
	var total: float = 0.0
	for item: Dictionary in equipped.values():
		for affix: Dictionary in item.get("affixes", []):
			if affix.id == id:
				total += affix.value
	for star: String in stars:
		if STARS[star].stat == id:
			total += STARS[star].value * stars[star]
	if not bloodline.is_empty() and BLOODLINES[bloodline].stat == id:
		total += BLOODLINES[bloodline].value
	if id == "hp_pct":
		total += 5.0 * rank("aegis")
	return total


func weapon_type() -> String:
	return equipped.get("weapon", {}).get("wtype", "sword")


func weapon() -> Dictionary:
	return WEAPONS[weapon_type()]


func xp_to_next(at_level: int = level) -> int:
	return int(20.0 * pow(at_level, 1.5))


func max_hp() -> int:
	var base: float = 100 + 15 * (level - 1) + item_value(equipped.get("armor", {}))
	return int(base * (1.0 + stat("hp_pct") / 100.0))


func attack() -> float:
	var base: float = 10.0 + 2.5 * (level - 1) + item_value(equipped.get("weapon", {}))
	return base * weapon().atk * (1.0 + stat("atk_pct") / 100.0)


func crit_chance() -> float:
	return minf(0.05 + item_value(equipped.get("charm", {})) / 100.0 + stat("crit") / 100.0, 0.75)


func speed_mult() -> float:
	return 1.0 + stat("move") / 100.0


func attack_interval() -> float:
	return weapon().interval / (1.0 + stat("haste") / 100.0)


func cooldown_mult() -> float:
	return 1.0 - minf(stat("cdr"), 50.0) / 100.0


func prof(type: String = weapon_type()) -> int:
	return proficiency.get(type, 0)


## Damage bonus from the proficiency of the weapon in hand: x1.0 at 0, x1.5 at 1000.
func prof_mult() -> float:
	return 1.0 + prof() / 2000.0


## Each use of the weapon in hand banks progress; a point costs more the higher its proficiency is (1 use at 0,
## 17 at 1000), so 50 comes on floor 1, 150 a few floors in, and 1000 takes most of the climb.
func add_proficiency(uses: float) -> void:
	var type: String = weapon_type()
	var bank: float = prof_progress.get(type, 0.0) + uses * (1.0 + stat("prof_gain") / 100.0)
	var points: int = prof(type)
	while points < MAX_PROFICIENCY and bank >= 1.0 + points / 60.0:
		bank -= 1.0 + points / 60.0
		points += 1
	proficiency[type] = points
	prof_progress[type] = bank


func skills_of(type: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in SKILLS:
		if SKILLS[id].weapon == type:
			ids.append(id)
	return ids


func skill_unlocked(id: String) -> bool:
	return prof(SKILLS[id].weapon) >= SKILLS[id].need


## Skill ids in the slots of the weapon in hand (the first unlocked ones until the player picks).
func slots() -> Array:
	var type: String = weapon_type()
	if not skill_slots.has(type):
		skill_slots[type] = skills_of(type).slice(0, SKILL_SLOTS)
	return skill_slots[type]


## Puts a skill of the weapon in hand in a slot, or takes it out. Slots hold at most SKILL_SLOTS skills.
func toggle_skill(id: String) -> void:
	var list: Array = slots()
	if list.has(id):
		list.erase(id)
	elif list.size() < SKILL_SLOTS and SKILLS[id].weapon == weapon_type():
		list.append(id)
	changed.emit()


## Adds xp, levelling up as often as it covers; each level is a star point for the weapon in hand.
## Returns how many levels were gained.
func gain_xp(amount: int) -> int:
	xp += amount
	var gained: int = 0
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		gained += 1
		star_points[weapon_type()] = star_points.get(weapon_type(), 0) + 1
	return gained


# --- star map -----------------------------------------------------------------

func star_free(region: String) -> int:
	var spent: int = 0
	for id: String in stars:
		if STARS[id].region == region:
			spent += stars[id]
	return star_points.get(region, 0) - spent


func star_lit(id: String) -> bool:
	return id == "core" or stars.get(id, 0) > 0


func star_rank(id: String) -> int:
	return stars.get(id, 0)


func star_ranks(id: String) -> int:
	return STARS[id].get("ranks", 1)


func can_light(id: String) -> bool:
	var star: Dictionary = STARS[id]
	return id != "core" and star_rank(id) < star_ranks(id) and star_free(star.region) > 0 and star.links.any(star_lit)


func light_star(id: String) -> bool:
	if not can_light(id):
		return false
	stars[id] = star_rank(id) + 1
	changed.emit()
	return true


## What the star gives at its next rank (or its full value when maxed).
func star_text(id: String) -> String:
	var star: Dictionary = STARS[id]
	if star.stat.is_empty():
		return "旅程的起點"
	var ranks: int = star_ranks(id)
	var text: String = STATS[star.stat] % star.value
	return text if ranks == 1 else "每階 %s（%d / %d 階）" % [text, star_rank(id), ranks]


# --- floors -----------------------------------------------------------------

## What a hero on the curve brings to floor n: level by the act table, average (fine) gear of that floor.
func _expected_attack(n: int) -> float:
	return 10.0 + 2.5 * (expected_level(n) - 1) + (3.0 + 1.5 * n) * 1.3


func _expected_hp(n: int) -> float:
	return 100.0 + 15.0 * (expected_level(n) - 1) + (15.0 + 7.0 * n) * 1.3


## Enemies grow with the hero the floor expects, so every floor is as hard for a hero on the curve.
func enemy_hp_scale(n: int) -> float:
	return _expected_attack(n) / _expected_attack(1)


func enemy_atk_scale(n: int) -> float:
	return _expected_hp(n) / _expected_hp(1)


## The route of floor n: rows of rooms from the entry (row 0) to the boss (last row). Each room is
## {"type", "next": indices in the next row}. Every room has a way in and a way on; the row before the boss
## always offers a rest. `seed` varies the layout per visit.
func floor_map(seed: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var types := LootBag.new(ROOM_WEIGHTS)
	var rows: Array = [[{"type": "fight"}]]
	for row: int in MIDDLE_ROWS:
		var rooms: Array = []
		for i: int in r.randi_range(2, 3):
			rooms.append({"type": types.draw(r)})
		if row == MIDDLE_ROWS - 1 and not rooms.any(func(room: Dictionary) -> bool: return room.type == "rest"):
			rooms[r.randi_range(0, rooms.size() - 1)].type = "rest"
		rows.append(rooms)
	rows.append([{"type": "boss"}])
	for row: int in rows.size() - 1:
		var here: Array = rows[row]
		var there: Array = rows[row + 1]
		for room: Dictionary in here:
			room.next = []
		# Spread both ways by position so nothing is stranded and paths rarely cross.
		for i: int in here.size():
			_link(here[i], _spread(i, here.size(), there.size()))
		for j: int in there.size():
			_link(here[_spread(j, there.size(), here.size())], j)
	for room: Dictionary in rows[-1]:
		room.next = []
	return rows


func _spread(i: int, from_count: int, to_count: int) -> int:
	return 0 if from_count == 1 else roundi(float(i) * (to_count - 1) / (from_count - 1))


func _link(room: Dictionary, to: int) -> void:
	if not room.next.has(to):
		room.next.append(to)
		room.next.sort()


## Enemy kinds of one room of floor n. Treasure and rest rooms hold none.
func room_plan(n: int, type: String) -> Array[String]:
	var plan: Array[String] = []
	match type:
		"fight":
			for i: int in 5 + mini(n, 8):
				if n >= 3 and i % 6 == 5:
					plan.append("brute")
				elif n >= 2 and i % 3 == 2:
					plan.append("archer")
				else:
					plan.append("slime")
		"elite":
			plan.assign(["brute", "brute", "archer", "archer"] + (["brute"] if n >= 10 else []))
		"boss":
			plan.assign(["boss", "slime", "slime"] if n < 10 else ["boss", "slime", "brute"])
	return plan


## What a typical route pays: three fight rooms and the boss room (elites pay extra for the risk).
func _floor_weight(n: int) -> float:
	var total: float = 0.0
	for type: String in ["fight", "fight", "fight", "boss"]:
		for kind: String in room_plan(n, type):
			total += KILL_WEIGHT[kind]
	return total


## Xp for one kill: a floor pays the levels the act table climbs per floor, measured at the expected level.
## A hero below the curve levels faster (its own xp_to_next is smaller), one above it slower.
func kill_xp(kind: String, n: int) -> int:
	var a: Dictionary = act(n)
	var per_floor: float = float(a.levels[1] - a.levels[0]) / (a.floors[1] - a.floors[0] + 1)
	return maxi(1, roundi(KILL_WEIGHT[kind] / _floor_weight(n) * per_floor * xp_to_next(expected_level(n))))


func kill_gold(kind: String, n: int) -> int:
	return maxi(1, roundi(KILL_WEIGHT[kind] * price(n) / 40.0))


## A cleared floor. The first clear in a life pays souls; reaching a new act moves the checkpoint.
func complete_stage(n: int) -> void:
	if n >= stage_max:
		souls += floor_souls(n)
	if n < MAX_FLOOR:
		checkpoint = maxi(checkpoint, int(act(n + 1).floors[0]))
	save_profile()
	stage_max = clampi(maxi(stage_max, n + 1), 1, MAX_FLOOR)
	stage = mini(n + 1, stage_max)
	changed.emit()


func floor_souls(n: int) -> int:
	return 2 + n / 5


# --- profile (meta) -----------------------------------------------------------

func rank(id: String) -> int:
	return upgrades.get(id, 0)


func upgrade_cost(id: String) -> int:
	return UPGRADES[id].cost * (rank(id) + 1)


func can_upgrade(id: String) -> bool:
	return rank(id) < UPGRADES[id].ranks and souls >= upgrade_cost(id)


func buy_upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	souls -= upgrade_cost(id)
	upgrades[id] = rank(id) + 1
	if id == "pack":
		crystals += 1
	save_profile()
	changed.emit()
	return true


## How many monument upgrades the souls in hand can buy right now (the town badge).
func ready_upgrades() -> int:
	return UPGRADES.keys().filter(func(id: String) -> bool: return can_upgrade(id)).size()


func seen_count(key: String) -> int:
	return seen.get(key, 0)


## Counts one more showing of a first-run hint; the profile keeps it across lives.
func see(key: String) -> void:
	seen[key] = seen_count(key) + 1
	save_profile()


## Gear marked "kept" (保管) survives a death; the vault upgrade sets how many.
func kept_count() -> int:
	var all: Array = inventory + equipped.values()
	return all.filter(func(it: Dictionary) -> bool: return it.get("kept", false)).size()


func toggle_keep(item: Dictionary) -> bool:
	if item.get("kept", false):
		item.erase("kept")
	elif kept_count() < rank("vault"):
		item["kept"] = true
	else:
		return false
	changed.emit()
	return true


## A fresh life (before its first departure) with the armory upgrade may swap its starting weapon type.
func choose_start_weapon(type: String) -> void:
	var old: Dictionary = equipped.weapon
	var points: int = star_points.get(old.wtype, 0)
	star_points.erase(old.wtype)
	var blade: Dictionary = make_item("weapon", 0, old.ilvl, type)
	equipped["weapon"] = blade
	if points > 0:
		star_points[type] = points
	changed.emit()


func save_profile() -> void:
	AtomicFile.write_text(monument_path, JSON.stringify({"monument": monument, "souls": souls, "upgrades": upgrades,
		"checkpoint": checkpoint, "seen": seen}))


func load_profile() -> void:
	var bytes: PackedByteArray = AtomicFile.read_bytes(monument_path)
	var data: Variant = null if bytes.is_empty() else JSON.parse_string(bytes.get_string_from_utf8())
	if data is Array:  # the first monument file held only the stones
		data = {"monument": data}
	if not data is Dictionary:
		data = {}
	monument = data.get("monument", [])
	souls = int(data.get("souls", 0))
	upgrades = _ints(data.get("upgrades", {}))
	checkpoint = int(data.get("checkpoint", 1))
	seen = _ints(data.get("seen", {}))


# --- items ------------------------------------------------------------------

func item_value(item: Dictionary) -> float:
	if item.is_empty():
		return 0.0
	var ilvl: float = item.ilvl
	var base: float = {"weapon": 3.0 + 1.5 * ilvl, "armor": 15.0 + 7.0 * ilvl, "charm": 2.0 + 0.4 * ilvl}[item.slot]
	return base * RARITY_MULT[item.rarity] * (1.0 + 0.1 * item.plus)


## How much better (+) or worse (-) the piece is than the one worn in its slot.
func item_diff(item: Dictionary) -> float:
	return item_value(item) - item_value(equipped.get(item.slot, {}))


func item_name(item: Dictionary) -> String:
	var nouns: Array = WEAPONS[item.wtype].nouns if item.slot == "weapon" else NOUNS[item.slot]
	var text: String = item.get("name", nouns[item.noun])
	return text + (" +%d" % item.plus if item.plus > 0 else "")


func item_stat_text(item: Dictionary) -> String:
	var value: float = item_value(item)
	return "%s +%s" % [STAT_NAMES[item.slot], ("%.1f" % value) if item.slot == "charm" else str(int(value))]


func affix_text(item: Dictionary) -> String:
	return "　".join(item.get("affixes", []).map(func(a: Dictionary) -> String: return STATS[a.id] % a.value))


## A weapon's type is drawn from its own bag unless given.
func make_item(slot: String, rarity: int, ilvl: int, wtype: String = "") -> Dictionary:
	var item: Dictionary = {"id": next_id, "slot": slot, "rarity": rarity, "ilvl": ilvl, "plus": 0}
	next_id += 1
	if slot == "weapon":
		if wtype.is_empty():
			wtype = _bag("wtype", func() -> RefCounted: return LootBag.new({"sword": 1, "blades": 1, "great": 1})).draw(rng)
		item.wtype = wtype
		item.noun = rng.randi_range(0, WEAPONS[wtype].nouns.size() - 1)
	else:
		item.noun = rng.randi_range(0, NOUNS[slot].size() - 1)
	_roll_affixes(item)
	return item


## Rarity r rolls r different affixes: kinds from the affix bag, values within their range.
func _roll_affixes(item: Dictionary) -> void:
	var bag: RefCounted = _bag("affix", func() -> RefCounted:
		var kinds: Dictionary = {}
		for id: String in AFFIXES:
			kinds[id] = 1
		return LootBag.new(kinds))
	var list: Array = []
	for attempt: int in 40:
		if list.size() >= item.rarity:
			break
		var id: String = bag.draw(rng)
		if list.any(func(a: Dictionary) -> bool: return a.id == id):
			continue
		list.append({"id": id, "value": rng.randi_range(AFFIXES[id][0], AFFIXES[id][1])})
	item.affixes = list


## Rolls the drop for one kill of `kind` on floor n ("elite": the reward of an elite room). Empty when nothing drops.
func roll_drop(kind: String, n: int) -> Dictionary:
	if kind != "elite" and not _bag("drop_" + kind, func() -> RefCounted: return LootBag.chance(DROP_CHANCE[kind])).draw(rng):
		return {}
	var table: String = "boss" if kind == "boss" or kind == "elite" else "normal"
	var rarity: int = _bag("rarity_" + table, func() -> RefCounted: return LootBag.weighted(RARITY_WEIGHTS[table])).draw(rng)
	var slot: String = _bag("slot", func() -> RefCounted: return LootBag.new({"weapon": 1, "armor": 1, "charm": 1})).draw(rng)
	return make_item(slot, rarity, n)


## The floor keeper's last-hit reward: a one-time legendary named in the world data. Empty if the floor has none
## or it was already taken.
func take_la_item(n: int) -> Dictionary:
	var info: Dictionary = floor_data(n)
	if info.la.is_empty() or la_claimed.has(n):
		return {}
	la_claimed.append(n)
	var item: Dictionary = make_item(info.la_slot, 4, n + 2)
	item.name = info.la
	item.la = true
	return item


func _bag(key: String, make: Callable) -> RefCounted:
	if not _bags.has(key):
		_bags[key] = make.call()
	return _bags[key]


## Puts an item in the bag; a full bag salvages it instead. Returns true if it was kept.
func add_item(item: Dictionary) -> bool:
	if inventory.size() >= INVENTORY_CAP:
		gold += salvage_value(item)
		shards += salvage_shards(item)
		return false
	inventory.append(item)
	return true


func equip(item: Dictionary) -> void:
	inventory.erase(item)
	if equipped.has(item.slot):
		inventory.append(equipped[item.slot])
	equipped[item.slot] = item
	changed.emit()


func enhance_cost(item: Dictionary) -> int:
	return int(price(item.ilvl) * 0.4 * (item.plus + 1))


func enhance(item: Dictionary) -> bool:
	var cost: int = enhance_cost(item)
	if gold < cost:
		return false
	gold -= cost
	item.plus += 1
	changed.emit()
	return true


func salvage_value(item: Dictionary) -> int:
	return int(price(item.ilvl) * 0.1 * RARITY_MULT[item.rarity]) + 1


func salvage_shards(item: Dictionary) -> int:
	return item.rarity + 1


func salvage(item: Dictionary) -> void:
	inventory.erase(item)
	gold += salvage_value(item)
	shards += salvage_shards(item)
	changed.emit()


## The bag clean-up: pieces of rarity 精良 or lower that are not kept.
func junk_items() -> Array:
	return inventory.filter(func(it: Dictionary) -> bool: return it.rarity <= 1 and not it.get("kept", false))


## Salvages every junk piece; returns how many went.
func salvage_junk() -> int:
	var junk: Array = junk_items()
	for item: Dictionary in junk:
		inventory.erase(item)
		gold += salvage_value(item)
		shards += salvage_shards(item)
	changed.emit()
	return junk.size()


func reroll_cost(item: Dictionary) -> int:
	return 2 * (item.rarity + 1)


## Crafting: spend shards to roll the item's affixes again (same count).
func reroll(item: Dictionary) -> bool:
	if item.rarity == 0 or shards < reroll_cost(item):
		return false
	shards -= reroll_cost(item)
	reroll_undo = {"id": item.id, "affixes": item.affixes.duplicate(true)}
	_roll_affixes(item)
	changed.emit()
	return true


func can_undo_reroll(item: Dictionary) -> bool:
	return not item.is_empty() and reroll_undo.get("id", -1) == item.id


## Puts back the affixes the last reroll replaced (once; the shards stay spent).
func undo_reroll(item: Dictionary) -> bool:
	if not can_undo_reroll(item):
		return false
	item.affixes = reroll_undo.affixes
	reroll_undo = {}
	changed.emit()
	return true


func crystal_cost() -> int:
	return int(price(stage_max) * 0.5)


func buy_crystal() -> bool:
	if gold < crystal_cost():
		return false
	gold -= crystal_cost()
	crystals += 1
	changed.emit()
	return true


# --- lives (roguelike) ---------------------------------------------------------

## A new climber at the checkpoint: a common weapon of a type drawn from the bag. Past floor 1 it catches up
## (the level the act expects minus two, with the star points of those levels, and a common armour).
func start_life() -> void:
	var start: int = checkpoint
	equipped["weapon"] = make_item("weapon", 0, start)
	crystals = 2 + rank("pack")
	if start > 1:
		level = maxi(1, expected_level(start) - 2)
		star_points[weapon_type()] = level - 1
		equipped["armor"] = make_item("armor", 0, start)
		stage_max = start
		stage = start
	changed.emit()


## HP 0 ends this life: carve it on the monument, start the next climber from floor 1, and leave three legacy
## offers drawn from what the fallen one had (Game.choose_legacy applies one).
## Light roguelike: the life's level, gear, gold and stars go; the profile (souls, upgrades, checkpoint,
## monument), kept gear and a share of proficiency (lore) stay.
func fall(on_floor: int) -> void:
	var gained: int = maxi(1, level / 2)
	monument.append({"gen": generation, "level": level, "floor": on_floor, "weapon": weapon_type(),
		"souls": gained, "date": Time.get_date_string_from_system()})
	souls += gained
	var offers: Array = legacy_offers(on_floor)
	var kept: Array = (inventory + equipped.values()).filter(func(it: Dictionary) -> bool: return it.get("kept", false))
	var carried: Dictionary = {}
	for type: String in proficiency:
		carried[type] = proficiency[type] * 15 * rank("lore") / 100
	var next_gen: int = generation + 1
	var ids: int = next_id
	reset()
	generation = next_gen
	next_id = ids
	start_life()
	proficiency = carried
	inventory = kept
	pending_legacy = offers
	save_profile()
	save_game()


## Three different gifts the fallen life can pass on. Each kind is only offered when the fallen life has it.
func legacy_offers(on_floor: int) -> Array:
	var all: Array = []
	var relic: Dictionary = {}
	for item: Dictionary in equipped.values():
		if relic.is_empty() or item_value(item) * (item.rarity + 1) > item_value(relic) * (relic.rarity + 1):
			relic = item
	if not relic.is_empty() and relic.rarity > 0:
		all.append({"kind": "relic", "title": "遺物：" + item_name(relic), "text": "帶著這件%s重生（%s）" % [
			SLOT_NAMES[relic.slot], item_stat_text(relic)], "item": relic.duplicate(true)})
	var best: String = ""
	for type: String in proficiency:
		if best.is_empty() or prof(type) > prof(best):
			best = type
	if not best.is_empty() and prof(best) >= 20:
		all.append({"kind": "memory", "title": "%s的記憶" % WEAPONS[best].name, "text": "%s熟練度從 %d 起步" % [
			WEAPONS[best].name, prof(best) / 2], "weapon": best, "proficiency": prof(best) / 2})
	all.append({"kind": "estate", "title": "遺產", "text": "繼承 %d 金幣、%d 碎晶與 3 顆回復結晶" % [gold / 2, shards / 2],
		"gold": gold / 2, "shards": shards / 2})
	for id: String in BLOODLINES:
		if id != bloodline:
			var line: Dictionary = BLOODLINES[id]
			all.append({"kind": "bloodline", "title": line.name, "text": "這一代 " + STATS[line.stat] % line.value, "bloodline": id})
	# Draw three different kinds from the bag (shuffle bag, user rule); bloodlines count as one kind.
	var kinds: Dictionary = {}
	for offer: Dictionary in all:
		kinds[offer.kind] = 1
	var bag := LootBag.new(kinds)
	var picked: Array = []
	var count: int = 3 + rank("insight")
	var lines: Array = all.filter(func(o: Dictionary) -> bool: return o.kind == "bloodline")
	for attempt: int in 40:
		if picked.size() >= count or picked.size() >= kinds.size():
			break
		var kind: String = bag.draw(rng)
		if picked.any(func(o: Dictionary) -> bool: return o.kind == kind):
			continue
		var options: Array = lines if kind == "bloodline" else all.filter(func(o: Dictionary) -> bool: return o.kind == kind)
		picked.append(options[rng.randi_range(0, options.size() - 1)])
	while picked.size() < count and lines.size() > picked.filter(func(o: Dictionary) -> bool: return o.kind == "bloodline").size():  # few kinds left (a first-floor death): fill with bloodlines
		var extra: Dictionary = lines[rng.randi_range(0, lines.size() - 1)]
		if not picked.has(extra):
			picked.append(extra)
	return picked


func choose_legacy(index: int) -> void:
	var offer: Dictionary = pending_legacy[index]
	pending_legacy = []
	match offer.kind:
		"relic":
			var item: Dictionary = _fix_item(offer.item.duplicate(true))
			item.id = next_id
			next_id += 1
			equipped[item.slot] = item
		"memory":
			proficiency[offer.weapon] = maxi(prof(offer.weapon), int(offer.proficiency))
		"estate":
			gold = int(offer.gold)
			shards = int(offer.shards)
			crystals += 3
		"bloodline":
			bloodline = offer.bloodline
	save_game()
	changed.emit()


# --- save -------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"v": 3, "level": level, "xp": xp, "gold": gold, "shards": shards, "stage_max": stage_max, "stage": stage,
		"inventory": inventory, "equipped": equipped, "next_id": next_id, "proficiency": proficiency,
		"prof_progress": prof_progress, "skill_slots": skill_slots, "star_points": star_points, "stars": stars,
		"crystals": crystals, "la_claimed": la_claimed, "generation": generation, "bloodline": bloodline,
		"pending_legacy": pending_legacy}


func save_game() -> void:
	AtomicFile.write_text(save_path, JSON.stringify(to_dict()))


## Returns false when there is no usable save (a new game).
func load_game() -> bool:
	load_profile()
	var bytes: PackedByteArray = AtomicFile.read_bytes(save_path)
	if bytes.is_empty():
		return false
	var data: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not data is Dictionary or int(data.get("v", 1)) < 3:
		return false  # ponytail: older saves are dropped, not migrated
	level = int(data.level)
	xp = int(data.xp)
	gold = int(data.gold)
	shards = int(data.shards)
	stage_max = int(data.stage_max)
	stage = int(data.stage)
	next_id = int(data.next_id)
	proficiency = _ints(data.proficiency)
	prof_progress = data.prof_progress
	skill_slots = data.skill_slots
	star_points = _ints(data.star_points)
	stars = _ints(data.stars)
	crystals = int(data.crystals)
	generation = int(data.generation)
	bloodline = data.bloodline
	pending_legacy = data.pending_legacy
	la_claimed = data.la_claimed.map(func(f: Variant) -> int: return int(f))
	inventory = data.inventory.map(_fix_item)
	equipped = {}
	for slot: String in data.equipped:
		equipped[slot] = _fix_item(data.equipped[slot])
	changed.emit()
	return true


func _ints(values: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in values:
		out[key] = int(values[key])
	return out


## JSON turns ints into floats; put them back so formatting and comparisons stay exact.
func _fix_item(item: Dictionary) -> Dictionary:
	for key: String in ["id", "rarity", "ilvl", "plus", "noun"]:
		item[key] = int(item[key])
	for affix: Dictionary in item.get("affixes", []):
		affix.value = int(affix.value)
	return item


func reset() -> void:
	level = 1
	xp = 0
	gold = 0
	shards = 0
	stage_max = 1
	stage = 1
	inventory = []
	equipped = {}
	next_id = 1
	proficiency = {}
	prof_progress = {}
	skill_slots = {}
	star_points = {}
	stars = {}
	crystals = 2
	la_claimed = []
	generation = 1
	bloodline = ""
	pending_legacy = []
	reroll_undo = {}
	_bags = {}
	changed.emit()
