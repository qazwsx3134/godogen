extends RefCounted
## Modular 3D VFX material factory inspired by VFEZ-godot.
## Every returned ShaderMaterial has all uniforms explicitly initialized so headless
## PackedScene serialization never writes null shader parameters.

const AURA_SHADER := preload("res://addons/godot_vfx/vfez/vfez_aura_3d.gdshader")
const HALO_SHADER := preload("res://addons/godot_vfx/vfez/vfez_halo_billboard_3d.gdshader")
const BEAM_SHADER := preload("res://addons/godot_vfx/vfez/vfez_beam_3d.gdshader")
const LASER_RAY_SHADER := preload("res://addons/godot_vfx/vfez/vfez_laser_ray_3d.gdshader")
const CRYSTAL_SHADER := preload("res://addons/godot_vfx/vfez/vfez_crystal_glow_3d.gdshader")


static func aura_material(tint: Color, tier: int = 1, prismatic: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = AURA_SHADER
	var t := clampi(tier, 1, 4)
	mat.set_shader_parameter(&"tint_color", tint)
	mat.set_shader_parameter(&"core_color", Color(1.0, 0.98, 0.96, 1.0))
	mat.set_shader_parameter(&"intensity", 1.15 + float(t) * 0.35)
	mat.set_shader_parameter(&"opacity", clampf(0.55 + float(t) * 0.11, 0.0, 0.96))
	mat.set_shader_parameter(&"ray_count", float(6 + t * 2))
	mat.set_shader_parameter(&"ray_strength", 0.35 + float(t) * 0.18)
	mat.set_shader_parameter(&"ray_speed", 0.45 + float(t) * 0.18)
	mat.set_shader_parameter(&"ring_radius", 0.62)
	mat.set_shader_parameter(&"ring_width", 0.14)
	mat.set_shader_parameter(&"ring_strength", 0.45 + float(t) * 0.18)
	mat.set_shader_parameter(&"noise_strength", 0.32)
	mat.set_shader_parameter(&"pulse_speed", 2.0 + float(t) * 0.65)
	mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	mat.set_shader_parameter(&"prismatic_speed", 0.55 if prismatic else 0.3)
	mat.set_shader_parameter(&"progress", 1.0)
	return mat


static func halo_billboard_material(tint: Color, tier: int = 1, prismatic: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HALO_SHADER
	var t := clampi(tier, 1, 4)
	mat.set_shader_parameter(&"tint_color", tint)
	mat.set_shader_parameter(&"core_color", Color(1.0, 0.98, 1.0, 1.0))
	mat.set_shader_parameter(&"intensity", 1.2 + float(t) * 0.42)
	mat.set_shader_parameter(&"opacity", clampf(0.52 + float(t) * 0.12, 0.0, 0.96))
	mat.set_shader_parameter(&"ray_count", float(4 + t * 2))
	mat.set_shader_parameter(&"ray_strength", 0.25 + float(t) * 0.18)
	mat.set_shader_parameter(&"ray_speed", 0.32 + float(t) * 0.14)
	mat.set_shader_parameter(&"pulse_speed", 2.2 + float(t) * 0.55)
	mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	mat.set_shader_parameter(&"prismatic_speed", 0.55 if prismatic else 0.3)
	mat.set_shader_parameter(&"visibility_scale", 1.0)
	return mat


static func beam_material(tint: Color, prismatic: bool = false, is_core: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = BEAM_SHADER
	mat.set_shader_parameter(&"beam_color", tint)
	mat.set_shader_parameter(&"core_color", Color(1.0, 0.99, 1.0, 1.0))
	mat.set_shader_parameter(&"intensity", 3.6 if is_core else 2.5)
	mat.set_shader_parameter(&"opacity", 0.96 if is_core else 0.84)
	mat.set_shader_parameter(&"scroll_speed", 4.2 if is_core else 2.8)
	mat.set_shader_parameter(&"streak_density", 8.0 if is_core else 12.0)
	mat.set_shader_parameter(&"edge_softness", 1.8 if is_core else 1.25)
	mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	mat.set_shader_parameter(&"prismatic_speed", 0.75 if prismatic else 0.35)
	mat.set_shader_parameter(&"rise_progress", 1.0)
	mat.set_shader_parameter(&"fade_alpha", 1.0)
	return mat


static func laser_ray_material(tint: Color, tier: int = 2, prismatic: bool = false, hue_offset: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = LASER_RAY_SHADER
	var t := clampi(tier, 1, 4)
	mat.set_shader_parameter(&"beam_color", tint)
	mat.set_shader_parameter(&"core_color", Color(1.0, 0.99, 1.0, 1.0))
	mat.set_shader_parameter(&"intensity", 1.8 + float(t) * 0.65)
	mat.set_shader_parameter(&"opacity", clampf(0.68 + float(t) * 0.08, 0.0, 0.98))
	mat.set_shader_parameter(&"core_sharpness", 2.9)
	mat.set_shader_parameter(&"sheath_softness", 1.15)
	mat.set_shader_parameter(&"pulse_speed", 4.2 + float(t) * 1.1)
	mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	mat.set_shader_parameter(&"prismatic_speed", 0.55)
	mat.set_shader_parameter(&"hue_offset", hue_offset)
	mat.set_shader_parameter(&"visibility_scale", 1.0)
	return mat


static func crystal_glow_material(tint: Color, strength: float = 1.25, prismatic: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CRYSTAL_SHADER
	mat.set_shader_parameter(&"glow_color", tint)
	mat.set_shader_parameter(&"glow_strength", strength)
	mat.set_shader_parameter(&"fresnel_power", 1.9 if prismatic else 2.2)
	mat.set_shader_parameter(&"sparkle_density", 16.0 if prismatic else 13.0)
	mat.set_shader_parameter(&"sparkle_speed", 2.8 if prismatic else 2.0)
	mat.set_shader_parameter(&"prismatic_mix", 1.0 if prismatic else 0.0)
	mat.set_shader_parameter(&"opacity", 0.9 if prismatic else 0.82)
	return mat

