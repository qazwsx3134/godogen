class_name BuildingCard
extends PanelContainer

signal card_selected(item_id: String)
signal card_drag_started(item_id: String, screen_pos: Vector2)

const DRAG_OUT_THRESHOLD_PX: float = 12.0

@export var item_id: String = ""

var _title_label: Label = null
var _size_label: Label = null
var _swatch: ColorRect = null
var _button: Button = null
var _selected: bool = false

var _pointer_down: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _drag_triggered: bool = false


func _ready() -> void:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_size_label = get_node_or_null("%SizeLabel") as Label
	_swatch = get_node_or_null("%Swatch") as ColorRect
	_button = get_node_or_null("%HitButton") as Button
	if _button != null:
		_button.gui_input.connect(_on_hit_gui_input)


func setup(def: Dictionary) -> void:
	item_id = str(def.get("id", ""))
	if _title_label != null:
		_title_label.text = str(def.get("name", item_id))
	if _size_label != null:
		var sz: Vector2i = def.get("size", Vector2i.ONE)
		_size_label.text = "%d×%d" % [sz.x, sz.y]
	if _swatch != null:
		_swatch.color = def.get("accent", Color(0.7, 0.7, 0.7))
	tooltip_text = str(def.get("hint", ""))


func set_selected(active: bool) -> void:
	_selected = active
	modulate = Color(1.08, 1.04, 0.94, 1.0) if active else Color(0.92, 0.92, 0.92, 0.90)


func _on_hit_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_button.accept_event()
		card_selected.emit(item_id)
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_pointer_down = true
			_drag_triggered = false
			_press_pos = mb.global_position
		else:
			if _pointer_down and not _drag_triggered:
				card_selected.emit(item_id)
			_pointer_down = false
			_drag_triggered = false
	elif event is InputEventMouseMotion and _pointer_down and not _drag_triggered:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.global_position.distance_to(_press_pos) >= DRAG_OUT_THRESHOLD_PX:
			_drag_triggered = true
			_pointer_down = false
			card_drag_started.emit(item_id, mm.global_position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_pointer_down = true
			_drag_triggered = false
			_press_pos = st.position
		else:
			if _pointer_down and not _drag_triggered:
				card_selected.emit(item_id)
			_pointer_down = false
			_drag_triggered = false
	elif event is InputEventScreenDrag and _pointer_down and not _drag_triggered:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.position.distance_to(_press_pos) >= DRAG_OUT_THRESHOLD_PX:
			_drag_triggered = true
			_pointer_down = false
			card_drag_started.emit(item_id, sd.position)
