shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;

#include "res://addons/godot_vfx/vfez/vfez_common.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(0.84, 0.55, 1.0, 1.0);
uniform float glow_strength : hint_range(0.0, 3.0) = 1.25;
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.2;
uniform float sparkle_density : hint_range(2.0, 30.0) = 14.0;
uniform float sparkle_speed : hint_range(0.0, 6.0) = 2.2;
uniform float prismatic_mix : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	float rim = vfez_fresnel(NORMAL, VIEW, fresnel_power);
	vec2 shimmer_uv = UV * sparkle_density + vec2(TIME * sparkle_speed * 0.18, -TIME * sparkle_speed * 0.12);
	float sparkle_n = vfez_noise(shimmer_uv);
	float glint = smoothstep(0.76, 0.96, sparkle_n) * (0.45 + 0.55 * sin(TIME * 6.5 + sparkle_n * 24.0));
	float pulse = 0.85 + 0.15 * sin(TIME * 3.2);

	vec3 rainbow = vfez_prismatic(rim * 0.9 + UV.x * 0.8 + UV.y * 0.5 - TIME * 0.55);
	vec3 rgb = mix(glow_color.rgb, rainbow, prismatic_mix);
	vec3 out_rgb = mix(rgb, vec3(1.0, 0.99, 1.0), clamp(glint * 0.9, 0.0, 1.0));

	float mask = clamp((rim * 0.85 + glint * 0.95) * pulse, 0.0, 1.0);
	ALBEDO = out_rgb * glow_strength;
	ALPHA = clamp(mask * opacity, 0.0, 0.92);
}

