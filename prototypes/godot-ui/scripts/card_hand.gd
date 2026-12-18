class_name CardHand
extends HBoxContainer
## Slay the Spire 式手牌。每張卡放在一個 dummy slot（純 Control）裡：
## Container 只排 slot，slot 的 custom_minimum_size.x 用 tween 展開／收起，
## 扇形旋轉與弧度用 slot 的 visual-only offset_transform，不影響排版也不縮小點擊範圍。

signal card_played(card: Button)

@export var card_scene: PackedScene
@export var slot_width := 84.0   ## 小於卡寬即重疊；牌多到放不下時自動縮窄
@export var fan_deg := 5.0       ## 每張相對中心的旋轉
@export var arc := 6.0           ## 離中心越遠越往下
@export var duration := 0.15
@export var edge_margin := 24.0  ## 手牌兩側離畫面邊緣至少留這麼多
@export var draw_sound: AudioStream = preload("res://assets/sfx/card_draw.ogg")
@export var play_sound: AudioStream = preload("res://assets/sfx/card_play.ogg")


func _ready() -> void:
	get_viewport().size_changed.connect(_fan)  # 手機轉向、視窗縮放後重新排進畫面


## data：{"cost", "name", "desc"}，見 Card.set_data。
func add_card(data: Dictionary) -> Button:
	var card: Card = card_scene.instantiate()
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size.y = card.size.y
	UiAnim.enable(slot)
	slot.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	slot.add_child(card)
	add_child(slot)
	card.position.x = (_slot_width_for(live_slots().size()) - card.size.x) / 2.0  # 從第一幀就置中在最終的 slot 上
	card.set_data(data)
	card.pressed.connect(remove_card.bind(card))
	UiAnim.play_sfx(self, draw_sound)
	card.modulate.a = 0.0
	UiAnim.enable(card)
	var t := card.create_tween().set_parallel()
	t.tween_property(card, "offset_transform_position", Vector2.ZERO, UiAnim.dur(duration)).from(Vector2(0, 120)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(card, "modulate:a", 1.0, 0.01)
	_fan()
	return card


func remove_card(card: Button) -> void:
	var slot := card.get_parent() as Control
	if slot.has_meta(&"removing"):
		return
	slot.set_meta(&"removing", true)
	if card.has_focus():
		var slots := live_slots()
		if slots.size() > 0:
			slots[0].get_child(0).grab_focus()
		else:
			%Draw.grab_focus()
	card.disabled = true
	card_played.emit(card)
	UiAnim.play_sfx(self, play_sound)
	var t := create_tween().set_parallel()
	t.tween_property(slot, "custom_minimum_size:x", 0.0, UiAnim.dur(duration))
	t.tween_property(card, "offset_transform_position:y", -90.0, UiAnim.dur(duration))
	t.tween_property(card, "modulate:a", 0.0, UiAnim.dur(duration))
	t.chain().tween_callback(slot.queue_free)
	_fan()


func live_slots() -> Array[Control]:
	var out: Array[Control] = []
	for s in get_children():
		if not s.has_meta(&"removing"):
			out.append(s)
	return out


## 牌多到放不下時縮窄 slot（牌疊得更密），整手牌（含最後一張的卡寬）留在畫面內。
func _slot_width_for(count: int) -> float:
	if count <= 1:
		return slot_width
	var card_w := (live_slots()[0].get_child(0) as Control).size.x
	var fit := (get_parent_area_size().x - 2.0 * edge_margin - card_w) / (count - 1)
	return clampf(fit, 24.0, slot_width)


func _fan() -> void:
	var slots := live_slots()
	if slots.is_empty():
		return  # 空手牌：沒有 tweener 的 Tween 會報錯
	var mid := (slots.size() - 1) / 2.0
	var w := _slot_width_for(slots.size())
	var spread := create_tween().set_parallel()  # 新 slot 從 0 展開；其餘隨牌數改變寬度
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in slots.size():
		var d := i - mid
		var card := slots[i].get_child(0) as Control
		spread.tween_property(slots[i], "custom_minimum_size:x", w, UiAnim.dur(duration))
		spread.tween_property(card, "position:x", (w - card.size.x) / 2.0, UiAnim.dur(duration))
		t.tween_property(slots[i], "offset_transform_rotation", deg_to_rad(d * fan_deg), UiAnim.dur(duration))
		t.tween_property(slots[i], "offset_transform_position", Vector2(0, d * d * arc), UiAnim.dur(duration))
