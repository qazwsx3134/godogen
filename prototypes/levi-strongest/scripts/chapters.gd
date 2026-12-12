extends RefCounted
## Chapters (docs/chapter-flow.md): each is a row of small stages in the same arena, an elite stage halfway and a boss
## at the end. Stages are built from a few numbers here instead of one resource file each.
## ponytail: tune by editing this table; move to .tres files if designers need the inspector.

const CHAPTERS := [
	{"name": "第 1 章　牆外草原", "stages": 10, "hp_scale": 1.0, "extra": 0},
	{"name": "第 2 章　巨木之森", "stages": 10, "hp_scale": 1.4, "extra": 2, "arena": preload("res://scenes/giant_forest.tscn")},
	{"name": "第 3 章　瑪利亞之牆奪還戰", "stages": 10, "hp_scale": 1.7, "extra": 3, "arena": preload("res://scenes/maria.tscn")},
]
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
	return w
