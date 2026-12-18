extends TacticalButton
## One option on the level-up / angel screen (with JuicyButton feedback).

signal picked(id: String)

var id := ""


func _ready() -> void:
	super._ready()
	pressed.connect(func() -> void: picked.emit(id))


func setup(card_id: String, title: String, desc: String, icon: Texture2D = null) -> void:
	id = card_id
	%Icon.texture = icon
	%Name.text = title
	%Desc.text = desc
