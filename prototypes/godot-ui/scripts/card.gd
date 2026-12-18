class_name Card
extends Button
## hover／鍵盤焦點時抬起放大並蓋在鄰牌上面（疊牌時露出全文）。只動自己的 offset_transform，
## 扇形在 slot 上，兩者疊加。卡面三段（費用、名稱、效果）在 card.tscn，set_data 只填字。

var _tween: Tween
var _up := false
const HOVER := preload("res://assets/sfx/drop_003.ogg")
const UNHOVER := preload("res://assets/sfx/unhover.ogg")


func _ready() -> void:
	for s in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(_refresh_lift)


## d：{"cost": int, "name": String, "desc": String}。名稱與效果是 msgid，會跟著語系翻譯。
func set_data(d: Dictionary) -> void:
	%Cost.text = str(d.get("cost", 0))
	%Name.text = d.get("name", "")
	%Desc.text = d.get("desc", "")


func _refresh_lift() -> void:
	var up := is_hovered() or has_focus()
	if disabled or up == _up:
		return
	_up = up
	z_index = 1 if up else 0  # 減少動態時也要置頂，全文才讀得到
	if UiAnim.motion_scale <= 0.0:
		return
	UiAnim.enable(self)
	UiAnim.play_sfx(self, HOVER if up else UNHOVER)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset_transform_position:y", -28.0 if up else 0.0, 0.1)
	_tween.tween_property(self, "offset_transform_scale", Vector2.ONE * (1.12 if up else 1.0), 0.1)
