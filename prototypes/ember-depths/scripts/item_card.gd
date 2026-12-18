extends Button
## One piece of gear (or an empty slot) as a tappable card: name in its rarity colour, main stat, rarity.

var item: Dictionary = {}


func show_item(new_item: Dictionary, empty_text: String = "") -> void:
	item = new_item
	if item.is_empty():
		%NameLabel.text = empty_text
		%NameLabel.modulate = Color(0.6, 0.6, 0.6)
		%StatLabel.text = "（空）"
		%RarityLabel.text = ""
		self_modulate = Color(0.7, 0.7, 0.7)
		return
	var color: Color = Game.RARITY_COLORS[item.rarity]
	%NameLabel.text = Game.item_name(item)
	%NameLabel.modulate = color
	%StatLabel.text = Game.item_stat_text(item)
	%RarityLabel.text = "%s・%d 級%s" % [Game.RARITY_NAMES[item.rarity], item.ilvl, " ◆%d" % item.affixes.size() if not item.get("affixes", []).is_empty() else ""]
	%RarityLabel.modulate = color
	self_modulate = color.lerp(Color.WHITE, 0.6)
