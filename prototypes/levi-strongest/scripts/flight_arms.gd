extends SkeletonModifier3D

const AIR_TILT_BACK := deg_to_rad(10.0)

var actor: Node3D
var _last_clip := &""
var _revision := -1
var _last_pose: Array[Quaternion] = []
var _start_pose: Array[Quaternion] = []
var _last_root := Vector3.ZERO
var _start_root := Vector3.ZERO
var _blend_start := 0.0

func _process_modification() -> void:
	var rig := get_skeleton()
	for side: String in ["Left", "Right"]:
		_close_grip(rig, side)
	var clip: StringName = actor.anim.assigned_animation
	var attacking := clip in [&"slash_left", &"slash_right"]
	var running: bool = clip == &"glide" or actor.AIR_KEYS.has(clip)
	if not attacking and not running and clip != &"fly":
		_last_pose.clear()
		_start_pose.clear()
		if clip in [&"land", &"kick"]:
			actor.pose_keys.apply(rig, clip, actor.pose_stamp(clip, actor.anim.current_animation_position))
		return
	var t: float = actor.anim.current_animation_position
	if attacking and actor.pose_keys.is_posed(clip):
		_key_poses(rig, clip, t)
	else:
		_shape(rig, clip, t)
	if running:
		var forward := actor.global_basis.z.slide(Vector3.UP).normalized()
		var left := Vector3.UP.cross(forward)
		var local := rig.global_basis.inverse()
		if actor._state == &"fly":
			_sway(rig, actor.swing_time, local, forward, left)
		elif actor.AIR_KEYS.has(clip) and actor.preview_sway:
			_sway(rig, t, local, forward, left)
	if actor._state == &"fly":
		_blend_flight(rig, clip, actor.swing_time if running else t)


## An authored slash moves straight between the author's whole poses on one smooth curve. The procedural swing
## only supplies those poses: left running underneath, it drags the arm off the path between two keys.
## The legs keep their own stride unless a leg joint is keyed.
func _key_poses(rig: Skeleton3D, clip: StringName, t: float) -> void:
	var hips: int = actor.hips_index
	var rest := _whole(rig)
	var times: Array[int] = actor.pose_keys.key_times(clip)
	var ms := t * 1000.0
	var at := 0
	while at < times.size() - 2 and ms >= times[at + 1]:
		at += 1
	# ponytail: shapes up to four key poses every frame; cache them per swing if a phone profile shows it.
	var poses := []
	var roots: Array[Vector3] = []
	var stamps: Array[float] = []
	for i: int in [at - 1, at, at + 1, at + 2]:
		var key := clampi(i, 0, times.size() - 1)
		_restore(rig, rest)
		_shape(rig, clip, times[key] / 1000.0)
		poses.append(_rotations(rig))
		roots.append(rig.get_bone_pose_position(hips))
		stamps.append(float(times[key]))
	_restore(rig, rest)
	_shape(rig, clip, t)  # last, so the legs and air_stride belong to this moment
	var span := stamps[2] - stamps[1]
	var weight := clampf((ms - stamps[1]) / span, 0.0, 1.0)
	# An end key has no neighbour: hold it for one span, so the swing eases out of it and into it.
	var before := stamps[0] - stamps[1] if at > 0 else -span
	var after := stamps[3] - stamps[1] if at < times.size() - 2 else span * 2.0
	var legs_keyed := _legs_keyed(clip)
	for i: Variant in rig.get_bone_count():
		if legs_keyed or not _is_leg(rig.get_bone_name(i)):
			rig.set_bone_pose_rotation(i, poses[1][i].spherical_cubic_interpolate_in_time(
				poses[2][i], poses[0][i], poses[3][i], weight, span, before, after))
	rig.set_bone_pose_position(hips, roots[1].cubic_interpolate_in_time(roots[2], roots[0], roots[3], weight, span, before, after))


func _legs_keyed(clip: String) -> bool:
	return actor.pose_keys.tracks[clip].keys().any(_is_leg)


func _is_leg(bone: String) -> bool:
	return bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe")


func _rotations(rig: Skeleton3D) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for i: Variant in rig.get_bone_count():
		out.append(rig.get_bone_pose_rotation(i).normalized())
	return out


func _whole(rig: Skeleton3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: Variant in rig.get_bone_count():
		out.append(rig.get_bone_pose(i))
	return out


# Whole transforms: every global-pose write leaves a trace of scale that would build up over the passes.
func _restore(rig: Skeleton3D, rest: Array[Transform3D]) -> void:
	for i: int in rest.size():
		rig.set_bone_pose(i, rest[i])


## The shown moment of a posed slash as key values per joint, so the editor can turn it into a key pose.
## Legs are left out while they follow their own stride.
func held_offsets(clip: String, stamp: int) -> Dictionary:
	var rig := get_skeleton()
	var hips: int = actor.hips_index
	var rest := _whole(rig)
	_shape(rig, clip, stamp / 1000.0)
	var shaped := _rotations(rig)
	var root := rig.get_bone_pose_position(hips)
	_restore(rig, rest)
	_key_poses(rig, clip, stamp / 1000.0)
	var out := {}
	for joint: String in actor.pose_keys.JOINTS:
		if _is_leg(joint) and not _legs_keyed(clip):
			continue
		var value: Vector3 = actor.pose_keys.sample(clip, joint, stamp)
		if joint == "Offset":
			var moved := rig.get_bone_pose_position(hips) - root
			value += rig.global_basis.orthonormalized().inverse() * (rig.global_basis * moved) * 100.0
		else:
			var i := rig.find_bone("mixamorig_" + joint)
			var base := shaped[i] * Quaternion.from_euler(value * PI / 180.0).inverse()
			value = (base.inverse() * rig.get_bone_pose_rotation(i)).normalized().get_euler() * 180.0 / PI
		out[joint] = value.snappedf(0.01)
	_restore(rig, rest)
	return out


func _shape(rig: Skeleton3D, clip: StringName, t: float) -> void:
	var attacking := clip in [&"slash_left", &"slash_right"]
	var running: bool = clip == &"glide" or actor.AIR_KEYS.has(clip)
	var weight := smoothstep(0.0, 0.22, t) if clip == &"fly" else 1.0
	var progress: float = t / actor.anim.current_animation_length
	var phase := progress if attacking else 0.0
	var load_up := 1.0 - smoothstep(0.18, 0.39, progress) if clip == &"fly" else 0.0
	var crouch := smoothstep(0.0, 0.18, progress)
	var extend := 1.0 - smoothstep(0.42, 0.93, progress) if clip == &"fly" else 0.0
	var strike_side := "Left" if clip == &"slash_left" else "Right"
	var windup := smoothstep(0.0, 0.23, phase)
	var cut := smoothstep(0.23, 0.56, phase)
	var recover := smoothstep(0.57, 1.0, phase)
	var effort := windup - recover
	var follow := cut - recover
	# Positive stride leads with the left knee and the right arm. The pelvis
	# reverses before the hands and returns to the start of the running loop.
	var mirror := -1.0 if strike_side == "Left" else 1.0
	var step_pose: Vector2 = actor.stride_pose(clip, progress) if running else Vector2.RIGHT
	var stride := step_pose.x
	var swing := step_pose.y
	var drive := smoothstep(0.14, 0.47, phase)
	var release := smoothstep(0.58, 1.0, phase)
	if attacking:
		var load_turn := smoothstep(0.0, 0.17, phase)
		stride = lerpf(actor.slash_entry.x, -mirror * 0.84, load_turn)
		swing = actor.slash_entry.y * (1.0 - load_turn)
		stride = lerpf(stride, mirror, drive)
		var exit_pose: Vector2 = actor.stride_pose(&"glide", 0.0)
		stride = lerpf(stride, exit_pose.x, release)
		swing = lerpf(swing, exit_pose.y, release)
	actor.air_stride = Vector2(stride, swing)
	var airborne := 1.0 - extend
	var hip_turn := -10.0 * stride * airborne + mirror * (-15.0 * windup + 37.0 * drive - 22.0 * release)
	var bank := mirror * (7.0 * effort - 16.0 * follow)
	# Horizontal travel frame keeps the body angle independent of camera and cable pitch.
	var forward := actor.global_basis.z.slide(Vector3.UP).normalized()
	var left := Vector3.UP.cross(forward)
	var local := rig.global_basis.inverse()
	var hips: int = actor.hips_index
	var body := rig.get_bone_global_pose(hips)
	var up := rig.get_bone_global_pose(rig.find_bone("mixamorig_Head")).origin - body.origin
	var lean := (local * (Vector3.UP + forward * (0.76 + 0.12 * effort + 0.49 * load_up - 0.61 * extend))).normalized()
	var tilt := Quaternion(up.normalized(), lean)
	body.basis = Basis(Quaternion.IDENTITY.slerp(tilt, weight)) * body.basis
	body.basis = Basis(lean, deg_to_rad(hip_turn)) * body.basis
	body.basis = Basis((local * forward).normalized(), deg_to_rad(bank - 4.0 * stride * airborne)) * body.basis
	body.origin += local * (left * (mirror * (0.05 * effort - 0.11 * follow)) - Vector3.UP * 0.065 * effort)
	rig.set_bone_global_pose(hips, body)
	# Mirror both the rib cage and the active arm; the other hand guards the hip.
	var spine := rig.find_bone("mixamorig_Spine1")
	var chest := rig.get_bone_global_pose(spine)
	var twist := 17.0 * stride * airborne + mirror * (-13.0 * effort + 31.0 * follow)
	chest.basis = Basis(lean, deg_to_rad(twist)) * chest.basis
	rig.set_bone_global_pose(spine, chest)
	# Pitch around the harness after banking. Leave grounded push-off untouched.
	body.basis = Basis((local * left).normalized(), -AIR_TILT_BACK * airborne) * body.basis
	rig.set_bone_global_pose(hips, body)
	for side: String in ["Left", "Right"]:
		var prefix := "mixamorig_" + side
		var outward := left if side == "Left" else -left
		var sign_side := 1.0 if side == "Left" else -1.0
		var step := stride * sign_side
		var knee_angle := deg_to_rad(21.0 + 56.0 * step)
		var shin_angle := deg_to_rad(-62.0 + 17.0 * step + 24.0 * sign_side * swing)
		var spread := outward * (0.08 + 0.24 * effort)
		var thigh := forward * sin(knee_angle) + Vector3.DOWN * cos(knee_angle) + spread
		var shin := forward * sin(shin_angle) + Vector3.DOWN * cos(shin_angle) + spread * 0.48
		thigh = thigh.lerp(Vector3.DOWN - forward * 0.08, extend)
		shin = shin.lerp(Vector3.DOWN - forward * 0.24, extend)
		thigh = thigh.lerp(forward * 0.96 + Vector3.DOWN * (0.64 - 0.36 * crouch), load_up)
		shin = shin.lerp(-forward * 0.93 + Vector3.DOWN * (0.91 - 0.40 * crouch), load_up)
		_aim(rig, prefix, "UpLeg", "Leg", local * thigh, 1.0)
		_aim(rig, prefix, "Leg", "Foot", local * shin, 1.0)
		var toe := forward * (0.54 + 0.36 * step) + Vector3.DOWN * (0.88 - 0.30 * step)
		_aim(rig, prefix, "Foot", "ToeBase", local * toe.lerp(forward + Vector3.DOWN * 0.42, extend), 1.0)
		var pump := (step - 0.36 * sign_side * swing) * airborne * (1.0 - effort)
		var rest_upper := outward * 0.48 + Vector3.DOWN * 0.78 - forward * (0.37 + pump * 0.70)
		var rest_lower := outward * 0.12 + Vector3.DOWN * (0.76 + pump * 0.27) + forward * (0.42 - pump * 0.55)
		var upper := rest_upper - forward * 0.50 * load_up
		var lower := rest_lower
		var rest_blade := outward * 0.80 - forward * 0.65
		var blade := rest_blade
		if not attacking or side != strike_side:
			upper += (outward * 0.24 - forward * 0.36) * effort
			lower += (outward * 0.18 - forward * 0.44) * effort
		else:
			upper = upper.lerp(outward + Vector3.UP * 0.42 - forward * 0.16, windup)
			lower = lower.lerp(Vector3.UP * 0.95 + forward * 0.45, windup)
			upper = upper.lerp(forward + Vector3.DOWN * 0.52 - outward * 0.27, cut)
			lower = lower.lerp(forward * 0.52 - outward * 0.78 + Vector3.DOWN * 0.57, cut)
			upper = upper.lerp(rest_upper, recover)
			lower = lower.lerp(rest_lower, recover)
			# The cutting hand travels outside the face before crossing at chest height.
			var reach := sin(PI * cut)
			upper += (forward * 0.75 + outward * 0.45) * reach
			lower += forward * 0.65 * reach
			blade = rest_blade.lerp(outward + Vector3.UP * 0.52, windup)
			blade = blade.lerp(forward + Vector3.DOWN * 0.6, cut)
			blade = blade.lerp(rest_blade, recover)
		_aim(rig, prefix, "Arm", "ForeArm", local * upper, weight)
		_aim(rig, prefix, "ForeArm", "Hand", local * lower, weight)
		# Both grips run along hand-local X. Keep the wrist aligned with its forearm.
		var hand := rig.find_bone(prefix + "Hand")
		var pose := rig.get_bone_global_pose(hand)
		var y := (local * lower).normalized()
		var x := (local * blade).slide(y).normalized()
		var target := Basis(x, y, x.cross(y))
		pose.basis = pose.basis.orthonormalized().slerp(target, weight)
		rig.set_bone_global_pose(hand, pose)
	if clip == &"fly" and progress < 0.4:
		# Keep the lowest toe on the floor through the push. Release it at full extension.
		var low := INF
		for side: Variant in ["Left", "Right"]:
			var toe := rig.find_bone("mixamorig_" + side + "Toe_End")
			var point := rig.global_transform * rig.get_bone_global_pose(toe).origin
			low = minf(low, point.y - actor.global_position.y)
		body = rig.get_bone_global_pose(hips)
		body.origin += local * Vector3.UP * (0.018 - low) * (1.0 - smoothstep(0.33, 0.4, progress))
		rig.set_bone_global_pose(hips, body)

	actor.pose_keys.apply(rig, "glide" if running else clip, actor.pose_stamp(clip, t))


func _sway(rig: Skeleton3D, seconds: float, local: Basis, forward: Vector3, left: Vector3) -> void:
	# Rotate about the harness with a delayed response in the feet.
	var cycle := TAU * seconds / 1.4
	var sway := sin(cycle) * float(actor.sway_strength)
	var lift := sin(2.0 * cycle) * float(actor.sway_strength)
	var hips: int = actor.hips_index
	var body := rig.get_bone_global_pose(hips)
	body.origin += local * (left * (0.075 * sway) + Vector3.UP * (0.045 * lift))
	body.basis = Basis((local * forward).normalized(), deg_to_rad(5.5 * sway)) * body.basis
	body.basis = Basis((local * left).normalized(), deg_to_rad(3.0 * lift)) * body.basis
	rig.set_bone_global_pose(hips, body)
	for side: Variant in ["Left", "Right"]:
		var index := rig.find_bone("mixamorig_" + side + "UpLeg")
		var leg := rig.get_bone_global_pose(index)
		var lag := (0.8 * sway - 0.25 * lift) * (1.0 if side == "Left" else -1.0)
		leg.basis = Basis((local * left).normalized(), deg_to_rad(4.0 * lag)) * leg.basis
		rig.set_bone_global_pose(index, leg)


# Blend the complete evaluated skeleton, including the author's per-bone keys.
# Sampling intermediate timeline beats would bring unrelated poses into a random cast.
func _blend_flight(rig: Skeleton3D, clip: StringName, clock: float) -> void:
	var hips: int = actor.hips_index
	if clip != _last_clip or (clip == &"glide" and _revision != actor.pose_revision):
		_start_pose = _last_pose.duplicate()
		_start_root = _last_root
		_blend_start = clock
		_revision = actor.pose_revision
		_last_clip = clip
	var duration := 0.18 if clip == &"glide" else 0.065
	var blend := smoothstep(0.0, duration, clock - _blend_start)
	_last_pose.resize(rig.get_bone_count())
	var mixing := not _start_pose.is_empty() and blend < 1.0
	for i: Variant in rig.get_bone_count():
		var q := rig.get_bone_pose_rotation(i)
		if mixing:
			q = _start_pose[i].slerp(q, blend)
			rig.set_bone_pose_rotation(i, q)
		_last_pose[i] = q
	_last_root = rig.get_bone_pose_position(hips)
	if mixing:
		_last_root = _start_root.lerp(_last_root, blend)
		rig.set_bone_pose_position(hips, _last_root)


func _aim(rig: Skeleton3D, prefix: String, segment: String, child: String, direction: Vector3, weight: float) -> void:
	var bone := rig.find_bone(prefix + segment)
	var pose := rig.get_bone_global_pose(bone)
	var axis := rig.get_bone_global_pose(rig.find_bone(prefix + child)).origin - pose.origin
	var turn := Quaternion(axis.normalized(), direction.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * pose.basis
	rig.set_bone_global_pose(bone, pose)


# This rig skins the fingers to one shared index chain on each hand.
func _close_grip(rig: Skeleton3D, side: String) -> void:
	var prefix := "mixamorig_" + side + "Hand"
	var palm := rig.get_bone_global_pose(rig.find_bone(prefix)).basis
	for joint: int in 3:
		var bone := rig.find_bone(prefix + "Index" + str(joint + 1))
		var pose := rig.get_bone_global_pose(bone)
		var angle := deg_to_rad(55.0 + 53.0 * joint)
		var target := (palm * Vector3(0, cos(angle), sin(angle))).normalized()
		pose.basis = Basis(Quaternion(pose.basis.y.normalized(), target)) * pose.basis
		rig.set_bone_global_pose(bone, pose)
