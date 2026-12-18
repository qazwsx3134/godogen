extends Node3D

const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const Synth = preload("res://addons/proto_kit/synth.gd")
const Haptics = preload("res://addons/proto_kit/haptics.gd")

const TAP_DRAG_THRESHOLD_PX: float = 12.0
const ORBIT_DEG_PER_PX: float = 0.28

@export var save_path: String = IslandSave.DEFAULT_PATH
@export var load_save_on_ready: bool = true

@export_range(10.0, 180.0) var zen_phase_seconds := 32.0
var _zen_original := ""
var _zen_home: Vector3
var _zen_fov: float
var _zen_blend := 0.0
var _zen_focus: Vector3
var _zen_elapsed := 0.0
var time_of_day: String = "day"
var prompt_dismissed: bool = true

var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _camera_rig: DioramaCamera = null
var _island: IslandController = null
var _hud: CozyHud = null
var _collection_book: CollectionBook = null
var _sfx_place: AudioStreamPlayer = null
var _sculpt_sounds: Dictionary
var _place_sound: AudioStream
var _sfx_nudge: AudioStreamPlayer = null
var _sfx_remove: AudioStreamPlayer = null
var _fireflies_vfx: GPUParticles3D = null
var _day_motes_vfx: GPUParticles3D = null
var _ambient_vfx_enabled: bool = true
var _dev_panel: Node = null
var _haptics: RefCounted = null

## 觸控與滑鼠手勢狀態（含雙指縮放 Pinch Guard ＋ 物件拖曳滑格模式）
var _active_touches: Dictionary = {} # touch_index -> Vector2
var _gesture_poisoned: bool = false
var _pinch_prev_dist: float = 0.0
var _single_start_pos: Vector2 = Vector2.ZERO
var _single_last_pos: Vector2 = Vector2.ZERO
var _single_dragging: bool = false
var _dragging_pending_item: bool = false

var _mouse_orbit := false
var _mouse_down: bool = false
var _mouse_start_pos: Vector2 = Vector2.ZERO
var _mouse_last_pos: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false
var _mouse_dragging_pending: bool = false
var _light_tween: Tween = null


func _ready() -> void:
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	_fill_light = get_node_or_null("FillLight") as DirectionalLight3D
	_camera_rig = get_node_or_null("CameraRig") as DioramaCamera
	_island = get_node_or_null("%IslandPivot") as IslandController
	_hud = get_node_or_null("%Hud") as CozyHud
	_collection_book = get_node_or_null("CollectionBook") as CollectionBook
	_sfx_place = get_node_or_null("%SfxPlace") as AudioStreamPlayer
	_sfx_nudge = get_node_or_null("%SfxNudge") as AudioStreamPlayer
	_sfx_remove = get_node_or_null("%SfxRemove") as AudioStreamPlayer
	_fireflies_vfx = get_node_or_null("%FirefliesVFX") as GPUParticles3D
	_day_motes_vfx = get_node_or_null("%DayMotesVFX") as GPUParticles3D
	_haptics = Haptics.new()

	_setup_synth_sfx()
	_connect_signals()
	if load_save_on_ready:
		_load_from_disk_or_starter()
	else:
		apply_time_mode("day", true)
		_refresh_hud()
	_setup_dev_panel()


func _on_zen_changed(enabled: bool) -> void:
	_zen_elapsed = 0.0
	if enabled:
		_zen_original = time_of_day
		_zen_home = _camera_rig.position
		_zen_fov = _camera_rig.fov_degrees
		_zen_blend = 0.0
		_zen_focus = Vector3.ZERO
		for item in _island.grid.export_snapshot():
			if item.id == "shrine":
				_zen_focus = IslandGrid.cell_to_local_center(item.gx, item.gz, Vector2i(2,2), _island.grid.grid_size)
				_zen_focus.z += 3.5
				_zen_focus.y = 1.0
				break
	elif not _zen_original.is_empty():
		var original := _zen_original
		_camera_rig.position = _zen_home
		_camera_rig.fov_degrees = _zen_fov
		_zen_original = ""
		apply_time_mode(original)


func _process(delta: float) -> void:
	if not _zen_original.is_empty():
		_zen_elapsed += delta
		_zen_blend = 1.0 if UiAnim.motion_scale == 0.0 else minf(1.0, _zen_blend + delta * 0.5)
		var weight := smoothstep(0.0, 1.0, _zen_blend)
		_camera_rig.position = _zen_home.lerp(_island.to_global(_zen_focus), weight)
		_camera_rig.fov_degrees = lerpf(_zen_fov, 10.0, weight)
		if _zen_elapsed >= zen_phase_seconds:
			_zen_elapsed = fmod(_zen_elapsed, zen_phase_seconds)
			var index := LightingPresets.ORDER.find(time_of_day)
			apply_time_mode(LightingPresets.ORDER[(index + 1) % LightingPresets.ORDER.size()])
	_sync_world_space_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_committed_state()


func _connect_signals() -> void:
	if _island != null:
		_island.state_changed.connect(_refresh_hud)
		_island.pending_changed.connect(_on_pending_changed)
		_island.item_committed.connect(_on_item_committed)
		_island.sculpted.connect(_on_sculpted)
		_island.item_landed.connect(_on_item_landed)
		_island.item_removed.connect(_on_item_removed)
	if _collection_book != null:
		_collection_book.discovered.connect(_on_collection_discovered)
		_collection_book.balance_changed.connect(_on_collection_balance_changed)
	if _hud != null:
		_hud.auto_rotate_toggled.connect(_on_auto_rotate_toggled)
		_hud.zen_changed.connect(_on_zen_changed)
		_hud.time_cycle_pressed.connect(_on_time_cycle_pressed)
		_hud.regen_terrain_pressed.connect(_on_regen_terrain_pressed)
		_hud.expand_island_pressed.connect(_on_expand_island_pressed)
		_hud.sculpt_tool_toggled.connect(_on_sculpt_tool_toggled)
		_hud.building_card_chosen.connect(_on_card_chosen)
		_hud.building_card_drag_started.connect(_on_card_drag_started)
		_hud.pending_confirm_pressed.connect(_on_pending_confirm)
		_hud.pending_rotate_pressed.connect(_on_pending_rotate)
		_hud.pending_delete_pressed.connect(_on_pending_delete)
		_hud.pending_cancel_pressed.connect(_on_pending_cancel)
		_hud.tree_height_changed.connect(_on_tree_height_changed)
		_hud.fence_extend_pressed.connect(_on_fence_extend_pressed)
		_hud.undo_pressed.connect(_on_undo)
		_hud.clear_confirmed.connect(_on_clear_confirmed)


func _setup_synth_sfx() -> void:
	_sculpt_sounds = {
		"raise": Synth.ramp(180.0, 350.0, 0.105, 0.24, 0.045),
		"lower": Synth.ramp(260.0, 112.0, 0.12, 0.24, 0.06),
		"water": Synth.ramp(445.0, 915.0, 0.135, 0.20, 0.015),
	}
	if _sfx_place != null and _sfx_place.stream == null:
		# 建築落地沉穩木質「咚！」音效
		_sfx_place.stream = Synth.ramp(185.0, 72.0, 0.14, 0.42, 0.04, 1.8)
	if _sfx_place:
		_place_sound = _sfx_place.stream
	if _sfx_nudge != null and _sfx_nudge.stream == null:
		_sfx_nudge.stream = Synth.ramp(480.0, 560.0, 0.055, 0.18, 0.04, 1.2)
	if _sfx_remove != null and _sfx_remove.stream == null:
		_sfx_remove.stream = Synth.ramp(340.0, 170.0, 0.10, 0.24, 0.04, 1.3)


func _load_from_disk_or_starter() -> void:
	var loaded: Dictionary = IslandSave.load_state(save_path)
	if not loaded.is_empty():
		if _collection_book != null:
			_collection_book.load_progress(loaded.get("collection", {}) as Dictionary)
		prompt_dismissed = bool(loaded.get("prompt_dismissed", true))
		if _island != null:
			_island.load_terrain_from_save(
				int(loaded.get("grid_size", 12)),
				int(loaded.get("terrain_seed", 20261211)),
				loaded.get("terrain_cells", {})
			)
			_island.set_auto_rotate(bool(loaded.get("auto_rotate", true)))
			_island.load_layout(loaded.get("items", []), true)
		apply_time_mode(str(loaded.get("time_of_day", "day")), true)
		# A v1 save written before the collection block gets one safe migration
		# pass.  Current saves trust their permanent collection snapshot; this
		# prevents reloading a starter layout from ever granting a new reward.
		if _collection_book != null and not bool(loaded.get("collection_present", false)):
			_collection_book.reconcile_layout(_island.grid.export_snapshot(), _island.terrain)
			save_committed_state()
	else:
		if _collection_book != null:
			_collection_book.reset_progress()
		if _island != null:
			_island.terrain.generate(20261211, IslandTerrain.GARDEN_SIZE)
			_island.terrain.plant_river_garden()
			# Keep the central building heart empty and give the island a few inhabited edge clusters.
			_flatten_starter_footprint(Vector2i(3, 10), Vector2i(3, 3))
			_flatten_starter_footprint(Vector2i(6, 8), Vector2i.ONE)
			_flatten_starter_footprint(Vector2i(6, 10), Vector2i.ONE)
			_flatten_starter_footprint(Vector2i(2, 2), Vector2i(3, 3))
			_flatten_starter_footprint(Vector2i(16, 14), Vector2i(2, 2))
			_flatten_starter_footprint(Vector2i(16, 10), Vector2i(2, 2))
			_flatten_starter_footprint(Vector2i(19, 10), Vector2i(3, 3))
			_flatten_starter_footprint(Vector2i(18, 12), Vector2i.ONE)
			var margin := _island.terrain.grow_valley()
			_island.refresh_terrain_visuals()
			_island.set_auto_rotate(false)
			var homes := [
				{"id": "shrine", "gx": 10, "gz": 1, "rot": 0},
				{"id": "torii", "gx": 11, "gz": 4, "rot": 0},
				{"id": "torii", "gx": 11, "gz": 7, "rot": 0},
				{"id": "lantern_post", "gx": 12, "gz": 3, "rot": 0},
				{"id": "lantern_post", "gx": 10, "gz": 5, "rot": 0},
				{"id": "lantern_post", "gx": 12, "gz": 7, "rot": 0},
				{"id": "lantern_post", "gx": 7, "gz": 12, "rot": 0},
				{"id": "lantern_post", "gx": 14, "gz": 17, "rot": 0},
				{"id": "ancient_grove", "gx": 3, "gz": 10, "rot": 0},
				{"id": "garden_pavilion", "gx": 16, "gz": 14, "rot": 1},
				{"id": "hillside_home", "gx": 16, "gz": 10, "rot": 0},
				{"id": "island_inn", "gx": 19, "gz": 10, "rot": 0},
				{"id": "windmill", "gx": 2, "gz": 2, "rot": 0},
				{"id": "lantern_post", "gx": 18, "gz": 12, "rot": 0},
				{"id": "pine_grove", "gx": 6, "gz": 8, "rot": 0, "height_scale": 1.2},
				{"id": "pine_grove", "gx": 6, "gz": 10, "rot": 1, "height_scale": 0.9},
			]
			for item in homes:
				item.gx += margin
				item.gz += margin
			_island.load_layout(homes, true)
		apply_time_mode("sunset", true)
	_refresh_hud()


func _flatten_starter_footprint(origin: Vector2i, footprint: Vector2i) -> void:
	if _island == null:
		return
	for gz: int in range(origin.y, origin.y + footprint.y):
		for gx: int in range(origin.x, origin.x + footprint.x):
			var cell := Vector2i(gx, gz)
			if _island.terrain.cells.has(cell):
				_island.terrain.cells[cell] = {"base_type": "grass", "elevation": 0, "flora": "none"}


## 僅保存已確認（Committed）狀態；Pending 預覽中的物件絕不寫入存檔
func save_committed_state() -> Error:
	if _island == null:
		return ERR_UNCONFIGURED
	var payload: Dictionary = {
		"grid_size": _island.terrain.grid_size,
		"terrain_seed": _island.terrain.terrain_seed,
		"terrain_cells": _island.terrain.export_terrain_edits(),
		"auto_rotate": _island.auto_rotate_enabled,
		"time_of_day": time_of_day if _zen_original.is_empty() else _zen_original,
		"prompt_dismissed": prompt_dismissed,
		"items": _island.grid.export_snapshot(),
	}
	if _collection_book != null:
		payload["collection"] = _collection_book.export_progress()
	var error := IslandSave.save_state(payload, save_path)
	if _hud != null:
		_hud.set_save_status("" if error == OK else "尚未儲存，稍後會重試")
	return error


func _sync_world_space_ui() -> void:
	if _hud == null or _island == null or _camera_rig == null:
		return
	var cam: Camera3D = _camera_rig.get_camera()
	if cam == null:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if _island.is_editing() and not _hud.is_zen_mode():
		var anchor: Vector3 = _island.get_pending_world_anchor()
		if not cam.is_position_behind(anchor):
			_hud.update_bubble_screen_position(cam.unproject_position(anchor), vp_size)
		_hud.update_fence_handles(_island.get_fence_extend_handles(), cam, vp_size)
	else:
		_hud.hide_fence_handles()


## 從下方建築卡片直接拖曳出來時，進入新預覽並直接接管拖曳滑格
func _on_card_drag_started(item_id: String, screen_pos: Vector2) -> void:
	if _island == null or _camera_rig == null:
		return
	var pick: Dictionary = _island.screen_to_island_cell(_camera_rig.get_camera(), screen_pos)
	var start_cell: Vector2i = pick["cell"] if bool(pick.get("hit", false)) else _view_cell()
	_island.start_new_preview(item_id, start_cell, 0)
	_mouse_down = true
	_mouse_dragging = true
	_mouse_dragging_pending = true
	_dragging_pending_item = true
	_play_sfx(_sfx_nudge)


func _unhandled_input(event: InputEvent) -> void:
	if _hud != null and _hud.is_modal_open():
		return

	if _island != null and _island.is_editing() and not _hud.is_zen_mode():
		var step := Vector2i.ZERO
		if event.is_action_pressed("ui_left", true):
			step = Vector2i.LEFT
		elif event.is_action_pressed("ui_right", true):
			step = Vector2i.RIGHT
		elif event.is_action_pressed("ui_up", true):
			step = Vector2i.UP
		elif event.is_action_pressed("ui_down", true):
			step = Vector2i.DOWN
		if step != Vector2i.ZERO:
			_island.move_pending_to_cell(Vector2i(_island.pending_gx, _island.pending_gz) + step)
			return
		if event.is_action_pressed("ui_cancel"):
			_on_pending_cancel()
			_hud.get_node("%BuildToggleBtn").grab_focus()
			return
		if event.is_action_pressed("ui_accept"):
			_on_pending_confirm()
			if not _island.is_editing():
				_hud.get_node("%BuildToggleBtn").grab_focus()
			return
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X and event.pressed:
			_on_pending_rotate()
			return
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
		return
	if event is InputEventScreenDrag:
		_handle_touch_drag(event as InputEventScreenDrag)
		return
	if event is InputEventPanGesture:
		_pan(event.position, event.position - event.delta * 12.0)
		return
	if event is InputEventMagnifyGesture:
		var mag: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		if _camera_rig != null:
			_camera_rig.zoom_factor(mag.factor)
		return
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
		return
	if event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.keycode == KEY_HOME:
			_hud.set_zen_mode(false)
			_camera_rig.position = Vector3(0, 0.4, 0)
			_camera_rig.set_distance_immediate(64.0)
		elif key_ev.keycode == KEY_R and _island != null and _island.is_editing():
			_on_pending_rotate()
		elif key_ev.keycode == KEY_ESCAPE and _island != null and _island.is_editing():
			_on_pending_cancel()
		elif (key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_SPACE) and _island != null and _island.is_editing():
			_on_pending_confirm()


func _handle_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		if _active_touches.is_empty() and _hud != null and _hud.is_point_over_ui(ev.position):
			return
		_active_touches[ev.index] = ev.position
		if _active_touches.size() >= 2:
			_gesture_poisoned = true
			_single_dragging = false
			_dragging_pending_item = false
			_pinch_prev_dist = _compute_touch_distance()
		else:
			_single_start_pos = ev.position
			_single_last_pos = ev.position
			_single_dragging = false
			_dragging_pending_item = _is_screen_pos_on_pending(ev.position)
	else:
		if not _active_touches.has(ev.index):
			if _dragging_pending_item:
				_dragging_pending_item = false
			return
		var was_poisoned: bool = _gesture_poisoned
		var was_dragging: bool = _single_dragging
		var was_item_drag: bool = _dragging_pending_item
		_active_touches.erase(ev.index)
		if _active_touches.is_empty():
			_gesture_poisoned = false
			_single_dragging = false
			_dragging_pending_item = false
			_pinch_prev_dist = 0.0
			if not was_poisoned and not was_dragging and not was_item_drag:
				_handle_island_tap(ev.position)
		elif _active_touches.size() < 2:
			_pinch_prev_dist = 0.0


func _handle_touch_drag(ev: InputEventScreenDrag) -> void:
	if _dragging_pending_item and not _gesture_poisoned:
		_drag_pending_to_screen(ev.position)
		return
	if not _active_touches.has(ev.index):
		return
	var old_span := _touch_span()
	_active_touches[ev.index] = ev.position
	if _active_touches.size() >= 2:
		_gesture_poisoned = true
		_dragging_pending_item = false
		var dist: float = _compute_touch_distance()
		if _pinch_prev_dist > 10.0 and dist > 10.0 and _camera_rig != null:
			_camera_rig.zoom_factor(dist / _pinch_prev_dist)
			_orbit(-rad_to_deg(old_span.angle_to(_touch_span())))
		_pinch_prev_dist = dist
		return
	if _gesture_poisoned:
		return
	if ev.position.distance_to(_single_start_pos) >= TAP_DRAG_THRESHOLD_PX:
		_single_dragging = true
	if _single_dragging and _island != null:
		_pan(_single_last_pos, ev.position)
	_single_last_pos = ev.position


func _touch_span() -> Vector2:
	if _active_touches.size() < 2:
		return Vector2.ZERO
	var pts := _active_touches.values()
	return pts[1] - pts[0]


func _compute_touch_distance() -> float:
	return _touch_span().length()


func _orbit(degrees: float) -> void:
	if is_zero_approx(degrees):
		return
	var focus := _island.to_local(_camera_rig.global_position)
	_island.rotate_manual(degrees)
	_camera_rig.global_position = _island.to_global(focus)


func _pan(previous: Vector2, current: Vector2) -> void:
	if _hud.is_zen_mode():
		_hud.set_zen_mode(false)
	if _island.auto_rotate_enabled:
		_island.set_auto_rotate(false)
	var cam := _camera_rig.get_camera()
	var ground := Plane(Vector3.UP, 0.0)
	var start = ground.intersects_ray(cam.project_ray_origin(previous), cam.project_ray_normal(previous))
	var end = ground.intersects_ray(cam.project_ray_origin(current), cam.project_ray_normal(current))
	if start == null or end == null:
		return
	var focus := _island.to_local(_camera_rig.global_position + (start - end))
	var limit := _island.terrain.get_half_extent() - 0.5
	focus.x = clampf(focus.x, -limit, limit)
	focus.z = clampf(focus.z, -limit, limit)
	_camera_rig.global_position = _island.to_global(focus)


func _view_cell() -> Vector2i:
	var focus := _island.to_local(_camera_rig.global_position)
	return IslandGrid.local_to_cell(focus, _island.grid.grid_size)


func _handle_mouse_button(ev: InputEventMouseButton) -> void:
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
		if _camera_rig != null:
			_camera_rig.zoom_by(-2.6)
		return
	if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
		if _camera_rig != null:
			_camera_rig.zoom_by(2.6)
		return
	if ev.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_orbit = ev.pressed
		_mouse_last_pos = ev.position
		return
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed:
		if _hud != null and _hud.is_point_over_ui(ev.position):
			return
		_mouse_down = true
		_mouse_start_pos = ev.position
		_mouse_last_pos = ev.position
		_mouse_dragging = false
		_mouse_dragging_pending = _is_screen_pos_on_pending(ev.position)
	else:
		if not _mouse_down:
			return
		var was_dragging: bool = _mouse_dragging
		var was_item_drag: bool = _mouse_dragging_pending
		_mouse_down = false
		_mouse_dragging = false
		_mouse_dragging_pending = false
		_dragging_pending_item = false
		if not was_dragging and not was_item_drag:
			_handle_island_tap(ev.position)


func _handle_mouse_motion(ev: InputEventMouseMotion) -> void:
	if _island.is_sculpting():
		var pick := _island.screen_to_island_cell(_camera_rig.get_camera(), ev.position)
		_island.point_at_cell(pick.cell if pick.hit else Vector2i(-2, -2))
	if _mouse_orbit:
		_orbit((ev.position.x - _mouse_last_pos.x) * ORBIT_DEG_PER_PX)
		_mouse_last_pos = ev.position
		return
	if not _mouse_down:
		return
	if _mouse_dragging_pending:
		if ev.position.distance_to(_mouse_start_pos) >= 4.0:
			_mouse_dragging = true
		_drag_pending_to_screen(ev.position)
		return
	if ev.position.distance_to(_mouse_start_pos) >= TAP_DRAG_THRESHOLD_PX:
		_mouse_dragging = true
	if _mouse_dragging and _island != null:
		_pan(_mouse_last_pos, ev.position)
	_mouse_last_pos = ev.position


func _is_screen_pos_on_pending(screen_pos: Vector2) -> bool:
	if _island == null or _camera_rig == null or not _island.is_editing():
		return false
	var pick: Dictionary = _island.screen_to_island_cell(_camera_rig.get_camera(), screen_pos)
	if not bool(pick.get("hit", false)):
		return false
	return _island.is_cell_in_pending_footprint(pick["cell"])


func _drag_pending_to_screen(screen_pos: Vector2) -> void:
	if _island == null or _camera_rig == null or not _island.is_editing():
		return
	var pick: Dictionary = _island.screen_to_island_cell(_camera_rig.get_camera(), screen_pos)
	if not bool(pick.get("hit", false)):
		return
	var prev_x: int = _island.pending_gx
	var prev_z: int = _island.pending_gz
	_island.move_pending_to_cell(pick["cell"])
	if _island.pending_gx != prev_x or _island.pending_gz != prev_z:
		_play_sfx(_sfx_nudge)


func _handle_island_tap(screen_pos: Vector2) -> void:
	if _island == null or _camera_rig == null:
		return
	if _hud != null and _hud.is_zen_mode():
		return
	var cam: Camera3D = _camera_rig.get_camera()

	# 1. 地形雕刻模式：點島上任意格抬高／降低／挖水塘，點島外空白結束雕刻
	if _island.is_sculpting():
		var spick: Dictionary = _island.screen_to_island_cell(cam, screen_pos)
		if not bool(spick.get("hit", false)):
			_island.set_sculpt_tool("none")
			return
		if _island.sculpt_at_cell(spick["cell"]):
			save_committed_state()
		return

	# 2. 建築編輯態：點島面移動預覽，點島外空白直接取消關閉泡泡
	if _island.is_editing():
		var pick: Dictionary = _island.screen_to_island_cell(cam, screen_pos)
		if not bool(pick.get("hit", false)):
			_island.cancel_pending()
			return
		_island.move_pending_to_cell(pick["cell"])
		_play_sfx(_sfx_nudge)
		return

	# 3. 自由觀賞態：先用 3D AABB 射線精準點選建築（高台與島邊角落點屋頂都 100% 命中！）
	var hit_uid: int = _island.pick_building_at_screen(cam, screen_pos)
	if hit_uid != -1:
		_island.start_move_existing(hit_uid)
		_play_sfx(_sfx_nudge)
		return
	var gpick: Dictionary = _island.screen_to_island_cell(cam, screen_pos)
	if bool(gpick.get("hit", false)):
		var uid: int = _island.grid.get_uid_at(gpick["cell"])
		if uid != -1:
			_island.start_move_existing(uid)
			_play_sfx(_sfx_nudge)


func apply_time_mode(mode: String, immediate: bool = false) -> void:
	var preset: Dictionary = LightingPresets.get_preset(mode)
	time_of_day = mode if LightingPresets.PRESETS.has(mode) else "day"
	if _light_tween != null and _light_tween.is_valid():
		_light_tween.kill()

	var dur: float = 0.0 if immediate else (1.0 if _zen_original.is_empty() else 6.0)
	var sky_mat: ProceduralSkyMaterial = null
	var env: Environment = null
	if _world_env != null and _world_env.environment != null:
		env = _world_env.environment
		if env.sky != null:
			sky_mat = env.sky.sky_material as ProceduralSkyMaterial

	if immediate:
		if _sun_light != null:
			_sun_light.rotation_degrees = preset["sun_rot"]
			_sun_light.light_color = preset["sun_color"]
			_sun_light.light_energy = float(preset["sun_energy"])
		if _fill_light != null:
			_fill_light.light_color = preset["fill_color"]
			_fill_light.light_energy = float(preset["fill_energy"])
		if env != null:
			env.ambient_light_energy = float(preset["ambient_energy"])
			env.tonemap_exposure = float(preset["exposure"])
			env.glow_intensity = float(preset["glow_intensity"])
			env.fog_light_color = preset["fog_color"]
			env.fog_density = float(preset["fog_density"])
		if sky_mat != null:
			sky_mat.sky_top_color = preset["sky_top"]
			sky_mat.sky_horizon_color = preset["sky_horizon"]
			sky_mat.ground_horizon_color = preset["ground_horizon"]
			sky_mat.ground_bottom_color = preset["ground_bottom"]
		if _island != null:
			_island.set_lighting_levels(float(preset["lamp_strength"]), float(preset["window_strength"]))
	else:
		_light_tween = create_tween()
		_light_tween.set_parallel(true)
		_light_tween.set_trans(Tween.TRANS_SINE)
		_light_tween.set_ease(Tween.EASE_IN_OUT)
		if _sun_light != null:
			_light_tween.tween_property(_sun_light, "rotation_degrees", preset["sun_rot"], dur)
			_light_tween.tween_property(_sun_light, "light_color", preset["sun_color"], dur)
			_light_tween.tween_property(_sun_light, "light_energy", float(preset["sun_energy"]), dur)
		if _fill_light != null:
			_light_tween.tween_property(_fill_light, "light_color", preset["fill_color"], dur)
			_light_tween.tween_property(_fill_light, "light_energy", float(preset["fill_energy"]), dur)
		if env != null:
			_light_tween.tween_property(env, "ambient_light_energy", float(preset["ambient_energy"]), dur)
			_light_tween.tween_property(env, "tonemap_exposure", float(preset["exposure"]), dur)
			_light_tween.tween_property(env, "glow_intensity", float(preset["glow_intensity"]), dur)
			_light_tween.tween_property(env, "fog_light_color", preset["fog_color"], dur)
			_light_tween.tween_property(env, "fog_density", float(preset["fog_density"]), dur)
		if sky_mat != null:
			_light_tween.tween_property(sky_mat, "sky_top_color", preset["sky_top"], dur)
			_light_tween.tween_property(sky_mat, "sky_horizon_color", preset["sky_horizon"], dur)
			_light_tween.tween_property(sky_mat, "ground_horizon_color", preset["ground_horizon"], dur)
			_light_tween.tween_property(sky_mat, "ground_bottom_color", preset["ground_bottom"], dur)
		if _island != null:
			_island.set_lighting_levels(float(preset["lamp_strength"]), float(preset["window_strength"]))
	if _hud != null:
		_hud.set_vignette_strength(float(preset.get("vignette_strength", 0.36)))
	if _fireflies_vfx != null:
		_fireflies_vfx.emitting = _ambient_vfx_enabled and bool(preset.get("fireflies", false))
	if _day_motes_vfx != null:
		_day_motes_vfx.emitting = _ambient_vfx_enabled and bool(preset.get("day_motes", false))
	_refresh_hud()


func _on_time_cycle_pressed() -> void:
	var idx: int = LightingPresets.ORDER.find(time_of_day)
	var next_mode: String = LightingPresets.ORDER[(idx + 1) % LightingPresets.ORDER.size()]
	apply_time_mode(next_mode, false)
	save_committed_state()


func _on_auto_rotate_toggled() -> void:
	if _island == null:
		return
	_island.set_auto_rotate(not _island.auto_rotate_enabled)
	save_committed_state()


func _on_regen_terrain_pressed() -> void:
	if _island == null:
		return
	var next_seed: int = posmod(_island.terrain.terrain_seed * 1664525 + 1013904223, 999999) + 1
	_island.set_terrain_seed(next_seed, true)
	_play_sfx(_sfx_nudge)
	save_committed_state()


func _on_expand_island_pressed() -> void:
	if _island == null:
		return
	if _island.terrain.grid_size >= IslandTerrain.MAX_GRID_SIZE:
		return
	var expansion_cost: int = CollectionBook.EXPANSION_COST
	if _collection_book == null or not _collection_book.can_afford(expansion_cost):
		if _hud != null:
			_hud.show_collection_notice("景觀資源不足；先完成收藏冊裡的景觀。")
		return
	# Expand first; only a successful terrain transaction consumes the reward.
	if _island.expand_island():
		_collection_book.spend(expansion_cost)
		_play_sfx(_sfx_place)
		save_committed_state()


func _on_sculpt_tool_toggled(tool_name: String) -> void:
	if _island == null:
		return
	var next_tool: String = "none" if (tool_name == "none" or _island.sculpt_tool == tool_name) else tool_name
	_island.set_sculpt_tool(next_tool)
	_play_sfx(_sfx_nudge)


func _on_card_chosen(item_id: String) -> void:
	if _island == null:
		return
	if _island.is_editing() and _island.pending_mode == "new" and _island.pending_item_id == item_id:
		_island.cancel_pending()
		return
	get_viewport().gui_release_focus()
	_island.start_new_preview(item_id, _view_cell(), 0)
	_play_sfx(_sfx_nudge)


func _reset_pointer_drag() -> void:
	_mouse_orbit = false
	_mouse_down = false
	_mouse_dragging = false
	_mouse_dragging_pending = false
	_dragging_pending_item = false
	_single_dragging = false


func _on_pending_confirm() -> void:
	_reset_pointer_drag()
	if _island != null:
		_island.confirm_pending()


func _on_pending_rotate() -> void:
	_reset_pointer_drag()
	if _island != null:
		_island.rotate_pending()
		_play_sfx(_sfx_nudge)


func _on_pending_delete() -> void:
	_reset_pointer_drag()
	if _island != null:
		_island.delete_pending_existing()


func _on_pending_cancel() -> void:
	_reset_pointer_drag()
	if _island != null:
		_island.cancel_pending()


func _on_tree_height_changed(delta: float) -> void:
	if _island != null:
		_island.adjust_pending_height(delta)
		_play_sfx(_sfx_nudge)


func _on_fence_extend_pressed(dir: Vector2i) -> void:
	if _island != null and _island.extend_fence_in_direction(dir):
		_play_sfx(_sfx_place)


func _on_undo() -> void:
	if _island != null and _island.undo_last():
		_play_sfx(_sfx_nudge)
		save_committed_state()


func _on_clear_confirmed() -> void:
	if _island != null and _island.clear_all_committed():
		_play_sfx(_sfx_remove)
		save_committed_state()


func _on_pending_changed(active: bool, info: Dictionary) -> void:
	if _hud != null:
		_hud.update_pending(active, info)
		if _island != null:
			_hud.update_rotate_state(_island.auto_rotate_enabled, active)
	_sync_world_space_ui()


func _on_item_committed(_item_id: String, _is_move: bool) -> void:
	_reconcile_collection()
	save_committed_state()


func _on_sculpted(tool: String, water: bool) -> void:
	var cue := "water" if water else ("raise" if tool == "water" else tool)
	_play_sfx(_sfx_place, 1.0, _sculpt_sounds[cue])
	_reconcile_collection()
	save_committed_state()


func _on_item_landed(_item_id: String, footprint_size: Vector2i) -> void:
	var is_large: bool = (footprint_size.x * footprint_size.y) >= 4
	_play_sfx(_sfx_place, 0.88 if is_large else 1.16)
	if _camera_rig != null and UiAnim.motion_scale > 0.0:
		_camera_rig.add_trauma(0.24 if is_large else 0.13)
	if _haptics != null:
		_haptics.buzz(1 if is_large else 0)


func _on_item_removed(_item_id: String) -> void:
	_play_sfx(_sfx_remove)
	if _haptics != null:
		_haptics.buzz(0)
	save_committed_state()


func _reconcile_collection() -> void:
	if _collection_book == null or _island == null:
		return
	_collection_book.reconcile_layout(_island.grid.export_snapshot(), _island.terrain)
	_refresh_hud()


func _on_collection_discovered(entry_id: StringName, reward: int) -> void:
	if _hud != null:
		_hud.show_collection_discovery(entry_id, reward)
		_hud.update_collection_progress(_collection_book.discovered_ids, _collection_book.balance)


func _on_collection_balance_changed(new_balance: int) -> void:
	if _hud != null:
		_hud.update_collection_progress(_collection_book.discovered_ids if _collection_book != null else [], new_balance)


func _refresh_hud() -> void:
	if _hud == null or _island == null:
		return
	_hud.update_rotate_state(_island.auto_rotate_enabled, _island.is_editing() or _island.is_sculpting())
	_hud.update_time_mode(time_of_day)
	_hud.update_island_size(_island.terrain.grid_size)
	if _collection_book != null:
		_hud.update_collection_progress(_collection_book.discovered_ids, _collection_book.balance)
	_hud.update_sculpt_tool(_island.sculpt_tool)
	_hud.update_counts(_island.get_item_count(), _island.grid.can_undo())


func _play_sfx(player: AudioStreamPlayer, pitch := 1.0, sound: AudioStream = null) -> void:
	if not player:
		return
	if player == _sfx_place:
		player.stream = sound if sound else _place_sound
	if player.stream:
		player.pitch_scale = pitch
		player.play()


func _setup_dev_panel() -> void:
	if not DevPanel.available():
		return
	var scene: PackedScene = load("res://addons/godot_dev_panel/dev_panel.tscn") as PackedScene
	if scene == null:
		return
	var panel: DevPanel = scene.instantiate() as DevPanel
	add_child(panel)
	_dev_panel = panel
	if _camera_rig != null:
		panel.bind_number("Camera", "微距視野 FOV", _camera_rig, &"fov_degrees", 10.0, 45.0, 0.5)
		panel.bind_number("Camera", "俯角 Pitch", _camera_rig, &"pitch_degrees", -52.0, -18.0, 0.5)
		panel.bind_number("Camera", "鏡頭距離", _camera_rig, &"distance", 16.0, 56.0, 0.5)
		panel.bind_toggle("Camera", "移軸景深 DoF", _camera_rig, &"dof_enabled")
		panel.bind_number("Camera", "景深模糊強度", _camera_rig, &"dof_amount", 0.0, 0.45, 0.01)
		panel.bind_number("Camera", "清晰焦段寬度", _camera_rig, &"dof_focus_band", 1.5, 12.0, 0.25)
		panel.bind_toggle("Camera", "像素細描邊後製 (附圖風)", _camera_rig, &"pixel_post_enabled")
		panel.bind_number("Camera", "像素格細緻度", _camera_rig, &"pixel_size", 1.0, 4.0, 0.5)
		panel.bind_number("Camera", "描邊濃度", _camera_rig, &"outline_strength", 0.0, 1.0, 0.05)
	if _hud != null:
		panel.bind_toggle("Camera", "HD-2D 電影暗角", _hud, &"vignette_enabled")
	panel.add_toggle("Debug View", "螢火蟲／浮塵粒子 VFX", func() -> bool: return _ambient_vfx_enabled, func(v: bool) -> void:
		_ambient_vfx_enabled = v
		apply_time_mode(time_of_day, true)
	)
	if _island != null:
		panel.bind_toggle("Terrain", "島嶼自轉", _island, &"auto_rotate_enabled")
		panel.bind_number("Terrain", "自轉角速度 (deg/s)", _island, &"auto_rotate_speed_deg", 0.0, 30.0, 0.5)
		panel.bind_toggle("Terrain", "常駐格線", _island, &"always_show_grid")
		panel.add_toggle("Debug View", "夜間真實點光源 (上限16)", func() -> bool: return _island.night_omni_enabled, func(v: bool) -> void:
			_island.night_omni_enabled = v
			apply_time_mode(time_of_day, true)
		)
		panel.add_toggle("Debug View", "太陽平行陰影", func() -> bool: return _sun_light != null and _sun_light.shadow_enabled, func(v: bool) -> void:
			if _sun_light != null:
				_sun_light.shadow_enabled = v
		)
		panel.add_readout("Debug View", "已擺放物件數", func() -> int: return _island.get_item_count())
		panel.add_readout("Debug View", "啟用 OmniLight3D", func() -> int: return _island.get_active_omni_count())
		panel.add_action("Stress Tests", "樣板 A：夜歸的小屋 (星夜)", func() -> void:
			_island.load_layout(BuildingCatalog.template_night_cottage(), false)
			apply_time_mode("night", true)
			save_committed_state()
		)
		panel.add_action("Stress Tests", "樣板 B：山頂守望台 (黃昏)", func() -> void:
			_island.load_layout(BuildingCatalog.template_hilltop_watchtower(), false)
			apply_time_mode("sunset", true)
			save_committed_state()
		)
		panel.add_action("Stress Tests", "壓測 2：夜間密集燈群 (20 燈上限 16)", func() -> void:
			_island.load_layout(BuildingCatalog.stress_night_lights(), false)
			apply_time_mode("night", true)
		)
		panel.add_action("Stress Tests", "壓測 3：144 滿格轉島", func() -> void:
			_island.load_layout(BuildingCatalog.stress_full_grid(), false)
			apply_time_mode("day", true)
		)
