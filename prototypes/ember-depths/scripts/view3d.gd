extends Node3D
## 3D picture of the 2D battle. The simulation stays 2D (1 px = 1 cm, 2D y = 3D z). An orthographic camera tilted
## TILT_DEG looks at the ground point under the 2D camera, and the 2D camera squashes its y by y_squash(), so
## whatever is still drawn in 2D (telegraphs, slashes, projectiles, numbers, labels) lands on the same ground
## point. Bodies, walls, pillars and props are Kenney models (assets/models, CC0). Nothing here changes the battle.

const PX_PER_M: float = 100.0
const TILT_DEG: float = 38.0  ## low, side-on view (user 2026-12-18)
const MODEL_HEIGHT_M: float = 0.8  ## Kenney minis at scale 1
const BODY_SCALE: float = 1.4  ## models drawn larger than their 2D bodies so they read on a phone
const MOB_ROLES: Array[String] = ["slime", "archer", "brute", "boss"]
const TEXTURES: String = "res://assets/models/textures/%s.png"
## Each act's look: floor texture, the actor scene (scenes/actors/mob_*.tscn) for slime / archer / brute / boss,
## and decor scattered along the side walls [model under assets/models, scale].
const THEMES: Array = [
	{"floor": "floor_ground_grass", "mobs": ["zombie", "archer", "orc", "orc"],
		"decor": [["mini-forest/tree", 2.6], ["mini-forest/plant", 2.2], ["mini-forest/rocks-low", 2.0]]},
	{"floor": "floor_ground_dirt", "mobs": ["worker", "raider", "robot", "robot"],
		"decor": [["mini-dungeon/wood-support", 2.2], ["mini-dungeon/rocks", 2.0], ["mini-dungeon/barrel", 1.8]]},
	{"floor": "floor_tiles_blue_small", "mobs": ["sailor", "soldier", "knight", "knight"],
		"decor": [["mini-dungeon/pot", 2.0], ["mini-dungeon/barrel", 1.8], ["mini-dungeon/banner", 2.0]]},
	{"floor": "floor_ground_dirt", "mobs": ["zombie", "archer", "orc", "orc"],
		"decor": [["mini-forest/tree-high", 2.4], ["mini-forest/rocks-low", 2.0], ["mini-dungeon/stones", 2.0]]},
	{"floor": "floor_stone", "mobs": ["zombie", "soldier", "orc", "orc"],
		"decor": [["mini-forest/rocks-high", 2.2], ["mini-dungeon/stones", 2.0]]},
	{"floor": "floor_tiles_sand_small", "mobs": ["raider", "archer", "robot", "robot"],
		"decor": [["mini-dungeon/pot", 2.0], ["mini-dungeon/stones", 2.0], ["mini-forest/rocks-low", 2.0]]},
	{"floor": "floor_stone_pattern_small", "mobs": ["robot", "alien", "knight", "robot"],
		"decor": [["mini-dungeon/banner", 2.0], ["mini-dungeon/barrel", 1.8]]},
	{"floor": "floor_tiles_tan_small_damaged", "mobs": ["alien", "mystic", "knight", "alien"],
		"decor": [["mini-dungeon/pot", 2.0], ["mini-dungeon/banner", 2.0]]},
	{"floor": "floor_stone_pattern", "mobs": ["zombie", "soldier", "orc", "knight"],
		"decor": [["mini-dungeon/banner", 2.0], ["mini-dungeon/barrel", 1.8], ["mini-dungeon/wood-support", 2.2]]},
	{"floor": "floor_tiles_tan_large", "mobs": ["human", "soldier", "knight", "human"],
		"decor": [["mini-dungeon/banner", 2.0], ["mini-forest/plant", 2.2]]},
]
const DECOR_COUNT: int = 12
const TRAP: PackedScene = preload("res://assets/models/mini-dungeon/trap.glb")
const SWORD: PackedScene = preload("res://assets/models/mini-characters/weapon-sword.glb")
## How the hero holds each weapon type: [[bone, size], ...].
const GRIPS: Dictionary = {"sword": [["arm-right", 1.0]], "blades": [["arm-right", 0.75], ["arm-left", 0.75]],
	"great": [["arm-right", 1.9]]}
const GATE: PackedScene = preload("res://assets/models/mini-dungeon/gate.glb")
const PROPS: Dictionary = {
	"treasure": preload("res://assets/models/mini-dungeon/chest.glb"),
	"rest": preload("res://assets/models/survival/campfire-pit.glb"),
}

@export var prop_scale: Dictionary = {"treasure": 1.6, "rest": 3.0}
@export var gate_scale: float = 1.7

var battle: Node2D
var theme: Dictionary
var _mob_scenes: Dictionary = {}  ## role -> PackedScene for this act
var _mob_tint: Color
var _traps: Array[Node3D] = []
var _mobs: Dictionary = {}  ## enemy instance id -> {enemy, actor, strikes, raging}
var _hero_strikes: int = 0
var _hero_dead: bool = false

@onready var _camera: Camera3D = %Camera3D
@onready var _hero: Node3D = %Hero
@onready var _actors: Node3D = %Actors
@onready var _props: Node3D = %Props
@onready var _pillars: Node3D = %Pillars3D
@onready var _floor: MeshInstance3D = %Floor


static func y_squash() -> float:
	return sin(deg_to_rad(TILT_DEG))


static func to_3d(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) / PX_PER_M


## How far up a body's HP bar sits, in squashed 2D px, above a model of this scale.
static func lift_px(model_scale: float) -> float:
	return MODEL_HEIGHT_M * model_scale * PX_PER_M * cos(deg_to_rad(TILT_DEG)) / y_squash()


func setup(new_battle: Node2D) -> void:
	battle = new_battle
	_camera.rotation_degrees.x = -TILT_DEG
	var colors: Array = Game.act(battle.stage).colors
	theme = THEMES[int(Game.floor_data(battle.stage).act)]
	for i: int in MOB_ROLES.size():
		_mob_scenes[MOB_ROLES[i]] = load("res://scenes/actors/mob_%s.tscn" % theme.mobs[i])
	_mob_tint = Color.WHITE.lerp(Color(colors[2]).lerp(Color.WHITE, 0.65), 0.5)  # half strength: foes keep their own colours against the act colour
	var mat := _floor.get_active_material(0).duplicate() as StandardMaterial3D
	mat.albedo_texture = load(TEXTURES % theme.floor)
	mat.albedo_color = Color(colors[1]).lerp(Color.WHITE, 0.6)
	_floor.material_override = mat
	_tint_all(%Walls, Color(colors[1]).lightened(0.35))
	_tint_all(_pillars, Color(colors[2]).lightened(0.45))
	_hero.scale = Vector3.ONE * BODY_SCALE
	for grip: Array in GRIPS[Game.weapon_type()]:
		_hero.hold(SWORD, grip[0], grip[1])
	battle.room_entered.connect(_on_room_entered)
	battle.doors_opened.connect(_on_doors_opened)
	battle.traps_placed.connect(_on_traps_placed)
	battle.trap_fired.connect(func(i: int) -> void:
		if i < _traps.size():
			_traps[i].find_children("*", "AnimationPlayer", true, false)[0].play(&"show-hide"))


## One shared material over every Kenney mesh under `root`: the palette texture times the act colour.
func _tint_all(root: Node, color: Color) -> void:
	var shared: StandardMaterial3D
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if shared == null:
			shared = mi.get_active_material(0).duplicate()
			shared.albedo_color = color
		mi.material_override = shared


func _process(delta: float) -> void:
	if battle == null:
		return
	_camera.position = to_3d(battle.camera_center()) + _camera.basis.z * 40.0
	var player: CharacterBody2D = battle.player
	_hero.step(delta, to_3d(player.position), player.facing, player.velocity.length() > 20.0)
	if player.strikes != _hero_strikes:
		_hero_strikes = player.strikes
		_hero.strike()
	if player.dead and not _hero_dead:
		_hero_dead = true
		_hero.die()
	_sync_mobs(delta)


func _sync_mobs(delta: float) -> void:
	for enemy: Node2D in battle.enemy_list():
		var id: int = enemy.get_instance_id()
		if not _mobs.has(id):
			_add_mob(id, enemy)
	for id: int in _mobs.keys():
		var entry: Dictionary = _mobs[id]
		var enemy: Variant = entry.enemy  # untyped: may be freed (LESSONS: typed vars check on assignment)
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			entry.actor.queue_free()
			_mobs.erase(id)
			continue
		var actor: Node3D = entry.actor
		var vel: Vector2 = enemy.velocity
		actor.step(delta, to_3d(enemy.position), vel if vel.length() > 5.0 else Vector2.ZERO, vel.length() > 20.0)
		if enemy.strikes != entry.strikes:
			entry.strikes = enemy.strikes
			actor.strike()
		if enemy.raging and not entry.raging:
			entry.raging = true
			actor.tint(Color(enemy.get_node("%Body").color).lightened(0.35))


func _add_mob(id: int, enemy: Node2D) -> void:
	var actor: Node3D = _mob_scenes[enemy.kind].instantiate()
	var model_scale: float = enemy.radius / 19.0 * BODY_SCALE
	_actors.add_child(actor)
	actor.scale = Vector3.ONE * model_scale
	if enemy.kind == "boss":
		actor.tint(Color(enemy.get_node("%Body").color))
	else:
		actor.tint(_mob_tint)
	var bar: Control = enemy.get_node("%HpBar")
	bar.position.y = -lift_px(model_scale) - 12.0
	_mobs[id] = {"enemy": enemy, "actor": actor, "strikes": enemy.strikes, "raging": false}


func _on_room_entered(_type: String) -> void:
	for child: Node in _props.get_children():
		child.queue_free()
	var pillars_2d: Array[Node] = battle.get_tree().get_nodes_in_group(&"pillar")
	for i: int in _pillars.get_child_count():
		var p3: Node3D = _pillars.get_child(i)
		var p2: Node2D = pillars_2d[i]
		p3.visible = p2.position.x >= 0.0
		p3.position = to_3d(p2.position)
	_scatter_decor()
	if battle.feature and PROPS.has(battle.room_type):
		var prop: Node3D = PROPS[battle.room_type].instantiate()
		_props.add_child(prop)
		prop.position = to_3d(battle.feature.position)
		prop.scale = Vector3.ONE * prop_scale[battle.room_type]


## Act decor along the side walls, where nobody fights (purely visual: no 2D body). Seeded per room so a room
## keeps its look while you are in it.
func _scatter_decor() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([battle.stage, battle.at, battle.path.size()])
	var arena: Vector2 = battle.get_node("%Arena").size
	for i: int in DECOR_COUNT:
		var pick: Array = theme.decor[dice.randi_range(0, theme.decor.size() - 1)]
		var model: Node3D = load("res://assets/models/%s.glb" % pick[0]).instantiate()
		_props.add_child(model)
		var x: float = dice.randf_range(50.0, 170.0)
		var at := Vector2(x if i % 2 == 0 else arena.x - x, dice.randf_range(200.0, arena.y - 120.0))
		model.position = to_3d(at)
		model.rotation.y = dice.randf() * TAU
		model.scale = Vector3.ONE * pick[1] * dice.randf_range(0.85, 1.15)


func _on_traps_placed(points: Array[Vector2]) -> void:
	_traps.clear()
	for at: Vector2 in points:
		var trap: Node3D = TRAP.instantiate()
		_props.add_child(trap)
		trap.position = to_3d(at)
		trap.scale = Vector3.ONE * 1.8
		_traps.append(trap)


func _on_doors_opened(points: Array[Vector2]) -> void:
	for at: Vector2 in points:
		var gate: Node3D = GATE.instantiate()
		_props.add_child(gate)
		gate.position = to_3d(at) + Vector3(0, 0, -0.15)
		gate.scale = Vector3.ONE * gate_scale
		var anim: AnimationPlayer = gate.find_children("*", "AnimationPlayer", true, false)[0]
		anim.play(&"open")
