extends Control
## 羊皮紙示範：樣式在 parchment_theme.tres，彈窗開關、遮罩、Esc 與焦點交給 kit 的 Modal（%Overlay、%BagOverlay）。
## 背景暗度在 scene 裡各彈窗 Dim 顏色的 alpha 調；開關音高在 Modal 的 open_pitch／close_pitch。

## 示範牌組：名稱與效果是 msgid，zh_TW 在 assets/zh_TW.po。
const DECK: Array[Dictionary] = [
	{"cost": 1, "name": "Strike", "desc": "Deal 6 damage."},
	{"cost": 1, "name": "Defend", "desc": "Gain 5 block."},
	{"cost": 2, "name": "Fireball", "desc": "Deal 12 damage."},
	{"cost": 1, "name": "Heal", "desc": "Restore 8 health."},
	{"cost": 0, "name": "Dash", "desc": "Draw 1 card."},
]

var _count := 0
var _drawn := 0


func _ready() -> void:
	preload("res://scripts/motion_options.gd").connect_segments(%Playful, %Refined, %ReduceOff, %ReduceOn)
	%Draw.grab_focus(true)
	%Long.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/fantasy_demo.tscn"))
	%Plus.pressed.connect(func():
		_count += 1
		%Counter.text = str(_count))
	%MenuToggle.pressed.connect(%Overlay.open)
	%Back.pressed.connect(%Overlay.close)
	%Bag.pressed.connect(%BagOverlay.open)
	%Inventory.closed.connect(%BagOverlay.close)
	for i in 5:
		_draw_card()
	%Draw.pressed.connect(_draw_card)


func _draw_card() -> void:
	%Hand.add_card(DECK[_drawn % DECK.size()])
	_drawn += 1
