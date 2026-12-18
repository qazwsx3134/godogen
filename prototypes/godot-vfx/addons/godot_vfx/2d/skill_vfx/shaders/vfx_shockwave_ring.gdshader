shader_type canvas_item;
render_mode unshaded;
// Sprite Fusion crisp Bayer-dithered shockwave ring with 3-stop quantized ramp + halo.

uniform vec4 color_core : source_color = vec4(1.0, 0.99, 0.94, 1.0);
uniform vec4 color_mid : source_color = vec4(0.45, 0.92, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float thickness = 0.14;
uniform float noise_amt = 0.28;

float bayer4(vec2 frag_xy) {
	int x = int(mod(floor(frag_xy.x * 0.5), 4.0));
	int y = int(mod(floor(frag_xy.y * 0.5), 4.0));
	int idx = y * 4 + x;
	const float m[16] = float[16](
		0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0, 4.0/16.0, 14.0/16.0,  6.0/16.0,
		3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0, 7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return m[idx];
}

float hash21(vec2 p) {
	vec2 q = fract(p * vec2(127.1, 311.7));
	q += dot(q, q + 34.23);
	return fract(q.x * q.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float bay = bayer4(FRAGCOORD.xy);
	float target = mix(0.14, 0.94, 1.0 - pow(1.0 - progress, 2.8));
	float n = vnoise(vec2(ang * 4.5, r * 6.0 - progress * 6.0));
	float d = abs(r - target + (n - 0.5) * 0.06 * noise_amt);
	float w = thickness * (1.0 - 0.62 * progress);
	float fade = 1.0 - smoothstep(0.45, 1.0, progress);
	float crisp = step(d, w) * step(bay + 0.001, fade);
	float edge_fade = 1.0 - smoothstep(0.82, 1.0, r);
	float halo = exp(-d * 14.0) * fade * edge_fade * 0.45;
	vec3 col = (progress < 0.25 || d < w * 0.42) ? color_core.rgb : color_mid.rgb;
	COLOR = vec4(col * 1.28 * COLOR.rgb, clamp(crisp + halo, 0.0, 1.0) * COLOR.a);
}
