extends RefCounted
## 兩套示範共用的動態偏好：動態語氣（活潑／沉穩）與減少動態（關／開）。
## 每個設定是一組分段按鈕（toggle＋ButtonGroup）：標籤在旁邊，選中的那段就是目前狀態。
static func connect_segments(playful: Button, refined: Button, reduce_off: Button, reduce_on: Button) -> void:
	playful.toggled.connect(func(on: bool): if on: UiAnim.profile = UiAnim.Profile.CASUAL)
	refined.toggled.connect(func(on: bool): if on: UiAnim.profile = UiAnim.Profile.PREMIUM)
	reduce_off.toggled.connect(func(on: bool): if on: UiAnim.motion_scale = 1.0)
	reduce_on.toggled.connect(func(on: bool): if on: UiAnim.motion_scale = 0.0)
	refresh(playful, refined, reduce_off, reduce_on)


## 依目前的設定標出選中那段（不觸發 toggled）。換示範場景後兩邊的狀態一致。
static func refresh(playful: Button, refined: Button, reduce_off: Button, reduce_on: Button) -> void:
	var casual := UiAnim.profile == UiAnim.Profile.CASUAL
	var reduced := UiAnim.motion_scale == 0.0
	playful.set_pressed_no_signal(casual)
	refined.set_pressed_no_signal(not casual)
	reduce_off.set_pressed_no_signal(not reduced)
	reduce_on.set_pressed_no_signal(reduced)
