extends Control

const OPEN := preload("res://assets/sfx/open.ogg")
const CLOSE := preload("res://assets/sfx/close.ogg")

@export var open_pitch := 0.9   ## in 音效較慢較沉
@export var close_pitch := 1.12 ## out 音效較快較短
@export var close_time := 0.12

var _count := 0


func _ready() -> void:
	%Plus.pressed.connect(func():
		_count += 1
		%Counter.text = str(_count))
	%MenuToggle.pressed.connect(_set_overlay.bind(%Overlay, true))
	%Back.pressed.connect(_set_overlay.bind(%Overlay, false))
	%Bag.pressed.connect(_set_overlay.bind(%BagOverlay, true))
	%Inventory.closed.connect(_set_overlay.bind(%BagOverlay, false))
	for ov: Control in [%Overlay, %BagOverlay]:
		ov.get_node("Dim").gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				_set_overlay(ov, false))
	var n := 0
	for i in 5:
		n += 1
		%Hand.add_card(str(n))
	%Draw.pressed.connect(func():
		n += 1
		%Hand.add_card(str(n)))


## 背景暗度由各 overlay 的 Dim 顏色 alpha 決定（在 scene 調，越重要越暗）。
func _set_overlay(ov: Control, open: bool) -> void:
	if ov.get_meta("open", false) == open:
		return
	ov.set_meta("open", open)
	var dim: Control = ov.get_node("Dim")
	var panel: Control = ov.get_node("Center").get_child(0)
	if ov.has_meta("tween"):
		(ov.get_meta("tween") as Tween).kill()
	# in 比 out 慢一點：開啟音高低、關閉音高高
	UiAnim.play_sfx(self, OPEN if open else CLOSE, open_pitch if open else close_pitch, 0.05)
	if open:  # 背景淡入；面板內容由 ContainerTween／AutoTween 依 visibility 自己播
		ov.mouse_filter = Control.MOUSE_FILTER_STOP
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.offset_transform_scale = Vector2.ONE
		panel.modulate.a = 1.0
		ov.visible = true
		var t := dim.create_tween()
		t.tween_property(dim, "modulate:a", 1.0, 0.12).from(0.0)
		ov.set_meta("tween", t)
		return
	# 關閉動畫期間不擋輸入：底下的遊戲照樣能點
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := ov.create_tween().set_parallel()
	UiAnim.disappear(t, panel, close_time)
	t.tween_property(dim, "modulate:a", 0.0, close_time)
	t.chain().tween_callback(ov.hide)
	ov.set_meta("tween", t)
