class_name SafeArea
extends MarginContainer
## 四角元素（按鍵提示、角落按鈕）的外層：scene 裡設的邊距是基本值，這裡再加上手機瀏海／手勢列的內縮。
## 內縮的換算在 ScreenFit；桌機是 0，所以編輯器裡看到的就是基本邊距。

var _base := Vector4.ZERO


func _ready() -> void:
	_base = Vector4(get_theme_constant("margin_left"), get_theme_constant("margin_top"),
		get_theme_constant("margin_right"), get_theme_constant("margin_bottom"))
	get_window().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var inset := ScreenFit.safe_insets(get_window())
	add_theme_constant_override("margin_left", roundi(_base.x + inset.x))
	add_theme_constant_override("margin_top", roundi(_base.y + inset.y))
	add_theme_constant_override("margin_right", roundi(_base.z + inset.z))
	add_theme_constant_override("margin_bottom", roundi(_base.w + inset.w))
