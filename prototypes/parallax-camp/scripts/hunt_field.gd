extends Node2D
## Idle hunting field (spec: docs/parallex/spec.md). Loads the current map scene (scenes/maps/<id>.tscn) into
## %MapSlot: hunting maps with monsters that belong to this player only (no kill stealing), or the town with its
## shop and job instructor. The traveler auto-hunts (or the player drives with the stick and attack button).
## Attacks run on frame data (startup → impact with hitstop → recovery, spec §8.2). Live play uses the same
## rules as offline settlement (idle_sim.gd); away time is paid on load.

const Sim = preload("res://scripts/idle_sim.gd")
const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const Haptics = preload("res://addons/proto_kit/haptics.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const MOB_SCENE := preload("res://scenes/mob.tscn")
const NUMBER_SCENE := preload("res://scenes/damage_number.tscn")
const ROW_SCENE := preload("res://scenes/list_row.tscn")
const TAG_SCENE := preload("res://scenes/name_tag.tscn")
const OPEN_SFX := preload("res://assets/sfx/open.ogg")
const CLOSE_SFX := preload("res://assets/sfx/close.ogg")
const APPEAR_SFX := preload("res://assets/sfx/appear.ogg")
const CJK_FONT := preload("res://assets/fonts/NotoSansTC.otf")

const UI_SIZE := Vector2i(1440, 810)
const ATTACK_RANGE := 30.0
const SAME_LEVEL := 14.0
const AUTOSAVE_SECONDS := 10.0
const MIN_AWAY_SECONDS := 30.0
const STACK_SECONDS := 0.5
const STACK_STEP := 14.0
const LAYERS := ["Sky", "Far", "Mid", "Near", "Closest"]
const REST_NAMES := {"str": "力量", "dex": "敏捷", "keep": "保留（手動分配）"}
const WINDUP := 0.45  # seconds a heavy attack is telegraphed (spec §4.4)
const SHOT_SECONDS := 0.18
## Shop rows before the goods: one-tap prep, sell materials, red / blue restock, bag expansion.
const SHOP_HEAD := 5
const SLOT_NAMES := {"weapon": "武器", "hat": "帽子", "top": "衣服", "shoes": "鞋子"}

# Attack frame data at 60 physics fps (spec §8.2). Startup: wind-up, weapon raised behind. Impact: damage,
# numbers, sparks, flash, knockback, then a hitstop that freezes the attacker and the target (visual only, the
# rules keep running). Recovery: follow-through and settle. The whole swing fits inside ATTACK_INTERVAL.
const STARTUP_FRAMES := 5
const RECOVERY_FRAMES := 12
const HITSTOP := {"hit": 3, "crit": 5, "kill": 7}
## Weapon angle (degrees, facing right) at frame keys: rest, raised behind, swung through, eased down.
const WEAPON_KEYS := [[0, -40.0], [STARTUP_FRAMES, -125.0], [STARTUP_FRAMES + 1, 70.0], [STARTUP_FRAMES + RECOVERY_FRAMES, 95.0]]

@export var save_path := "user://hunt.json"
## Tests freeze the wall clock through this; 0 means use the system clock.
@export var fixed_now := 0.0
@export var bag_dim := 0.3
@export var modal_dim := 0.6
@export var open_time := 0.18
@export var close_time := 0.12

@onready var _player: CharacterBody2D = %Player
@onready var _player_art: AnimatedSprite2D = _player.get_node("%Art")
@onready var _rig: CameraRig = %CameraRig
@onready var _sfx = %Sfx
@onready var _mobs: Node2D = %Mobs
@onready var _map_slot: Node2D = %MapSlot
@onready var _numbers: Control = %Numbers
@onready var _tags: Control = %Tags
@onready var _view: SubViewportContainer = %View
@onready var _world: SubViewport = %World
@onready var _slash: Polygon2D = %Slash
@onready var _weapon: Sprite2D = %Weapon
@onready var _spark: CPUParticles2D = %Spark
@onready var _shot: Polygon2D = %Shot
@onready var _level: Label = %Level
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_text: Label = %HpText
@onready var _mp_bar: ProgressBar = %MpBar
@onready var _mp_text: Label = %MpText
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _xp_text: Label = %XpText
@onready var _meso: Label = %Meso
@onready var _map_name: Label = %MapName
@onready var _rate: Label = %Rate
@onready var _toast: Label = %Toast
@onready var _potion_slot: Button = %PotionSlot
@onready var _blue_slot: Button = %BlueSlot
@onready var _auto_button: Button = %AutoButton
@onready var _map_button: Button = %MapButton
@onready var _skill_button: Button = %SkillButton
@onready var _bag_button: Button = %BagButton
@onready var _shop_button: Button = %ShopButton
@onready var _job_button: Button = %JobButton
@onready var _stats_button: Button = %StatsButton
@onready var _manual: Control = %ManualControls
@onready var _stick = %Stick
@onready var _attack_button: Button = %AttackButton
@onready var _jump_button: Button = %JumpButton
@onready var _stats_overlay: Control = %StatsOverlay
@onready var _stats_text: Label = %StatsText
@onready var _plus_str: Button = %PlusStr
@onready var _plus_dex: Button = %PlusDex
@onready var _plan_auto: Button = %PlanAuto
@onready var _dex_down: Button = %DexDown
@onready var _dex_target: Label = %DexTarget
@onready var _dex_up: Button = %DexUp
@onready var _rest_button: Button = %RestButton
@onready var _bag_overlay: Control = %BagOverlay
@onready var _bag_stats: Label = %BagStats
@onready var _bag_grid: GridContainer = %BagGrid
@onready var _bag_cap: Label = %BagCap
@onready var _buy_button: Button = %BuyButton
@onready var _enhance_button: Button = %EnhanceButton
@onready var _potion_threshold: Button = %BagSupplies.get_node("Threshold")
@onready var _overflow: Button = %BagSupplies.get_node("Overflow")
var _inspected_piece: Dictionary = {}

@onready var _auto_blue: Button = %AutoBlue
@onready var _enhance_overlay: Control = %EnhanceOverlay
@onready var _enhance_list: VBoxContainer = %EnhanceList
@onready var _map_overlay: Control = %MapOverlay
@onready var _map_list: VBoxContainer = %MapList
@onready var _skill_overlay: Control = %SkillOverlay
@onready var _skill_list: VBoxContainer = %SkillList
@onready var _sp_label: Label = %SpLabel
@onready var _skill_auto: Button = %SkillAuto
@onready var _shop_overlay: Control = %ShopOverlay
@onready var _shop_list: VBoxContainer = %ShopList
@onready var _shop_meso: Label = %ShopMeso
@onready var _job_overlay: Control = %JobOverlay
@onready var _job_text: Label = %JobText
@onready var _job_a: Button = %JobA
@onready var _job_b: Button = %JobB
@onready var _report_overlay: Control = %ReportOverlay
@onready var _report_text: Label = %ReportText
@onready var _report_claim: Button = %ReportClaim
@onready var _death_overlay: Control = %DeathOverlay
@onready var _death_text: Label = %DeathText
@onready var _revive_button: Button = %ReviveButton

var save := {}
var auto := true
var last_report := {}
var _rng := RandomNumberGenerator.new()
var _haptics := Haptics.new()
var _map: Node2D
var _start := Vector2.ZERO
var _target: Node2D
var _engaged: Node2D
var _cooldown := 0.0
var _mob_cooldown := 0.0
var _autosave := AUTOSAVE_SECONDS
var _overlay_tweens := {}
var _toast_tween: Tween
var _stacks := {}  # mob -> [last pop time, layer]
var _plat_rects: Array[Rect2] = []
var _npc_tags := []  # [Label, npc Node2D]
var _atk_frame := -1  # -1: not attacking; else frames since the swing started
var _atk_target: Node2D
var _atk_left := false
var _hitstop := 0
var _next_heavy := false
var _winding := false
var _poison_shown := 0.0
var _poison_clock := 0.0
var _bag_cells := []  # per bag grid cell: ["stack", key] or ["gear", index into save.gear]


## Nodes outside the fantasy theme (the kit OrientationGuard) would use Godot's default font, which has no CJK
## glyphs on the web (no system fonts there): blank boxes. Set before the children are ready.
func _enter_tree() -> void:
	ThemeDB.fallback_font = CJK_FONT


func _ready() -> void:
	# Non-pixel UI at 1440×810; the pixel world renders at 480×270 in %World and is shown 3× (spec §5).
	# Wider phones (19.5:9) see more field instead of black bars. Only here: camp and Ridge Run keep 480×270.
	var win := get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_size = UI_SIZE
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	$OrientationGuard/Cover/Message.add_theme_font_override("font", CJK_FONT)
	$OrientationGuard/Cover/Message.add_theme_font_size_override("font_size", 40)
	_player.sound_requested.connect(_sfx.play)
	_rig.follow(_player)
	_auto_button.toggled.connect(_on_auto_toggled)
	_map_button.pressed.connect(_open_maps)
	_skill_button.pressed.connect(_open_skills)
	_shop_button.pressed.connect(_open_shop)
	_job_button.pressed.connect(_open_job)
	_bag_button.pressed.connect(_open_bag)
	_stats_button.pressed.connect(_open_stats)
	for close in [["BagClose", _bag_overlay], ["StatsClose", _stats_overlay], ["MapClose", _map_overlay],
			["SkillClose", _skill_overlay], ["ShopClose", _shop_overlay], ["JobClose", _job_overlay],
			["EnhanceClose", _enhance_overlay]]:
		get_node("%" + close[0]).pressed.connect(_close.bind(close[1]))
	_plus_str.pressed.connect(_allocate.bind("str"))
	_plus_dex.pressed.connect(_allocate.bind("dex"))
	_plan_auto.toggled.connect(_on_plan_auto)
	_dex_down.pressed.connect(_step_dex_target.bind(-5))
	_dex_up.pressed.connect(_step_dex_target.bind(5))
	_rest_button.pressed.connect(_cycle_rest)
	_skill_auto.toggled.connect(_on_skill_auto)
	_job_a.pressed.connect(_take_job.bind(0))
	_job_b.pressed.connect(_take_job.bind(1))
	%JobC.pressed.connect(_take_job.bind(2))
	_buy_button.pressed.connect(_buy_potions)
	_enhance_button.pressed.connect(_open_enhance)
	_auto_blue.toggled.connect(_on_auto_blue)
	_potion_threshold.pressed.connect(_cycle_potion_threshold)
	_overflow.pressed.connect(_toggle_overflow)
	_potion_slot.pressed.connect(_drink)
	_blue_slot.pressed.connect(_drink_blue)
	for i in _bag_grid.get_child_count():
		_bag_grid.get_child(i).pressed.connect(_on_bag_cell.bind(i))
	for slot in Sim.EQUIP_SLOTS:
		_worn_slot(slot).pressed.connect(_on_worn.bind(slot))
	_attack_button.button_down.connect(_manual_attack)
	_jump_button.button_down.connect(_manual_jump)
	_report_claim.pressed.connect(_claim_report)
	_revive_button.pressed.connect(_revive)
	for o in [_bag_overlay, _stats_overlay, _map_overlay, _skill_overlay, _shop_overlay, _job_overlay, _enhance_overlay,
			_report_overlay, _death_overlay]:
		o.hide()
	_load()
	_rng.seed = save.seed
	_load_map()
	_refresh_hud(true)
	if save.dead:
		_player.set_downed(true)
		_show_death(0)
	if not last_report.is_empty():
		_show_report(last_report)


func now() -> float:
	return fixed_now if fixed_now > 0.0 else Time.get_unix_time_from_system()


func _load() -> void:
	var text := AtomicFile.read_bytes(save_path).get_string_from_utf8()
	var data = JSON.parse_string(text) if text else null
	if data is Dictionary and Sim.migrate(_ints(data)):
		save = data
	else:
		save = Sim.new_save(randi(), now())
		return
	var away := now() - float(save.saved_at)
	if away >= MIN_AWAY_SECONDS and not save.dead:
		last_report = Sim.settle(save, away, now())
	save.saved_at = now()


func write_save() -> void:
	save.saved_at = now()
	AtomicFile.write_text(save_path, JSON.stringify(save))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if not save.is_empty():
			write_save()


func in_town() -> bool:
	return Sim.MAPS[save.map].has("town")


# --- maps ----------------------------------------------------------------------------------------------------

## Instances scenes/maps/<save.map>.tscn, grades the shared parallax, spawns this player's monsters.
func _load_map() -> void:
	for old in _map_slot.get_children():
		old.free()
	_map = load("res://scenes/maps/%s.tscn" % save.map).instantiate()
	_map_slot.add_child(_map)
	var data: Dictionary = Sim.MAPS[save.map]
	_world.get_node("Sky/ForestBackdrop").visible = save.map == "trail"
	for layer in ["Far", "Mid"]:
		_world.get_node(layer).visible = save.map != "trail"
	_plat_rects.clear()
	for body in _map.get_node("Platforms").get_children():
		var shape: RectangleShape2D = body.get_node("CollisionShape2D").shape
		_plat_rects.append(Rect2(body.position, Vector2(shape.size.x, 0)))
	_start = _map.get_node("Start").position
	_rig.limits = Rect2(0, -80, float(_map.get_meta("width")), 413)
	for layer in LAYERS:
		_world.get_node(layer).modulate = Color(data.tint)
	_world.get_node("Sky/NightSky").self_modulate.a = 1.0 if data.get("night", false) else 0.0
	for pair in _npc_tags:
		pair[0].queue_free()
	_npc_tags.clear()
	for n in _numbers.get_children():
		n.queue_free()  # numbers are anchored to the old map's coordinates
	for npc in _map.get_node("Npcs").get_children():
		if npc.get_meta("tag", "") != "":
			var tag: Label = TAG_SCENE.instantiate()
			tag.text = npc.get_meta("tag")
			_tags.add_child(tag)
			_npc_tags.append([tag, npc])
	_spawn_map()
	_end_attack()
	_player.respawn_at(_start)
	_rig.reset_to_target()
	_shop_button.visible = in_town()
	_job_button.visible = in_town()


func _go(map_id: String) -> void:
	save.map = map_id
	_load_map()
	write_save()
	_refresh_hud()
	_show_toast(Sim.MAPS[map_id].name)


func _spawn_map() -> void:
	_stacks.clear()
	for mob in _mobs.get_children():
		mob.free()
	var ids := []
	var spawns: Dictionary = Sim.MAPS[save.map].mobs
	for id in spawns:
		for i in spawns[id]:
			ids.append(id)
	var markers := _map.get_node("Spawns").get_children()
	for i in mini(ids.size(), markers.size()):
		var id: String = ids[(i * 5) % ids.size()]
		var mob := MOB_SCENE.instantiate()
		_mobs.add_child(mob)
		mob.setup(id, Sim.MOBS[id], markers[i].position)
		mob.died.connect(_on_mob_died)
	_target = null
	_engaged = null


func _on_mob_died(mob: Node2D) -> void:
	await get_tree().create_timer(Sim.RESPAWN_SECONDS - 1.0, false).timeout
	if is_instance_valid(mob):
		mob.respawn()


# --- frame loop ----------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	for pair in _npc_tags:
		var tag: Label = pair[0]
		tag.size = tag.get_minimum_size()
		tag.position = to_ui(pair[1].position + Vector2(0, -52)) - Vector2(tag.size.x / 2.0, tag.size.y)


func _physics_process(delta: float) -> void:
	_autosave -= delta
	if _autosave <= 0.0:
		_autosave = AUTOSAVE_SECONDS
		write_save()
	var w := 1.0 - exp(-12.0 * delta)
	_hp_bar.value = lerpf(_hp_bar.value, save.hp, w)
	_mp_bar.value = lerpf(_mp_bar.value, save.mp, w)
	_xp_bar.value = lerpf(_xp_bar.value, save.xp, w)
	if save.dead:
		_player.auto_drive = true
		_player.drive = 0.0
		return
	for id in Sim.tick(save, delta):
		_on_buff_cast(id)
	if _poison_ticks(delta):
		return
	var mana := Sim.auto_mana(save)
	if mana > 0:
		_after_mana(mana)
	_hp_text.text = "HP %d / %d" % [floori(save.hp), Sim.max_hp(save)]
	_mp_text.text = "MP %d / %d" % [floori(save.mp), Sim.max_mp(save)]
	_cooldown = maxf(0.0, _cooldown - delta)
	_advance_attack()
	_player.auto_drive = true
	if auto:
		_auto_hunt(delta)
	else:
		_manual_play(delta)


func _auto_hunt(delta: float) -> void:
	if _atk_frame >= 0:
		_player.drive = 0.0
		return
	if _player.is_on_floor() or not is_instance_valid(_target) or not _target.alive:
		_target = _pick_target()
	if _target == null:
		_player.drive = 0.0
		_engaged = null
		return
	if _in_range(_target):
		_player.drive = 0.0
		_player.face(_target.position.x < _player.global_position.x)
		_engage(_target, delta)
		if _cooldown <= 0.0:
			_start_attack(_target)
	else:
		if _in_reach(_target):
			_engage(_target, delta)  # a ranged monster shoots while the player walks in
		else:
			_engaged = null
		_steer(_target)


## Manual: stick (or A/D) moves, jump and attack buttons (or Space / J), down + jump (or S) drops through.
func _manual_play(delta: float) -> void:
	var axis: float = _stick.vector.x if _stick.vector != Vector2.ZERO else Input.get_axis(&"walk_left", &"walk_right")
	_player.drive = axis
	if Input.is_action_just_pressed(&"attack"):
		_manual_attack()
	if Input.is_action_just_pressed(&"drop"):
		_player.drop_down()
	if _winding and is_instance_valid(_engaged) and _engaged.alive:
		_engage(_engaged, delta)
		return
	var near := _nearest_in_range()
	if near == null:
		for mob in _mobs.get_children():
			if _in_reach(mob):
				near = mob
				break
	if near:
		_engage(near, delta)
	else:
		_engaged = null


func _manual_attack() -> void:
	if auto or save.dead or _cooldown > 0.0 or _atk_frame >= 0:
		return
	var left: bool = _player_art.flip_h
	var best: Node2D
	for mob in _mobs.get_children():
		var dx: float = mob.position.x - _player.global_position.x
		if mob.alive and absf(mob.position.y - _player.global_position.y) < 28.0 and absf(dx) <= Sim.attack_reach(save) + 6.0 \
				and (dx < 4.0 if left else dx > -4.0):
			if best == null or absf(dx) < absf(best.position.x - _player.global_position.x):
				best = mob
	_start_attack(best)


func _manual_jump() -> void:
	if _stick.vector.y > 0.5:
		_player.drop_down()
	else:
		_player.request_jump()


## Monster hits back while the player stands in its reach (every MOBS[id].atk seconds, first hit half a beat
## in). A heavy attack is decided one attack ahead so the monster can wind up WINDUP seconds before it lands.
func _engage(mob: Node2D, delta: float) -> void:
	var interval: float = Sim.MOBS[mob.mob_id].atk
	if _engaged != mob:
		_engaged = mob
		_mob_cooldown = interval * 0.5
		_next_heavy = Sim.roll_heavy(mob.mob_id, _rng)
		_winding = false
	_mob_cooldown -= delta
	if _next_heavy and not _winding and _mob_cooldown <= WINDUP and mob.alive:
		_winding = true
		mob.windup(WINDUP)
	if _mob_cooldown <= 0.0 and mob.alive:
		_mob_cooldown += interval
		_mob_attack(mob, _next_heavy)
		_next_heavy = Sim.roll_heavy(mob.mob_id, _rng)
		_winding = false


## Melee lunges; a ranged monster out of melee reach fires a shot and the hit lands when it arrives.
func _mob_attack(mob: Node2D, heavy: bool) -> void:
	var dx: float = absf(mob.position.x - _player.global_position.x)
	if heavy and not auto and (not _player.is_on_floor() or not _in_range(mob)):
		_pop("MISS", _player.global_position + Vector2(0, -50), "skillname")
		return
	if Sim.MOBS[mob.mob_id].pattern != "ranged" or dx <= ATTACK_RANGE + 6.0:
		_mob_hits_player(mob, heavy)
		return
	_shot.global_position = mob.position + Vector2(0, -14)
	_shot.visible = true
	var t := create_tween()
	t.tween_property(_shot, "global_position", _player.global_position + Vector2(0, -16), SHOT_SECONDS)
	t.tween_callback(func():
		_shot.visible = false
		if is_instance_valid(mob) and not save.dead:
			_mob_hits_player(mob, heavy, false))


## A ranged monster in shooting reach on the player's level.
func _in_reach(mob: Node2D) -> bool:
	var p := _player.global_position
	return mob.alive and Sim.MOBS[mob.mob_id].pattern == "ranged" and absf(mob.position.x - p.x) <= Sim.RANGED_REACH \
		and absf(mob.position.y - p.y) < SAME_LEVEL


## Poison damage over time; a number every second. Returns true when it killed the player.
func _poison_ticks(delta: float) -> bool:
	var lost := Sim.poison_tick(save, delta)
	if save.dead:
		_on_death()
		return true
	_poison_shown += lost
	_poison_clock -= delta
	if _poison_clock <= 0.0 and _poison_shown >= 1.0:
		_pop("-%d" % floori(_poison_shown), _player.global_position + Vector2(8, -52), "poison")
		_poison_shown -= floorf(_poison_shown)
		_poison_clock = 1.0
	if lost > 0.0:
		var healed := Sim.auto_potion(save)
		if healed > 0:
			_after_drink(healed)
	return false


func _in_range(mob: Node2D) -> bool:
	var p := _player.global_position
	return _player.is_on_floor() and absf(mob.position.x - p.x) <= Sim.attack_reach(save) and absf(mob.position.y - p.y) < SAME_LEVEL


func _nearest_in_range() -> Node2D:
	var best: Node2D
	var nearest := INF
	for mob in _mobs.get_children():
		var distance := _player.global_position.distance_squared_to(mob.global_position)
		if mob.alive and _in_range(mob) and distance < nearest:
			best = mob
			nearest = distance
	return best


## Keep a jump committed until landing, then reacquire the closest living monster.
func _pick_target() -> Node2D:
	var best: Node2D
	var best_cost := INF
	var p := _player.global_position
	for mob in _mobs.get_children():
		if mob.alive:
			var cost := p.distance_squared_to(mob.global_position)
			if cost < best_cost:
				best_cost = cost
				best = mob
	return best


## Platform under `at` (standing on its top), or an empty Rect2.
func _platform_at(at: Vector2) -> Rect2:
	for r in _plat_rects:
		if at.x >= r.position.x and at.x <= r.end.x and absf(at.y - r.position.y) < 6.0:
			return r
	return Rect2()


## Walks, jumps (double jump onto platforms) or drops through a platform toward the target. No ladders.
func _steer(mob: Node2D) -> void:
	var p := _player.global_position
	var t := mob.position
	var dx := t.x - p.x
	var dy := t.y - p.y
	if absf(dy) < SAME_LEVEL:
		_player.drive = signf(dx)
		return
	var plat := _platform_at(t)
	if dy < 0.0 and plat.size.x > 0.0:
		var lo := plat.position.x + 14.0
		var hi := plat.end.x - 14.0
		if _player.is_on_floor():
			var gx := clampf(p.x, lo, hi)
			if absf(gx - p.x) > 3.0:
				_player.drive = signf(gx - p.x)
			else:
				_player.drive = 0.0
				_player.request_jump()
		else:
			_player.drive = signf(dx) if absf(dx) > 6.0 else 0.0
			if _player.velocity.y > -40.0 and _player.can_air_jump() and p.y > plat.position.y - 2.0:
				_player.request_jump()
		return
	var mine := _platform_at(p)
	if dy > 0.0 and _player.is_on_floor() and mine.size.x > 0.0 and t.x > mine.position.x and t.x < mine.end.x:
		_player.drive = 0.0
		_player.drop_down()
	else:
		_player.drive = signf(dx) if absf(dx) > 4.0 else 0.0


# --- attack frames (spec §8.2) -------------------------------------------------------------------------------

## Starts a swing (target may be null: a manual whiff). Damage lands on the impact frame.
func _start_attack(mob: Node2D) -> void:
	_cooldown = Sim.ATTACK_INTERVAL
	_atk_frame = 0
	_atk_target = mob
	_atk_left = mob.position.x < _player.global_position.x if mob else _player_art.flip_h
	_player.face(_atk_left)
	var item: Dictionary = Sim.ITEMS[Sim.weapon_id(save)]
	_weapon.texture = _icon(Sim.weapon_id(save))
	_weapon.offset = Vector2(0, -_weapon.texture.get_height() * 0.4) if Sim.weapon_id(save) == "wood_sword" else Vector2(14, -14)
	_weapon.modulate = Color(item.tint)
	_weapon.visible = true
	_pose_weapon()
	_player_art.scale = Vector2(0.94, 1.06)
	_sfx.play(&"swing")


func _advance_attack() -> void:
	if _atk_frame < 0:
		return
	if _hitstop > 0:
		_hitstop -= 1
		if _hitstop == 0:
			_player_art.speed_scale = 1.0
		return
	_atk_frame += 1
	_pose_weapon()
	if _atk_frame == STARTUP_FRAMES:
		_impact()
	elif _atk_frame > STARTUP_FRAMES:
		var k := float(_atk_frame - STARTUP_FRAMES) / RECOVERY_FRAMES
		_player_art.scale = Vector2(1.12, 0.9).lerp(Vector2.ONE, k)
		_weapon.modulate.a = 1.0 - k * k
	if _atk_frame >= STARTUP_FRAMES + RECOVERY_FRAMES:
		_end_attack()


func _end_attack() -> void:
	_atk_frame = -1
	_atk_target = null
	_hitstop = 0
	_weapon.visible = false
	_player_art.scale = Vector2.ONE
	_player_art.speed_scale = 1.0


func _pose_weapon() -> void:
	var angle: float = WEAPON_KEYS[-1][1]
	for i in WEAPON_KEYS.size() - 1:
		var a: Array = WEAPON_KEYS[i]
		var b: Array = WEAPON_KEYS[i + 1]
		if _atk_frame >= a[0] and _atk_frame < b[0]:
			angle = lerpf(a[1], b[1], float(_atk_frame - a[0]) / (b[0] - a[0]))
			break
	var dir := -1.0 if _atk_left else 1.0
	_weapon.global_position = _player.global_position + Vector2(dir * 4.0, -18.0)
	var weapon_scale := 27.0 / _weapon.texture.get_height() if Sim.weapon_id(save) == "wood_sword" else 0.36
	_weapon.scale = Vector2(dir * weapon_scale, weapon_scale)
	_weapon.rotation = deg_to_rad(angle) * dir


## The impact frame: damage, numbers, sparks, knockback, slash, sound, shake, then hitstop.
func _impact() -> void:
	var mob := _atk_target
	var reach := Sim.attack_reach(save) + 10.0
	if mob == null or not mob.alive or absf(mob.position.x - _player.global_position.x) > reach \
			or absf(mob.position.y - _player.global_position.y) >= (SAME_LEVEL if auto else 28.0):
		_swing(_atk_left, false)
		return
	var res := Sim.attack(save, mob.mob_id, _rng)
	var targets := [mob]
	for other in _mobs.get_children():
		if targets.size() >= Sim.max_targets(res.skill):
			break
		var offset: Vector2 = other.global_position - _player.global_position
		if other != mob and other.alive and absf(offset.y) < 28.0 and absf(offset.x) <= reach and (offset.x < 0) == _atk_left:
			targets.append(other)
	var crit := false
	var killed := false
	var stop: int = HITSTOP.hit
	for target in targets:
		var hits: Array = res.hits if target == mob else Sim.secondary_hits(save, target.mob_id, res.skill, _rng)
		var result := _land_hits(target, hits, res.skill)
		crit = crit or result.crit
		killed = killed or result.killed
		stop = maxi(stop, result.stop)
	_spark.global_position = mob.position + Vector2((8.0 if _atk_left else -8.0), -12.0)
	_spark.color = Color(1, 0.6, 0.35) if res.skill != "" or crit else Color(1, 0.92, 0.65)
	_spark.amount = 18 if res.skill != "" or crit else 10
	_spark.restart()
	_swing(_atk_left, res.skill != "")
	if res.skill != "":
		_pop(Sim.SKILLS[res.skill].name, _player.global_position + Vector2(-10, -78), "skillname")
	_sfx.play(&"crit" if crit else &"hit")
	_hitstop = stop
	_player_art.speed_scale = 0.0
	_player_art.scale = Vector2(1.12, 0.9)
	if killed:
		_rig.shake(Vector2.RIGHT, 2.5, 0.16, 26.0)
		_haptics.buzz(1)
	elif crit:
		_rig.shake(Vector2.RIGHT, 1.8, 0.1, 30.0)
		_haptics.buzz(0)


func _land_hits(mob: Node2D, hits: Array, skill: String) -> Dictionary:
	var crit := false
	for i in hits.size():
		var h: Dictionary = hits[i]
		crit = crit or h.crit
		var style := "crit" if h.crit else ("skill" if skill != "" and i == 0 else "dmg")
		_pop_stacked(mob, str(h.dmg) if h.dmg else "MISS", style)
	var killed := false
	var total := 0
	for h in hits:
		total += h.dmg
	var stop: int = HITSTOP.hit
	if crit:
		stop = HITSTOP.crit
	if mob.hp - total <= 0:
		stop = HITSTOP.kill
		killed = true
	if total > 0:
		mob.take_hit(total, _player.global_position.x, stop / 60.0, 5.0 if skill != "" else 3.0)
	if killed:
		_on_kill(mob)
	return {"crit": crit, "killed": killed, "stop": stop}


func _on_buff_cast(id: String) -> void:
	_sfx.play(&"buff")
	_pop(Sim.SKILLS[id].name, _player.global_position + Vector2(0, -58), "buff")
	_flash_player(Color(0.7, 0.9, 1.4))


func _mob_hits_player(mob: Node2D, heavy := false, lunge := true) -> void:
	var dmg := Sim.mob_damage(save, mob.mob_id, _rng, heavy)
	if dmg <= 0:
		_pop("MISS", _player.global_position + Vector2(0, -52), "skillname")
		return
	if lunge:
		mob.lunge(_player.global_position.x)
	_sfx.play(&"hurt")
	_pop(str(dmg), _player.global_position + Vector2(-6, -60), "heavy" if heavy else "hurt")
	_flash_player(Color(1.0, 0.45, 0.45))
	if heavy:
		_rig.shake(Vector2.RIGHT, 4.0, 0.2, 24.0)
		_haptics.buzz(1)
	else:
		_rig.shake(Vector2.RIGHT, 2.0, 0.12, 28.0)
	if Sim.take_damage(save, dmg):
		_on_death()
		return
	var stacks: int = save.poison.size()
	Sim.add_poison(save, mob.mob_id, dmg)
	if save.poison.size() > stacks and stacks == 0:
		_pop("中毒", _player.global_position + Vector2(14, -70), "poison", 0.1)
	var healed := Sim.auto_potion(save)
	if healed > 0:
		_after_drink(healed)


func _on_kill(mob: Node2D) -> void:
	_sfx.play(&"kill")
	var r := Sim.kill_rewards(mob.mob_id, _rng)
	var g := Sim.gain(save, r)
	_pop("+%d EXP" % r.xp, mob.position + Vector2(0, -52), "exp", 0.15)
	if r.meso > 0:
		_pop("+%d 楓幣" % r.meso, mob.position + Vector2(0, -62), "meso", 0.25)
		_sfx.play(&"coin")
	for key in r.items:
		if g.lost.has(key):
			_show_toast("背包滿了：%s 沒撿到" % Sim.ITEMS[key].name)
		elif not Sim.is_gear(key) and Sim.ITEMS[key].kind != "etc":
			_show_toast("撿到 %s ×%d" % [Sim.ITEMS[key].name, r.items[key]])
	for piece in r.gear:
		if not g.lost.has(piece.id):
			_show_toast("撿到 %s（%s）" % [Sim.ITEMS[piece.id].name, _roll_text(piece)])
	if g.equipped:
		_show_toast("裝備了 %s！" % Sim.ITEMS[g.equipped].name)
		UiAnim.burst(_toast)
	if g.levels > 0:
		_sfx.play(&"levelup")
		_pop("LEVEL UP!", _player.global_position + Vector2(0, -66), "level", 0.1)
		var extra := ""
		if save.ap > 0:
			extra += "　AP +%d" % save.ap
		if save.sp > 0:
			extra += "　SP +%d" % save.sp
		_show_toast("升到 Lv.%d" % save.lv + extra)
		UiAnim.burst(_level)
	_target = null
	_engaged = null
	_refresh_hud()


# --- HP, potions, death ------------------------------------------------------------------------------------

func _drink() -> void:
	var healed := Sim.drink_potion(save)
	if healed > 0:
		_after_drink(healed)
	else:
		_show_toast("沒有藥水了" if save.bag.get("potion", 0) <= 0 else "HP 已滿")


func _drink_blue() -> void:
	var restored := Sim.drink_mana(save)
	if restored > 0:
		_after_mana(restored)
	else:
		_show_toast("沒有藍藥水了" if save.bag.get("blue_potion", 0) <= 0 else "MP 已滿")


func _after_mana(restored: int) -> void:
	_sfx.play(&"potion")
	_pop("+%d" % restored, _player.global_position + Vector2(10, -50), "mana")
	_refresh_hud()


func _after_drink(healed: int) -> void:
	_sfx.play(&"potion")
	_pop("+%d" % healed, _player.global_position + Vector2(0, -56), "heal")
	_flash_player(Color(0.6, 1.0, 0.6))
	_refresh_hud()


func _on_death() -> void:
	_sfx.play(&"death")
	_end_attack()
	_player.set_downed(true)
	_target = null
	_engaged = null
	_show_death(roundi(Sim.xp_to_next(save.lv) * Sim.DEATH_XP_LOSS))
	write_save()


func _show_death(lost_xp: int) -> void:
	_death_text.text = "你倒下了。\n%s回到營地復活，HP、MP 全滿。" % ("失去 %d 經驗。\n" % lost_xp if lost_xp > 0 else "")
	_refresh_hud()
	_open(_death_overlay, modal_dim)


func _revive() -> void:
	Sim.revive(save)
	_player.set_downed(false)
	_close(_death_overlay)
	_go("town")


func _buy_potions() -> void:
	if Sim.buy_potions(save, 10):
		_sfx.play(&"coin")
		UiAnim.burst(_buy_button)
		_fill_bag()
		_refresh_hud()
	else:
		_show_toast("楓幣不足（需要 %d）" % (10 * Sim.POTION_PRICE))


# --- stats and auto plan -------------------------------------------------------------------------------------

func _open_stats() -> void:
	_fill_stats()
	_open(_stats_overlay, bag_dim)


func _fill_stats() -> void:
	var r := Sim.damage_range(save)
	_stats_text.text = "力量 %d　敏捷 %d　剩餘 AP %d\n傷害 %d～%d　HP 上限 %d　MP 上限 %d" % [
		save.str, save.dex, save.ap, r.x, r.y, Sim.max_hp(save), Sim.max_mp(save)]
	_plus_str.disabled = save.ap <= 0
	_plus_dex.disabled = save.ap <= 0
	_plan_auto.set_pressed_no_signal(save.plan.auto)
	_plan_auto.text = "自動配點：%s" % ("開" if save.plan.auto else "關")
	_dex_target.text = str(save.plan.dex_to)
	_rest_button.text = "其餘點數：%s" % REST_NAMES[save.plan.rest]


func _allocate(stat: String) -> void:
	if Sim.allocate(save, stat):
		UiAnim.burst(_plus_str if stat == "str" else _plus_dex)
		_fill_stats()
		_refresh_hud()


func _on_plan_auto(on: bool) -> void:
	save.plan.auto = on
	Sim.apply_plan(save)
	_fill_stats()
	_refresh_hud()


func _step_dex_target(step: int) -> void:
	save.plan.dex_to = clampi(save.plan.dex_to + step, 5, 300)
	Sim.apply_plan(save)
	_fill_stats()
	_refresh_hud()


func _cycle_rest() -> void:
	var choices := Sim.REST_CHOICES
	save.plan.rest = choices[(choices.find(save.plan.rest) + 1) % choices.size()]
	Sim.apply_plan(save)
	_fill_stats()
	_refresh_hud()


# --- lists: maps, skills, shop; job instructor ---------------------------------------------------------------

func _row(list: Container, title: String, detail: String, action: String, enabled: bool, on_press: Callable) -> Node:
	var row := ROW_SCENE.instantiate()
	list.add_child(row)
	row.get_node("%Title").text = title
	row.get_node("%Detail").text = detail
	var button: Button = row.get_node("%Action")
	button.text = action
	button.disabled = not enabled
	button.visible = action != ""
	button.pressed.connect(on_press)
	return row


func _clear(list: Container) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()


func _open_maps() -> void:
	_fill_maps()
	_open(_map_overlay, bag_dim)
	_map_list.play()


func _fill_maps() -> void:
	_clear(_map_list)
	for id in Sim.MAPS:
		var m: Dictionary = Sim.MAPS[id]
		var detail := "商店、轉職教官。待在這裡離線只會回滿 HP、MP。"
		if not m.mobs.is_empty():
			var k := Sim.kill_rate(save, id)
			var names := []
			for mob in m.mobs:
				names.append(Sim.MOBS[mob].name)
			detail = "%s・約 %d 經驗／時・%s" % ["、".join(names), roundi(Sim.xp_rate(save, id)), _potion_rate(k)]
		var here: bool = id == save.map
		var locked: bool = save.lv < m.min_lv
		var action := "目前" if here else ("Lv.%d 解鎖" % m.min_lv if locked else "前往")
		_row(_map_list, "%s　Lv.%d+" % [m.name, m.min_lv], detail, action, not here and not locked, _pick_map.bind(id))


func _pick_map(id: String) -> void:
	_close(_map_overlay)
	_go(id)


func _open_skills() -> void:
	_fill_skills()
	_open(_skill_overlay, bag_dim)
	_skill_list.play()


func _fill_skills() -> void:
	_clear(_skill_list)
	_sp_label.text = "%s・SP %d" % [Sim.JOBS[save.job].name, save.sp]
	_skill_auto.set_pressed_no_signal(save.skill_auto)
	_skill_auto.text = "自動學習：%s" % ("開" if save.skill_auto else "關")
	var ids := Sim.job_skills(save)
	if ids.is_empty():
		_row(_skill_list, "還沒有技能", "達到 Lv.10 後，到營地找教官選擇劍士、弓箭手或法師。", "", false, func(): pass)
		return
	for id in ids:
		var sk: Dictionary = Sim.SKILLS[id]
		var lv := Sim.skill_level(save, id)
		var row := _row(_skill_list, "%s　Lv.%d / %d" % [sk.name, lv, sk.max], _skill_text(id, maxi(lv, 1)) + ("" if lv > 0 else "（未學）"),
			"+1", save.sp > 0 and lv < sk.max, _learn.bind(id))
		if sk.kind == "attack":
			var main: Button = row.get_node("%Action2")
			main.visible = true
			main.text = "主攻中" if save.main == id else "設為主攻"
			main.disabled = save.main == id or lv <= 0
			main.pressed.connect(_set_main.bind(id))


## Skill description at `lv` (spec §4.7).
func _skill_text(id: String, lv: int) -> String:
	var sk: Dictionary = Sim.SKILLS[id]
	var v := func(key: String) -> float: return sk[key][0] + sk[key][1] * lv
	var text := ""
	match sk.kind:
		"attack":
			text = sk.text % roundi(v.call("mult") * 100.0)
		"buff":
			var key := "guard" if sk.has("guard") else "watk"
			var amount: float = v.call(key) * (100.0 if key == "guard" else 1.0)
			text = sk.text % [roundi(amount), sk.time]
		"passive":
			if sk.has("hp_pct"):
				text = sk.text % roundi(v.call("hp_pct") * 100.0)
			elif sk.has("regen"):
				text = sk.text % v.call("regen")
			elif sk.has("mastery"):
				text = sk.text % roundi(v.call("mastery") * 100.0)
			else:
				text = sk.text % roundi(v.call("extra") * 100.0)
	if sk.has("mp"):
		text += "・MP %d" % roundi(v.call("mp"))
	return text


func _learn(id: String) -> void:
	if Sim.learn(save, id):
		_sfx.play(&"buff")
		_fill_skills()
		_refresh_hud()


func _set_main(id: String) -> void:
	save.main = id
	_fill_skills()


func _on_skill_auto(on: bool) -> void:
	save.skill_auto = on
	Sim.apply_skill_plan(save)
	_fill_skills()
	_refresh_hud()


func _open_shop() -> void:
	_fill_shop()
	_open(_shop_overlay, bag_dim)
	_shop_list.play()


func _fill_shop() -> void:
	_clear(_shop_list)
	_shop_meso.text = "楓幣 %d　背包 %d / %d 格" % [save.meso, Sim.slots_used(save), save.bag_slots]
	var materials := 0
	for key in save.bag:
		if Sim.ITEMS[key].kind == "etc":
			materials += save.bag[key] * Sim.ITEMS[key].sell
	# Rows before the goods (SHOP_HEAD): restocking and selling happen here only, never while hunting.
	_row(_shop_list, "一鍵整備", "賣掉全部素材，再把紅水、藍水補到設定的數量", "整備", true, _prep)
	_row(_shop_list, "賣出全部素材", "素材只能賣錢；背包滿了就撿不到東西", "+%d" % materials, materials > 0, _sell_materials)
	for key in ["potion", "blue_potion"]:
		var need: int = maxi(0, save.restock[key] - save.bag.get(key, 0))
		var unit: float = float(Sim.SHOP[_shop_index(key)][2]) / Sim.SHOP[_shop_index(key)][1]
		var row := _row(_shop_list, "%s補到 %d 瓶" % [Sim.ITEMS[key].name, save.restock[key]],
			"現有 %d 瓶，差 %d 瓶（約 %d 楓幣）" % [save.bag.get(key, 0), need, ceili(need * unit)], "補貨", need > 0, _restock.bind(key))
		var target: Button = row.get_node("%Action2")
		target.visible = true
		target.text = "改目標"
		target.pressed.connect(_cycle_restock.bind(key))
	var price := Sim.bag_price(save)
	_row(_shop_list, "背包擴充 +%d 格" % Sim.BAG_STEP, "目前 %d 格，最多 %d 格；離線越久越需要空間放藥水和戰利品" % [save.bag_slots, Sim.BAG_MAX],
		"%d 楓幣" % price if price > 0 else "已最大", price > 0 and save.meso >= price, _expand_bag)
	for i in Sim.SHOP.size():
		var key: String = Sim.SHOP[i][0]
		var item: Dictionary = Sim.ITEMS[key]
		var title: String = item.name + (" ×%d" % Sim.SHOP[i][1] if Sim.SHOP[i][1] > 1 else "")
		var locked: bool = item.get("req", 1) > save.lv
		_row(_shop_list, title, ("需要 Lv.%d・" % item.req if locked else "") + _item_text(key) + ("・商店貨固定數值" if Sim.is_gear(key) else ""), "%d 楓幣" % Sim.SHOP[i][2],
			not locked and save.meso >= Sim.SHOP[i][2], _buy.bind(i))
	for i in save.gear.size():
		var g: Dictionary = save.gear[i]
		var locked: bool = g.get("locked", false)
		_row(_shop_list, "賣出 %s" % _gear_name(g), "%s・剩 %d 次強化" % [_roll_text(g), g.slots],
			"已鎖定" if locked else "+%d" % Sim.ITEMS[g.id].sell, not locked, _sell_gear.bind(g))


## One line about an item: what it does, and what is worn in its slot for gear.
func _item_text(key: String) -> String:
	var item: Dictionary = Sim.ITEMS[key]
	match item.kind:
		"use":
			return "回復 %d %s" % ([Sim.POTION_HEAL, "HP"] if key == "potion" else [Sim.BLUE_HEAL, "MP"])
		"scroll":
			return "成功率 %d%%：%s +%d" % [roundi(item.rate * 100), "攻擊" if item.fits == "weapon" else "防禦", item.plus]
		"etc":
			return "素材・賣 %d 楓幣" % item.sell
	var stat := "攻擊" if item.kind == "weapon" else "防禦"
	var worn: Dictionary = save.equip.get(item.kind, {})
	var now := "（身上 %s %d）" % [_gear_name(worn), Sim.gear_power(worn)] if not worn.is_empty() else "（身上沒有）"
	return "%s %d・可強化 %d 次%s" % [stat, item.get("watk", item.get("def", 0)), item.slots, now]


func _gear_name(g: Dictionary) -> String:
	return Sim.ITEMS[g.id].name + (" +%d" % g.ups if g.ups > 0 else "")


func _shop_index(key: String) -> int:
	for i in Sim.SHOP.size():
		if Sim.SHOP[i][0] == key:
			return i
	return -1


## Sell every material, then restock both potions (spec §4.8).
func _prep() -> void:
	var earned := Sim.sell_materials(save)
	var red := Sim.restock(save, "potion")
	var blue := Sim.restock(save, "blue_potion")
	_sfx.play(&"coin")
	_show_toast("賣得 %d 楓幣，補了紅水 %d、藍水 %d 瓶" % [earned, red, blue])
	UiAnim.burst(_shop_meso)
	_fill_shop()
	_refresh_hud()


func _restock(key: String) -> void:
	var n := Sim.restock(save, key)
	if n <= 0:
		_show_toast("楓幣不足或背包滿了")
		return
	_sfx.play(&"coin")
	_show_toast("補了 %s %d 瓶" % [Sim.ITEMS[key].name, n])
	UiAnim.burst(_shop_meso)
	_fill_shop()
	_refresh_hud()


func _cycle_restock(key: String) -> void:
	var steps := Sim.RESTOCK_STEPS
	save.restock[key] = steps[(steps.find(save.restock[key]) + 1) % steps.size()]
	_fill_shop()


func _sell_materials() -> void:
	_after_sale(Sim.sell_materials(save))


func _sell_gear(piece: Dictionary) -> void:
	var earned := Sim.sell_gear(save, _piece_index(piece))
	if earned > 0:
		_after_sale(earned)
	else:
		_fill_shop()


func _after_sale(earned: int) -> void:
	_sfx.play(&"coin")
	_show_toast("賣得 %d 楓幣" % earned)
	UiAnim.burst(_shop_meso)
	_fill_shop()
	_refresh_hud()


func _expand_bag() -> void:
	var why := Sim.expand_bag(save)
	if why != "":
		_show_toast(why)
		return
	_sfx.play(&"levelup")
	_show_toast("背包擴充到 %d 格" % save.bag_slots)
	UiAnim.burst(_shop_meso)
	_fill_shop()
	_refresh_hud()


func _buy(index: int) -> void:
	var why := Sim.buy(save, index)
	if why != "":
		_show_toast(why)
		return
	_sfx.play(&"coin")
	_show_toast("買了 %s" % Sim.ITEMS[Sim.SHOP[index][0]].name)
	UiAnim.burst(_shop_meso)
	_fill_shop()
	_refresh_hud()


# --- enhance (scrolls) -----------------------------------------------------------------------------------------

func _open_enhance(piece: Dictionary = {}) -> void:
	_inspected_piece = piece
	_fill_enhance()
	_open(_enhance_overlay, bag_dim)
	_enhance_list.play()


## One row per worn piece and scroll that fits it (spec §4.9).
func _fill_enhance() -> void:
	_clear(_enhance_list)
	var heading: Label = _enhance_overlay.get_node("Panel/Rows/Title")
	var info: Label = _enhance_overlay.get_node("Panel/Rows/EnhanceInfo")
	if _inspected_piece.is_empty():
		heading.text = "裝備強化"
		info.text = "每張卷軸用掉一次強化次數"
		for slot in Sim.EQUIP_SLOTS:
			if save.equip.has(slot):
				_scroll_rows(save.equip[slot], false)
		return
	heading.text = _gear_name(_inspected_piece)
	if _piece_index(_inspected_piece) < 0:
		info.text = "裝備位置已變動，請重新選擇。"
		return
	var slot: String = Sim.ITEMS[_inspected_piece.id].kind
	var worn: Dictionary = save.equip.get(slot, {})
	var compare := "目前未穿戴" if worn.is_empty() else "身上 %s・%s" % [_gear_name(worn), _roll_text(worn)]
	info.text = "%s・剩 %d 次強化" % [_roll_text(_inspected_piece), _inspected_piece.slots]
	var req: int = Sim.ITEMS[_inspected_piece.id].req
	var row := _row(_enhance_list, "裝備比較", compare, "穿戴" if save.lv >= req else "需要 Lv.%d" % req,
		save.lv >= req, _wear_inspected)
	var lock_button: Button = row.get_node("%Action2")
	lock_button.show()
	lock_button.text = "解除鎖定" if _inspected_piece.get("locked", false) else "鎖定防賣"
	lock_button.pressed.connect(_lock_inspected)
	_scroll_rows(_inspected_piece, true)


func _piece_index(piece: Dictionary) -> int:
	for i in save.gear.size():
		if is_same(save.gear[i], piece):
			return i
	return -1


func _lock_inspected() -> void:
	if _piece_index(_inspected_piece) >= 0:
		_inspected_piece.locked = not _inspected_piece.get("locked", false)
		write_save()
	_fill_enhance()
	_fill_bag()


func _wear_inspected() -> void:
	var why := Sim.equip_from_bag(save, _piece_index(_inspected_piece))
	if why != "":
		_show_toast(why)
		_fill_enhance()
		return
	_sfx.play(&"buff")
	_show_toast("穿上 %s（%s）" % [_gear_name(_inspected_piece), _roll_text(_inspected_piece)])
	UiAnim.burst(_worn_slot(Sim.ITEMS[_inspected_piece.id].kind))
	_close(_enhance_overlay)
	_fill_bag()
	_refresh_hud()
	write_save()


func _scroll_rows(g: Dictionary, spare: bool) -> void:
	var slot: String = Sim.ITEMS[g.id].kind
	var fits := "weapon" if slot == "weapon" else "armor"
	var head := "%s　%s %d・剩 %d 次" % [_gear_name(g), "攻擊" if slot == "weapon" else "防禦", Sim.gear_power(g), g.slots]
	var any := false
	for key in save.bag:
		var item: Dictionary = Sim.ITEMS[key]
		if item.kind == "scroll" and item.fits == fits and save.bag[key] > 0:
			any = true
			_row(_enhance_list, head, "%s ×%d：%s" % [item.name, save.bag[key], _item_text(key)], "使用",
				g.slots > 0, _use_scroll.bind(g, key, spare))
	if not any:
		_row(_enhance_list, head, "沒有適用的卷軸（營地道具商有賣，怪物偶爾會掉）", "", false, func(): pass)


func _use_scroll(g: Dictionary, key: String, spare: bool) -> void:
	var slot: String = Sim.ITEMS[g.id].kind
	var index := _piece_index(g) if spare else -1
	if (spare and index < 0) or (not spare and not is_same(g, save.equip.get(slot))):
		_fill_enhance()
		return
	var result := Sim.scroll(save, slot, key, _rng, index)
	if result == "success":
		_sfx.play(&"levelup")
		_show_toast("強化成功！%s" % _gear_name(g))
		UiAnim.burst(_toast)
		_flash_player(Color(1.4, 1.3, 0.8))
	elif result == "fail":
		_sfx.play(&"hurt")
		_show_toast("強化失敗（剩 %d 次）" % g.slots)
	else:
		_show_toast(result)
		return
	_fill_enhance()
	_enhance_list.play()
	_fill_bag()  # the bag shows the worn gear behind this overlay
	_refresh_hud()
	write_save()


func _open_job() -> void:
	_fill_job()
	_open(_job_overlay, modal_dim)


func _fill_job() -> void:
	var opts := Sim.job_options(save)
	var lines := ["目前職業：%s（Lv.%d　力量 %d）" % [Sim.JOBS[save.job].name, save.lv, save.str]]
	if opts.is_empty():
		lines.append("已經是最高的職業了。")
	for o in opts:
		lines.append("%s：%s" % [Sim.JOBS[o.job].name, "可以轉職" if o.ok else o.why])
	_job_text.text = "\n".join(lines)
	for i in 3:
		var button: Button = [_job_a, _job_b, %JobC][i]
		button.visible = i < opts.size()
		if i < opts.size():
			button.text = "成為%s" % Sim.JOBS[opts[i].job].name
			button.disabled = not opts[i].ok


func _take_job(index: int) -> void:
	var opts := Sim.job_options(save)
	if index >= opts.size() or not Sim.advance(save, opts[index].job):
		return
	_sfx.play(&"job")
	UiAnim.burst([_job_a, _job_b, %JobC][index])
	_show_toast("轉職成為%s！" % Sim.JOBS[save.job].name)
	_flash_player(Color(1.4, 1.3, 0.8))
	_fill_job()
	_refresh_hud()
	write_save()


# --- other UI ------------------------------------------------------------------------------------------------

func _on_auto_toggled(on: bool) -> void:
	auto = on
	_auto_button.text = "自動中" if on else "手動"
	_manual.visible = not on
	_player.drive = 0.0
	_engaged = null


func _open_bag() -> void:
	_fill_bag()
	_open(_bag_overlay, bag_dim)


func _fill_bag() -> void:
	var r := Sim.damage_range(save)
	_bag_stats.text = "力量 %d　敏捷 %d　傷害 %d～%d　防禦 %d（每次受擊 -%.1f）　擊殺 %d" % [
		save.str, save.dex, r.x, r.y, Sim.armor(save), Sim.ARMOR_FACTOR * Sim.armor(save), save.kills]
	for slot in Sim.EQUIP_SLOTS:
		var button := _worn_slot(slot)
		var text: Label = get_node("%%Worn%sText" % slot.capitalize())
		if save.equip.has(slot):
			var g: Dictionary = save.equip[slot]
			button.icon = _icon(g.id)
			button.modulate = Color(Sim.ITEMS[g.id].tint)
			text.text = "%s\n%s" % [_gear_name(g), _roll_text(g)]
		else:
			button.icon = null
			button.modulate = Color.WHITE
			text.text = "%s：無" % SLOT_NAMES[slot]
		button.get_node("%Count").hide()
	_bag_cap.text = "背包 %d / %d 格（每格最多 %d 個；點裝備比較）" % [Sim.slots_used(save), save.bag_slots, Sim.STACK]
	# One cell per stack (STACK each), then one per gear piece; cells past the bag's size show locked.
	_bag_cells.clear()
	var counts := []
	for key in save.bag:
		var left: int = save.bag[key]
		while left > 0:
			_bag_cells.append(["stack", key])
			counts.append(mini(left, Sim.STACK))
			left -= Sim.STACK
	for i in save.gear.size():
		_bag_cells.append(["gear", save.gear[i]])
		counts.append(1)
	var slots := _bag_grid.get_children()
	for i in slots.size():
		var slot: Button = slots[i]
		var count: Label = slot.get_node("%Count")
		if i < _bag_cells.size():
			var key := _cell_key(i)
			slot.icon = _icon(key)
			slot.modulate = Color(Sim.ITEMS[key].tint)
			slot.tooltip_text = Sim.ITEMS[key].name
			count.text = str(counts[i])
			count.visible = not Sim.is_gear(key)
			if Sim.is_gear(key) and _bag_cells[i][1].get("locked", false):
				count.text = "鎖"
				count.show()
		else:
			slot.icon = null
			slot.modulate = Color.WHITE if i < save.bag_slots else Color(0.35, 0.35, 0.4, 0.6)
			slot.tooltip_text = "" if i < save.bag_slots else "未開放（營地道具商可擴充）"
			count.hide()
	_buy_button.text = "買 10 瓶紅藥水（%d 楓幣）" % (10 * Sim.POTION_PRICE)
	_potion_threshold.text = "紅水門檻 %d%%" % save.potion_pct
	_overflow.text = "滿格半價賣素材：%s" % ("開" if save.sell_overflow else "關")
	_auto_blue.set_pressed_no_signal(save.auto_blue)
	_auto_blue.text = "自動藍水：%s" % ("開" if save.auto_blue else "關")


func _worn_slot(slot: String) -> Button:
	return get_node("%%Worn%s" % slot.capitalize())


func _cell_key(i: int) -> String:
	var cell: Array = _bag_cells[i]
	return cell[1] if cell[0] == "stack" else cell[1].id


## Tap a bag cell: gear is worn (the worn piece comes back to the bag); anything else shows what it is.
func _on_bag_cell(i: int) -> void:
	if i >= _bag_cells.size():
		if i >= save.bag_slots:
			_show_toast("未開放的格子：到營地道具商擴充背包")
		return
	var cell: Array = _bag_cells[i]
	if cell[0] == "stack":
		_show_toast("%s ×%d：%s" % [Sim.ITEMS[cell[1]].name, save.bag[cell[1]], _item_text(cell[1])])
		return
	_open_enhance(cell[1])


func _on_worn(slot: String) -> void:
	if not save.equip.has(slot):
		_show_toast("%s：沒有裝備" % SLOT_NAMES[slot])
		return
	var g: Dictionary = save.equip[slot]
	_show_toast("%s：%s・剩 %d 次強化" % [_gear_name(g), _roll_text(g), g.slots])


## "攻擊 26（商店 24，+2）": the piece's value against the shop's; drops roll around it.
func _roll_text(g: Dictionary) -> String:
	var stat := "攻擊" if Sim.ITEMS[g.id].kind == "weapon" else "防禦"
	var base := Sim.gear_base(g.id)
	var diff: int = g.stat - base
	var roll := "" if diff == 0 else "，%s%d" % ["+" if diff > 0 else "", diff]
	var spread := maxi(1, roundi(base * Sim.DROP_SPREAD))
	if diff == spread:
		roll += " 頂標"
	elif g.stat == maxi(1, base - spread):
		roll += " 底標"
	var scrolled := "" if g.plus == 0 else "＋強化 %d" % g.plus
	return "%s %d%s（商店 %d%s）" % [stat, Sim.gear_power(g), scrolled, base, roll]


func _cycle_potion_threshold() -> void:
	var i := Sim.POTION_STEPS.find(save.potion_pct)
	save.potion_pct = Sim.POTION_STEPS[(i + 1) % Sim.POTION_STEPS.size()]
	_fill_bag()
	_refresh_hud()
	write_save()


func _toggle_overflow() -> void:
	save.sell_overflow = not save.sell_overflow
	_fill_bag()
	write_save()


func _on_auto_blue(on: bool) -> void:
	save.auto_blue = on
	_fill_bag()
	_refresh_hud()


func _show_report(r: Dictionary) -> void:
	var secs := int(r.seconds)
	var lines := ["離開了 %d 小時 %d 分" % [secs / 3600, secs / 60 % 60]]
	if in_town():
		lines.append("在營地休息，HP、MP 已回滿")
	else:
		lines.append("擊敗 %d 隻　經驗 +%d　楓幣 +%d" % [r.kills, r.xp, r.meso])
	if r.levels > 0:
		lines.append("升了 %d 級 → Lv.%d" % [r.levels, save.lv])
		if save.ap > 0:
			lines.append("有 %d 點 AP 待分配（能力）" % save.ap)
	if r.potions > 0 or r.get("blues", 0) > 0:
		lines.append("喝了 %d 瓶紅藥水、%d 瓶藍藥水" % [r.potions, r.get("blues", 0)])
	if r.get("sale_meso", 0) > 0:
		lines.append("其中 %d 楓幣來自滿格素材折售" % r.sale_meso)
	var loot := []
	for key in r.items:
		if key not in ["potion", "blue_potion"] and r.items[key] > 0:
			loot.append("%s ×%d" % [Sim.ITEMS[key].name, r.items[key]])
	if loot:
		lines.append("、".join(loot))
	var lost := 0
	for key in r.get("lost", {}):
		lost += r.lost[key]
	if lost > 0:
		lines.append("背包滿了，%d 個戰利品沒撿到（營地可擴充背包）" % lost)
	if r.equipped:
		lines.append("換上了 %s" % Sim.ITEMS[r.equipped].name)
	if r.died:
		lines.append("藥水用完，%d 分鐘後倒下" % roundi(r.died_after / 60.0))
	_report_text.text = "\n".join(lines)
	_open(_report_overlay, modal_dim)


func _claim_report() -> void:
	UiAnim.burst(_report_claim)
	_sfx.play(&"coin")
	_close(_report_overlay)


## Opens an overlay: dim fades in, the panel grows from its center (TRANS_BACK), children follow in order
## (ContainerTween on the panel's rows), with a lower-pitched open sound. UI standard §6.
func _open(overlay: Control, dim_alpha: float) -> void:
	var dim: ColorRect = overlay.get_node("Dim")
	var panel: Control = overlay.get_node("Panel")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.show()
	UiAnim.enable(panel)
	panel.modulate.a = 1.0
	var t := _overlay_transition(overlay)
	t.tween_property(dim, "color:a", dim_alpha, open_time).from(0.0)
	t.tween_property(panel, "offset_transform_scale", Vector2.ONE, open_time).from(Vector2.ZERO) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UiAnim.play_sfx(self, OPEN_SFX, 0.9)


## Closes an overlay: shrinks to the center and fades; clicks pass through while it animates.
func _close(overlay: Control) -> void:
	var dim: ColorRect = overlay.get_node("Dim")
	var panel: Control = overlay.get_node("Panel")
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := _overlay_transition(overlay)
	UiAnim.disappear(t, panel, close_time)
	t.tween_property(dim, "color:a", 0.0, close_time)
	t.chain().tween_callback(overlay.hide)
	UiAnim.play_sfx(self, CLOSE_SFX, 1.15)


func _overlay_transition(overlay: Control) -> Tween:
	var previous: Tween = _overlay_tweens.get(overlay)
	if previous:
		previous.kill()
	var tween := create_tween().set_parallel()
	_overlay_tweens[overlay] = tween
	return tween


func _refresh_hud(snap := false) -> void:
	var need := Sim.xp_to_next(save.lv)
	var top := Sim.max_hp(save)
	%JobXpBar.max_value = Sim.job_xp_to_next(save.job_lv)
	%JobXpBar.value = save.job_xp
	%JobXpText.text = "Job %d · %d%%" % [save.job_lv, floori(%JobXpBar.ratio * 100)]
	_level.text = "Lv.%d %s" % [save.lv, Sim.JOBS[save.job].name]
	_hp_bar.max_value = top
	_hp_text.text = "HP %d / %d" % [floori(save.hp), top]
	_mp_bar.max_value = Sim.max_mp(save)
	_mp_text.text = "MP %d / %d" % [floori(save.mp), Sim.max_mp(save)]
	_xp_bar.max_value = need
	_xp_text.text = "EXP %d%%" % floori(100.0 * save.xp / need)
	if snap:
		_hp_bar.value = save.hp
		_mp_bar.value = save.mp
		_xp_bar.value = save.xp
	_meso.text = "楓幣 %d" % save.meso
	_stats_button.text = "能力" + (" +%d" % save.ap if save.ap > 0 else "")
	_skill_button.text = "技能" + (" +%d" % save.sp if save.sp > 0 else "")
	var can_advance := Sim.job_options(save).any(func(o): return o.ok)
	_job_button.text = "轉職！" if can_advance else "轉職"
	_potion_slot.get_node("%Count").text = str(save.bag.get("potion", 0))
	_blue_slot.get_node("%Count").text = str(save.bag.get("blue_potion", 0))
	_map_name.text = Sim.MAPS[save.map].name
	if in_town():
		_rate.text = "城鎮：商店・轉職" + ("（可以轉職了）" if can_advance else "")
		return
	_rate.text = "約 %d 經驗／時・%s" % [roundi(Sim.xp_rate(save, save.map)), _potion_rate(Sim.kill_rate(save, save.map))]


## "紅水 N／時" plus blue potions when skills burn them.
func _potion_rate(k: Dictionary) -> String:
	var text := "紅水 %d／時" % roundi(k.rate * k.hp_per_kill * 3600.0 / Sim.POTION_HEAL)
	if k.blue_per_kill > 0.0:
		text += "・藍水 %d／時" % roundi(k.rate * k.blue_per_kill * 3600.0)
	return text


func _icon(key: String) -> Texture2D:
	if key == "wood_sword":
		return preload("res://art/hd/wood_sword.png")
	return load("res://assets/items/%s.png" % Sim.ITEMS[key].icon)


## Damage number stacked above the same monster for STACK_SECONDS, with a little sideways jitter (spec §8).
func _pop_stacked(mob: Node2D, value: String, style: String) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var s: Array = _stacks.get(mob, [-INF, -1])
	var layer: int = s[1] + 1 if t - s[0] < STACK_SECONDS else 0
	_stacks[mob] = [t, layer]
	_pop(value, mob.position + Vector2(randf_range(-4.0, 4.0), -38.0 - layer * STACK_STEP), style)


func _pop(value: String, at: Vector2, style := "dmg", delay := 0.0) -> void:
	var n := NUMBER_SCENE.instantiate()
	_numbers.add_child(n)
	n.pop(value, at, style, delay, to_ui)


## World position (inside %World) -> UI canvas position.
func to_ui(world: Vector2) -> Vector2:
	return _view.position + (_world.get_canvas_transform() * world) * _view.stretch_shrink


func _flash_player(color: Color) -> void:
	if _player.downed:
		return
	var t := create_tween()
	t.tween_property(_player_art, "modulate", color, 0.05)
	t.tween_property(_player_art, "modulate", Color.WHITE, 0.18)


## The slash arc: wider and warmer for a skill hit.
func _swing(left: bool, skill: bool) -> void:
	_slash.global_position = _player.global_position + Vector2(-14 if left else 14, -20)
	var size := 1.5 if skill else 1.0
	_slash.scale = Vector2((-1 if left else 1) * size, size)
	_slash.color = Color(1, 0.7, 0.45, 0.95) if skill else Color(1, 0.97, 0.82, 0.95)
	_slash.modulate.a = 1.0
	_slash.rotation = -0.6 * signf(_slash.scale.x)
	var t := create_tween()
	t.tween_property(_slash, "rotation", 0.7 * signf(_slash.scale.x), 0.12)
	t.parallel().tween_property(_slash, "modulate:a", 0.0, 0.18)


## Toast grows from its center, holds, fades (UI standard §1, §5, §7).
func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	UiAnim.enable(_toast)
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "offset_transform_scale", Vector2.ONE, 0.18).from(Vector2.ZERO) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.2)
	UiAnim.play_sfx(self, APPEAR_SFX, 1.0)


## JSON turns every number into a float; the rules compare and index with ints. HP, MP, timestamps and buff
## timers stay floats. Gear lists hold dictionaries too.
static func _ints(d: Dictionary) -> Dictionary:
	for key in d:
		if key in ["saved_at", "hp", "mp", "buffs", "poison"]:
			continue
		if d[key] is float:
			d[key] = int(d[key])
		elif d[key] is Dictionary:
			d[key] = _ints(d[key])
		elif d[key] is Array:
			for item in d[key]:
				if item is Dictionary:
					_ints(item)
	return d
