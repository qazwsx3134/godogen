class_name CollectionAlbum
extends PanelContainer

signal close_pressed

@export var entry_scene: PackedScene = preload("res://scenes/collection_entry.tscn")

var _entries_grid: GridContainer = null
var _balance_label: Label = null
var _notice_label: Label = null
var _close_button: Button = null
var _entries: Array[Dictionary] = []
var _discovered_ids: Dictionary = {}
var _balance: int = 0


func _ready() -> void:
	_entries_grid = get_node_or_null("AlbumVBox/EntriesScroll/EntriesGrid") as GridContainer
	_balance_label = get_node_or_null("AlbumVBox/Header/BalanceLabel") as Label
	_notice_label = get_node_or_null("AlbumVBox/NoticeLabel") as Label
	_close_button = get_node_or_null("AlbumVBox/Header/CloseBtn") as Button
	if _close_button != null:
		_close_button.pressed.connect(func() -> void: close_pressed.emit())
	_refresh_entries()


func set_progress(entries: Array[Dictionary], discovered_ids: Array, balance: int) -> void:
	_entries = entries.duplicate(true)
	_discovered_ids.clear()
	for raw_id: Variant in discovered_ids:
		_discovered_ids[str(raw_id)] = true
	_balance = maxi(0, balance)
	if _balance_label != null:
		_balance_label.text = "景觀資源　%d" % _balance
	_refresh_entries()


func show_discovery(entry_id: StringName, reward: int) -> void:
	if _notice_label == null:
		return
	var entry_id_text := str(entry_id)
	var entry: Dictionary = {}
	for candidate: Dictionary in _entries:
		if str(candidate.get("id", "")) == entry_id_text:
			entry = candidate
			break
	_notice_label.text = "新收藏：%s　+%d 資源" % [str(entry.get("title", entry_id_text)), reward]
	_notice_label.visible = true


func clear_notice() -> void:
	if _notice_label != null:
		_notice_label.visible = false


func focus_close() -> void:
	if _close_button != null:
		_close_button.grab_focus()


func _refresh_entries() -> void:
	if _entries_grid == null:
		return
	for child: Node in _entries_grid.get_children():
		_entries_grid.remove_child(child)
		child.queue_free()
	for entry: Dictionary in _entries:
		if entry_scene == null:
			continue
		var card := entry_scene.instantiate() as CollectionEntry
		if card == null:
			continue
		_entries_grid.add_child(card)
		card.setup(entry, _discovered_ids.has(str(entry.get("id", ""))))
