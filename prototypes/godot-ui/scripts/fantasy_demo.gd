extends Control
## Fantasy UI Borders 示範：版面與樣式都在 scene／fantasy_theme.tres，這裡只接事件。
## Options 開 %SettingsModal，可以即時切換動畫語氣（活潑／沉穩）與減少動態。

signal quest_accepted


func _ready() -> void:
	%Continue.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/demo.tscn"))
	%NewGame.pressed.connect(func(): get_tree().reload_current_scene())
	%Accept.pressed.connect(_on_accept)
	%Options.pressed.connect(%SettingsModal.open)
	%Back.pressed.connect(%SettingsModal.close)
	preload("res://scripts/motion_options.gd").connect_segments(%Playful, %Refined, %ReduceOff, %ReduceOn)
	# 主選單預設停在 Continue：焦點先隱藏，玩家一按方向鍵或手把就出現
	%Continue.grab_focus(true)


func _on_accept() -> void:
	%Accept.text = "Quest accepted"
	if %Accept.has_focus():
		%Continue.grab_focus()
	%Accept.disabled = true
	%Title.text = "Quest — in progress"
	quest_accepted.emit()
