extends Control
## Fantasy UI Borders 示範：版面與樣式都在 scene／fantasy_theme.tres，這裡只接事件。
## Options 開 %SettingsModal，可以即時切換動畫語氣（休閒／精緻）與減少動態。

signal quest_accepted


func _ready() -> void:
	%Accept.pressed.connect(_on_accept)
	%Options.pressed.connect(%SettingsModal.open)
	%Back.pressed.connect(%SettingsModal.close)
	%MotionStyle.pressed.connect(func():
		UiAnim.profile = UiAnim.Profile.PREMIUM if UiAnim.profile == UiAnim.Profile.CASUAL else UiAnim.Profile.CASUAL
		_refresh_settings())
	%ReduceMotion.pressed.connect(func():
		UiAnim.motion_scale = 1.0 if UiAnim.motion_scale == 0.0 else 0.0
		_refresh_settings())
	_refresh_settings()
	# 主選單預設停在 Continue：焦點先隱藏，玩家一按方向鍵或手把就出現
	%Continue.grab_focus(true)


func _refresh_settings() -> void:
	%MotionStyle.text = "Motion: " + ("Casual" if UiAnim.profile == UiAnim.Profile.CASUAL else "Premium")
	%ReduceMotion.text = "Reduce motion: " + ("On" if UiAnim.motion_scale == 0.0 else "Off")


func _on_accept() -> void:
	%Accept.text = "Quest accepted"
	%Accept.disabled = true
	%Title.text = "Quest — in progress"
	quest_accepted.emit()
