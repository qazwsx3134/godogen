extends RefCounted
## Chapters (docs/chapter-flow.md): each is a row of small stages in the same arena, an elite stage halfway and a boss
## at the end. Stages are built from a few numbers here instead of one resource file each.
## ponytail: tune by editing this table; move to .tres files if designers need the inspector.

const CHAPTERS := [
	{"name": "第 1 章　牆外草原", "stages": 10, "hp_scale": 1.0, "extra": 0},
	{"name": "第 2 章　巨木之森", "stages": 10, "hp_scale": 1.4, "extra": 2, "field_scale": 2.0, "arena": preload("res://scenes/giant_forest.tscn")},
	{"name": "第 3 章　瑪利亞之牆奪還戰", "stages": 10, "hp_scale": 1.7, "extra": 3, "field_scale": 2.0, "arena": preload("res://scenes/maria.tscn")},
]
# Each approach opens with a pair on the same shot ray, then bends around
# a trunk or into a side street. Entries run from the south to the gate.
const FOREST := [
	[Vector2(540, 1530), Vector2(540, 1300), Vector2(565, 990), Vector2(465, 680), Vector2(520, 290)],
	[Vector2(390, 1520), Vector2(240, 1280), Vector2(270, 1000), Vector2(170, 630), Vector2(240, 315)],
	[Vector2(735, 1540), Vector2(930, 1320), Vector2(810, 1080), Vector2(735, 690), Vector2(845, 370)],
]
const STREETS := [  # the main street and the two lanes of scenes/maria.tscn (tools/maria_layout.gd keeps houses off them)
	[Vector2(524, 1528), Vector2(508, 1296), Vector2(578, 940), Vector2(546, 660), Vector2(526, 240)],
	[Vector2(444, 1568), Vector2(348, 1376), Vector2(220, 920), Vector2(260, 600), Vector2(212, 216)],
	[Vector2(652, 1568), Vector2(764, 1376), Vector2(876, 1000), Vector2(836, 600), Vector2(796, 200)],
]
# Front pair, second pair, far flank. Rotate the opening after each encounter.
const APPROACHES := [[0,1,2], [1,0,2], [2,0,1], [1,2,0], [0,2,1],
	[2,1,0], [0,1,2], [1,2,0], [2,0,1]]


## Stages that end with the angel (heal or one skill).
const ANGEL_STAGES := [2, 7]
const ELITE_STAGE := 5


static func count() -> int:
	return CHAPTERS.size()


static func chapter_name(chapter: int) -> String:
	return CHAPTERS[chapter].name


static func stage_count(chapter: int) -> int:
	return CHAPTERS[chapter].stages


static func is_boss(chapter: int, stage: int) -> bool:
	return stage == stage_count(chapter)


## Stage `stage` (1-based) of `chapter`. The boss stage has no titans of its own.
static func stage(chapter: int, stage_no: int) -> WaveDefinition:
	var c: Dictionary = CHAPTERS[chapter]
	var w := WaveDefinition.new()
	w.hp_scale = c.hp_scale
	if is_boss(chapter, stage_no):
		w.normal = 0
	elif stage_no == ELITE_STAGE:
		w.normal = 4 + c.extra
		w.abnormal = 2
		w.armored = 2
	else:
		w.normal = 3 + stage_no + c.extra if stage_no < ELITE_STAGE else stage_no + c.extra
		w.abnormal = 1 if stage_no >= 3 else 0
		w.armored = 1 if stage_no >= 8 or (chapter > 0 and stage_no >= 4) else 0
	w.initial = w.normal + w.abnormal + w.armored
	w.max_alive = w.initial
	if chapter in [1, 2] and not is_boss(chapter, stage_no):
		var lanes := FOREST if chapter == 1 else STREETS
		var order: Array = APPROACHES[stage_no - 1]
		for lane: Variant in order:
			for depth: int in 4:
				w.formation.append(lanes[lane][depth])
		for lane: Variant in order:
			w.formation.append(lanes[lane][4])
		if chapter == 1 and stage_no == 1:
			# The third cut requires a right turn around the centre trunk.
			w.relay_trial = true
			w.formation[2] = Vector2(650, 950)
		# Leave a quiet flank after the elite and before each angel.
		if stage_no in [2, 6, 7]:
			w.initial = 4
			w.max_alive = 4
			w.spawn_interval = 2.5
	return w
