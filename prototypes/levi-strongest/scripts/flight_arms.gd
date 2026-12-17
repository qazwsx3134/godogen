extends SkeletonModifier3D

var actor: Node3D

func _process_modification() -> void:
	var rig := get_skeleton()
	for side: String in ["Left", "Right"]:
		_close_grip(rig, side)
	if not actor.anim.current_animation in [&"fly", &"glide", &"slash"]:
		return
	var spread := 1.0
	if actor.anim.current_animation == &"fly":
		spread = smoothstep(0.0, 0.35, actor.anim.current_animation_position)
	for side: String in ["Left", "Right"]:
		# Lift each knee forward and fold the shin back under the body.
		var forward := actor.global_basis.z.slide(Vector3.UP).normalized()
		var knee_lift := 0.85 if side == "Left" else 0.58
		for segment: String in ["UpLeg", "Leg"]:
			var bone := rig.find_bone("mixamorig_" + side + segment)
			var child := rig.find_bone("mixamorig_" + side + ("Leg" if segment == "UpLeg" else "Foot"))
			var pose := rig.get_bone_global_pose(bone)
			var current := (rig.get_bone_global_pose(child).origin - pose.origin).normalized()
			var direction := forward * knee_lift + Vector3.DOWN * 0.55 if segment == "UpLeg" else -forward + Vector3.DOWN * 0.25
			var target := (rig.global_basis.inverse() * direction).normalized()
			pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(current, target), spread)) * pose.basis
			rig.set_bone_global_pose(bone, pose)
		if actor.anim.current_animation == &"slash":
			continue
		var axis := actor.global_basis.x.normalized() * (1.0 if side == "Left" else -1.0)
		var target := (rig.global_basis.inverse() * axis).normalized()
		for segment: String in ["Arm", "ForeArm"]:
			var bone := rig.find_bone("mixamorig_" + side + segment)
			var pose := rig.get_bone_global_pose(bone)
			var align := Quaternion(pose.basis.y.normalized(), target)
			pose.basis = Basis(Quaternion.IDENTITY.slerp(align, spread)) * pose.basis
			rig.set_bone_global_pose(bone, pose)

# This rig skins the fingers to one shared index chain on each hand.
func _close_grip(rig: Skeleton3D, side: String) -> void:
	var prefix := "mixamorig_" + side + "Hand"
	var palm := rig.get_bone_global_pose(rig.find_bone(prefix)).basis
	for joint in 3:
		var bone := rig.find_bone(prefix + "Index" + str(joint + 1))
		var pose := rig.get_bone_global_pose(bone)
		var angle := deg_to_rad(55.0 + 53.0 * joint)
		var target := (palm * Vector3(0, cos(angle), sin(angle))).normalized()
		pose.basis = Basis(Quaternion(pose.basis.y.normalized(), target)) * pose.basis
		rig.set_bone_global_pose(bone, pose)
