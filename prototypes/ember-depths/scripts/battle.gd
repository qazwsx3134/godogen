extends Node2D
## One floor of 百層浮城 as a route of rooms (Game.floor_map): clear a room and its doors open, one per room it
## leads to; walk into one to go on. Treasure rooms hold a chest, rest rooms a campfire; the last room is the
## floor boss. HP carries from room to room. HP 0 ends this life (Game.fall): the next one picks a legacy in
## town. Owns the hero, the enemies, the HUD wiring and the effect spawners that hero and enemies command.
## view3d.tscn draws it all in 3D when `view_3d` is on; the 2D shapes then hide and only effects stay 2D.

const CameraShake = preload("res://addons/proto_kit/camera_shake.gd")
const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")
const TELEGRAPH_SCENE: PackedScene = preload("res://scenes/telegraph.tscn")
const FLOAT_TEXT_SCENE: PackedScene = preload("res://scenes/float_text.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup.tscn")
const SHATTER_SCENE: PackedScene = preload("res://scenes/shatter.tscn")
const ITEM_CARD_SCENE: PackedScene = preload("res://scenes/item_card.tscn")
const DOOR_SCENE: PackedScene = preload("res://scenes/door.tscn")
const VIEW3D_SCENE: PackedScene = preload("res://scenes/view3d.tscn")
const View3D = preload("res://scripts/view3d.gd")
const START := Vector2(1000, 1200)  ## where the hero walks in, bottom centre of the room
const DOOR_Y: float = 45.0
const FEATURE_AT := Vector2(1000, 900)  ## chest / campfire: on the way in, clear of every layout's pillars
## Pillar layouts a room can take (unused pillars are parked off the map).
const LAYOUTS: Array = [
	[Vector2(500, 380), Vector2(1500, 380), Vector2(1000, 650), Vector2(500, 920), Vector2(1500, 920)],
	[Vector2(1000, 330), Vector2(600, 650), Vector2(1400, 650)],
	[Vector2(350, 330), Vector2(1650, 330), Vector2(350, 950), Vector2(1650, 950)],
	[Vector2(750, 500), Vector2(1250, 500), Vector2(750, 900), Vector2(1250, 900)],
	[],
]
const PARKED := Vector2(-600, -600)
static var view_3d: bool = true
## The camera looks below the hero so the hero sits above the thumb zone (stick and skill buttons).
const CAMERA_LEAD := Vector2(0, 60)

signal stage_finished(cleared: bool)
signal room_entered(type: String)
signal doors_opened(points: Array[Vector2])

var stage: int = 1
var route: Array = []
var at: Vector2i = Vector2i(-1, -1)  ## (row, room) on the route
var path: Array = []  ## rooms visited, as Vector2i
var room_type: String = ""
var feature: Area2D  ## the chest or campfire of this room, if any
var room_clear: bool = false
var loot: Array = []
var gold_gained: int = 0
var xp_gained: int = 0
var finished: bool = false
var boss: Node2D

var _shake := CameraShake.new()
var _skill_buttons: Array[Button] = []
var _moving: bool = false
var _view: Node3D

@onready var player: CharacterBody2D = %Player
@onready var _arena: ColorRect = %Arena
@onready var _enemies: Node2D = %Enemies
@onready var _projectiles: Node2D = %Projectiles
@onready var _telegraphs: Node2D = %Telegraphs
@onready var _effects: Node2D = %Effects
@onready var _camera: Camera2D = %Camera
@onready var _pad: Control = %Pad
@onready var _doors: Node2D = %Doors


func _ready() -> void:
	stage = Game.stage
	_apply_act_look()
	player.battle = self
	player.speed *= Game.speed_mult()
	player.apply_stats(Game.max_hp(), Game.attack(), Game.crit_chance(), true)
	if view_3d:
		_use_3d()
	player.hp_changed.connect(_on_hp_changed)
	player.died.connect(_on_player_died)
	_on_hp_changed(player.hp, player.max_hp)
	_shake.camera = _camera
	_camera.position = player.position + CAMERA_LEAD
	_camera.reset_smoothing()

	_skill_buttons.assign([%SkillSlot1, %SkillSlot2, %SkillSlot3])
	for i: int in _skill_buttons.size():
		_skill_buttons[i].pressed.connect(_cast_slot.bind(i))
		_skill_buttons[i].visible = i < Game.slots().size()
	%CrystalButton.pressed.connect(_use_crystal)
	%PauseButton.pressed.connect(_set_paused.bind(true))
	%ResumeButton.pressed.connect(_set_paused.bind(false))
	%RetreatButton.pressed.connect(_finish.bind(false))
	%TownButton.pressed.connect(_go_town)
	%NextButton.pressed.connect(_go_next)
	%ResultPanel.visible = false
	%PausePanel.visible = false
	%BossBox.visible = false
	_refresh_xp()
	route = Game.floor_map(Game.rng.randi())
	_banner("第 %d 層\n%s" % [stage, Game.floor_data(stage).name])
	_enter_room(0, 0)
	_add_dev_panel()


func _physics_process(_delta: float) -> void:
	player.move_input = Vector2.ZERO if _moving else _pad.vector


func _process(delta: float) -> void:
	_camera.position = player.position + CAMERA_LEAD
	_shake.step(delta)
	for i: int in mini(Game.slots().size(), _skill_buttons.size()):
		var id: String = Game.slots()[i]
		_skill_buttons[i].refresh(Game.SKILLS[id], player.cooldowns.get(id, 0.0), Game.skill_unlocked(id))
	%CrystalButton.text = "結晶 ×%d" % Game.crystals
	%CrystalButton.disabled = Game.crystals <= 0 or player.hp >= player.max_hp or player.dead
	if is_instance_valid(boss):
		%BossBar.value = boss.bar_fill() * 100.0
		%BossName.text = "%s　HP ×%d" % [boss.display_name, boss.bars_left()]


# --- rooms ------------------------------------------------------------------

func _enter_room(row: int, index: int) -> void:
	at = Vector2i(row, index)
	path.append(at)
	room_type = route[row][index].type
	room_clear = false
	for layer: Node in [_enemies, _projectiles, _telegraphs, _doors]:
		for child: Node in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	feature = null
	var layout: Array = LAYOUTS[0] if row == 0 else LAYOUTS[Game.rng.randi_range(0, LAYOUTS.size() - 1)]
	var pillars: Array[Node] = get_tree().get_nodes_in_group(&"pillar")
	for i: int in pillars.size():
		pillars[i].position = layout[i] if i < layout.size() else PARKED
	player.position = START
	player.velocity = Vector2.ZERO
	_camera.position = player.position + CAMERA_LEAD
	_camera.reset_smoothing()
	var info: Dictionary = Game.ROOMS[room_type]
	%StageLabel.text = "第 %d 層　%d/%d %s" % [stage, row + 1, route.size(), info.name]
	%RouteMap.show_route(route, at, path)
	if row > 0:
		_banner(info.name)
	match room_type:
		"treasure":
			feature = _place_door(FEATURE_AT, "寶箱", Color("c89a3a"))
			feature.entered.connect(_open_chest)
		"rest":
			feature = _place_door(FEATURE_AT, "營火", Color("e0703a"))
			feature.entered.connect(_rest)
	room_entered.emit(room_type)
	var plan: Array[String] = Game.room_plan(stage, room_type)
	if plan.is_empty():
		_open_doors()
		return
	for kind: String in plan:
		spawn_enemy(kind, _spawn_point())


func _place_door(where: Vector2, text: String, color: Color) -> Area2D:
	var door: Area2D = DOOR_SCENE.instantiate()
	door.position = where
	_doors.add_child(door)
	door.setup(text, color)
	if view_3d:
		door.get_node("%Look").visible = false
		door.get_node("%Label").scale.y = 1.0 / View3D.y_squash()
	return door


func _room_cleared(last_at: Vector2) -> void:
	room_clear = true
	if room_type == "boss":
		get_tree().create_timer(0.9, false).timeout.connect(_finish.bind(true))
		return
	if room_type == "elite":
		_drop(Game.roll_drop("elite", stage), last_at)
		_banner("精英擊破")
	_open_doors()


## One door per room this one leads to, spread along the top wall.
func _open_doors() -> void:
	var ahead: Array = route[at.x][at.y].next
	var points: Array[Vector2] = []
	for k: int in ahead.size():
		var where := Vector2(_arena.size.x * (k + 1) / (ahead.size() + 1), DOOR_Y)
		var next_type: String = route[at.x + 1][ahead[k]].type
		var door: Area2D = _place_door(where, Game.ROOMS[next_type].name, Color(0.35, 0.5, 0.75))
		door.entered.connect(_take_door.bind(ahead[k]))
		points.append(where)
	doors_opened.emit(points)


func _take_door(index: int) -> void:
	if _moving or finished:
		return
	_moving = true
	var fade: ColorRect = %Fade
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.25)
	tween.tween_callback(func() -> void:
		_enter_room(at.x + 1, index)
		_moving = false)  # the fade-in is only a look: a door touched during it must count
	tween.tween_property(fade, "modulate:a", 0.0, 0.25)


func _open_chest() -> void:
	var col: int = Game.kill_gold("brute", stage) * 2
	Game.gold += col
	gold_gained += col
	spawn_text(feature.position, "+%d 金幣" % col, Color(1, 0.85, 0.3), true)
	_drop(Game.roll_drop("chest", stage), feature.position)


func _rest() -> void:
	player.heal(player.max_hp * Game.REST_HEAL)
	spawn_ring(player.global_position, 80.0, Color(1.0, 0.6, 0.3, 0.9))
	spawn_text(player.global_position + Vector2(0, -60), "在營火旁休息", Color(1.0, 0.75, 0.5))


func enemy_list() -> Array[Node]:
	return _enemies.get_children().filter(func(e: Node) -> bool: return not e.is_queued_for_deletion())


func camera_center() -> Vector2:
	return _camera.get_screen_center_position()


func _use_3d() -> void:
	_view = VIEW3D_SCENE.instantiate()
	add_child(_view)
	_view.setup(self)
	_camera.zoom = Vector2(1.0, View3D.y_squash())
	for node: CanvasItem in [_arena, %FloorMarks, %WallLooks, player.get_node("%Body"), player.get_node("Shadow"), player.get_node("%Pointer")]:
		node.visible = false
	for pillar: Node in get_tree().get_nodes_in_group(&"pillar"):
		pillar.get_node("Look").visible = false
		pillar.get_node("Top").visible = false


func _spawn_point() -> Vector2:
	var area: Rect2 = Rect2(Vector2.ZERO, _arena.size).grow(-90.0)
	var best: Vector2 = area.get_center()
	for attempt: int in 30:
		var p: Vector2 = Vector2(Game.rng.randf_range(area.position.x, area.end.x), Game.rng.randf_range(area.position.y, area.end.y))
		var clear: bool = get_tree().get_nodes_in_group(&"pillar").all(
			func(pillar: Node2D) -> bool: return p.distance_to(pillar.position) > 110.0)
		if clear and p.distance_to(player.position) > 420.0:
			return p
		best = p
	return best


func spawn_enemy(kind: String, at: Vector2) -> Node2D:
	var enemy: Node2D = ENEMY_SCENE.instantiate()
	enemy.battle = self
	enemy.position = at
	_enemies.add_child(enemy)
	enemy.setup(kind, stage)
	enemy.died.connect(_on_enemy_died)
	enemy.scale = Vector2.ONE * 0.2
	create_tween().tween_property(enemy, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if view_3d:
		enemy.get_node("%Body").visible = false
		enemy.get_node("Shadow").visible = false
	if kind == "boss":
		boss = enemy
		%BossBox.visible = true
		_banner("守層 Boss\n%s" % enemy.display_name)
	return enemy


func _on_enemy_died(enemy: Node2D) -> void:
	spawn_text(enemy.global_position, "+%d 金幣" % enemy.gold, Color(1, 0.85, 0.3))
	_shatter(enemy.global_position, enemy.radius, enemy.get_node("%Body").color)
	Game.gold += enemy.gold
	gold_gained += enemy.gold
	xp_gained += enemy.xp
	var levels: int = Game.gain_xp(enemy.xp)
	if levels > 0:
		player.apply_stats(Game.max_hp(), Game.attack(), Game.crit_chance(), true)
		spawn_ring(player.global_position, 90.0, Color(1, 0.9, 0.4, 0.9))
		_banner("升級！Lv %d\n%s星點 +%d" % [Game.level, Game.weapon().name, levels])
	_refresh_xp()
	_drop(Game.roll_drop(enemy.kind, stage), enemy.global_position)
	if enemy == boss:
		%BossBox.visible = false
		shake(0.8)
		var la: Dictionary = Game.take_la_item(stage)
		if not la.is_empty():
			_drop(la, enemy.global_position)
			_banner("終擊獎勵\n%s" % la.name)
	if not room_clear and enemy_list().all(func(e: Node) -> bool: return e == enemy):
		_room_cleared(enemy.global_position)


func _drop(item: Dictionary, at: Vector2) -> void:
	if item.is_empty():
		return
	Game.add_item(item)
	loot.append(item)
	var gem: Node2D = PICKUP_SCENE.instantiate()
	_effects.add_child(gem)
	gem.launch(at, Game.RARITY_COLORS[item.rarity], player)


func _on_player_died() -> void:
	_shatter(player.global_position, player.radius, Color("7fc8ff"))
	get_tree().create_timer(1.0, false).timeout.connect(_finish.bind(false))


func _cast_slot(index: int) -> void:
	if index < Game.slots().size():
		player.cast(Game.slots()[index])


func _use_crystal() -> void:
	if Game.crystals <= 0 or player.dead:
		return
	Game.crystals -= 1
	player.heal(player.max_hp * 0.5)
	spawn_ring(player.global_position, 70.0, Color(1.0, 0.5, 0.8, 0.9))
	spawn_text(player.global_position + Vector2(0, -50), "回復結晶", Color(1.0, 0.6, 0.85))


func boss_rage(enemy: Node2D) -> void:
	_banner("最後一條血條！\n%s 狂暴化" % enemy.display_name)
	spawn_ring(enemy.global_position, enemy.radius * 2.5, Color(1, 0.3, 0.2, 0.9))
	shake(0.6)


func _apply_act_look() -> void:
	var colors: Array = Game.act(stage).colors
	_arena.color = Color(colors[0])
	for pillar: Node in get_tree().get_nodes_in_group(&"pillar"):
		pillar.get_node("Look").color = Color(colors[1])
		pillar.get_node("Top").color = Color(colors[2])


func _shatter(at: Vector2, size: float, color: Color) -> void:
	var shards: Node2D = SHATTER_SCENE.instantiate()
	_effects.add_child(shards)
	shards.burst(at, size, color)


func _finish(cleared: bool) -> void:
	if finished:
		return
	finished = true
	get_tree().paused = false
	%PausePanel.visible = false
	var fallen: bool = not cleared and player.dead
	var life: String = "第 %d 代攀登者　Lv %d" % [Game.generation, Game.level]
	if cleared:
		Game.complete_stage(stage)
	if fallen:
		Game.fall(stage)
	else:
		Game.save_game()
	_pad.release()
	_pad.visible = false
	%Skills.visible = false
	%BossBox.visible = false
	%CrystalButton.visible = false
	if cleared:
		%ResultTitle.text = "百層浮城　完全攻略！" if stage >= Game.MAX_FLOOR else "第 %d 層　攻略完成！" % stage
		%ResultText.text = "經驗 +%d　金幣 +%d　裝備 %d 件\n第 %d 層轉移門已開啟" % [xp_gained, gold_gained, loot.size(), Game.stage_max]
	elif fallen:
		%ResultTitle.text = "HP 歸零"
		%ResultText.text = "%s倒在第 %d 層，名字已刻上英魂碑。\n下一代攀登者將在黎明之城甦醒，並繼承一項傳承。" % [life, stage]
	else:
		%ResultTitle.text = "撤退"
		%ResultText.text = "經驗 +%d　金幣 +%d　裝備 %d 件\n（收穫都已帶回主城，本層路線重置）" % [xp_gained, gold_gained, loot.size()]
	%TownButton.text = "重生" if fallen else "回主城"
	%NextButton.text = "下一層" if cleared else "再次挑戰"
	%NextButton.visible = not fallen and not (cleared and stage >= Game.MAX_FLOOR)
	for item: Dictionary in ([] if fallen else loot):
		var card: Control = ITEM_CARD_SCENE.instantiate()
		%LootGrid.add_child(card)
		card.show_item(item)
		card.disabled = true
	%ResultPanel.visible = true
	stage_finished.emit(cleared)


func _set_paused(paused: bool) -> void:
	if finished:
		return
	_pad.release()
	get_tree().paused = paused
	%PausePanel.visible = paused


func _go_town() -> void:
	get_tree().change_scene_to_file("res://scenes/hub.tscn")


func _go_next() -> void:
	get_tree().reload_current_scene()


# --- HUD --------------------------------------------------------------------

func _on_hp_changed(hp: float, max_hp: float) -> void:
	%HpBar.value = hp / max_hp * 100.0
	%HpText.text = "%d / %d" % [ceili(hp), int(max_hp)]


func _refresh_xp() -> void:
	%LevelLabel.text = "Lv %d" % Game.level
	%XpBar.value = float(Game.xp) / Game.xp_to_next() * 100.0


func _banner(text: String) -> void:
	var banner: Label = %Banner
	banner.text = text
	banner.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(0.9)
	tween.tween_property(banner, "modulate:a", 0.0, 0.4)


# --- commands for hero and enemies -------------------------------------------

func enemies_near(at: Vector2, reach: float) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for enemy: Node2D in _enemies.get_children():
		if not enemy.is_queued_for_deletion() and at.distance_to(enemy.global_position) <= reach + enemy.radius:
			found.append(enemy)
	return found


func nearest_enemy(at: Vector2, reach: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for enemy: Node2D in enemies_near(at, reach):
		var d: float = at.distance_to(enemy.global_position) - enemy.radius
		if d < best_d:
			best_d = d
			best = enemy
	return best


func damage_enemy(enemy: Node2D, amount: float, crit: bool, dir: Vector2, knock: float = 1.0) -> void:
	var dealt: float = amount * (2.0 if crit else 1.0) * Game.rng.randf_range(0.9, 1.1)
	if enemy.kind == "boss":
		dealt *= 1.0 + Game.stat("boss_dmg") / 100.0
	knock *= 1.0 + Game.stat("knock") / 100.0
	var leech: float = Game.stat("leech")
	if leech > 0.0:
		player.heal(dealt * leech / 100.0)
	spawn_text(enemy.global_position + Vector2(0, -enemy.radius), str(int(dealt)) + ("!" if crit else ""),
		Color(1, 0.8, 0.2) if crit else Color.WHITE, crit)
	enemy.hit(dealt, dir, knock)
	shake(0.12 if crit else 0.06)


func spawn_projectile(at: Vector2, velocity: Vector2, damage: float, radius: float, color: Color) -> void:
	var shot: Node2D = PROJECTILE_SCENE.instantiate()
	shot.battle = self
	_projectiles.add_child(shot)
	shot.setup(at, velocity, damage, radius, color)


func spawn_telegraph(at: Vector2, area: float, duration: float) -> Node2D:
	var tele: Node2D = TELEGRAPH_SCENE.instantiate()
	tele.position = at
	tele.area = area
	tele.duration = duration
	_telegraphs.add_child(tele)
	return tele


func spawn_telegraph_line(at: Vector2, dir: Vector2, length: float, width: float, duration: float) -> Node2D:
	var tele: Node2D = spawn_telegraph(at, width, duration)
	tele.length = length
	tele.rotation = dir.angle()
	return tele


func spawn_ring(at: Vector2, area: float, color: Color) -> void:
	var ring: Node2D = spawn_telegraph(at, area, 0.3)
	ring.flash = true
	ring.color = color


func spawn_text(at: Vector2, text: String, color: Color, big: bool = false) -> void:
	var label: Node2D = FLOAT_TEXT_SCENE.instantiate()
	_effects.add_child(label)
	label.show_text(at, text, color, big)
	if view_3d:
		label.scale.y /= View3D.y_squash()


func shake(amount: float) -> void:
	_shake.add_trauma(amount, 0.6)


func _add_dev_panel() -> void:
	if not DevPanel.available():
		return
	var panel: DevPanel = (load("res://addons/godot_dev_panel/dev_panel.tscn") as PackedScene).instantiate()
	add_child(panel)
	panel.opened.connect(_pad.release)
	panel.bind_toggle("Hero", "無敵", player, &"god_mode")
	panel.bind_number("Hero", "移動速度", player, &"speed", 100, 600, 10)
	panel.bind_number("Hero", "普攻間隔", player, &"attack_interval", 0.1, 1.5, 0.05)
	panel.add_action("Hero", "熟練度 +100", func() -> void: Game.proficiency[Game.weapon_type()] = mini(Game.prof() + 100, Game.MAX_PROFICIENCY))
	panel.add_action("Enemies", "清除本房", func() -> void:
		for enemy: Node2D in enemies_near(player.position, 99999.0):
			enemy.hit(enemy.hp + 1.0, Vector2.ZERO))
	panel.add_readout("Debug View", "存活敵人", func() -> int: return _enemies.get_child_count())
