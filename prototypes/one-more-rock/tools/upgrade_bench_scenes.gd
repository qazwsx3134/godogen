extends SceneTree
## Authoring tool: upgrades scenes/stone.tscn and scenes/workbench.tscn with:
##   - Stone fracturing containers (%ShellShards, %InnerCore, %CrackGlowLight)
##   - New 3D gem models (StarRuby, PrismaticCore) in %Finds and %IconModels
##   - godot-vfx layered 3D rigs (%GemAura, %SkyBeam, %ImpactBurst) + %ShatterDebris
##   - Distinct celebration audio players (%RareSound, %FirstRareSound, %UniqueSound, %CraftSound)
##   - Unique-mineral Relic Crafting UI (%CraftButton, %CraftPanel) in HUD
## Preserves all existing nodes, overrides, and sub-scene instance references.

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")
const BenchSfx := preload("res://bench_sfx.gd")
const Crafting := preload("res://unique_crafting.gd")

const STONE_PATH := "res://scenes/stone.tscn"
const BENCH_PATH := "res://scenes/workbench.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ok1 := _upgrade_stone()
	var ok2 := _upgrade_workbench()
	print("upgrade_bench_scenes: ", "OK" if (ok1 and ok2) else "FAIL")
	quit(0 if (ok1 and ok2) else 1)


func _set_owner_new(node: Node, root: Node) -> void:
	node.owner = root
	if not node.scene_file_path.is_empty():
		return
	for child in node.get_children():
		_set_owner_new(child, root)


func _upgrade_stone() -> bool:
	var packed := ResourceLoader.load(STONE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		push_error("Failed to load stone.tscn")
		return false
	var root := packed.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as StaticBody3D
	root.set_script(load("res://stone_fracture.gd"))

	if root.get_node_or_null("ShellShards") == null:
		var shards := Node3D.new()
		shards.name = "ShellShards"
		shards.visible = false
		shards.unique_name_in_owner = true
		root.add_child(shards)
		_set_owner_new(shards, root)

	if root.get_node_or_null("InnerCore") == null:
		var core := Node3D.new()
		core.name = "InnerCore"
		core.visible = false
		core.unique_name_in_owner = true
		root.add_child(core)
		_set_owner_new(core, root)

	if root.get_node_or_null("CrackGlowLight") == null:
		var light := OmniLight3D.new()
		light.name = "CrackGlowLight"
		light.visible = false
		light.light_color = Color("ffe9a8")
		light.light_energy = 0.0
		light.omni_range = 2.0
		light.unique_name_in_owner = true
		root.add_child(light)
		_set_owner_new(light, root)

	var out := PackedScene.new()
	if out.pack(root) != OK:
		push_error("Failed to pack stone.tscn")
		root.free()
		return false
	var err := ResourceSaver.save(out, STONE_PATH)
	root.free()
	return err == OK


func _make_star_ruby(node_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = node_name
	group.visible = false

	var ruby_mat := StandardMaterial3D.new()
	ruby_mat.albedo_color = Color("e32b50")
	ruby_mat.metallic = 0.28
	ruby_mat.roughness = 0.14
	ruby_mat.emission_enabled = true
	ruby_mat.emission = Color("ff3b5c")
	ruby_mat.emission_energy_multiplier = 0.65

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("ffba52")
	gold_mat.metallic = 0.65
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("ff9e3d")
	gold_mat.emission_energy_multiplier = 0.35

	var overlay := Vfez.crystal_glow_material(Color("ff5874"), 1.55, false)

	# Central faceted ruby bipyramid (upper + lower 6-sided pyramids)
	var upper := CylinderMesh.new()
	upper.top_radius = 0.0
	upper.bottom_radius = 0.32
	upper.height = 0.56
	upper.radial_segments = 6
	upper.rings = 0
	var lower := CylinderMesh.new()
	lower.top_radius = 0.32
	lower.bottom_radius = 0.06
	lower.height = 0.32
	lower.radial_segments = 6
	lower.rings = 0

	var top_mesh := MeshInstance3D.new()
	top_mesh.name = "CoreUpper"
	top_mesh.mesh = upper
	top_mesh.material_override = ruby_mat
	top_mesh.material_overlay = overlay
	top_mesh.position = Vector3(0.0, 0.58, 0.0)
	group.add_child(top_mesh)

	var bot_mesh := MeshInstance3D.new()
	bot_mesh.name = "CoreLower"
	bot_mesh.mesh = lower
	bot_mesh.material_override = ruby_mat
	bot_mesh.material_overlay = overlay
	bot_mesh.position = Vector3(0.0, 0.16, 0.0)
	group.add_child(bot_mesh)

	# Three angled satellite ruby/gold shards
	var shard_specs := [
		["ShardL", Vector3(-0.26, 0.24, 0.08), Vector3(0.15, 0.2, 0.42), 0.72, ruby_mat],
		["ShardR", Vector3(0.25, 0.22, -0.06), Vector3(-0.18, -0.3, -0.45), 0.68, ruby_mat],
		["CrownGold", Vector3(0.02, 0.20, 0.22), Vector3(0.36, 0.1, -0.15), 0.55, gold_mat],
	]
	for spec in shard_specs:
		var s_mesh := CylinderMesh.new()
		s_mesh.top_radius = 0.0
		s_mesh.bottom_radius = 0.15
		s_mesh.height = 0.58
		s_mesh.radial_segments = 5
		s_mesh.rings = 0
		var mi := MeshInstance3D.new()
		mi.name = spec[0]
		mi.mesh = s_mesh
		mi.material_override = spec[4]
		mi.material_overlay = overlay
		mi.position = spec[1]
		mi.rotation = spec[2]
		mi.scale = Vector3.ONE * float(spec[3])
		group.add_child(mi)

	return group


func _make_prismatic_core(node_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = node_name
	group.visible = false

	var pearl_mat := StandardMaterial3D.new()
	pearl_mat.albedo_color = Color("f6f2ff")
	pearl_mat.metallic = 0.42
	pearl_mat.roughness = 0.08
	pearl_mat.emission_enabled = true
	pearl_mat.emission = Color("e8d8ff")
	pearl_mat.emission_energy_multiplier = 0.9

	var prism_overlay := Vfez.crystal_glow_material(Color.WHITE, 2.0, true)

	# Central celestial star-octahedron (double 8-sided pyramid)
	var upper := CylinderMesh.new()
	upper.top_radius = 0.0
	upper.bottom_radius = 0.34
	upper.height = 0.54
	upper.radial_segments = 8
	upper.rings = 0
	var lower := CylinderMesh.new()
	lower.top_radius = 0.34
	lower.bottom_radius = 0.0
	lower.height = 0.42
	lower.radial_segments = 8
	lower.rings = 0

	var u_mi := MeshInstance3D.new()
	u_mi.name = "HeartUpper"
	u_mi.mesh = upper
	u_mi.material_override = pearl_mat
	u_mi.material_overlay = prism_overlay
	u_mi.position = Vector3(0.0, 0.64, 0.0)
	group.add_child(u_mi)

	var l_mi := MeshInstance3D.new()
	l_mi.name = "HeartLower"
	l_mi.mesh = lower
	l_mi.material_override = pearl_mat
	l_mi.material_overlay = prism_overlay
	l_mi.position = Vector3(0.0, 0.19, 0.0)
	group.add_child(l_mi)

	# Four floating rainbow-tinted crown prisms orbiting the core
	var crown_colors := [Color("ff6b9e"), Color("ffd45e"), Color("55f2c4"), Color("78a6ff")]
	for idx in 4:
		var ang := float(idx) * PI * 0.5 + 0.35
		var mat := StandardMaterial3D.new()
		mat.albedo_color = crown_colors[idx]
		mat.metallic = 0.35
		mat.roughness = 0.12
		mat.emission_enabled = true
		mat.emission = crown_colors[idx]
		mat.emission_energy_multiplier = 0.8
		var spire := CylinderMesh.new()
		spire.top_radius = 0.0
		spire.bottom_radius = 0.11
		spire.height = 0.46
		spire.radial_segments = 5
		spire.rings = 0
		var mi := MeshInstance3D.new()
		mi.name = "CrownPrism%d" % idx
		mi.mesh = spire
		mi.material_override = mat
		mi.material_overlay = prism_overlay
		mi.position = Vector3(cos(ang) * 0.33, 0.34, sin(ang) * 0.33)
		mi.rotation = Vector3(sin(ang) * 0.42, -ang, -cos(ang) * 0.42)
		group.add_child(mi)

	return group


func _upgrade_workbench() -> bool:
	var packed := ResourceLoader.load(BENCH_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		push_error("Failed to load workbench.tscn")
		return false
	var root := packed.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D

	var finds := root.get_node("Finds") as Node3D
	if finds.get_node_or_null("StarRuby") == null:
		var sr := _make_star_ruby("StarRuby")
		finds.add_child(sr)
		_set_owner_new(sr, root)
	if finds.get_node_or_null("PrismaticCore") == null:
		var pc := _make_prismatic_core("PrismaticCore")
		finds.add_child(pc)
		_set_owner_new(pc, root)

	var icon_models := root.get_node("IconViewport/IconModels") as Node3D
	if icon_models.get_node_or_null("StarRuby") == null:
		var sr_icon := _make_star_ruby("StarRuby")
		icon_models.add_child(sr_icon)
		_set_owner_new(sr_icon, root)
	if icon_models.get_node_or_null("PrismaticCore") == null:
		var pc_icon := _make_prismatic_core("PrismaticCore")
		icon_models.add_child(pc_icon)
		_set_owner_new(pc_icon, root)

	# godot-vfx layered 3D rigs (saved as real sub-scene instances)
	if root.get_node_or_null("GemAura") == null:
		var aura_scene := load("res://addons/godot_vfx/layers/gem_aura_3d.tscn") as PackedScene
		var aura := aura_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		aura.name = "GemAura"
		aura.position = Vector3(0.0, 1.24, 0.0)
		aura.unique_name_in_owner = true
		root.add_child(aura)
		_set_owner_new(aura, root)

	if root.get_node_or_null("SkyBeam") == null:
		var beam_scene := load("res://addons/godot_vfx/layers/sky_beam_3d.tscn") as PackedScene
		var beam := beam_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		beam.name = "SkyBeam"
		beam.position = Vector3(0.0, 0.92, 0.0)
		beam.unique_name_in_owner = true
		root.add_child(beam)
		_set_owner_new(beam, root)

	if root.get_node_or_null("ImpactBurst") == null:
		var burst_scene := load("res://addons/godot_vfx/layers/impact_burst_3d.tscn") as PackedScene
		var burst := burst_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		burst.name = "ImpactBurst"
		burst.position = Vector3(0.0, 1.37, 0.0)
		burst.unique_name_in_owner = true
		root.add_child(burst)
		_set_owner_new(burst, root)

	if root.get_node_or_null("ShatterDebris") == null:
		var debris := Node3D.new()
		debris.name = "ShatterDebris"
		debris.unique_name_in_owner = true
		root.add_child(debris)
		_set_owner_new(debris, root)

	# Distinct celebratory audio players (baked procedural WAVs)
	var audio_specs := [
		["RareSound", BenchSfx.rare_celebration(), -2.0],
		["FirstRareSound", BenchSfx.first_rare_discovery(), -1.0],
		["UniqueSound", BenchSfx.unique_grand_celebration(), -0.5],
		["CraftSound", BenchSfx.craft_relic_sound(), -1.5],
	]
	for spec in audio_specs:
		if root.get_node_or_null(spec[0]) == null:
			var player := AudioStreamPlayer.new()
			player.name = spec[0]
			player.stream = spec[1]
			player.volume_db = float(spec[2])
			player.unique_name_in_owner = true
			root.add_child(player)
			_set_owner_new(player, root)

	# HUD: Craft button + editable CraftPanel for unique mineral relic forging
	var hud := root.get_node("HUD") as CanvasLayer
	if hud.get_node_or_null("CraftButton") == null:
		var craft_btn := Button.new()
		craft_btn.name = "CraftButton"
		craft_btn.visible = false
		craft_btn.set_script(load("res://rock_button.gd"))
		craft_btn.anchor_left = 0.0
		craft_btn.anchor_top = 0.0
		craft_btn.anchor_right = 0.0
		craft_btn.anchor_bottom = 0.0
		craft_btn.offset_left = 36.0
		craft_btn.offset_top = 116.0
		craft_btn.offset_right = 246.0
		craft_btn.offset_bottom = 162.0
		craft_btn.text = "★ 獨特合成 (0)"
		craft_btn.unique_name_in_owner = true
		hud.add_child(craft_btn)
		_set_owner_new(craft_btn, root)

	if hud.get_node_or_null("CraftPanel") == null:
		var panel := _build_craft_panel()
		hud.add_child(panel)
		_set_owner_new(panel, root)

	var out := PackedScene.new()
	if out.pack(root) != OK:
		push_error("Failed to pack workbench.tscn")
		root.free()
		return false
	var err := ResourceSaver.save(out, BENCH_PATH)
	root.free()
	return err == OK


func _build_craft_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "CraftPanel"
	panel.visible = false
	panel.unique_name_in_owner = true
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -290.0
	panel.offset_top = -195.0
	panel.offset_right = 290.0
	panel.offset_bottom = 195.0

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.11, 0.16, 0.94)
	bg.border_color = Color("f6c25b")
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(12)
	bg.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", bg)

	var vbox := VBoxContainer.new()
	vbox.name = "Body"
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.name = "Header"
	vbox.add_child(header)

	var title := Label.new()
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = "★ 獨特礦石合成工坊"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("ffe79e"))
	header.add_child(title)

	var mat_label := Label.new()
	mat_label.name = "CraftMaterialCount"
	mat_label.unique_name_in_owner = true
	mat_label.text = "虹晶石心：0"
	mat_label.add_theme_font_size_override("font_size", 19)
	mat_label.add_theme_color_override("font_color", Color("d4c4ff"))
	header.add_child(mat_label)

	var list := VBoxContainer.new()
	list.name = "CraftList"
	list.unique_name_in_owner = true
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	vbox.add_child(list)

	var row_bg := StyleBoxFlat.new()
	row_bg.bg_color = Color(0.22, 0.18, 0.25, 0.92)
	row_bg.border_color = Color(0.68, 0.56, 0.85, 0.65)
	row_bg.set_border_width_all(1)
	row_bg.set_corner_radius_all(8)
	row_bg.set_content_margin_all(10)

	for recipe in Crafting.RECIPES:
		var card := PanelContainer.new()
		card.name = String(recipe.id)
		card.add_theme_stylebox_override("panel", row_bg)
		list.add_child(card)

		var row := HBoxContainer.new()
		row.name = "Row"
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.name = "Info"
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.name = "Name"
		name_lbl.text = "%s（需 1× 虹晶石心）" % recipe.name
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", Color("fff4d6"))
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.name = "Summary"
		desc_lbl.text = recipe.summary
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", Color("d8d0e5"))
		info.add_child(desc_lbl)

		var btn := Button.new()
		btn.name = "Action"
		btn.custom_minimum_size = Vector2(96, 40)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.text = "合成"
		btn.set_script(load("res://rock_button.gd"))
		row.add_child(btn)

	var close_btn := Button.new()
	close_btn.name = "CraftClose"
	close_btn.unique_name_in_owner = true
	close_btn.custom_minimum_size = Vector2(120, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.text = "關閉"
	close_btn.set_script(load("res://rock_button.gd"))
	vbox.add_child(close_btn)

	return panel

