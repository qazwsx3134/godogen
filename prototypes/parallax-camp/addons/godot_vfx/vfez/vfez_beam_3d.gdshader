shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://addons/godot_vfx/vfez/vfez_common.gdshaderinc"

uniform vec4 beam_color : source_color = vec4(0.78, 0.45, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 5.0) = 2.4;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;
uniform float scroll_speed : hint_range(0.0, 8.0) = 2.6;
uniform float streak_density : hint_range(1.0, 24.0) = 8.0;
uniform float edge_softness : hint_range(0.4, 4.0) = 1.65;
uniform float prismatic_mix : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_speed : hint_range(0.0, 3.0) = 0.65;
uniform float rise_progress : hint_range(0.0, 1.0) = 1.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// CylinderMesh UV.y goes 0 at top -> 1 at bottom; invert so h=0 is base (gem), h=1 is sky top.
	float h = clamp(1.0 - UV.y, 0.0, 1.0);

	// Soft volumetric cylinder silhouette (bright center, soft feathered rim).
	float center_weight = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float radial_fade = pow(center_weight, edge_softness);

	// Vertical rise front + smooth base flare + sky taper.
	float rise_cut = smoothstep(rise_progress + 0.06, max(rise_progress - 0.12, 0.0), h);
	float base_flare = 0.65 + 0.55 * exp(-h * 5.5);
	float sky_taper = smoothstep(1.0, 0.68, h);

	// Scrolling energy ribbons and shimmering vertical streaks (vfx.lab beam style).
	float n = vfez_fbm(vec2(UV.x * streak_density, h * 3.8 - TIME * scroll_speed));
	float ribbon = 0.5 + 0.5 * sin((UV.x * 4.0 + h * 2.2 - TIME * 1.4) * 6.28318530718);
	float pattern = 0.52 + 0.38 * n + 0.28 * pow(max(ribbon, 0.0), 3.0);

	vec3 rainbow = vfez_prismatic(UV.x * 1.5 + h * 1.1 - TIME * prismatic_speed);
	vec3 outer_rgb = mix(beam_color.rgb, rainbow, prismatic_mix);
	vec3 final_rgb = mix(outer_rgb, core_color.rgb, clamp(pow(center_weight, 2.6) * 0.85, 0.0, 1.0));

	float alpha_val = radial_fade * rise_cut * base_flare * sky_taper * pattern * opacity * fade_alpha;
	ALBEDO = final_rgb * intensity;
	ALPHA = clamp(alpha_val, 0.0, 1.0);
}

