extends RefCounted
## Read-only checks for skeletal clips, used by anim_inspector3d.tscn and usable from tests:
##   const AnimCheck = preload("res://addons/proto_kit/anim_check3d.gd")
##   var r := AnimCheck.report(player, skeleton, model_root, &"run", 1.0)
##   r.pops      -> [{t, bone, deg}] one-frame bone turns over POP_DEGREES, biggest first
##   r.lowest    -> {t, y} lowest foot/toe joint (metres, model space x scale)
##   r.hips_path -> PackedVector3Array, one point per frame (root motion)
## Positions come from the bone poses themselves, so they are right without waiting for a drawn frame.
## The player is left on `clip` at its end; seek it again afterwards.

const POP_DEGREES := 30.0  ## a single-frame bone turn above this is listed as a possible pop
const GAP_DEGREES := 5.0  ## two chained clips whose joint poses differ more than this jump at the seam


## Position of `bone` in the space of `top`'s parent: bone poses, then every node from the skeleton up to `top`.
## Works on nodes outside the tree.
static func bone_position(sk: Skeleton3D, bone: int, top: Node) -> Vector3:
	var t := Transform3D()
	while bone >= 0:
		t = sk.get_bone_pose(bone) * t
		bone = sk.get_bone_parent(bone)
	var node: Node = sk
	while node != null:
		if node is Node3D:
			t = (node as Node3D).transform * t
		if node == top:
			break
		node = node.get_parent()
	return t.origin


## The bone that carries root motion: the first position track's bone, else the first bone with no parent.
static func root_bone(sk: Skeleton3D, anim: Animation) -> int:
	if anim != null:
		for i in anim.get_track_count():
			if anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var b := sk.find_bone(anim.track_get_path(i).get_concatenated_subnames())
				if b >= 0:
					return b
	for b in sk.get_bone_count():
		if sk.get_bone_parent(b) < 0:
			return b
	return -1


## Feet and toes by name (Mixamo, Kenney, Rigify and most rigs say "foot" or "toe").
static func foot_bones(sk: Skeleton3D) -> Array[int]:
	var out: Array[int] = []
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b).to_lower()
		if "foot" in n or "toe" in n:
			out.append(b)
	return out


## The clip's sample spacing: the smallest gap between two keys of any track with several keys (1/30 if none).
static func frame_step(anim: Animation) -> float:
	var step := INF
	for i in anim.get_track_count():
		for k in range(1, anim.track_get_key_count(i)):
			var d := anim.track_get_key_time(i, k) - anim.track_get_key_time(i, k - 1)
			if d > 0.0001:
				step = minf(step, d)
	return clampf(step, 1.0 / 120.0, 0.1) if step < INF else 1.0 / 30.0


static func pose_of(sk: Skeleton3D) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for b in sk.get_bone_count():
		out.append(sk.get_bone_pose_rotation(b))
	return out


## The bone that turns most between two poses: {bone, deg}.
static func pose_gap(a: Array[Quaternion], b: Array[Quaternion]) -> Dictionary:
	var gap := {"bone": -1, "deg": 0.0}
	for i in mini(a.size(), b.size()):
		var deg := rad_to_deg(a[i].angle_to(b[i]))
		if deg > gap.deg:
			gap = {"bone": i, "deg": deg}
	return gap


## Samples `clip` once per frame step. `scale` turns model units into metres (a 1.6 cm FBX shown at x100).
static func report(player: AnimationPlayer, sk: Skeleton3D, top: Node, clip: StringName, scale: float) -> Dictionary:
	var anim := player.get_animation(clip)
	var step := frame_step(anim)
	var n := int(ceil(anim.length / step - 0.001))
	var hips := root_bone(sk, anim)
	var feet := foot_bones(sk)
	var path := PackedVector3Array()
	var pops: Array[Dictionary] = []
	var lowest := {"t": 0.0, "y": INF}
	var prev: Array[Quaternion] = []
	player.play(clip)
	for i in n + 1:
		var t := minf(i * step, anim.length)
		player.seek(t, true)
		var pose := pose_of(sk)
		if hips >= 0:
			path.append(bone_position(sk, hips, top) * scale)
		for f in feet:
			var y := bone_position(sk, f, top).y * scale
			if y < lowest.y:
				lowest = {"t": t, "y": y}
		if not prev.is_empty():
			var g := pose_gap(prev, pose)
			if g.deg > POP_DEGREES:
				pops.append({"t": t, "bone": sk.get_bone_name(g.bone), "deg": g.deg})
		prev = pose
	pops.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.deg > y.deg)
	return {"step": step, "length": anim.length, "hips": hips, "hips_path": path, "pops": pops, "lowest": lowest}


## A copy of `anim` that drives `sk`: every bone track is pointed at `skeleton_path` (relative to the target
## player's root node); tracks for bones `sk` lacks and non-bone tracks are dropped. `ok` is false when any bone
## track had nowhere to go, or there were none (the clip belongs to a different rig).
static func remap_clip(anim: Animation, skeleton_path: String, sk: Skeleton3D) -> Dictionary:
	var out := anim.duplicate() as Animation
	var bone_tracks := 0
	var missing := 0
	for i in range(out.get_track_count() - 1, -1, -1):
		var path := out.track_get_path(i)
		if path.get_subname_count() == 0:
			out.remove_track(i)
			continue
		bone_tracks += 1
		var bone := path.get_concatenated_subnames()
		if sk.find_bone(bone) < 0:
			missing += 1
			out.remove_track(i)
		else:
			out.track_set_path(i, NodePath(skeleton_path + ":" + bone))
	return {"ok": bone_tracks > 0 and missing == 0, "anim": out}
