extends SceneTree
## godot --headless --path . -s tests/test_ui.gd

func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var demo: Control = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	var start := demo.get_node("%Bag") as JuicyButton
	# ContainerTween 在 _ready 同步設透明；第一個元素 0.01 秒就淡入完，所以在跑任何一幀之前檢查
	if not _ok(start.modulate.a == 0.0, "children start transparent"): return
	if not _ok(start.visible, "visible untouched"): return
	await process_frame
	await create_timer(0.6).timeout
	if not _ok(is_equal_approx(start.modulate.a, 1.0) and start.offset_transform_scale.is_equal_approx(Vector2.ONE)): return
	# scale_ratio: long button animates less
	var long := demo.get_node("%Long") as JuicyButton
	if not _ok(long.scale_ratio() < start.scale_ratio(), "longer -> smaller ratio"): return
	if not _ok(long.scale_ratio() >= 0.5): return
	# hover squash then return to rotation 0
	start.mouse_entered.emit()
	await create_timer(0.05).timeout
	if not _ok(start.offset_transform_rotation != 0.0 and start.offset_transform_scale != Vector2.ONE and start.scale == Vector2.ONE): return
	var pitches := {}
	for i in 8:
		start.mouse_entered.emit()
		var ps: float = start.last_sfx.pitch_scale
		if not _ok(absf(ps - 1.0) <= start.pitch_jitter, "pitch within jitter"): return
		pitches[ps] = true
	if not _ok(pitches.size() > 1, "pitch varies"): return
	start.mouse_exited.emit()
	if not _ok(start.last_sfx == null, "unhover is silent (unhover_sound = null in scene)"): return
	await create_timer(0.3).timeout
	if not _ok(is_zero_approx(start.offset_transform_rotation) and start.offset_transform_scale.is_equal_approx(Vector2.ONE)): return
	# shadow directions
	if not _ok(demo.get_node("%MenuToggle/Shadow").offset_left < 0): return
	if not _ok(demo.get_node("%Plus/Shadow").offset_left == 0): return
	# tween_once via plain assignment
	var plus := demo.get_node("%Plus") as JuicyButton
	var plus_rect := plus.get_global_rect()
	var tap := InputEventMouseButton.new()
	tap.position = plus_rect.get_center()
	tap.global_position = tap.position
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	root.push_input(tap, true)
	await create_timer(0.17).timeout
	if not _ok(plus.offset_transform_scale.is_equal_approx(Vector2(2.0 - plus.press_scale, plus.press_scale)), "button squishes while held"): return
	if not _ok(plus.get_global_rect() == plus_rect, "press leaves the button layout intact"): return
	var release := tap.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)
	await process_frame; await process_frame
	var counter := demo.get_node("%Counter") as Label
	if not _ok(counter.text == "1" and counter.offset_transform_scale != Vector2.ONE, "counter punched"): return
	await create_timer(0.2).timeout
	if not _ok(plus.offset_transform_scale.x > plus.press_scale, "button rebounds after release"): return
	# visibility-triggered menu, visible of children untouched
	var toggle_pos := (demo.get_node("%MenuToggle") as Control).global_position
	demo.get_node("%MenuToggle").pressed.emit()
	await process_frame
	var audio := demo.get_node("%Menu/Items/Audio") as Control
	if not _ok(audio.visible and audio.modulate.a == 0.0): return
	await create_timer(0.6).timeout
	if not _ok(is_equal_approx(audio.modulate.a, 1.0)): return
	if not _ok((demo.get_node("%MenuToggle") as Control).global_position == toggle_pos, "menu overlay must not move layout"): return
	demo.get_node("%Back").pressed.emit()
	await process_frame
	var ov := demo.get_node("%Overlay") as Control
	if not _ok(ov.visible and ov.mouse_filter == Control.MOUSE_FILTER_IGNORE and ov.get_node("Dim").mouse_filter == Control.MOUSE_FILTER_IGNORE, "closing overlay animates and lets clicks through"): return
	await create_timer(0.25).timeout
	if not _ok(not ov.visible, "back closes overlay"): return
	var head := demo.get_node("%Menu/Items/MenuHead") as Control
	if not _ok(is_equal_approx(head.modulate.a, 1.0)): return
	# card hand: dummy slots expand/shrink, fan via offset transform
	var hand := demo.get_node("%Hand") as CardHand
	if not _ok(hand.live_slots().size() == 5, "5 cards"): return
	var first := hand.live_slots()[0]
	if not _ok(first.offset_transform_rotation < 0.0 and first.rotation == 0.0, "fan rotates visually"): return
	demo.get_node("%Draw").pressed.emit()
	await create_timer(0.3).timeout
	if not _ok(hand.live_slots().size() == 6 and is_equal_approx(hand.live_slots()[5].custom_minimum_size.x, hand.slot_width), "drawn slot expanded"): return
	var w := hand.get_combined_minimum_size().x
	hand.live_slots()[0].get_child(0).pressed.emit()
	await create_timer(0.4).timeout
	if not _ok(hand.get_child_count() == 5 and hand.get_combined_minimum_size().x < w, "played card removed, hand shrank"): return
	# inventory: open overlay, select -> move / merge / swap, loot stacks
	demo.get_node("%Bag").pressed.emit()
	await create_timer(0.6).timeout
	var inv := demo.get_node("%Inventory") as Inventory
	var sl := inv.slots()
	if not _ok(sl.size() == 24 and (demo.get_node("%Inventory/VBox/Grid") as GridContainer).columns == 6, "6-col grid of 24"): return
	if not _ok(is_equal_approx(sl[23].modulate.a, 1.0), "grid slots appeared"): return
	var apple := sl[0].item
	sl[0].pressed.emit(); sl[10].pressed.emit()
	if not _ok(sl[0].is_empty() and sl[10].item == apple and sl[10].count == 5, "move to empty"): return
	sl[1].pressed.emit(); sl[10].pressed.emit()
	if not _ok(sl[10].item != apple and sl[1].item == apple, "swap"): return
	inv.add_item(apple, 2)
	if not _ok(sl[1].count == 7, "loot stacks onto same item"): return
	await process_frame
	if not _ok(sl[1].get_node("%Count").text == "7", "count label"): return
	inv.get_node("%Loot").pressed.emit()
	var bursts := 0
	for s in sl:
		for c in s.get_children():
			if c is CPUParticles2D and c.emitting:
				bursts += 1
	if not _ok(bursts == 1, "loot bursts on the receiving slot"): return
	inv.get_node("%Close").pressed.emit()
	await create_timer(0.25).timeout
	if not _ok(not demo.get_node("%BagOverlay").visible, "close bag"): return
	# Modal：Esc／手把 B 關最上面的彈窗
	demo.get_node("%MenuToggle").pressed.emit()
	await create_timer(0.3).timeout
	if not _ok(Modal.top() == demo.get_node("%Overlay"), "menu is the top modal"): return
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	await create_timer(0.25).timeout
	if not _ok(not demo.get_node("%Overlay").visible and Modal.top() == null, "ui_cancel closes the menu"): return
	# 樣式只有一個來源：按鈕不再帶逐節點覆寫
	if not _ok(not start.has_theme_stylebox_override("normal") and start.get_theme_stylebox("focus") is StyleBoxFlat, "parchment theme styles the buttons"): return
	demo.get_node("%Menu/Items/Video").pressed.emit()
	if not _ok(UiAnim.motion_scale == 0.0, "parchment menu uses shared motion settings"): return
	demo.get_node("%Menu/Items/Video").pressed.emit()
	TranslationServer.set_locale("zh_TW")
	if not _ok(demo.tr("Fantasy showcase") == "奇幻介面展示", "Traditional Chinese showcase text"): return
	demo.queue_free()
	await process_frame
	await create_timer(0.55).timeout
	print("ALL PASS")
	quit()


func _ok(cond: bool, msg := "") -> bool:
	if not cond:
		push_error("FAIL " + msg)
		quit(1)
	return cond
