extends SceneTree
## 一次性修補工具（2026-12-09 已套用；scene 與 Theme 之後可能手動改過，不要重跑）。
## 把羊皮紙示範的逐節點 theme_override 收進 scenes/parchment_theme.tres、換上 Noto 字型與焦點框，
## 兩個示範的彈窗改用 kit 的 Modal，奇幻示範加設定彈窗與按鍵提示列。
## 子 scene 要先存好才能被上層讀到，所以分三段、各跑一次（同一個行程會讀到快取的舊版）：
##   godot --headless --path . -s tools/apply_ui_foundation.gd -- base
##   godot --headless --path . -s tools/apply_ui_foundation.gd -- inventory
##   godot --headless --path . -s tools/apply_ui_foundation.gd -- screens

const SceneBuilder = preload("res://addons/proto_kit/scene_builder.gd")

const SANS := "res://assets/fonts/NotoSansTC-Medium.otf"
const SERIF := "res://assets/fonts/NotoSerifTC-Bold.ttf"
const PARCHMENT := "res://scenes/parchment_theme.tres"
const FANTASY := "res://scenes/fantasy_theme.tres"
const MODAL := "res://addons/proto_kit/ui_anim/modal.gd"
const INPUT_HINT := "res://addons/proto_kit/ui_anim/input_hint.gd"
const FANTASY_BUTTON := "res://scenes/fantasy_button.tscn"

const INK := Color(0.23137255, 0.16470589, 0.11764706)
const CREAM := Color(1, 0.9529412, 0.8392157)
const RING := Color("c8641e")       ## 羊皮紙焦點框
const GOLD := Color(1.0, 0.82, 0.42) ## 奇幻焦點框與選中格

const STYLE_KEYS := ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed", "panel"]
const COLOR_KEYS := ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color", "font_outline_color"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else ""
	var ok := false
	match phase:
		"base":
			ok = _base()
		"inventory":
			ok = _inventory()
		"screens":
			ok = _screens()
		_:
			push_error("phase: base | inventory | screens")
	quit(0 if ok else 1)


# ---------- base：Theme 與元件 ----------

func _base() -> bool:
	if ResourceSaver.save(_parchment_theme(), PARCHMENT) != OK:
		return false
	_fantasy_theme()
	var ok := true
	ok = _patch("res://scenes/juicy_button.tscn", func(root: Node) -> void:
		_strip(root)
		root.theme = load(PARCHMENT)) and ok
	ok = _patch("res://scenes/item_slot.tscn", func(root: Node) -> void:
		_strip(root)
		root.theme = load(PARCHMENT)
		root.theme_type_variation = &"ItemSlot"
		root.get_node("Count").theme_type_variation = &"SlotCount") and ok
	ok = _patch("res://scenes/card.tscn", func(root: Node) -> void:
		_strip(root)
		root.theme = load(PARCHMENT)
		root.theme_type_variation = &"CardButton") and ok
	ok = _patch("res://scenes/fantasy_slot.tscn", func(root: Node) -> void:
		var count := root.get_node("Count") as Label
		count.text = ""  # 沒有堆疊時不顯示數量
		count.anchor_left = 1.0
		count.anchor_right = 1.0
		count.offset_left = -46.0
		count.offset_right = -10.0
		count.offset_top = -32.0
		count.offset_bottom = -6.0
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT) and ok
	return ok


func _parchment_theme() -> Theme:
	var t := Theme.new()
	var sans: Font = load(SANS)
	var serif: Font = load(SERIF)
	var frame: StyleBox = load("res://scenes/button_frame.tres")
	t.default_font = sans
	t.default_font_size = 22
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = RING
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(4)
	ring.set_expand_margin_all(5)
	for s in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(s, "Button", frame)
	t.set_stylebox("focus", "Button", ring)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		t.set_color(c, "Button", INK)
	t.set_font("font", "Button", serif)
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", frame)
	# 字的階層：標題／小標／數字用明體，內文用黑體
	_label_variation(t, "Title", serif, 48)
	_label_variation(t, "Heading", serif, 28)
	_label_variation(t, "Number", serif, 40)
	_label_variation(t, "SlotCount", serif, 18)
	t.set_color("font_outline_color", "SlotCount", CREAM)
	t.set_constant("outline_size", "SlotCount", 6)
	t.set_type_variation("CardButton", "Button")
	t.set_font_size("font_size", "CardButton", 36)
	# 道具格：同一張框，內距 0 讓圖示塞滿
	var slot := StyleBoxTexture.new()
	slot.texture = load("res://assets/kenney/button_frame.png")
	slot.set_texture_margin_all(6)
	slot.set_content_margin_all(0)
	t.set_type_variation("ItemSlot", "Button")
	for s in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(s, "ItemSlot", slot)
	return t


func _label_variation(t: Theme, name: String, font: Font, size: int) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)


func _fantasy_theme() -> void:
	var t: Theme = load(FANTASY)
	var serif: Font = load(SERIF)
	t.default_font = load(SANS)
	t.set_font("font", "Button", serif)
	for v in ["PanelTitle", "PanelHeader", "BannerBig", "SlotCount"]:
		t.set_font("font", v, serif)
	# 焦點框：金色花框套在外圈，鍵盤／手把才看得到
	var focus := _fantasy_box("panel-border-009.png", GOLD, 0)
	focus.set_expand_margin_all(5)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("focus", "FantasySlot", focus)
	# 選中的道具格：維持深底，只把框換成亮金，不再整格變白蓋掉圖示
	var picked := _fantasy_box("panel-transparent-center-002.png", GOLD, 10)
	t.set_stylebox("pressed", "FantasySlot", picked)
	t.set_stylebox("hover_pressed", "FantasySlot", picked)
	ResourceSaver.save(t, FANTASY)


func _fantasy_box(file: String, tint: Color, pad: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/kenney/fantasy/" + file)
	sb.set_texture_margin_all(16)
	sb.set_content_margin_all(pad)
	sb.modulate_color = tint
	return sb


# ---------- inventory ----------

func _inventory() -> bool:
	return _patch("res://scenes/inventory.tscn", func(root: Node) -> void:
		_strip(root)
		root.theme = load(PARCHMENT)
		root.get_node("VBox/Header/Title").theme_type_variation = &"Heading")


# ---------- screens ----------

func _screens() -> bool:
	var ok := _patch("res://scenes/demo.tscn", func(root: Node) -> void:
		_strip(root)
		root.theme = load(PARCHMENT)
		root.get_node("Center/Columns/Title/TitleLabel").theme_type_variation = &"Title"
		root.get_node("Center/Columns/Title/Counter").theme_type_variation = &"Number"
		root.get_node("Overlay/Center/Menu/Items/MenuHead").theme_type_variation = &"Heading"
		# 上半部的底緣對齊手牌頂端，計數器不再被手牌蓋住
		var center := root.get_node("Center") as Control
		center.anchor_bottom = 1.0
		center.offset_bottom = -205.0
		root.get_node("Center/Columns/Title").add_theme_constant_override("separation", 12)
		for ov in ["Overlay", "BagOverlay"]:
			_make_modal(root.get_node(ov), false))
	ok = _patch("res://scenes/fantasy_demo.tscn", _fantasy_screen) and ok
	return ok


func _fantasy_screen(root: Node) -> void:
	var slots := root.get_node("Margin/Layout/Row/Inventory/Body/Slots")
	for s in ["Sword", "Book", "Crystal"]:
		root.set_editable_instance(slots.get_node(s), true)
		var count := slots.get_node(s + "/Count") as Label
		if s != "Sword":
			count.text = ""
		# 實例存著舊的置中座標，改回和 fantasy_slot.tscn 相同的右下角
		count.anchor_left = 1.0
		count.anchor_right = 1.0
		count.offset_left = -46.0
		count.offset_right = -10.0
		count.offset_top = -32.0
		count.offset_bottom = -6.0
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# 設定彈窗
	var modal := Control.new()
	modal.visible = false
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	SceneBuilder.put(root, SceneBuilder.unique(modal), "SettingsModal")
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	SceneBuilder.add(modal, dim, "Dim")
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneBuilder.add(modal, center, "Center")
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"FantasyPanel"
	panel.custom_minimum_size = Vector2(440, 0)
	SceneBuilder.add(center, panel, "Panel")
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	SceneBuilder.add(panel, body, "Body")
	var title := Label.new()
	title.text = "Options"
	title.theme_type_variation = &"PanelTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SceneBuilder.add(body, title, "Title")
	for spec in [["MotionStyle", "Motion: Casual", &"OutlineButton"], ["ReduceMotion", "Reduce motion: Off", &"OutlineButton"], ["Back", "Back", &""]]:
		var b := SceneBuilder.instance(FANTASY_BUTTON) as Button
		b.text = spec[1]
		if spec[2] != &"":
			b.theme_type_variation = spec[2]
		SceneBuilder.add(body, SceneBuilder.unique(b), spec[0])
	_make_modal(modal, true)

	# 右下角按鍵提示列：依最後用的裝置換圖，觸控時整列隱藏
	var hints := HBoxContainer.new()
	hints.alignment = BoxContainer.ALIGNMENT_END
	hints.add_theme_constant_override("separation", 8)
	hints.anchor_left = 1.0
	hints.anchor_top = 1.0
	hints.anchor_right = 1.0
	hints.anchor_bottom = 1.0
	hints.offset_left = -420.0
	hints.offset_top = -64.0
	hints.offset_right = -28.0
	hints.offset_bottom = -24.0
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneBuilder.put(root, SceneBuilder.unique(hints), "Hints")
	_hint(hints, "Confirm", "keyboard_enter", "xbox_button_a", "Select")
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	SceneBuilder.add(hints, gap, "Gap")
	_hint(hints, "Cancel", "keyboard_escape", "xbox_button_b", "Back")


func _hint(parent: Node, prefix: String, key: String, pad: String, text: String) -> void:
	var icon := TextureRect.new()
	icon.set_script(load(INPUT_HINT))
	icon.custom_minimum_size = Vector2(36, 36)
	icon.set("keyboard_icon", load("res://assets/kenney/prompts/%s.png" % key))
	icon.set("gamepad_icon", load("res://assets/kenney/prompts/%s.png" % pad))
	SceneBuilder.add(parent, SceneBuilder.unique(icon), prefix + "Icon")
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"BannerSmall"
	SceneBuilder.add(parent, label, prefix + "Label")
	var hide: Array[CanvasItem] = [label]
	icon.set("hide_with", hide)


func _make_modal(node: Node, animate_panel: bool) -> void:
	node.set_script(load(MODAL))
	node.set("open_sound", load("res://assets/sfx/open.ogg"))
	node.set("close_sound", load("res://assets/sfx/close.ogg"))
	node.set("animate_panel", animate_panel)


# ---------- 共用 ----------

## 拿掉樣式類覆寫（stylebox、字色、字級、描邊），排版類（separation、margin）保留。
func _strip(n: Node) -> void:
	if n is Control:
		var c := n as Control
		for k in STYLE_KEYS:
			c.remove_theme_stylebox_override(k)
		for k in COLOR_KEYS:
			c.remove_theme_color_override(k)
		c.remove_theme_font_size_override("font_size")
		c.remove_theme_constant_override("outline_size")
	for child in n.get_children():
		_strip(child)


func _patch(path: String, change: Callable) -> bool:
	var opened := SceneBuilder.open_scene(path)
	if opened.root == null:
		return false
	var before := SceneBuilder.count_nodes(opened.root)
	change.call(opened.root)
	var refs: Array = opened.refs.duplicate()
	if path.ends_with("fantasy_demo.tscn") and not refs.has(FANTASY_BUTTON):
		refs.append(FANTASY_BUTTON)
	var result := SceneBuilder.save_scene(opened.root, path, {"overwrite": true, "expected_refs": refs})
	print("%s: %d -> %d nodes" % [path, before, result.nodes])
	return result.ok
