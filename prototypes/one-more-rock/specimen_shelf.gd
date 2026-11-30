extends StaticBody3D

@onready var displays: Node3D = %Displays
@onready var tally: Label3D = %Tally

var kept: Dictionary[int, int] = {}
var best: Dictionary[int, float] = {}
var collected := 0


func register_sample(index: int) -> void:
	if index < 0 or index >= displays.get_child_count():
		return
	var bay := displays.get_child(index)
	var sample := bay.get_node("Sample") as Node3D
	if sample.visible:
		return
	sample.show()
	(bay.get_node("Name") as Label3D).text = bay.get_meta("mineral")
	collected += 1
	tally.text = "圖鑑　%d／%d" % [collected, displays.get_child_count()]
	var motion := create_tween()
	motion.tween_property(sample, "scale", sample.scale, 0.24).from(sample.scale * 0.72).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func keep_sample(index: int, grade: float) -> void:
	if index < 0 or index >= displays.get_child_count():
		return
	var bay := displays.get_child(index)
	kept[index] = kept.get(index, 0) + 1
	best[index] = maxf(best.get(index, 0.0), grade)
	(bay.get_node("Name") as Label3D).text = "%s ×%d\n最佳 ×%.2f" % [bay.get_meta("mineral"), kept[index], best[index]]


func field_note() -> String:
	var leads := ["石英：帶普通原石回台敲開", "方解石：在挖口找金色晶簇", "紫水晶：用鑽尖槌加工紫色晶簇", "碎石：敲開普通原石"]
	for bay in displays.get_children():
		if not bay.get_node("Sample").visible:
			return "圖鑑 %d／%d　%s" % [collected, displays.get_child_count(), leads[bay.get_index()]]
	return "四種標本全數到齊！"
