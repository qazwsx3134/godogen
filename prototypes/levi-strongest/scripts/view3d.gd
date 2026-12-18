extends Node3D
## 3D presentation of the 2D simulation with two cameras the player switches with the HUD button (user 2026-12-11):
## - third person: over Levi's shoulder while he stands, turning toward the aim while he charges, a chase cam behind his
##   flight that glances at the titan he hits. Drags map relative to the camera as it was at the press
##   (drag_to_world), so a drag toward the bottom of the screen launches him the way the camera looked;
## - top-down: straight down from high above, the whole arena plus the walls around it; Levi drawn 5x so he shows.
## The game still runs in 2D (main.tscn: Levi, titans, trees, walls on the XY plane, 1 px = 1/PX_PER_M m). This view:
## - renders the 2D world's canvas into the %Decals SubViewport (same World2D) and lays it on the 3D ground, so ground
##   marks keep working; the root viewport hides the 2D world (visibility layer 2) and shows this 3D scene instead;
## - mirrors characters (rigged Kenney mini models, scripts/mini_actor.gd; Levi is the Hunyuan3D + Mixamo model,
##   scripts/levi_h3d.gd, when its files are present), drops and trees (Kenney mini models) every
##   frame; the walls and scenery are static Kenney mini models and Isometric Miniature billboards in view3d.tscn;
## - draws HP bars, "!" and boss weak points in screen space (%Overlay) and hosts screen-space damage numbers;
## - maps screen <-> world for input (player) and effects (feedback).
## Nothing here changes the simulation.

const Look = preload("res://scripts/look.gd")
const Crack = preload("res://scripts/crack.gd")
const CRACK_POOL := 10
const TRUNK_RADIUS := [0.427, 0.427]  ## model units near the ground, TREES order (measured from the FBXs)
const FLASH = preload("res://shaders/flash_overlay.gdshader")
const PREVIEW_MODELS := {&"normal": Look.FIELD_SKINS[0], &"abnormal": Look.FIELD_SKINS[1], &"armored": Look.FIELD_SKINS[2]}
const CHAPTER_MODELS := ["beast-titan", "female-titan", "colossal-titan"]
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
## Quaternius Stylized Tree Pack (CC0): the two broadleaf trees whose crowns start above half height and spread least
## past the trunk (pines branch to the ground and spread 12x the trunk); 388 / 901 triangles. bark.tres and
## tree_leaves.tres are set in their .import files.
const TREES := [preload("res://assets/models/trees/Tree_1.fbx"), preload("res://assets/models/trees/Tree_5.fbx")]
const TREE_MODEL_HEIGHT := [5.54, 6.36]
const LEAVES = preload("res://assets/models/trees/tree_leaves.tres")
const NO_LEAVES = preload("res://shaders/discard.tres")  ## top-down: trunks and boughs only
const STREETS = preload("res://assets/art/ui/maria_streets.png")  ## where Wall Maria is paved (tools/maria_layout.gd)
const WORLD_LAYER := 2  ## visibility bit of the 2D world (bit 2); the root viewport culls it
const LeviH3D = preload("res://scripts/levi_h3d.gd")

@export var tree_height := 80.0  ## metres for a 22 px bumper (Attack on Titan's giant trees); the trunk is the bumper circle
@export var crack_life := 4.0  ## seconds a wall or tree crack stays before it fades
@export var nature_tint := Color(0.55, 0.68, 0.5)  ## multiplies the Kenney ground plants (GroundDeco): deeper, less candy greens
@export var wall_material: Material  ## replaces the Kenney palette on every model under Walls (stone_wall.gdshader)
@export_group("Third-person camera")
@export var cam_aim_distance := 9.0  ## metres behind Levi while he stands or aims
@export var cam_aim_height := 4.0
@export var cam_fly_distance := 16.0  ## metres behind him in flight
@export var cam_fly_height := 7.0
@export var cam_look_ahead := 14.0  ## the camera aims this far ahead of Levi, cam_look_height up
@export var cam_look_height := 3.0
@export var cam_turn := 3.0  ## how fast the chase cam swings behind a new flight direction (1/s)
@export var cam_aim_turn := 5.0  ## how fast the camera swings toward the aim while Levi charges (1/s)
@export var cam_speed_fov := 8.0  ## extra degrees of view at full launch speed
@export_group("Top-down camera")
@export var top_height := 250.0  ## metres above the arena centre
@export var top_margin := 1.25  ## view height / arena length: the rest shows the walls' inner faces around it
@export_range(0.0, 2.0, 0.05) var flight_sway_strength := 1.0
@export var top_levi_scale := 5.0  ## Levi is 1.6 m, a few pixels from up there: draw him bigger (not to scale)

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
var _tree_meshes: Array = []  # per tree: its MeshInstance3Ds, faded when the tree hides Levi
var _tree_fade: Array[float] = []
var _cracks: Array[Sprite3D] = []
var _crack_next := 0
var _h3d := false  ## Levi is the Hunyuan3D model (scripts/levi_h3d.gd)
var top_down := false  ## straight-down camera instead of third person (set_top_down)
var _cam_fwd := Vector2.UP  ## 2D direction the camera looks along
var _drag_fwd := Vector2.UP  ## _cam_fwd at the press: the drag mapping keeps it until release
var _cam_dist := 0.0  ## smoothed distance / height behind Levi (they change between standing and flight)
var _cam_height := 0.0
var _cam_placed := false
var _cam_free := 1.0  ## share of the camera's distance behind Levi that no house blocks
var _base_fov := 60.0
var _focus := Vector3.ZERO
var _focus_left := 0.0

@onready var camera: Camera3D = %Camera
@onready var decals: SubViewport = %Decals
@onready var overlay: Node2D = %OverlayDraw
@onready var screen_fx: Node2D = %ScreenFx
@onready var gas_jet: CPUParticles3D = %GasJet


func setup(run: Node2D) -> void:
	main = run
	origin = main.playfield.get_center()
	decals.size = Vector2i(main.playfield.size)
	decals.world_2d = main.get_viewport().world_2d
	decals.canvas_cull_mask = 1 | WORLD_LAYER
	main.visibility_layer = WORLD_LAYER
	_old_mask = main.get_viewport().canvas_cull_mask
	main.get_viewport().canvas_cull_mask = 1
	var ground: ShaderMaterial = %Ground.material_override.duplicate()
	%Ground.material_override = ground
	ground.set_shader_parameter(&"decals", decals.get_texture())
	var field_m: Vector2 = main.playfield.size / Look.PX_PER_M
	var ground_mesh := (%Ground.mesh as PlaneMesh).duplicate() as PlaneMesh
	ground_mesh.size = field_m
	%Ground.mesh = ground_mesh
	ground.set_shader_parameter(&"tiles", field_m / 6.0)
	var outside_mesh := ($Outside.mesh as PlaneMesh).duplicate() as PlaneMesh
	outside_mesh.size = field_m + Vector2(160.0, 200.0)
	$Outside.mesh = outside_mesh
	var wall_scale: Vector3 = %Walls.scale
	%Walls.scale = Vector3(wall_scale.x * field_m.x / 67.5, wall_scale.y, wall_scale.z * field_m.y / 120.0)
	$Sun.directional_shadow_max_distance = maxf($Sun.directional_shadow_max_distance, field_m.y + 40.0)
	Look.bodies_2d = false
	Look.in_3d = true
	if has_node("GiantForest"):
		%Walls.hide()
		$OutsideDeco.hide()
		$Sun.light_color = Color("daffcb")
		ground.set_shader_parameter(&"grass_tint", Color("628762"))
		tree_height = 98.0
	elif has_node("Maria"):
		%Walls.hide()  # the arena scene brings its own 50 m wall
		$OutsideDeco.hide()
		$Sun.light_color = Color("ffcc99")
		$Sun.light_energy = 0.78
		ground.set_shader_parameter(&"courtyard", true)
		ground.set_shader_parameter(&"streets", STREETS)
		ground.set_shader_parameter(&"grass_tint", Color("94826a"))  # trampled yards
		tree_height = 42.0
		$GroundDeco.hide()
	var bumpers: Array = main.bumpers.get_children()
	for i: int in bumpers.size():
		if bumpers[i].get_meta(&"building_obstacle", false):
			# The paired house scene is already the 3D landmark; keep only its gameplay footprint here.
			_trees.append(null)
			_tree_flash.append(null)
			_tree_meshes.append([])
			_tree_fade.append(0.0)
			continue
		var prefab: PackedScene = TREES[i % 2]
		var tree := prefab.instantiate() as Node3D
		%Trees.add_child(tree)
		tree.position = to3(bumpers[i].global_position)
		tree.rotation.y = i * 1.3
		tree.scale = _tree_scale(i)
		var flash := ShaderMaterial.new()
		flash.shader = FLASH
		var meshes := tree.find_children("*", "MeshInstance3D", true, false)
		for mi: MeshInstance3D in meshes:
			mi.material_overlay = flash
		_trees.append(tree)
		_tree_flash.append(flash)
		_tree_meshes.append(meshes)
		_tree_fade.append(0.0)
	for mi: MeshInstance3D in $GroundDeco.find_children("*", "MeshInstance3D", true, false):
		_tint(mi)
	for mi: MeshInstance3D in %Walls.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = wall_material
	_h3d = LeviH3D.available()
	if _h3d:
		_levi = LeviH3D.new()
		_levi.sway_strength = flight_sway_strength
		%Actors.add_child(_levi)
		main.player.shot_started.connect(_levi.begin_stride)
		main.player.hook_fired.connect(func(anchor: Vector2) -> void:
			# launch() emits shot_started and the first hook at the same instant.
			if main.player.flight_time > 0.0:
				_levi.cast_stride(anchor))
		main.player.pursued.connect(func(_from: Vector2, to: Vector2) -> void: _levi.cast_stride(to))
	else:
		_levi = _actor(&"levi")
	_base_fov = camera.fov
	overlay.draw.connect(_draw_overlay)
	main.player.surface_hit.connect(_on_surface_hit)
	main.player.enemy_hit.connect(_on_enemy_hit)


func _exit_tree() -> void:
	if main:
		main.get_viewport().canvas_cull_mask = _old_mask
		Look.bodies_2d = true
		Look.in_3d = false


## Trunk as wide as the 2D bumper circle, height from tree_height (so the giant trees stretch the Kenney model up).
func _tree_scale(i: int) -> Vector3:
	var r: float = main.bumpers.get_child(i).radius()
	var xz: float = r / Look.PX_PER_M / TRUNK_RADIUS[i % 2]
	return Vector3(xz, tree_height * r / 22.0 / TREE_MODEL_HEIGHT[i % 2], xz)


func to3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - origin.x) / Look.PX_PER_M, y, (p.y - origin.y) / Look.PX_PER_M)


func world_to_screen(p: Vector2, lift_m := 0.0) -> Vector2:
	var at := to3(p, lift_m)
	if camera.is_position_behind(at):
		return Vector2(-10000, -10000)  # ponytail: far off screen; marks drawn there are never seen
	return camera.unproject_position(at)


## Screen point -> point on the ground in 2D world pixels.
func screen_to_world(screen: Vector2) -> Vector2:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return origin
	var hit := from + dir * (-from.y / dir.y)
	return Vector2(hit.x, hit.z) * Look.PX_PER_M + origin


## A press anywhere on the battle starts the slingshot (Levi is small in both cameras).
func press_hits(_screen: Vector2, _at: Vector2, _radius_px: float) -> bool:
	return true


## Screen drag -> 2D world point. Top-down: the ground under the finger. Third person: relative to the camera as it was
## at the press (the camera keeps turning toward the aim, the mapping does not, so nothing moves under the finger):
## 1 screen px = 1 world px, screen right = camera right, screen down = toward the camera. The player only uses
## differences (the drag vector), so there is no origin.
func drag_to_world(screen: Vector2) -> Vector2:
	if top_down:
		return screen_to_world(screen)
	var right := Vector2(-_drag_fwd.y, _drag_fwd.x)
	return right * screen.x - _drag_fwd * screen.y


## Straight down from top_height: the floor maps evenly to the screen (it is parallel to it) and the walls' inner faces
## show around it like the sides of a pit. North is up. (A tilted view was tried: the south wall and the 80 m trees
## then cover much of the floor.)
func set_top_down(on: bool) -> void:
	top_down = on
	_levi.scale = Vector3.ONE * (top_levi_scale if on else 1.0)
	$Environment.environment.fog_enabled = not on  # 250 m of haze would grey out the whole arena
	if has_node("GiantForest"):
		for branch: MeshInstance3D in $GiantForest.find_children("*", "MeshInstance3D", true, false):
			for surface: Variant in branch.mesh.get_surface_count():
				if branch.mesh.surface_get_material(surface) == LEAVES:
					branch.set_surface_override_material(surface, NO_LEAVES if on else null)
		var distant_canopies := $GiantForest.get_node_or_null("DistantCanopies") as MultiMeshInstance3D
		if distant_canopies:
			distant_canopies.visible = not on
	for t: int in _trees.size():  # from above the crowns would cover half the arena and the titans under it
		if _trees[t] == null:
			continue
		for mi: MeshInstance3D in _tree_meshes[t]:
			mi.material_overlay = null if on else _tree_flash[t]  # the hit flash would still paint the hidden crown
			for i: Variant in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i) == LEAVES:
					mi.set_surface_override_material(i, NO_LEAVES if on else null)
	if on:
		var half: float = main.playfield.size.y / Look.PX_PER_M / 2.0 * top_margin
		camera.fov = rad_to_deg(2.0 * atan(half / top_height))
		camera.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, 0.0)), Vector3(0.0, top_height, 0.0))
		_cam_fwd = Vector2.UP  # titans facing up show their napes
	else:
		camera.fov = _base_fov
		_cam_placed = false  # snap behind Levi


func _tint(mi: MeshInstance3D) -> void:
	var mat := mi.get_active_material(0)
	if mat is StandardMaterial3D:
		mat = mat.duplicate()
		mat.albedo_color = nature_tint
		mi.material_override = mat


func _actor(kind: StringName, titan: Node2D = null) -> Node3D:
	var a := (ACTORS[kind] as PackedScene).instantiate() as Node3D
	if titan:
		a.height = titan.visual_height
	%Actors.add_child(a)
	if kind == &"boss":
		a.dress(kind, CHAPTER_MODELS[main.chapter])
	elif PREVIEW_MODELS.has(kind):
		a.dress(kind, titan.skin_key if titan and not titan.skin_key.is_empty() else PREVIEW_MODELS[kind])
	return a


func _process(delta: float) -> void:
	if main == null:
		return
	# Camera shake: the 2D camera's offset (kit camera_shake) moves the 3D camera.
	# Top-down is 1:1 with the 2D shake. ponytail: third person uses 90 px per metre, about the screen-space strength
	# the old high camera had (36 m away, 40 px/m); retune by feel at the 9-16 m third-person distance.
	var shake: Vector2 = main.get_node("%Camera").offset / (Look.PX_PER_M if top_down else 90.0)
	camera.h_offset = shake.x
	camera.v_offset = -shake.y
	for i: int in _trees.size():  # a bumped tree flashes and squashes
		if _trees[i] == null:
			continue
		var b: Node2D = main.bumpers.get_child(i)
		_tree_flash[i].set_shader_parameter(&"flash", b._flash * 0.5)
		_trees[i].scale = _tree_scale(i) * Vector3(1.0 + 0.15 * b._flash, 1.0 - 0.02 * b._flash, 1.0 + 0.15 * b._flash)
	var rate: float = main.clock.rate()
	_sync_levi(rate)
	_update_camera(delta)
	_fade_trees(delta)
	_sync_titans(rate)
	_sync_pickups()
	_sync_boss(rate)
	var now := Time.get_ticks_msec() / 1000.0
	for c: Variant in _cracks:
		c.modulate.a = clampf(crack_life - (now - c.get_meta(&"born", -INF)), 0.0, 1.0)
	overlay.queue_redraw()


## A crack decal flat on the wall face or tree trunk Levi hit (pooled; one shared texture).
func _on_surface_hit(at: Vector2, normal: Vector2, speed: float, tree: Node2D) -> void:
	if _h3d:
		_levi.kick(normal)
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
	if tree and not tree.get_meta(&"building_obstacle", false):  # the trunk is thinner than the bumper circle: sit on the bark, below the leaves
		var i: int = main.bumpers.get_children().find(tree)
		spot = to3(tree.global_position, randf_range(0.3, 0.5)) + n3 * (TRUNK_RADIUS[i % 2] * _tree_scale(i).x + 0.03)
		size *= 0.45
	c.position = spot + n3 * 0.02
	c.pixel_size = size / Crack.SIZE
	c.look_at(c.global_position - n3, Vector3.UP)  # +Z (the visible side) faces back out of the surface
	c.rotate_object_local(Vector3.BACK, randf() * TAU)
	c.set_meta(&"born", Time.get_ticks_msec() / 1000.0)


func waist_socket(side: float) -> Vector3:
	if _h3d:
		return _levi.waist_socket(side)
	return _levi.global_position + Vector3.UP * 0.9 + _levi.global_basis.x * side * 0.24


func socket_screen(side: float) -> Vector2:
	var at := waist_socket(side)
	return Vector2(-10000, -10000) if camera.is_position_behind(at) else camera.unproject_position(at)


func _sync_levi(rate: float) -> void:
	var p: CharacterBody2D = main.player
	var flying: bool = p.state == p.State.FLYING or p.state == p.State.REAIM
	var dir: Vector2 = p.velocity if flying else p.aim_vector()
	if dir.length_squared() > 1.0:
		_facing = dir
	_levi.position = to3(p.global_position, 0.25 if flying and not _h3d else 0.0)  # the Mixamo clips rise on their own
	_levi.visible = p.modulate.a >= 1.0 or Engine.get_frames_drawn() % 6 < 4  # blinks while invulnerable
	var pull_age: float = -p.hook_wait
	var first_pull: bool = flying and p.anchored and p.flight_time <= p.cfg.hook_fire_time + 0.48
	var pitch := 0.0
	if flying:
		var airborne_age: float = maxf(p.flight_time - p.cfg.hook_fire_time, 0.0)
		pitch = deg_to_rad(32.0) * smoothstep(0.0, 0.24, airborne_age)
		if first_pull and pull_age > 0.0:
			pitch -= 0.2 * sin(PI * clampf(pull_age / 0.48, 0.0, 1.0))
	_levi.rotation.x = pitch
	if first_pull and p.hook_wait > 0.0 and p.flight_time <= p.cfg.hook_fire_time:
		if _h3d:
			_levi.aim_power = 1.0
		_levi.play(&"holding-both")
	elif p.spinning():
		_levi.play(&"attack-melee-right", 3.0)
	elif flying:
		_levi.play(&"sprint", 1.6)
	elif p.state == p.State.AIMING:
		if _h3d:
			_levi.aim_power = p.launch_velocity_for(p.aim_vector()).length() / p.cfg.max_launch_speed
		_levi.play(&"holding-both")
	else:
		_levi.play(&"idle")
	# The custom aim clip is scrubbed by hand. MiniActor.play resets its speed each frame.
	if _h3d:
		if _levi.cape:
			var wind := clampf(p.velocity.length() / p.cfg.max_launch_speed, 0.0, 1.3)
			_levi.cape.speed_scale = (0.32 + wind * 1.15) * rate
		if _levi.anim.current_animation != &"aim":
			_levi.anim.speed_scale = rate
	else:
		_levi.anim.speed_scale *= rate
	_levi.set_look(_facing, 0.0, 0.0, 0.0, -p._spin_angle if p.spinning() else 0.0)
	if _h3d:
		_levi.spin_trails = p.spinning()
		_levi.time_rate = rate
	# Launch stretch / landing squash along the facing (model z), so it reads from the high camera.
	var pop: float = main.feedback.pop
	_levi.model.scale *= Vector3(1.0 + 0.3 * pop, 1.0 - 0.25 * maxf(pop, 0.0), 1.0 - 0.5 * pop)
	# Pivot the pitch at the harness so the feet trail the waist under tension.
	if pitch != 0.0:
		var pivot := waist_socket(0.0) - _levi.global_position
		_levi.global_position += pivot.rotated(_levi.global_basis.x.normalized(), -pitch) - pivot
	var jet: Vector2 = p.jet_direction() if flying else _facing
	var back := -Vector3(jet.x, 0.0, jet.y).normalized()
	# Both canisters vent throughout a flight, including the short hook-launch phase. The hook's creep is a reel
	# delay, not a reason for the ODM gear to look inert.
	gas_jet.emitting = p.state == p.State.FLYING and p.gas > 0.0
	gas_jet.global_position = waist_socket(-1.0) + back * 0.12
	%GasJetRight.global_position = waist_socket(1.0) + back * 0.12
	%GasJetRight.emitting = gas_jet.emitting
	%GasJetRight.direction = back + Vector3.UP * 0.15
	gas_jet.direction = back + Vector3.UP * 0.15


func _on_enemy_hit(_target_id: int, _damage: float, at: Vector2) -> void:
	if _h3d:
		_levi.slash()
	_focus = to3(at, 3.0)
	_focus_left = 0.0 if main.feedback.reduced_motion else 0.5


## Third person: over the shoulder while Levi stands, turning toward the aim while he charges, a chase cam in flight.
## The top-down camera stands still.
func _update_camera(delta: float) -> void:
	if top_down:
		return
	var p: CharacterBody2D = main.player
	var flying: bool = p.state == p.State.FLYING
	if p.state != p.State.AIMING and p.state != p.State.REAIM:
		var want: Vector2 = p.velocity if flying and p.velocity.length_squared() > 400.0 else _facing
		var turn := 1.0 - exp(-cam_turn * delta) if _cam_placed else 1.0
		_cam_fwd = Vector2.from_angle(lerp_angle(_cam_fwd.angle(), want.angle(), turn))
		_drag_fwd = _cam_fwd
	elif p.aim_vector().length() > 30.0:  # show where he will fly; short drags are still finding their direction
		_cam_fwd = Vector2.from_angle(lerp_angle(_cam_fwd.angle(), p.aim_vector().angle(), 1.0 - exp(-cam_aim_turn * delta)))
	var f3 := Vector3(_cam_fwd.x, 0.0, _cam_fwd.y)
	var feet := to3(p.global_position)
	# Levi flies at up to ~130 m/s here, so the camera follows his position exactly; only the distance, height and
	# direction ease (a lagging position left him a dot far ahead).
	var ease := 1.0 - exp(-4.0 * delta) if _cam_placed else 1.0
	_cam_dist = lerpf(_cam_dist, cam_fly_distance if flying else cam_aim_distance, ease)
	_cam_height = lerpf(_cam_height, cam_fly_height if flying else cam_aim_height, ease)
	var dist := _cam_dist
	var want_pos := feet - f3 * dist + Vector3.UP * _cam_height
	# Behind a wall the camera would see bricks: keep it inside the arena, lift it a little by what the clamp took
	# away, and aim closer to Levi so he stays in frame.
	var half: Vector2 = main.playfield.size / Look.PX_PER_M / 2.0 - Vector2(0.5, 0.5)
	var inside := Vector3(clampf(want_pos.x, -half.x, half.x), want_pos.y, clampf(want_pos.z, -half.y, half.y))
	# Same for a house: pull in front of it at once, ease back out when the view is open again.
	var back := Vector2(inside.x - feet.x, inside.z - feet.z) * Look.PX_PER_M
	var free := 1.0
	if back.length() > 1.0:
		var ray := PhysicsRayQueryParameters2D.create(p.global_position, p.global_position + back * 1.1, 1)  # WorldSolid
		var hit: Dictionary = p.get_world_2d().direct_space_state.intersect_ray(ray)
		if hit and hit.collider.get_meta(&"building_obstacle", false):
			free = maxf(p.global_position.distance_to(hit.position) / back.length() - 0.1, 0.0)
	_cam_free = minf(free, lerpf(_cam_free, 1.0, ease))
	inside = Vector3(lerpf(feet.x, inside.x, _cam_free), inside.y, lerpf(feet.z, inside.z, _cam_free))
	var cut := minf(Vector2(want_pos.x - inside.x, want_pos.z - inside.z).length() / dist, 1.0)
	inside.y += cut * dist * 0.4
	_cam_placed = true
	var look := feet + Vector3.UP * lerpf(cam_look_height, 1.0, cut) + f3 * cam_look_ahead * (1.0 - cut) * (1.0 - cut)
	if _focus_left > 0.0:  # a hit pulls the view toward the titan for a moment
		_focus_left -= delta
		look = look.lerp(_focus, 0.45 * minf(_focus_left / 0.25, 1.0))
	camera.look_at_from_position(inside, look)
	var speed: float = p.velocity.length() / p.cfg.max_launch_speed if flying else 0.0
	var focus: float = 0.0 if main.feedback.reduced_motion else float(main.clock.focus_left) / main.clock.focus_seconds
	var target_fov: float = _base_fov + cam_speed_fov * minf(speed, 1.0) - 5.0 * focus
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-(14.0 if focus > 0.0 else 6.0) * delta))


## A tree between the camera and Levi (or right in front of the lens) fades out of the way.
func _fade_trees(delta: float) -> void:
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	var to_levi := Vector2(_levi.position.x, _levi.position.z) - eye
	for i: int in _trees.size():
		if _trees[i] == null:
			continue
		var at := Vector2(_trees[i].position.x, _trees[i].position.z) - eye
		var t := clampf(at.dot(to_levi) / maxf(to_levi.length_squared(), 0.01), 0.0, 1.0)
		var reach: float = main.bumpers.get_child(i).radius() / Look.PX_PER_M * 2.5  # about the canopy radius
		var hides := not top_down and t < 1.0 and at.distance_to(to_levi * t) < reach  # top-down has no crowns
		_tree_fade[i] = move_toward(_tree_fade[i], 0.75 if hides else 0.0, delta * 4.0)
		for mi: MeshInstance3D in _tree_meshes[i]:
			mi.transparency = _tree_fade[i]
		_trees[i].visible = _tree_fade[i] < 0.6  # Compatibility only pales a see-through mesh, so it goes at the end


func _sync_titans(rate: float) -> void:
	var seen := {}
	# Dead bodies leave the targeting list immediately but remain in the scene through impact.
	for t: Node in main.wave.container.get_children():
		if not is_instance_valid(t) or t.is_boss_part():
			continue
		var key: int = t.get_instance_id()
		seen[key] = true
		if not _titans.has(key):
			_titans[key] = _actor(t.kind, t)
		var a: Node3D = _titans[key]
		a.position = to3(t.global_position + t._knock * 0.5)
		if t.dead:
			a.play(&"die", 1.0)
			a.anim.seek(a.anim.current_animation_length * (1.0 - t._death / t.death_duration()), true)
		elif t.act == t.Act.WINDUP:
			var phase: float = clampf(1.0 - t.act_left / t.windup_time(), 0.0, 1.0)
			a.strike(t.kind, phase, 0.0)
			if t.kind == &"armored":
				a.position.y += sin(PI * phase) * a.height * 0.13
		elif t.act == t.Act.RECOVER:
			var elapsed: float = t.cfg.attack_cooldown - t.act_left
			if elapsed < 0.40:
				a.strike(t.kind, 1.0, elapsed / 0.40)
			else:
				a.play(&"idle")
		else:
			if t.kind == &"abnormal":
				a.play(&"walk", lerpf(0.5, 2.9, absf(t.dash_lean)))
			elif t.walk_speed <= 0.0 or main.wave.frozen:
				a.play(&"idle")
			else:
				# UAL Walk advances 0.98 rig metres per second during foot contact.
				a.play(&"walk", t.walk_speed / Look.PX_PER_M * a.model_height / (0.98 * a.height))
		a.anim.speed_scale *= rate
		a.set_look(t.facing, t._flash, t._punch)
		if t.kind == &"abnormal":
			var lean: float = 0.0 if t.dead else t.dash_lean
			a.model.rotation.z = 0.21 * lean
	for key: int in _titans.keys():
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
			m.scale = Vector3.ONE * 4.0  # readable from 9-16 m behind Levi
			%Actors.add_child(m)
			_pickups[key] = m
		var lift: float = sin(PI * p.progress) * 1.65 + lerpf(0.15 + 0.08 * sin(p._t * 4.0), waist_socket(0.0).y, p.progress)
		_pickups[key].position = to3(p.position, lift)
		_pickups[key].scale = Vector3.ONE * lerpf(4.0, 1.0, smoothstep(0.78, 1.0, p.progress))
		_pickups[key].rotation.y = p._t * 2.0
	for key: int in _pickups.keys():
		if not seen.has(key):
			_pickups[key].queue_free()
			_pickups.erase(key)


func _sync_boss(rate: float) -> void:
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
	for part: Variant in boss.parts + ([boss.nape] if boss.nape else []):
		if is_instance_valid(part):
			flash = maxf(flash, part._flash)
	_boss.position = to3(boss.global_position + Vector2(0, -10))
	if boss.is_defeated:
		_boss.play(&"die")
	elif boss.telegraphing():
		_boss.play(&"giant/strike", 0.75)
	else:
		_boss.play(&"idle")
	if not boss.is_defeated:
		_boss.anim.speed_scale *= rate
	_boss.set_look(Vector2.DOWN.rotated(boss._sway * 0.15), flash * 0.6, flash * 0.3)


## Spin ultimate: three stacked blade rings (a whirlwind) around Levi, each blade dragging afterimages.
## Horizontal circles projected to the screen, so they keep the camera's perspective.
func _draw_whirlwind() -> void:
	var p: CharacterBody2D = main.player
	if not p.spinning():
		return
	var r: float = p.attack_reach()
	for ring: int in 3:
		var h := 0.35 + ring * 0.5
		var rr := r * (0.9 + ring * 0.3)
		var phase: float = p._spin_angle * (1.0 + ring * 0.1) + ring * 1.1
		var loop := PackedVector2Array()
		for i: int in 25:
			loop.append(world_to_screen(p.global_position + Vector2.from_angle(TAU * i / 24.0) * rr, h))
		overlay.draw_polyline(loop, Color(0.75, 0.92, 1.0, 0.3), 3.0)
		for blade: int in 2:
			for k: int in 3:
				var a0 := phase + PI * blade - k * 0.3
				var arc := PackedVector2Array()
				for i: int in 7:
					arc.append(world_to_screen(p.global_position + Vector2.from_angle(a0 - 1.2 * i / 6.0) * rr, h))
				overlay.draw_polyline(arc, Color(0.92, 0.98, 1.0, 0.95 - 0.28 * k), 6.0 - 1.5 * k)


## Screen-space marks: titan HP bars and attack "!", boss weak points (glowing orbs over their ground rings).
func _draw_overlay() -> void:
	_draw_whirlwind()
	if top_down:  # ring him outside his (enlarged) body, with a facing tick, so he shows against the grass
		var at := world_to_screen(main.player.global_position)
		overlay.draw_arc(at, 22.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 2.5)
		overlay.draw_line(at + _facing.normalized() * 22.0, at + _facing.normalized() * 32.0, Color(1, 1, 1, 0.9), 2.5)
	var font := ThemeDB.fallback_font
	for t: Variant in main.wave.titans:  # untyped: the list can hold freed titans until the wave prunes it
		if not is_instance_valid(t) or t.dead:
			continue
		var lift: float = t.visual_height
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
		if not t.is_boss_part() and t.facing.dot(_cam_fwd) > 0.3:  # back turned to the camera: mark the nape
			var nape := world_to_screen(t.global_position - t.facing * t.radius * 0.4, lift * 0.85)
			overlay.draw_circle(nape, 6.0 + 1.5 * sin(Time.get_ticks_msec() / 120.0), Color(1.0, 0.25, 0.2, 0.75))
		var top := world_to_screen(t.global_position, lift + 0.15)
		if main.feedback.relay_active and main.player.shot_kills >= 2 and t.id == main.wave.relay_target_id:
			main.feedback.draw_relay_marker(overlay, top, 1.0)
		if t.act == t.Act.WINDUP and not t.is_boss_part():
			overlay.draw_string(font, top + Vector2(-6, -8), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 30, Color(1, 0.3, 0.2))
		if t.hp < t.max_hp:
			var w := 40.0
			var r := Rect2(top + Vector2(-w / 2.0, 0), Vector2(w, 6))
			overlay.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.75))
			overlay.draw_rect(Rect2(r.position, Vector2(w * t._shown_hp / t.max_hp, 6)), Color(1.0, 0.95, 0.8))
			overlay.draw_rect(Rect2(r.position, Vector2(w * t.hp / t.max_hp, 6)), Color(0.95, 0.25, 0.2))
