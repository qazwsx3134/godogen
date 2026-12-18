extends "res://scripts/juicy_button.gd"
## A button for an action that cannot be taken back (salvage a rare piece, retreat). While `needs_confirm` is on, the
## first press arms it (the label turns into `confirm_text` for `arm_seconds`) and only the second press fires
## `confirmed`; with it off, one press fires. Whoever sets `text` calls `disarm()` first.

signal confirmed

@export var confirm_text: String = "再按一次確認"
@export var arm_seconds: float = 3.0

var needs_confirm: bool = true
var armed: bool = false

var _plain: String = ""
var _serial: int = 0


func _ready() -> void:
	super()
	pressed.connect(_on_pressed)


## Back to the plain label (also called when the thing the button acts on changes).
func disarm() -> void:
	if armed:
		armed = false
		text = _plain
	_serial += 1


func _on_pressed() -> void:
	if armed or not needs_confirm:
		disarm()
		confirmed.emit()
		return
	armed = true
	_plain = text
	text = confirm_text
	_serial += 1
	var mine: int = _serial
	# ignore_time_scale and process_always: the pause menu arms this button while the tree is paused
	get_tree().create_timer(arm_seconds, true, false, true).timeout.connect(func() -> void:
		if mine == _serial:
			disarm())
