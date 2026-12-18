extends "res://scripts/juicy_button.gd"
## One piece of gear (or an empty slot) as a tappable card: name in its rarity colour, main stat, rarity and affix
## count (◆), and how it compares with the piece worn in its slot (▲ stronger, ▼ weaker; the town explains them).

var item: Dictionary = {}


func show_item(new_item: Dictionary, empty_text: String = "") -> void:
	item = new_item
	modulate.a = 1.0
	if item.is_empty():
		%NameLabel.text = empty_text
		%NameLabel.modulate = Color(0.6, 0.6, 0.6)
		%StatLabel.text = "（空）"
		%RarityLabel.text = ""
		%CompareLabel.text = ""
		self_modulate = Color(0.7, 0.7, 0.7)
		return
	var color: Color = Game.RARITY_COLORS[item.rarity]
	%NameLabel.text = Game.item_name(item)
	%NameLabel.modulate = color
	%StatLabel.text = Game.item_stat_text(item)
	%RarityLabel.text = "%s・Lv%d%s" % [Game.RARITY_NAMES[item.rarity], item.ilvl,
		" ◆%d" % item.affixes.size() if not item.get("affixes", []).is_empty() else ""]
	%RarityLabel.modulate = color
	%CompareLabel.modulate = Color.WHITE
	%CompareLabel.text = _compare_text()
	self_modulate = color.lerp(Color.WHITE, 0.6)


## A drop the full bag salvaged on the spot (the battle result lists it, dimmed).
func mark_salvaged(gold: int, shards: int) -> void:
	%RarityLabel.text = "已分解 +%d 金幣" % gold
	%RarityLabel.modulate = Color(0.85, 0.85, 0.9)
	%CompareLabel.text = "碎晶 +%d" % shards
	%CompareLabel.modulate = Color(0.85, 0.85, 0.9)
	modulate.a = 0.6


func _compare_text() -> String:
	var diff: float = Game.item_diff(item)
	var parts: Array[String] = []
	if absf(diff) >= 0.05:
		parts.append("%s %s" % ["▲" if diff > 0.0 else "▼", str(snappedf(absf(diff), 0.1))])
	if item.get("kept", false):
		parts.append("保管")
	return "　".join(parts)
