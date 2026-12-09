extends Button
## One talent in the tree: name, rank pips and effect. Disabled when it cannot be bought now.

signal picked(id: StringName)

var id := &""


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(id))


func show_talent(talent_id: StringName, title: String, desc: String, rank: int, max_rank: int, buyable: bool, locked: bool) -> void:
	id = talent_id
	%Icon.texture = preload("res://scripts/icons.gd").get_icon(preload("res://scripts/icons.gd").TALENT[talent_id])
	%Name.text = title
	%Rank.text = "●".repeat(rank) + "○".repeat(max_rank - rank)
	%Desc.text = desc if not locked else "需要上一個天賦"
	disabled = not buyable
	modulate = Color(1, 1, 1, 0.45) if locked else Color.WHITE
