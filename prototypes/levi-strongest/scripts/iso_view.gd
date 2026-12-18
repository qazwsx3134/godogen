extends Node2D
## 2D battle view with Kenney Isometric Miniature art (CC0; assets/art/iso/, cut by art_src/export_iso.py). The art is
## rendered from the front at an angle, so the 2D world is drawn as is (screen = world) and depth comes from y-sorting:
## - %Floor: TileMapLayer of floor tiles, under everything; the walls and props in %Sprites are placed in this scene;
## - setup() adds a stone column on every bumper and a "Male" sprite (8 directions x Idle / Run / Pickup) for Levi,
##   each titan and the boss into %Sprites, and syncs them from the simulation every frame;
## - %Overlay draws titan HP bars, the attack "!" and the boss weak points above the sprites.
## The simulation still draws its ground marks (telegraphs, aim arrow, gate, armour arc) under the sprites.

const Look = preload("res://scripts/look.gd")
const MALE = preload("res://assets/art/iso/male.png")
const COLUMN = preload("res://assets/art/iso/stoneColumn_S.png")
const SPRITE_SHADER = preload("res://shaders/iso_sprite.gdshader")
const COLS := 21  ## per direction row: Idle0, Run0-9, Pickup0-9 (art_src/export_iso.py)
const FEET := Vector2(62, 152)  ## feet in a 124x159 frame (assets/art/iso/male.json)
const FRAME_H := 159.0
const ART_SCALE := 0.5  ## every Isometric Miniature sprite is drawn at this scale
const RUN_FPS := 14.0
## kind -> [size (x ART_SCALE), recolour, recolour amount]: one model plays every body, told apart by size and colour.
const BODIES := {
	&"levi": [1.15, Color(0.6, 0.85, 1.0), 0.3],  # a cool blue cast keeps him apart from the titans
	&"normal": [1.8, Color(1.2, 0.78, 0.64), 0.9],  # bare flesh
	&"abnormal": [2.0, Color(0.72, 1.0, 0.55), 0.8],  # sickly green
	&"armored": [1.9, Color(0.82, 0.92, 1.1), 0.85],  # pale crystal plates
	&"boss": [3.4, Color(1.0, 0.42, 0.32), 0.8],
}

@export var column_scale := 0.6  ## stone column (bumper) size

var main: Node2D
var _levi: Sprite2D
var _titans := {}  # titan instance id -> sprite
var _boss: Sprite2D
var _boss_ref: Node2D
var _columns: Array = []
var _t := 0.0

@onready var sprites: Node2D = %Sprites
@onready var overlay: Node2D = %Overlay


func setup(run: Node2D) -> void:
	main = run
	Look.bodies_2d = false
	for b: Node2D in main.bumpers.get_children():
		var c := Sprite2D.new()
		c.texture = COLUMN
		c.centered = false
		c.offset = Vector2(-COLUMN.get_width() / 2.0, -COLUMN.get_height())
		c.scale = Vector2.ONE * column_scale
		c.position = b.global_position + Vector2(0, b.radius() * 0.5)
		c.material = _flash_material()
		sprites.add_child(c)
		_columns.append(c)
	_levi = _body(&"levi")
	overlay.draw.connect(_draw_overlay)


## Pressing Levi: anywhere on the line from his feet to his chest on screen (the sprite stands up from his feet).
func press_hits(screen: Vector2, at: Vector2, radius_px: float) -> bool:
	var chest := at - Vector2(0, FRAME_H * ART_SCALE * BODIES[&"levi"][0] * 0.55)
	var t := clampf((screen - at).dot(chest - at) / (chest - at).length_squared(), 0.0, 1.0)
	return screen.distance_to(at.lerp(chest, t)) <= radius_px


func _flash_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SPRITE_SHADER
	return m


func _body(kind: StringName) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = MALE
	s.hframes = COLS
	s.vframes = 8
	s.centered = false
	s.offset = -FEET
	s.scale = Vector2.ONE * ART_SCALE * BODIES[kind][0]
	s.material = _flash_material()
	s.material.set_shader_parameter(&"tint", BODIES[kind][1])
	s.material.set_shader_parameter(&"tint_amount", BODIES[kind][2])
	s.set_meta(&"dir", 3)
	sprites.add_child(s)
	return s


## Frame row for a facing (0 = up-right, clockwise, so 1 = right, 3 = down). Keeps the last row until the facing is
## more than half a sector plus 6 degrees away from it, so a body facing a sector edge does not flicker.
static func _dir_for(s: Sprite2D, facing: Vector2) -> int:
	var cur: int = s.get_meta(&"dir", 3)
	if facing.length_squared() < 0.0001:
		return cur
	if absf(angle_difference((cur - 1) * PI / 4.0, facing.angle())) <= PI / 8.0 + deg_to_rad(6.0):
		return cur
	var d := posmod(roundi(facing.angle() / (PI / 4.0)) + 1, 8)
	s.set_meta(&"dir", d)
	return d


static func _pose(s: Sprite2D, dir: int, col: int, flash: float, squash := 0.0, alpha := 1.0) -> void:
	s.frame = dir * COLS + col
	(s.material as ShaderMaterial).set_shader_parameter(&"flash", clampf(flash, 0.0, 1.0))
	var size: float = s.get_meta(&"size", s.scale.y)
	s.set_meta(&"size", size)
	s.scale = Vector2(size * (1.0 + 0.3 * squash), size * (1.0 - 0.25 * squash))
	s.modulate.a = alpha


func _process(delta: float) -> void:
	if main == null:
		return
	_t += delta  # ponytail: wall-clock animation; hit stop freezes the simulation but not the run cycle
	for i: int in _columns.size():  # a bumped column flashes and squashes
		var b: Node2D = main.bumpers.get_child(i)
		(_columns[i].material as ShaderMaterial).set_shader_parameter(&"flash", b._flash * 0.6)
		_columns[i].scale = Vector2(1.0 + 0.15 * b._flash, 1.0 - 0.12 * b._flash) * column_scale
	_sync_levi()
	_sync_titans()
	_sync_boss()
	overlay.queue_redraw()


func _sync_levi() -> void:
	var p: CharacterBody2D = main.player
	var flying: bool = p.state == p.State.FLYING or p.state == p.State.REAIM
	var dir: int
	if p.spinning():  # the spin turns him through every direction
		dir = posmod(roundi(p._spin_angle / (PI / 4.0)), 8)
		_levi.set_meta(&"dir", dir)
	else:
		dir = _dir_for(_levi, p.velocity if flying else p.aim_vector())
	var col := 1 + int(_t * RUN_FPS * 1.4) % 10 if flying or p.spinning() else 0
	_levi.position = p.global_position
	_levi.visible = p.modulate.a >= 1.0 or Engine.get_frames_drawn() % 6 < 4  # blinks while invulnerable
	_pose(_levi, dir, col, 0.0)


func _sync_titans() -> void:
	var seen := {}
	for t: Variant in main.wave.titans:  # untyped: the list can hold freed titans until the wave prunes it
		if not is_instance_valid(t) or t.is_boss_part():
			continue
		var key: int = t.get_instance_id()
		seen[key] = true
		if not _titans.has(key):
			_titans[key] = _body(t.kind)
		var s: Sprite2D = _titans[key]
		s.position = t.global_position + t._knock * 0.5
		var col := 1 + int(_t * RUN_FPS * 0.6 + key % 10) % 10  # walking
		if t.dead:
			col = 0
		elif t.act == t.Act.WINDUP:  # the pick-up crouch reads as winding up
			col = 11 + clampi(int((1.0 - t.act_left / t.windup_time()) * 10.0), 0, 9)
		var alpha: float = t._death / t.DEATH_TIME if t.dead else 1.0 - t._spawn / t.SPAWN_TIME * 0.6
		_pose(s, _dir_for(s, t.facing), col, t._flash, t._punch, alpha)
	for key: int in _titans.keys():
		if not seen.has(key):
			_titans[key].queue_free()
			_titans.erase(key)


func _sync_boss() -> void:
	var boss: Node2D = main.boss
	if boss != _boss_ref:
		if _boss:
			_boss.queue_free()
			_boss = null
		_boss_ref = boss
		if boss:
			_boss = _body(&"boss")
	if _boss == null:
		return
	var flash := 0.0
	for part: Variant in boss.parts + ([boss.nape] if boss.nape else []):
		if is_instance_valid(part):
			flash = maxf(flash, part._flash)
	_boss.position = boss.global_position
	var col := 0
	if boss.telegraphing():
		col = 11 + clampi(int((1.0 - boss._windup_left / boss.cfg.boss_attack_windup) * 10.0), 0, 9)
	_pose(_boss, 3, col, flash * 0.6, flash * 0.3, 0.45 if boss.is_defeated else 1.0)


## Above the sprites: titan HP bars and "!", boss weak points.
func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	for t: Variant in main.wave.titans:
		if not is_instance_valid(t) or t.dead:
			continue
		if t.is_boss_part():
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			var col := Color(1.0, 0.55, 0.2) if t.kind == &"weak" else Color(1.0, 0.2, 0.25)
			col = col.lerp(Color.WHITE, t._flash)
			var c: Vector2 = t.global_position
			overlay.draw_circle(c, t.radius + 4.0 + 3.0 * pulse, Color(col, 0.3))
			overlay.draw_circle(c, t.radius * (1.0 + 0.2 * t._punch), col)
			overlay.draw_arc(c, t.radius, 0.0, TAU, 24, Color(0.2, 0.05, 0.03), 2.0)
			if t.kind == &"nape":
				overlay.draw_string(font, c + Vector2(-16, -t.radius - 10), "後頸", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color.WHITE)
			_hp_bar(t, c + Vector2(0, -t.radius - 10))
			continue
		var top: Vector2 = t.global_position - Vector2(0, FRAME_H * 0.9 * ART_SCALE * BODIES[t.kind][0] + 8.0)
		if main.feedback.relay_active and main.player.shot_kills >= 2 and t.id == main.wave.relay_target_id:
			main.feedback.draw_relay_marker(overlay, top, 1.0 / main.get_node("%Camera").zoom.x)
		if t.act == t.Act.WINDUP:
			overlay.draw_string(font, top + Vector2(-6, -8), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 30, Color(1, 0.3, 0.2))
		_hp_bar(t, top)


func _hp_bar(t: Node2D, top: Vector2) -> void:
	if t.hp >= t.max_hp:
		return
	var w := 40.0
	var r := Rect2(top + Vector2(-w / 2.0, 0), Vector2(w, 6))
	overlay.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.75))
	overlay.draw_rect(Rect2(r.position, Vector2(w * t._shown_hp / t.max_hp, 6)), Color(1.0, 0.95, 0.8))
	overlay.draw_rect(Rect2(r.position, Vector2(w * t.hp / t.max_hp, 6)), Color(0.95, 0.25, 0.2))
