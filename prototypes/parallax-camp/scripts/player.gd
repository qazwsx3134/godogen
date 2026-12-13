extends CharacterBody2D

signal sound_requested(sound: StringName)
signal landed(impact_speed: float)

const DOLL_STEP := 8.0
const RUN_DISTANCE_PER_CEL := 2.0
## Collision layer of one-way platforms the player can drop through.
const PLATFORM_LAYER := 2

@export var run_speed := 162.0
@export var jump_speed := 232.0
@export var air_jump_speed := 220.0
@export var gravity := 680.0
@export var run_acceleration := 0.0
@export var run_brake := 0.0
@export var fall_gravity_multiplier := 1.0
@export var coyote_time := 0.0
@export var jump_buffer_time := 0.0
@export_range(0.1, 1.0) var jump_release_multiplier := 1.0
@export var dash_speed := 360.0
@export var dash_duration := 0.16
@export var dash_cooldown := 1.25
@export var air_stall_vy := -75.0

@onready var _art: AnimatedSprite2D = %Art
@onready var _art_origin := _art.position
@onready var _run_cycle_distance := float(_art.sprite_frames.get_frame_count(&"run")) * RUN_DISTANCE_PER_CEL
@onready var _ground_ray: RayCast2D = %GroundRay
@onready var _shadow: Polygon2D = %Shadow
@onready var _shadow_size := _shadow.scale
@onready var _shadow_alpha := _shadow.color.a

## When true, `drive` (-1..1) replaces the keyboard axis (idle auto-hunt).
var auto_drive := false
var drive := 0.0
## Knocked out: no movement, lying on the ground.
var downed := false
var _down_tween: Tween
var _jump_requested := false
var _drop_remaining := 0.0
var _was_airborne := false
var _air_jump_available := false
var _coyote_remaining := 0.0
var _jump_buffer_remaining := 0.0
var _run_distance := 0.0
var stride_distance := 0.0
var _dash_remaining := 0.0
var _dash_cd := 0.0
var _dash_dir := 1.0
var _invuln_remaining := 0.0
var _lunge_vx := 0.0


func _physics_process(delta: float) -> void:
	var was_grounded := is_on_floor()
	if was_grounded:
		_air_jump_available = true
		_coyote_remaining = coyote_time
	else:
		_coyote_remaining = maxf(0.0, _coyote_remaining - delta)

	if _drop_remaining > 0.0:
		_drop_remaining -= delta
		if _drop_remaining <= 0.0:
			set_collision_mask_value(PLATFORM_LAYER, true)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_invuln_remaining = maxf(0.0, _invuln_remaining - delta)
	_lunge_vx = move_toward(_lunge_vx, 0.0, 950.0 * delta)
	var direction := drive if auto_drive else Input.get_axis(&"walk_left", &"walk_right")
	if downed:
		direction = 0.0
		_jump_requested = false
		_dash_remaining = 0.0
		_lunge_vx = 0.0
	if _dash_remaining > 0.0:
		_dash_remaining = maxf(0.0, _dash_remaining - delta)
		velocity.x = _dash_dir * dash_speed
		velocity.y = 0.0
		if _dash_remaining <= 0.0:
			_art.modulate = Color.WHITE
	else:
		var target_speed := direction * run_speed + _lunge_vx
		var acceleration := run_brake if is_zero_approx(direction) else run_acceleration
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta) if (acceleration > 0.0 and is_zero_approx(_lunge_vx)) else target_speed
		velocity.y += gravity * delta * (fall_gravity_multiplier if velocity.y > 0.0 else 1.0)
	if not downed and _dash_remaining <= 0.0:
		_update_jump(was_grounded, delta)
	var impact_speed := velocity.y
	move_and_slide()

	if is_on_floor() and _was_airborne:
		sound_requested.emit(&"land")
		landed.emit(impact_speed)
	_was_airborne = not is_on_floor()

	_update_animation(direction)
	_update_shadow()


func _update_jump(was_grounded: bool, delta: float) -> void:
	_jump_buffer_remaining = maxf(0.0, _jump_buffer_remaining - delta)
	if Input.is_action_just_pressed(&"jump") or _jump_requested:
		_jump_buffer_remaining = maxf(jump_buffer_time, delta)
		_jump_requested = false
	if Input.is_action_just_released(&"jump") and velocity.y < 0.0:
		velocity.y *= jump_release_multiplier

	var ground_jump := was_grounded or _coyote_remaining > 0.0
	if _jump_buffer_remaining <= 0.0 or not (ground_jump or _air_jump_available):
		return
	velocity.y = -jump_speed if ground_jump else -air_jump_speed
	_coyote_remaining = 0.0
	_jump_buffer_remaining = 0.0
	if not ground_jump:
		_air_jump_available = false
	sound_requested.emit(&"jump")


func _update_animation(direction: float) -> void:
	if downed:
		_art.play(&"fall")
		return
	var motion := get_position_delta().x
	if not _was_airborne and absf(get_real_velocity().x) >= 8.0:
		_update_run_cel(motion)
		return

	_art.position = _art_origin
	if not is_zero_approx(motion):
		_art.flip_h = motion < 0.0
	elif not is_zero_approx(direction):
		_art.flip_h = direction < 0.0
	if _was_airborne:
		if velocity.y < -45.0:
			_art.play(&"rise")
		elif velocity.y > 45.0:
			_art.play(&"fall")
		else:
			_art.play(&"apex")
	else:
		_art.play(&"idle")


func _update_run_cel(motion: float) -> void:
	var facing_left := motion < 0.0
	if _art.animation != &"run" or facing_left != _art.flip_h:
		stride_distance = 0.0
		_run_distance = 0.0
		_art.pause()
		_art.animation = &"run"
		_art.flip_h = facing_left
	else:
		stride_distance = fposmod(stride_distance + absf(motion), 4.0 * DOLL_STEP)
		_run_distance = fposmod(_run_distance + absf(motion), _run_cycle_distance)
	_art.frame = floori(_run_distance / RUN_DISTANCE_PER_CEL)
	# Cancel motion between cels on the art only, so the planted foot stays put.
	var remainder := fmod(_run_distance, RUN_DISTANCE_PER_CEL)
	_art.position = _art_origin - Vector2(signf(motion) * remainder, 0.0)


func face(left: bool) -> void:
	_art.flip_h = left


## Jump from code (auto-hunt): a ground jump, or the air jump when already airborne.
func request_jump() -> void:
	_jump_requested = true


func can_air_jump() -> bool:
	return _air_jump_available and not is_on_floor()


## High-speed horizontal dash (ground or air) with brief invulnerability frames.
func request_dash(dir := 0.0) -> bool:
	if downed or _dash_cd > 0.0 or _dash_remaining > 0.0:
		return false
	_dash_dir = signf(dir) if not is_zero_approx(dir) else (-1.0 if _art.flip_h else 1.0)
	_dash_remaining = dash_duration
	_dash_cd = dash_cooldown
	_invuln_remaining = dash_duration + 0.05
	_art.flip_h = _dash_dir < 0.0
	_art.modulate = Color(0.75, 0.92, 1.35, 0.85)
	sound_requested.emit(&"dash")
	return true


func is_invulnerable() -> bool:
	return _invuln_remaining > 0.0


## Brief upward hover impulse when landing an aerial slash so the player can chain air attacks.
func apply_air_stall() -> void:
	if not is_on_floor() and _dash_remaining <= 0.0:
		velocity.y = minf(velocity.y, air_stall_vy)


## Step-in forward impulse during melee attacks so knocking enemies back doesn't cause whiffs.
func apply_step_lunge(dir_x: float, strength := 90.0) -> void:
	if not downed and _dash_remaining <= 0.0:
		_lunge_vx = signf(dir_x) * strength


## Falls through the one-way platform underfoot (Maple's down + jump).
func drop_down() -> void:
	if not is_on_floor() or _drop_remaining > 0.0:
		return
	set_collision_mask_value(PLATFORM_LAYER, false)
	_drop_remaining = 0.3
	position.y += 2.0


func set_downed(value: bool) -> void:
	downed = value
	velocity.x = 0.0
	if _down_tween:
		_down_tween.kill()
	_art.rotation = 0
	_art.position = _art_origin
	_art.modulate = Color.WHITE
	if value:
		_down_tween = create_tween().set_parallel()
		_down_tween.tween_property(_art, "position:y", _art_origin.y - 17, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_down_tween.tween_property(_art, "rotation", 0.16 if _art.flip_h else -0.16, 0.35)
		_down_tween.tween_property(_art, "modulate", Color(0.68, 0.88, 1.0, 0.55), 0.55)


func respawn_at(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	_was_airborne = false
	_air_jump_available = false
	_coyote_remaining = 0.0
	_jump_buffer_remaining = 0.0
	_run_distance = 0.0
	_art.position = _art_origin
	_art.play(&"idle")


func _update_shadow() -> void:
	_ground_ray.force_raycast_update()
	_shadow.visible = _ground_ray.is_colliding()
	if not _shadow.visible:
		return

	var hit := _ground_ray.get_collision_point()
	var height_ratio := 0.0
	if _was_airborne:
		height_ratio = clampf((hit.y - global_position.y) / _ground_ray.target_position.y, 0.0, 1.0)
	_shadow.global_position = hit
	_shadow.scale = _shadow_size * lerpf(1.0, 0.32, height_ratio)
	_shadow.color.a = _shadow_alpha * (1.0 - height_ratio)
