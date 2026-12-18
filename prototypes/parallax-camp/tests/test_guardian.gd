extends "res://tests/field_test_kit.gd"
## L2: first-trail guardian practice rules, pattern contacts, persistence and mode restoration.
## godot --headless --fixed-fps 60 -s res://tests/test_guardian.gd

const Hunt := preload("res://scripts/hunt_field.gd")
const FIELD := preload("res://scenes/hunt_field.tscn")
const Journal := preload("res://scripts/sim/field_journal.gd")
const Sim := preload("res://scripts/idle_sim.gd")
const SAVE := "user://test_guardian.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_journal_rules()
	_test_guardian_balance()
	await _test_live_guardian()
	await _drain_ui_audio()
	_finish("GUARDIAN L2")


func _test_guardian_balance() -> void:
	var save := Sim.new_save(17, 2000000000.0)
	save.lv = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var survived := 0
	for trial in 100:
		var hp := float(Sim.max_hp(save))
		for hit in 12:
			var kind := &"ground_wave" if hit % 2 == 0 else &"impact_zone"
			hp -= Hunt.guardian_damage(save, "blue_snail", rng, kind)
			if hp <= 0:
				break
			survived += 1
			hp += Sim.regen(save) * 1.65
	print("Lv.2 mean hits survived: ", survived / 100.0)
	_expect(survived >= 400 and survived <= 500, "level two survives four to five hits on average without potions")


func _test_journal_rules() -> void:
	var s := Sim.new_save(17, 2000000000.0)
	var b := Journal.book(s)
	b.charge.trail = 99
	_expect(not Journal.can_summon_boss(s, "trail") and Journal.boss_summon_cost(s, "trail") == Journal.CHARGE,
		"99 charge cannot summon the first trail guardian")
	b.charge.trail = 200
	_expect(Journal.spend_boss_charge(s, "trail") and b.charge.trail == 100 and b.trail_retry,
		"first trail summon pays 100 and opens the persistent retry right")
	_expect(Journal.can_summon_boss(s, "trail") and Journal.boss_summon_cost(s, "trail") == 0,
		"trail retry is free before the first victory")
	_expect(Journal.spend_boss_charge(s, "trail") and b.charge.trail == 100,
		"free trail retry preserves any remaining charge")
	var win := Journal.record_boss_win(s, "trail")
	_expect(win.first and not b.trail_retry and Journal.boss_summon_cost(s, "trail") == Journal.CHARGE,
		"first trail victory clears the retry right")
	b.charge.trail = 0
	_expect(not Journal.can_summon_boss(s, "trail"), "a won trail guardian still needs new charge")

	var other := Sim.new_save(19, 0.0)
	var other_book := Journal.book(other)
	other_book.charge.ridge = 200
	_expect(Journal.spend_boss_charge(other, "ridge") and other_book.charge.ridge == 100,
		"other floor bosses charge the first summon")
	_expect(Journal.spend_boss_charge(other, "ridge") and other_book.charge.ridge == 0,
		"other floor bosses charge every retry")
	_expect(not Journal.spend_boss_charge(other, "ridge"), "other floor bosses reject an empty retry")

	var old := Sim.new_save(23, 0.0)
	old.erase("journal")
	_expect(Sim.migrate(old) and not Journal.book(old).trail_retry,
		"old saves receive a false trail retry flag")
	var stale := Sim.new_save(29, 0.0)
	var stale_book := Journal.book(stale)
	stale_book.trail_retry = true
	stale_book.wins.trail = 1
	stale_book.charge.trail = 0
	_expect(not Journal.can_summon_boss(stale, "trail"), "an existing trail win overrides a stale retry flag")


func _spawn_field() -> Node2D:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var field: Node2D = FIELD.instantiate()
	field.save_path = SAVE
	field.fixed_now = 2000000000.0
	field.get_node("%Sfx").set("voices", 0)
	root.add_child(field)
	return field


func _test_live_guardian() -> void:
	var field := _spawn_field()
	await _frames(4)
	field._on_auto_toggled(false)
	var b := Journal.book(field.save)
	b.charge.trail = Journal.CHARGE
	field._summon_boss("trail")
	await _frames(3)
	var boss: Node2D = field._boss_mob
	_expect(not field._attack_button.visible and field._auto_button.disabled, "guardian leaves only movement and jump active")
	_expect(is_instance_valid(boss) and field._boss_control_active and not field.auto and field.get_node("%ManualControls").visible,
		"manual entry keeps movement controls during the guardian")
	_expect(b.charge.trail == 0 and b.trail_retry, "live summon commits the paid charge and retry flag")
	var count_before := field.get_node("%Mobs").get_child_count()
	field._summon_boss("trail")
	_expect(field.get_node("%Mobs").get_child_count() == count_before, "double summon does not create a second guardian")

	# Leave and return before winning: the retry remains free across map load.
	field._go("town")
	field._go("trail")
	await _frames(4)
	_expect(Journal.book(field.save).trail_retry and Journal.boss_summon_cost(field.save, "trail") == 0,
		"leaving the field preserves the free retry")
	# Reload the whole HuntField from the same save, not just the map node.
	field.queue_free()
	await _frames(3)
	field = FIELD.instantiate()
	field.save_path = SAVE
	field.fixed_now = 2000000000.0
	field.get_node("%Sfx").set("voices", 0)
	root.add_child(field)
	await _frames(4)
	_expect(Journal.book(field.save).trail_retry and Journal.boss_summon_cost(field.save, "trail") == 0,
		"reloading the field preserves the free retry with zero charge")
	field._on_auto_toggled(false)
	field._summon_boss("trail")
	await _frames(2)
	_expect(is_instance_valid(field._boss_mob) and Journal.book(field.save).trail_retry,
		"free retry summons after returning with zero charge")

	# Keep the boss alive long enough to observe both independent warnings and a
	# single contact per cast, without relying on ordinary mob attacks.
	boss = field._boss_mob
	boss.hp = 100000
	boss.max_hp = 100000
	field.save.hp = 1000.0
	field.get_node("%Player").global_position = boss.global_position
	var kinds: Array[StringName] = []
	field._boss_patterns.skill_hit.connect(func(_cast_id, kind): kinds.append(kind))
	await _frames(230)
	_expect(kinds.has(&"ground_wave") and kinds.has(&"impact_zone"), "both boss pattern scenes contact the standing player")
	_expect(kinds.size() == 2 and field.save.hp < 1000.0, "standing player takes one contact per cast")

	# Repeat the same cycle with jump and walk inputs after the warnings.
	var director = field._boss_patterns
	director.start(boss, field.get_node("%Player"))
	kinds.clear()
	var jumped := false
	var walked := false
	for frame in 204:
		await physics_frame
		if director.ground_wave.is_warning() and director.ground_wave.elapsed > 0.5 and not jumped:
			field._manual_jump()
			jumped = true
		if director.impact_zone.is_warning() and not walked:
			Input.action_press(&"walk_right")
			walked = true
	Input.action_release(&"walk_right")
	_expect(jumped and walked and kinds.is_empty() and not director.impact_zone.is_active() and not director.impact_zone.is_warning(),
		"jump clears ground wave and walking leaves the locked impact zone")

	field._on_boss_defeated(boss)
	await _frames(2)
	_expect(field._attack_button.visible and not field._auto_button.disabled, "manual attack and mode switch restored")
	_expect(not field._boss_control_active and not field.auto and field.get_node("%ManualControls").visible,
		"manual mode is restored after the guardian ends")
	_expect(not Journal.book(field.save).trail_retry and Journal.book(field.save).wins.trail == 1,
		"first victory clears the persisted practice right")
	boss.queue_free()
	field._boss_mob = null
	await _frames(2)

	# Auto entry restores to auto after the same encounter.
	field.save.journal.charge.trail = Journal.CHARGE
	field._on_auto_toggled(true)
	field._summon_boss("trail")
	await _frames(2)
	_expect(field._boss_control_active and field.auto and field.get_node("%ManualControls").visible,
		"auto entry still exposes manual movement during the guardian")
	var second_boss: Node2D = field._boss_mob
	field._on_boss_defeated(second_boss)
	_expect(not field._boss_control_active and field.auto and field.get_node("%ManualControls").visible and field.get_node("%AutoButton").button_pressed,
		"auto mode is restored after the guardian ends")
	second_boss.queue_free()
	field._boss_mob = null
	await _frames(2)

	# A failed save rolls back both the charge mutation and the spawned node.
	field.save.journal.charge.trail = Journal.CHARGE
	field.save_path = ""
	var mobs_before_failure := field.get_node("%Mobs").get_child_count()
	field._summon_boss("trail")
	await _frames(2)
	_expect(field._boss_mob == null and field.save.journal.charge.trail == Journal.CHARGE,
		"failed summon save leaves no paid ghost encounter")
	_expect(field.get_node("%Mobs").get_child_count() == mobs_before_failure,
		"failed summon save removes the spawned guardian node")
	field.save_path = SAVE
	field.queue_free()
	await _frames(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
