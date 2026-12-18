extends Control
## Survey Corps tactical loadout screen: 4-slot equipment bar with inline stats, live Combat Specs dashboard
## (base + gear + talents, with live delta preview when inspecting a backpack item), inspector strip, and supply bag.

signal closed
signal changed

const Armory = preload("res://scripts/armory.gd")
const BuildStats = preload("res://scripts/build_stats.gd")
const Talents = preload("res://scripts/talents.gd")
const CardScene = preload("res://scenes/item_card.tscn")
const BASE_HP := 5

const STAT_ROWS := [
	{"key": &"max_hp", "label": "最大生命", "kind": "hp"},
	{"key": &"damage", "label": "斬擊傷害", "kind": "mult_pct"},
	{"key": &"reach", "label": "斬擊範圍", "kind": "flat_px"},
	{"key": &"gas_max", "label": "瓦斯上限", "kind": "mult_pct"},
	{"key": &"gas_saving", "label": "瓦斯節省", "kind": "save_pct"},
	{"key": &"blade_saving", "label": "刀刃省耗", "kind": "save_pct"},
	{"key": &"energy", "label": "氣力累積", "kind": "mult_pct"},
	{"key": &"launch", "label": "發射初速", "kind": "mult_pct"},
]

var armory: RefCounted
var talents: RefCounted
var selected := ""


func _ready() -> void:
	%CloseButton.pressed.connect(func() -> void:
		hide()
		closed.emit())
	%EquipButton.pressed.connect(_equip)
	%MergeButton.pressed.connect(_merge)
	for slot: StringName in Armory.SLOTS:
		get_node("%" + _slot_node(slot)).pressed.connect(_unequip.bind(slot))


func open(gear: RefCounted, talent_tree: RefCounted = null) -> void:
	armory = gear
	talents = talent_tree
	selected = ""
	refresh()
	show()


static func _slot_node(slot: StringName) -> String:
	return "Slot" + String(slot).capitalize()


func refresh() -> void:
	var eq_count := 0
	for slot: StringName in Armory.SLOTS:
		var button: Button = get_node("%" + _slot_node(slot))
		if armory.equipped.has(slot):
			eq_count += 1
			var item: Dictionary = armory.equipped[slot]
			button.icon = preload("res://scripts/icons.gd").get_icon(item.id)
			button.text = "%s\n%s" % [Armory.label(item.id, item.rarity), _short_stat(item.id, item.rarity)]
			apply_rarity(button, item.rarity)
		else:
			button.icon = null
			button.text = "%s\n（未裝備）" % Armory.SLOT_NAMES[slot]
			apply_rarity(button, -1)
	%EquippedCount.text = "%d/4 已裝備" % eq_count

	for card: Variant in %Bag.get_children():
		card.queue_free()
	var total_items := 0
	for k: String in armory.sorted_keys():
		var item := Armory.parse(k)
		var cnt: int = armory.backpack[k]
		total_items += cnt
		var card := CardScene.instantiate()
		%Bag.add_child(card)
		var is_sel := k == selected
		var accent: Color = RARITY_ACCENT[clampi(item.rarity, 0, RARITY_ACCENT.size() - 1)]
		card.setup(k, Armory.RARITIES[item.rarity], cnt, accent, is_sel, _short_stat(item.id, item.rarity))
		apply_rarity(card, item.rarity, is_sel)
		card.picked.connect(_select)
	%BagCount.text = "%d 件" % total_items
	%Empty.visible = armory.backpack.is_empty()
	_show_selected()
	_refresh_specs()


func _select(item_key: String) -> void:
	selected = item_key
	refresh()


func _show_selected() -> void:
	if selected == "" or not armory.backpack.has(selected):
		selected = ""
		%SelectedIcon.texture = null
		%Detail.text = "點選下方軍需背包查看裝備素質與替換對比"
		%EquipButton.text = "裝備"
		%EquipButton.disabled = true
		%MergeButton.disabled = true
		return
	var item := Armory.parse(selected)
	var slot: StringName = Armory.ITEMS[item.id].slot
	%SelectedIcon.texture = preload("res://scripts/icons.gd").get_icon(item.id)
	var lines := PackedStringArray([
		"%s（%s）  %s" % [Armory.label(item.id, item.rarity), Armory.SLOT_NAMES[slot], Armory.describe(item.id, item.rarity)],
	])
	if armory.equipped.has(slot):
		var cur: Dictionary = armory.equipped[slot]
		lines.append("目前：%s（%s）" % [Armory.label(cur.id, cur.rarity), Armory.describe(cur.id, cur.rarity)])
		%EquipButton.text = "替換"
	else:
		%EquipButton.text = "裝備"
	if item.rarity < Armory.RARITIES.size() - 1:
		lines.append("三合一 → %s：%s" % [Armory.RARITIES[item.rarity + 1], Armory.describe(item.id, item.rarity + 1)])
	%Detail.text = "\n".join(lines)
	%EquipButton.disabled = false
	%MergeButton.disabled = not armory.can_merge(item.id, item.rarity)


func _refresh_specs() -> void:
	for child: Variant in %StatsGrid.get_children():
		child.queue_free()
	var t_tree: RefCounted = talents if talents else Talents.new()
	var cur_vals := _compute_spec_values(armory.equipped, t_tree)
	var preview_vals := {}
	var previewing: bool = selected != "" and armory.backpack.has(selected)
	if previewing:
		var cand := Armory.parse(selected)
		var slot: StringName = Armory.ITEMS[cand.id].slot
		var sim_eq: Dictionary = armory.equipped.duplicate(true)
		sim_eq[slot] = {"id": cand.id, "rarity": cand.rarity}
		preview_vals = _compute_spec_values(sim_eq, t_tree)
		%CompareHint.text = "預覽替換差值（▲升 / ▼降）"
		%CompareHint.add_theme_color_override("font_color", Color(0.84, 0.74, 0.49, 1))
	else:
		%CompareHint.text = "基礎 + 裝備" + (" + 天賦" if talents else "")
		%CompareHint.add_theme_color_override("font_color", Color(0.54, 0.62, 0.58, 1))

	for row: Dictionary in STAT_ROWS:
		var k: StringName = row.key
		var cur_v: float = cur_vals[k]
		var delta := 0.0
		var changed_stat := false
		if previewing:
			delta = preview_vals[k] - cur_v
			changed_stat = absf(delta) > 0.001

		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _spec_row_box(delta if changed_stat else 0.0))

		var box := HBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_lbl := Label.new()
		name_lbl.text = row.label
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color",
			Color(0.95, 0.96, 0.92, 1) if changed_stat else (Color(0.45, 0.50, 0.48, 1) if previewing else Color(0.66, 0.72, 0.69, 1)))
		box.add_child(name_lbl)

		var val_lbl := Label.new()
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 14)
		var txt := _fmt_spec(cur_v, row.kind)
		var col := _spec_color(cur_v, row.kind)
		if changed_stat:
			var next_txt := _fmt_spec(preview_vals[k], row.kind)
			var sign_mark := "▲+" if delta > 0.0 else "▼-"
			txt = "%s → %s (%s%s)" % [txt, next_txt, sign_mark, _fmt_delta(absf(delta), row.kind)]
			col = Color(0.46, 0.94, 0.56, 1) if delta > 0.0 else Color(0.98, 0.44, 0.40, 1)
		elif previewing:
			col = Color(0.45, 0.50, 0.48, 1)
		val_lbl.text = txt
		val_lbl.add_theme_color_override("font_color", col)
		box.add_child(val_lbl)
		cell.add_child(box)
		%StatsGrid.add_child(cell)


static var _spec_row_cache := {}


static func _spec_row_box(delta: float) -> StyleBoxFlat:
	var key := 1 if delta > 0.0 else (-1 if delta < 0.0 else 0)
	if not _spec_row_cache.has(key):
		var b := StyleBoxFlat.new()
		b.content_margin_left = 7.0
		b.content_margin_right = 7.0
		b.content_margin_top = 3.0
		b.content_margin_bottom = 3.0
		b.set_corner_radius_all(3)
		b.corner_detail = 1
		if key > 0:
			b.bg_color = Color(0.09, 0.25, 0.14, 0.94)
			b.border_width_left = 3
			b.border_color = Color(0.42, 0.92, 0.52, 1.0)
		elif key < 0:
			b.bg_color = Color(0.28, 0.09, 0.10, 0.94)
			b.border_width_left = 3
			b.border_color = Color(0.96, 0.40, 0.36, 1.0)
		else:
			b.bg_color = Color(0.05, 0.07, 0.06, 0.45)
		_spec_row_cache[key] = b
	return _spec_row_cache[key]


static func _compute_spec_values(eq: Dictionary, t_tree: RefCounted) -> Dictionary:
	var sim_armory := Armory.new()
	sim_armory.equipped = eq
	var b := BuildStats.new(t_tree, sim_armory)
	return {
		&"max_hp": float(BASE_HP + b.max_hp_bonus()),
		&"damage": b.damage_multiplier() * 100.0,
		&"reach": b.reach_bonus(),
		&"gas_max": b.gas_max_multiplier() * 100.0,
		&"gas_saving": (1.0 - b.gas_drain_multiplier()) * 100.0,
		&"blade_saving": (1.0 - b.blade_wear_multiplier()) * 100.0,
		&"energy": b.energy_multiplier() * 100.0,
		&"launch": b.launch_multiplier() * 100.0,
	}


static func _fmt_spec(v: float, kind: String) -> String:
	match kind:
		"hp": return "%d" % roundi(v)
		"mult_pct": return "%d%%" % roundi(v)
		"save_pct": return "%d%%" % roundi(v)
		"flat_px": return "+%s" % (str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v)
	return "%.1f" % v


static func _fmt_delta(v: float, kind: String) -> String:
	match kind:
		"hp": return "%d" % roundi(v)
		"mult_pct", "save_pct": return "%d%%" % roundi(v)
		"flat_px": return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
	return "%.1f" % v


static func _spec_color(v: float, kind: String) -> Color:
	var boosted := false
	match kind:
		"hp": boosted = v > BASE_HP + 0.01
		"mult_pct": boosted = v > 100.5
		"save_pct", "flat_px": boosted = v > 0.05
	return Color(0.92, 0.84, 0.58, 1) if boosted else Color(0.74, 0.78, 0.76, 1)


static func _short_stat(id: StringName, rarity: int) -> String:
	var d := Armory.describe(id, rarity)
	return d.replace("氣力累積 ", "氣力").replace("斬擊範圍 ", "範圍").replace("迴旋時間 ", "迴旋").replace("瓦斯消耗 ", "耗氣").replace("最大血量 ", "血量").replace("刀刃耗損 ", "磨損").replace("斬殺加速 ", "加速").replace("發射速度 ", "初速").replace("巨木借力 ", "借力").replace("瓦斯上限 ", "瓦斯")


func _equip() -> void:
	var item := Armory.parse(selected)
	if armory.equip(item.id, item.rarity):
		_commit()


func _merge() -> void:
	var item := Armory.parse(selected)
	if armory.merge(item.id, item.rarity):
		selected = Armory.key(item.id, item.rarity + 1)
		_commit()


func _unequip(slot: StringName) -> void:
	if armory.equipped.has(slot):
		armory.unequip(slot)
		_commit()


func _commit() -> void:
	armory.save()
	refresh()
	changed.emit()


## Survey Corps dark-steel rarity framing (cached per rarity/state; selected adds warm brass highlight).
static var _rarity_cache := {}
const RARITY_ACCENT := [
	Color(0.52, 0.58, 0.55, 1.0),
	Color(0.36, 0.64, 0.78, 1.0),
	Color(0.66, 0.44, 0.78, 1.0),
	Color(0.86, 0.72, 0.36, 1.0),
]


static func apply_rarity(button: Button, rarity: int, is_selected := false) -> void:
	var key := clampi(rarity, -1, RARITY_ACCENT.size() - 1)
	var cache_key := "%d:%d" % [key, 1 if is_selected else 0]
	if not _rarity_cache.has(cache_key):
		var accent: Color = Color(0.26, 0.31, 0.29, 0.9) if key < 0 else RARITY_ACCENT[key]
		var border_col: Color = Color(0.95, 0.84, 0.52, 1.0) if is_selected else accent
		var base_bg: Color = Color(0.06, 0.08, 0.07, 0.88) if key < 0 else Color(0.09, 0.11, 0.10, 0.95).lerp(accent, 0.14 if is_selected else 0.10)
		var styles := {}
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = base_bg.lightened(0.08) if state.begins_with("hover") else (base_bg.darkened(0.06) if state.ends_with("pressed") else base_bg)
			box.border_color = border_col.lightened(0.14) if state.begins_with("hover") else border_col
			box.set_border_width_all(2 if is_selected or key >= 0 else 1)
			box.border_width_top = 4 if key >= 0 else 2
			box.set_corner_radius_all(6)
			box.corner_detail = 1
			box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
			box.shadow_size = 4 if is_selected else 3
			box.shadow_offset = Vector2(0, 2)
			box.anti_aliasing = true
			styles[state] = box
		_rarity_cache[cache_key] = styles
	var cached: Dictionary = _rarity_cache[cache_key]
	for state: String in cached:
		button.add_theme_stylebox_override(state, cached[state])
	var bezel_col: Color = Color(0.32, 0.38, 0.35, 0.78) if key < 0 else (Color(0.96, 0.85, 0.52, 1.0) if is_selected else RARITY_ACCENT[key])
	BezelFrame.attach(button, bezel_col, is_selected, 9.0)
