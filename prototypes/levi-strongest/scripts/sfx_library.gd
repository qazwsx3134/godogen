extends VBoxContainer
## Preview-page list of every game sound: plays through the game's own sound bank, so file, volume and voices match.

const GROUPS := {
	"立體機動": {&"aim": "瞄準、重瞄", &"launch": "瓦斯起飛", &"hook_fire": "射出鉤索", &"catch_wall": "鉤中牆壁",
		&"catch_wood": "鉤中樹木", &"catch_body": "鉤中巨人", &"reel": "鋼索繃緊", &"release": "鉤索鬆脫",
		&"jet": "持續噴氣（循環）", &"empty": "沒有瓦斯", &"turn": "空中轉向", &"pursuit": "追擊", &"land": "落地",
		&"bounce": "撞牆", &"masonry": "撞建築", &"tree": "撞樹", &"body_bump": "撞巨人"},
	"斬擊": {&"slash": "揮刀", &"hit": "普通命中", &"heavy": "重擊", &"critical": "後頸爆擊", &"clang": "硬質化擋刀",
		&"blade": "換刀", &"spin": "迴旋斬", &"kill": "擊殺", &"combo": "連斬", &"relay": "改線延長連斬", &"hurt": "玩家受傷"},
	"巨人": {&"step": "踏步", &"dart": "奇行種突進", &"warn": "攻擊蓄力", &"swipe": "一般巨人揮擊", &"rush_hit": "奇行種攻擊",
		&"stomp": "硬質化重踏", &"fall": "倒地", &"boss_warn": "Boss 蓄力", &"boss_slam": "Boss 砸地", &"boss_phase": "Boss 弱點全破"},
	"掉落與流程": {&"drop": "補給掉落", &"gear_drop": "裝備箱出現", &"pickup": "撿到補給", &"magnet": "清關回收",
		&"gear": "裝備入袋", &"collected": "回收完成", &"clear": "過關", &"unlock": "選定技能", &"transition": "進入下一關",
		&"revive": "復活", &"defeat": "戰敗"},
}


func _ready() -> void:
	var rest: Array = %Sfx._streams.keys()
	var synth := 0
	for group: String in GROUPS:
		_heading(group)
		for event: StringName in GROUPS[group]:
			synth += _add(event, GROUPS[group][event])
			rest.erase(event)
	if not rest.is_empty():   # added to sfx.gd but not named above yet
		_heading("未分類")
		for event: StringName in rest:
			synth += _add(event, "")
	%Title.text = "音效庫   %d 個音檔 · %d 個合成音" % [%Sfx._streams.size() - synth, synth]
	%Sounds.item_selected.connect(_play)
	visibility_changed.connect(func() -> void: %Sfx.jet(false))


func _heading(text: String) -> void:
	var row: int = %Sounds.add_item(text, null, false)
	%Sounds.set_item_custom_fg_color(row, Color(1, 0.85, 0.2))


## Returns 1 for a synth placeholder, 0 for a file.
func _add(event: StringName, label: String) -> int:
	var synth: bool = %Sfx.source_of(event) == "synth"
	var row: int = %Sounds.add_item("%s · %s   %.2f s%s" % [label, event, %Sfx.stream_for(event).get_length(), "（合成）" if synth else ""])
	%Sounds.set_item_metadata(row, event)
	return int(synth)


func _play(row: int) -> void:
	var event: StringName = %Sounds.get_item_metadata(row)
	%Sfx.jet(event == &"jet" and not %Sfx._jet.playing)
	if event != &"jet":
		%Sfx.play(event)
