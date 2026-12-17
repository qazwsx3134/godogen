shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://addons/godot_vfx/vfez/vfez_common.gdshaderinc"

uniform vec4 tint_color : source_color = vec4(0.76, 0.42, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.8;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;
uniform float ray_count : hint_range(0.0, 24.0) = 6.0;
uniform float ray_strength : hint_range(0.0, 1.5) = 0.45;
uniform float ray_speed : hint_range(-4.0, 4.0) = 0.35;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.6;
uniform float prismatic_mix : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_speed : hint_range(0.0, 3.0) = 0.5;
uniform float visibility_scale : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	// Camera-facing billboard preserving node scale (per LESSONS.md billboard_keep_scale).
	vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), 0.0, 0.0);
	vec3 sy = vec3(0.0, length(MODEL_MATRIX[1].xyz), 0.0);
	vec3 sz = vec3(0.0, 0.0, length(MODEL_MATRIX[2].xyz));
	mat4 bb = mat4(
		INV_VIEW_MATRIX[0] * sx.x,
		INV_VIEW_MATRIX[1] * sy.y,
		INV_VIEW_MATRIX[2] * sz.z,
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
}

void fragment() {
	vec2 polar = vfez_polar_uv(UV);
	float angle = polar.x;
	float radius = polar.y;

	float pulse = 0.9 + 0.1 * sin(TIME * pulse_speed);
	float soft_core = exp(-radius * radius * 5.2);
	float outer_glow = exp(-radius * radius * 2.1) * smoothstep(1.0, 0.35, radius);

	float ray_wave = 0.5 + 0.5 * sin((angle + TIME * ray_speed * 0.14) * 6.28318530718 * ray_count);
	float star_rays = pow(max(ray_wave, 0.0), 4.0) * smoothstep(1.0, 0.12, radius) * ray_strength;

	float energy = (soft_core * 0.95 + outer_glow * 0.65 + star_rays) * pulse;
	vec3 rainbow = vfez_prismatic(angle + radius * 0.6 - TIME * prismatic_speed);
	vec3 halo_rgb = mix(tint_color.rgb, rainbow, prismatic_mix);
	vec3 final_rgb = mix(halo_rgb, core_color.rgb, clamp(soft_core * 0.82, 0.0, 1.0));

	ALBEDO = final_rgb * intensity;
	ALPHA = clamp(energy * opacity * visibility_scale, 0.0, 1.0);
}

