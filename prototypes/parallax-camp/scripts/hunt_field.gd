extends Node2D
## Idle hunting field (spec: docs/parallex/spec.md). Loads the current map scene (scenes/maps/<id>.tscn) into
## %MapSlot: hunting maps with monsters that belong to this player only (no kill stealing), or the town with its
## shop and job instructor. The traveler auto-hunts (or the player drives with the stick and attack button).
## Both input modes run the same three-slot cast timeline as offline settlement (spec §8.2).

const Sim = preload("res://scripts/idle_sim.gd")
const Rarity = preload("res://scripts/sim/gear_rarity.gd")
const Journal = preload("res://scripts/sim/field_journal.gd")
const PlatformGraphScript = preload("res://scripts/field/platform_graph.gd")
const LootSpawner = preload("res://scripts/field/loot_spawner.gd")
const Combo := preload("res://scripts/combat/combo_scheduler.gd")
const Move := preload("res://scripts/combat/skill_resource.gd")
const Style := preload("res://scripts/combat/weapon_style_resource.gd")
const CastEffect := preload("res://scripts/field/cast_effect.gd")
const AttackPath := preload("res://scripts/field/attack_path.gd")
const Mob := preload("res://scripts/mob.gd")
const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")
const Haptics = preload("res://addons/proto_kit/haptics.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const MOB_SCENE := preload("res://scenes/mob.tscn")
const NUMBER_SCENE := preload("res://scenes/damage_number.tscn")
const ROW_SCENE := preload("res://scenes/list_row.tscn")
const TAG_SCENE := preload("res://scenes/name_tag.tscn")
const SKILL_VFX_SCENE := preload("res://scenes/vfx/skill_vfx_player.tscn")
const VfxLib := preload("res://scripts/vfx/skill_vfx_library.gd")
const OPEN_SFX := preload("res://assets/sfx/open.ogg")
const CLOSE_SFX := preload("res://assets/sfx/close.ogg")
const APPEAR_SFX := preload("res://assets/sfx/appear.ogg")
const CJK_FONT := preload("res://assets/fonts/NotoSansTC.otf")

const Prefs := preload("res://scripts/prefs.gd")

const UI_SIZE := Vector2i(1440, 810)
## Phones lay the UI out on a smaller canvas, so every control is 1.25x bigger on screen (a 76 px slot is ~46 pt).
## 2:1 is the narrowest phone shape the open menu row still fits beside the status block.
const UI_SIZE_PHONE := Vector2i(1296, 648)
const PHONE_SHORT_SIDE := 600
const PANEL_MARGIN := 12.0
const LOW_HP := 0.4  # the HP bar turns red below this share of max HP
const NUMBERS_BEHIND_PANEL := 0.12  # damage numbers fade to this while a panel is open
const CONFIRM_SECONDS := 3.0  # a bulk sale or smelt must be tapped twice within this long
const HELP_LINES := [
	["自動與手動", "角色預設自動打怪。碰搖桿、攻擊、跳或技能格就切成手動，按右下的「自動」交還給角色。"],
	["守層者充能", "在野外擊殺怪物會累積這一層的充能，滿 100 後到手冊「區域首領」召喚守層者；打贏才會點亮下一層。"],
	["藥水", "紅水補 HP、藍水補 MP，點右下藥水格喝（鍵盤 Q／E，手把 X／Y）。HP 低於門檻會自動喝紅水，門檻在背包設定。"],
	["技能連段", "右下三格依序接成連段（鍵盤 1／2／3）。顯示「普攻」的格子點一下，會打開技能頁安排技能。"],
	["離線收益", "離開遊戲時角色仍在掛機，回來會看到離線報告；藥水用完就會倒下，出門前先到營地商店整備。"],
]
const EMPTY_TINT := Color(0.55, 0.55, 0.6, 0.92)  # empty potion / plain-attack slot
const EMPTY_COUNT := Color(1, 0.45, 0.4, 1)  # the count under an empty potion slot
const SAME_LEVEL := 14.0
const AUTOSAVE_SECONDS := 10.0
const MIN_AWAY_SECONDS := 30.0
const STACK_SECONDS := 0.5
const STACK_STEP := 14.0
const VISUAL_DMG_SCALE := 20  # M2 exaggerated Maple-style damage display magnitude (1x sim core -> 20x popups)
const LAYERS := ["Sky", "Far", "Mid", "Near", "Closest"]
const REST_NAMES := {"str": "力量", "dex": "敏捷", "keep": "保留（手動分配）"}
const WINDUP := 0.45  # seconds a heavy attack is telegraphed (spec §4.4)
const SHOT_SECONDS := 0.18
const SOLID_TERRAIN := 1
const AIM_HEIGHT := 21.0
## Shop rows before the goods: one-tap prep, sell materials, red / blue restock, bag expansion.
const SHOP_HEAD := 5
const SLOT_NAMES := {"weapon": "武器", "hat": "帽子", "top": "衣服", "shoes": "鞋子"}

const HITSTOP := {"hit": 3, "crit": 5, "kill": 7}
const COMBO_SECONDS := 1.8
# Lv.2 has 68 HP. A blue snail rolls 3–5, averaging about 13 / 15 per skill.
const BOSS_PATTERN_SCALE := {&"ground_wave": 3.25, &"impact_zone": 3.75}

@export var save_path := "user://hunt.json"
## Tests freeze the wall clock through this; 0 means use the system clock.
@export var fixed_now := 0.0
@export var bag_dim := 0.5
@export var modal_dim := 0.6
@export var open_time := 0.18
@export var close_time := 0.12

@onready var _player: CharacterBody2D = %Player
const DOLL := preload("res://scenes/field_doll.tscn")
@onready var _hero = %HeroDoll
@onready var _talk: Control = %Conversation
var _service: StringName

@onready var _player_art: AnimatedSprite2D = _player.get_node("%Art")
@onready var _rig: CameraRig = %CameraRig
@onready var _sfx = %Sfx
@onready var _mobs: Node2D = %Mobs
@onready var _boss_patterns: BossPatterns = %BossPatterns
@onready var _drops: Node2D = %Drops
@onready var _map_slot: Node2D = %MapSlot
@onready var _numbers: Control = %Numbers
@onready var _tags: Control = %Tags
@onready var _view: SubViewportContainer = %View
@onready var _world: SubViewport = %World
@onready var _cast_fx: CastEffect = %CastEffect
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
const BellCity := preload("res://scripts/field/bell_city.gd")
@onready var _city: BellCity = %BellCity
@onready var _rate: Label = %Rate
@onready var _toast: Label = %Toast
@onready var _potion_slot: Button = %PotionSlot
@onready var _blue_slot: Button = %BlueSlot
@onready var _auto_button: Button = %AutoButton
@onready var _map_button: Button = %MapButton
@onready var _guide_button: Button = %GuideButton
@onready var _skill_button: Button = %SkillButton
@onready var _bag_button: Button = %BagButton
@onready var _stats_button: Button = %StatsButton
@onready var _manual: Control = %ManualControls
@onready var _menu_items: Control = %MenuItems
@onready var _stick_hint: Control = %StickHint
@onready var _skill_slots: Array[Button] = [%Skill1, %Skill2, %Skill3]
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
@onready var _smelt_button: Button = %SmeltButton
@onready var _auto_smelt_button: Button = %BagSupplies.get_node("AutoSmelt")
var _inspected_piece: Dictionary = {}
var _cast_slot := 0
var _skill_vfx: Node2D
var _vfx_showcase_tween: Tween

@onready var _auto_blue: Button = %BagSupplies.get_node("AutoBlue")
@onready var _enhance_overlay: Control = %EnhanceOverlay
@onready var _enhance_list: VBoxContainer = %EnhanceList
@onready var _map_overlay: Control = %MapOverlay
@onready var _map_list: VBoxContainer = %MapList
@onready var _skill_overlay: Control = %SkillOverlay
@onready var _skill_list: VBoxContainer = %SkillList
@onready var _sp_label: Label = %SpLabel
@onready var _skill_auto: Button = %SkillAuto
@onready var _combo_slots: Control = %ComboSlots
@onready var _combo_count: Label = %ComboCount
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
@onready var _guide_overlay: Control = %FieldGuide
@onready var _dev_panel = %DevPanel

var save := {}
var auto := true
var last_report := {}
var _rng := RandomNumberGenerator.new()
var _haptics := Haptics.new()
var _map: Node2D
var _start := Vector2.ZERO
var _target: Node2D
var _engaged: Node2D
var _mob_cooldown := 0.0
var _shot_tween: Tween
var _autosave := AUTOSAVE_SECONDS
var _overlay_tweens := {}
var _toast_tween: Tween
var _low_hp := false
var _armed := ""  # the bulk action waiting for its second tap (CONFIRM_SECONDS)
var _stacks := {}  # mob -> [last pop time, layer]
var _num_pool: Array[Control] = []
var _plat_rects: Array[Rect2] = []
var _platform_graph = null
var _focus_layers: Array[Control] = []
var _previous_focus: Dictionary = {}
var _npc_tags := []  # [Label, npc Node2D]
var _combo := Combo.new()
var _requested_slot := -1  # HUD skill slot waiting for its turn in the chain
var _atk_left := false
var _cast_style: Style
var _cast_level := 0
var _cast_skill := ""
var _cast_serial := 0
var _flight_from := Vector2.ZERO
var _flight_tip := Vector2.ZERO
var _flight_heading := Vector2.RIGHT
var _flight_active := false
var _flight_hits: Array[Mob] = []
var _spell_landed := false
var _spell_center := Vector2.ZERO
var _combo_hits := 0
var _combo_left := 0.0
var _hitstop := 0
var _next_heavy := false
var _winding := false
var _poison_shown := 0.0
var _poison_clock := 0.0
var _bag_cells := []  # per bag grid cell: ["stack", key] or ["gear", index into save.gear]
var _guide_tab := "boss"
var _boss_mob: Node2D
var _boss_control_active := false
var _boss_restore_auto := true
var _boss_skill_hits := {}


## Nodes outside the fantasy theme (the kit OrientationGuard) would use Godot's default font, which has no CJK
## glyphs on the web (no system fonts there): blank boxes. Set before the children are ready.
func _enter_tree() -> void:
	ThemeDB.fallback_font = CJK_FONT


func _ready() -> void:
	# The HD UI and world use the same resolution. The world keeps a 608×342 logical coordinate system.
	# Wider phones (19.5:9) see more field instead of black bars. Only here: camp and Ridge Run keep 480×270.
	var win := get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Prefs.path = "user://prefs.cfg" if save_path == "user://hunt.json" else save_path.get_basename() + "_prefs.cfg"
	Prefs.load_file()
	Prefs.apply_volume()
	_rig.reduced_motion = _rig.reduced_motion or Prefs.reduced_motion
	win.size_changed.connect(_fit_ui_scale)
	_fit_ui_scale()
	$OrientationGuard/Cover/Message.add_theme_font_override("font", CJK_FONT)
	$OrientationGuard/Cover/Message.add_theme_font_size_override("font_size", 40)
	_player_art.visible = not _hero.available
	%MenuButton.pressed.connect(func(): _set_menu(not _menu_items.visible))
	_talk.get_node("%Leave").pressed.connect(_leave_talk)
	_talk.get_node("%Service").pressed.connect(_accept_service)
	_player.sound_requested.connect(_sfx.play)
	_rig.follow(_player)
	_player.landed.connect(_rig.on_landed)
	_boss_patterns.warning_started.connect(_on_boss_warning)
	_boss_patterns.skill_hit.connect(_on_boss_skill_hit)
	_auto_button.toggled.connect(_on_auto_toggled)
	_map_button.pressed.connect(_open_maps)
	_guide_button.pressed.connect(_open_guide)
	_skill_button.pressed.connect(_open_skills)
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
	for slot in Combo.STEP_COUNT:
		_combo_button(slot).pressed.connect(_cycle_combo_slot.bind(slot))
	_job_a.pressed.connect(_take_job.bind(0))
	_job_b.pressed.connect(_take_job.bind(1))
	%JobC.pressed.connect(_take_job.bind(2))
	_buy_button.pressed.connect(_buy_potions)
	_enhance_button.pressed.connect(_open_enhance)
	_auto_blue.toggled.connect(_on_auto_blue)
	_potion_threshold.pressed.connect(_cycle_potion_threshold)
	_overflow.pressed.connect(_toggle_overflow)
	_smelt_button.pressed.connect(_smelt_common_uncommon)
	_auto_smelt_button.pressed.connect(_toggle_auto_smelt)
	_potion_slot.pressed.connect(_drink)
	_blue_slot.pressed.connect(_drink_blue)
	for i in _bag_grid.get_child_count():
		_bag_grid.get_child(i).pressed.connect(_on_bag_cell.bind(i))
	for slot in Sim.EQUIP_SLOTS:
		_worn_slot(slot).pressed.connect(_on_worn.bind(slot))
	_attack_button.button_down.connect(_manual_attack)
	for slot in _skill_slots.size():
		_skill_slots[slot].pressed.connect(_cast_step.bind(slot))
	_jump_button.button_down.connect(_manual_jump)
	_report_claim.pressed.connect(_claim_report)
	_revive_button.pressed.connect(_revive)
	_guide_overlay.get_node("%Boss").pressed.connect(_set_guide_tab.bind("boss"))
	_guide_overlay.get_node("%Book").pressed.connect(_set_guide_tab.bind("book"))
	_guide_overlay.get_node("%Quests").pressed.connect(_set_guide_tab.bind("quests"))
	_guide_overlay.get_node("%Help").pressed.connect(_set_guide_tab.bind("help"))
	_guide_overlay.get_node("%Close").pressed.connect(_close.bind(_guide_overlay))
	for o in [_bag_overlay, _stats_overlay, _map_overlay, _skill_overlay, _shop_overlay, _job_overlay, _enhance_overlay,
			_guide_overlay, _report_overlay, _death_overlay]:
		o.hide()
	_skill_vfx = SKILL_VFX_SCENE.instantiate()
	_skill_vfx.ground_probe = _probe_ground_y
	_cast_fx.get_parent().add_child(_skill_vfx)
	_load()
	_rng.seed = save.seed
	_load_map()
	_setup_dev_panel()
	_refresh_hud(true)
	if save.dead:
		_player.set_downed(true)
		_show_death(0)
	if not last_report.is_empty():
		_show_report(last_report)
	elif save.kills == 0:
		_hint("help", "操作與規則：右上選單 → 手冊 → 設定與說明")


## Design canvas by screen: phones use the smaller one, and the text-size setting zooms either.
static func ui_base(window: Vector2i, zoom: float) -> Vector2i:
	var base := UI_SIZE_PHONE if mini(window.x, window.y) < PHONE_SHORT_SIDE else UI_SIZE
	return Vector2i(Vector2(base) / zoom)


func _fit_ui_scale() -> void:
	var win := get_tree().root
	win.content_scale_size = ui_base(win.size, Prefs.ui_zoom())
	for layer in _focus_layers:
		if layer != _talk:
			_fit_panel(_overlay_panel(layer))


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


func write_save() -> Error:
	save.saved_at = now()
	var error: Error = AtomicFile.write_text(save_path, JSON.stringify(save))
	if error != OK:
		push_error("Unable to save hunt journal to %s: %s" % [save_path, error_string(error)])
	return error


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if not save.is_empty():
			write_save()


const LANDSCAPES := {
	"town": ["4c410", "7d3cd"], "summit": ["19d8d", "1180b"],
	"trail": ["bdcac", "b7898"], "ridge": ["46856", "7d3cd"],
	"mushwood": ["4c410", "1180b"], "ruins": ["e62ef", "5e373"],
}


func _load_landscape() -> void:
	var layers := ["Peaks", "Hills"]
	var local: bool = LANDSCAPES.has(save.map)
	if local:
		var landscape := preload("res://scenes/maps/landscape.tscn").instantiate()
		for i in layers.size():
			var path := "res://art/placeholder_har/land_%s.webp" % LANDSCAPES[save.map][i]
			if not ResourceLoader.exists(path):
				local = false
				break
			var art: Sprite2D = landscape.get_node(layers[i] + "/Art")
			art.texture = load(path)
			art.scale = Vector2.ONE * (680.0 / art.texture.get_width())
			art.get_parent().repeat_size.x = 680.0
			art.position.x = 340.0
			art.flip_h = save.map in ["ridge", "mushwood"]
			if i == 1:
				art.position.y += {"town": -12, "summit": -25, "trail": 18, "ridge": 42, "mushwood": -50, "ruins": 10}[save.map]
		if local:
			landscape.modulate = Color(Sim.MAPS[save.map].tint) * Color("bdd6ee")
			_map.add_child(landscape)
		else:
			landscape.free()
	_world.get_node("Sky/ForestBackdrop").visible = not local and save.map == "trail"
	for layer in ["Far", "Mid", "Near", "Closest"]:
		_world.get_node(layer).visible = not local and (save.map != "trail" or layer in ["Near", "Closest"])


func _unhandled_input(event: InputEvent) -> void:
	if _focus_layers.is_empty() and _hotkey(event):
		get_viewport().set_input_as_handled()
		return
	if _focus_layers.is_empty() and get_viewport().gui_get_focus_owner() == null and (
			event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev")
			or (event is InputEventJoypadButton and event.pressed and event.button_index in [
				JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_A])
			or (in_town() and event.is_action_pressed("ui_up"))):
		var first: Control = %MenuButton
		if in_town():
			for pair in _npc_tags:
				if pair[1].name == &"Shop" and get_viewport_rect().intersects(pair[0].get_global_rect()):
					first = pair[0]
					break
		first.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	if not _focus_layers.is_empty():
		var top := _focus_layers.back() as Control
		if top == _talk:
			_leave_talk()
		elif top != _death_overlay and top != _report_overlay:
			_close(top)
	else:
		_set_menu(not _menu_items.visible)
		if _menu_items.visible:
			_bag_button.grab_focus()
	get_viewport().set_input_as_handled()


## Keys for the HUD slots, doing what a tap does: Q / E drink, 1-3 cast a combo step. (The slots themselves stay
## out of keyboard focus: Space is the jump key, and a focused slot would fire on it too.)
func _hotkey(event: InputEvent) -> bool:
	if not _potion_slot.is_visible_in_tree():
		return false
	if event.is_action_pressed(&"drink_red"):
		_drink()
		return true
	if event.is_action_pressed(&"drink_blue"):
		_drink_blue()
		return true
	for slot in _skill_slots.size():
		if _skill_slots[slot].visible and event.is_action_pressed(StringName("skill_%d" % (slot + 1))):
			_cast_step(slot)
			return true
	return false


func _push_focus(layer: Control, initial: Control) -> void:
	if _focus_layers.has(layer):
		return
	_previous_focus[layer] = get_viewport().gui_get_focus_owner()
	if not _focus_layers.is_empty():
		_focus_layers.back().focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	else:
		for background: Control in [$Hud/Ui/Safe, _tags, _manual]:
			background.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_focus_layers.append(layer)
	layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	initial.focus_mode = Control.FOCUS_ALL
	initial.grab_focus()


func _pop_focus(layer: Control) -> void:
	if not _focus_layers.has(layer):
		return
	var previous: Control = _previous_focus.get(layer) if is_instance_valid(_previous_focus.get(layer)) else null
	_previous_focus.erase(layer)
	var current: bool = layer == _focus_layers.back()
	_focus_layers.erase(layer)
	layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	if not current:
		return
	if not _focus_layers.is_empty():
		var top := _focus_layers.back() as Control
		top.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if previous == null or not top.is_ancestor_of(previous):
			previous = top.find_first_valid_focus()
	else:
		for background: Control in [$Hud/Ui/Safe, _tags, _manual]:
			background.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if previous == null or not previous.is_visible_in_tree():
			previous = %MenuButton
	if previous != null and previous.is_visible_in_tree():
		previous.grab_focus()


func _leave_talk() -> void:
	if _talk.visible:
		$Hud/Ui/Safe.show()
		_manual.show()
	_pop_focus(_talk)
	_talk.hide()


func _set_menu(expanded: bool) -> void:
	_menu_items.visible = expanded
	%MenuButton.set_pressed_no_signal(expanded)
	if not expanded:
		%MenuButton.release_focus()
		_map_button.release_focus()


## Combat controls belong to the field; the village keeps the stick and jump so you can still walk.
func _sync_controls() -> void:
	var field := not in_town()
	for control: Control in [_potion_slot, _blue_slot, _auto_button]:
		control.visible = field
	for slot in _skill_slots:
		slot.visible = field and not Sim.job_skills(save).is_empty()  # nothing to place before the first job
	_attack_button.visible = field and not _boss_control_active


func _npc_input(event: InputEvent, npc: Node2D) -> void:
	if not (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
			or (event is InputEventScreenTouch and event.pressed)):
		return
	get_viewport().set_input_as_handled()
	if npc.name == &"Waystone":
		_open_maps()
		return
	_set_menu(false)
	_service = npc.name
	var shop := _service == &"Shop"
	var lines := {
		"town": ["林道上的蝸牛慢得很，可別小看牠們的殼。要帶幾瓶紅藥水嗎？",
			"想走哪條路？十級起就能挑選劍士、弓箭手或法師。"],
		"summit": ["夜裡的山路不好走。藍藥水裝足了，施法才不會半途停下。",
			"風會告訴你箭該往哪裡去。三十級後，回來看看你的下一門本事。"]
	}
	_talk.get_node("%Speaker").text = npc.get_meta("tag")
	_talk.get_node("%Message").text = BellCity.VOICES[_city.sync(Journal.book(save).wins)] + "\n" + lines[save.map][0 if shop else 1]
	_talk.get_node("%Service").text = "逛商店" if shop else "查看轉職"
	_talk.show()
	_push_focus(_talk, _talk.get_node("%Service"))
	$Hud/Ui/Safe.hide()
	_manual.hide()


func _accept_service() -> void:
	_leave_talk()
	if _service == &"Shop":
		_open_shop()
	else:
		_open_job()


func in_town() -> bool:
	return Sim.MAPS[save.map].has("town")


# --- maps ----------------------------------------------------------------------------------------------------

## Instances scenes/maps/<save.map>.tscn, grades the shared parallax, spawns this player's monsters.
func _load_map() -> void:
	# A map transition is a hard encounter boundary: old warnings, cast ids and
	# the temporary boss movement mode must not survive into the new map.
	_boss_patterns.cancel_all()
	_boss_skill_hits.clear()
	_restore_boss_control()
	_leave_talk()
	_set_menu(false)
	for old in _map_slot.get_children():
		old.free()
	_map = load("res://scenes/maps/%s.tscn" % save.map).instantiate()
	_map_slot.add_child(_map)
	var data: Dictionary = Sim.MAPS[save.map]
	_load_landscape()
	preload("res://scripts/field/landmarks.gd").populate(_map, save.map)
	_plat_rects.clear()
	for body in _map.get_node("Platforms").get_children():
		var shape: RectangleShape2D = body.get_node("CollisionShape2D").shape
		_plat_rects.append(Rect2(body.position, Vector2(shape.size.x, 0)))
	_platform_graph = PlatformGraphScript.bake_from_map(_map)
	_start = _map.get_node("Start").position
	_rig.limits = Rect2(0, -80, float(_map.get_meta("width")), 413)
	for layer in LAYERS:
		_world.get_node(layer).modulate = Color(data.tint)
	_world.get_node("Sky/NightSky").self_modulate.a = 1.0 if data.get("night", false) else 0.0
	for pair in _npc_tags:
		pair[0].queue_free()
	_npc_tags.clear()
	_num_pool.clear()
	for n in _numbers.get_children():
		n.free()  # Stop the old map's tweens before a completion callback can recycle a number.
	for npc in _map.get_node("Npcs").get_children():
		if npc.get_meta("tag", "") != "":
			var tag: Label = TAG_SCENE.instantiate()
			tag.text = npc.get_meta("tag")
			tag.mouse_filter = Control.MOUSE_FILTER_STOP
			tag.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tag.focus_entered.connect(tag.get_node("Focus").show)
			tag.focus_exited.connect(tag.get_node("Focus").hide)
			tag.gui_input.connect(_npc_input.bind(npc))
			if npc.has_node("Resident"):
				var resident: AnimatedSprite2D = npc.get_node("Resident")
				var doll = DOLL.instantiate()
				npc.add_child(doll)
				doll.position = resident.position
				var looks := ["archer", "fighter"] if save.map == "town" else ["mage", "wind_hunter"]
				doll.dress(looks[0 if npc.name == &"Shop" else 1])
				resident.visible = not doll.available
			_tags.add_child(tag)
			_npc_tags.append([tag, npc])
	_spawn_map()
	_reset_combat()
	_player.respawn_at(_start)
	_rig.reset_to_target()


func _go(map_id: String) -> void:
	save.map = map_id
	_load_map()
	write_save()
	_refresh_hud()


func _spawn_map() -> void:
	_stacks.clear()
	_boss_mob = null
	for drop in _drops.get_children():
		drop.free()
	if is_instance_valid(_skill_vfx):
		_skill_vfx.clear()
	for mob in _mobs.get_children():
		mob.free()
	var ids := []
	var spawns: Dictionary = Sim.MAPS[save.map].mobs
	for id in spawns:
		for i in spawns[id]:
			ids.append(id)
	var markers := _map.get_node("Spawns").get_children()
	var map_w := float(_map.get_meta("width", 1600.0))
	var pack_offsets := [-24.0, 24.0]
	for i in markers.size():
		var pos: Vector2 = markers[i].position
		var min_x := 24.0
		var max_x := map_w - 24.0
		if _platform_graph != null:
			var pid: int = _platform_graph.platform_at(pos, 16.0)
			if pid >= 0:
				var pn: Dictionary = _platform_graph.nodes[pid]
				min_x = maxf(min_x, float(pn.x_min) + 12.0)
				max_x = minf(max_x, float(pn.x_max) - 12.0)
		for p_idx in pack_offsets.size():
			var id: String = ids[((i * 2 + p_idx) * 5) % ids.size()]
			var mob := MOB_SCENE.instantiate()
			_mobs.add_child(mob)
			var spawn_pos := Vector2(clampf(pos.x + pack_offsets[p_idx], min_x, max_x), pos.y)
			mob.setup(id, Sim.MOBS[id], spawn_pos, false, "", min_x, max_x)
			mob.died.connect(_on_mob_died)
	_target = null
	_engaged = null


func _on_mob_died(mob: Node2D) -> void:
	if mob.is_boss:
		_boss_patterns.cancel_all()
		_boss_skill_hits.clear()
		_restore_boss_control()
		if _boss_mob == mob:
			_boss_mob = null
		mob.queue_free()
		return
	await get_tree().create_timer(Sim.RESPAWN_SECONDS - 1.0, false).timeout
	if is_instance_valid(mob):
		mob.respawn()


# --- frame loop ----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_hero.follow(_player_art, _player.stride_distance, _combo.move, _combo.frame, Sim.weapon_family(save), delta)
	for pair in _npc_tags:
		var tag: Label = pair[0]
		tag.size = tag.get_minimum_size()
		var npc: Node2D = pair[1]
		var at := npc.global_position
		if npc.has_node("FieldDoll"):
			var doll = npc.get_node("FieldDoll")
			at = doll.global_position
			if doll.available:
				doll.idle(delta, _player.global_position.x < at.x)
		tag.position = to_ui(at + Vector2(0, -76 if npc.has_node("Resident") else -52)) - Vector2(tag.size.x / 2.0, tag.size.y)
		tag.get_node("BodyHit").offset_bottom = to_ui(at).y - tag.position.y - tag.size.y


func _physics_process(delta: float) -> void:
	_autosave -= delta
	if _autosave <= 0.0:
		_autosave = AUTOSAVE_SECONDS
		write_save()
	var w := 1.0 - exp(-12.0 * delta)
	_hp_bar.value = lerpf(_hp_bar.value, save.hp, w)
	_mp_bar.value = lerpf(_mp_bar.value, save.mp, w)
	_xp_bar.value = lerpf(_xp_bar.value, save.xp, w)
	%BaseExp.value = _xp_bar.value
	_style_low_hp()
	_stick_hint.visible = not _stick.get_node("%Base").visible
	for slot in _skill_slots.size():
		_skill_slots[slot].set_pressed_no_signal(_combo.move != null and slot == _cast_slot)
	if save.dead or _talk.visible:
		_player.auto_drive = true
		_player.drive = 0.0
		return
	for id in Sim.tick(save, delta):
		_on_buff_cast(id)
	if _poison_ticks(delta):
		return
	var mana := Sim.auto_mana(save, _combo.next_slot)
	if mana > 0:
		_after_mana(mana)
	_hp_text.text = "HP %d / %d" % [floori(save.hp), Sim.max_hp(save)]
	_mp_text.text = "MP %d / %d" % [floori(save.mp), Sim.max_mp(save)]
	if _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			_clear_combo_count()
	_advance_attack()
	_player.auto_drive = true
	if _boss_control_active and not _boss_is_active():
		_restore_boss_control()
	if auto and (_stick.vector != Vector2.ZERO or Input.is_action_just_pressed(&"attack")):
		_take_control()
	if _boss_is_active():
		_boss_play(delta)
	elif auto and not in_town():
		_auto_hunt(delta)
	else:
		_manual_play(delta)


func _auto_hunt(delta: float) -> void:
	if _combo.move != null and (_combo.frame < _combo.move.strike_frames[-1] or _hitstop > 0):
		_player.drive = 0.0
		if is_instance_valid(_engaged) and _engaged.alive and _can_mob_attack(_engaged):
			_engage(_engaged, delta)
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
		if _can_mob_attack(_target):
			_engage(_target, delta)
		else:
			_engaged = null
		if not save.dead and _combo.can_start():
			_start_attack(_target.position.x < _player.global_position.x)
	else:
		if _can_mob_attack(_target):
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
	if _combo.buffered and _combo.can_start():
		if _requested_slot >= 0:
			_combo.next_slot = _requested_slot
			_requested_slot = -1
		_start_attack(axis < 0.0 if absf(axis) > 0.1 else _player_art.flip_h)
	if Input.is_action_just_pressed(&"drop"):
		_player.drop_down()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_player.request_dash(axis)
	if _winding and is_instance_valid(_engaged) and _engaged.alive:
		_engage(_engaged, delta)
		return
	var near := _nearest_in_range()
	if near:
		_engage(near, delta)
	else:
		_engaged = null


## During the first trail boss, attacks stay automated but every movement decision
## belongs to the player.  Ordinary mobs are deliberately ignored so their old
## contact loop cannot double the boss-pattern damage.
func _boss_play(delta: float) -> void:
	var axis: float = _stick.vector.x if _stick.vector != Vector2.ZERO else Input.get_axis(&"walk_left", &"walk_right")
	_player.drive = axis
	if Input.is_action_just_pressed(&"drop"):
		_player.drop_down()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_player.request_dash(axis)
	var boss := _boss_mob
	if not is_instance_valid(boss) or not boss.alive:
		return
	_target = boss
	_engaged = null
	if _in_range(boss):
		_player.face(boss.position.x < _player.global_position.x)
		if not save.dead and _combo.can_start():
			_start_attack(boss.position.x < _player.global_position.x)


## Below LOW_HP the bar turns red and, unless motion is reduced, pulses: the one thing to notice mid-fight.
func _style_low_hp() -> void:
	var low: bool = not save.dead and save.hp < Sim.max_hp(save) * LOW_HP
	if low != _low_hp:
		_low_hp = low
		_hp_bar.theme_type_variation = &"HudHpBarLow" if low else &"HudHpBar"
	var pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.007) if low and not _rig.reduced_motion else 1.0
	_hp_bar.self_modulate = Color(1, 1, 1, pulse)


## Touching the stick or a combat button takes the wheel from auto-hunt; the auto button gives it back.
func _take_control() -> void:
	if auto and not _boss_control_active and not in_town():
		_auto_button.button_pressed = false
		_show_toast("手動操作中・按「自動」恢復掛機", 1.6)


func _manual_attack() -> void:
	if _boss_control_active or save.dead:
		return
	_take_control()
	_requested_slot = -1
	_combo.buffered = true


## A skill slot casts that step of the combo; a plain-attack slot opens the skill list to place one.
func _cast_step(slot: int) -> void:
	if Sim.combo_skill(save, slot) == "":
		_open_skills()
		return
	if _boss_control_active or save.dead:
		return
	_take_control()
	_requested_slot = slot
	_combo.buffered = true


func _boss_is_active() -> bool:
	return _boss_control_active and save.map == "trail" and is_instance_valid(_boss_mob) and _boss_mob.alive


func _on_boss_warning(_id: int, kind: StringName) -> void:
	_show_toast("地面波・跳起來！" if kind == BossPatterns.GROUND_WAVE else "落點鎖定・離開紅圈！", 0.6)


func _begin_boss_control() -> void:
	if _boss_control_active:
		return
	_boss_restore_auto = auto
	_boss_control_active = true
	_attack_button.hide()
	_auto_button.disabled = true
	_manual.show()


func _restore_boss_control() -> void:
	if not _boss_control_active:
		return
	_boss_control_active = false
	_attack_button.show()
	_auto_button.disabled = false
	auto = _boss_restore_auto
	_auto_button.set_pressed_no_signal(auto)
	_player.drive = 0.0
	_engaged = null
	_winding = false


func _manual_jump() -> void:
	_take_control()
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
	if heavy and not auto and (not _player.is_on_floor() or not _can_mob_attack(mob)):
		_pop("MISS", _player.global_position + Vector2(0, -50), "skillname")
		return
	if Sim.MOBS[mob.mob_id].pattern != "ranged" or dx <= Sim.MELEE_REACH + 6.0:
		_mob_hits_player(mob, heavy)
		return
	_shot.global_position = mob.position + Vector2(0, -14)
	_shot.visible = true
	if _shot_tween != null:
		_shot_tween.kill()
	_shot_tween = create_tween()
	_shot_tween.tween_property(_shot, "global_position", _player.global_position + Vector2(0, -16), SHOT_SECONDS)
	_shot_tween.tween_callback(func():
		_shot.visible = false
		if is_instance_valid(mob) and not save.dead:
			_mob_hits_player(mob, heavy, false))


func _can_mob_attack(mob: Node2D) -> bool:
	var p := _player.global_position
	var reach := Sim.RANGED_REACH if Sim.MOBS[mob.mob_id].pattern == "ranged" else Sim.MELEE_REACH
	return mob.alive and absf(mob.position.x - p.x) <= reach and absf(mob.position.y - p.y) < SAME_LEVEL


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
		if _can_mob_attack(mob) and distance < nearest:
			best = mob
			nearest = distance
	return best


## Reacquire on landing. Keep a jump committed through the apex.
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


## Walks, jumps (double jump onto platforms) or drops through a platform via auto-baked PlatformGraph.
func _steer(mob: Node2D) -> void:
	if _platform_graph == null:
		_player.drive = signf(mob.position.x - _player.global_position.x)
		return
	var cmd: Dictionary = _platform_graph.compute_steer(
		_player.global_position, _player.velocity, _player.is_on_floor(), _player.can_air_jump(), mob.position
	)
	_player.drive = float(cmd.drive)
	if bool(cmd.want_jump):
		_player.request_jump()
	if bool(cmd.want_drop):
		_player.drop_down()


# --- attack frames (spec §8.2) -------------------------------------------------------------------------------

func _start_attack(left: bool) -> void:
	_cast_slot = _combo.next_slot
	var cast := Sim.begin_cast(save, _cast_slot)
	_combo.start(cast.move)
	_cast_skill = cast.skill
	_cast_level = cast.level
	_cast_style = Sim.weapon_style(save)
	_flight_active = false
	_spell_landed = false
	_atk_left = left
	_player.face(_atk_left)
	var key := Sim.weapon_id(save)
	_weapon.texture = _icon(key)
	_weapon.offset = Vector2.ZERO
	_weapon.modulate = Color(Sim.ITEMS[key].tint)
	_weapon.visible = not _hero.available
	_pose_weapon()
	_cast_fx.begin(_cast_style, _combo.move, _weapon.modulate, _weapon.global_position)
	if _cast_style.delivery != Style.Delivery.BLADE and _combo.move.launch_frame == 0:
		_launch_flight()
	if _cast_style.delivery != Style.Delivery.BLADE:
		%StrikeAccents.emit(_cast_skill, _weapon.global_position, -1.0 if left else 1.0, _cast_style.effect_color, _cast_style.delivery, false)
	_cast_serial += 1
	_player_art.scale = Vector2(0.94, 1.06)
	_sfx.play(&"swing")
	if _cast_skill != "":
		_pop(Sim.SKILLS[_cast_skill].name, _player.global_position + Vector2(-10, -78), "skillname")


func _advance_attack() -> void:
	var previous := _combo.move
	_combo.tick(auto)
	if _hitstop > 0:
		_hitstop -= 1
		if _hitstop == 0:
			_player_art.speed_scale = 1.0
	var move := _combo.move
	if move == null:
		if previous != null:
			_hide_weapon()
		return
	var frame := _combo.frame
	_pose_weapon()
	var last := move.strike_frames[-1]
	var strike := move.strike_frames.find(frame)
	if _cast_style.delivery == Style.Delivery.BLADE:
		if strike >= 0:
			_swing_blade(move, strike)
	else:
		_advance_ranged(move, frame, strike)
	if frame > last:
		var recovery := float(frame - last) / (move.end_frame - last)
		_player_art.scale = Vector2(1.12, 0.9).lerp(Vector2.ONE, recovery)
		_weapon.modulate.a = 1.0 - recovery * recovery


func _hide_weapon() -> void:
	_flight_hits.clear()
	_end_flight()
	_weapon.hide()
	_player_art.scale = Vector2.ONE
	_player_art.speed_scale = 1.0


func _reset_combat() -> void:
	_combo.reset()
	_hitstop = 0
	_cast_serial = 0
	_hide_weapon()
	_cast_fx.clear()
	%StrikeAccents.events.clear()
	%StrikeAccents.queue_redraw()
	_clear_combo_count()
	_spark.emitting = false
	_spark.hide()
	if _shot_tween != null:
		_shot_tween.kill()
	_shot.hide()


func _pose_weapon() -> void:
	var style := _cast_style
	var frame := _combo.frame
	var first := _combo.move.strike_frames[0]
	var angles := style.angles
	var windup := float(frame) / first
	var angle := lerpf(angles.x, angles.y, windup) if frame < first else angles.z
	var dir := -1.0 if _atk_left else 1.0
	var grip := Vector2(style.grip.x * dir, style.grip.y)
	_weapon.global_position = _player.global_position + grip
	var zoom := style.weapon_height / _weapon.texture.get_height()
	_weapon.scale = Vector2(dir * zoom, zoom)
	_weapon.rotation = deg_to_rad(angle) * dir


func _swing_blade(move: Move, strike: int) -> void:
	var dir := -1.0 if _atk_left else 1.0
	var angle := float(strike) * 0.25
	if not move.cast_variants.is_empty():
		angle += deg_to_rad(move.cast_variants[posmod(_cast_serial - 1, move.cast_variants.size())])
	var wide_skill := move.targets >= 3 and _cast_skill != ""
	var reach := _cast_style.reach * (2.6 if wide_skill else (1.45 if move.targets >= 3 else 1.0))
	var half_angle := deg_to_rad(_cast_style.blade_half_angle * (1.25 if wide_skill else 1.0))
	var origin := _weapon.global_position
	_cast_fx.blade(origin, dir, angle, reach, half_angle)
	if strike == 0 and is_instance_valid(_skill_vfx):
		var pick := VfxLib.vfx_for_attack(_cast_skill, _cast_slot, _cast_style.delivery, _cast_serial)
		_skill_vfx.play_effect(String(pick.id), _player.global_position, dir, float(pick.scale))
	if wide_skill:
		%StrikeAccents.emit(_cast_skill, origin, dir, _cast_style.effect_color, _cast_style.delivery, true, reach)
	var contacts := _cast_fx.blade_contacts(_mobs.get_children())
	if contacts.is_empty():
		return
	var targets: Array[Mob] = []
	for i in mini(move.targets, contacts.size()):
		targets.append(contacts[i].mob)
	_apply_strike(move, strike, targets, origin.x, contacts[0].point)


func _advance_ranged(move: Move, frame: int, strike_at_frame: int) -> void:
	var first := move.strike_frames[0]
	var spell := _cast_style.delivery == Style.Delivery.SPELL
	if spell and frame > first:
		if _spell_landed and strike_at_frame > 0:
			_spell_burst(move, strike_at_frame, null)
		return
	var strike := 0
	while strike < move.strike_frames.size() and move.strike_frames[strike] < frame:
		strike += 1
	if strike == move.strike_frames.size():
		return
	var end := move.strike_frames[strike]
	var launch := move.launch_frame if strike == 0 else maxi(move.strike_frames[strike - 1] + 1, end - (first - move.launch_frame))
	if frame == launch:
		_launch_flight()
	if frame <= launch or not _flight_active:
		return

	var progress := float(frame - launch) / maxi(1, end - launch)
	var reach := maxf(1.0, _cast_style.reach - absf(_cast_style.grip.x))
	var tip := _flight_from + _flight_heading * reach * progress
	var ray := PhysicsRayQueryParameters2D.create(_flight_tip, tip, SOLID_TERRAIN, [_player.get_rid()])
	var wall := _player.get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		tip = wall.position
	var contacts := AttackPath.projectile(_mobs.get_children(), _flight_tip, tip, _cast_style.projectile_radius, _flight_hits)
	var facing := -1.0 if _atk_left else 1.0
	var launch_x := _flight_from.x - _cast_style.grip.x * facing
	for contact in contacts:
		var target: Mob = contact.mob
		if (target.hurt_center().x - launch_x) * facing < 0.0:
			continue
		var at := _flight_tip.lerp(tip, contact.time)
		if spell:
			_spell_landed = true
			_spell_center = at
			_end_flight()
			_spell_burst(move, strike, target)
			return
		var targets: Array[Mob] = [target]
		_flight_hits.append(target)
		_cast_fx.burst(at, 13.0)
		_apply_strike(move, strike, targets, _flight_from.x, at)
		if _flight_hits.size() >= move.targets:
			_end_flight()
			return

	_flight_tip = tip
	_cast_fx.travel(tip, _flight_heading)
	if frame == end or not wall.is_empty():
		_end_flight()


func _launch_flight() -> void:
	_flight_from = _weapon.global_position
	_flight_tip = _flight_from
	var facing := -1.0 if _atk_left else 1.0
	_flight_heading = Vector2(facing, 0.0)
	var nearest := INF
	for mob: Mob in _mobs.get_children():
		if not mob.alive:
			continue
		var offset := mob.hurt_center() - _flight_from
		var ahead := offset.x * facing
		if ahead > 0.0 and absf(offset.y) <= AIM_HEIGHT and offset.length() <= _cast_style.reach and ahead < nearest:
			nearest = ahead
			var radius := mob.world_hurt_radius() + _cast_style.projectile_radius
			_flight_heading = offset.normalized() if absf(offset.y) > radius else Vector2(facing, 0.0)
	_flight_hits.clear()
	_flight_active = true
	_cast_fx.travel(_flight_tip, _flight_heading)
	if _cast_style.delivery == Style.Delivery.ARROW and is_instance_valid(_skill_vfx):
		var pick := VfxLib.vfx_for_attack(_cast_skill, _cast_slot, _cast_style.delivery, _cast_serial)
		_skill_vfx.play_effect(String(pick.id), _player.global_position, facing, float(pick.scale))


func _end_flight() -> void:
	_flight_active = false
	_cast_fx.stop_flight()


func _spell_burst(move: Move, strike: int, direct_hit: Mob) -> void:
	var radius := maxf(_cast_style.blast_radius, 84.0) if move.targets >= 4 else (_cast_style.blast_radius if move.targets > 1 else 17.0)
	var targets := AttackPath.blast(_mobs.get_children(), _spell_center, radius)
	if direct_hit != null:
		targets.erase(direct_hit)
		targets.push_front(direct_hit)
	targets.resize(mini(move.targets, targets.size()))
	_cast_fx.burst(_spell_center, radius)
	if strike == 0 and is_instance_valid(_skill_vfx):
		var facing := -1.0 if _atk_left else 1.0
		var pick := VfxLib.vfx_for_attack(_cast_skill, _cast_slot, _cast_style.delivery, _cast_serial)
		_skill_vfx.play_effect(String(pick.id), Vector2(_spell_center.x - facing * 76.0 * float(pick.scale), _spell_center.y), facing, float(pick.scale))
	_apply_strike(move, strike, targets, _flight_from.x, _spell_center)


func _apply_strike(move: Move, strike: int, targets: Array[Mob], from_x: float, spark_at: Vector2) -> void:
	var crit := false
	var killed := false
	var stop := 0
	var hit_count := 0
	var hit_dir := -1.0 if _atk_left else 1.0
	for target in targets:
		var hits := Sim.roll_strike(save, target.mob_id, move, _cast_level, strike, _rng, _cast_slot)
		var result := _land_hits(target, hits, _cast_skill, from_x)
		crit = crit or result.crit
		killed = killed or result.killed
		stop = maxi(stop, result.stop)
		hit_count += result.count
		if result.count > 0:
			%StrikeAccents.emit(_cast_skill, target.hurt_center(), hit_dir, _cast_style.effect_color, _cast_style.delivery, true)
	if hit_count == 0:
		return
	_combo_hits += hit_count
	_combo_left = COMBO_SECONDS
	_combo_count.text = "%d HIT COMBO!" % _combo_hits
	_combo_count.visible = _combo_hits > 1
	if _combo_count.visible and not _rig.reduced_motion and (_combo_hits == 2 or _combo_hits % 5 < hit_count):
		UiAnim.burst(_combo_count, Color("ffdc87"), 6, 85.0)
	_spark.global_position = spark_at
	_spark.color = Color(1, 0.6, 0.35) if _cast_skill != "" or crit else Color(1, 0.92, 0.65)
	_spark.amount = 24 if (_cast_skill != "" or crit or targets.size() >= 3) else 12
	_spark.show()
	_spark.restart()
	_sfx.play_impact(crit, _cast_skill != "", _combo_hits)
	if _cast_style.delivery == Style.Delivery.BLADE:
		_player.apply_step_lunge(-1.0 if _atk_left else 1.0, 95.0 if _cast_skill != "" else 68.0)
		_player.apply_air_stall()
	_hitstop = maxi(_hitstop, stop)
	_player_art.speed_scale = 0.0
	_player_art.scale = Vector2(1.12, 0.9)
	if killed:
		_rig.shake(Vector2.LEFT if _atk_left else Vector2.RIGHT, 2.8, 0.16, 26.0)
		_rig.play_zoom_punch(0.036)
		_haptics.buzz(1)
	elif crit:
		_rig.shake(Vector2.LEFT if _atk_left else Vector2.RIGHT, 2.0, 0.11, 30.0)
		_rig.play_zoom_punch(0.028)
		_haptics.buzz(0)
	elif _cast_skill != "":
		_rig.play_zoom_punch(0.016)


func _clear_combo_count() -> void:
	_combo_hits = 0
	_combo_left = 0.0
	_combo_count.hide()


func _land_hits(mob: Node2D, hits: Array, skill: String, from_x: float) -> Dictionary:
	var crit := false
	var total := 0
	var count := 0
	for i in hits.size():
		var h: Dictionary = hits[i]
		crit = crit or h.crit
		total += h.dmg
		count += 1 if h.dmg > 0 else 0
		var style := "crit" if h.crit else ("skill" if skill != "" and i == 0 else "dmg")
		var shown: String = _format_dmg(int(h.dmg) * VISUAL_DMG_SCALE) if h.dmg else "MISS"
		_pop_stacked(mob, shown, style, float(i) * 0.055)
	var killed := false
	var stop: int = HITSTOP.hit
	if crit:
		stop = HITSTOP.crit
	if mob.hp - total <= 0:
		stop = HITSTOP.kill
		killed = true
	if total > 0:
		var heavy := skill != "" or crit
		var knock := 17.0 if heavy else 11.0
		mob.take_hit(total, from_x, stop / 60.0, knock, heavy)
	if killed:
		_on_kill(mob)
	return {"crit": crit, "killed": killed, "stop": stop, "count": count}


static func _format_dmg(v: int) -> String:
	if v >= 1000000:
		return "%.2fM" % (float(v) / 1000000.0)
	if v >= 100000:
		return "%.1fK" % (float(v) / 1000.0)
	var s := str(v)
	if s.length() <= 3:
		return s
	var out := ""
	var rem := s.length() % 3
	if rem > 0:
		out = s.substr(0, rem)
	for idx in range(rem, s.length(), 3):
		if out != "":
			out += ","
		out += s.substr(idx, 3)
	return out


func _on_buff_cast(id: String) -> void:
	_sfx.play(&"buff")
	_pop(Sim.SKILLS[id].name, _player.global_position + Vector2(0, -58), "buff")
	_flash_player(Color(0.7, 0.9, 1.4))


func _mob_hits_player(mob: Node2D, heavy := false, lunge := true) -> void:
	if _player.is_invulnerable():
		_pop("DODGE", _player.global_position + Vector2(0, -52), "skillname")
		return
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


static func guardian_damage(state: Dictionary, mob_id: String, rng: RandomNumberGenerator, kind: StringName) -> int:
	var raw := Sim.mob_damage(state, mob_id, rng)
	return roundi(raw * float(BOSS_PATTERN_SCALE[kind]))


func _on_boss_skill_hit(cast_id: int, kind: StringName) -> void:
	if not _boss_is_active() or _boss_skill_hits.has(cast_id):
		return
	_boss_skill_hits[cast_id] = kind
	var boss := _boss_mob
	if not is_instance_valid(boss) or not boss.alive:
		return
	# Keep the same dodge, guard and armour rules as normal combat, but scale the
	# telegraphed skills into the intended four-to-five-hit casual survival band.
	var damage := guardian_damage(save, boss.mob_id, _rng, kind)
	if damage <= 0:
		_pop("DODGE", _player.global_position + Vector2(0, -52), "skillname")
		return
	_sfx.play(&"hurt")
	_pop(str(damage), _player.global_position + Vector2(-6, -60), "heavy")
	_flash_player(Color(1.0, 0.45, 0.45))
	_rig.shake(Vector2.RIGHT, 3.5, 0.16, 24.0)
	_haptics.buzz(1)
	if Sim.take_damage(save, damage):
		_on_death()
		return
	var healed := Sim.auto_potion(save)
	if healed > 0:
		_after_drink(healed)


func _on_kill(mob: Node2D) -> void:
	_sfx.play(&"kill")
	var r := Sim.kill_rewards(mob.mob_id, _rng, save)
	var g := _award_kill(mob.position, r)
	_pop("+%d EXP" % r.xp, mob.position + Vector2(0, -52), "exp", 0.15)
	if g.equipped:
		_show_toast("裝備了 %s！" % Sim.ITEMS[g.equipped].name)
		UiAnim.burst(_toast)
	if mob.is_boss:
		_on_boss_defeated(mob)
	if g.levels > 0:
		_sfx.play(&"levelup")
		_pop("LEVEL UP!", _player.global_position + Vector2(0, -66), "level", 0.1)
		var extra := ""
		if save.ap > 0:
			extra += "　AP +%d" % save.ap
		if save.sp > 0:
			extra += "　SP +%d" % save.sp
		if not mob.is_boss:
			_show_toast("升到 Lv.%d" % save.lv + extra)
		UiAnim.burst(_hp_bar)
	_target = null
	_engaged = null
	_refresh_hud()


func _award_kill(at: Vector2, r: Dictionary) -> Dictionary:
	LootSpawner.spawn_kill_drops(_drops, at, r, _player, _icon, _claim_drop, _sfx.play, _rig.reduced_motion)
	for piece in r.get("gear", []):
		var rarity: String = String(piece.get("rarity", "common"))
		if rarity == "legendary":
			_sfx.play(&"legendary_drop")
			_show_toast("★ 傳說掉落！%s ★" % _gear_name(piece), 2.6)
			UiAnim.burst(_toast)
			if not _rig.reduced_motion:
				_rig.shake(Vector2.RIGHT, 4.5, 0.24, 24.0)
				_rig.play_zoom_punch(0.036)
				_hitstop = maxi(_hitstop, 7)
		elif rarity == "epic":
			_sfx.play(&"epic_drop")
			_show_toast("★ 史詩掉落！%s" % _gear_name(piece), 2.0)
			UiAnim.burst(_toast)
		elif rarity == "rare":
			_sfx.play(&"rare_drop")
			_show_toast("稀有掉落！%s" % _gear_name(piece), 1.6)
	return Sim.gain(save, {"kills": r.kills, "species": r.get("species", {}),
		"xp": r.xp, "job_xp": r.job_xp, "meso": 0, "items": {}})


func _claim_drop(reward: Dictionary) -> bool:
	if save.dead:
		return false
	var result := Sim.gain(save, reward)
	if not result.lost.is_empty():
		if not reward.has("warned"):
			_show_toast("背包已滿，整理後靠近可再撿取")
			reward.warned = true
		reward.items = result.lost
		return false
	if reward.meso > 0:
		_pop("+%d 楓幣" % reward.meso, _player.position + Vector2.UP * 62, "meso")
	elif result.equipped:
		var slot: String = Sim.ITEMS[result.equipped].kind
		_show_toast("裝備了 %s！" % _gear_name(save.equip[slot]))
	elif result.get("smelted", 0) > 0:
		_show_toast("自動熔煉 +%d 星塵、+%d 楓幣" % [result.stardust, result.sale_meso])
	elif reward.has("gear"):
		var piece: Dictionary = reward.gear[0]
		var extra := Rarity.format_affixes(piece)
		var suffix := "｜%s" % extra if extra != "" else ""
		_show_toast("撿到 %s（%s%s）" % [_gear_name(piece), _roll_text(piece), suffix])
	elif result.sale_meso > 0:
		_show_toast("自動出售 +%d 楓幣" % result.sale_meso)
	else:
		var key: String = reward.items.keys()[0]
		_pop("+%s ×%d" % [Sim.ITEMS[key].name, reward.items[key]], _player.position + Vector2.UP * 47, "exp")
	_refresh_hud()
	if _bag_overlay.visible:
		_fill_bag()
	return true


func _on_boss_defeated(mob: Node2D) -> void:
	_boss_patterns.cancel_all()
	_boss_skill_hits.clear()
	_restore_boss_control()
	var win := Journal.record_boss_win(save, save.map)
	var bonus_meso: int = int(Sim.MOBS[mob.mob_id].lv) * 300
	var bonus_items := {"wscroll_10": 1}
	var bonus_gear := [Sim.new_gear("warden_crown", _rng, true)] if win.first else []
	if win.first:
		bonus_items["warden_crown"] = 1
	var br := {"kills": 0, "xp": Sim.MOBS[mob.mob_id].xp * 5, "job_xp": Sim.mob_job_xp(mob.mob_id) * 5,
		"meso": bonus_meso, "items": bonus_items, "gear": bonus_gear}
	_award_kill(mob.position + Vector2.RIGHT * 14, br)
	_sfx.play(&"levelup")
	var chapter := _city.sync(Journal.book(save).wins)
	if win.first:
		_show_toast("五鐘齊鳴，浮城歸航" if chapter == BellCity.FLOORS.size() else "鐘樓已點亮・下一站 " + Sim.MAPS[BellCity.FLOORS[chapter]].name)
	else:
		_show_toast("擊敗 %s！掉落 %d 楓幣" % [mob.boss_name, bonus_meso])
	UiAnim.burst(_toast)
	write_save()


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
	_boss_patterns.cancel_all()
	_boss_skill_hits.clear()
	_restore_boss_control()
	_reset_combat()
	_player.set_downed(true)
	_target = null
	_engaged = null
	_show_death(roundi(Sim.xp_to_next(save.lv) * Sim.DEATH_XP_LOSS))
	write_save()


func _show_death(lost_xp: int) -> void:
	_death_text.text = "%s回到營地復活，HP、MP 全滿。" % ("失去 %d 經驗。\n" % lost_xp if lost_xp > 0 else "")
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


func _restore_row_focus(list: Container, index: int, action: StringName) -> void:
	if not list.is_visible_in_tree() or _focus_layers.is_empty() or not _focus_layers.back().is_ancestor_of(list):
		return
	if index < list.get_child_count():
		var button := list.get_child(index).get_node_or_null(NodePath(action)) as Button
		if button and button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			return
	var overlay: Control = _focus_layers.back()
	var fallback := get_node_or_null("%" + String(overlay.name).trim_suffix("Overlay") + "Close") as Control
	if fallback:
		fallback.grab_focus()


func _clear(list: Container) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused and focused.get_parent() and focused.get_parent().get_parent() == list:
		_restore_row_focus.call_deferred(list, focused.get_parent().get_index(), focused.name)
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
		var title: String = m.name if id == "town" else "%s　Lv.%d+" % [m.name, m.min_lv]
		var floor_index := BellCity.FLOORS.find(id)
		if floor_index >= 0:
			title = "第 %d 層・%s" % [floor_index + 1, title]
		_row(_map_list, title, detail, action, not here and not locked, _pick_map.bind(id))


func _pick_map(id: String) -> void:
	_close(_map_overlay)
	_go(id)


# --- field guide (bosses, monster book, quests) -------------------------------------------------------------

func _open_guide() -> void:
	_fill_guide()
	_open(_guide_overlay, bag_dim)


func _set_guide_tab(tab: String) -> void:
	_guide_tab = tab
	_fill_guide()


func _fill_guide() -> void:
	var list: VBoxContainer = _guide_overlay.get_node("%GuideRows")
	_clear(list)
	for tab in ["Boss", "Book", "Quests", "Help"]:
		(_guide_overlay.get_node("%" + tab) as Button).set_pressed_no_signal(tab.to_lower() == _guide_tab)
	var book := Journal.book(save)
	match _guide_tab:
		"boss":
			for map_id in Journal.BOSSES:
				var info: Array = Journal.BOSSES[map_id]
				var charge: int = int(book.charge.get(map_id, 0))
				var wins: int = int(book.wins.get(map_id, 0))
				var on_map: bool = save.map == map_id
				var alive_boss: bool = is_instance_valid(_boss_mob) and _boss_mob.alive
				var ready: bool = on_map and not alive_boss and Journal.can_summon_boss(save, map_id)
				var unlocked: bool = save.lv >= Sim.MAPS[map_id].min_lv
				var action := "戰鬥中" if (on_map and alive_boss) else ("召喚" if on_map else (
					"前往第 %d 層" % (BellCity.FLOORS.find(map_id) + 1) if unlocked else "Lv.%d 解鎖" % Sim.MAPS[map_id].min_lv))
				var cost := Journal.boss_summon_cost(save, map_id)
				var payment := "免費重試" if cost == 0 else "召喚 %d 充能" % cost
				_row(list, "%s（%s）" % [info[1], Sim.MAPS[map_id].name],
					"充能 %d / %d・%s・已擊敗 %d 次" % [charge, Journal.CHARGE, payment, wins],
					action, ready if on_map else unlocked, _summon_boss.bind(map_id) if on_map else _visit_floor.bind(map_id))
		"book":
			_row(list, "圖鑑總加成", "收集怪物卡提升最大 HP：+%d" % Journal.bonus_hp(save), "", false, func(): pass)
			for mob_id in Sim.MOBS:
				var kills: int = int(book.kills.get(mob_id, 0))
				var rank: int = int(book.cards.get(mob_id, 0))
				_row(list, "%s　Lv.%d" % [Sim.MOBS[mob_id].name, Sim.MOBS[mob_id].lv],
					"擊殺 %d・卡片 %d / %d" % [kills, rank, Journal.CARD_CAP], "", false, func(): pass)
		"quests":
			var chapter := _city.sync(book.wins)
			var next: String = "歸城" if chapter == BellCity.FLOORS.size() else Sim.MAPS[BellCity.FLOORS[chapter]].name
			_row(list, "浮城鐘記・" + next, BellCity.VOICES[chapter], "", false, func(): pass)
			for i in BellCity.FLOORS.size():
				var floor_id: String = BellCity.FLOORS[i]
				if book.wins.get(floor_id, 0):
					_row(list, "商隊遺跡・第 %d 層" % (i + 1), BellCity.TRACES[i], "", false, func(): pass)
			for qid in Journal.QUESTS:
				var q: Array = Journal.QUESTS[qid]
				var cur: int = int(book.quests.get(qid, 0))
				var done: bool = book.claimed.get(qid, false)
				var ready := Journal.quest_ready(save, qid)
				var action := "已領取" if done else ("領取" if ready else "進行中")
				_row(list, q[0], "進度 %d / %d・獎勵 %d 楓幣＋%s" % [cur, q[1], q[2], Sim.ITEMS[q[3]].name],
					action, ready, _claim_quest.bind(qid))
		"help":
			_fill_settings(list)


## A boss row off its floor is a way there: close the handbook and walk in.
func _visit_floor(map_id: String) -> void:
	_close(_guide_overlay)
	_go(map_id)


## The handbook's last page: the three player settings (kept in Prefs, not in the save), then the rules a new
## player would otherwise have to guess.
func _fill_settings(list: Container) -> void:
	var motion: Button = _row(list, "減少動態", "關閉鏡頭晃動、面板彈出與連擊跳動",
		"開" if Prefs.reduced_motion else "關", true, _toggle_reduced_motion).get_node("%Action")
	motion.theme_type_variation = &"ToggleButton"
	motion.toggle_mode = true
	motion.set_pressed_no_signal(Prefs.reduced_motion)
	_row(list, "音量", "目前 %d%%" % roundi(Prefs.volume * 100.0), "調整", true, _cycle_volume)
	_row(list, "字級", "目前：%s（整個介面等比放大）" % Prefs.ZOOM_NAMES[Prefs.text_size], "切換", true, _cycle_text_size)
	for line in HELP_LINES:
		_row(list, line[0], line[1], "", false, func(): pass)


func _toggle_reduced_motion() -> void:
	Prefs.reduced_motion = not Prefs.reduced_motion
	_rig.reduced_motion = Prefs.reduced_motion
	Prefs.save_file()
	_fill_guide()


func _cycle_volume() -> void:
	Prefs.volume = Prefs.VOLUMES[(Prefs.VOLUMES.find(Prefs.volume) + 1) % Prefs.VOLUMES.size()]
	Prefs.apply_volume()
	Prefs.save_file()
	_fill_guide()


func _cycle_text_size() -> void:
	Prefs.text_size = (Prefs.text_size + 1) % Prefs.ZOOMS.size()
	Prefs.save_file()
	_fit_ui_scale()
	_fill_guide()


func _summon_boss(map_id: String) -> void:
	if save.map != map_id or (is_instance_valid(_boss_mob) and _boss_mob.alive):
		return
	var before := save.duplicate(true)
	if not Journal.spend_boss_charge(save, map_id):
		return
	var info: Array = Journal.BOSSES[map_id]
	var mob := MOB_SCENE.instantiate()
	_mobs.add_child(mob)
	var width := float(_map.get_meta("width", 720.0))
	var spawn_x := clampf(_player.global_position.x + 80.0, 80.0, width - 80.0)
	mob.setup(info[0], Sim.MOBS[info[0]], Vector2(spawn_x, 214.0), true, info[1])
	mob.died.connect(_on_mob_died)
	_boss_mob = mob
	# Charge and retry eligibility are committed together with the encounter.  A
	# failed atomic write must not leave either a paid summon or a live boss behind.
	var save_error := write_save()
	if save_error != OK:
		mob.queue_free()
		_boss_mob = null
		save = before
		_refresh_hud()
		_fill_guide()
		_show_toast("存檔失敗，未召喚守層者")
		return
	if map_id == "trail":
		_begin_boss_control()
		_boss_skill_hits.clear()
		_boss_patterns.start(mob, _player)
	_close(_guide_overlay)
	_sfx.play(&"job")
	_show_toast("%s 出現了！" % info[1])
	_refresh_hud()


func _claim_quest(qid: String) -> void:
	var reward := Journal.claim_quest(save, qid)
	if reward.is_empty():
		return
	Sim.gain(save, {"kills": 0, "xp": 0, "job_xp": 0, "meso": reward.meso, "items": {reward.item: 1}, "gear": []})
	_sfx.play(&"levelup")
	_show_toast("領取委託獎勵：+%d 楓幣、%s" % [reward.meso, Sim.ITEMS[reward.item].name])
	UiAnim.burst(_toast)
	_fill_guide()
	_refresh_hud()
	write_save()


func _setup_dev_panel() -> void:
	if not DevPanel.available() or not is_instance_valid(_dev_panel):
		return
	_dev_panel.add_action("Hero", "等級 +1", func(): _dev_gain_levels(1))
	_dev_panel.add_action("Hero", "等級 +5", func(): _dev_gain_levels(5))
	_dev_panel.add_action("Hero", "楓幣 +100000", func():
		save.meso += 100000
		_refresh_hud()
		write_save())
	_dev_panel.add_action("Hero", "補滿紅藍水 +100", func():
		save.bag["potion"] = save.bag.get("potion", 0) + 100
		save.bag["blue_potion"] = save.bag.get("blue_potion", 0) + 100
		_refresh_hud()
		write_save())
	_dev_panel.add_action("Rewards", "掉落稀有裝備（光柱＋音效）", func(): _dev_drop_gear_showcase())
	_dev_panel.add_action("Rewards", "隨機掉落一件裝備", func(): _dev_drop_random_gear())
	_dev_panel.add_action("Rewards", "發放頂標星紋劍", func():
		var g := Sim.new_gear("star_sword")
		g.stat = Sim.gear_base("star_sword") + maxi(1, roundi(Sim.gear_base("star_sword") * Sim.DROP_SPREAD))
		save.gear.append(g)
		_show_toast("發放 %s" % _roll_text(g))
		write_save())
	_dev_panel.add_action("Rewards", "目前地圖首領充能 +100", func():
		if Journal.BOSSES.has(save.map):
			var b := Journal.book(save)
			b.charge[save.map] = mini(3 * Journal.CHARGE, int(b.charge.get(save.map, 0)) + Journal.CHARGE)
			_refresh_hud()
			write_save())
	_dev_panel.add_action("Run", "模擬離線 2 小時", func():
		var rep := Sim.settle(save, 7200.0, now())
		_dev_panel.close()
		_refresh_hud()
		_show_report(rep)
		write_save())
	_dev_panel.add_action("VFX", "輪播全部 18 個技能特效", func(): _dev_play_all_vfx())
	for item in VfxLib.CATALOG:
		var vid: String = item.id
		var label := "[%s] %s" % [item.role, item.name]
		_dev_panel.add_action("VFX", label, func(): _dev_play_vfx(vid, label))


func _dev_gain_levels(n: int) -> void:
	for i in n:
		Sim.gain(save, {"kills": 0, "xp": Sim.xp_to_next(save.lv), "job_xp": Sim.job_xp_to_next(save.job_lv), "meso": 0, "items": {}, "gear": []})
	save.hp = float(Sim.max_hp(save))
	save.mp = float(Sim.max_mp(save))
	_refresh_hud()
	write_save()


func _dev_drop_gear_showcase() -> void:
	var facing := -1.0 if _player.scale.x < 0.0 else 1.0
	var at := _player.position + Vector2(facing * 95.0, 0.0)
	var keys := ["steel_blade", "broad_sword", "star_sword"]
	var tiers := ["rare", "epic", "legendary"]
	var pieces := []
	var items := {}
	for i in tiers.size():
		var key := Sim._drop_key(save, keys[i])
		var g := Sim.new_gear(key, _rng, true)
		g.rarity = tiers[i]
		g.affixes = Rarity.roll_affixes(Sim.ITEMS[key].kind, int(Sim.ITEMS[key].get("req", 1)), tiers[i], _rng)
		g.trait = Rarity.roll_trait(_rng) if tiers[i] == "legendary" else ""
		pieces.append(g)
		items[key] = items.get(key, 0) + 1
	_dev_panel.close()
	_award_kill(at, {"kills": 0, "xp": 0, "job_xp": 0, "meso": 0, "items": items, "gear": pieces})


func _dev_drop_random_gear() -> void:
	var facing := -1.0 if _player.scale.x < 0.0 else 1.0
	var at := _player.position + Vector2(facing * 90.0, 0.0)
	var pool := ["iron_sword", "steel_blade", "broad_sword", "star_sword", "cloth_cap", "leather_armor", "iron_helm"]
	var key := Sim._drop_key(save, pool[_rng.randi_range(0, pool.size() - 1)])
	var g := Sim.new_gear(key, _rng, true)
	_dev_panel.close()
	_award_kill(at, {"kills": 0, "xp": 0, "job_xp": 0, "meso": 0, "items": {key: 1}, "gear": [g]})


func _probe_ground_y(x: float, ref_y: float) -> float:
	if not is_instance_valid(_player) or _player.get_world_2d() == null:
		return ref_y
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, ref_y - 20.0), Vector2(x, ref_y + 360.0), 3, [_player.get_rid()])
	var hit := _player.get_world_2d().direct_space_state.intersect_ray(query)
	return float(hit.position.y) if not hit.is_empty() else ref_y


func _dev_play_vfx(id: String, title: String) -> void:
	_dev_panel.close()
	var dir := -1.0 if _atk_left else 1.0
	if is_instance_valid(_skill_vfx):
		_skill_vfx.play_effect(id, _player.global_position, dir, 0.80)
	_sfx.play_impact(true, true, 6)
	_show_toast("特效：%s" % title, 1.3)


func _dev_play_all_vfx() -> void:
	_dev_panel.close()
	if _vfx_showcase_tween and _vfx_showcase_tween.is_valid():
		_vfx_showcase_tween.kill()
	_vfx_showcase_tween = create_tween()
	var dir := -1.0 if _atk_left else 1.0
	for item in VfxLib.CATALOG:
		var vid: String = item.id
		var title := "[%s] %s" % [item.role, item.name]
		_vfx_showcase_tween.tween_callback(func():
			if is_instance_valid(_skill_vfx):
				_skill_vfx.play_effect(vid, _player.global_position, dir, 0.80)
			_sfx.play_impact(true, true, 8)
			_show_toast("特效：%s" % title, 0.85))
		_vfx_showcase_tween.tween_interval(0.90)


func _open_skills() -> void:
	_fill_skills()
	_open(_skill_overlay, bag_dim)
	_skill_list.play()


func _fill_skills() -> void:
	_clear(_skill_list)
	_refresh_combo_slots()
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
			var move: Move = Sim.MOVES.skills[id]
			return sk.text % roundi(move.multiplier(lv) * 100.0) + "・MP %.1f" % move.mana_cost(lv)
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
	write_save()


func _combo_button(slot: int) -> Button:
	return _combo_slots.get_node("Actions/Slot%d" % (slot + 1))


func _refresh_combo_slots() -> void:
	for slot in Combo.STEP_COUNT:
		var id := Sim.combo_skill(save, slot)
		var name: String = Sim.SKILLS[id].name if id != "" else "普攻"
		if save.combo[slot] == Sim.MAIN_SLOT:
			name = "主攻（%s）" % name
		_combo_button(slot).text = "第 %d 段　%s" % [slot + 1, name]


## HUD skill slots mirror the combo chain: a placed skill shows its name, a plain-attack step stays dim.
func _refresh_skill_slots() -> void:
	for slot in _skill_slots.size():
		var id := Sim.combo_skill(save, slot)
		var label: String = Sim.SKILLS[id].name if id != "" else "普攻"
		_skill_slots[slot].text = label.insert(ceili(label.length() / 2.0), "\n") if label.length() > 3 else label
		_skill_slots[slot].modulate = Color.WHITE if id != "" else EMPTY_TINT
		_skill_slots[slot].tooltip_text = "第 %d 段：點一下施放" % (slot + 1) if id != "" else "第 %d 段：普攻。點一下到技能頁放入技能" % (slot + 1)


func _cycle_combo_slot(slot: int) -> void:
	var choices := Sim.combo_choices(save)
	save.combo[slot] = choices[(choices.find(save.combo[slot]) + 1) % choices.size()]
	_refresh_combo_slots()
	_refresh_hud()
	write_save()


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
	_row(_shop_list, "一鍵整備", "賣掉全部素材，再把紅水、藍水補到設定的數量", "再按一次" if _armed == "prep" else "整備", true, _prep)
	_row(_shop_list, "賣出全部素材", "素材只能賣錢；背包滿了就撿不到東西", "再按一次" if _armed == "sell" else "+%d" % materials, materials > 0, _sell_materials)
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
		var usable := Sim.usable_gear(save, key)
		var restriction := "需要 Lv.%d・" % item.req if locked else ""
		if not usable:
			restriction = "需要對應武器的職業・"
		_row(_shop_list, title, restriction + _item_text(key) + ("・商店貨固定數值" if Sim.is_gear(key) else ""),
			"%d 楓幣" % Sim.SHOP[i][2], usable and not locked and save.meso >= Sim.SHOP[i][2], _buy.bind(i))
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
	return Rarity.label_prefix(g) + Sim.ITEMS[g.id].name + (" +%d" % g.ups if g.ups > 0 else "")


func _shop_index(key: String) -> int:
	for i in Sim.SHOP.size():
		if Sim.SHOP[i][0] == key:
			return i
	return -1


## Sell every material, then restock both potions (spec §4.8).
func _prep() -> void:
	if not _confirm("prep", "再按一次：賣光全部素材，並把紅水、藍水補到目標數量"):
		return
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
	if not _confirm("sell", "再按一次：賣出全部素材"):
		return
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
	var affix_text := Rarity.format_affixes(_inspected_piece)
	var affix_line := "\n詞綴：%s" % affix_text if affix_text != "" else ""
	info.text = "%s・剩 %d 次強化・星塵 %d%s" % [_roll_text(_inspected_piece), _inspected_piece.slots, int(save.get("stardust", 0)), affix_line]
	var req: int = Sim.ITEMS[_inspected_piece.id].req
	var row := _row(_enhance_list, "裝備比較", compare, "穿戴" if save.lv >= req else "需要 Lv.%d" % req,
		save.lv >= req, _wear_inspected)
	var lock_button: Button = row.get_node("%Action2")
	lock_button.show()
	lock_button.text = "解除鎖定" if _inspected_piece.get("locked", false) else "鎖定防賣"
	lock_button.pressed.connect(_lock_inspected)
	if not _inspected_piece.get("locked", false):
		var y := Rarity.smelt_yield(_inspected_piece, Sim.ITEMS[_inspected_piece.id].sell)
		_row(_enhance_list, "熔煉分解", "獲得星塵 +%d、楓幣 +%d" % [y.stardust, y.meso], "熔煉", true, _smelt_inspected)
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
	var dust: int = int(save.get("stardust", 0))
	if dust > 0 or not any:
		var stat_label := "攻擊" if slot == "weapon" else "防禦"
		_row(_enhance_list, head, "星塵強化（持有 %d／需 %d）：必成 %s +%d" % [dust, Rarity.STARDUST_ENHANCE_COST, stat_label, Rarity.STARDUST_ENHANCE_PLUS],
			"星塵強化", g.slots > 0 and dust >= Rarity.STARDUST_ENHANCE_COST, _use_stardust_enhance.bind(g, spare))
	if not any:
		_row(_enhance_list, head, "沒有適用的卷軸（營地道具商有賣，怪物偶爾會掉）", "", false, func(): pass)


func _use_stardust_enhance(g: Dictionary, spare: bool) -> void:
	var slot: String = Sim.ITEMS[g.id].kind
	var index := _piece_index(g) if spare else -1
	if (spare and index < 0) or (not spare and not is_same(g, save.equip.get(slot))):
		_fill_enhance()
		return
	var result := Sim.stardust_enhance(save, slot, index)
	if result == "success":
		_sfx.play(&"levelup")
		_show_toast("星塵強化成功！%s" % _gear_name(g))
		UiAnim.burst(_toast)
		_flash_player(Color(1.4, 1.3, 0.8))
	else:
		_show_toast(result)
		return
	_fill_enhance()
	_enhance_list.play()
	_fill_bag()
	_refresh_hud()
	write_save()


func _smelt_inspected() -> void:
	var idx := _piece_index(_inspected_piece)
	if idx < 0:
		_fill_enhance()
		return
	var y := Sim.smelt_gear(save, idx)
	if y.is_empty():
		_show_toast("已鎖定，無法熔煉")
		return
	_sfx.play(&"coin")
	_show_toast("熔煉完成：星塵 +%d、楓幣 +%d" % [y.stardust, y.meso])
	_close(_enhance_overlay)
	_fill_bag()
	_refresh_hud()
	write_save()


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
	_reset_combat()
	_sfx.play(&"job")
	UiAnim.burst([_job_a, _job_b, %JobC][index])
	_show_toast("轉職成為%s！" % Sim.JOBS[save.job].name)
	_flash_player(Color(1.4, 1.3, 0.8))
	_fill_job()
	_refresh_hud()
	write_save()


# --- other UI ------------------------------------------------------------------------------------------------

func _on_auto_toggled(on: bool) -> void:
	# Give Space back to jumping after clicking the mode toggle.
	_auto_button.release_focus()
	if _boss_control_active:
		_auto_button.set_pressed_no_signal(_boss_restore_auto)
		return
	if in_town():
		_set_menu(false)
	auto = on
	_combo.buffered = false
	_player.drive = 0.0
	_engaged = null


func _open_bag() -> void:
	_fill_bag()
	_open(_bag_overlay, bag_dim)


func _fill_bag() -> void:
	var r := Sim.damage_range(save)
	var armor := Sim.armor(save)
	_bag_stats.text = "力量 %d　敏捷 %d　傷害 %d～%d　防禦 %d%s　擊殺 %d" % [save.str, save.dex, r.x, r.y, armor,
		"（每次受擊少 %.1f）" % (Sim.ARMOR_FACTOR * armor) if armor > 0 else "", save.kills]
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
	_bag_cap.text = "背包 %d / %d 格（星塵 %d；點裝備比較）" % [Sim.slots_used(save), save.bag_slots, int(save.get("stardust", 0))]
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
			if Sim.is_gear(key):
				var piece: Dictionary = _bag_cells[i][1]
				var r_tier: String = String(piece.get("rarity", "common"))
				slot.tooltip_text = _gear_name(piece)
				if r_tier != "common":
					slot.modulate = Color(Rarity.tier_info(r_tier).color)
				if piece.get("locked", false):
					count.text = "鎖"
					count.show()
				elif r_tier != "common":
					count.text = Rarity.tier_info(r_tier).name.left(1)
					count.show()
		else:
			slot.icon = null
			slot.modulate = Color.WHITE if i < save.bag_slots else Color(0.35, 0.35, 0.4, 0.6)
			slot.tooltip_text = "" if i < save.bag_slots else "未開放（營地道具商可擴充）"
			count.hide()
	_buy_button.text = "買 10 瓶紅藥水（%d 楓幣）" % (10 * Sim.POTION_PRICE)
	_potion_threshold.text = "低於 %d%% 血自動喝紅水" % save.potion_pct
	_overflow.set_pressed_no_signal(save.sell_overflow)
	_overflow.text = "滿格半價賣素材：%s" % ("開" if save.sell_overflow else "關")
	_auto_smelt_button.set_pressed_no_signal(save.get("auto_smelt", false))
	_auto_smelt_button.text = "自動熔煉白綠：%s" % ("開" if save.get("auto_smelt", false) else "關")
	_auto_blue.set_pressed_no_signal(save.auto_blue)
	_auto_blue.text = "自動藍水：%s" % ("開" if save.auto_blue else "關")
	var smeltable := Sim.smeltable_count(save)
	_smelt_button.disabled = smeltable == 0
	_smelt_button.text = "再按一次：熔煉 %d 件" % smeltable if _armed == "smelt" else "熔煉白綠 ×%d" % smeltable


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


func _toggle_auto_smelt() -> void:
	save.auto_smelt = not save.get("auto_smelt", false)
	_fill_bag()
	write_save()


## Bulk sales and smelting cannot be undone, so the first tap only arms the button (its label asks again) and
## says what will happen; the second tap within CONFIRM_SECONDS runs it. True on that second tap.
func _confirm(key: String, ask: String) -> bool:
	if _armed == key:
		_armed = ""
		return true
	_armed = key
	_show_toast(ask, CONFIRM_SECONDS)
	_refresh_armed()
	get_tree().create_timer(CONFIRM_SECONDS).timeout.connect(_disarm.bind(key))
	return false


func _disarm(key: String) -> void:
	if _armed == key:
		_armed = ""
		_refresh_armed()


func _refresh_armed() -> void:
	if _bag_overlay.visible:
		_fill_bag()
	if _shop_overlay.visible:
		_fill_shop()


func _smelt_common_uncommon() -> void:
	var count := Sim.smeltable_count(save)
	if count == 0:
		_show_toast("沒有可熔煉的白／綠裝備")
		return
	if not _confirm("smelt", "再按一次：熔煉 %d 件白／綠裝備（鎖定與穿著的不會動）" % count):
		return
	var res := Sim.smelt_common_uncommon(save)
	_sfx.play(&"coin")
	_show_toast("熔煉 %d 件裝備：星塵 +%d、楓幣 +%d" % [res.count, res.stardust, res.meso])
	UiAnim.burst(_smelt_button)
	_fill_bag()
	_refresh_hud()
	write_save()


func _on_auto_blue(on: bool) -> void:
	save.auto_blue = on
	_fill_bag()
	_refresh_hud()


func _show_report(r: Dictionary) -> void:
	var secs := int(r.seconds)
	var lines := ["離開了 %d 小時 %d 分" % [secs / 3600, secs / 60 % 60]]
	var away_in_town := in_town()
	%Highlights.visible = not away_in_town
	if away_in_town:
		lines.append("在營地休息，HP、MP 已回滿")
	else:
		lines.append("擊敗 %d 隻" % r.kills)
		_report_stat(%StatXp, r.xp, "+", "經驗")
		_report_stat(%StatMeso, r.meso, "+", "楓幣")
		if r.levels > 0:
			_report_stat(%StatLevel, r.levels, "+", "升到 Lv.%d" % save.lv, true)
		else:
			%StatLevel.get_node("%Value").text = "Lv.%d" % save.lv
			%StatLevel.get_node("%Caption").text = "目前等級"
	if r.levels > 0 and save.ap > 0:
		lines.append("有 %d 點 AP 待分配（能力）" % save.ap)
	if r.potions > 0 or r.get("blues", 0) > 0:
		lines.append("喝了 %d 瓶紅藥水、%d 瓶藍藥水" % [r.potions, r.get("blues", 0)])
	if r.get("sale_meso", 0) > 0:
		lines.append("其中 %d 楓幣來自滿格折售／自動熔煉" % r.sale_meso)
	if r.get("smelted", 0) > 0:
		lines.append("自動熔煉 %d 件白綠裝，獲得星塵 +%d" % [r.smelted, r.get("stardust", 0)])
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


## One of the report's big numbers: counts up from 0 unless motion is reduced; `pop` adds a burst (a level gained).
func _report_stat(stat: Control, value: int, prefix: String, caption: String, pop := false) -> void:
	var label: Label = stat.get_node("%Value")
	stat.get_node("%Caption").text = caption
	label.text = prefix + str(value)
	if _rig.reduced_motion:
		return
	if value > 0:
		create_tween().tween_method(func(v: float): label.text = prefix + str(roundi(v)), 0.0, float(value), 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if pop:
		UiAnim.burst(label)


func _claim_report() -> void:
	UiAnim.burst(_report_claim)
	_sfx.play(&"coin")
	_close(_report_overlay)


func _overlay_panel(overlay: Control) -> Control:
	return overlay.get_node("Panel") if overlay.has_node("Panel") else overlay.get_node("Center/Panel")


## Opens an overlay: dim fades in, the panel grows from its center (TRANS_BACK), children follow in order
## (ContainerTween on the panel's rows), with a lower-pitched open sound. UI standard §6.
func _open(overlay: Control, dim_alpha: float) -> void:
	_armed = ""
	_set_menu(false)
	_leave_talk()
	var dim: ColorRect = overlay.get_node("Dim")
	var panel := _overlay_panel(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.show()
	var entry := _report_claim if overlay == _report_overlay else _revive_button
	if overlay == _guide_overlay:
		entry = _guide_overlay.get_node("%Close")
	elif overlay != _death_overlay and overlay != _report_overlay:
		entry = get_node("%" + String(overlay.name).trim_suffix("Overlay") + "Close")
	if overlay == _shop_overlay or overlay == _map_overlay:
		var list: Container = _shop_list if overlay == _shop_overlay else _map_list
		for row in list.get_children():
			var action := row.get_node("%Action") as Button
			if action.visible and not action.disabled:
				entry = action
				break
	_push_focus(overlay,entry)
	UiAnim.enable(panel)
	_fit_panel(panel)
	panel.modulate.a = 1.0
	var t := _overlay_transition(overlay)
	t.tween_property(dim, "color:a", dim_alpha, open_time).from(0.0)
	t.tween_property(_numbers, "modulate:a", NUMBERS_BEHIND_PANEL, open_time)
	if _rig.reduced_motion:
		panel.offset_transform_scale = Vector2.ONE
	else:
		t.tween_property(panel, "offset_transform_scale", Vector2.ONE, open_time).from(Vector2.ZERO) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UiAnim.play_sfx(self, OPEN_SFX, 0.9)


## A phone's canvas is only 648 tall: a panel that needs more shrinks to fit instead of running off the screen.
func _fit_panel(panel: Control) -> void:
	var need := panel.get_combined_minimum_size()
	var room := get_viewport_rect().size - Vector2.ONE * PANEL_MARGIN * 2.0
	panel.pivot_offset = need / 2.0
	panel.scale = Vector2.ONE * minf(1.0, minf(room.x / need.x, room.y / need.y))


## Closes an overlay: shrinks to the center and fades; clicks pass through while it animates.
func _close(overlay: Control) -> void:
	_pop_focus(overlay)
	var dim: ColorRect = overlay.get_node("Dim")
	var panel := _overlay_panel(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := _overlay_transition(overlay)
	UiAnim.disappear(t, panel, close_time)
	t.tween_property(dim, "color:a", 0.0, close_time)
	if _focus_layers.is_empty():
		t.tween_property(_numbers, "modulate:a", 1.0, close_time)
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
	_hero.dress(save.job, save.equip.has("hat"))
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
	%BaseExp.max_value = need
	%HudJobExp.max_value = %JobXpBar.max_value
	%HudJobExp.value = save.job_xp
	%ExpLabel.text = "Base Lv.%d  %d%%　　Job Lv.%d  %d%%" % [save.lv, floori(100.0 * save.xp / need), save.job_lv, floori(%JobXpBar.ratio * 100)]
	%LevelBadge.text = "Lv.%d" % save.lv
	%JobName.text = Sim.JOBS[save.job].name
	if snap:
		_hp_bar.value = save.hp
		_mp_bar.value = save.mp
		_xp_bar.value = save.xp
		%BaseExp.value = save.xp
	_meso.text = "楓幣 %d" % save.meso
	%HudMeso.text = _meso.text
	_sync_controls()
	_refresh_skill_slots()
	_stats_button.text = "狀態" + (" +%d" % save.ap if save.ap > 0 else "")
	_skill_button.text = "技能" + (" +%d" % save.sp if save.sp > 0 else "")
	var can_advance := Sim.job_options(save).any(func(o): return o.ok)
	var guide_ready := Journal.can_summon_boss(save, save.map) or Journal.QUESTS.keys().any(func(q): return Journal.quest_ready(save, q))
	_guide_button.text = "手冊！" if guide_ready else "手冊"
	_show_potion_count(_potion_slot, "potion")
	_show_potion_count(_blue_slot, "blue_potion")
	var book := Journal.book(save)
	_city.sync(book.wins)
	_map_name.text = Sim.MAPS[save.map].name
	if in_town():
		_rate.text = "點選居民交談" + ("（可以轉職了）" if can_advance else "")
		return
	_map_name.text = "第 %d 層・%s" % [BellCity.FLOORS.find(save.map) + 1, Sim.MAPS[save.map].name]
	if is_instance_valid(_boss_mob) and _boss_mob.alive:
		_rate.text = _boss_mob.boss_name
	elif Journal.can_summon_boss(save, save.map):
		_rate.text = "手冊可召喚守層者"
	elif book.wins.get(save.map, 0):
		_rate.text = "鐘樓已點亮"
	else:
		var charge: int = book.charge.get(save.map, 0)
		_rate.text = "守層者充能 %d / %d" % [charge, Journal.CHARGE]
		if charge > 0:
			_hint("charge", "守層者充能：擊殺怪物累積，滿 %d 到手冊召喚守層者" % Journal.CHARGE)


## Teaches a word the first time it matters; what was shown is remembered in the save.
func _hint(key: String, text: String) -> void:
	var seen: Dictionary = save.get("hints", {})
	if seen.has(key):
		return
	seen[key] = true
	save["hints"] = seen
	_show_toast(text, 3.2)


## An empty slot dims itself (not its count, which turns red so the number still reads).
func _show_potion_count(slot: Button, key: String) -> void:
	var stock: int = save.bag.get(key, 0)
	var count: Label = slot.get_node("%Count")
	count.text = str(stock)
	if stock > 0:
		count.remove_theme_color_override("font_color")
	else:
		count.add_theme_color_override("font_color", EMPTY_COUNT)
	slot.self_modulate = Color.WHITE if stock > 0 else EMPTY_TINT


## "紅水 N／時" plus blue potions when skills burn them.
func _potion_rate(k: Dictionary) -> String:
	var text := "紅水 %d／時" % roundi(k.rate * k.hp_per_kill * 3600.0 / Sim.POTION_HEAL)
	if k.blue_per_kill > 0.0:
		text += "・藍水 %d／時" % roundi(k.rate * k.blue_per_kill * 3600.0)
	return text


func _icon(key: String) -> Texture2D:
	if key == "wood_sword":
		return preload("res://art/hd/wood_sword.png")
	if Sim.ITEMS[key].get("family", "") == "staff":
		return preload("res://assets/items/field_staff.svg")
	return load("res://assets/items/%s.png" % Sim.ITEMS[key].icon)


## Damage number stacked above the same monster for STACK_SECONDS, with diagonal cascade (spec §8).
func _pop_stacked(mob: Node2D, value: String, style: String, delay := 0.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var s: Array = _stacks.get(mob, [-INF, -1])
	var layer: int = s[1] + 1 if t - s[0] < STACK_SECONDS else 0
	_stacks[mob] = [t, layer]
	_pop(value, mob.position + Vector2(randf_range(-4.0, 4.0) + layer * 2.5, -38.0 - layer * STACK_STEP), style, delay)


func _pop(value: String, at: Vector2, style := "dmg", delay := 0.0) -> void:
	var n: Control
	while not _num_pool.is_empty():
		var cand: Variant = _num_pool.pop_back()
		if is_instance_valid(cand):
			n = cand
			break
	if n == null:
		n = NUMBER_SCENE.instantiate()
		_numbers.add_child(n)
	n.pop(value, at, style, delay, to_ui, _recycle_num)


func _recycle_num(n: Control) -> void:
	if is_instance_valid(n) and _num_pool.size() < 48:
		_num_pool.append(n)
	elif is_instance_valid(n):
		n.queue_free()


## World position (inside %World) -> UI canvas position.
func to_ui(world: Vector2) -> Vector2:
	if _world.size_2d_override_stretch and _world.size_2d_override != Vector2i.ZERO:
		var s := Vector2(_view.size) / Vector2(_world.size_2d_override)
		return _view.position + (_world.get_canvas_transform() * world) * s
	return _view.position + (_world.get_canvas_transform() * world) * _view.stretch_shrink


func _flash_player(color: Color) -> void:
	if _player.downed:
		return
	var t := create_tween()
	t.tween_property(_player_art, "modulate", color, 0.05)
	t.tween_property(_player_art, "modulate", Color.WHITE, 0.18)


## The slash arc: wider and warmer for a skill hit.
## Toast grows from its center, holds, fades (UI standard §1, §5, §7).
func _show_toast(text: String, hold := 1.4) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	UiAnim.enable(_toast)
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	if _rig.reduced_motion:
		_toast.offset_transform_scale = Vector2.ONE
	else:
		_toast_tween.tween_property(_toast, "offset_transform_scale", Vector2.ONE, 0.18).from(Vector2.ZERO) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(hold)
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
