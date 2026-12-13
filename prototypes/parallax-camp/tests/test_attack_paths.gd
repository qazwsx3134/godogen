extends "res://addons/proto_kit/test_kit.gd"
## Regression tests for the real manual cast queue and strike timeline.

const FIELD := preload("res://scenes/hunt_field.tscn")
const Sim := preload("res://scripts/idle_sim.gd")
const ContainerTween := preload("res://addons/proto_kit/ui_anim/container_tween.gd")
const START := Vector2(280, 214)

var _field: Node2D
var _player: CharacterBody2D
var _mob: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_open_field()
	_expect(not _field.get_node("%Level").is_visible_in_tree(), "level stays in character sheet")
	_expect(_field.get_node("%StatsOverlay").is_ancestor_of(_field.get_node("%JobXpBar")), "job progression in stats")
	_test_blade()
	_test_rendered_arc()
	_expect(Sim.advance(_field.save, "archer"), "fixture learns to use a bow")
	_test_arrow()
	_test_piercing()
	await _test_wall()
	_test_spell()
	_field.queue_free()
	await _frames(2)
	_finish("ATTACK PATHS L2")


func _open_field() -> void:
	_field = FIELD.instantiate()
	_field.save_path = "user://parallax_attack_paths_fixture.json"
	_field.get_node("%Sfx").voices = 0
	# The fixture ends within a few render frames. Silence the one-shot UI previews too.
	for container in _field.find_children("*", "Container", true, false):
		if container is ContainerTween:
			container.appear_sound = null
	root.add_child(_field)
	_field.set_physics_process(false)
	_field._on_auto_toggled(false)
	_field.save = Sim.new_save(51, 1000.0)
	_field.save.merge({"lv": 30, "str": 65, "dex": 20}, true)
	_field._rng.seed = 51
	_player = _field.get_node("%Player")
	_player.set_physics_process(false)
	_mob = _field.get_node("%Mobs").get_child(0)
	for mob in _field.get_node("%Mobs").get_children():
		mob.alive = mob == _mob
		mob.set_process(false)


func _place(offset: Vector2, face_left := false) -> void:
	_field._reset_combat()
	_player.respawn_at(START)
	_player.face(face_left)
	for mob in _field.get_node("%Mobs").get_children():
		mob.alive = mob == _mob
		mob.hp = 10000
	_mob.position = START + offset


func _cast() -> void:
	_field._manual_attack()
	_field._manual_play(0.0)


func _advance_to(frame: int) -> void:
	while _field._combo.move != null and _field._combo.frame < frame:
		_field._advance_attack()


func _test_blade() -> void:
	_place(Vector2(65, 0))
	_cast()
	_mob.position = START + Vector2(23, 0)
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(_mob.hp < 10000, "the sword hits a monster that enters its arc during wind-up")

	_place(Vector2(-3, 0))
	_cast()
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(not _field._atk_left and _mob.hp == 10000, "facing right keeps the swing off a monster behind the player")

	_place(Vector2(-23, 0), true)
	_cast()
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(_field._atk_left and _mob.hp < 10000, "the blade sector mirrors to the left")


func _test_arrow() -> void:
	_place(Vector2(68, 0))
	_cast()
	_advance_to(_field._combo.move.launch_frame + 1)
	_mob.position.y += 25
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(_mob.hp == 10000, "an arrow misses a monster that leaves the trajectory after launch")

	_place(Vector2(68, 0))
	_cast()
	_advance_to(_field._combo.move.launch_frame + 1)
	_player.position.x -= 65
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(_mob.hp < 10000, "an arrow can still hit on its flight path after the player moves away")


func _test_piercing() -> void:
	_place(Vector2(75, 0))
	_field.save.combo[0] = "piercing_arrow"
	_field.save.mp = 100.0
	var near: Node2D = _field.get_node("%Mobs").get_child(1)
	var below: Node2D = _field.get_node("%Mobs").get_child(2)
	near.position = START + Vector2(41, 0)
	near.alive = true
	below.position = START + Vector2(56, 27)
	below.alive = true
	_cast()
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(near.hp < 10000 and _mob.hp < 10000 and below.hp == 10000 and _field._combo_hits == 2,
		"piercing damages each of two aligned enemies once and leaves the enemy below the path alone")


func _test_wall() -> void:
	_place(Vector2(72, 0))
	_field.save.combo[0] = ""
	var wall := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(4, 50)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = START + Vector2(37, -22)
	_field.get_node("%World").add_child(wall)
	await physics_frame
	await physics_frame
	_cast()
	_advance_to(_field._combo.move.strike_frames[0])
	_expect(_mob.hp == 10000 and not _field.get_node("%CastEffect").get_node("%Flight").visible,
		"solid terrain stops the arrow before it reaches the enemy")
	wall.free()


func _test_spell() -> void:
	_field.save = Sim.new_save(59, 1000.0)
	_field.save.merge({"lv": 30, "str": 65, "dex": 20}, true)
	_expect(Sim.advance(_field.save, "mage") and Sim.advance(_field.save, "star_mage"), "fixture learns the two-pulse spell")
	_field.save.combo[0] = "starfall_burst"
	_field.save.mp = 100.0
	_place(Vector2(68, 0))
	_cast()
	_advance_to(_field._combo.move.strike_frames[0])
	var hp_after_first: int = _mob.hp
	var blast: Vector2 = _field._spell_center
	var newcomer: Node2D = _field.get_node("%Mobs").get_child(1)
	newcomer.position = blast + Vector2(12, 12)
	newcomer.alive = true
	_mob.position.x += 100.0
	_advance_to(_field._combo.move.strike_frames[1])
	var effect: Node2D = _field.get_node("%CastEffect").get_node("%Front")
	_expect(hp_after_first < 10000 and _mob.hp == hp_after_first and newcomer.hp < 10000 and effect.global_position.is_equal_approx(blast),
		"the second spell pulse stays at the impact point and checks who is inside at that time")

func _test_rendered_arc() -> void:
	_place(Vector2.ZERO)
	var fx: Node2D = _field._cast_fx
	var subjects: Array[Node] = [_mob]
	_mob.hurt_radius = 1
	var origin := Vector2(400,160)
	fx.blade(origin, 1, PI/2, 40, PI/4)
	_mob.global_position = origin - _mob.hurt_offset
	_expect(fx.blade_contacts(subjects).is_empty(), "hollow blade centre misses")
	_mob.global_position.y += 30
	_expect(fx.blade_contacts(subjects).size() == 1, "rotated blade hits away from hero")
	fx.get_node("%Front").global_position.x += 60
	_expect(fx.blade_contacts(subjects).is_empty(), "damage follows displaced artwork")
	_mob.global_position.x += 60
	_expect(fx.blade_contacts(subjects).size() == 1, "moved artwork hits at new location")
	fx.clear()
	_expect(fx.blade_contacts(subjects).is_empty(), "hidden blade cannot hit")
	_mob.hurt_radius = 12
