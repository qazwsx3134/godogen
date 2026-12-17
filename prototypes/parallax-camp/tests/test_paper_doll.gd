extends SceneTree
## L1/L2 test for the modernized Godot 4.7 Skeleton2D PaperDollRig and PaperDollLab.

const RIG_SCENE := preload("res://scenes/paper_doll_rig.tscn")
const LAB_SCENE := preload("res://scenes/paper_doll_lab.tscn")
var _failures := 0


func _init() -> void:
	call_deferred(&"_run")


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + msg)


func _run() -> void:
	await _test_rig_invariants()
	await _test_lab_scene()
	if _failures > 0:
		push_error("PAPER DOLL L1/L2 FAILED: %d" % _failures)
		quit(1)
		return
	print("PAPER DOLL L1/L2 PASSED")
	quit(0)


func _test_rig_invariants() -> void:
	var rig: Node2D = RIG_SCENE.instantiate()
	root.add_child(rig)
	await process_frame

	# 1. FeetOrigin (0, 0) stays pinned across head-to-body proportions (2.2 -> 3.4)
	for ratio: float in [2.2, 2.6, 3.4]:
		rig.head_ratio = ratio
		var fy: float = rig.get_feet_y_local()
		_expect(absf(fy) <= 2.5, "Feet should stay pinned near y=0 at ratio %.2f, got %.2f" % [ratio, fy])

	# 2. Declarative MaskTags (vslot modernized rules)
	rig.hat_style = &"headband"
	_expect(not rig.mask_hide_top_hair, "Headband must NOT hide top hair")
	_expect(rig.get_node("%HairFrontPart").visible, "HairFrontPart must remain visible with headband")

	rig.hat_style = &"full_helm"
	_expect(rig.mask_hide_top_hair, "Full helm must trigger HIDE_TOP_HAIR")
	_expect(not rig.get_node("%HairFrontPart").visible, "HairFrontPart must hide under full helm")
	rig.hat_style = &"none"
	_expect(rig.get_node("%HairFrontPart").visible, "HairFrontPart must restore when hat removed")

	rig.mask_overall = true
	_expect(rig.get_node("%OverallPart").visible and not rig.get_node("%ShirtPart").visible, "EXCLUSIVE_OVERALL should hide shirt & show overall")
	_expect(not rig.get_node("%PantsFrontPart").visible, "EXCLUSIVE_OVERALL should hide pants")
	rig.mask_overall = false
	_expect(rig.get_node("%ShirtPart").visible and not rig.get_node("%OverallPart").visible, "Removing overall should restore shirt")

	rig.mask_back_facing = true
	_expect(not rig.get_node("%FacePart").visible, "BACK_FACING must hide FacePart")
	rig.mask_back_facing = false

	rig.mask_full_cover = true
	_expect(rig.get_node("%FullCoverPart").visible and not rig.get_node("%ShirtPart").visible, "FULL_COVER must hide base clothes")
	rig.mask_full_cover = false

	# 3. Horizontal flip symmetry (scale.x = -1 zero weapon-socket drift)
	rig.facing_left = false
	var ws_right: Vector2 = rig.get_weapon_socket_local_position()
	rig.facing_left = true
	var ws_left: Vector2 = rig.get_weapon_socket_local_position()
	_expect(absf(ws_right.x + ws_left.x) < 0.05, "WeaponSocket X must mirror cleanly: R=%s L=%s" % [ws_right, ws_left])
	_expect(absf(ws_right.y - ws_left.y) < 0.05, "WeaponSocket Y must stay identical on flip: R=%s L=%s" % [ws_right, ws_left])

	# 4. Mount sandwich Z-order & forced sit pose
	rig.mounted = true
	_expect(rig.get_node("%MountBack").visible and rig.get_node("%MountFront").visible, "Mount sandwich layers must show")
	_expect(rig.get_node("%MountBack").z_index < rig.get_node("%TorsoBone").z_index, "MountBack must draw behind Torso")
	_expect(rig.get_node("%MountFront").z_index > rig.get_node("%TorsoBone").z_index, "MountFront must draw in front of Torso")
	_expect(rig.get_node("%Anim").current_animation == &"mount_sit", "Mounted rig must force mount_sit pose")
	rig.mounted = false

	# 5. Shader HSV tinting & stride-synced run
	rig.hair_hue_shift = 0.25
	var mat: ShaderMaterial = rig.get_node("%HairFrontPart").material
	_expect(absf(float(mat.get_shader_parameter(&"hue_shift")) - 0.25) < 0.001, "Shader hue_shift must update")
	rig.advance_run_distance(22.0)
	_expect(rig.get_node("%Anim").assigned_animation == &"run", "advance_run_distance should assign run clip")
	_expect(rig.get_node("%Anim").current_animation_position > 0.15, "advance_run_distance should seek proportional to displacement")

	rig.queue_free()
	await process_frame


func _test_lab_scene() -> void:
	var lab: Control = LAB_SCENE.instantiate()
	root.add_child(lab)
	await process_frame
	_expect(lab.get_node("%Rig") != null, "Lab must instance %Rig")
	_expect(lab.get_node("%PoseOption").item_count == 12, "Lab should list all 12 core poses")
	var wz: Node2D = lab.get_node("%WzPreview")
	_expect(wz != null, "Lab must instance %WzPreview")
	if wz.available:
		_expect(wz.get_resolved_part_count() >= 6, "WZ283 stand1/0 should resolve >= 6 sprite parts, got %d" % wz.get_resolved_part_count())
		var anchors: Dictionary = wz.get_anchors()
		for k: String in ["neck", "brow", "navel", "hand"]:
			_expect(anchors.has(k), "WZ283 anchor chain must resolve '%s'" % k)
		wz.set_pose("swingO1/2")
		_expect(wz.get_resolved_part_count() >= 6, "WZ283 swingO1/2 should resolve >= 6 parts")
		wz.set_pose("ladder/0")
		_expect(wz.get_resolved_part_count() >= 2, "WZ283 ladder/0 should resolve back pose")
	lab.queue_free()
	await process_frame
