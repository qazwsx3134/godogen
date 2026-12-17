extends SceneTree
## Measures each hunting map's `walk` (Sim.MAPS[id].walk: average seconds moving between kills) by running the
## live field for a few minutes with that map's typical build (tools/progression.gd) and solving
## live seconds per kill = fight seconds per kill (closed form) + walk.
##   godot --headless --fixed-fps 60 --script res://tools/calibrate_walk.gd [-- ridge ruins]
## Paste the suggestions into Sim.MAPS, then run tests/test_hunt_field.gd (it guards the gap).

const FIELD := preload("res://scenes/hunt_field.tscn")
const Sim = preload("res://scripts/idle_sim.gd")
const Progression = preload("res://tools/progression.gd")
const SAVE := "user://calibrate_walk.json"
const SECONDS := 240.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var maps := OS.get_cmdline_user_args()
	if maps.is_empty():
		maps = Sim.MAPS.keys().filter(func(id: Variant) -> bool: return not Sim.MAPS[id].mobs.is_empty())
	for id in maps:
		var build := Progression.build_for(id)
		var k := Sim.kill_rate(build, id)
		var fight: float = 1.0 / k.rate - Sim.MAPS[id].walk
		FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify(build))
		var f: Node2D = FIELD.instantiate()
		f.save_path = SAVE
		f.fixed_now = build.saved_at + 1.0
		f.get_node("%Sfx").set("voices", 0)
		root.add_child(f)
		await process_frame
		var start: int = f.save.kills
		for i in roundi(SECONDS * Engine.physics_ticks_per_second):
			await physics_frame
		var kills: int = f.save.kills - start
		var live := SECONDS / maxf(1.0, kills)
		print("%s: lv %d %s, %d kills in %d s → %.2f s/kill; fight %.2f s → walk %.2f (now %.2f)" % [
			id, build.lv, build.job, kills, SECONDS, live, fight, live - fight, Sim.MAPS[id].walk])
		f.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit()
