extends Node2D
## One field monster. The field owns the rules; this node only shows wandering, hits and death.

signal died(mob: Node2D)

const ART_DIR := "res://art/placeholder_har/"
# Die strips from the HAR mob-reaction manifest: frame width and per-frame seconds.
const DIE_STRIPS := {100100: [53, 0.12], 100101: [67, 0.18]}

@export var wander_range := 26.0
@export var wander_speed := 14.0
@export var hurt_offset := Vector2(0, -12)
@export_range(1.0, 60.0) var hurt_radius := 12.0

@onready var _art: Sprite2D = %Art
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _shadow: Polygon2D = %Shadow

var mob_id := ""
var is_boss := false
var boss_name := ""
var hp := 0
var max_hp := 1
var alive := false
var home_x := 0.0
var _stand: Texture2D
var _hit: Texture2D
var _die: Texture2D
var _die_strip := []
var _heading := 1.0
var _hit_until := 0.0
var _freeze := 0.0
var _knock_vx := 0.0
var _knock_vy := 0.0
var _air_y := 0.0
var _bound_min_x := 24.0
var _bound_max_x := 1576.0
var _tween: Tween


func hurt_center() -> Vector2:
	return to_global(hurt_offset + Vector2(0.0, _air_y))


func world_hurt_radius() -> float:
	return hurt_radius * absf(global_scale.x)


func setup(id: String, data: Dictionary, at: Vector2, boss := false, title := "", min_x := 24.0, max_x := 1576.0) -> void:
	mob_id = id
	is_boss = boss
	boss_name = title
	# Bosses stay on the field long enough for their telegraphed pattern pair to
	# be read even when the player keeps an ordinary auto attack running.
	max_hp = int(data.hp) * (8 if boss else 1)
	home_x = at.x
	_bound_min_x = min_x
	_bound_max_x = max_x
	position = at
	scale = Vector2(1.4, 1.4) if boss else Vector2.ONE
	var art: int = data.art
	_stand = _texture("mob_%d.png" % art)
	_hit = _texture("%d-hit.png" % art, false)
	_die = _texture("%d-die.png" % art, false)
	_die_strip = DIE_STRIPS.get(art, [])
	_heading = 1.0 if randf() < 0.5 else -1.0
	respawn()


func respawn() -> void:
	hp = max_hp
	alive = true
	visible = true
	_knock_vx = 0.0
	_knock_vy = 0.0
	_air_y = 0.0
	_art.position = Vector2.ZERO
	position.x = clampf(home_x, _bound_min_x, _bound_max_x)
	var tint := Color(1.15, 1.0, 0.72, 0.0) if is_boss else Color(1, 1, 1, 0)
	modulate = tint
	_show(_stand)
	_hp_bar.visible = is_boss
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.35)


## A hit lands: flash, squash-stretch, recoil tilt, hitstop buzz, and physical knockback.
func take_hit(damage: int, from_x: float, hitstop := 0.0, knock := 10.0, heavy := false) -> void:
	if not alive:
		return
	hp = maxi(0, hp - damage)
	_hp_bar.visible = true
	_hp_bar.value = hp
	var dir := signf(position.x - from_x)
	if is_zero_approx(dir):
		dir = 1.0
	_art.flip_h = from_x > position.x
	_hit_until = 0.42 + hitstop
	_freeze = maxf(_freeze, hitstop)
	if _hit:
		_show(_hit)
	_kill_tween()
	_art.modulate = Color(3.8, 2.5, 1.5) if heavy else Color(3.2, 3.0, 2.8)
	_art.scale = Vector2(0.66, 1.38) if heavy else Vector2(0.74, 1.28)
	_art.rotation = dir * (0.28 if heavy else 0.18)
	if not is_boss:
		_knock_vx = dir * knock * 15.5
		if knock >= 14.0:
			_knock_vy = -64.0
	else:
		_art.position.x = dir * (4.5 if heavy else 3.0)
	_tween = create_tween()
	_tween.tween_interval(hitstop)
	_tween.tween_property(_art, "modulate", Color.WHITE, 0.14)
	_tween.parallel().tween_property(_art, "position:x", 0.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_art, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_art, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if hp == 0:
		_die_now(hitstop)


## Short lunge toward the player when this monster attacks.
func lunge(toward_x: float) -> void:
	if not alive:
		return
	var dir := signf(toward_x - position.x)
	_art.flip_h = dir > 0.0
	var t := create_tween()
	t.tween_property(_art, "position:x", dir * 6.0, 0.08).set_ease(Tween.EASE_OUT)
	t.tween_property(_art, "position:x", 0.0, 0.14).set_trans(Tween.TRANS_BACK)


## Heavy attack tell (spec §4.4): swells and glows red for `seconds`, then snaps back as the blow lands.
func windup(seconds: float) -> void:
	if not alive:
		return
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.18, 1.18), seconds).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "modulate", Color(1.6, 0.55, 0.5), seconds)
	t.tween_property(self, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(self, "modulate", Color.WHITE, 0.15)


func _die_now(hitstop := 0.0) -> void:
	alive = false
	_hp_bar.visible = false
	_tween.kill()
	_tween = create_tween()
	_art.modulate = Color(3.6, 3.2, 2.4)
	_art.scale = Vector2(1.32, 0.72)
	_tween.tween_interval(hitstop)  # hold the bright pop through the kill hitstop
	_tween.tween_property(_art, "modulate", Color.WHITE, 0.07)
	_tween.parallel().tween_property(_art, "position:x", 0.0, 0.06)
	_tween.parallel().tween_property(_art, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_art, "rotation", 0.0, 0.07)
	if _die and _die_strip:
		var frames := roundi(_die.get_width() / float(_die_strip[0]))
		_tween.tween_callback(_show.bind(_die, frames))
		for f in frames:
			_tween.tween_callback(_art.set.bind("frame", f))
			_tween.tween_interval(_die_strip[1])
	else:
		var side := -1.0 if _art.flip_h else 1.0
		_tween.tween_property(_art, "position", Vector2(side * 8, -12), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_art, "rotation", side * 0.42, 0.16)
		_tween.tween_property(_art, "position", Vector2(side * 14, -3), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(_on_faded)


func _on_faded() -> void:
	visible = false
	_art.scale = Vector2.ONE
	_art.position = Vector2.ZERO
	_art.rotation = 0.0
	died.emit(self)


func _process(delta: float) -> void:
	if not alive:
		return
	if _freeze > 0.0:
		_freeze = maxf(0.0, _freeze - delta)
		_art.position.x = sin(_freeze * 130.0) * 2.4 if _freeze > 0.0 else 0.0
		return
	if absf(_knock_vx) > 1.0 or _air_y < 0.0 or _knock_vy < 0.0:
		position.x = clampf(position.x + _knock_vx * delta, _bound_min_x, _bound_max_x)
		_knock_vx = move_toward(_knock_vx, 0.0, 760.0 * delta)
		_knock_vy += 420.0 * delta
		_air_y = minf(0.0, _air_y + _knock_vy * delta)
		if _air_y >= 0.0:
			_air_y = 0.0
			_knock_vy = 0.0
		_art.position.y = _air_y
	if _hit_until > 0.0:
		_hit_until -= delta
		if _hit_until <= 0.0:
			_show(_stand)
		return
	position.x += _heading * wander_speed * delta
	if absf(position.x - home_x) > wander_range:
		position.x = home_x + signf(position.x - home_x) * wander_range
		_heading = -_heading
	_art.flip_h = _heading > 0.0


func _show(tex: Texture2D, frames := 1) -> void:
	_art.texture = tex
	_art.hframes = frames
	_art.frame = 0
	# Feet on the origin: sprites are bottom-aligned.
	var h := tex.get_height()
	_art.offset = Vector2(0, -h / 2.0)
	_hp_bar.position.y = -h - 7
	_shadow.scale.x = clampf(tex.get_width() / float(frames) / 36.0, 0.6, 2.0)


func _texture(file: String, required := true) -> Texture2D:
	var path := ART_DIR + file
	if ResourceLoader.exists(path):
		return load(path)
	if not required:
		return null
	# HAR placeholders are local only (gitignored). A clean checkout gets a plain blob.
	var img := Image.create(28, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.75, 0.4))
	return ImageTexture.create_from_image(img)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
