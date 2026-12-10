shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://addons/godot_vfx/vfez/vfez_common.gdshaderinc"

uniform vec4 beam_color : source_color = vec4(0.78, 0.45, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.99, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 6.0) = 2.8;
uniform float opacity : hint_range(0.0, 1.0) = 0.94;
uniform float core_sharpness : hint_range(0.8, 6.0) = 2.8;
uniform float sheath_softness : hint_range(0.4, 3.0) = 1.15;
uniform float pulse_speed : hint_range(0.0, 12.0) = 5.5;
uniform float prismatic_mix : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_speed : hint_range(0.0, 3.0) = 0.55;
uniform float hue_offset : hint_range(0.0, 1.0) = 0.0;
uniform float visibility_scale : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// CylinderMesh UV.y goes 0 at tip (top) -> 1 at origin (bottom); h=0 at gem, h=1 at far laser tip.
	float h = clamp(1.0 - UV.y, 0.0, 1.0);

	// Crisp white-hot laser core + colored outer laser sheath.
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float core_mask = pow(ndv, core_sharpness);
	float sheath_mask = pow(ndv, sheath_softness);

	// Outward-streaming laser energy pulses along the ray.
	float stream = 0.78 + 0.22 * sin(h * 14.0 - TIME * pulse_speed);
	float origin_flare = smoothstep(0.0, 0.06, h);
	float tip_fade = smoothstep(1.0, 0.42, h);

	vec3 rainbow = vfez_prismatic(hue_offset + h * 0.45 - TIME * prismatic_speed);
	vec3 outer_rgb = mix(beam_color.rgb, rainbow, prismatic_mix);
	vec3 final_rgb = mix(outer_rgb, core_color.rgb, clamp(core_mask * 1.15, 0.0, 1.0));

	float alpha_val = (sheath_mask * 0.65 + core_mask * 0.65) * origin_flare * tip_fade * stream * opacity * visibility_scale;
	ALBEDO = final_rgb * intensity;
	ALPHA = clamp(alpha_val, 0.0, 1.0);
}

