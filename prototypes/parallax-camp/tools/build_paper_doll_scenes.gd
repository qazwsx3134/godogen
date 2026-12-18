extends SceneTree
## Generates editable scenes/paper_doll_rig.tscn and scenes/paper_doll_lab.tscn via PackedScene.pack().
## Run once with: godot --headless --path prototypes/parallax-camp --script res://tools/build_paper_doll_scenes.gd

const RIG_PATH := "res://scenes/paper_doll_rig.tscn"
const LAB_PATH := "res://scenes/paper_doll_lab.tscn"
const RIG_SCRIPT := preload("res://scripts/paper_doll/paper_doll_rig.gd")
const WZ_SCRIPT := preload("res://scripts/paper_doll/wz283_preview.gd")
const LAB_SCRIPT := preload("res://scripts/paper_doll/paper_doll_lab.gd")
const TINT_SHADER := preload("res://shaders/paper_doll_tint.gdshader")
const THEME_RES := preload("res://scenes/fantasy_theme.tres")


func _init() -> void:
	_build_rig_scene()
	_build_lab_scene()
	print("PAPER DOLL SCENES BUILT OK")
	quit(0)


func _build_rig_scene() -> void:
	var root := Node2D.new()
	root.name = "PaperDollRig"
	root.set_script(RIG_SCRIPT)

	var visual := Node2D.new()
	visual.name = "VisualRoot"
	root.add_child(visual)
	visual.owner = root
	visual.unique_name_in_owner = true

	# MountBack sandwich layer (z = -60)
	var mount_back := Node2D.new()
	mount_back.name = "MountBack"
	mount_back.z_index = -60
	mount_back.visible = false
	visual.add_child(mount_back)
	mount_back.owner = root
	mount_back.unique_name_in_owner = true
	var mb_poly := _poly("MountRearPoly", PackedVector2Array([
		Vector2(-24, -18), Vector2(18, -18), Vector2(22, -6), Vector2(16, 0),
		Vector2(10, 0), Vector2(10, -8), Vector2(-12, -8), Vector2(-12, 0),
		Vector2(-18, 0), Vector2(-26, -8),
	]), Color(0.55, 0.36, 0.24, 1.0), mount_back, root)
	mb_poly.position = Vector2(0, 0)

	# Skeleton2D
	var skel := Skeleton2D.new()
	skel.name = "Skeleton2D"
	visual.add_child(skel)
	skel.owner = root
	skel.unique_name_in_owner = true

	var hips := _bone("Hips", Vector2(0, -18), 0.0, skel, root, true)

	# Legs (back & front)
	var leg_back := _bone("LegBackBone", Vector2(-3, 2), 0.0, hips, root, true)
	leg_back.z_index = -20
	_poly("LegBackSkin", PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(3, 14), Vector2(-3, 14)]), Color(0.84, 0.68, 0.56), leg_back, root)
	var pants_back := _node("PantsBackPart", leg_back, root, true)
	_poly("PantsBackPoly", PackedVector2Array([Vector2(-3.5, 0), Vector2(3.5, 0), Vector2(3.5, 11), Vector2(-3.5, 11)]), Color(0.24, 0.30, 0.44), pants_back, root)
	_poly("BootBackPoly", PackedVector2Array([Vector2(-3.5, 11), Vector2(4.5, 11), Vector2(5.5, 16), Vector2(-3.5, 16)]), Color(0.32, 0.20, 0.14), leg_back, root)
	var foot_back_tip := Marker2D.new()
	foot_back_tip.name = "FootBackTip"
	foot_back_tip.position = Vector2(1, 16)
	leg_back.add_child(foot_back_tip)
	foot_back_tip.owner = root
	foot_back_tip.unique_name_in_owner = true

	var leg_front := _bone("LegFrontBone", Vector2(3, 2), 0.0, hips, root, true)
	leg_front.z_index = -10
	_poly("LegFrontSkin", PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(3, 14), Vector2(-3, 14)]), Color(0.92, 0.76, 0.64), leg_front, root)
	var pants_front := _node("PantsFrontPart", leg_front, root, true)
	_poly("PantsFrontPoly", PackedVector2Array([Vector2(-3.5, 0), Vector2(3.5, 0), Vector2(3.5, 11), Vector2(-3.5, 11)]), Color(0.28, 0.36, 0.52), pants_front, root)
	_poly("BootFrontPoly", PackedVector2Array([Vector2(-3.5, 11), Vector2(5, 11), Vector2(6, 16), Vector2(-3.5, 16)]), Color(0.40, 0.25, 0.16), leg_front, root)
	var foot_front_tip := Marker2D.new()
	foot_front_tip.name = "FootFrontTip"
	foot_front_tip.position = Vector2(1, 16)
	leg_front.add_child(foot_front_tip)
	foot_front_tip.owner = root
	foot_front_tip.unique_name_in_owner = true

	# Torso
	var torso := _bone("TorsoBone", Vector2(0, 0), 0.0, hips, root, true)
	torso.z_index = 0
	_poly("TorsoSkin", PackedVector2Array([Vector2(-6, -15), Vector2(6, -15), Vector2(5, 2), Vector2(-5, 2)]), Color(0.94, 0.78, 0.66), torso, root)
	var shirt := _node("ShirtPart", torso, root, true)
	_poly("ShirtPoly", PackedVector2Array([Vector2(-7, -15), Vector2(7, -15), Vector2(6, 3), Vector2(-6, 3)]), Color(0.26, 0.58, 0.42), shirt, root)
	var overall := _node("OverallPart", torso, root, true)
	overall.visible = false
	_poly("OverallPoly", PackedVector2Array([Vector2(-7.5, -15), Vector2(7.5, -15), Vector2(9, 13), Vector2(-9, 13)]), Color(0.56, 0.24, 0.38), overall, root)

	# FullCover transformation slot (hidden by default)
	var full_cover := _node("FullCoverPart", torso, root, true)
	full_cover.visible = false
	full_cover.z_index = 45
	_poly("FullCoverPoly", PackedVector2Array([Vector2(-12, -32), Vector2(12, -32), Vector2(12, 16), Vector2(-12, 16)]), Color(0.92, 0.78, 0.28), full_cover, root)

	# Cape spring bone (z = -45)
	var cape_spring := _bone("CapeSpring", Vector2(-5, -14), 0.0, torso, root, true)
	cape_spring.z_index = -45
	_poly("CapePoly", PackedVector2Array([Vector2(0, 0), Vector2(-3, 22), Vector2(-13, 20), Vector2(-7, 2)]), Color(0.76, 0.22, 0.24), cape_spring, root)

	# Back Arm + Offhand (z = -30)
	var arm_back := _bone("ArmBackBone", Vector2(4, -13), 0.0, torso, root, true)
	arm_back.z_index = -30
	_poly("ArmBackPoly", PackedVector2Array([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(2.5, 13), Vector2(-2.5, 13)]), Color(0.84, 0.68, 0.56), arm_back, root)
	var offhand := _node("OffhandSocket", arm_back, root, true)
	offhand.position = Vector2(1, 11)
	offhand.z_index = 30

	# Head + Hair (with HSV tint shader) + Face + Hat
	var hair_mat := ShaderMaterial.new()
	hair_mat.shader = TINT_SHADER

	var head := _bone("HeadBone", Vector2(0, -16), 0.0, torso, root, true)
	head.z_index = 10
	_poly("HeadSkin", _circle_poly(9.5, Vector2(0, -9)), Color(0.96, 0.82, 0.70), head, root)

	var hair_back_spring := _bone("HairBackSpring", Vector2(-5, -10), 0.0, head, root, true)
	hair_back_spring.z_index = -40
	var hair_back_part := _node("HairBackPart", hair_back_spring, root, true)
	hair_back_part.material = hair_mat
	var hb_poly := _poly("HairBackPoly", PackedVector2Array([Vector2(-4, -4), Vector2(5, -4), Vector2(4, 14), Vector2(-8, 13)]), Color(0.32, 0.22, 0.16), hair_back_part, root)
	hb_poly.use_parent_material = true

	var face := _node("FacePart", head, root, true)
	face.z_index = 15
	_poly("EyeLeft", PackedVector2Array([Vector2(1, -10), Vector2(3, -10), Vector2(3, -7), Vector2(1, -7)]), Color(0.12, 0.14, 0.20), face, root)
	_poly("EyeRight", PackedVector2Array([Vector2(5, -10), Vector2(7, -10), Vector2(7, -7), Vector2(5, -7)]), Color(0.12, 0.14, 0.20), face, root)

	var hair_front := _node("HairFrontPart", head, root, true)
	hair_front.z_index = 20
	hair_front.material = hair_mat
	var hf_poly := _poly("HairFrontPoly", PackedVector2Array([
		Vector2(-10, -10), Vector2(-8, -19), Vector2(0, -21), Vector2(9, -18),
		Vector2(10, -11), Vector2(6, -13), Vector2(1, -11), Vector2(-5, -13),
	]), Color(0.36, 0.25, 0.18), hair_front, root)
	hf_poly.use_parent_material = true

	var hat := _node("HatPart", head, root, true)
	hat.z_index = 25
	hat.visible = false
	var helm := _poly("HatHelmPoly", PackedVector2Array([
		Vector2(-11, -10), Vector2(-10, -21), Vector2(0, -24), Vector2(10, -21),
		Vector2(11, -10), Vector2(7, -11), Vector2(-7, -11),
	]), Color(0.68, 0.72, 0.80), hat, root)
	helm.unique_name_in_owner = true
	helm.visible = false
	var band := _poly("HatBandPoly", PackedVector2Array([
		Vector2(-10, -14), Vector2(10, -14), Vector2(10, -11), Vector2(-10, -11),
	]), Color(0.86, 0.30, 0.28), hat, root)
	band.unique_name_in_owner = true
	band.visible = false

	# Front Arm + Weapon Socket (z = 40 / weapon z = 35)
	var arm_front := _bone("ArmFrontBone", Vector2(-4, -13), 0.0, torso, root, true)
	arm_front.z_index = 40
	_poly("ArmFrontPoly", PackedVector2Array([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(2.5, 13), Vector2(-2.5, 13)]), Color(0.94, 0.78, 0.66), arm_front, root)
	var weapon_socket := _node("WeaponSocket", arm_front, root, true)
	weapon_socket.position = Vector2(0, 12)
	weapon_socket.z_index = -5 # relative to arm_front (40 - 5 = 35)
	var weapon_poly := _poly("WeaponPoly", PackedVector2Array([
		Vector2(-1.5, 4), Vector2(1.5, 4), Vector2(2, -24), Vector2(0, -30), Vector2(-2, -24),
	]), Color(0.86, 0.90, 0.96), weapon_socket, root)
	weapon_poly.unique_name_in_owner = true

	# MountFront sandwich layer (z = +60)
	var mount_front := Node2D.new()
	mount_front.name = "MountFront"
	mount_front.z_index = 60
	mount_front.visible = false
	visual.add_child(mount_front)
	mount_front.owner = root
	mount_front.unique_name_in_owner = true
	_poly("MountFrontPoly", PackedVector2Array([
		Vector2(6, -24), Vector2(24, -26), Vector2(28, -16), Vector2(18, -10), Vector2(4, -12),
	]), Color(0.68, 0.46, 0.30, 1.0), mount_front, root)

	# AnimationPlayer with core action-RPG clips
	var anim := AnimationPlayer.new()
	anim.name = "Anim"
	root.add_child(anim)
	anim.owner = root
	anim.unique_name_in_owner = true
	var lib := AnimationLibrary.new()
	_populate_animations(lib)
	anim.add_animation_library(&"", lib)

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Failed to pack PaperDollRig: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, RIG_PATH)
	if err != OK:
		push_error("Failed to save %s: %d" % [RIG_PATH, err])
		quit(1)
		return
	ResourceSaver.set_uid(RIG_PATH, ResourceUID.create_id())
	root.free()


func _build_lab_scene() -> void:
	var root := Control.new()
	root.name = "PaperDollLab"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = THEME_RES
	root.set_script(LAB_SCRIPT)

	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.11, 0.14, 0.20, 1.0)
	root.add_child(bg)
	bg.owner = root

	# Center stage for the 5x magnified HD white-model rig
	var stage := Node2D.new()
	stage.name = "Stage"
	stage.position = Vector2(480, 580)
	stage.scale = Vector2(5.0, 5.0)
	root.add_child(stage)
	stage.owner = root
	stage.unique_name_in_owner = true

	var rig_scene: PackedScene = load(RIG_PATH)
	var rig_inst: Node2D = rig_scene.instantiate()
	rig_inst.name = "Rig"
	rig_inst.position = Vector2(32, 0)
	stage.add_child(rig_inst)
	rig_inst.owner = root
	rig_inst.unique_name_in_owner = true

	var wz_preview := Node2D.new()
	wz_preview.name = "WzPreview"
	wz_preview.position = Vector2(-32, 0)
	wz_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wz_preview.set_script(WZ_SCRIPT)
	stage.add_child(wz_preview)
	wz_preview.owner = root
	wz_preview.unique_name_in_owner = true

	# Right-side inspector control panel with ScrollContainer so nothing clips at any aspect ratio
	var panel := PanelContainer.new()
	panel.name = "InspectorPanel"
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -430
	panel.offset_top = 24
	panel.offset_right = -24
	panel.offset_bottom = -24
	root.add_child(panel)
	panel.owner = root
	panel.unique_name_in_owner = true

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	margin.owner = root

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	scroll.owner = root

	var vbox := VBoxContainer.new()
	vbox.name = "Controls"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)
	vbox.owner = root

	_lbl("Title", "紙娃娃研究室：WZ283 實圖 vs 白模", vbox, root, 20)
	_lbl("ModeLbl", "檢視模式 (View Mode)", vbox, root, 15)
	_opt("ViewModeOption", vbox, root)

	_lbl("WzHeader", "-- 楓之谷 WZ283 實圖控制 --", vbox, root, 15)
	_lbl("WzPoseLbl", "WZ 姿勢 (95 幀)", vbox, root, 14)
	_opt("WzPoseOption", vbox, root)
	_lbl("WzHairLbl", "WZ 髮型", vbox, root, 14)
	_opt("WzHairOption", vbox, root)
	_lbl("WzFaceLbl", "WZ 臉型", vbox, root, 14)
	_opt("WzFaceOption", vbox, root)
	_lbl("WzHatLbl", "WZ 帽子 (含 H1 壓頂髮)", vbox, root, 14)
	_opt("WzHatOption", vbox, root)
	_lbl("WzOverallLbl", "WZ 套服 (覆蓋上下衣)", vbox, root, 14)
	_opt("WzOverallOption", vbox, root)
	_lbl("WzWeaponLbl", "WZ 武器", vbox, root, 14)
	_opt("WzWeaponOption", vbox, root)

	_lbl("RigHeader", "-- Skeleton2D 現代白模控制 --", vbox, root, 15)
	_lbl("PoseLbl", "白模動作姿勢 (Animation)", vbox, root, 14)
	_opt("PoseOption", vbox, root)
	_lbl("HatLbl", "帽子與遮罩規則 (MaskTags)", vbox, root, 15)
	_opt("HatOption", vbox, root)
	_lbl("WeaponLbl", "主手武器掛點 (WeaponSocket)", vbox, root, 15)
	_opt("WeaponOption", vbox, root)

	var ratio_row := HBoxContainer.new()
	ratio_row.name = "RatioRow"
	vbox.add_child(ratio_row)
	ratio_row.owner = root
	_lbl("RatioTitle", "頭身比例", ratio_row, root, 15)
	var ratio_val := _lbl("RatioValue", "2.60 頭身", ratio_row, root, 15)
	ratio_val.unique_name_in_owner = true
	var ratio_slider := HSlider.new()
	ratio_slider.name = "RatioSlider"
	ratio_slider.min_value = 2.0
	ratio_slider.max_value = 3.8
	ratio_slider.step = 0.05
	ratio_slider.value = 2.6
	vbox.add_child(ratio_slider)
	ratio_slider.owner = root
	ratio_slider.unique_name_in_owner = true

	_lbl("HueLbl", "髮色 Shader HSV 染色", vbox, root, 15)
	var hue_slider := HSlider.new()
	hue_slider.name = "HueSlider"
	hue_slider.min_value = -0.5
	hue_slider.max_value = 0.5
	hue_slider.step = 0.02
	hue_slider.value = 0.0
	vbox.add_child(hue_slider)
	hue_slider.owner = root
	hue_slider.unique_name_in_owner = true

	_chk("OverallCheck", "穿戴套服 (EXCLUSIVE_OVERALL)", false, vbox, root)
	_chk("MountCheck", "騎乘坐騎 (MountBack + MountFront)", false, vbox, root)
	_chk("FlipCheck", "水平翻面 (scale.x = -1)", false, vbox, root)
	_chk("BackCheck", "背向動作 (BACK_FACING 藏臉)", false, vbox, root)
	_chk("AnchorCheck", "顯示骨架與腳底錨點十字線", true, vbox, root)

	var info := _lbl("InfoLabel", "FeetY: 0.0", vbox, root, 14)
	info.unique_name_in_owner = true

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Failed to pack PaperDollLab: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, LAB_PATH)
	if err != OK:
		push_error("Failed to save %s: %d" % [LAB_PATH, err])
		quit(1)
		return
	ResourceSaver.set_uid(LAB_PATH, ResourceUID.create_id())
	root.free()


func _populate_animations(lib: AnimationLibrary) -> void:
	var p_torso := "VisualRoot/Skeleton2D/Hips/TorsoBone"
	var p_head := p_torso + "/HeadBone"
	var p_arm_f := p_torso + "/ArmFrontBone"
	var p_arm_b := p_torso + "/ArmBackBone"
	var p_leg_f := "VisualRoot/Skeleton2D/Hips/LegFrontBone"
	var p_leg_b := "VisualRoot/Skeleton2D/Hips/LegBackBone"
	var p_wpn := p_arm_f + "/WeaponSocket"

	# idle (gentle breathing)
	var idle := Animation.new()
	idle.length = 1.2
	idle.loop_mode = Animation.LOOP_LINEAR
	_track(idle, p_torso + ":position", [0.0, 0.6, 1.2], [Vector2(0, 0), Vector2(0, 0.8), Vector2(0, 0)])
	_track(idle, p_arm_f + ":rotation", [0.0, 0.6, 1.2], [-0.15, -0.05, -0.15])
	_track(idle, p_arm_b + ":rotation", [0.0, 0.6, 1.2], [0.15, 0.25, 0.15])
	_track(idle, p_leg_f + ":rotation", [0.0, 1.2], [0.0, 0.0])
	_track(idle, p_leg_b + ":rotation", [0.0, 1.2], [0.0, 0.0])
	lib.add_animation(&"idle", idle)

	# run (clean symmetric stride cycle; driven by advance_run_distance)
	var run := Animation.new()
	run.length = 0.4
	run.loop_mode = Animation.LOOP_LINEAR
	_track(run, p_leg_f + ":rotation", [0.0, 0.1, 0.2, 0.3, 0.4], [0.55, 0.0, -0.55, 0.0, 0.55])
	_track(run, p_leg_b + ":rotation", [0.0, 0.1, 0.2, 0.3, 0.4], [-0.55, 0.0, 0.55, 0.0, -0.55])
	_track(run, p_arm_f + ":rotation", [0.0, 0.2, 0.4], [-0.5, 0.45, -0.5])
	_track(run, p_arm_b + ":rotation", [0.0, 0.2, 0.4], [0.5, -0.45, 0.5])
	_track(run, p_torso + ":rotation", [0.0, 0.4], [0.08, 0.08])
	lib.add_animation(&"run", run)

	# jump_up / jump_peak / jump_fall
	for spec: Array in [
		[&"jump_up", -0.35, 0.35, -0.8, 0.4],
		[&"jump_peak", -0.15, 0.15, -0.5, 0.3],
		[&"jump_fall", 0.25, -0.25, -1.1, 0.6],
	]:
		var a := Animation.new()
		a.length = 0.2
		_track(a, p_leg_f + ":rotation", [0.0], [spec[1]])
		_track(a, p_leg_b + ":rotation", [0.0], [spec[2]])
		_track(a, p_arm_f + ":rotation", [0.0], [spec[3]])
		_track(a, p_arm_b + ":rotation", [0.0], [spec[4]])
		lib.add_animation(spec[0], a)

	# swing_1, swing_2, swing_3 (combo slashes with dynamic weapon Z-flip!)
	for s_spec: Array in [
		[&"swing_1", -2.2, 1.1, 0.18],
		[&"swing_2", 1.2, -2.0, -0.14],
		[&"swing_3", -2.5, 1.5, 0.26],
	]:
		var sw := Animation.new()
		sw.length = 0.36
		_track(sw, p_arm_f + ":rotation", [0.0, 0.08, 0.16, 0.36], [s_spec[1], s_spec[1], s_spec[2], -0.15])
		_track(sw, p_torso + ":rotation", [0.0, 0.08, 0.16, 0.36], [-s_spec[3] * 0.5, -s_spec[3] * 0.5, s_spec[3], 0.0])
		_track(sw, p_wpn + ":z_index", [0.0, 0.12, 0.36], [-65, -5, -5]) # Backswing behind torso -> front slash!
		lib.add_animation(s_spec[0], sw)

	# shoot (bow) & cast (staff)
	var shoot := Animation.new()
	shoot.length = 0.36
	_track(shoot, p_arm_f + ":rotation", [0.0, 0.14, 0.36], [-1.55, -1.55, -0.2])
	_track(shoot, p_arm_b + ":rotation", [0.0, 0.14, 0.36], [-1.35, -1.7, 0.15])
	lib.add_animation(&"shoot", shoot)

	var cast := Animation.new()
	cast.length = 0.42
	_track(cast, p_arm_f + ":rotation", [0.0, 0.18, 0.42], [-2.3, -2.6, -0.15])
	_track(cast, p_head + ":rotation", [0.0, 0.18, 0.42], [-0.12, -0.18, 0.0])
	lib.add_animation(&"cast", cast)

	# mount_sit (forced sit pose inside MountBack/MountFront sandwich)
	var sit := Animation.new()
	sit.length = 0.4
	sit.loop_mode = Animation.LOOP_LINEAR
	_track(sit, p_leg_f + ":rotation", [0.0, 0.4], [-1.15, -1.15])
	_track(sit, p_leg_b + ":rotation", [0.0, 0.4], [-0.95, -0.95])
	_track(sit, p_arm_f + ":rotation", [0.0, 0.2, 0.4], [-0.55, -0.45, -0.55])
	lib.add_animation(&"mount_sit", sit)

	# downed (proper collapse animation replacing flat sprite squash)
	var downed := Animation.new()
	downed.length = 0.3
	_track(downed, "VisualRoot/Skeleton2D/Hips:rotation", [0.0, 0.3], [0.0, -1.45])
	_track(downed, "VisualRoot/Skeleton2D/Hips:position", [0.0, 0.3], [Vector2(0, -18), Vector2(0, -6)])
	lib.add_animation(&"downed", downed)


func _track(anim: Animation, path: String, times: Array, vals: Array) -> void:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(path))
	for i in times.size():
		anim.track_insert_key(idx, float(times[i]), vals[i])


func _bone(n: String, pos: Vector2, rot: float, parent: Node, owner_root: Node, unique := false) -> Bone2D:
	var b := Bone2D.new()
	b.name = n
	b.position = pos
	b.rotation = rot
	b.rest = Transform2D(rot, pos)
	b.set_autocalculate_length_and_angle(false)
	b.set_length(14.0)
	b.set_bone_angle(PI * 0.5)
	parent.add_child(b)
	b.owner = owner_root
	if unique:
		b.unique_name_in_owner = true
	return b


func _node(n: String, parent: Node, owner_root: Node, unique := false) -> Node2D:
	var x := Node2D.new()
	x.name = n
	parent.add_child(x)
	x.owner = owner_root
	if unique:
		x.unique_name_in_owner = true
	return x


func _poly(n: String, pts: PackedVector2Array, col: Color, parent: Node, owner_root: Node) -> Polygon2D:
	var p := Polygon2D.new()
	p.name = n
	p.polygon = pts
	p.color = col
	parent.add_child(p)
	p.owner = owner_root
	return p


func _circle_poly(r: float, center: Vector2, segs := 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * float(i) / float(segs)
		pts.append(center + Vector2(cos(a) * r, sin(a) * r))
	return pts


func _lbl(n: String, text: String, parent: Node, owner_root: Node, sz := 16) -> Label:
	var l := Label.new()
	l.name = n
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	parent.add_child(l)
	l.owner = owner_root
	return l


func _opt(n: String, parent: Node, owner_root: Node) -> OptionButton:
	var o := OptionButton.new()
	o.name = n
	parent.add_child(o)
	o.owner = owner_root
	o.unique_name_in_owner = true
	return o


func _chk(n: String, text: String, pressed: bool, parent: Node, owner_root: Node) -> CheckButton:
	var c := CheckButton.new()
	c.name = n
	c.text = text
	c.button_pressed = pressed
	parent.add_child(c)
	c.owner = owner_root
	c.unique_name_in_owner = true
	return c
