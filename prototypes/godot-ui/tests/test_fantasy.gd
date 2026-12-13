extends SceneTree
## godot --headless --path . -s tests/test_fantasy.gd

const FontCheck = preload("res://addons/proto_kit/font_check.gd")
const SERIF := "res://assets/fonts/NotoSerifTC-Bold.ttf"
const SANS := "res://assets/fonts/NotoSansTC-Medium.otf"


func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var demo: Control = load("res://scenes/fantasy_demo.tscn").instantiate()
	root.add_child(demo)
	await create_timer(0.8).timeout
	var slots := demo.get_node("%Slots").get_children()
	if not _ok(slots.size() == 3 and slots[0].button_pressed and slots[0].get_node("Count").text == "3", "scene keeps slot counts and default selection"): return
	if not _ok(slots[1].get_node("Count").text == "" and slots[2].get_node("Count").text == "", "single items show no count"): return
	slots[1].button_pressed = true
	if not _ok(not slots[0].button_pressed, "ButtonGroup keeps one slot selected"): return
	var picked := slots[1].get_theme_stylebox("pressed") as StyleBoxTexture
	if not _ok(picked.texture.resource_path.ends_with("panel-transparent-center-002.png"), "selected slot uses a gold frame, not a white fill"): return
	var accept := demo.get_node("%Accept") as Button
	if not _ok(accept.get_theme_stylebox("normal") is StyleBoxTexture and demo.get_node("%NewGame").get_theme_stylebox("normal") is StyleBoxEmpty, "theme variations style the buttons"): return
	if not _ok(not demo.get_node("%NewGame/Shadow").visible and demo.get_node("%Continue/Shadow").visible, "text buttons drop the shadow"): return
	# 字的階層與焦點框
	if not _ok(demo.get_node("%Title").get_theme_font("font").resource_path == SERIF and accept.get_theme_font("font").resource_path == SERIF, "titles and buttons use the serif"): return
	if not _ok(demo.get_node("Margin/Layout/Quest/Body/Description").get_theme_font("font").resource_path == SANS, "body text uses the sans"): return
	if not _ok(accept.get_theme_stylebox("focus") is StyleBoxTexture and slots[0].get_theme_stylebox("focus") is StyleBoxTexture, "focus is visible"): return
	for path in [SERIF, SANS]:
		var missing: String = FontCheck.missing_characters(load(path))
		if not _ok(missing.is_empty(), "%s has every character (missing: %s)" % [path, missing]): return
	var fired := [false]
	demo.quest_accepted.connect(func(): fired[0] = true)
	accept.pressed.emit()
	if not _ok(fired[0] and accept.disabled and accept.text == "Quest accepted", "accepting the quest"): return

	# 設定彈窗：鍵盤操作時焦點落進彈窗、背後的畫面拿不到焦點，Esc 關掉後焦點回到 Options
	InputHint.device = InputHint.Device.KEYBOARD
	var options := demo.get_node("%Options") as Button
	options.grab_focus()
	options.pressed.emit()
	await create_timer(0.3).timeout
	var modal := demo.get_node("%SettingsModal") as Modal
	var focused := root.gui_get_focus_owner()
	if not _ok(modal.visible and Modal.top() == modal, "options opens the settings modal"): return
	if not _ok(focused == demo.get_node("%MotionStyle") and focused.has_focus(true), "keyboard focus lands inside the modal"): return
	if not _ok((demo.get_node("Margin") as Control).focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "screen behind the modal cannot take focus"): return
	demo.get_node("%MotionStyle").pressed.emit()
	if not _ok(UiAnim.profile == UiAnim.Profile.PREMIUM and demo.get_node("%MotionStyle").text == "Motion: Premium", "motion style switches to premium"): return
	demo.get_node("%ReduceMotion").pressed.emit()
	if not _ok(UiAnim.motion_scale == 0.0 and demo.get_node("%ReduceMotion").text == "Reduce motion: On", "reduce motion"): return
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	await process_frame
	await process_frame
	if not _ok(not modal.visible and Modal.top() == null, "ui_cancel closes the modal (instant with reduce motion)"): return
	if not _ok(root.gui_get_focus_owner() == options, "focus returns to Options"): return
	if not _ok((demo.get_node("Margin") as Control).focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "screen focus restored"): return
	UiAnim.profile = UiAnim.Profile.CASUAL
	UiAnim.motion_scale = 1.0

	# 按鍵提示依裝置換圖；觸控時整列隱藏
	var icon := demo.get_node("%ConfirmIcon") as TextureRect
	var label := demo.get_node("%Hints/ConfirmLabel") as Label
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	root.push_input(pad)
	if not _ok(icon.texture.resource_path.ends_with("xbox_button_a.png"), "gamepad prompt"): return
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	root.push_input(touch, true)
	if not _ok(not icon.visible and not label.visible, "touch hides the prompts"): return
	var key := InputEventKey.new()
	key.keycode = KEY_DOWN
	key.pressed = true
	root.push_input(key)
	if not _ok(icon.visible and label.visible and icon.texture.resource_path.ends_with("keyboard_enter.png"), "keyboard prompt"): return
	demo.queue_free()
	await process_frame
	await create_timer(0.55).timeout
	print("ALL PASS")
	quit(0)


func _ok(cond: bool, msg := "") -> bool:
	if not cond:
		printerr("FAIL: ", msg)
		quit(1)
	return cond
