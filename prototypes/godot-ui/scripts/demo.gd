extends Control
## 羊皮紙示範：樣式在 parchment_theme.tres，彈窗開關、遮罩、Esc 與焦點交給 kit 的 Modal（%Overlay、%BagOverlay）。
## 背景暗度在 scene 裡各彈窗 Dim 顏色的 alpha 調；開關音高在 Modal 的 open_pitch／close_pitch。

var _count := 0


func _ready() -> void:
	preload("res://scripts/motion_options.gd").connect_buttons(%Menu/Items/Audio, %Menu/Items/Video)
	%Draw.grab_focus(true)
	%Long.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/fantasy_demo.tscn"))
	%Plus.pressed.connect(func():
		_count += 1
		%Counter.text = str(_count))
	%MenuToggle.pressed.connect(%Overlay.open)
	%Back.pressed.connect(%Overlay.close)
	%Bag.pressed.connect(%BagOverlay.open)
	%Inventory.closed.connect(%BagOverlay.close)
	var n := 0
	for i in 5:
		n += 1
		%Hand.add_card(str(n))
	%Draw.pressed.connect(func():
		n += 1
		%Hand.add_card(str(n)))
