class_name CollectionEntry
extends PanelContainer

var _title_label: Label = null
var _status_label: Label = null
var _hint_label: Label = null
var _reward_label: Label = null


func _ready() -> void:
	_title_label = get_node_or_null("EntryVBox/TitleLabel") as Label
	_status_label = get_node_or_null("EntryVBox/StatusLabel") as Label
	_hint_label = get_node_or_null("EntryVBox/HintLabel") as Label
	_reward_label = get_node_or_null("EntryVBox/RewardLabel") as Label


func setup(entry: Dictionary, is_discovered: bool) -> void:
	if _title_label == null:
		_title_label = get_node_or_null("EntryVBox/TitleLabel") as Label
		_status_label = get_node_or_null("EntryVBox/StatusLabel") as Label
		_hint_label = get_node_or_null("EntryVBox/HintLabel") as Label
		_reward_label = get_node_or_null("EntryVBox/RewardLabel") as Label
	var title := str(entry.get("title", "景觀"))
	var reward := int(entry.get("reward", 0))
	var static_goal := bool(entry.get("static_goal", false))
	if _title_label != null:
		_title_label.text = title
	if _status_label != null:
		_status_label.text = "成長目標" if static_goal else ("已收藏" if is_discovered else "尚未發現")
		_status_label.modulate = Color("ffe2a3") if static_goal else (Color("b9f0b4") if is_discovered else Color("f2d9aa"))
	if _hint_label != null:
		_hint_label.text = str(entry.get("condition", "")) if is_discovered and not static_goal else str(entry.get("hint", entry.get("teaser", "")))
	if _reward_label != null:
		_reward_label.text = "擴島後　島邊長 +4 格" if static_goal else ("獎勵　+%d 景觀資源" % reward)
		_reward_label.modulate = Color("ffe6a6") if (is_discovered or static_goal) else Color("f0d9ae")
	modulate = Color.WHITE if (is_discovered or static_goal) else Color(0.96, 0.94, 0.89, 1.0)
