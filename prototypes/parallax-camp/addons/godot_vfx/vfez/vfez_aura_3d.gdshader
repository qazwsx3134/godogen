shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://addons/godot_vfx/vfez/vfez_common.gdshaderinc"

uniform vec4 tint_color : source_color = vec4(0.76, 0.42, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.6;
uniform float opacity : hint_range(0.0, 1.0) = 0.9;
uniform float ray_count : hint_range(0.0, 24.0) = 8.0;
uniform float ray_strength : hint_range(0.0, 1.5) = 0.65;
uniform float ray_speed : hint_range(-4.0, 4.0) = 0.55;
uniform float ring_radius : hint_range(0.1, 0.95) = 0.62;
uniform float ring_width : hint_range(0.02, 0.5) = 0.16;
uniform float ring_strength : hint_range(0.0, 1.5) = 0.7;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.35;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.4;
uniform float prismatic_mix : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_speed : hint_range(0.0, 3.0) = 0.45;
uniform float progress : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 polar = vfez_polar_uv(UV);
	float angle = polar.x;
	float radius = polar.y;

	float radial_mask = smoothstep(1.0, 0.18, radius);
	float pulse = 0.88 + 0.12 * sin(TIME * pulse_speed);

	// Stackable Effect 1: Radial starburst rays
	float ray_wave = 0.5 + 0.5 * sin((angle + TIME * ray_speed * 0.15) * 6.28318530718 * ray_count);
	float ray_mask = pow(max(ray_wave, 0.0), 3.0) * smoothstep(0.08, 0.38, radius) * smoothstep(1.0, 0.32, radius);

	// Stackable Effect 2: Energy ring band
	float ring_dist = abs(radius - ring_radius);
	float ring_mask = exp(-pow(ring_dist / max(ring_width, 0.01), 2.0));

	// Stackable Effect 3: Scrolling polar noise wisps
	float wisp = vfez_fbm(vec2(angle * 6.0, radius * 4.5 - TIME * 1.15));
	float wisp_mod = mix(1.0, 0.55 + wisp * 0.9, noise_strength);

	float core_disc = exp(-radius * radius * 5.5);
	float combined = (core_disc * 0.55 + ray_mask * ray_strength + ring_mask * ring_strength) * radial_mask * wisp_mod * pulse;

	// Stackable Effect 4: Optional 7-color prismatic spectral palette
	vec3 rainbow = vfez_prismatic(angle * 1.2 + radius * 0.45 - TIME * prismatic_speed);
	vec3 base_rgb = mix(tint_color.rgb, rainbow, prismatic_mix);
	vec3 final_rgb = mix(base_rgb, core_color.rgb, clamp(core_disc * 0.72 + ring_mask * 0.35, 0.0, 1.0));

	ALBEDO = final_rgb * intensity;
	ALPHA = clamp(combined * opacity * progress, 0.0, 1.0);
}

