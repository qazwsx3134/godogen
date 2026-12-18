shader_type canvas_item;
render_mode unshaded;
// Sprite Fusion + 00GameDevs hybrid slash shader:
// Foreshortened elliptical crescent, outExpo whip sweep -> hold -> tail dissolve,
// 4-stop quantized crisp palette ramp + 4x4 Bayer ordered dithering + soft additive outer glow.

uniform vec4 color_core : source_color = vec4(1.0, 0.99, 0.94, 1.0);
uniform vec4 color_mid : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec4 color_edge : source_color = vec4(0.68, 0.08, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float half_angle = 1.45;
uniform float arc_width = 0.30;
uniform float squash = 0.62;
uniform float noise_scale = 7.0;
uniform float erosion = 0.45;
uniform float double_blade = 0.0;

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

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		s += vnoise(p) * a;
		p = p * 2.05 + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Foreshortened elliptical perspective (Sprite Fusion slash.ts squash).
	vec2 ep = vec2(p.x, p.y / max(squash, 0.25));
	float r = length(ep);
	float ang = atan(ep.y, ep.x);
	float sweep = clamp(0.5 + ang / (2.0 * half_angle), 0.0, 1.0);
	float ang_mask = step(abs(ang), half_angle);

	// Fast outExpo whip head (0..0.22), hold (0.22..0.40), smooth tail dissolve (0.40..1.0).
	float head = 1.0 - pow(2.0, -10.0 * clamp(progress / 0.24, 0.0, 1.0));
	float tail = smoothstep(0.32, 0.96, progress);
	float span = max(0.001, head - tail);
	float v = (sweep - tail) / span;
	float in_arc = step(0.0, v) * step(v, 1.0) * ang_mask;

	// Tapered crescent width: thin tail, thick leading belly (sin(pi * v^2.2)^0.6).
	float n = fbm(vec2(sweep * noise_scale - progress * 5.0, r * noise_scale * 0.7));
	float belly = pow(sin(3.14159265 * pow(clamp(v, 0.0, 1.0), 1.9)), 0.58);
	float w = arc_width * belly * (1.0 - tail * 0.45);
	float outer_r = 0.88 + (n - 0.5) * 0.09 * erosion;
	float q = (outer_r - r) / max(w, 0.001);

	float solid = in_arc * step(0.0, q) * step(q, 1.0);
	if (double_blade > 0.5) {
		float q2 = (outer_r - 0.22 - r) / max(w * 0.62, 0.001);
		solid = max(solid, in_arc * step(0.0, q2) * step(q2, 1.0) * 0.85);
	}

	// Crisp Bayer dithered fade near tail & dissolution edge (no muddy blur).
	float bay = bayer4(FRAGCOORD.xy);
	float tail_dither = clamp(v / 0.36, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, progress));
	float dither_pass = step(bay + 0.001, tail_dither);
	float crisp = solid * dither_pass;

	// 4-stop quantized palette ramp: white-hot leading edge -> bright -> mid -> deep edge.
	float ramp_t = clamp(q * 0.82 + progress * 0.45 - v * 0.28 + (n - 0.5) * 0.22, 0.0, 1.0);
	vec3 crisp_col;
	if (q < 0.22 && progress < 0.58) {
		crisp_col = color_core.rgb;
	} else if (ramp_t < 0.34) {
		crisp_col = mix(color_core.rgb, color_mid.rgb, 0.45);
	} else if (ramp_t < 0.68) {
		crisp_col = color_mid.rgb;
	} else {
		crisp_col = color_edge.rgb;
	}

	// Soft luminous halo behind the crisp slash (dual-buffer light feel).
	float glow_dist = abs(r - (outer_r - w * 0.42));
	float halo = exp(-glow_dist * 7.5) * in_arc * (1.0 - progress) * 0.52;

	vec3 final_rgb = mix(color_mid.rgb * 1.25, crisp_col * 1.28, crisp);
	float final_a = clamp(crisp + halo, 0.0, 1.0) * COLOR.a;
	COLOR = vec4(final_rgb * COLOR.rgb, final_a);
}
