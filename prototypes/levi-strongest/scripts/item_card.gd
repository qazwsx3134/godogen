extends TacticalButton
## One backpack tile: item icon, rarity badge, stack count, concise stat strip, and JuicyButton feedback.

signal picked(item_key: String)

var item_key := ""


func _ready() -> void:
	super._ready()
	pressed.connect(func() -> void: picked.emit(item_key))


func setup(k: String, title: String, count: int, color: Color, is_selected: bool, stat_text := "") -> void:
	item_key = k
	%Icon.texture = preload("res://scripts/icons.gd").get_icon(k.split(":")[0])
	%Name.text = title
	%Name.add_theme_color_override("font_color", color)
	%Count.text = "×%d" % count
	%StatStrip.text = stat_text
	modulate = Color(1.18, 1.14, 1.04) if is_selected else Color.WHITE
