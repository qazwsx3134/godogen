extends Area2D
## Something the hero walks into: a door to the next room (labelled with its room type), a treasure chest or a
## campfire. Fires `entered` once.

signal entered

var used: bool = false


func _ready() -> void:
	body_entered.connect(_on_body)


func setup(text: String, color: Color) -> void:
	%Label.text = text
	%Look.color = color


func _on_body(body: Node2D) -> void:
	if used or not body.is_in_group(&"hero"):
		return
	used = true
	%Look.modulate.a = 0.35
	entered.emit()
