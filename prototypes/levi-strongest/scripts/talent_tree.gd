extends Control
## Talent tree screen: three branch columns of talent_node buttons, built from Talents.BRANCHES. Buying saves at once.
## Shown as the hub's 天賦 tab (scenes/hub.tscn), which hides its close and gear buttons.

signal closed
signal equipment_requested

const Talents = preload("res://scripts/talents.gd")
const NodeScene = preload("res://scenes/talent_node.tscn")

var talents: RefCounted
var _buttons := {}  # talent id -> talent_node


func _ready() -> void:
	%CloseButton.pressed.connect(_close)
	%GearButton.pressed.connect(equipment_requested.emit)
	%ResetButton.pressed.connect(func() -> void:
		talents.reset()
		talents.save()
		refresh())


func open(tree: RefCounted, header: String, close_text := "關閉") -> void:
	talents = tree
	%Header.text = header
	%CloseButton.text = close_text
	if _buttons.is_empty():
		_build()
	refresh()
	show()


func _build() -> void:
	for branch: Dictionary in Talents.BRANCHES:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		%Columns.add_child(column)
		var title := Label.new()
		title.text = branch.name
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
		column.add_child(title)
		for id: StringName in branch.nodes:
			var node := NodeScene.instantiate()
			column.add_child(node)
			node.picked.connect(_buy)
			_buttons[id] = node


func refresh() -> void:
	%Points.text = "天賦點 %d" % talents.points
	for id: StringName in _buttons:
		var def: Dictionary = Talents.DEFS[id]
		var need: StringName = talents.requirement(id)
		var locked: bool = need != &"" and not talents.has(need)
		_buttons[id].show_talent(id, def.name, def.desc, talents.rank(id), def.max, talents.can_buy(id), locked)


func _buy(id: StringName) -> void:
	if talents.buy(id):
		talents.save()
		refresh()


func _close() -> void:
	hide()
	closed.emit()
