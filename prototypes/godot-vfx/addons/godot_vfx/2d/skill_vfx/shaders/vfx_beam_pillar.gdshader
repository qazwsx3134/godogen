shader_type canvas_item;
render_mode unshaded;
// Sprite Fusion + 00GameDevs hybrid energy beam, holy pillar, and jagged lightning SDF shader.
// mode 0 = Holy/Energy Column (internal oscillating strands + upward pulses + 4-band quantized ramp + Bayer edge)
// mode 1 = Multi-flicker Jagged Lightning Bolt (main stroke + branch + crisp white core + halo)
// mode 2 = Prismatic Spectral Laser

uniform int mode : hint_enum("Beam", "Lightning", "Prism") = 0;
uniform vec4 color_core : source_color = vec4(1.0, 0.99, 0.94, 1.0);
uniform vec4 color_mid : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform vec4 color_edge : source_color = vec4(0.82, 0.38, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float beam_width = 0.42;
uniform float scroll_speed = 5.5;
uniform float bolt_seed = 1.0;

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
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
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
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += vnoise(p) * a;
		p = p * 2.1 + vec2(7.3, 13.1);
		a *= 0.5;
	}
	return v;
}

vec3 prismatic(float phase) {
	vec3 shift = vec3(0.0, 0.3333, 0.6667);
	return clamp((0.55 + 0.45 * cos(6.2831853 * (vec3(phase) + shift))) * 1.25, vec3(0.0), vec3(1.4));
}

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float bay = bayer4(FRAGCOORD.xy);

	// Slam punch widen (1 + 0.35 * exp(-t * 9)) then crisp squeeze out.
	float env_in = smoothstep(0.0, 0.09, progress);
	float env_out = 1.0 - smoothstep(0.68, 1.0, progress);
	float slam_punch = 1.0 + 0.35 * exp(-progress * 9.0);
	float width_now = beam_width * slam_punch * mix(1.0, 0.22, smoothstep(0.62, 1.0, progress));
	float end_mask = smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.92, 1.0, x));

	vec3 final_col = color_mid.rgb;
	float final_a = 0.0;

	if (mode == 1) {
		// Sprite Fusion lightning.ts multi-flicker cadence: 1.0 -> 0.55 -> 0.95 -> 0.4 -> 0.75.
		float flicker = (progress < 0.14) ? 1.0 : (progress < 0.26) ? 0.55 : (progress < 0.44) ? 0.95 : (progress < 0.60) ? 0.45 : (progress < 0.78) ? 0.78 : (1.0 - (progress - 0.78) / 0.22);
		float t_step = floor(progress * 15.0) * 3.7 + bolt_seed * 19.3;
		float jag1 = (fbm(vec2(x * 8.0 + t_step, bolt_seed)) - 0.5) * 0.74;
		float jag2 = (fbm(vec2(x * 18.0 - t_step * 1.4, bolt_seed + 5.1)) - 0.5) * 0.26;
		float d1 = abs(y - (jag1 + jag2));
		float jag_b = (fbm(vec2(x * 11.5 + t_step * 0.8, bolt_seed + 11.7)) - 0.5) * 0.98;
		float d2 = abs(y - jag_b);

		float core_band = step(d1, 0.065 * flicker) * end_mask;
		float mid_band = step(d1, 0.14 * flicker) * end_mask;
		float branch_band = step(d2, 0.045 * flicker) * end_mask;
		float glow = (exp(-d1 * 7.0) + exp(-d2 * 13.0) * 0.45) * end_mask * flicker * 0.65;

		float crisp = clamp(max(mid_band, branch_band) * step(bay + 0.001, flicker), 0.0, 1.0);
		final_col = mix(color_edge.rgb, color_mid.rgb, max(mid_band, branch_band));
		final_col = mix(final_col, color_core.rgb, core_band);
		final_a = clamp(crisp + glow, 0.0, 1.0);
	} else {
		// Sprite Fusion holy-light.ts column: 4 quantized width bands + oscillating bright strands + upward pulse.
		float q = abs(y) / max(width_now, 0.02);
		float pulse = step(fract(x * 2.2 - progress * scroll_speed * 0.55), 0.10);
		float strand_shift = 0.08 * sin(progress * 12.0 + y * 9.0 + bolt_seed);
		float strands = step(0.68, vnoise(vec2(x * 3.0 - progress * scroll_speed, (y + strand_shift) * 9.5)));

		float edge_fade = (q < 0.86) ? 1.0 : clamp((1.28 - q) / 0.42, 0.0, 1.0);
		float a_val = edge_fade * env_in * env_out * end_mask;
		float dither_cut = (q < 0.62) ? 0.2 : 1.0;
		float crisp = step(bay * dither_cut + 0.001, a_val) * step(q, 1.26);

		vec3 mid_c = (mode == 2) ? prismatic(x * 1.4 - progress * 2.4 + y * 0.35) : color_mid.rgb;
		float band = q - strands * 0.28 - pulse * 0.26;
		if (band < 0.22) {
			final_col = color_core.rgb;
		} else if (band < 0.48) {
			final_col = mix(color_core.rgb, mid_c, 0.45);
		} else if (band < 0.78) {
			final_col = mid_c;
		} else {
			final_col = color_edge.rgb;
		}
		float glow = exp(-q * 2.3) * env_in * env_out * end_mask * 0.52;
		final_col = mix(mid_c * 1.2, final_col * 1.32, crisp);
		final_a = clamp(crisp + glow, 0.0, 1.0);
	}

	COLOR = vec4(final_col * COLOR.rgb, final_a * COLOR.a);
}
