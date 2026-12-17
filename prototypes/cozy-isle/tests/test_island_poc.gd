extends "res://addons/proto_kit/test_kit.gd"
## L2 headless regression suite for Cozy Isle PoC (Rev 2 spec).
## Run: Godot_v4.7-stable_win64_console.exe --headless --path prototypes/cozy-isle --script res://tests/test_island_poc.gd

const TEST_SAVE_PATH: String = "user://test_cozy_isle_poc_v1.json"
const TEST_STARTER_SAVE_PATH: String = "user://test_cozy_isle_starter_v1.json"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	IslandSave.delete_save(TEST_SAVE_PATH)
	IslandSave.delete_save(TEST_STARTER_SAVE_PATH)

	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	_expect(main_packed != null, "main.tscn loads")
	if main_packed == null:
		_finish("COZY ISLE POC")
		return

	var main: Node3D = main_packed.instantiate() as Node3D
	main.set("save_path", TEST_STARTER_SAVE_PATH)
	main.set("load_save_on_ready", false)
	root.add_child(main)
	await _frames(3)

	var island: IslandController = main.get_node("%IslandPivot") as IslandController
	var cam_rig: DioramaCamera = main.get_node("CameraRig") as DioramaCamera
	var hud: CozyHud = main.get_node("%Hud") as CozyHud
	_expect(island != null and cam_rig != null and hud != null, "core nodes exist in main.tscn")
	var menu_trigger: Button = hud.get_node("%IslandBtn")
	var clear_action: Button = hud.get_node("%ClearBtn")
	_expect(not clear_action.is_visible_in_tree(), "clear is hidden while building")
	menu_trigger.pressed.emit()
	_expect(clear_action.is_visible_in_tree() and hud.get_node("%ZenBtn").has_focus(), "island menu defaults to viewing")
	clear_action.pressed.emit()
	_expect(hud.is_modal_open() and hud.get_node("%ClearNoBtn").has_focus(), "destructive action defaults to cancel")
	_expect(hud.get_node("%TopLeftBar").focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "confirmation blocks focus behind it")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	root.push_input(back,true)
	_expect(not hud.is_modal_open() and menu_trigger.has_focus(), "cancel returns focus to island menu trigger")
	var reduce: CheckButton = hud.get_node("%ReduceMotion")
	reduce.button_pressed = true
	root.gui_release_focus()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(hud.get_node("%BuildToggleBtn").has_focus(), "first direction selects build")
	await _pad(JOY_BUTTON_A)
	_expect(hud.get_node("%CardsRow").get_child(0).get_node("%HitButton").has_focus(), "drawer focuses first card")
	_expect(UiAnim.motion_scale == 0.0 and hud._build_drawer.modulate.a == 1.0 and hud._build_drawer.offset_transform_scale == Vector2.ONE, "reduced motion opens instantly")
	await _pad(JOY_BUTTON_A)
	_expect(island.is_editing(), "A previews selected card")
	var initial_x := island.pending_gx
	var initial_rot := island.pending_rot
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_expect(island.pending_gx == initial_x + 1, "D-pad moves one cell")
	await _pad(JOY_BUTTON_X)
	_expect(island.pending_rot != initial_rot, "X rotates preview")
	await _pad(JOY_BUTTON_B)
	_expect(not island.is_editing() and hud.get_node("%BuildToggleBtn").has_focus(), "B cancels preview and restores build focus")
	hud.set_build_drawer_open(false)
	reduce.button_pressed = false
	_expect(island.terrain.grid_size == 40, "brand-new island starts at 40x40 cells")
	var heart_is_clear: bool = true
	for gz_clear: int in range(16, 24):
		for gx_clear: int in range(16, 24):
			var clear_data: Dictionary = island.terrain.get_cell_data(Vector2i(gx_clear, gz_clear))
			if str(clear_data["base_type"]) != "grass" or int(clear_data["elevation"]) != 0 or str(clear_data["flora"]) != "none":
				heart_is_clear = false
	_expect(heart_is_clear, "new island keeps an 8x8 flat, empty building heart")
	_expect(island.grid.can_place(19, 19, "cottage", 0), "starter clearing fits a first 2x2 home")
	var pick_box: BoxShape3D = (island.get_node("PickArea/PickShape") as CollisionShape3D).shape as BoxShape3D
	_expect(pick_box != null and is_equal_approx(pick_box.size.x, 40.0) and is_equal_approx(pick_box.size.z, 40.0), "pick area scales to the wider starter island")
	main.call("_load_from_disk_or_starter")
	_expect(island.find_child("Cascade*", true, false) != null, "terrace streams reach the pond")
	_expect(not _find_snapshot_item(island.grid.export_snapshot(), "shrine").is_empty(), "shrine placement fits the upper garden")
	var underside := island.get_node("IslandBody") as MeshInstance3D
	var rock_bounds := underside.get_aabb()
	_expect(rock_bounds.size.y >= 13.0 and rock_bounds.size.x >= 40.0, "rock layers cover starter island with proportional depth")
	_expect(not island.get_node("IslandTerrain/RimN").visible, "natural rock rim")
	var home_focus := cam_rig.position
	var middle := root.get_visible_rect().size * 0.5
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = middle
	mouse.pressed = true
	root.push_input(mouse, true)
	var drag := InputEventMouseMotion.new()
	drag.position = middle + Vector2(90, 50)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag, true)
	mouse = mouse.duplicate()
	mouse.position = drag.position
	mouse.pressed = false
	root.push_input(mouse, true)
	await _frames(2)
	_expect(cam_rig.position.distance_to(home_focus) > 0.5 and not island.is_editing(), "mouse pan does not activate buildings")
	var view_cell: Vector2i = main.call("_view_cell")
	main.call("_on_card_chosen", "lantern_post")
	_expect(Vector2i(island.pending_gx, island.pending_gz) == view_cell, "a new card follows the panned view")
	island.cancel_pending()
	main.call("_pan", middle, Vector2(100000, 200000))
	var edge := island.to_local(cam_rig.global_position)
	_expect(maxf(absf(edge.x), absf(edge.z)) <= 19.501, "camera stays within the island")
	cam_rig.position = home_focus
	var starter_ids: Array[String] = []
	var starter_layout: Array[Dictionary] = island.grid.export_snapshot()
	for starter_item: Dictionary in starter_layout:
		starter_ids.append(str(starter_item["id"]))
	_expect(starter_ids.has("ancient_grove") and starter_ids.has("garden_pavilion") and starter_ids.has("island_inn") and starter_ids.has("hillside_home") and starter_ids.has("windmill") and starter_ids.has("lantern_post"), "new island opens with an inhabited edge village and landmark grove")
	for starter_id: String in ["hillside_home", "island_inn", "windmill", "garden_pavilion", "ancient_grove", "lantern_post"]:
		var starter_item: Dictionary = _find_snapshot_item(starter_layout, starter_id)
		var starter_uid: int = int(starter_item.get("uid", -1))
		var nodes: Dictionary = island.get("_item_nodes") as Dictionary
		var starter_node: BuildingItem = nodes.get(starter_uid) as BuildingItem
		_expect(starter_uid > 0 and starter_node != null and starter_node.visible, "%s starter model is spawned and visible" % starter_id)
		if starter_node != null:
			_expect(not starter_node.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s starter model has editable meshes" % starter_id)
	var pond_cells := 0
	for key: Vector2i in island.terrain.cells:
		if island.terrain.is_water(key):
			pond_cells += 1
			_expect(not island.meadow.cells.has(key), "water stays clear of flower clusters")
	_expect(pond_cells >= 8, "starter hamlet preserves the pond")
	var inn_mesh_height: float = _terrain_mesh_vertex_height(island, Vector2i(28, 19))
	_expect(is_equal_approx(inn_mesh_height, 0.0), "inn footprint is flattened in the rendered terrain mesh")
	main.call("save_committed_state")
	var starter_reloaded_main: Node3D = main_packed.instantiate() as Node3D
	starter_reloaded_main.set("save_path", TEST_STARTER_SAVE_PATH)
	starter_reloaded_main.set("load_save_on_ready", true)
	root.add_child(starter_reloaded_main)
	await _frames(3)
	var starter_reloaded_island: IslandController = starter_reloaded_main.get_node("%IslandPivot") as IslandController
	var reloaded_inn: Dictionary = _find_snapshot_item(starter_reloaded_island.grid.export_snapshot(), "island_inn")
	var reloaded_inn_uid: int = int(reloaded_inn.get("uid", -1))
	var reloaded_nodes: Dictionary = starter_reloaded_island.get("_item_nodes") as Dictionary
	var reloaded_inn_node: BuildingItem = reloaded_nodes.get(reloaded_inn_uid) as BuildingItem
	_expect(reloaded_inn_uid > 0 and reloaded_inn_node != null and reloaded_inn_node.visible, "saved village models remain visible after loading")
	_expect(starter_reloaded_island.start_move_existing(reloaded_inn_uid), "loaded inn can be selected for editing")
	starter_reloaded_island.move_pending_to_cell(Vector2i(20, 17))
	_expect(starter_reloaded_island.confirm_pending(), "loaded inn can move and commit inside the open heart")
	_expect(int(starter_reloaded_island.grid.get_item(reloaded_inn_uid)["gx"]) == 20, "loaded inn keeps its edited location")
	starter_reloaded_main.queue_free()
	await _frames(2)
	main.set("save_path", TEST_SAVE_PATH)
	IslandSave.delete_save(TEST_STARTER_SAVE_PATH)
	_expect(cam_rig.distance >= 63.0, "camera starts at village scale")
	for new_id: String in ["hillside_home", "island_inn", "windmill", "garden_pavilion", "ancient_grove"]:
		var new_def: Dictionary = BuildingCatalog.get_def(new_id)
		var new_scene: PackedScene = load(str(new_def.get("scene", ""))) as PackedScene
		_expect(not new_def.is_empty() and new_scene != null, "%s is selectable and has a saved scene" % new_id)
		if new_scene != null:
			var model_root := new_scene.instantiate()
			_expect(not model_root.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s scene contains editable model meshes" % new_id)
			model_root.free()
	# Keep the rest of the legacy L2 suite at its original small fixture size.
	island.set_auto_rotate(true)
	island.set_terrain_seed(20261211, true, 12)
	island.load_layout([], true)

	# 1. 多角度旋轉下的 12x12 格座標零誤差換算
	var target_cell := Vector2i(3, 8)
	var local_center: Vector3 = IslandGrid.cell_to_local_center(target_cell.x, target_cell.y, Vector2i.ONE)
	for angle_deg: float in [0.0, 37.0, 145.0, 270.0]:
		island.rotation_degrees.y = angle_deg
		var world_pt: Vector3 = island.to_global(local_center)
		var decoded: Vector2i = island.world_hit_to_cell(world_pt)
		_expect(decoded == target_cell, "world_hit_to_cell invariant at %.0f deg (got %s)" % [angle_deg, str(decoded)])

	# 2. 放置小屋、相鄰雙圍籬與庭院暖燈；驗證邊界/重疊阻擋與圍籬自動連段
	# 使用明確的 terrain_seed 並尋找該種子下真實可放置的 2x2 陸地空位，確保重開存檔地形完全一致
	island.set_terrain_seed(1024, true)
	island.load_layout([], true)
	var cot_cell := Vector2i(3, 3)
	for gz_f: int in range(1, 9):
		var found_c: bool = false
		for gx_f: int in range(2, 8):
			if island.grid.can_place(gx_f, gz_f, "cottage", 0) and island.grid.can_place(gx_f - 1, gz_f + 2, "wood_fence", 0) and island.grid.can_place(gx_f, gz_f + 2, "wood_fence", 0) and island.grid.can_place(gx_f + 2, gz_f + 1, "lantern_post", 0) and island.grid.can_place(gx_f + 2, gz_f + 2, "lantern_post", 0):
				cot_cell = Vector2i(gx_f, gz_f)
				found_c = true
				break
		if found_c:
			break
	var f1_cell := Vector2i(cot_cell.x - 1, cot_cell.y + 2)
	var f2_cell := Vector2i(cot_cell.x, cot_cell.y + 2)
	var l1_cell := Vector2i(cot_cell.x + 2, cot_cell.y + 1)
	var l2_cell := Vector2i(cot_cell.x + 2, cot_cell.y + 2)

	island.start_new_preview("cottage", cot_cell, 0)
	_expect(island.is_editing(), "entering new preview sets editing=true")
	_expect(not island.is_auto_rotating_now(), "auto-rotate pauses automatically while editing")
	root.gui_release_focus()
	var before_place := island.grid.export_snapshot().size()
	await _pad(JOY_BUTTON_A)
	_expect(not island.is_editing() and island.grid.export_snapshot().size() == before_place + 1, "A places one cottage at %s" % str(cot_cell))
	_expect(island.is_auto_rotating_now(), "auto-rotate resumes after confirm")

	# 重疊於小屋區域必須被阻擋
	island.start_new_preview("lantern_post", cot_cell, 0)
	_expect(not island.pending_valid, "overlapping lantern on cottage is marked invalid")
	_expect(not island.confirm_pending(), "confirm_pending rejects overlapping placement")
	island.cancel_pending()

	# 放兩格相鄰圍籬驗證自動連段
	island.start_new_preview("wood_fence", f1_cell, 0)
	_expect(island.confirm_pending(), "fence 1 placed")
	island.start_new_preview("wood_fence", f2_cell, 0)
	_expect(island.confirm_pending(), "fence 2 placed")
	var f1_uid: int = island.grid.get_uid_at(f1_cell)
	var f1_node: BuildingItem = island._item_nodes[f1_uid] as BuildingItem
	var rail_e: Node3D = f1_node.find_child("RailE", true, false) as Node3D
	_expect(rail_e != null and rail_e.visible, "adjacent fence auto-connects east rail")

	# 放庭院暖燈
	island.start_new_preview("lantern_post", l1_cell, 0)
	_expect(island.confirm_pending(), "lantern placed")
	var lantern_uid: int = island.grid.get_uid_at(l1_cell)
	main.call("apply_time_mode", "night", true)
	await _frames(2)

	# 3. P0 指定：島邊連做「預覽 -> 雙指縮放(含殘留單指放開) -> 拖曳轉島 -> 取消」，物件清單完全相同
	var before_gesture: Array[Dictionary] = island.grid.export_snapshot()
	island.start_new_preview("pine_grove", Vector2i(11, 11), 0)
	# 模擬雙指按下、縮放、先放開一指、再放開殘留第二指
	_push_touch(0, Vector2(520, 320), true)
	_push_touch(1, Vector2(720, 320), true)
	_push_touch_drag(1, Vector2(780, 320))
	_push_touch(1, Vector2(780, 320), false)
	_push_touch_drag(0, Vector2(525, 322))
	_push_touch(0, Vector2(525, 322), false)
	await _frames(2)
	_expect(island.pending_gx == 11 and island.pending_gz == 11, "pinch guard swallows residual finger release without moving preview")
	# 單指平移不旋轉，雙指可繞視野中心旋轉。
	var start_focus := cam_rig.position
	var yaw_before_drag: float = island.rotation_degrees.y
	_push_touch(0, Vector2(500, 340), true)
	_push_touch_drag(0, Vector2(620, 340))
	_push_touch(0, Vector2(620, 340), false)
	await _frames(1)
	_expect(cam_rig.position.distance_to(start_focus) > 0.1, "touch drag pans while preview is active")
	_expect(is_equal_approx(island.rotation_degrees.y, yaw_before_drag), "pan preserves orientation")
	_push_touch(0, Vector2(520, 320), true)
	_push_touch(1, Vector2(720, 320), true)
	_push_touch_drag(1, Vector2(700, 390))
	_push_touch(1, Vector2(700, 390), false)
	_push_touch(0, Vector2(520, 320), false)
	await _frames(1)
	_expect(absf(island.rotation_degrees.y - yaw_before_drag) > 1.0, "two-finger twist rotates island")
	cam_rig.position = start_focus
	island.cancel_pending()
	var after_gesture: Array[Dictionary] = island.grid.export_snapshot()
	_expect(after_gesture == before_gesture, "preview -> pinch -> orbit -> cancel leaves committed items identical")

	# 4. 既有物件「挪一格」：預覽即點亮真燈光、取消歸位、確認挪位、拆除與 Undo 復原
	_expect(island.start_move_existing(lantern_uid), "pick existing lantern for nudge")
	island.move_pending_to_cell(l2_cell)
	var ghost_lamp: OmniLight3D = island._ghost_item.find_child("LampLight", true, false) as OmniLight3D
	_expect(ghost_lamp != null and ghost_lamp.visible and not ghost_lamp.shadow_enabled, "moving lantern preview illuminates immediately without shadows")
	island.cancel_pending()
	_expect(island.grid.get_uid_at(l1_cell) == lantern_uid, "cancelling move returns lantern to original cell")

	_expect(island.start_move_existing(lantern_uid), "pick lantern again to commit move")
	island.move_pending_to_cell(l2_cell)
	island.rotate_pending()
	_expect(island.confirm_pending(), "confirm move lantern to l2_cell rot=1")
	_expect(island.grid.get_uid_at(l2_cell) == lantern_uid, "lantern moved to l2_cell")
	_expect(int(island.grid.get_item(lantern_uid)["rot"]) == 1, "lantern rotation updated to 1")

	# 拆除後按 Undo 救回
	_expect(island.start_move_existing(lantern_uid), "pick lantern to delete")
	_expect(island.delete_pending_existing(), "delete lantern")
	_expect(island.grid.get_uid_at(l2_cell) == -1, "lantern removed from grid")
	_expect(island.undo_last(), "undo restores deleted lantern")
	var restored_uid: int = island.grid.get_uid_at(l2_cell)
	_expect(restored_uid != -1 and str(island.grid.get_item(restored_uid)["id"]) == "lantern_post", "undo restored lantern at l2_cell")

	# 5. P0 存檔完整性：確認後存檔、Pending 途中關閉重開留在原位、清空後撤銷再重開逐件一致
	main.call("save_committed_state")
	var expected_before_mid_move: Array[Dictionary] = island.grid.export_snapshot()
	var cottage_uid: int = island.grid.get_uid_at(cot_cell)
	# 提起小屋移到 (8, 8) 但不確認，直接模擬切背景／關閉 App
	_expect(island.start_move_existing(cottage_uid), "pick cottage mid-move")
	island.move_pending_to_cell(Vector2i(8, 8))
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(1)

	# 關閉並重新開啟一個新的 main 實例讀取同一份存檔
	main.queue_free()
	await _frames(2)

	var main2: Node3D = main_packed.instantiate() as Node3D
	main2.set("save_path", TEST_SAVE_PATH)
	main2.set("load_save_on_ready", true)
	root.add_child(main2)
	await _frames(3)
	var island2: IslandController = main2.get_node("%IslandPivot") as IslandController
	var reloaded_items: Array[Dictionary] = island2.grid.export_snapshot()
	_expect(reloaded_items == expected_before_mid_move, "reopening after unconfirmed mid-move restores cottage at original (4,4)")
	_expect(str(main2.get("time_of_day")) == "night", "time_of_day persisted as night")

	# 清空整島 -> 撤銷 -> 保存 -> 重開比對
	_expect(island2.clear_all_committed(), "clear all committed items")
	_expect(island2.get_item_count() == 0, "island empty after clear")
	_expect(island2.undo_last(), "undo restores entire island after clear")
	var zen_hud := main2.get_node("%Hud") as CozyHud
	var rig := main2.get_node("CameraRig") as DioramaCamera
	var framing := rig.fov_degrees
	var home := rig.position
	zen_hud.set_zen_mode(true)
	main2.call("_process", 33.0)
	_expect(is_equal_approx(rig.fov_degrees, 10.0), "zen frames a close miniature")
	_expect(main2.get("time_of_day") == "day", "zen cycles night to day")
	main2.call("save_committed_state")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_expect(saved.get("time_of_day") == "night", "zen preview stays out of saves")
	zen_hud.set_zen_mode(false)
	_expect(rig.position == home and is_equal_approx(rig.fov_degrees, framing), "exit restores building camera")
	_expect(main2.get("time_of_day") == "night", "zen restores the selected light")
	main2.queue_free()
	await _frames(2)

	var main3: Node3D = main_packed.instantiate() as Node3D
	main3.set("save_path", TEST_SAVE_PATH)
	main3.set("load_save_on_ready", true)
	root.add_child(main3)
	await _frames(3)
	var island3: IslandController = main3.get_node("%IslandPivot") as IslandController
	_expect(island3.grid.export_snapshot() == expected_before_mid_move, "clear -> undo -> reopen matches every item id/pos/rot")

	# 6. P0 燈光預算保護：20 盞庭院燈在星夜下嚴格 <= 16 盞真光源且全部無陰影
	for gz_c: int in range(12):
		for gx_c: int in range(12):
			island3.terrain.cells[Vector2i(gx_c, gz_c)] = {"base_type": "grass", "elevation": 0, "flora": "none"}
	island3.load_layout(BuildingCatalog.stress_night_lights(), true)
	main3.call("apply_time_mode", "night", true)
	await _frames(2)
	var real_visible_omnis: int = 0
	var any_shadow_omni: bool = false
	for node: Node in island3.find_children("*", "OmniLight3D", true, false):
		var ol: OmniLight3D = node as OmniLight3D
		if ol != null:
			if ol.shadow_enabled:
				any_shadow_omni = true
			if ol.visible:
				real_visible_omnis += 1
	_expect(real_visible_omnis <= BuildingCatalog.MAX_ACTIVE_OMNI_LIGHTS, "active OmniLight3D count %d <= 16 budget" % real_visible_omnis)
	_expect(real_visible_omnis == BuildingCatalog.MAX_ACTIVE_OMNI_LIGHTS, "uses full 16 budget when 20 lanterns placed (got %d)" % real_visible_omnis)
	_expect(not any_shadow_omni, "all lantern OmniLight3D keep shadow_enabled=false")

	# 7. P1 兩組構圖樣板載入無衝突
	var tpl_a: Array[Dictionary] = BuildingCatalog.template_night_cottage()
	island3.load_layout(tpl_a, true)
	_expect(island3.get_item_count() == tpl_a.size(), "template A (夜歸的小屋) loads all %d items cleanly" % tpl_a.size())
	var tpl_b: Array[Dictionary] = BuildingCatalog.template_hilltop_watchtower()
	island3.load_layout(tpl_b, true)
	_expect(island3.get_item_count() == tpl_b.size(), "template B (山頂守望台) loads all %d items cleanly" % tpl_b.size())

	# 8. M2-A：圍籬四向 [＋] 連續延長 3 格 + 自動連段 + Undo
	island3.load_layout([], true)
	island3.start_new_preview("wood_fence", Vector2i(3, 5), 0)
	var handles_init: Array[Dictionary] = island3.get_fence_extend_handles()
	_expect(handles_init.size() == 4, "isolated fence exposes 4 extend [+] directions (got %d)" % handles_init.size())
	_expect(island3.extend_fence_in_direction(Vector2i(1, 0)), "extend fence east -> (4,5)")
	_expect(island3.extend_fence_in_direction(Vector2i(1, 0)), "extend fence east -> (5,5)")
	_expect(island3.extend_fence_in_direction(Vector2i(0, 1)), "extend fence south -> (5,6)")
	_expect(island3.get_item_count() == 4, "4 connected fence segments placed via [+] extend (got %d)" % island3.get_item_count())
	_expect(island3.pending_gx == 5 and island3.pending_gz == 6, "focus advances to newest extended fence (5,6)")
	_expect(island3.undo_last(), "undo removes last extended fence")
	_expect(island3.get_item_count() == 3, "3 fences remain after undo")

	# 9. M2-A：樹木高度調整 (0.6x ~ 2.2x) + 存檔重開保留 + Undo 復原
	var pine_cell := Vector2i(0, 0)
	for gz_p: int in range(12):
		var found_p: bool = false
		for gx_p: int in range(12):
			if island3.grid.can_place(gx_p, gz_p, "pine_grove", 0):
				pine_cell = Vector2i(gx_p, gz_p)
				found_p = true
				break
		if found_p:
			break
	island3.start_new_preview("pine_grove", pine_cell, 0)
	island3.adjust_pending_height(0.6) # 1.0 -> 1.6
	_expect(is_equal_approx(island3.pending_height_scale, 1.6), "tree height adjusted to 1.6x (got %.2f)" % island3.pending_height_scale)
	_expect(island3.confirm_pending(), "confirm tall pine at %s" % str(pine_cell))
	var pine_uid: int = island3.grid.get_uid_at(pine_cell)
	_expect(is_equal_approx(float(island3.grid.get_item(pine_uid)["height_scale"]), 1.6), "committed pine keeps height_scale 1.6")
	# 再次提起調矮為 0.8x -> 存檔重開 -> 驗證仍為 0.8x
	_expect(island3.start_move_existing(pine_uid), "pick pine to adjust height")
	island3.set_pending_height(0.8)
	_expect(island3.confirm_pending(), "confirm pine height 0.8x")
	main3.call("save_committed_state")
	main3.queue_free()
	await _frames(2)

	var main4: Node3D = main_packed.instantiate() as Node3D
	main4.set("save_path", TEST_SAVE_PATH)
	main4.set("load_save_on_ready", true)
	root.add_child(main4)
	await _frames(3)
	var island4: IslandController = main4.get_node("%IslandPivot") as IslandController
	var pine_uid4: int = island4.grid.get_uid_at(pine_cell)
	_expect(pine_uid4 != -1 and is_equal_approx(float(island4.grid.get_item(pine_uid4)["height_scale"]), 0.8), "reloaded pine preserves height_scale 0.8x")

	# 10. M2-A：直接拖曳預覽物件滑格（不轉島）vs 拖曳空地（轉島）
	island4.start_new_preview("lantern_post", Vector2i(5, 5), 0)
	var cam4: Camera3D = (main4.get_node("CameraRig") as DioramaCamera).get_camera()
	var start_world: Vector3 = island4.to_global(IslandGrid.cell_to_local_center(5, 5, Vector2i.ONE))
	var dest_world: Vector3 = island4.to_global(IslandGrid.cell_to_local_center(7, 5, Vector2i.ONE))
	var start_scr: Vector2 = cam4.unproject_position(start_world)
	var dest_scr: Vector2 = cam4.unproject_position(dest_world)
	var yaw_before_item_drag: float = island4.rotation_degrees.y
	_push_touch(0, start_scr, true)
	_push_touch_drag(0, dest_scr)
	_push_touch(0, dest_scr, false)
	await _frames(1)
	_expect(island4.pending_gx == 7 and island4.pending_gz == 5, "dragging directly on pending item slides it to (7,5) (got %d,%d)" % [island4.pending_gx, island4.pending_gz])
	_expect(absf(island4.rotation_degrees.y - yaw_before_item_drag) < 0.01, "dragging pending item does not rotate island")

	# 11. M2-A2：HD-2D 移軸景深、火炬火焰粒子、螢火蟲與日光浮塵隨日夜切換
	var ghost_flame: GPUParticles3D = island4._ghost_item.find_child("FlameParticles", true, false) as GPUParticles3D
	_expect(ghost_flame != null and ghost_flame.emitting, "lantern preview ignites 3D flame particles")
	var ff_vfx: GPUParticles3D = main4.get_node("%FirefliesVFX") as GPUParticles3D
	var dm_vfx: GPUParticles3D = main4.get_node("%DayMotesVFX") as GPUParticles3D
	main4.call("apply_time_mode", "night", true)
	_expect(ff_vfx != null and ff_vfx.emitting and dm_vfx != null and not dm_vfx.emitting, "night mode emits fireflies and stops day motes")
	main4.call("apply_time_mode", "day", true)
	_expect(ff_vfx != null and not ff_vfx.emitting and dm_vfx != null and dm_vfx.emitting, "day mode emits day motes and stops fireflies")
	var attrs4: CameraAttributesPractical = cam4.attributes as CameraAttributesPractical
	_expect(attrs4 != null and attrs4.dof_blur_far_enabled and attrs4.dof_blur_near_enabled and attrs4.dof_blur_amount >= 0.18, "strong tilt-shift DoF enabled for diorama look")

	# 12. M2-B：FastNoiseLite 隨機水塘/高台/植披、水塘禁放、植披自動避讓、燈塔懸崖變形、神社/鳥居自動補地與種子存檔
	island4.set_terrain_seed(778899, true)
	island4.load_layout([], true)
	var water_cell := Vector2i(-1, -1)
	var flora_cell := Vector2i(-1, -1)
	var flat_inner_cell := Vector2i(-1, -1)
	var cliff_edge_cell := Vector2i(-1, -1)
	for gz_t: int in range(12):
		for gx_t: int in range(12):
			var c_t := Vector2i(gx_t, gz_t)
			if water_cell.x == -1 and island4.terrain.is_water(c_t):
				water_cell = c_t
			if flora_cell.x == -1 and island4.is_flora_visible_at(c_t):
				flora_cell = c_t
			if not island4.terrain.is_water(c_t):
				if cliff_edge_cell.x == -1 and island4.terrain.is_cliff_site(gx_t, gz_t, Vector2i.ONE):
					cliff_edge_cell = c_t
				elif flat_inner_cell.x == -1 and not island4.terrain.is_cliff_site(gx_t, gz_t, Vector2i.ONE):
					flat_inner_cell = c_t

	_expect(water_cell.x != -1, "FastNoiseLite terrain generates organic pond water cells")
	_expect(flora_cell.x != -1, "FastNoiseLite terrain generates decorative flora")
	_expect(cliff_edge_cell.x != -1 and flat_inner_cell.x != -1, "terrain has both cliff edge and flat inner sites")

	# 水塘格禁止放置普通建築
	_expect(not island4.grid.can_place(water_cell.x, water_cell.y, "pine_grove", 0), "cannot place pine_grove on water pond cell")

	# 建築放下時裝飾植披自動隱藏、拆除後長回
	island4.start_new_preview("lantern_post", flora_cell, 0)
	_expect(island4.confirm_pending(), "place lantern on flora cell")
	_expect(not island4.is_flora_visible_at(flora_cell), "decorative flora hides under placed building")
	var fl_uid: int = island4.grid.get_uid_at(flora_cell)
	island4.start_move_existing(fl_uid)
	_expect(island4.delete_pending_existing(), "remove lantern from flora cell")
	_expect(island4.is_flora_visible_at(flora_cell), "decorative flora regrows after building removed")

	# 燈塔放在平地 vs 懸崖邊自動切換 CliffExtension
	island4.start_new_preview("lighthouse", flat_inner_cell, 0)
	_expect(island4.confirm_pending(), "place lighthouse on flat inner cell")
	var lh_flat_uid: int = island4.grid.get_uid_at(flat_inner_cell)
	var lh_flat_node: BuildingItem = island4._item_nodes[lh_flat_uid] as BuildingItem
	_expect(not lh_flat_node.cliff_adapted, "lighthouse on flat inner ground keeps CliffExtension hidden")

	island4.start_new_preview("lighthouse", cliff_edge_cell, 0)
	_expect(island4.confirm_pending(), "place lighthouse on cliff edge cell")
	var lh_cliff_uid: int = island4.grid.get_uid_at(cliff_edge_cell)
	var lh_cliff_node: BuildingItem = island4._item_nodes[lh_cliff_uid] as BuildingItem
	_expect(lh_cliff_node.cliff_adapted, "lighthouse on cliff edge activates CliffExtension stone base")

	# 鳥居插下自動鋪設自身與前後格白砂參道，拆除後還原草地
	var torii_cell: Vector2i = flat_inner_cell + Vector2i(1, 0)
	if not island4.grid.can_place(torii_cell.x, torii_cell.y, "torii", 0):
		torii_cell = Vector2i(5, 5)
		island4.terrain.cells[torii_cell] = {"base_type": "grass", "elevation": 0, "flora": "none"}
		island4.terrain.cells[torii_cell + Vector2i(0, 1)] = {"base_type": "grass", "elevation": 0, "flora": "none"}
	island4.start_new_preview("torii", torii_cell, 0)
	_expect(island4.confirm_pending(), "place torii gate")
	_expect(island4.terrain.is_shrine_ground(torii_cell), "torii converts its own cell into shrine white-sand ground")
	var torii_uid: int = island4.grid.get_uid_at(torii_cell)
	island4.start_move_existing(torii_uid)
	_expect(island4.delete_pending_existing(), "remove torii gate")
	_expect(not island4.terrain.is_shrine_ground(torii_cell), "removing torii restores grass ground")

	# 地形種子隨存檔重開保留
	main4.call("save_committed_state")
	main4.queue_free()
	await _frames(2)
	var main5: Node3D = main_packed.instantiate() as Node3D
	main5.set("save_path", TEST_SAVE_PATH)
	main5.set("load_save_on_ready", true)
	root.add_child(main5)
	await _frames(3)
	var island5: IslandController = main5.get_node("%IslandPivot") as IslandController
	_expect(island5.terrain.terrain_seed == 778899, "reloaded island restores terrain_seed 778899")

	# 13. 回歸修正：挪動原物件時原物件切為真正 Alpha 半透明；按確認／拆除／點空白背景時 ItemBubble 確實關閉
	var hud5: CozyHud = main5.get_node("%Hud") as CozyHud
	var bubble5: Control = hud5.get_node("%ItemBubble") as Control
	var test_lh_uid: int = island5.grid.get_uid_at(flat_inner_cell)
	_expect(test_lh_uid != -1, "reloaded flat lighthouse exists for ghost/bubble regression")
	var orig_node: BuildingItem = island5._item_nodes[test_lh_uid] as BuildingItem
	var lamp_mesh: MeshInstance3D = orig_node.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name not in ["ContactShadow","LampHalo"])[0]
	var original_surface := lamp_mesh.get_surface_override_material(0)
	var original_override := lamp_mesh.material_override
	_expect(island5.start_move_existing(test_lh_uid), "pick lighthouse for ghost check")
	_expect(lamp_mesh.get_surface_override_material(0) == original_surface, "ghost preserves surface materials")
	_expect(orig_node.is_origin_ghost(), "original item switches to real alpha ghost while moving")
	_expect(bubble5.visible, "ItemBubble opens while editing")
	# 按確認後泡泡必須立刻關閉且原物件還原不透明
	_expect(island5.confirm_pending(), "confirm move closes bubble")
	_expect(lamp_mesh.material_override == original_override, "restore original material override")
	_expect(not orig_node.is_origin_ghost(), "original item restores opaque material after confirm")
	_expect(not bubble5.visible, "ItemBubble closes immediately after confirm")

	# 再次提起後按拆除，泡泡必須立刻關閉
	_expect(island5.start_move_existing(test_lh_uid), "pick lighthouse to test delete close")
	_expect(bubble5.visible, "ItemBubble opens again before delete")
	_expect(island5.delete_pending_existing(), "delete lighthouse")
	_expect(not bubble5.visible, "ItemBubble closes immediately after delete")

	# 編輯態點擊島外空白天空，泡泡自動取消關閉
	island5.start_new_preview("lantern_post", flat_inner_cell, 0)
	_expect(bubble5.visible, "ItemBubble opens for new preview")
	main5.call("_handle_island_tap", Vector2(24, 360))
	_expect(not island5.is_editing() and not bubble5.visible, "tapping empty sky outside island dismisses ItemBubble")

	# 14. /game-feel 驗收：建築從上往下放 → 落地觸發塵土飛揚 + Camera Trauma 微震且衰減；PixelPostQuad 已掛載
	var cam_rig5: DioramaCamera = main5.get_node("CameraRig") as DioramaCamera
	var post_quad5: MeshInstance3D = cam_rig5.get_node_or_null("TiltPivot/Camera3D/PixelPostQuad") as MeshInstance3D
	_expect(post_quad5 != null and post_quad5.visible, "PixelPostQuad outline post-process is mounted and active")
	var dust_before: int = island5.get_dust_burst_count()
	island5.start_new_preview("lantern_post", flat_inner_cell, 0)
	_expect(island5.confirm_pending(), "confirm lantern drop-in")
	# 等待 0.15s 落地（用真實短等讓 Tween 跑完）
	await _until(func() -> bool: return island5.get_dust_burst_count() > dust_before, "landing dust burst fires on drop-in impact", 2.0)
	_expect(island5.get_dust_burst_count() > dust_before, "landing dust burst spawned")
	var burst := island5.get_node("BuildingsRoot/LandingDust") as GPUParticles3D
	for particles: GPUParticles3D in [burst, main5.get_node("%FirefliesVFX"), main5.get_node("%DayMotesVFX")]:
		var process_material := particles.process_material as ParticleProcessMaterial
		var ramp := process_material.color_ramp as GradientTexture1D
		var cube := particles.draw_pass_1 as BoxMesh
		_expect(cube.size.x * process_material.scale_max < 0.055, "small motes " + particles.name)
		_expect(ramp.gradient.sample(1.0).a == 0.0, "fade out " + particles.name)
	_expect(cam_rig5.get_trauma() > 0.0, "camera receives subtle trauma shake on building landing")

	# 15. 可擴張島嶼 (12->16->20)、3D AABB 精準點中邊角/高台小屋、地形雕刻即時連動燈塔懸崖基座
	var corner_cell := Vector2i(0, 0)
	island5.terrain.cells[corner_cell] = {"base_type": "cliff", "elevation": 2, "flora": "none"}
	island5.terrain.cells[Vector2i(1, 0)] = {"base_type": "cliff", "elevation": 2, "flora": "none"}
	island5.terrain.cells[Vector2i(0, 1)] = {"base_type": "cliff", "elevation": 2, "flora": "none"}
	island5.terrain.cells[Vector2i(1, 1)] = {"base_type": "cliff", "elevation": 2, "flora": "none"}
	island5.load_layout([
		{"id": "cottage", "gx": 0, "gz": 0, "rot": 0},
		{"id": "lighthouse", "gx": 5, "gz": 5, "rot": 0},
	], true)
	island5.terrain.cells[Vector2i(5, 5)] = {"base_type": "grass", "elevation": 0, "flora": "none"}
	for nb_d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		island5.terrain.cells[Vector2i(5, 5) + nb_d] = {"base_type": "grass", "elevation": 0, "flora": "none"}
	island5._rebuild_terrain_visuals()
	island5._rebuild_all_nodes()
	await _frames(1)

	# 測試點擊放在 (0,0) 高台 2 層的小屋屋頂：3D AABB 必須精準點中該小屋
	var cot_edge_uid: int = island5.grid.get_uid_at(Vector2i(0, 0))
	var cot_edge_node: BuildingItem = island5._item_nodes[cot_edge_uid] as BuildingItem
	var cam5: Camera3D = cam_rig5.get_camera()
	var roof_world: Vector3 = island5.to_global(cot_edge_node.position + Vector3(0.0, 1.3, 0.0))
	var picked_uid: int = island5.pick_building_at_screen(cam5, cam5.unproject_position(roof_world))
	_expect(picked_uid == cot_edge_uid, "3D AABB picking hits elevated corner cottage roof accurately")

	# 測試地形雕刻「升地形」：把平地燈塔 (5,5) 腳下抬高成高台 -> 燈塔立刻自動展開懸崖石基！
	var lh_mid_uid: int = island5.grid.get_uid_at(Vector2i(5, 5))
	var lh_mid_node: BuildingItem = island5._item_nodes[lh_mid_uid] as BuildingItem
	var visual := lh_mid_node.get_node("Visual") as Node3D
	var rest := visual.transform
	var arrivals: Array[int] = []
	lh_mid_node.play_drop_in(func(): arrivals.append(1))
	await _frames(2)
	lh_mid_node.play_drop_in(func(): arrivals.append(2))
	_expect(visual.position.y > rest.origin.y and visual.scale == rest.basis.get_scale(), "rigid drop")
	await _frames(24)
	_expect(visual.transform.is_equal_approx(rest) and arrivals == [2], "interrupted placement lands once at rest")
	UiAnim.motion_scale = 0.0
	lh_mid_node.play_drop_in(func(): arrivals.append(3))
	var dust_count := island5.get_dust_burst_count()
	island5._spawn_landing_dust(Vector3.ZERO, Vector2i.ONE)
	_expect(arrivals == [2, 3] and visual.transform.is_equal_approx(rest) and island5.get_dust_burst_count() == dust_count, "reduced motion settles immediately without dust")
	UiAnim.motion_scale = 1.0
	_expect(not lh_mid_node.cliff_adapted, "lighthouse starts non-cliff on flat grass (5,5)")
	island5.set_sculpt_tool("raise")
	_expect(island5.sculpt_at_cell(Vector2i(5, 5)), "sculpt raise elevates cell (5,5)")
	_expect(main5._sfx_place.stream == main5._sculpt_sounds["raise"], "rising earth cue")
	_expect(lh_mid_node.cliff_adapted, "sculpting cell under lighthouse immediately activates CliffExtension")
	_expect(lh_mid_node.position.y > 0.5, "lighthouse rises with sculpted terrain elevation")

	# 測試地形雕刻「挖水塘」
	island5.set_sculpt_tool("water")
	_expect(island5.sculpt_at_cell(Vector2i(4, 5)), "sculpt water digs pond at (4,5)")
	_expect(main5._sfx_place.stream == main5._sculpt_sounds["water"], "water cue")
	_expect(island5.terrain.is_water(Vector2i(4, 5)), "cell (4,5) is now water")
	island5.set_sculpt_tool("none")

	# 測試舊存檔 12 -> 16 -> 20 -> 24 -> 28 -> 32 擴島，原有建築留在中央
	_expect(island5.expand_island(), "expand island 12 -> 16")
	_expect(island5.terrain.grid_size == 16 and island5.grid.grid_size == 16, "grid_size becomes 16")
	_expect(island5.grid.get_uid_at(Vector2i(2, 2)) == cot_edge_uid, "cottage shifted cleanly by +2 to (2,2)")
	_expect(island5.expand_island(), "expand island 16 -> 20")
	_expect(island5.expand_island(), "expand island 20 -> 24")
	_expect(island5.expand_island(), "expand island 24 -> 28")
	_expect(island5.expand_island(), "expand island 28 -> 32")

	_expect(island5.grid.get_uid_at(Vector2i(10, 10)) == cot_edge_uid, "cottage remains centered after five expansions")
	for size in [36, 40, 44, 48]:
		_expect(island5.expand_island() and island5.terrain.grid_size == size, "expand to %d" % size)
	_expect(not island5.expand_island(), "cannot expand beyond 48")

	# 存檔重開驗證 48×48 尺寸與雕刻水塘/高台完整保留
	main5.call("save_committed_state")
	main5.queue_free()
	await _frames(2)
	var main6: Node3D = main_packed.instantiate() as Node3D
	main6.set("save_path", TEST_SAVE_PATH)
	main6.set("load_save_on_ready", true)
	root.add_child(main6)
	await _frames(3)
	var island6: IslandController = main6.get_node("%IslandPivot") as IslandController
	_expect(island6.get_node("IslandBody").get_aabb().size.y > rock_bounds.size.y, "expanded island keeps a deeper rock base after load")
	_expect(island6.terrain.grid_size == 48, "reloaded island preserves expanded 48x48 size")
	_expect(island6.terrain.get_elevation(Vector2i(23, 23)) >= 1, "reloaded island preserves sculpted elevation at shifted (23,23)")
	_expect(island6.terrain.is_water(Vector2i(22, 23)), "reloaded island preserves sculpted water at shifted (22,23)")
	_expect(island6.find_child("SmoothTerrainMesh", true, false) != null, "smooth continuous heightfield terrain mesh is built")
	_expect(island6.find_child("ContinuousWaterPlane", true, false) != null, "continuous opaque water plane is built")

	# 16. 向下相容舊版存檔（不含 terrain_cells 與 grid_size 欄位）不報錯
	var legacy_json: String = "{\"version\":1,\"auto_rotate\":true,\"time_of_day\":\"night\",\"items\":[]}"
	var legacy_path: String = "user://test_cozy_isle_legacy.json"
	var af = load("res://addons/proto_kit/atomic_file.gd")
	af.write_text(legacy_path, legacy_json)
	var loaded_legacy: Dictionary = IslandSave.load_state(legacy_path)
	_expect(not loaded_legacy.is_empty() and int(loaded_legacy["grid_size"]) == 12, "legacy save without terrain_cells loads cleanly")
	IslandSave.delete_save(legacy_path)

	var hud6: CozyHud = main6.get_node("%Hud") as CozyHud
	_expect(hud6 != null and not hud6.is_build_drawer_open(), "build drawer starts collapsed for clean view")
	hud6.set_build_drawer_open(true)
	_expect(hud6.is_build_drawer_open(), "build drawer opens when Build button toggled")
	var cards_grid: Container = hud6.get_node("%CardsRow") as Container
	_expect(cards_grid != null and cards_grid.get_child_count() == BuildingCatalog.ITEMS.size(), "build drawer shows all catalog cards in the top-level category")
	(hud6.get_node("%CategoryNature") as Button).pressed.emit()
	await _frames(1)
	_expect(cards_grid.get_child_count() == 3, "nature category filters to three cards")
	await _pad(JOY_BUTTON_B)
	_expect(hud6.get_node("%CategoryNature").has_focus(), "B returns to nature from the filtered cards")
	await _pad(JOY_BUTTON_B)
	_expect(not hud6.is_build_drawer_open(), "second B closes the filtered drawer")
	hud6.set_build_drawer_open(true)
	(hud6.get_node("%CategoryAll") as Button).pressed.emit()
	await _frames(1)
	_expect(cards_grid.get_child_count() == BuildingCatalog.ITEMS.size(), "returning to all restores every card")
	var cancel_to_category := InputEventAction.new()
	cancel_to_category.action = "ui_cancel"
	cancel_to_category.pressed = true
	root.push_input(cancel_to_category, true)
	_expect((hud6.get_node("%CategoryAll") as Button).has_focus(), "Esc backs from cards to the active category")
	root.push_input(cancel_to_category, true)
	_expect(not hud6.is_build_drawer_open(), "second Esc closes the build drawer")
	hud6.set_build_drawer_open(false)
	_expect(not hud6.is_build_drawer_open(), "build drawer closes cleanly")

	# 清理測試存檔
	main6.queue_free()
	await _frames(1)
	IslandSave.delete_save(TEST_SAVE_PATH)
	IslandSave.delete_save(TEST_STARTER_SAVE_PATH)
	_finish("COZY ISLE POC")


func _find_snapshot_item(items: Array[Dictionary], item_id: String) -> Dictionary:
	for item: Dictionary in items:
		if str(item.get("id", "")) == item_id:
			return item
	return {}


func _terrain_mesh_vertex_height(island: IslandController, cell: Vector2i) -> float:
	var terrain_node := island.find_child("SmoothTerrainMesh", true, false) as MeshInstance3D
	if terrain_node == null or not (terrain_node.mesh is ArrayMesh):
		return NAN
	var arrays: Array = (terrain_node.mesh as ArrayMesh).surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var half: float = float(island.terrain.grid_size) * 0.5
	var expected_x: float = -half + float(cell.x) + 0.5
	var expected_z: float = -half + float(cell.y) + 0.5
	for vertex: Vector3 in vertices:
		if is_equal_approx(vertex.x, expected_x) and is_equal_approx(vertex.z, expected_z):
			return vertex.y
	return NAN


func _push_touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _push_touch_drag(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = pos
	root.push_input(ev, true)


func _pad(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		root.push_input(event, true)
		await _frames(2)
