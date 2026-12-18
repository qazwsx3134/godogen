extends Control
## Battle touch layer: a floating stick plus the skill buttons, tracked per finger so the player can steer and
## cast at the same time (mouse emulation follows only the first finger, which is why this is not proto_kit's
## floating_stick). A finger that lands on a button in group "pad_button" fires its `pressed`; anywhere else it
## drives the stick (%Base appears under it). The buttons themselves ignore the mouse so nothing fires twice.
## Without a touchscreen (desktop, headless tests) the left mouse button does the same, and WASD steers.

@export var radius: float = 110.0
@export var knob_travel: float = 70.0
@export var dead_zone: float = 0.15

var vector: Vector2 = Vector2.ZERO  ## x right, y down, length 0..1

var _finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _stick: Vector2 = Vector2.ZERO
var _touch: bool = DisplayServer.is_touchscreen_available()

@onready var _base: Control = %Base
@onready var _knob: Control = %Knob
@onready var _hint: Control = %PadHint


func _ready() -> void:
	_base.visible = false
	_hint.visible = false


## The first fights show a faint stick and a line of help until the first finger steers (battle.gd decides how many).
func show_hint(on: bool) -> void:
	_hint.visible = on
	%HintLabel.text = "按住左半邊拖曳移動\n靠近敵人自動攻擊" if _touch else "拖曳滑鼠或按 WASD 移動\n靠近敵人自動攻擊"


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_down(event.index, event.position)
		else:
			_on_up(event.index)
	elif event is InputEventScreenDrag and event.index == _finger:
		_set_knob(event.position - _origin)
	elif not _touch and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_down(0, event.position)
		else:
			_on_up(0)
	elif not _touch and event is InputEventMouseMotion and _finger == 0:
		_set_knob(event.position - _origin)


func _process(_delta: float) -> void:
	var keys := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	keys += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	vector = (_stick + keys).limit_length(1.0)
	if keys != Vector2.ZERO:
		_hint.visible = false


func _on_down(index: int, at: Vector2) -> void:
	if not is_visible_in_tree():
		return
	for button: BaseButton in get_tree().get_nodes_in_group(&"pad_button"):
		if button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			if not button.disabled:
				button.pressed.emit()
				button.button_down.emit()  # the pad buttons ignore the mouse: give their JuicyButton squish by hand
				button.button_up.emit()
			get_viewport().set_input_as_handled()
			return
	if _finger >= 0 or not get_global_rect().has_point(at):
		return
	_finger = index
	_hint.visible = false
	_origin = at
	_base.position = _origin - _base.size * 0.5
	_set_knob(Vector2.ZERO)
	_base.visible = true


func _on_up(index: int) -> void:
	if index == _finger:
		release()


func release() -> void:
	_finger = -1
	_stick = Vector2.ZERO
	_base.visible = false
	_set_knob(Vector2.ZERO)


func _set_knob(offset: Vector2) -> void:
	var clamped: Vector2 = offset.limit_length(radius)
	_knob.position = _base.size * 0.5 + clamped * (knob_travel / radius) - _knob.size * 0.5
	var raw: Vector2 = clamped / radius
	_stick = raw if raw.length() > dead_zone else Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		release()
