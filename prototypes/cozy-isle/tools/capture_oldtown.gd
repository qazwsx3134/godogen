extends SceneTree
## Places the old-town buildings on the starter island and saves a screenshot.
## Needs a real renderer (not --headless); run offscreen:
##   xvfb-run -a godot --path prototypes/cozy-isle --resolution 1600x900 --script res://tools/capture_oldtown.gd
## Output: docs/previews/old-town-island.png

const SHOT := [
	{"id": "timber_house", "gx": 17, "gz": 19, "rot": 0},
	{"id": "bell_tower", "gx": 20, "gz": 18, "rot": 0},
	{"id": "splat_bell_tower", "gx": 23, "gz": 18, "rot": 0},
	{"id": "timber_house", "gx": 20, "gz": 21, "rot": 0},
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.set("save_path", "user://capture_oldtown.json")
	main.set("load_save_on_ready", false)
	root.add_child(main)
	for i in 5:
		await process_frame
	var island: IslandController = main.get_node("%IslandPivot")
	island.set("auto_rotate_enabled", false)
	var items: Array = island.grid.export_snapshot()
	items.append_array(SHOT)
	island.load_layout(items)
	var placed: Array = island.grid.export_snapshot().filter(func(it: Dictionary) -> bool: return str(it.id) in ["timber_house", "bell_tower", "splat_bell_tower"])
	print("placed old-town items: ", placed.size(), " / ", SHOT.size())
	var rig: DioramaCamera = main.get_node("CameraRig")
	var focus := IslandGrid.cell_to_local_center(20, 19, Vector2i(2, 2), island.grid.grid_size)
	rig.position = island.to_global(focus) + Vector3(0, 1.5, 0)
	rig.pitch_degrees = -22.0
	rig.set_distance_immediate(34.0)
	for i in 90:
		await process_frame
	var out := ProjectSettings.globalize_path("res://docs/previews/old-town-island.png")
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
