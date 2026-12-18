extends "res://addons/proto_kit/test_kit.gd"
## L2 collection, legacy-save, album, and expansion transaction checks.
## Run: HOME=/tmp godot --headless --path prototypes/cozy-isle -s res://tests/test_collection.gd

const TEST_PATH: String = "user://test_cozy_isle_collection_v1.json"
const BAD_PATH: String = "user://test_cozy_isle_collection_retry_dir"
const LEGACY_MAIN_PATH: String = "user://test_cozy_isle_collection_legacy_main.json"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	IslandSave.delete_save(TEST_PATH)
	IslandSave.delete_save(BAD_PATH)
	IslandSave.delete_save(LEGACY_MAIN_PATH)

	var book := CollectionBook.new()
	var terrain := IslandTerrain.new(1234, 12)
	for cell: Vector2i in terrain.cells.keys():
		terrain.cells[cell] = {"base_type": "grass", "elevation": 0, "flora": "none"}

	# Relative conditions are independent of absolute island coordinates and
	# never award from a preview/cancelled layout because they receive snapshots.
	var wrong_side: Array[Dictionary] = [
		{"id": "cottage", "gx": 2, "gz": 2, "rot": 0},
		{"id": "lantern_post", "gx": 3, "gz": 2, "rot": 0},
	]
	_expect(book.reconcile_layout(wrong_side, terrain).is_empty(), "wrong-side lantern does not complete warm arrival")
	var warm: Array[Dictionary] = [
		{"id": "cottage", "gx": 5, "gz": 4, "rot": 1},
		{"id": "lantern_post", "gx": 7, "gz": 4, "rot": 0},
	]
	var found := book.reconcile_layout(warm, terrain)
	_expect(found == [StringName("warm_arrival")], "front-relative warm arrival completes at another position/rotation")
	_expect(book.balance == CollectionBook.EXPANSION_COST, "first collection reward pays one expansion")
	_expect(book.reconcile_layout(warm, terrain).is_empty(), "same collection is only rewarded once")

	var hill := [{"id": "watchtower", "gx": 3, "gz": 3}, {"id": "pine_grove", "gx": 2, "gz": 3}]
	_expect(book.reconcile_layout(hill, terrain).is_empty(), "lowland tower does not qualify")
	for cell in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		terrain.cells[cell].elevation = 1
	_expect(book.reconcile_layout(hill, terrain) == [&"hilltop_watch"], "high tower with adjacent pine")
	var river := [{"id": "garden_pavilion", "gx": 2, "gz": 7}, {"id": "lighthouse", "gx": 7, "gz": 7}]
	terrain.cells[Vector2i(2, 6)].base_type = "water"
	_expect(book.reconcile_layout(river, terrain).is_empty(), "both buildings need waterfront")
	terrain.cells[Vector2i(7, 6)].base_type = "water"
	_expect(book.reconcile_layout(river, terrain) == [&"river_guest"], "both buildings touch water")
	_expect(book.balance == 9, "three discoveries pay for two expansions")
	# An empty old v1 save is upgraded with an explicit empty collection block.
	var legacy_json := "{\"version\":1,\"grid_size\":12,\"terrain_seed\":1234,\"terrain_cells\":{},\"auto_rotate\":true,\"time_of_day\":\"day\",\"items\":[]}"
	var legacy_path := "user://test_cozy_isle_collection_legacy.json"
	var atomic = load("res://addons/proto_kit/atomic_file.gd")
	atomic.write_text(legacy_path, legacy_json)
	var legacy := IslandSave.load_state(legacy_path)
	_expect(not legacy.is_empty() and not bool(legacy.get("collection_present", true)), "legacy save reports missing collection block")
	_expect(legacy.get("collection", {}).is_empty(), "legacy save defaults to empty collection")
	IslandSave.delete_save(legacy_path)

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	# Main performs the one-time legacy migration too, preserving the old
	# snapshot while adding an explicit empty collection block.
	atomic.write_text(LEGACY_MAIN_PATH, legacy_json)
	var legacy_main := main_scene.instantiate() as Node3D
	legacy_main.set("save_path", LEGACY_MAIN_PATH)
	legacy_main.set("load_save_on_ready", true)
	root.add_child(legacy_main)
	await _frames(3)
	var legacy_book := legacy_main.get_node("CollectionBook") as CollectionBook
	var migrated := IslandSave.load_state(LEGACY_MAIN_PATH)
	_expect(legacy_book.discovered_ids.is_empty() and bool(migrated.get("collection_present", false)), "Main migrates legacy snapshot once without starter rewards")
	legacy_main.queue_free()
	await _frames(2)
	IslandSave.delete_save(LEGACY_MAIN_PATH)

	var main := main_scene.instantiate() as Node3D
	main.set("save_path", TEST_PATH)
	main.set("load_save_on_ready", false)
	root.add_child(main)
	await _frames(3)
	main.call("_load_from_disk_or_starter")
	await _frames(2)
	var island := main.get_node("%IslandPivot") as IslandController
	var hud := main.get_node("%Hud") as CozyHud
	var live_book := main.get_node("CollectionBook") as CollectionBook
	_expect(live_book.discovered_ids.is_empty(), "starter defaults do not auto-discover on first load")

	# Album is a real editable scene instance and presents title plus a partial hint.
	hud.open_collection()
	await _frames(1)
	var album := hud.get_node("%Album") as CollectionAlbum
	var first_entry := album.get_node("AlbumVBox/EntriesScroll/EntriesGrid").get_child(0) as CollectionEntry
	_expect(hud.is_collection_open() and album.visible, "collection entry opens from the island menu")
	_expect(album.get_node("AlbumVBox/Header/TitleLabel").text == "景觀收藏冊", "album title is visible")
	_expect((first_entry.get_node("EntryVBox/HintLabel") as Label).text.begins_with("局部提示"), "undiscovered entry shows localized partial hint")
	hud.close_collection()

	# The fixed-FPS test ends before the real-time audio mixer drains.
	main.set("_sfx_place", null)
	main.set("_sfx_nudge", null)
	main.set("_sfx_remove", null)
	# A committed warm arrangement reaches the book through Main's signal path.
	island.set_terrain_seed(1234, true, 12)
	island.load_layout([], true)
	island.start_new_preview("cottage", Vector2i(3, 3), 0)
	_expect(island.confirm_pending(), "cottage commits for collection test")
	island.start_new_preview("lantern_post", Vector2i(3, 5), 0)
	_expect(island.confirm_pending(), "front lantern commits for collection test")
	_expect(live_book.has_discovered("warm_arrival") and live_book.balance == CollectionBook.EXPANSION_COST, "confirmed arrangement awards through Main")

	# Expansion spends only after success and a second click cannot double-spend.
	main.call("_on_expand_island_pressed")
	_expect(island.terrain.grid_size == 16 and live_book.balance == 0, "successful expansion consumes exactly one reward")
	main.call("_on_expand_island_pressed")
	_expect(island.terrain.grid_size == 16 and live_book.balance == 0, "insufficient balance blocks repeated expansion")
	main.call("save_committed_state")
	var saved := IslandSave.load_state(TEST_PATH)
	_expect(int(saved.get("grid_size", 0)) == 16 and saved.has("collection"), "expanded snapshot and collection persist together")

	var placed_on_rim := false
	for cell: Vector2i in island.terrain.cells:
		if cell.x >= 2 and cell.y >= 2 and cell.x < 14 and cell.y < 14:
			continue
		if island.grid.can_place(cell.x, cell.y, "lantern_post", 0):
			island.start_new_preview("lantern_post", cell, 0)
			placed_on_rim = island.confirm_pending()
			break
	_expect(placed_on_rim and live_book.balance == 0, "new outer ring accepts buildings without repeating discovery")
	main.call("save_committed_state")
	main.call("_load_from_disk_or_starter")
	_expect(island.grid.export_snapshot().size() == 3 and live_book.has_discovered("warm_arrival") and live_book.balance == 0,
		"new land construction and spent reward survive reload")

	# Failed atomic save leaves memory intact; changing to a valid path retries
	# the complete current snapshot rather than writing a partial collection.
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(BAD_PATH))
	main.set("save_path", BAD_PATH)
	var failed_error: Error = main.call("save_committed_state")
	_expect(failed_error != OK and live_book.balance == 0 and island.terrain.grid_size == 16, "failed save preserves current memory state")
	main.set("save_path", TEST_PATH)
	var retry_error: Error = main.call("save_committed_state")
	var retried := IslandSave.load_state(TEST_PATH)
	_expect(retry_error == OK and int(retried.get("grid_size", 0)) == 16 and retried.has("collection"), "save retry writes complete snapshot")

	main.queue_free()
	await _frames(2)
	book.free()
	IslandSave.delete_save(TEST_PATH)
	IslandSave.delete_save(LEGACY_MAIN_PATH)
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(BAD_PATH)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BAD_PATH))
	_finish("COZY ISLE COLLECTION")
