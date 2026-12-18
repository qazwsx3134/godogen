extends Node2D
## Interactive F6 showcase for all 18 Sword / Bow / Mage skill VFX.

const BUTTON_SCENE := preload("res://scenes/fantasy_button.tscn")
const VfxLib := preload("res://scripts/vfx/skill_vfx_library.gd")

@onready var _player_fx: Node2D = %SkillVfxPlayer
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _grid: GridContainer = %EffectGrid
@onready var _auto_btn: Button = %AutoToggle
@onready var _flip_btn: Button = %FlipDir
@onready var _origin_marker: Marker2D = %CastOrigin

var _index := 0
var _dir := 1.0
var _auto := true
var _timer := 0.35


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1440, 810)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_player_fx.default_ground_y = 440.0
	for i in VfxLib.CATALOG.size():
		var item: Dictionary = VfxLib.CATALOG[i]
		var btn: Button = BUTTON_SCENE.instantiate()
		btn.custom_minimum_size = Vector2(215, 42)
		btn.text = "%d. [%s] %s" % [i + 1, item.role, item.name]
		btn.pressed.connect(_select_and_fire.bind(i))
		_grid.add_child(btn)
	_auto_btn.toggled.connect(func(on: bool):
		_auto = on
		_auto_btn.text = "自動輪播：開" if on else "自動輪播：關")
	_flip_btn.pressed.connect(func():
		_dir = -_dir
		_flip_btn.text = "面向：右" if _dir > 0.0 else "面向：左"
		_fire_current())
	_fire_current()


func _process(delta: float) -> void:
	if not _auto:
		return
	_timer -= delta
	if _timer <= 0.0:
		_index = (_index + 1) % VfxLib.CATALOG.size()
		_fire_current()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			_fire_current()
		KEY_RIGHT, KEY_D:
			_select_and_fire((_index + 1) % VfxLib.CATALOG.size())
		KEY_LEFT, KEY_A:
			_select_and_fire(posmod(_index - 1, VfxLib.CATALOG.size()))


func _select_and_fire(i: int) -> void:
	_index = i
	_fire_current()


func _fire_current() -> void:
	_timer = 1.15
	var item: Dictionary = VfxLib.CATALOG[_index]
	_title.text = "%02d / %02d  [%s] %s" % [_index + 1, VfxLib.CATALOG.size(), item.role, item.name]
	_subtitle.text = "ID: %s   (Space 重播 / A・D 切換)" % item.id
	_player_fx.play_effect(item.id, _origin_marker.global_position, _dir, 1.35)
