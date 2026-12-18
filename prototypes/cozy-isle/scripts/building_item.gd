class_name BuildingItem
extends Node3D

@export var item_id: String = ""
@export var is_lantern: bool = false
@export var is_fence: bool = false
@export var is_pine: bool = false
@export var is_lighthouse: bool = false
@export var is_shrine_piece: bool = false

var _drop: Tween
var _rest_y := 0.0
var _nudge: Tween
var uid: int = -1
var gx: int = 0
var gz: int = 0
var rot_step: int = 0
var is_preview: bool = false
var cliff_adapted: bool = false

var _night_materials: Array[StandardMaterial3D] = []
var _lamp_light: OmniLight3D = null
var _lamp_halo: MeshInstance3D = null
var _flame_vfx: GPUParticles3D = null
var _cliff_ext: Node3D = null
var _foundation_skirt: Node3D = null
var _beacon_pivot: Node3D = null
var _base_lamp_energy: float = 2.8
var _current_lamp_strength: float = 0.0
var _flicker_phase: float = 0.0
var _origin_saved_mats: Dictionary = {} # MeshInstance3D -> original material and shadow mode
var _is_origin_ghost: bool = false


func _ready() -> void:
	_flicker_phase = float(posmod(get_instance_id(), 1000)) * 0.017
	_cache_visual_nodes()


func _process(delta: float) -> void:
	if _lamp_light != null and _lamp_light.visible and _current_lamp_strength > 0.02:
		_flicker_phase += delta * 6.5
		var wave: float = 1.0 + sin(_flicker_phase) * 0.07 + sin(_flicker_phase * 2.37) * 0.04
		_lamp_light.light_energy = _base_lamp_energy * _current_lamp_strength * wave
	if _beacon_pivot != null and _current_lamp_strength > 0.02:
		_beacon_pivot.rotation_degrees.y = wrapf(_beacon_pivot.rotation_degrees.y + delta * 46.0, 0.0, 360.0)


func _cache_visual_nodes() -> void:
	_night_materials.clear()
	_lamp_light = find_child("LampLight", true, false) as OmniLight3D
	_lamp_halo = find_child("LampHalo", true, false) as MeshInstance3D
	_flame_vfx = find_child("FlameParticles", true, false) as GPUParticles3D
	_cliff_ext = find_child("CliffExtension", true, false) as Node3D
	_foundation_skirt = find_child("FoundationSkirt", true, false) as Node3D
	_beacon_pivot = find_child("BeaconPivot", true, false) as Node3D
	if _lamp_light != null:
		_base_lamp_energy = _lamp_light.light_energy
		_lamp_light.shadow_enabled = false
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null and item_id in ["island_inn", "hillside_home"]:
			_finish_facade(mi)
		if not mi.has_meta("night_glow"):
			continue
		var mat: Material = mi.get_active_material(0)
		if mat is StandardMaterial3D:
			var dup: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			if mi.material_override != null:
				mi.material_override = dup
			else:
				mi.set_surface_override_material(0, dup)
			_night_materials.append(dup)


## Imported village models share the same named material slots. Keep each
## building's window light independent, including when it becomes a preview.
func _finish_facade(part: MeshInstance3D) -> void:
	for i in part.mesh.get_surface_count():
		var source := part.mesh.surface_get_material(i) as StandardMaterial3D
		if source == null:
			continue
		var slot := source.resource_name
		if slot == "Windows":
			var panes := source.duplicate() as StandardMaterial3D
			panes.emission = Color("ffae64")
			part.set_surface_override_material(i, panes)
			_night_materials.append(panes)
			continue
		var texture: Texture2D
		if slot.begins_with("RoofTiles"):
			texture = preload("res://assets/textures/retro/roof_clay_grey_center.png")
		elif slot.begins_with("Wood"):
			texture = preload("res://assets/textures/retro/wall_timber.png")
		elif slot.begins_with("Stone"):
			texture = preload("res://assets/textures/retro/wall_stone.png")
		else:
			continue
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://shaders/miniature_facade.gdshader")
		finish.set_shader_parameter("model_axes", part.basis)
		finish.set_shader_parameter("pattern", texture)
		finish.set_shader_parameter("pigment", source.albedo_color.lightened(0.075))
		finish.set_shader_parameter("shingles", slot.begins_with("RoofTiles"))
		part.set_surface_override_material(i, finish)


func apply_terrain_adaptation(on_cliff: bool, needs_skirt: bool) -> void:
	cliff_adapted = on_cliff and is_lighthouse
	if _cliff_ext != null:
		_cliff_ext.visible = cliff_adapted
	if _foundation_skirt != null:
		_foundation_skirt.visible = needs_skirt or (is_shrine_piece and on_cliff)


func set_lighting_state(lamp_strength: float, window_strength: float, allow_omni_light: bool) -> void:
	_current_lamp_strength = lamp_strength
	var is_light_emitter: bool = is_lantern or is_lighthouse
	var emissive_power: float = lamp_strength if is_light_emitter else window_strength
	for mat: StandardMaterial3D in _night_materials:
		mat.emission_enabled = emissive_power > 0.02
		mat.emission_energy_multiplier = lerpf(0.0, 2.1 if is_light_emitter else 0.86, emissive_power)
	if _lamp_light != null:
		var should_light: bool = allow_omni_light and lamp_strength > 0.02
		_lamp_light.visible = should_light
		_lamp_light.light_energy = _base_lamp_energy * lamp_strength
	if _lamp_halo != null:
		_lamp_halo.visible = lamp_strength > 0.02
	if _flame_vfx != null:
		_flame_vfx.emitting = lamp_strength > 0.02
	if _beacon_pivot != null:
		_beacon_pivot.visible = lamp_strength > 0.02


func apply_pine_variation(cell_x: int, cell_z: int, height_scale: float = 1.0) -> void:
	if not is_pine:
		return
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var h: int = posmod(cell_x * 73856093 ^ cell_z * 19349663, 1000)
	var jitter_y: float = 0.90 + (float(h % 21) / 100.0)
	var clamped_h: float = clampf(height_scale, 0.6, 2.2)
	var width_scale: float = lerpf(0.84, 1.18, clampf((clamped_h - 0.6) / 1.6, 0.0, 1.0))
	var yaw_deg: float = float((h / 7) % 360)
	visual.scale = Vector3(width_scale, jitter_y * clamped_h, width_scale)
	visual.rotation_degrees.y = yaw_deg


## 圍籬依四鄰自動連段：N(-Z)、E(+X)、S(+Z)、W(-X)；未連段且鄰近門口或孤立端點立圓頭門柱
func update_fence_connections(conn_n: bool, conn_e: bool, conn_s: bool, conn_w: bool, has_gate_hint: bool) -> void:
	if not is_fence:
		return
	var rail_n: Node3D = find_child("RailN", true, false) as Node3D
	var rail_e: Node3D = find_child("RailE", true, false) as Node3D
	var rail_s: Node3D = find_child("RailS", true, false) as Node3D
	var rail_w: Node3D = find_child("RailW", true, false) as Node3D
	var cap: Node3D = find_child("PostCap", true, false) as Node3D
	var connected_count: int = int(conn_n) + int(conn_e) + int(conn_s) + int(conn_w)
	if connected_count == 0:
		# 孤立單格時依照自身旋轉朝向顯示一段標準橫欄
		var r: int = posmod(rot_step, 2)
		if rail_n != null:
			rail_n.visible = (r == 1)
		if rail_s != null:
			rail_s.visible = (r == 1)
		if rail_e != null:
			rail_e.visible = (r == 0)
		if rail_w != null:
			rail_w.visible = (r == 0)
	else:
		# 因為圍籬根節點可能已旋轉，把世界四向轉成節點區域四向
		var local_dirs: Array[bool] = [conn_n, conn_e, conn_s, conn_w]
		var shift: int = posmod(rot_step, 4)
		# rot_step * 90 deg CCW around Y: local +X = world +Z when rot=3, etc.
		var ln: bool = local_dirs[posmod(0 + shift, 4)]
		var le: bool = local_dirs[posmod(1 + shift, 4)]
		var ls: bool = local_dirs[posmod(2 + shift, 4)]
		var lw: bool = local_dirs[posmod(3 + shift, 4)]
		if rail_n != null:
			rail_n.visible = ln
		if rail_e != null:
			rail_e.visible = le
		if rail_s != null:
			rail_s.visible = ls
		if rail_w != null:
			rail_w.visible = lw
	if cap != null:
		cap.visible = (connected_count <= 1) or has_gate_hint


## 原本的物件被提起換位置時，切換成真正的 Alpha 半透明淡影；取消或落成時還原原材質
func set_origin_ghost(enabled: bool) -> void:
	if _is_origin_ghost == enabled:
		return
	_is_origin_ghost = enabled
	if enabled:
		_origin_saved_mats.clear()
		var ghost_mat := StandardMaterial3D.new()
		ghost_mat.albedo_color = Color(0.82, 0.90, 0.96, 0.30)
		ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ghost_mat.roughness = 0.9
		ghost_mat.cull_mode = BaseMaterial3D.CULL_BACK
		for node: Node in find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi == null or mi.mesh == null or mi.name == "LampHalo" or mi.name == "ContactShadow":
				continue
			# A whole-mesh override already takes priority over every surface.
			# Keep the surface materials intact across moves and scene teardown.
			_origin_saved_mats[mi] = {"override": mi.material_override, "shadow": mi.cast_shadow}
			mi.material_override = ghost_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		for mi_var: Variant in _origin_saved_mats.keys():
			var mi: MeshInstance3D = mi_var as MeshInstance3D
			if mi == null or not is_instance_valid(mi):
				continue
			var entry: Dictionary = _origin_saved_mats[mi_var]
			mi.material_override = entry["override"] as Material
			mi.cast_shadow = entry["shadow"]
		_origin_saved_mats.clear()


func is_origin_ghost() -> bool:
	return _is_origin_ghost


func set_ghost_tint(enabled: bool, is_valid: bool) -> void:
	is_preview = enabled
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var mi: GeometryInstance3D = node as GeometryInstance3D
		if mi == null or mi.name == "LampHalo" or mi.name == "ContactShadow":
			continue
		if not enabled:
			mi.transparency = 0.0
		else:
			mi.transparency = 0.14 if is_valid else 0.45


## Keep imported model proportions and tree variation intact. Only Visual moves.
func play_drop_in(on_land: Callable = Callable()) -> void:
	var visual := get_node_or_null("Visual") as Node3D
	if _drop != null and _drop.is_valid():
		_drop.kill()
		if visual:
			visual.position.y = _rest_y
	if not visual or UiAnim.motion_scale == 0.0:
		if on_land.is_valid():
			on_land.call()
		return
	_rest_y = visual.position.y
	var small := is_lantern or is_fence or is_pine
	var height := 0.34 if small else 0.72
	visual.position.y = _rest_y + height
	_drop = create_tween()
	_drop.tween_property(visual, "position:y", _rest_y, 0.11 if small else 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if on_land.is_valid():
		_drop.tween_callback(on_land)
	_drop.tween_property(visual, "position:y", _rest_y + height * 0.065, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drop.tween_property(visual, "position:y", _rest_y, 0.085).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func play_nudge_bounce() -> void:
	if _nudge != null and _nudge.is_valid():
		_nudge.kill()
	scale = Vector3.ONE
	if UiAnim.motion_scale == 0.0:
		return
	_nudge = create_tween()
	_nudge.tween_property(self, "scale", Vector3.ONE, 0.14).from(Vector3.ONE * 0.96).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
