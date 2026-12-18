class_name Inventory
extends PanelContainer
## 背包：GridContainer 裡預先放好的 ItemSlot（可在編輯器調欄數、格數）。
## 點一格選起、再點另一格放下：空格→移動，同物品→疊加，不同→交換；點同一格取消。

signal closed

const PICK := preload("res://assets/sfx/press.ogg")
const DROP := preload("res://assets/sfx/appear.ogg")
const DENY := preload("res://assets/sfx/bong_001.ogg")  ## 降調當「不行」的聲音
## 提示列：兩段式操作要說出來，滿包與空格不能靜默。字串是 msgid，zh_TW 在 assets/zh_TW.po。
const HINT_IDLE := "Pick an item, then pick a slot to move it."
const HINT_PICKED := "Pick a slot to place it. Pick it again to cancel."
const HINT_FULL := "Backpack is full."
const HINT_EMPTY := "Nothing here. Pick an item first."

@export var start_items: Array[Texture2D] = []
@export var start_counts: Array[int] = []
@export var loot_pool: Array[Texture2D] = []

var _selected: ItemSlot


func _ready() -> void:
	var s := slots()
	for i in s.size():
		s[i].pressed.connect(_on_slot.bind(s[i]))
		if i < start_items.size():
			s[i].set_item(start_items[i], start_counts[i] if i < start_counts.size() else 1)
	%Loot.pressed.connect(func():
		var s2 := add_item(loot_pool.pick_random())
		if s2 == null:
			_deny(HINT_FULL)
			return
		_refresh_hint()
		if UiAnim.motion_scale > 0.0:  # 獎勵：放射爆開
			UiAnim.burst(s2))
	%Close.pressed.connect(func(): closed.emit())
	get_viewport().size_changed.connect(_fit)
	_fit()
	_refresh_hint()


## 窄螢幕（直式手機）4 欄、矮螢幕（橫式手機）8 欄，其餘 6 欄；全部放得進畫面不用捲動。
func _fit() -> void:
	var view := get_viewport_rect().size
	%Grid.columns = 4 if view.x < 520.0 else (8 if view.y < 520.0 else 6)


func slots() -> Array[ItemSlot]:
	var out: Array[ItemSlot] = []
	out.assign(%Grid.get_children())
	return out


## 疊到同物品，否則放第一個空格；滿了回傳 null。
func add_item(tex: Texture2D, n := 1) -> ItemSlot:
	var target: ItemSlot = null
	for s in slots():
		if s.item == tex:
			target = s
			break
		if target == null and s.is_empty():
			target = s
	if target:
		target.set_item(tex, target.count + n)
		UiAnim.play_sfx(self, DROP)
	return target


func _refresh_hint() -> void:
	%Hint.text = HINT_PICKED if _selected else HINT_IDLE


## 做不到：低音＋提示文字＋Loot 鈕左右抖一下（減少動態時只剩聲音與文字）。
func _deny(text: String) -> void:
	%Hint.text = text
	UiAnim.play_sfx(self, DENY, 0.6)
	if UiAnim.motion_scale <= 0.0:
		return
	var b := %Loot as Control
	UiAnim.enable(b)
	var t := b.create_tween()
	for x in [-8.0, 8.0, -5.0, 5.0, 0.0]:
		t.tween_property(b, "offset_transform_position:x", x, UiAnim.dur(0.04))


func _on_slot(s: ItemSlot) -> void:
	if _selected == null:
		if s.is_empty():
			s.nudge()
			%Hint.text = HINT_EMPTY
		else:
			_selected = s
			s.set_selected(true)
			UiAnim.play_sfx(self, PICK)
			_refresh_hint()
		return
	var from := _selected
	_selected = null
	from.set_selected(false)
	_refresh_hint()
	if s == from:
		return
	if s.item == from.item:
		s.set_item(s.item, s.count + from.count)
		from.set_item(null, 0)
	else:
		var t := s.item
		var c := s.count
		s.set_item(from.item, from.count)
		from.set_item(t, c)
	UiAnim.play_sfx(self, DROP)
