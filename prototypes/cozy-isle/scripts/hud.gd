class_name CozyHud
extends CanvasLayer

signal auto_rotate_toggled
signal time_cycle_pressed
signal zen_changed(enabled: bool)
signal regen_terrain_pressed
signal expand_island_pressed
signal sculpt_tool_toggled(tool_name: String)
signal building_card_chosen(item_id: String)
signal building_card_drag_started(item_id: String, screen_pos: Vector2)
signal pending_confirm_pressed
signal pending_rotate_pressed
signal pending_delete_pressed
signal pending_cancel_pressed
signal tree_height_changed(delta: float)
signal fence_extend_pressed(dir: Vector2i)
signal undo_pressed
signal clear_confirmed

@export var card_scene: PackedScene = preload("res://scenes/building_card.tscn")

var _top_left_bar: Control = null
var _top_right_bar: Control = null
var _bottom_action_bar: Control = null
var _build_drawer: Control = null
var _sculpt_drawer: Control = null
var _item_bubble: Control = null
var _zen_exit_btn: Button = null

var _rotate_btn: Button = null
var _time_cycle_btn: Button = null
var _regen_btn: Button = null
var _expand_btn: Button = null
var _build_toggle_btn: Button = null
var _sculpt_toggle_btn: Button = null
var _sculpt_raise_btn: Button = null
var _sculpt_lower_btn: Button = null
var _sculpt_water_btn: Button = null
var _undo_btn: Button = null
var _zen_btn: Button = null
var _clear_btn: Button = null
var _collection_btn: Button = null
var _collection_balance_label: Label = null

var _confirm_btn: Button = null
var _rot_item_btn: Button = null
var _delete_btn: Button = null
var _cancel_btn: Button = null
var _height_row: Control = null
var _height_minus_btn: Button = null
var _height_val_label: Label = null
var _height_plus_btn: Button = null

var _fence_plus_btns: Dictionary = {}
var _fence_dirs: Dictionary = {
	"N": Vector2i(0, -1),
	"E": Vector2i(1, 0),
	"S": Vector2i(0, 1),
	"W": Vector2i(-1, 0),
}

var _cards_row: Container = null
var _category_buttons: Dictionary = {}
var _clear_modal: Control = null
var _clear_yes_btn: Button = null
var _clear_no_btn: Button = null
var _vignette: ColorRect = null
var _album: CollectionAlbum = null
var _album_backdrop: ColorRect = null
var _save_status_label: Label = null

var _cards: Dictionary = {}
var _is_zen: bool = false
var _drawer_tween: Tween
var _editing := false
var _build_drawer_open: bool = false
var _sculpt_drawer_open: bool = false
var _selected_build_category: String = "all"
var _current_island_size: int = IslandTerrain.STARTER_GRID_SIZE

const BUILD_CATEGORY_LABELS: Dictionary = {
	"all": "全部",
	"home": "居所",
	"nature": "自然",
	"utility": "設施",
	"landmark": "地標",
}
const BUILD_CATEGORY_ITEMS: Dictionary = {
	"home": ["cottage", "corner_shop", "hillside_home", "island_inn", "timber_house"],
	"nature": ["pine_grove", "ancient_grove", "garden_pavilion"],
	"utility": ["wood_fence", "lantern_post"],
	"landmark": ["watchtower", "lighthouse", "shrine", "torii", "windmill", "bell_tower", "splat_bell_tower"],
}

var vignette_enabled: bool = true:
	set(value):
		vignette_enabled = value
		if _vignette != null:
			_vignette.visible = value


func _ready() -> void:
	_top_left_bar = get_node_or_null("%TopLeftBar") as Control
	_top_right_bar = get_node_or_null("%TopRightBar") as Control
	_bottom_action_bar = get_node_or_null("%BottomActionBar") as Control
	_build_drawer = get_node_or_null("%BuildDrawer") as Control
	_sculpt_drawer = get_node_or_null("%SculptDrawer") as Control
	_item_bubble = get_node_or_null("%ItemBubble") as Control
	_zen_exit_btn = get_node_or_null("%ZenExitBtn") as Button

	_rotate_btn = get_node_or_null("%RotateBtn") as Button
	_time_cycle_btn = get_node_or_null("%TimeCycleBtn") as Button
	_regen_btn = get_node_or_null("%RegenTerrainBtn") as Button
	_expand_btn = get_node_or_null("%ExpandIslandBtn") as Button
	_build_toggle_btn = get_node_or_null("%BuildToggleBtn") as Button
	_sculpt_toggle_btn = get_node_or_null("%SculptToggleBtn") as Button
	_sculpt_raise_btn = get_node_or_null("%SculptRaiseBtn") as Button
	_sculpt_lower_btn = get_node_or_null("%SculptLowerBtn") as Button
	_sculpt_water_btn = get_node_or_null("%SculptWaterBtn") as Button
	_undo_btn = get_node_or_null("%UndoBtn") as Button
	_zen_btn = get_node_or_null("%ZenBtn") as Button
	_clear_btn = get_node_or_null("%ClearBtn") as Button
	_collection_btn = get_node_or_null("%CollectionBtn") as Button
	_collection_balance_label = get_node_or_null("%CollectionBalanceLabel") as Label

	_confirm_btn = get_node_or_null("%ConfirmBtn") as Button
	_rot_item_btn = get_node_or_null("%RotateItemBtn") as Button
	_delete_btn = get_node_or_null("%DeleteItemBtn") as Button
	_cancel_btn = get_node_or_null("%CancelItemBtn") as Button
	_height_row = get_node_or_null("%HeightRow") as Control
	_height_minus_btn = get_node_or_null("%HeightMinusBtn") as Button
	_height_val_label = get_node_or_null("%HeightValLabel") as Label
	_height_plus_btn = get_node_or_null("%HeightPlusBtn") as Button

	for key: String in ["N", "E", "S", "W"]:
		var btn: Button = get_node_or_null("%FencePlus" + key) as Button
		if btn != null:
			_fence_plus_btns[key] = btn
			btn.visible = false

	_cards_row = get_node_or_null("%CardsRow") as Container
	for category: String in BUILD_CATEGORY_LABELS.keys():
		var category_button: Button = get_node_or_null("%Category" + category.capitalize()) as Button
		if category_button != null:
			_category_buttons[category] = category_button
	_clear_modal = get_node_or_null("%ClearModal") as Control
	_clear_yes_btn = get_node_or_null("%ClearYesBtn") as Button
	_clear_no_btn = get_node_or_null("%ClearNoBtn") as Button
	_vignette = get_node_or_null("%VignetteOverlay") as ColorRect
	_album = get_node_or_null("%Album") as CollectionAlbum
	_album_backdrop = get_node_or_null("%AlbumBackdrop") as ColorRect
	_save_status_label = get_node_or_null("%SaveStatusLabel") as Label
	if _vignette != null:
		_vignette.visible = vignette_enabled

	%ReduceMotion.set_pressed_no_signal(UiAnim.motion_scale == 0.0)
	%ReduceMotion.toggled.connect(_set_reduced_motion)
	_wire_signals()
	_select_build_category("all", false)
	# 平常預設收合抽屜，把 95% 畫面留給浮空島
	if _build_drawer != null:
		_build_drawer.visible = false
	if _sculpt_drawer != null:
		_sculpt_drawer.visible = false
	if _item_bubble != null:
		_item_bubble.visible = false
	if _clear_modal != null:
		_clear_modal.visible = false
	if _album != null:
		_album.visible = false
	if _album_backdrop != null:
		_album_backdrop.visible = false
	if _save_status_label != null:
		_save_status_label.visible = false
	if _zen_exit_btn != null:
		_zen_exit_btn.visible = false


func _set_island_menu(open: bool) -> void:
	%IslandMenu.visible = open
	%IslandBtn.theme_type_variation = &"ActiveTool" if open else &""
	%IslandBtn.text = "收起" if open else "島嶼"
	if open:
		_zen_btn.grab_focus()
	else:
		%IslandBtn.grab_focus()


func _set_reduced_motion(reduced: bool) -> void:
	UiAnim.motion_scale = 0.0 if reduced else 1.0
	if reduced:
		if _drawer_tween:
			_drawer_tween.kill()
		for drawer: Control in [_build_drawer, _sculpt_drawer]:
			drawer.offset_transform_scale = Vector2.ONE
			drawer.modulate.a = 1.0


func _input(event: InputEvent) -> void:
	if _album != null and _album.visible:
		if event.is_action_pressed("ui_cancel"):
			close_collection()
			get_viewport().set_input_as_handled()
		return
	if not _editing and get_viewport().gui_get_focus_owner() == null and (
			event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")
			or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
			or event.is_action_pressed("ui_accept")):
		var first := _zen_exit_btn if _is_zen else _build_toggle_btn
		if is_modal_open():
			first = _clear_no_btn
		elif %IslandMenu.visible:
			first = _zen_btn
		first.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if is_modal_open():
			_close_clear_modal()
		elif %IslandMenu.visible:
			_set_island_menu(false)
		elif _is_zen:
			set_zen_mode(false)
		elif _editing:
			return
		elif _build_drawer_open:
			var focus_owner: Control = get_viewport().gui_get_focus_owner() as Control
			var on_category: bool = false
			for category_button_var: Variant in _category_buttons.values():
				if focus_owner == category_button_var:
					on_category = true
					break
			if not on_category:
				_focus_build_category()
			else:
				set_build_drawer_open(false)
		elif _sculpt_drawer_open:
			_on_sculpt_toggle()
		else:
			return
		get_viewport().set_input_as_handled()
	elif %IslandMenu.visible and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if not %IslandMenu.get_global_rect().has_point(event.position) and not %IslandBtn.get_global_rect().has_point(event.position):
			_set_island_menu(false)
			get_viewport().set_input_as_handled()


func _wire_signals() -> void:
	%IslandBtn.pressed.connect(func(): _set_island_menu(not %IslandMenu.visible))
	for action: Button in [_regen_btn, _expand_btn, _zen_btn, _clear_btn]:
		action.pressed.connect(_set_island_menu.bind(false))
	if _rotate_btn != null:
		_rotate_btn.pressed.connect(func() -> void: auto_rotate_toggled.emit())
	if _time_cycle_btn != null:
		_time_cycle_btn.pressed.connect(func() -> void: time_cycle_pressed.emit())
	if _regen_btn != null:
		_regen_btn.pressed.connect(func() -> void: regen_terrain_pressed.emit())
	if _expand_btn != null:
		_expand_btn.pressed.connect(func() -> void: expand_island_pressed.emit())
	if _build_toggle_btn != null:
		_build_toggle_btn.pressed.connect(_on_build_toggle)
	if _sculpt_toggle_btn != null:
		_sculpt_toggle_btn.pressed.connect(_on_sculpt_toggle)
	if _sculpt_raise_btn != null:
		_sculpt_raise_btn.pressed.connect(func() -> void: sculpt_tool_toggled.emit("raise"))
	if _sculpt_lower_btn != null:
		_sculpt_lower_btn.pressed.connect(func() -> void: sculpt_tool_toggled.emit("lower"))
	if _sculpt_water_btn != null:
		_sculpt_water_btn.pressed.connect(func() -> void: sculpt_tool_toggled.emit("water"))
	if _undo_btn != null:
		_undo_btn.pressed.connect(func() -> void: undo_pressed.emit())
	if _zen_btn != null:
		_zen_btn.pressed.connect(func() -> void: set_zen_mode(true))
	if _zen_exit_btn != null:
		_zen_exit_btn.pressed.connect(func() -> void: set_zen_mode(false))
	if _clear_btn != null:
		_clear_btn.pressed.connect(_open_clear_modal)
	if _collection_btn != null:
		_collection_btn.pressed.connect(_on_collection_pressed)
		_collection_btn.pressed.connect(func() -> void: _set_island_menu(false))
	if _album != null:
		_album.close_pressed.connect(close_collection)
	if _confirm_btn != null:
		_confirm_btn.pressed.connect(func() -> void: pending_confirm_pressed.emit())
	if _rot_item_btn != null:
		_rot_item_btn.pressed.connect(func() -> void: pending_rotate_pressed.emit())
	if _delete_btn != null:
		_delete_btn.pressed.connect(func() -> void: pending_delete_pressed.emit())
	if _cancel_btn != null:
		_cancel_btn.pressed.connect(func() -> void: pending_cancel_pressed.emit())
	if _height_minus_btn != null:
		_height_minus_btn.pressed.connect(func() -> void: tree_height_changed.emit(-0.2))
	if _height_plus_btn != null:
		_height_plus_btn.pressed.connect(func() -> void: tree_height_changed.emit(0.2))
	for key: Variant in _fence_plus_btns.keys():
		var k: String = str(key)
		var btn: Button = _fence_plus_btns[k] as Button
		var dir: Vector2i = _fence_dirs[k]
		btn.pressed.connect(func() -> void: fence_extend_pressed.emit(dir))
	if _clear_yes_btn != null:
		_clear_yes_btn.pressed.connect(_on_clear_yes)
	if _clear_no_btn != null:
		_clear_no_btn.pressed.connect(_close_clear_modal)
	for category_var: Variant in _category_buttons.keys():
		var category: String = str(category_var)
		var category_button: Button = _category_buttons[category] as Button
		if category_button != null:
			category_button.pressed.connect(_on_build_category_pressed.bind(category))


func _populate_cards(category: String = "") -> void:
	if _cards_row == null or card_scene == null:
		return
	for child: Node in _cards_row.get_children():
		_cards_row.remove_child(child)
		child.queue_free()
	_cards.clear()
	for def: Dictionary in BuildingCatalog.ITEMS:
		var item_id: String = str(def.get("id", ""))
		if category != "" and category != "all" and not (item_id in BUILD_CATEGORY_ITEMS.get(category, [])):
			continue
		var card: BuildingCard = card_scene.instantiate() as BuildingCard
		_cards_row.add_child(card)
		card.setup(def)
		card.card_selected.connect(func(id: String) -> void:
			set_build_drawer_open(false)
			building_card_chosen.emit(id)
		)
		card.card_drag_started.connect(func(id: String, pos: Vector2) -> void:
			set_build_drawer_open(false)
			building_card_drag_started.emit(id, pos)
		)
		_cards[item_id] = card


func _on_build_category_pressed(category: String) -> void:
	_select_build_category(category, true)


func _select_build_category(category: String, focus_first_card: bool) -> void:
	if not BUILD_CATEGORY_LABELS.has(category):
		category = "all"
	_selected_build_category = category
	for category_var: Variant in _category_buttons.keys():
		var category_key: String = str(category_var)
		var button: Button = _category_buttons[category_key] as Button
		if button == null:
			continue
		button.theme_type_variation = &"ActiveTool" if category_key == category else &""
		button.text = str(BUILD_CATEGORY_LABELS.get(category_key, category_key))
	_populate_cards(category)
	if focus_first_card and _cards_row != null and _cards_row.get_child_count() > 0:
		var first_card: BuildingCard = _cards_row.get_child(0) as BuildingCard
		if first_card != null:
			var hit_button: Button = first_card.get_node_or_null("%HitButton") as Button
			if hit_button != null:
				hit_button.grab_focus()


func _focus_build_category() -> void:
	var button: Button = _category_buttons.get(_selected_build_category, null) as Button
	if button == null:
		button = _category_buttons.get("all", null) as Button
	if button != null:
		button.grab_focus()


func _on_build_toggle() -> void:
	set_build_drawer_open(not _build_drawer_open)


func _on_sculpt_toggle() -> void:
	var next_open: bool = not _sculpt_drawer_open
	set_sculpt_drawer_open(next_open)
	if not next_open:
		sculpt_tool_toggled.emit("none")


func set_build_drawer_open(open: bool) -> void:
	_build_drawer_open = open
	if open and _sculpt_drawer_open:
		set_sculpt_drawer_open(false)
		sculpt_tool_toggled.emit("none")
	_animate_drawer(_build_drawer, open)
	if open and _cards_row.get_child_count() > 0:
		_cards_row.get_child(0).get_node("%HitButton").grab_focus()
	elif not open and _build_toggle_btn.is_visible_in_tree():
		_build_toggle_btn.grab_focus(true)
	if _build_toggle_btn != null:
		_build_toggle_btn.theme_type_variation = &"ActiveTool" if open else &""
		_build_toggle_btn.text = "✕ 收起" if open else "🏠 建造"


func set_sculpt_drawer_open(open: bool) -> void:
	_sculpt_drawer_open = open
	if open and _build_drawer_open:
		set_build_drawer_open(false)
	_animate_drawer(_sculpt_drawer, open)
	if open:
		_sculpt_raise_btn.grab_focus()
	if _sculpt_toggle_btn != null:
		_sculpt_toggle_btn.theme_type_variation = &"ActiveTool" if open else &""
		_sculpt_toggle_btn.text = "✕ 地形" if open else "⛰ 地形"


func is_build_drawer_open() -> bool:
	return _build_drawer_open


func _animate_drawer(drawer: Control, show_it: bool) -> void:
	if drawer == null:
		return
	drawer.visible = show_it
	if not show_it:
		return
	if _drawer_tween:
		_drawer_tween.kill()
	UiAnim.enable(drawer)
	drawer.offset_transform_scale = Vector2.ONE
	drawer.modulate.a = 1.0
	if UiAnim.motion_scale > 0.0:
		_drawer_tween = create_tween().set_parallel()
		_drawer_tween.tween_property(drawer, "offset_transform_scale", Vector2.ONE, UiAnim.dur(0.16)).from(Vector2(0.94, 0.94)).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		_drawer_tween.tween_property(drawer, "modulate:a", 1.0, UiAnim.dur(0.12)).from(0.0)


func set_zen_mode(enabled: bool) -> void:
	if _is_zen == enabled:
		return
	_is_zen = enabled
	if enabled:
		set_build_drawer_open(false)
		set_sculpt_drawer_open(false)
		close_collection()
		hide_fence_handles()
	if _top_left_bar != null:
		_top_left_bar.visible = not enabled
	if _top_right_bar != null:
		_top_right_bar.visible = not enabled
	if _bottom_action_bar != null:
		_bottom_action_bar.visible = not enabled
	if _item_bubble != null and enabled:
		_item_bubble.visible = false
	if _zen_exit_btn != null:
		_zen_exit_btn.visible = enabled
		if enabled:
			_zen_exit_btn.grab_focus()
		else:
			%IslandBtn.grab_focus()
	zen_changed.emit(enabled)


func is_zen_mode() -> bool:
	return _is_zen


func update_rotate_state(auto_rotate: bool, paused_for_edit: bool) -> void:
	if _rotate_btn == null:
		return
	if paused_for_edit:
		_rotate_btn.text = "暫停自轉"
		_rotate_btn.tooltip_text = "編輯中暫停自轉"
	elif auto_rotate:
		_rotate_btn.text = "自轉中"
		_rotate_btn.tooltip_text = "島嶼自轉：開"
	else:
		_rotate_btn.text = "已停轉"
		_rotate_btn.tooltip_text = "島嶼自轉：關"


func update_time_mode(mode: String) -> void:
	if _time_cycle_btn == null:
		return
	var preset: Dictionary = LightingPresets.get_preset(mode)
	_time_cycle_btn.text = str(preset.get("label", "☀ 晴晝"))


func update_island_size(grid_size: int) -> void:
	if _expand_btn == null:
		return
	_current_island_size = grid_size
	if grid_size >= IslandTerrain.MAX_GRID_SIZE:
		_expand_btn.text = "%d×%d" % [grid_size, grid_size]
		_expand_btn.disabled = true
	else:
		var next := mini(grid_size + IslandTerrain.EXPAND_STEP, IslandTerrain.MAX_GRID_SIZE)
		_expand_btn.text = "擴島至 %d×%d" % [next, next]
		_expand_btn.disabled = false


func update_collection_progress(ids: Array, new_balance: int) -> void:
	var safe_balance := maxi(0, new_balance)
	if _collection_balance_label != null:
		_collection_balance_label.text = "資源 %d" % safe_balance
	if _expand_btn != null:
		_expand_btn.tooltip_text = "完成收藏取得資源（需要 %d，現有 %d）" % [CollectionBook.EXPANSION_COST, safe_balance]
		_expand_btn.disabled = _current_island_size >= IslandTerrain.MAX_GRID_SIZE or safe_balance < CollectionBook.EXPANSION_COST
	if _album != null:
		_album.set_progress(CollectionBook.ENTRIES, ids, safe_balance)


func show_collection_discovery(entry_id: StringName, reward: int) -> void:
	if _album != null:
		_album.show_discovery(entry_id, reward)


func show_collection_notice(message: String) -> void:
	if _save_status_label != null:
		_save_status_label.text = message
		_save_status_label.visible = true


func set_save_status(message: String) -> void:
	if _save_status_label == null:
		return
	_save_status_label.text = message
	_save_status_label.visible = not message.is_empty()


func _on_collection_pressed() -> void:
	open_collection()


func open_collection() -> void:
	if _album == null:
		return
	set_build_drawer_open(false)
	set_sculpt_drawer_open(false)
	_set_island_menu(false)
	if _album_backdrop != null:
		_album_backdrop.visible = true
	_album.visible = true
	_album.clear_notice()
	_album.focus_close()


func close_collection() -> void:
	if _album != null:
		_album.visible = false
	if _album_backdrop != null:
		_album_backdrop.visible = false
	if not _is_zen and _collection_btn != null:
		_collection_btn.grab_focus()


func is_collection_open() -> bool:
	return _album != null and _album.visible


func update_sculpt_tool(active_tool: String) -> void:
	if _sculpt_raise_btn != null:
		_sculpt_raise_btn.modulate = Color(1.0, 0.94, 0.65) if active_tool == "raise" else Color.WHITE
	if _sculpt_lower_btn != null:
		_sculpt_lower_btn.modulate = Color(1.0, 0.94, 0.65) if active_tool == "lower" else Color.WHITE
	if _sculpt_water_btn != null:
		_sculpt_water_btn.modulate = Color(0.68, 0.96, 1.0) if active_tool == "water" else Color.WHITE


func update_counts(item_count: int, can_undo: bool) -> void:
	if _clear_btn != null:
		_clear_btn.disabled = (item_count == 0)
	if _undo_btn != null:
		_undo_btn.visible = can_undo


func update_pending(active: bool, info: Dictionary) -> void:
	_editing = active
	if _item_bubble != null:
		_item_bubble.visible = active and not _is_zen
	if not active:
		hide_fence_handles()
	var selected_id: String = str(info.get("id", "")) if active else ""
	for card_id: Variant in _cards.keys():
		var card: BuildingCard = _cards[card_id] as BuildingCard
		if card != null:
			card.set_selected(str(card_id) == selected_id)
	if not active:
		return
	var is_move: bool = str(info.get("mode", "")) == "move"
	var valid: bool = bool(info.get("valid", false))
	var is_pine: bool = selected_id == "pine_grove"
	if _confirm_btn != null:
		_confirm_btn.disabled = not valid
	if _delete_btn != null:
		_delete_btn.visible = is_move
	if _height_row != null:
		_height_row.visible = is_pine
	if _height_val_label != null and is_pine:
		var h: float = float(info.get("height_scale", 1.0))
		_height_val_label.text = "%.1f×" % h


func update_bubble_screen_position(screen_pos: Vector2, viewport_size: Vector2) -> void:
	if _item_bubble == null or not _item_bubble.visible:
		return
	var bsize: Vector2 = _item_bubble.size
	if bsize.x < 10.0:
		bsize = _item_bubble.get_combined_minimum_size()
	var x: float = clampf(screen_pos.x - bsize.x * 0.5, 16.0, maxf(16.0, viewport_size.x - bsize.x - 16.0))
	var y: float = clampf(screen_pos.y - bsize.y - 24.0, 68.0, maxf(68.0, viewport_size.y - bsize.y - 116.0))
	_item_bubble.position = Vector2(x, y)


func update_fence_handles(handles: Array[Dictionary], camera: Camera3D, viewport_size: Vector2) -> void:
	if _is_zen or camera == null:
		hide_fence_handles()
		return
	var visible_keys: Dictionary = {}
	for h: Dictionary in handles:
		var key: String = str(h["key"])
		if not _fence_plus_btns.has(key):
			continue
		var world_pos: Vector3 = h["world_pos"]
		if camera.is_position_behind(world_pos):
			continue
		var screen_pt: Vector2 = camera.unproject_position(world_pos)
		var btn: Button = _fence_plus_btns[key] as Button
		var bsize: Vector2 = btn.size
		if bsize.x < 10.0:
			bsize = btn.custom_minimum_size
		if screen_pt.x < 12.0 or screen_pt.x > viewport_size.x - 12.0 or screen_pt.y < 12.0 or screen_pt.y > viewport_size.y - 96.0:
			continue
		btn.position = screen_pt - bsize * 0.5
		btn.visible = true
		visible_keys[key] = true
	for key_var: Variant in _fence_plus_btns.keys():
		var k: String = str(key_var)
		if not visible_keys.has(k):
			(_fence_plus_btns[k] as Button).visible = false


func hide_fence_handles() -> void:
	for btn_var: Variant in _fence_plus_btns.values():
		(btn_var as Button).visible = false


func set_vignette_strength(strength: float) -> void:
	if _vignette == null:
		return
	var mat: ShaderMaterial = _vignette.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("strength", clampf(strength, 0.0, 1.0))


func is_modal_open() -> bool:
	return (_clear_modal != null and _clear_modal.visible) or (_album != null and _album.visible)


func is_point_over_ui(screen_pos: Vector2) -> bool:
	var panels: Array[Control] = [%IslandMenu, _top_left_bar, _top_right_bar, _bottom_action_bar, _build_drawer, _sculpt_drawer, _item_bubble, _zen_exit_btn, _clear_modal, _album_backdrop, _album]
	for panel: Control in panels:
		if panel != null and panel.visible:
			if panel.get_global_rect().has_point(screen_pos):
				return true
	for btn_var: Variant in _fence_plus_btns.values():
		var btn: Button = btn_var as Button
		if btn != null and btn.visible and btn.get_global_rect().has_point(screen_pos):
			return true
	return false


func _open_clear_modal() -> void:
	if _clear_modal != null:
		for sibling: Control in $Root.get_children():
			if sibling != _clear_modal:
				sibling.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		_clear_modal.visible = true
		_clear_no_btn.grab_focus()


func _close_clear_modal() -> void:
	if _clear_modal != null:
		_clear_modal.visible = false
		for sibling: Control in $Root.get_children():
			if sibling != _clear_modal:
				sibling.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		%IslandBtn.grab_focus()


func _on_clear_yes() -> void:
	_close_clear_modal()
	clear_confirmed.emit()
