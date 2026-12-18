class_name InputHint
extends TextureRect
## 按鍵提示圖示：依玩家最後用的裝置換圖（鍵鼠／手把／觸控）。圖在 Inspector 指定，
## 素材可用 godot-assets 的 Kenney Input Prompts。觸控圖留空時，觸控模式下整個提示隱藏
## （連同 hide_with 指定的說明文字）。
##
## InputHint.device 也給其他 UI 判斷：例如彈窗只在鍵盤／手把操作時顯示焦點框。
## 任何節點都可以在 _input 呼叫 InputHint.note(event) 幫忙追蹤；Modal 已經這樣做。

enum Device { MOUSE, KEYBOARD, GAMEPAD, TOUCH }

const STICK_THRESHOLD := 0.5  ## 搖桿推超過這個值才算換成手把，避免飄移誤判

static var device: Device = Device.MOUSE

@export var keyboard_icon: Texture2D  ## 鍵盤與滑鼠共用
@export var gamepad_icon: Texture2D
@export var touch_icon: Texture2D
@export var hide_with: Array[CanvasItem] = []  ## 觸控模式沒有圖時一起隱藏的節點（例如旁邊的說明文字）

var _shown := -1


## 依事件更新 device；換了裝置回傳 true。
static func note(event: InputEvent) -> bool:
	var next := device
	if event is InputEventKey:
		next = Device.KEYBOARD
	elif event is InputEventJoypadButton:
		next = Device.GAMEPAD
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= STICK_THRESHOLD:
			next = Device.GAMEPAD
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		next = Device.TOUCH
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		next = Device.MOUSE
	if next == device:
		return false
	device = next
	return true


## 鍵盤或手把操作中：該顯示焦點框。
static func uses_focus() -> bool:
	return device == Device.KEYBOARD or device == Device.GAMEPAD


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	refresh()


func _input(event: InputEvent) -> void:
	note(event)
	if _shown != device:
		refresh()


func refresh() -> void:
	_shown = device
	var tex: Texture2D = keyboard_icon
	match device:
		Device.GAMEPAD:
			tex = gamepad_icon
		Device.TOUCH:
			tex = touch_icon
	texture = tex
	var show_hint := tex != null
	visible = show_hint  # 隱藏的節點仍收得到 _input，換回鍵鼠時會再出現
	for c in hide_with:
		if is_instance_valid(c):
			c.visible = show_hint
