extends Node3D
## 2.5D presentation of the 2D simulation (user request 2026-12-08: an Archero-like angled view).
## The game still runs in 2D (main.tscn: Levi, titans, trees, walls on the XY plane, 1 px = 1/PX_PER_M m). This view:
## - renders the 2D world's canvas into the %Decals SubViewport (same World2D) and lays it on the 3D ground, so ground
##   marks keep working; the root viewport hides the 2D world (visibility layer 2) and shows this 3D scene instead;
## - mirrors characters (rigged Kenney mini models, scripts/mini_actor.gd), drops and trees (Kenney mini models) every
##   frame; the walls and scenery are static Kenney mini models and Isometric Miniature billboards in view3d.tscn;
## - draws HP bars, "!" and boss weak points in screen space (%Overlay) and hosts screen-space damage numbers;
## - maps screen <-> world for input (player) and effects (feedback).
## Nothing here changes the simulation.

const Look = preload("res://scripts/look.gd")
const Crack = preload("res://scripts/crack.gd")
const CRACK_POOL := 10
const TRUNK_RADIUS := [0.2, 0.125]  ## model units near the ground, TREES order (measured from the GLBs)
const FLASH = preload("res://shaders/flash_overlay.gdshader")
const ACTORS := {
	&"levi": preload("res://scenes/actors/levi.tscn"),
	&"normal": preload("res://scenes/actors/normal.tscn"),
	&"abnormal": preload("res://scenes/actors/abnormal.tscn"),
	&"armored": preload("res://scenes/actors/armored.tscn"),
	&"boss": preload("res://scenes/actors/boss.tscn"),
}
const PICKUPS := {  # Kenney mini-dungeon models standing in for the drops
	&"gas": preload("res://assets/models/mini-dungeon/potion.glb"),
	&"blade": preload("res://assets/models/mini-dungeon/weapon-sword.glb"),
	&"gear": preload("res://assets/models/mini-dungeon/chest.glb"),
}
const TREES := [preload("res://assets/models/mini-forest/tree-high.glb"), preload("res://assets/models/mini-forest/tree.glb")]
const TREE_MODEL_HEIGHT := [2.28, 1.68]
const WORLD_LAYER := 2  ## visibility bit of the 2D world (bit 2); the root viewport culls it

@export var tree_height := 3.8  ## metres for a 22 px bumper; scales with the bumper radius
@export var crack_life := 4.0  ## seconds a wall or tree crack stays before it fades

var main: Node2D
var origin := Vector2(270, 480)  ## 2D point at the 3D origin (playfield centre)

var _levi: Node3D
var _titans := {}  # titan instance id -> billboard
var _pickups := {}  # pickup instance id -> billboard
var _boss: Node3D
var _boss_ref: Node2D
var _facing := Vector2.UP
var _old_mask := 0
var _trees: Array = []
var _tree_flash: Array = []
var _cracks: Array[Sprite3D] = []
var _crack_next := 0

@onready var camera: Camera3D = %Camera
@onready var decals: SubViewport = %Decals
@onready var overlay: Node2D = %OverlayDraw
@onready var screen_fx: Node2D = %ScreenFx


func setup(run: Node2D) -> void:
	main = run
	origin = main.playfield.get_center()
	decals.size = Vector2i(main.playfield.size)
	decals.world_2d = main.get_viewport().world_2d
	decals.canvas_cull_mask = 1 | WORLD_LAYER
	main.visibility_layer = WORLD_LAYER
	_old_mask = main.get_viewport().canvas_cull_mask
	main.get_viewport().canvas_cull_mask = 1
	(%Ground.material_override as ShaderMaterial).set_shader_parameter(&"decals", decals.get_texture())
	Look.bodies_2d = false
	Look.in_3d = true
	var bumpers: Array = main.bumpers.get_children()
	for i in bumpers.size():
		var tree := TREES[i % 2].instantiate() as Node3D
		%Trees.add_child(tree)
		tree.position = to3(bumpers[i].global_position)
		tree.rotation.y = i * 1.3
		tree.scale = Vector3.ONE * tree_height * bumpers[i].radius() / 22.0 / TREE_MODEL_HEIGHT[i % 2]
		var flash := ShaderMaterial.new()
		flash.shader = FLASH
		for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = flash
		_trees.append(tree)
		_tree_flash.append(flash)
	_levi = _actor(&"levi")
	overlay.draw.connect(_draw_overlay)
	main.player.surface_hit.connect(_on_surface_hit)


func _exit_tree() -> void:
	if main:
		main.get_viewport().canvas_cull_mask = _old_mask
		Look.bodies_2d = true
		Look.in_3d = false


func to3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - origin.x) / Look.PX_PER_M, y, (p.y - origin.y) / Look.PX_PER_M)


func world_to_screen(p: Vector2, lift_m := 0.0) -> Vector2:
	return camera.unproject_position(to3(p, lift_m))


## Screen point -> point on the ground in 2D world pixels.
func screen_to_world(screen: Vector2) -> Vector2:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return origin
	var hit := from + dir * (-from.y / dir.y)
	return Vector2(hit.x, hit.z) * Look.PX_PER_M + origin


## True when a press lands on Levi's body on screen (the billboard stands up, so its ground point is not enough).
func press_hits(screen: Vector2, at: Vector2, radius_px: float) -> bool:
	var feet := world_to_screen(at)
	var chest := world_to_screen(at, Look.HEIGHT[&"levi"] * 0.55)
	var seg := chest - feet
	var t := clampf((screen - feet).dot(seg) / maxf(seg.length_squared(), 0.001), 0.0, 1.0)
	return screen.distance_to(feet + seg * t) <= radius_px


func _actor(kind: StringName) -> Node3D:
	var a := (ACTORS[kind] as PackedScene).instantiate() as Node3D
	%Actors.add_child(a)
	return a


func _process(_delta: float) -> void:
	if main == null:
		return
	# Camera shake: the 2D camera's offset (kit camera_shake) moves the 3D camera.
	var shake: Vector2 = main.get_node("%Camera").offset
	camera.h_offset = shake.x / Look.PX_PER_M
	camera.v_offset = -shake.y / Look.PX_PER_M
	for i in _trees.size():  # a bumped tree flashes and squashes
		var b: Node2D = main.bumpers.get_child(i)
		_tree_flash[i].set_shader_parameter(&"flash", b._flash * 0.5)
		var base: float = tree_height * b.radius() / 22.0 / TREE_MODEL_HEIGHT[i % 2]
		_trees[i].scale = Vector3(base * (1.0 + 0.2 * b._flash), base * (1.0 - 0.2 * b._flash), base * (1.0 + 0.2 * b._flash))
	_sync_levi()
	_sync_titans()
	_sync_pickups()
	_sync_boss()
	var now := Time.get_ticks_msec() / 1000.0
	for c in _cracks:
		c.modulate.a = clampf(crack_life - (now - c.get_meta(&"born", -INF)), 0.0, 1.0)
	overlay.queue_redraw()


## A crack decal flat on the wall face or tree trunk Levi hit (pooled; one shared texture).
func _on_surface_hit(at: Vector2, normal: Vector2, speed: float, tree: Node2D) -> void:
	if speed < 250.0:
		return
	var c: Sprite3D
	if _cracks.size() < CRACK_POOL:
		c = Sprite3D.new()
		c.texture = Crack.texture()
		c.shaded = false
		%Actors.add_child(c)
		_cracks.append(c)
	else:
		c = _cracks[_crack_next]
		_crack_next = (_crack_next + 1) % CRACK_POOL
	var power := clampf(speed / 1400.0, 0.0, 1.0)
	var n3 := Vector3(normal.x, 0.0, normal.y).normalized()
	var size := lerpf(0.9, 1.6, power)
	var spot := to3(at, randf_range(0.5, 1.1))
	if tree:  # the trunk is thinner than the bumper circle: sit on the bark, below the leaves
		var i: int = main.bumpers.get_children().find(tree)
		var model_scale: float = tree_height * tree.radius() / 22.0 / TREE_MODEL_HEIGHT[i % 2]
		spot = to3(tree.global_position, randf_range(0.3, 0.5)) + n3 * (TRUNK_RADIUS[i % 2] * model_scale + 0.03)
		size *= 0.45
	c.position = spot + n3 * 0.02
	c.pixel_size = size / Crack.SIZE
	c.look_at(c.global_position - n3, Vector3.UP)  # +Z (the visible side) faces back out of the surface
	c.rotate_object_local(Vector3.BACK, randf() * TAU)
	c.set_meta(&"born", Time.get_ticks_msec() / 1000.0)


func _sync_levi() -> void:
	var p: CharacterBody2D = main.player
	var flying: bool = p.state == p.State.FLYING or p.state == p.State.REAIM
	var dir: Vector2 = p.velocity if flying else p.aim_vector()
	if dir.length_squared() > 1.0:
		_facing = dir
	_levi.position = to3(p.global_position, 0.25 if flying else 0.0)
	_levi.visible = p.modulate.a >= 1.0 or Engine.get_frames_drawn() % 6 < 4  # blinks while invulnerable
	if p.spinning():
		_levi.play(&"attack-melee-right", 3.0)
	elif flying:
		_levi.play(&"sprint", 1.6)
	elif p.state == p.State.AIMING:
		_levi.play(&"holding-both")
	else:
		_levi.play(&"idle")
	_levi.set_look(_facing, 0.0, 0.0, 0.0, -p._spin_angle if p.spinning() else 0.0)


func _sync_titans() -> void:
	var seen := {}
	for t in main.wave.titans:  # untyped: the list can hold freed titans until the wave prunes it
		if not is_instance_valid(t) or t.is_boss_part():
			continue
		var key: int = t.get_instance_id()
		seen[key] = true
		if not _titans.has(key):
			_titans[key] = _actor(t.kind)
		var a: Node3D = _titans[key]
		a.position = to3(t.global_position + t._knock * 0.5)
		if t.dead:
			a.play(&"die", 3.0)
		elif t.act == t.Act.WINDUP:
			a.play(&"attack-melee-right", 0.6)
		else:
			a.play(&"walk")
		var sink: float = 1.0 - t._death / t.DEATH_TIME if t.dead else 0.0
		a.set_look(t.facing, t._flash, t._punch, sink * 0.8)
	for key in _titans.keys():
		if not seen.has(key):
			_titans[key].queue_free()
			_titans.erase(key)


func _sync_pickups() -> void:
	var seen := {}
	for p: Node2D in main.pickups.get_children():
		if p.is_queued_for_deletion():
			continue
		var key := p.get_instance_id()
		seen[key] = true
		if not _pickups.has(key):
			var m := (PICKUPS[p.kind] as PackedScene).instantiate() as Node3D
			m.scale = Vector3.ONE * 1.4
			%Actors.add_child(m)
			_pickups[key] = m
		_pickups[key].position = to3(p.position, 0.15 + 0.08 * sin(p._t * 4.0))
		_pickups[key].rotation.y = p._t * 2.0
	for key in _pickups.keys():
		if not seen.has(key):
			_pickups[key].queue_free()
			_pickups.erase(key)


func _sync_boss() -> void:
	var boss: Node2D = main.boss
	if boss != _boss_ref:
		if _boss:
			_boss.queue_free()
			_boss = null
		_boss_ref = boss
		if boss:
			_boss = _actor(&"boss")
	if _boss == null:
		return
	var flash := 0.0
	for part in boss.parts + ([boss.nape] if boss.nape else []):
		if is_instance_valid(part):
			flash = maxf(flash, part._flash)
	_boss.position = to3(boss.global_position + Vector2(0, -10))
	if boss.is_defeated:
		_boss.play(&"die")
	elif boss.telegraphing():
		_boss.play(&"attack-melee-right", 0.5)
	else:
		_boss.play(&"idle")
	_boss.set_look(Vector2.DOWN.rotated(boss._sway * 0.15), flash * 0.6, flash * 0.3)


## Spin ultimate: three stacked blade rings (a whirlwind) around Levi, each blade dragging afterimages.
## Horizontal circles projected to the screen, so they keep the camera's perspective.
func _draw_whirlwind() -> void:
	var p: CharacterBody2D = main.player
	if not p.spinning():
		return
	var r: float = p.attack_reach()
	for ring in 3:
		var h := 0.35 + ring * 0.5
		var rr := r * (0.9 + ring * 0.3)
		var phase: float = p._spin_angle * (1.0 + ring * 0.1) + ring * 1.1
		var loop := PackedVector2Array()
		for i in 25:
			loop.append(world_to_screen(p.global_position + Vector2.from_angle(TAU * i / 24.0) * rr, h))
		overlay.draw_polyline(loop, Color(0.75, 0.92, 1.0, 0.3), 3.0)
		for blade in 2:
			for k in 3:
				var a0 := phase + PI * blade - k * 0.3
				var arc := PackedVector2Array()
				for i in 7:
					arc.append(world_to_screen(p.global_position + Vector2.from_angle(a0 - 1.2 * i / 6.0) * rr, h))
				overlay.draw_polyline(arc, Color(0.92, 0.98, 1.0, 0.95 - 0.28 * k), 6.0 - 1.5 * k)


## Screen-space marks: titan HP bars and attack "!", boss weak points (glowing orbs over their ground rings).
func _draw_overlay() -> void:
	_draw_whirlwind()
	var font := ThemeDB.fallback_font
	for t in main.wave.titans:  # untyped: the list can hold freed titans until the wave prunes it
		if not is_instance_valid(t) or t.dead:
			continue
		var lift: float = Look.HEIGHT.get(t.kind, 1.5)
		if t.is_boss_part():
			var c := world_to_screen(t.global_position, lift)
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			var col := Color(1.0, 0.55, 0.2) if t.kind == &"weak" else Color(1.0, 0.2, 0.25)
			col = col.lerp(Color.WHITE, t._flash)
			overlay.draw_line(world_to_screen(t.global_position), c, Color(col, 0.5), 2.0)
			overlay.draw_circle(c, 15.0 + 4.0 * pulse, Color(col, 0.3))
			overlay.draw_circle(c, 11.0, col)
			overlay.draw_arc(c, 11.0, 0.0, TAU, 24, Color(0.2, 0.05, 0.03), 2.0)
			if t.kind == &"nape":
				overlay.draw_string(font, c + Vector2(-16, -20), "後頸", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color.WHITE)
		if not t.is_boss_part() and t.facing.y < -0.3:  # back turned to the camera: mark the nape (critical spot)
			var nape := world_to_screen(t.global_position - t.facing * t.radius * 0.4, lift * 0.85)
			overlay.draw_circle(nape, 6.0 + 1.5 * sin(Time.get_ticks_msec() / 120.0), Color(1.0, 0.25, 0.2, 0.75))
		var top := world_to_screen(t.global_position, lift + 0.15)
		if t.act == t.Act.WINDUP and not t.is_boss_part():
			overlay.draw_string(font, top + Vector2(-6, -8), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 30, Color(1, 0.3, 0.2))
		if t.hp < t.max_hp:
			var w := 40.0
			var r := Rect2(top + Vector2(-w / 2.0, 0), Vector2(w, 6))
			overlay.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.75))
			overlay.draw_rect(Rect2(r.position, Vector2(w * t._shown_hp / t.max_hp, 6)), Color(1.0, 0.95, 0.8))
			overlay.draw_rect(Rect2(r.position, Vector2(w * t.hp / t.max_hp, 6)), Color(0.95, 0.25, 0.2))
