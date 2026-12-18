extends Node2D
## RunDirector (spec §4.2): the only authority for run transitions. One run = one chapter of small stages ending in a
## boss (docs/chapter-flow.md, modelled on Archero's flow): clear a stage -> bank its EXP (level-ups offer three run
## skills; stages 2 and 7 add the angel) -> advance automatically after the last choice. Death offers
## one free revive. The results screen returns to the hub (scenes/hub.tscn), which owns stamina, talents and gear.
## Tick order: clock -> bumpers -> titans -> boss -> Levi -> pickups -> end-of-tick evaluation.

const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const Talents = preload("res://scripts/talents.gd")
const Armory = preload("res://scripts/armory.gd")
const BuildStats = preload("res://scripts/build_stats.gd")
const RunSkills = preload("res://scripts/run_skills.gd")
const Chapters = preload("res://scripts/chapters.gd")
const Profile = preload("res://scripts/profile.gd")
const PickupScene = preload("res://scenes/pickup.tscn")
const BossScene = preload("res://scenes/boss.tscn")
const BumperScene = preload("res://scenes/bumper.tscn")
const HUB := "res://scenes/hub.tscn"
const Look = preload("res://scripts/look.gd")
const Icons = preload("res://scripts/icons.gd")
const LootBag = preload("res://scripts/loot_bag.gd")
## Chance that a kill drops a gear crate, by titan kind.
const GEAR_DROP_CHANCE := {&"normal": 0.04, &"abnormal": 0.12, &"armored": 0.3}
## Run EXP per kill, banked when the stage is cleared.
const KILL_EXP := {&"normal": 1, &"abnormal": 2, &"armored": 3}
const RESULTS_DELAY := 1.4  # real seconds of "討伐！" / "陣亡" before the results

enum Run { READY, STAGE_ACTIVE, STAGE_CLEAR, SKILL_CHOICE, REVIVE, PAUSED, VICTORY, DEFEAT, COLLECTING }

## Set by the hub before changing scene.
static var chapter := 0
## Tests turn this off to drive begin_run() themselves.
static var autostart := true
## The 2.5D camera view (scenes/view3d.tscn), the default (user choice 2026-12-09). Off: the battle is 2D with
## Isometric Miniature sprites (scenes/iso_view.tscn), screen = world; tests run that way.
static var view_3d := true

@export var config: CombatConfig = preload("res://data/combat_config.tres")
@export var playfield := Rect2(0, 0, 540, 960)
@export var run_seed := 0  ## 0 = random per run

@export_range(0.1, 1.5, 0.05) var stage_transition_seconds := 0.45
var _sweep_time := 0.0
var _chime_left := 0.0
var _transition_left := 0.0
var state := Run.READY
var stage := 0
var hp := 5
var invulnerable_left := 0.0
var talents: RefCounted = Talents.new()
var armory: RefCounted = Armory.new()
var profile: RefCounted = Profile.new()
var build: RefCounted = BuildStats.new(talents, armory)
var boss: Node2D
var revived := false
var stage_exp := 0
var gear_found := 0
var run_time := 0.0
var rng := RandomNumberGenerator.new()
var _bags := {}  # "drop:titan kind" -> LootBag, rebuilt when its chance changes

var _paused_from := Run.STAGE_ACTIVE
var _choices_left := 0
var _angel := false
var _results_left := 0.0
var _results_text := ["", ""]
var _spawn_point := Vector2.ZERO

@onready var clock: Node = %Clock
@onready var player: CharacterBody2D = %Levi
@onready var hud: CanvasLayer = %Hud
@onready var wave: Node = %WaveDirector
@onready var feedback: Node = %Feedback
@onready var bumpers: Node2D = %Bumpers
@onready var pickups: Node2D = %Pickups
@onready var gate: Node2D = %Gate


func _ready() -> void:
	clock.cfg = config
	talents.load_save()
	armory.load_save()
	profile.load_save(int(Time.get_unix_time_from_system()))
	rng.seed = run_seed if run_seed != 0 else randi()
	var chapter_data: Dictionary = Chapters.CHAPTERS[chapter]
	var field_scale := float(chapter_data.get("field_scale", 1.0))
	if field_scale != 1.0:
		_resize_field(field_scale)
	var layout: PackedScene = chapter_data.get("arena")
	if layout:
		var arena := layout.instantiate() as Node3D
		%View3D.add_child(arena)
		$Walls.set_meta(&"boundary_only", arena.name == &"GiantForest")
		var bumper_count := arena.get_children().filter(func(n: Node) -> bool: return n is Marker3D and n.name.begins_with("Anchor")).size()
		while bumpers.get_child_count() < bumper_count:
			bumpers.add_child(BumperScene.instantiate())
		for i: int in bumpers.get_child_count():
			var anchor: Marker3D = arena.get_node_or_null("Anchor%d" % (i + 1)) as Marker3D
			if anchor:
				var anchor_position: Vector3 = arena.to_global(anchor.position)
				var bumper := bumpers.get_child(i) as StaticBody2D
				bumper.position = playfield.get_center() + Vector2(anchor_position.x, anchor_position.z) * Look.PX_PER_M
				var bumper_shape := bumper.get_node("Shape") as CollisionShape2D
				if anchor.has_meta(&"size_px"):  # building: a rectangle over the whole footprint, hollow ground floor or not
					var box := RectangleShape2D.new()
					box.size = anchor.get_meta(&"size_px")
					bumper_shape.shape = box
					bumper.rotation = -anchor.global_rotation.y
				else:
					bumper_shape.shape = bumper_shape.shape.duplicate()
					(bumper_shape.shape as CircleShape2D).radius = float(anchor.get_meta(&"radius_px", 22.0))
				bumper.set_meta(&"building_obstacle", bool(anchor.get_meta(&"building_obstacle", false)))
	_spawn_point = player.global_position
	wave.cfg = config
	wave.field = playfield
	wave.container = %Titans
	wave.bumpers = bumpers.get_children()
	for slot: Variant in %SpawnSlots.get_children():
		wave.slots.append(slot.global_position)
	wave.spawned.connect(func(t: Node2D) -> void: t.attack_struck.connect(_on_titan_attack))
	player.setup(config, clock, wave.titans, playfield, build)
	player.set_enabled(false)
	player.enemy_killed.connect(_on_enemy_killed)
	feedback.setup(config, clock, player, wave, %Fx, %HitFx, %Sfx, %Camera)
	player.relay.window_changed.connect(_on_relay_window)
	player.relay.extended.connect(feedback.relay_extended)
	_setup_view()
	hud.pause_pressed.connect(set_paused.bind(true))
	hud.resume_pressed.connect(set_paused.bind(false))
	hud.quit_pressed.connect(func() -> void:
		set_paused(false)
		_finish(Run.DEFEAT, "放棄"))
	hud.continue_pressed.connect(to_hub)
	hud.choice_picked.connect(_on_choice)
	hud.revive_pressed.connect(_revive)
	hud.give_up_pressed.connect(func() -> void:
		hud.hide_revive()
		_finish(Run.DEFEAT, "陣亡"))
	hud.skill_pressed.connect(func() -> void: player.activate_spin())
	player.spin_started.connect(hud.play_cut_in)
	gate.hide()
	_add_dev_panel()
	if autostart:
		begin_run()


## Chapters 2–3 use a larger world while keeping the same authored 540×960 layout proportions.
## Rebase scene-authored positions around the new centre, then rebuild the 2D boundary and its fallback camera.
func _resize_field(scale_factor: float) -> void:
	var old_center := playfield.get_center()
	var new_size := playfield.size * scale_factor
	playfield = Rect2(Vector2.ZERO, new_size)
	var new_center := playfield.get_center()
	for node: Node2D in [player, %BossSpot, gate]:
		node.position = new_center + (node.position - old_center) * scale_factor
	for node: Node2D in %SpawnSlots.get_children():
		node.position = new_center + (node.position - old_center) * scale_factor
	$Ground.position = playfield.position
	$Ground.size = playfield.size
	%Camera.position = new_center
	%Camera.zoom = Vector2(540.0 / new_size.x, 960.0 / new_size.y)
	_configure_boundaries()


func _configure_boundaries() -> void:
	var center := playfield.get_center()
	var top := $Walls/Top as CollisionShape2D
	var bottom := $Walls/Bottom as CollisionShape2D
	var left := $Walls/Left as CollisionShape2D
	var right := $Walls/Right as CollisionShape2D
	top.shape = top.shape.duplicate()
	bottom.shape = bottom.shape.duplicate()
	left.shape = left.shape.duplicate()
	right.shape = right.shape.duplicate()
	(top.shape as RectangleShape2D).size = Vector2(playfield.size.x + 40.0, 40.0)
	(bottom.shape as RectangleShape2D).size = Vector2(playfield.size.x + 40.0, 40.0)
	(left.shape as RectangleShape2D).size = Vector2(40.0, playfield.size.y)
	(right.shape as RectangleShape2D).size = Vector2(40.0, playfield.size.y)
	top.position = Vector2(center.x, playfield.position.y - 20.0)
	bottom.position = Vector2(center.x, playfield.end.y + 20.0)
	left.position = Vector2(playfield.position.x - 20.0, center.y)
	right.position = Vector2(playfield.end.x + 20.0, center.y)


## The battle is drawn by %IsoView (2D sprites, the default) or %View3D (the 2.5D camera); the other is freed.
func _setup_view() -> void:
	var view: Node3D = %View3D
	var iso: Node2D = %IsoView
	$Ground.hide()
	if not view_3d:
		view.queue_free()
		iso.setup(self)
		player.press_hits = iso.press_hits
		hud.set_view_mode(false, false)
		return
	iso.queue_free()
	view.setup(self)
	view.set_top_down(profile.view == "top")
	hud.set_view_mode(view.top_down)
	hud.view_pressed.connect(_toggle_view)
	player.screen_to_world = view.drag_to_world
	player.press_hits = view.press_hits
	feedback.socket_screen = view.socket_screen
	feedback.project = view.world_to_screen
	feedback.screen_layer = view.screen_fx


## HUD camera button (3D view): over the shoulder <-> straight down. The player's choice stays in the profile.
func _toggle_view() -> void:
	player.cancel_aim()
	profile.view = "third" if profile.view == "top" else "top"
	profile.save()
	%View3D.set_top_down(profile.view == "top")
	hud.set_view_mode(profile.view == "top")


func _physics_process(delta: float) -> void:
	if state == Run.COLLECTING:
		_tick_sweep(delta)
		return
	if state == Run.STAGE_CLEAR:
		_transition_left -= delta
		if _transition_left <= 0.0:
			feedback.sfx.play(&"transition")
			_start_stage(stage + 1)
		return
	if state != Run.STAGE_ACTIVE:
		return
	var dt: float = clock.tick(delta)
	run_time += dt
	invulnerable_left = maxf(invulnerable_left - dt, 0.0)
	for bumper: Variant in bumpers.get_children():
		bumper.tick(dt)
	wave.tick(dt, player.global_position)
	if boss:
		boss.tick(dt, player.global_position)
	player.step(dt)
	_evaluate()
	if state == Run.STAGE_ACTIVE:
		var reach := config.pickup_radius + config.body_radius
		for p: Variant in pickups.get_children():
			if p.kind == &"gear" or p.is_queued_for_deletion() or p._t < p.grace:
				continue
			if p.position.distance_to(player.global_position) <= reach:
				_take(p)


func _process(delta: float) -> void:
	hud.show_gear(player.gas / player.gas_capacity(), player.sharpness, player.spare_blades,
		player.energy / config.energy_max, player.spin_ready(), player.spin_left / (config.spin_duration + build.spin_duration_bonus()))
	hud.show_run_exp(build.run.level, build.run.exp, build.run.exp_to_next())
	# Blink while invulnerable (presentation, real time).
	player.modulate.a = 0.35 if invulnerable_left > 0.0 and fmod(Time.get_ticks_msec() / 90.0, 2.0) < 1.0 else 1.0
	if _results_left > 0.0:
		_results_left -= delta
		if _results_left <= 0.0:
			hud.show_results(_results_text[0], _results_text[1])


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed) or (key and key.pressed and not key.echo and key.physical_keycode == KEY_P):
		set_paused(state != Run.PAUSED)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		set_paused(true)


# --- Run flow ------------------------------------------------------------------

func max_hp() -> int:
	return config.player_max_hp + build.max_hp_bonus()


func stage_total() -> int:
	return Chapters.stage_count(chapter)


func begin_run() -> void:
	build.run = RunSkills.new(rng, talents.has(&"chain_pursuit"))
	hp = max_hp()
	revived = false
	stage_exp = 0
	gear_found = 0
	run_time = 0.0
	player.refill()
	hud.set_hp(hp, max_hp())
	hud.hide_overlays()
	_start_stage(1)


func _start_stage(number: int) -> void:
	stage = number
	gate.hide()
	for p: Variant in pickups.get_children():
		p.queue_free()
	if boss:
		boss.queue_free()
		boss = null
	player.reset_to(_spawn_point)
	feedback.clear_cables()
	var encounter := Chapters.stage(chapter, number)
	wave.start(encounter, rng.randi(), _spawn_point)
	var is_boss := Chapters.is_boss(chapter, number)
	if is_boss:
		boss = BossScene.instantiate()
		boss.position = %BossSpot.position
		%Titans.add_sibling(boss)
		%Titans.get_parent().move_child(boss, %Titans.get_index())  # drawn under its weak points
		boss.setup(config, wave)
		boss.attack_struck.connect(_on_boss_attack)
		boss.windup.connect(func() -> void: feedback.sfx.play(&"boss_warn"))
		boss.phase_changed.connect(func(_phase: int) -> void:
			feedback.sfx.play(&"boss_phase")
			feedback.big_moment(boss.global_position)
			hud.show_banner("弱點全破！斬後頸！", 1.6))
	state = Run.STAGE_ACTIVE
	player.set_enabled(true)
	hud.show_stage("%s　%d／%d" % [Chapters.chapter_name(chapter), number, stage_total()])
	if encounter.relay_trial:
		hud.show_banner("直飛穿兩隻，再改線", 2.4)
	else:
		hud.show_banner("BOSS" if is_boss else ("精英關" if number == Chapters.ELITE_STAGE else "第 %d 關" % number), 1.2)


func _on_relay_window(open: bool) -> void:
	feedback.relay_active = open
	# The forest drill introduces the offset target after the straight pair.
	var first_pass: bool = wave.relay_target_id >= 0 and player.shot_kills == 1
	hud.show_relay_hint(open, first_pass)
	clock.focus_left = clock.focus_seconds if open else 0.0


## End of tick: zero HP wins over a clear decided in the same tick (spec §4.2).
func _evaluate() -> void:
	if state != Run.STAGE_ACTIVE:
		return
	if hp <= 0:
		if revived:
			_finish(Run.DEFEAT, "陣亡")
		else:
			_offer_revive()
	elif boss and boss.is_defeated:
		_drop(&"gear", boss.global_position, _roll_gear())
		_begin_sweep()
	elif boss == null and wave.cleared():
		_begin_sweep()


func _begin_sweep() -> void:
	_sweep_time = 0.0
	_chime_left = 0.0
	var count := 0
	for p: Variant in pickups.get_children():
		if p.is_queued_for_deletion():
			continue
		p.start = p.position
		p.delay = minf(0.58, 0.18 + count * 0.075)
		count += 1
	if count == 0:
		_stage_cleared()
		return
	state = Run.COLLECTING
	player.force_stop()
	player.set_enabled(false)
	feedback.clear_cables()
	feedback.sfx.play(&"magnet")


func _tick_sweep(delta: float) -> void:
	if _chime_left > 0.0:
		_chime_left -= delta
		if _chime_left <= 0.0:
			if boss:
				_finish(Run.VICTORY, "討伐！")
			else:
				_stage_cleared()
		return
	_sweep_time += delta
	var in_flight := false
	for p: Variant in pickups.get_children():
		if p.is_queued_for_deletion():
			continue
		if p.pull(_sweep_time, player.global_position):
			_take(p)
		else:
			in_flight = true
	if not in_flight:
		feedback.sfx.play(&"collected", 0.0)
		_chime_left = maxf(0.26, feedback.sfx.stream_for(&"collected").get_length())



func _stage_cleared() -> void:
	_choices_left = build.run.add_exp(stage_exp)
	stage_exp = 0
	_angel = stage in Chapters.ANGEL_STAGES
	hud.show_banner("第 %d 關 清除！" % stage, 1.2)
	feedback.sfx.play(&"clear")
	_next_prompt()


## After a clear: one three-choice per run level gained, then the angel, then automatic progression.
func _next_prompt() -> void:
	var cards: Array = []
	var header := ""
	if _choices_left > 0:
		_choices_left -= 1
		header = "升級！選一個技能"
		cards = _cards(build.run.offer(3))
	elif _angel:
		_angel = false
		header = "天使：選一個祝福"
		cards = [{"id": "angel_heal", "name": "治癒", "desc": "回 %d 顆心" % config.angel_heal, "icon": Icons.get_icon(Icons.RUN_SKILL["angel_heal"])}]
		cards.append_array(_cards(build.run.offer(1)))
	if cards.is_empty():
		state = Run.STAGE_CLEAR
		clock.paused = false
		player.force_stop()
		player.set_enabled(false)
		feedback.clear_cables()
		_transition_left = stage_transition_seconds
		hud.show_banner("第 %d 關完成" % stage, stage_transition_seconds)
		return
	state = Run.SKILL_CHOICE
	clock.paused = true
	player.force_stop()
	player.set_enabled(false)
	hud.show_choices(header, cards)


func _cards(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		out.append({"id": id, "name": RunSkills.DEFS[id].name, "desc": RunSkills.DEFS[id].desc, "icon": Icons.get_icon(Icons.RUN_SKILL[id])})
	return out


func _on_choice(id: String) -> void:
	if state != Run.SKILL_CHOICE:
		return
	feedback.sfx.play(&"unlock")
	if id == "angel_heal":
		hp = mini(hp + config.angel_heal, max_hp())
	elif build.run.pick(id):
		match id:
			"heal": hp = mini(hp + 2, max_hp())
			"heart": hp = mini(hp + 1, max_hp())
			"tank": player.gas = player.gas_capacity()
			"blades": player.spare_blades += 2
	hud.set_hp(hp, max_hp())
	_next_prompt()


func _offer_revive() -> void:
	state = Run.REVIVE
	player.force_stop()
	player.set_enabled(false)
	clock.paused = true
	hud.show_revive()


func _revive() -> void:
	if state != Run.REVIVE:
		return
	feedback.sfx.play(&"revive")
	revived = true
	hp = max_hp()
	invulnerable_left = 2.0
	hud.set_hp(hp, max_hp())
	hud.hide_revive()
	clock.paused = false
	state = Run.STAGE_ACTIVE
	player.set_enabled(true)


## Drops (user design 2026-12-08): gas and blades only come back from titan drops.
## Abnormal titans give gas directly on the kill instead of dropping. Boss parts drop nothing.
func _on_enemy_killed(target_id: int, _shot_id: int, at: Vector2) -> void:
	var titan: Node2D = wave.by_id(target_id)
	var kind: StringName = titan.kind if titan else &"normal"
	if boss and titan:
		boss.part_killed(titan)
	stage_exp += KILL_EXP.get(kind, 0)
	var luck: float = build.drop_multiplier()
	var gas_chance: float = {&"normal": config.normal_gas_drop_chance, &"armored": 0.5}.get(kind, 0.0) * luck
	var blade_chance: float = {&"normal": config.normal_blade_drop_chance, &"armored": config.armored_blade_drop_chance}.get(kind, 0.0) * luck
	if _bag_hit("gas:%s" % kind, gas_chance):
		_drop(&"gas", at + Vector2(-10, 0))
	if _bag_hit("blade:%s" % kind, blade_chance):
		_drop(&"blade", at + Vector2(10, 0))
	if _bag_hit("gear:%s" % kind, GEAR_DROP_CHANCE.get(kind, 0.0) * luck):
		_drop(&"gear", at + Vector2(0, -12), _roll_gear())


## One shuffle bag per drop and titan kind (no dice: a bag never pays more than its odds).
func _bag_hit(key: String, p: float) -> bool:
	if p <= 0.0:
		return false
	var bag: RefCounted = _bags.get(key)
	if bag == null or not is_equal_approx(bag.get_meta(&"p", -1.0), p):
		bag = LootBag.chance(p)
		bag.set_meta(&"p", p)
		_bags[key] = bag
	return bag.draw(rng)


func _roll_gear() -> Dictionary:
	if not _bags.has("gear_item"):
		_bags["gear_item"] = Armory.item_bag()
		_bags["gear_rarity"] = Armory.rarity_bag()
	return Armory.roll(rng, _bags["gear_item"], _bags["gear_rarity"])


func _drop(kind: StringName, at: Vector2, item := {}) -> void:
	var p := PickupScene.instantiate()
	p.kind = kind
	p.item = item
	p.position = at.clamp(playfield.position + Vector2(20, 20), playfield.end - Vector2(20, 20))
	p.grace = 0.24 if player.state == player.State.FLYING else 0.0
	pickups.add_child(p)
	feedback.sfx.play(&"gear_drop" if kind == &"gear" else &"drop", 0.08)


func _take(p: Node2D) -> void:
	match p.kind:
		&"gas":
			player.gas = minf(player.gas + config.gas_pickup_amount, player.gas_capacity())
			feedback.picked(p.kind, p.position)
		&"blade":
			player.spare_blades += 1
			feedback.picked(p.kind, p.position)
		&"gear":
			_gain_gear(p.item, p.position)
	p.queue_free()


func _gain_gear(item: Dictionary, at: Vector2) -> void:
	armory.add(item.id, item.rarity)
	armory.save()  # gear is permanent: keep it even if the run is abandoned
	gear_found += 1
	feedback.picked_gear(item, at)


## Ends the run once: records the best stage, pays account EXP (each level = 1 talent point), then shows the results.
func _finish(result: Run, headline: String) -> void:
	if state == Run.VICTORY or state == Run.DEFEAT:
		return
	state = result
	player.force_stop()
	player.set_enabled(false)
	wave.frozen = true
	clock.paused = false
	var won := result == Run.VICTORY
	if won and boss:
		feedback.big_moment(boss.global_position)
	feedback.sfx.play(&"clear" if won else &"defeat")
	hud.show_banner(headline, RESULTS_DELAY)
	var cleared := stage if won else stage - 1
	var gained_exp: int = player.run_kills + 5 * cleared + (30 if won else 0)
	var old_level: int = profile.level
	var levels: int = profile.add_exp(gained_exp)
	var new_best: bool = profile.record(chapter, stage, won)
	talents.points += levels
	talents.save()
	profile.save()
	var lines := PackedStringArray([
		Chapters.chapter_name(chapter),
		"到達 第 %d／%d 關%s" % [stage, stage_total(), "（新紀錄！）" if new_best else ""],
		"斬殺 %d　最高 %d 連斬" % [player.run_kills, player.best_combo],
		"時間 %d:%02d" % [int(run_time) / 60, int(run_time) % 60],
		"帳號經驗 +%d%s" % [gained_exp, "（Lv %d → %d，天賦點 +%d）" % [old_level, profile.level, levels] if levels > 0 else ""],
		"裝備 +%d" % gear_found,
	])
	if won and Chapters.count() > chapter + 1:
		lines.append("解鎖 %s" % Chapters.chapter_name(chapter + 1))
	_results_text = ["通關！" if won else headline, "\n".join(lines)]
	_results_left = RESULTS_DELAY


func to_hub() -> void:
	get_tree().change_scene_to_file(HUB)


func _on_titan_attack(titan: Node2D) -> void:
	if state != Run.STAGE_ACTIVE or titan.dead:
		return
	feedback.sfx.play({&"abnormal": &"rush_hit", &"armored": &"stomp"}.get(titan.kind, &"swipe"), 0.09)
	if not titan.attack_contains(player.global_position):
		return
	if player.is_vulnerable():
		var ray := PhysicsRayQueryParameters2D.create(titan.global_position, player.global_position, 1)
		if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			_hurt()


## Boss slam: also lands on a slow flight (spec §7.2), still never while aiming.
func _on_boss_attack(center: Vector2, radius: float) -> void:
	if state != Run.STAGE_ACTIVE:
		return
	feedback.sfx.play(&"boss_slam")
	if center.distance_to(player.global_position) > radius + config.body_radius:
		return
	var slow_flight: bool = player.state == player.State.FLYING and player.velocity.length() < config.boss_vulnerable_speed
	if player.is_vulnerable() or slow_flight:
		_hurt()


func _hurt() -> void:
	if invulnerable_left > 0.0:
		return
	hp -= 1
	invulnerable_left = config.invulnerable_time
	hud.set_hp(hp, max_hp())
	hud.flash_damage()
	feedback.player_hurt(player.global_position)


func set_paused(paused: bool) -> void:
	if paused and (state == Run.STAGE_ACTIVE or state == Run.STAGE_CLEAR or state == Run.COLLECTING):
		_paused_from = state
		state = Run.PAUSED
		clock.paused = true
		player.cancel_aim()
		hud.set_paused(true, player.best_combo, build.run.names())
	elif not paused and state == Run.PAUSED:
		state = _paused_from
		clock.paused = false
		hud.set_paused(false)


# --- Dev panel -------------------------------------------------------------------

func _add_dev_panel() -> void:
	if not DevPanel.available():
		return
	var panel := (load("res://addons/godot_dev_panel/dev_panel.tscn") as PackedScene).instantiate() as DevPanel
	add_child(panel)
	panel.bind_number("Hero", "瞄準時間倍率", config, &"aim_time_scale", 0.0, 1.0, 0.01)
	panel.bind_number("Hero", "最小發射速度", config, &"min_launch_speed", 100, 1400, 10)
	panel.bind_number("Hero", "最大發射速度", config, &"max_launch_speed", 100, 1400, 10)
	panel.bind_number("Hero", "減速係數", config, &"damping", 0.0, 2.0, 0.01)
	panel.bind_number("Hero", "瓦斯消耗/秒", config, &"gas_drain", 0.0, 1.0, 0.01)
	panel.bind_number("Hero", "牆反彈係數", config, &"wall_restitution", 0.5, 1.2, 0.01)
	panel.bind_number("Hero", "樹反彈係數", config, &"bumper_restitution", 0.5, 1.5, 0.01)
	panel.add_action("Hero", "補滿瓦斯與刀刃", player.refill)
	panel.add_action("Hero", "氣力全滿", func() -> void: player.energy = config.energy_max)
	panel.add_action("Hero", "本局開啟追擊", func() -> void: build.run.pick("pursuit"))
	panel.add_action("Hero", "補滿血", func() -> void:
		hp = max_hp()
		hud.set_hp(hp, max_hp()))
	panel.add_action("Hero", "局內經驗 +10（下次清關結算）", func() -> void: stage_exp += 10)
	panel.bind_number("Enemies", "基礎傷害", config, &"base_damage", 1, 100, 1)
	panel.bind_number("Enemies", "命中停頓秒", config, &"hit_stop_hit", 0.0, 0.2, 0.005)
	panel.bind_number("Enemies", "擊殺停頓秒", config, &"hit_stop_kill", 0.0, 0.2, 0.005)
	panel.bind_number("Enemies", "一般巨人移速", config, &"normal_speed", 0, 200, 1)
	panel.bind_number("Enemies", "Boss 弱點血量", config, &"boss_weak_hp", 1, 400, 1)
	panel.bind_toggle("Enemies", "巨人靜止", wave, &"frozen")
	panel.add_action("Enemies", "清掉這一關", func() -> void: wave.clear_all())
	panel.add_action("Enemies", "跳到 Boss 關", func() -> void:
		if state == Run.STAGE_ACTIVE or state == Run.STAGE_CLEAR:
			_start_stage(stage_total()))
	panel.add_readout("Debug View", "狀態", func() -> String: return "%s / %s" % [Run.keys()[state], player.State.keys()[player.state]])
	panel.add_readout("Debug View", "速度", func() -> int: return roundi(player.velocity.length()))
	panel.add_readout("Debug View", "飛行秒數", func() -> String: return "%.2f" % player.flight_time)
	panel.add_readout("Debug View", "剩餘／待生成", func() -> String: return "%d / %d" % [wave.alive(), wave.pending.size()])
