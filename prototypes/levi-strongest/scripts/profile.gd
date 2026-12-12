extends RefCounted
## Account progress (docs/chapter-flow.md): level and EXP, stamina, best stage per chapter and the highest unlocked
## chapter. Each account level-up grants one talent point (the caller adds it to Talents). Saved like the talents.

const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const VERSION := 1
## Tests point this elsewhere so they never touch the player's save.
static var save_path := "user://levi_profile.json"

const STAMINA_MAX := 20
const STAMINA_COST := 5
const STAMINA_SECONDS := 720  # one point every 12 minutes

var level := 1
var exp := 0
var stamina := STAMINA_MAX
## Unix time the next stamina point counts from (only meaningful below the cap).
var stamina_since := 0
var unlocked := 1  # chapters 0 .. unlocked-1 can be played
var best := {}  # chapter index (as String) -> best stage reached
var chapter := 0  # last chapter shown on the hub
var view := "third"  # 3D battle camera: "third" (over the shoulder) or "top" (straight down); HUD button


static func exp_to_next(lv: int) -> int:
	return 20 + 10 * (lv - 1)


## Adds EXP; returns how many levels were gained.
func add_exp(amount: int) -> int:
	exp += amount
	var gained := 0
	while exp >= exp_to_next(level):
		exp -= exp_to_next(level)
		level += 1
		gained += 1
	return gained


## Brings stamina up to date with the clock.
func regen(now: int) -> void:
	if stamina >= STAMINA_MAX:
		stamina_since = now
		return
	var ticks := maxi(now - stamina_since, 0) / STAMINA_SECONDS
	stamina = mini(stamina + ticks, STAMINA_MAX)
	stamina_since = now if stamina >= STAMINA_MAX else stamina_since + ticks * STAMINA_SECONDS


## Seconds until the next point, 0 when full.
func next_stamina_in(now: int) -> int:
	return 0 if stamina >= STAMINA_MAX else STAMINA_SECONDS - (now - stamina_since)


func spend_stamina(now: int) -> bool:
	regen(now)
	if stamina < STAMINA_COST:
		return false
	if stamina >= STAMINA_MAX:
		stamina_since = now
	stamina -= STAMINA_COST
	return true


func best_stage(ch: int) -> int:
	return best.get(str(ch), 0)


## Records a finished run. Returns true when it is a new best.
func record(ch: int, reached: int, cleared: bool) -> bool:
	var is_best := reached > best_stage(ch)
	if is_best:
		best[str(ch)] = reached
	if cleared:
		unlocked = maxi(unlocked, ch + 2)
	return is_best


func save() -> Error:
	return AtomicFile.write_text(save_path, JSON.stringify({"version": VERSION, "level": level, "exp": exp,
		"stamina": stamina, "stamina_since": stamina_since, "unlocked": unlocked, "best": best, "chapter": chapter, "view": view}))


## Missing or broken values fall back to a fresh profile; numbers are clamped.
func load_save(now: int) -> void:
	stamina_since = now
	var text := AtomicFile.read_bytes(save_path).get_string_from_utf8()
	var data: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if data is Dictionary:
		level = maxi(int(data.get("level", 1)), 1)
		exp = maxi(int(data.get("exp", 0)), 0)
		stamina = clampi(int(data.get("stamina", STAMINA_MAX)), 0, STAMINA_MAX)
		stamina_since = mini(int(data.get("stamina_since", now)), now)
		unlocked = maxi(int(data.get("unlocked", 1)), 1)
		best = data.get("best", {}) if data.get("best") is Dictionary else {}
		chapter = maxi(int(data.get("chapter", 0)), 0)
		view = "top" if data.get("view") == "top" else "third"
	regen(now)
