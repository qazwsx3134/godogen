extends Control
## Equipment screen (Archero layout): hero art in the middle, four slots on the sides (press to unequip), and the
## backpack as square tiles. Pick an item to see its stat, then equip it or merge three copies into the next rarity.
## Every change saves at once. Slots and tiles take their rarity colour from rarity_style().

signal closed
signal changed

const Armory = preload("res://scripts/armory.gd")
const CardScene = preload("res://scenes/item_card.tscn")

var armory: RefCounted
var selected := ""


func _ready() -> void:
	%CloseButton.pressed.connect(func() -> void:
		hide()
		closed.emit())
	%EquipButton.pressed.connect(_equip)
	%MergeButton.pressed.connect(_merge)
	for slot: StringName in Armory.SLOTS:
		get_node("%" + _slot_node(slot)).pressed.connect(_unequip.bind(slot))


func open(gear: RefCounted) -> void:
	armory = gear
	selected = ""
	refresh()
	show()


static func _slot_node(slot: StringName) -> String:
	return "Slot" + String(slot).capitalize()


func refresh() -> void:
	for slot: StringName in Armory.SLOTS:
		var button: Button = get_node("%" + _slot_node(slot))
		if armory.equipped.has(slot):
			var item: Dictionary = armory.equipped[slot]
			button.icon = preload("res://scripts/icons.gd").get_icon(item.id)
			button.text = Armory.label(item.id, item.rarity)
			apply_rarity(button, item.rarity)
		else:
			button.icon = null
			button.text = "%s\n（空）" % Armory.SLOT_NAMES[slot]
			apply_rarity(button, -1)
	for card in %Bag.get_children():
		card.queue_free()
	for k: String in armory.sorted_keys():
		var item := Armory.parse(k)
		var card := CardScene.instantiate()
		%Bag.add_child(card)
		card.setup(k, Armory.RARITIES[item.rarity], armory.backpack[k], Armory.RARITY_COLORS[item.rarity], k == selected)
		apply_rarity(card, item.rarity)
		card.picked.connect(_select)
	%Empty.visible = armory.backpack.is_empty()
	_show_selected()


func _select(item_key: String) -> void:
	selected = item_key
	refresh()


func _show_selected() -> void:
	if selected == "" or not armory.backpack.has(selected):
		selected = ""
		%Detail.text = "點背包裡的裝備查看"
		%EquipButton.disabled = true
		%MergeButton.disabled = true
		return
	var item := Armory.parse(selected)
	var slot: StringName = Armory.ITEMS[item.id].slot
	%Detail.text = "%s（%s）\n%s" % [Armory.label(item.id, item.rarity), Armory.SLOT_NAMES[slot], Armory.describe(item.id, item.rarity)]
	if item.rarity < Armory.RARITIES.size() - 1:
		%Detail.text += "\n三件合成 → %s：%s" % [Armory.RARITIES[item.rarity + 1], Armory.describe(item.id, item.rarity + 1)]
	%EquipButton.disabled = false
	%MergeButton.disabled = not armory.can_merge(item.id, item.rarity)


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


## Tile colour by rarity (N grey, R blue, SR purple, UR gold); -1 = empty slot (dark).
static func apply_rarity(button: Button, rarity: int) -> void:
	var face: Color = Color(0.2, 0.23, 0.35) if rarity < 0 else Armory.RARITY_COLORS[rarity].darkened(0.25)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = face.lightened(0.1) if state.begins_with("hover") else face
		box.border_color = face.darkened(0.5)
		box.set_border_width_all(3)
		box.border_width_bottom = 3 if state.ends_with("pressed") else 7
		box.set_corner_radius_all(14)
		box.anti_aliasing = true
		button.add_theme_stylebox_override(state, box)
