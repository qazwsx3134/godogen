extends Button
## One option on the level-up / angel screen.

signal picked(id: String)

var id := ""


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(id))


func setup(card_id: String, title: String, desc: String, icon: Texture2D = null) -> void:
	id = card_id
	%Icon.texture = icon
	%Name.text = title
	%Desc.text = desc
