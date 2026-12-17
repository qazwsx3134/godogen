extends "res://addons/proto_kit/test_kit.gd"

const Sim = preload("res://scripts/idle_sim.gd")
const MOVES = preload("res://resources/combat/moves.tres")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var f := preload("res://scenes/hunt_field.tscn").instantiate()
	f.save_path = "user://test_field_art.json"
	f.fixed_now = 2000000000
	f.get_node("%Sfx").voices = 0
	for box in f.find_children("*", "Container", true, false):
		if box.get_script() == preload("res://addons/proto_kit/ui_anim/container_tween.gd"):
			box.appear_sound = null
	root.add_child(f)
	f.set_physics_process(false)
	f.set_process(false)
	var doll := f.get_node("%HeroDoll")
	var art := f.get_node("%Player").get_node("%Art")
	if doll.available:
		var looks := {}
		for job in doll.LOOKS:
			doll.dress(job)
			looks[doll.equipped.hair] = true
			for pose in ["stand1/0", "walk1/1", "jump/0", "swingO1/0", "shoot1/1", "heal/2"]:
				doll.set_pose(pose)
				_expect(doll.get_anchors().has("neck") and doll.get_resolved_part_count() >= 6, job + pose)
		_expect(looks.size() == 7 and not art.visible, "seven HAR sets replace the traveler")
		art.animation = &"run"
		for direction in [-1.0, 1.0]:
			art.flip_h = direction < 0
			for step in 4:
				for dx in [0.0, 0.4, 2.5, 7.85]:
					doll.follow(art, step * doll.STEP + dx, null, -1, "sword", 0.0)
					_expect(absf(direction * dx + doll.scale.x * (doll.foot_offset + doll.STEP * 0.5)) < 0.01, "contact stays fixed between pose changes")
					_expect(doll.current_pose == "walk1/%d" % step, "walk tracks displacement")
	else:
		_expect(art.visible, "fresh clone retains the traveler")
	var fx := f.get_node("%StrikeAccents")
	for key in MOVES.skills:
		_expect(fx.PALETTE.has(key), key + " impact colour")
		var job: String = Sim.SKILLS[key].job
		var family: int = Sim.weapon_style({"job":job}).delivery
		for hit in [false, true]:
			fx.emit(key, Vector2(240, 130), -1.0, Color.WHITE, family, hit)
	_expect(fx.events.size() == MOVES.skills.size() * 2, "every active move has windup and impact")
	await _frames(3)
	fx._process(0.4)
	_expect(fx.events.is_empty(), "short effects expire")
	f.queue_free()
	await _frames(2)
	_finish("FIELD ART")
