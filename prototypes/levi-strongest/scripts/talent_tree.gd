extends Control
## Levi Strongest talent tree: delegates radial star-tree layout, free 2D panning, and conduit rendering
## to the shared RadialTreeView module (addons/proto_kit/ui_anim/radial_tree_view.gd).

signal closed
signal equipment_requested

const Talents = preload("res://scripts/talents.gd")
const NodeScene = preload("res://scenes/talent_node.tscn")

const BRANCH_META := [
	{"sub": "BLADE", "angle": -148.0, "plaque": Vector2(-104.0, 24.0)},
	{"sub": "GAS", "angle": -32.0, "plaque": Vector2(104.0, 24.0)},
	{"sub": "SPIN", "angle": 90.0, "plaque": Vector2(-62.0, 96.0)},
]

var talents: RefCounted
var _buttons := {}  # talent id -> talent_node

@onready var tree_view: RadialTreeView = %TreeScroll


func _ready() -> void:
	%CloseButton.pressed.connect(_close)
	%GearButton.pressed.connect(equipment_requested.emit)
	%CenterButton.pressed.connect(func() -> void: tree_view.center_view())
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
	tree_view.center_view.call_deferred()


func _build() -> void:
	var branches: Array = []
	for i: int in Talents.BRANCHES.size():
		var b: Dictionary = Talents.BRANCHES[i]
		var meta: Dictionary = BRANCH_META[i % BRANCH_META.size()]
		branches.append({
			"label": "%s // %s" % [b.name, meta.sub],
			"angle_deg": meta.angle,
			"plaque_offset": meta.plaque,
			"nodes": b.nodes,
		})
	_buttons = tree_view.build_radial(branches, func(_id: Variant) -> Control:
		var node := NodeScene.instantiate()
		node.picked.connect(_buy)
		return node)


func refresh() -> void:
	%Points.text = "天賦點 %d" % talents.points
	var owned := {}
	var unlocked := {}
	for id: StringName in _buttons:
		var def: Dictionary = Talents.DEFS[id]
		var need: StringName = talents.requirement(id)
		var locked: bool = need != &"" and not talents.has(need)
		var rk: int = talents.rank(id)
		if rk > 0:
			owned[id] = true
		if not locked:
			unlocked[id] = true
		_buttons[id].show_talent(id, def.name, def.desc, rk, def.max, talents.can_buy(id), locked)
	tree_view.set_node_states(owned, unlocked)


func _buy(id: StringName) -> void:
	if tree_view.was_dragged():
		tree_view.clear_drag_flag()
		return
	if talents.buy(id):
		talents.save()
		refresh()


func _close() -> void:
	hide()
	closed.emit()
