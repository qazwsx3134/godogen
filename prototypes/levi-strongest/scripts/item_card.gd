extends Button
## One backpack tile: the item icon, its rarity letter and how many copies.

signal picked(item_key: String)

var item_key := ""


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(item_key))


func setup(k: String, title: String, count: int, color: Color, is_selected: bool) -> void:
	item_key = k
	%Icon.texture = preload("res://scripts/icons.gd").get_icon(k.split(":")[0])
	%Name.text = title
	%Name.add_theme_color_override("font_color", color)
	%Count.text = "×%d" % count
	modulate = Color(1.3, 1.3, 1.3) if is_selected else Color.WHITE
