class_name Modal
extends Control
## 彈窗：全螢幕根 node，直接子 node「Dim」（ColorRect，顏色 alpha＝背景調暗程度，依重要程度分級），
## 與 panel（實際面板，通常放在子 node「Center」這個 CenterContainer 裡；留空就取 Center 的第一個子 node）。
## 版面全在 scene，這支腳本只管開關。同一個 scene 可以放好幾個彈窗：
##
##   %Options.pressed.connect(%SettingsModal.open)
##   %SettingsModal.closed.connect(_on_settings_closed)
##
## - 開著的彈窗疊成堆疊；ui_cancel（Esc／手把 B）、點遮罩都只關最上面那個。
## - 開啟時同一個父 node 底下的其他兄弟 node 暫停焦點（focus_behavior_recursive），
##   鍵盤／手把的焦點不會跑到背後的畫面；關閉後還原，焦點回到開啟前的按鈕。
## - 鍵盤／手把操作時焦點框直接落在第一個可按的元件（或 default_focus）；滑鼠操作時焦點隱藏，
##   等玩家按方向鍵才出現。
## - 關閉動畫期間不擋點擊，底下的遊戲照樣能點。

signal opened
signal closed

@export var panel: Control               ## 開關時縮放的面板；留空＝Center 的第一個子 node
@export var default_focus: Control       ## 開啟時的焦點；留空＝面板裡第一個可按的元件
@export var close_on_dim := true
@export var close_on_cancel := true
@export var animate_panel := true          ## 面板本身縮放淡入；內容另有 ContainerTween 時可關掉
@export var open_sound: AudioStream
@export var close_sound: AudioStream
@export var open_pitch := 0.9   ## 開啟較慢較沉
@export var close_pitch := 1.12 ## 關閉較快較短

static var _stack: Array[Modal] = []

var _tween: Tween
var _return_focus: Control
var _paused_focus: Dictionary = {}  ## {兄弟 node: 原本的 focus_behavior_recursive}

@onready var dim: Control = $Dim


## 最上層的彈窗；沒有開著的彈窗時是 null。
static func top() -> Modal:
	return _stack.back() if not _stack.is_empty() else null


func _ready() -> void:
	if panel == null:
		panel = get_node("Center").get_child(0)
	dim.gui_input.connect(_on_dim_input)
	if visible:  # 在 scene 裡就開著：當成已開啟，但不播動畫
		_stack.append(self)


func _exit_tree() -> void:
	_stack.erase(self)


func is_open() -> bool:
	return _stack.has(self)


func open() -> void:
	if is_open():
		return
	_stack.append(self)
	var owner_focus := get_viewport().gui_get_focus_owner()
	_return_focus = owner_focus if owner_focus and not is_ancestor_of(owner_focus) else null
	_pause_siblings()
	move_to_front()
	mouse_filter = Control.MOUSE_FILTER_STOP
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	show()
	UiAnim.play_sfx(self, open_sound, open_pitch, 0.05)
	if _tween:
		_tween.kill()
	panel.modulate.a = 1.0
	panel.offset_transform_scale = Vector2.ONE
	_tween = create_tween().set_parallel()
	_tween.tween_property(dim, "modulate:a", 1.0, UiAnim.dur(UiAnim.FAST)).from(0.0)
	if animate_panel:
		UiAnim.hide_for_anim(panel)
		UiAnim.appear(_tween, panel, UiAnim.Type.SCALE, UiAnim.NORMAL, 0.0)
	_focus_inside.call_deferred()
	opened.emit()


func close() -> void:
	if not is_open():
		return
	_stack.erase(self)
	_restore_siblings()
	# 關閉動畫期間不擋輸入
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inside := get_viewport().gui_get_focus_owner()
	if inside and is_ancestor_of(inside):
		inside.release_focus()
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus(not InputHint.uses_focus())
	UiAnim.play_sfx(self, close_sound, close_pitch, 0.05)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	UiAnim.disappear(_tween, panel, UiAnim.FAST)
	_tween.tween_property(dim, "modulate:a", 0.0, UiAnim.dur(UiAnim.FAST))
	_tween.chain().tween_callback(hide)
	closed.emit()


func _input(event: InputEvent) -> void:
	InputHint.note(event)


func _unhandled_input(event: InputEvent) -> void:
	if top() != self:
		return
	if close_on_cancel and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	# 滑鼠開的彈窗沒有焦點：第一次按方向鍵時把焦點放進來
	if _is_nav(event) and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()
		_focus_inside()


func _on_dim_input(event: InputEvent) -> void:
	if close_on_dim and top() == self and event is InputEventMouseButton and event.pressed:
		close()


func _focus_inside() -> void:
	if not is_open():
		return
	var target := default_focus if default_focus and default_focus.is_visible_in_tree() else _first_focusable(panel)
	if target:
		target.grab_focus(not InputHint.uses_focus())


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree():
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and c.disabled):
				return c
			var inner := _first_focusable(c)
			if inner:
				return inner
	return null


func _pause_siblings() -> void:
	_paused_focus.clear()
	for c in get_parent().get_children():
		if c != self and c is Control:
			_paused_focus[c] = c.focus_behavior_recursive
			c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED


func _restore_siblings() -> void:
	for c: Control in _paused_focus:
		if is_instance_valid(c):
			c.focus_behavior_recursive = _paused_focus[c]
	_paused_focus.clear()


static func _is_nav(event: InputEvent) -> bool:
	for action in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if event.is_action_pressed(action):
			return true
	return false
