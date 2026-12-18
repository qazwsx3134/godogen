class_name PaperDollRig
extends Node2D
## Modern Godot 4.7 Skeleton2D + Bone2D Paper-Doll Rig.
## Keeps WZ283's proven rules (FeetOrigin 0,0, declarative MaskTags, cosmetic separation, mount sandwich)
## without 2003 pixel-era 95-frame per-item bitmap baking or 183 flat string layers.

## 16-slot semantic Z-order (editable & dynamically flippable per pose).
const Z_SLOTS := {
	"mount_back": -60,
	"cape_back": -45,
	"hair_back": -40,
	"arm_back": -30,
	"weapon_back": -25,
	"leg_back": -20,
	"leg_front": -10,
	"torso": 0,
	"head": 10,
	"face": 15,
	"hair_front": 20,
	"hat": 25,
	"offhand": 30,
	"weapon_front": 35,
	"arm_front": 40,
	"mount_front": 60,
}

## Stride distance (world px) for one full 2-step run cycle (used to sync footfalls with ground motion).
const RUN_CYCLE_DISTANCE := 44.0

@export_range(2.0, 3.8, 0.05) var head_ratio := 2.6:
	set(v):
		head_ratio = clampf(v, 2.0, 3.8)
		if is_node_ready():
			apply_proportions()

@export var facing_left := false:
	set(v):
		facing_left = v
		if is_node_ready():
			_visual_root.scale.x = -1.0 if facing_left else 1.0

@export var show_debug_anchors := false:
	set(v):
		show_debug_anchors = v
		queue_redraw()

## Declarative MaskTags (modernized from WZ vslot/islot rules).
@export var mask_hide_top_hair := false:
	set(v):
		mask_hide_top_hair = v
		if is_node_ready():
			_apply_masks()

@export var mask_overall := false:
	set(v):
		mask_overall = v
		if is_node_ready():
			_apply_masks()

@export var mask_back_facing := false:
	set(v):
		mask_back_facing = v
		if is_node_ready():
			_apply_masks()

@export var mask_full_cover := false:
	set(v):
		mask_full_cover = v
		if is_node_ready():
			_apply_masks()

@export var mounted := false:
	set(v):
		mounted = v
		if is_node_ready():
			_apply_mount_state()

@export_range(-0.5, 0.5, 0.01) var hair_hue_shift := 0.0:
	set(v):
		hair_hue_shift = v
		if is_node_ready():
			_apply_shader_params()

@export var weapon_style := &"sword":
	set(v):
		weapon_style = v
		if is_node_ready():
			_apply_weapon_style()

@export var hat_style := &"none":
	set(v):
		hat_style = v
		if is_node_ready():
			_apply_hat_style()

@onready var _visual_root: Node2D = %VisualRoot
@onready var _anim: AnimationPlayer = %Anim
@onready var _skeleton: Skeleton2D = %Skeleton2D
@onready var _hips: Bone2D = %Hips
@onready var _torso_bone: Bone2D = %TorsoBone
@onready var _head_bone: Bone2D = %HeadBone
@onready var _cape_bone: Bone2D = %CapeSpring
@onready var _hair_back_bone: Bone2D = %HairBackSpring
@onready var _leg_back_bone: Bone2D = %LegBackBone
@onready var _leg_front_bone: Bone2D = %LegFrontBone
@onready var _arm_front_bone: Bone2D = %ArmFrontBone
@onready var _weapon_socket: Node2D = %WeaponSocket
@onready var _mount_back: Node2D = %MountBack
@onready var _mount_front: Node2D = %MountFront

@onready var _hair_front_part: Node2D = %HairFrontPart
@onready var _hair_back_part: Node2D = %HairBackPart
@onready var _face_part: Node2D = %FacePart
@onready var _hat_part: Node2D = %HatPart
@onready var _hat_helm_poly: Polygon2D = %HatHelmPoly
@onready var _hat_band_poly: Polygon2D = %HatBandPoly
@onready var _shirt_part: Node2D = %ShirtPart
@onready var _pants_back_part: Node2D = %PantsBackPart
@onready var _pants_front_part: Node2D = %PantsFrontPart
@onready var _overall_part: Node2D = %OverallPart
@onready var _weapon_poly: Polygon2D = %WeaponPoly
@onready var _full_cover_part: Node2D = %FullCoverPart

var _run_phase := 0.0
var _spring_vel_cape := 0.0
var _spring_ang_cape := 0.0
var _spring_vel_hair := 0.0
var _spring_ang_hair := 0.0
var _last_world_pos := Vector2.ZERO
var _current_pose := &"idle"
var _flash_tween: Tween


func _ready() -> void:
	_visual_root.scale.x = -1.0 if facing_left else 1.0
	_last_world_pos = global_position
	apply_proportions()
	_apply_hat_style()
	_apply_weapon_style()
	_apply_masks()
	_apply_mount_state()
	_apply_shader_params()
	play_pose(&"idle")


func _process(delta: float) -> void:
	var vel := (global_position - _last_world_pos) / maxf(delta, 0.001)
	_last_world_pos = global_position
	_update_spring_bones(vel, delta)
	if show_debug_anchors:
		queue_redraw()


func _update_spring_bones(vel: Vector2, delta: float) -> void:
	var dir_sign := -1.0 if facing_left else 1.0
	var target_cape := clampf(-vel.x * dir_sign * 0.0032 + vel.y * 0.0012, -0.55, 0.75)
	var target_hair := clampf(-vel.x * dir_sign * 0.0022 + vel.y * 0.0008, -0.4, 0.55)
	# Critically-damped style spring integration
	var k := 64.0
	var damp := 11.0
	_spring_vel_cape += ((target_cape - _spring_ang_cape) * k - _spring_vel_cape * damp) * delta
	_spring_ang_cape += _spring_vel_cape * delta
	_spring_vel_hair += ((target_hair - _spring_ang_hair) * (k * 1.2) - _spring_vel_hair * (damp * 1.1)) * delta
	_spring_ang_hair += _spring_vel_hair * delta
	if _cape_bone:
		_cape_bone.rotation = _spring_ang_cape
	if _hair_back_bone:
		_hair_back_bone.rotation = _spring_ang_hair


func play_pose(pose: StringName) -> void:
	if mounted and pose in [&"idle", &"run"]:
		pose = &"mount_sit"
	_current_pose = pose
	if _anim and _anim.has_animation(pose):
		if _anim.current_animation != pose or not _anim.is_playing():
			_anim.play(pose)


## Stride-synced run animation: advances the run clip strictly proportional to actual ground displacement.
func advance_run_distance(dx_px: float) -> void:
	if mounted:
		play_pose(&"mount_sit")
		return
	if not _anim or not _anim.has_animation(&"run"):
		return
	_current_pose = &"run"
	var clip_len := _anim.get_animation(&"run").length
	_run_phase = fposmod(_run_phase + absf(dx_px) / RUN_CYCLE_DISTANCE, 1.0)
	if _anim.assigned_animation != &"run":
		_anim.assigned_animation = &"run"
	_anim.pause()
	_anim.seek(_run_phase * clip_len, true)


## Adjusts head-to-body ratio (2.2 chibi -> 3.5 HD action RPG) while keeping FeetOrigin pinned at y=0.
func apply_proportions() -> void:
	var t := inverse_lerp(2.0, 3.8, head_ratio)
	var head_scale := lerpf(1.22, 0.82, t)
	var leg_scale_y := lerpf(0.84, 1.22, t)
	var torso_scale_y := lerpf(0.88, 1.16, t)
	# Hips height scales cleanly with leg length so feet stay grounded at y=0!
	var hips_y := -18.0 * leg_scale_y
	_hips.position = Vector2(0.0, hips_y)
	_leg_back_bone.scale = Vector2(1.0, leg_scale_y)
	_leg_front_bone.scale = Vector2(1.0, leg_scale_y)
	_torso_bone.scale = Vector2(1.0, torso_scale_y)
	# Compensate head scale for parent torso_scale_y so head stays circular/un-squashed.
	_head_bone.scale = Vector2(head_scale, head_scale / torso_scale_y)
	queue_redraw()


func _apply_masks() -> void:
	var body_visible := not mask_full_cover
	_full_cover_part.visible = mask_full_cover
	_shirt_part.visible = body_visible and not mask_overall
	_pants_back_part.visible = body_visible and not mask_overall
	_pants_front_part.visible = body_visible and not mask_overall
	_overall_part.visible = body_visible and mask_overall
	_face_part.visible = body_visible and not mask_back_facing
	_hair_front_part.visible = body_visible and not mask_hide_top_hair
	_hair_back_part.visible = body_visible
	_hat_part.visible = body_visible and hat_style != &"none"


func _apply_hat_style() -> void:
	_hat_helm_poly.visible = hat_style == &"full_helm"
	_hat_band_poly.visible = hat_style == &"headband"
	# Declarative vslot rule: full helmet automatically suppresses top hair!
	mask_hide_top_hair = (hat_style == &"full_helm")
	_apply_masks()


func _apply_weapon_style() -> void:
	match weapon_style:
		&"greatsword":
			_weapon_poly.polygon = PackedVector2Array([
				Vector2(-2, 4), Vector2(2, 4), Vector2(3, -4), Vector2(6, -4),
				Vector2(6, -7), Vector2(3, -7), Vector2(4, -36), Vector2(0, -44),
				Vector2(-4, -36), Vector2(-3, -7), Vector2(-6, -7), Vector2(-6, -4), Vector2(-3, -4),
			])
			_weapon_poly.color = Color(0.78, 0.84, 0.92, 1.0)
		&"bow":
			_weapon_poly.polygon = PackedVector2Array([
				Vector2(0, -22), Vector2(8, -14), Vector2(10, 0), Vector2(8, 14),
				Vector2(0, 22), Vector2(-2, 20), Vector2(5, 12), Vector2(7, 0),
				Vector2(5, -12), Vector2(-2, -20),
			])
			_weapon_poly.color = Color(0.68, 0.48, 0.28, 1.0)
		&"staff":
			_weapon_poly.polygon = PackedVector2Array([
				Vector2(-2, 12), Vector2(2, 12), Vector2(2, -26), Vector2(7, -32),
				Vector2(0, -39), Vector2(-7, -32), Vector2(-2, -26),
			])
			_weapon_poly.color = Color(0.45, 0.72, 0.98, 1.0)
		_: # &"sword"
			_weapon_poly.polygon = PackedVector2Array([
				Vector2(-1.5, 4), Vector2(1.5, 4), Vector2(2, -3), Vector2(5, -3),
				Vector2(5, -5.5), Vector2(2, -5.5), Vector2(2.5, -24), Vector2(0, -30),
				Vector2(-2.5, -24), Vector2(-2, -5.5), Vector2(-5, -5.5), Vector2(-5, -3), Vector2(-2, -3),
			])
			_weapon_poly.color = Color(0.86, 0.9, 0.96, 1.0)


func _apply_mount_state() -> void:
	_mount_back.visible = mounted
	_mount_front.visible = mounted
	_skeleton.position = Vector2(0.0, -14.0) if mounted else Vector2.ZERO
	if mounted:
		play_pose(&"mount_sit")
	elif _current_pose == &"mount_sit":
		play_pose(&"idle")


func _apply_shader_params() -> void:
	for node: Node2D in [_hair_front_part, _hair_back_part]:
		if node.material is ShaderMaterial:
			(node.material as ShaderMaterial).set_shader_parameter(&"hue_shift", hair_hue_shift)


func flash(color := Color.WHITE, duration := 0.16) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, duration)


func get_weapon_socket_local_position() -> Vector2:
	return to_local(_weapon_socket.global_position)


func get_feet_y_local() -> float:
	# Verify lowest foot bone tip relative to FeetOrigin (0, 0).
	var back_foot: Node2D = %FootBackTip
	var front_foot: Node2D = %FootFrontTip
	return maxf(to_local(back_foot.global_position).y, to_local(front_foot.global_position).y)


func _draw() -> void:
	if not show_debug_anchors:
		return
	# Ground line & FeetOrigin (0,0) crosshair
	draw_line(Vector2(-40, 0), Vector2(40, 0), Color(0.3, 1.0, 0.5, 0.8), 1.5)
	_draw_cross(Vector2.ZERO, Color(0.2, 1.0, 0.4), 5.0)
	# Draw key bone/socket anchors
	for pair: Array in [
		[_hips, Color(1.0, 0.85, 0.2)],
		[_head_bone, Color(0.3, 0.8, 1.0)],
		[_weapon_socket, Color(1.0, 0.35, 0.35)],
	]:
		var n: Node2D = pair[0]
		if n:
			_draw_cross(to_local(n.global_position), pair[1], 4.0)


func _draw_cross(p: Vector2, col: Color, r: float) -> void:
	draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), col, 1.5)
	draw_line(p + Vector2(0, -r), p + Vector2(0, r), col, 1.5)
