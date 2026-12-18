shader_type canvas_item;
render_mode unshaded;
// Sprite Fusion + 00GameDevs hybrid radial magic VFX shader with crisp 4-band ramps + Bayer dithering.
// mode 0 = Fire/Lava Explosion, mode 1 = Arcane Hexagram Rune Circle,
// mode 2 = Frost Nova Crystal Star, mode 3 = Void Black-Hole Lensed Vortex

uniform int mode : hint_enum("Explosion", "RuneCircle", "FrostNova", "VoidVortex") = 0;
uniform vec4 color_core : source_color = vec4(1.0, 0.98, 0.90, 1.0);
uniform vec4 color_mid : source_color = vec4(1.0, 0.42, 0.10, 1.0);
uniform vec4 color_edge : source_color = vec4(0.55, 0.06, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin_speed = 2.4;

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
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += vnoise(p) * a;
		p = p * 2.03 + vec2(9.1, 4.7);
		a *= 0.5;
	}
	return v;
}

float sd_triangle(vec2 p, float r) {
	const float k = 1.7320508;
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) {
		p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	}
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float bay = bayer4(FRAGCOORD.xy);
	float fade = smoothstep(0.0, 0.10, progress) * (1.0 - smoothstep(0.70, 1.0, progress));

	float val = 0.0;
	float core = 0.0;
	float halo = 0.0;

	float horizon = 0.0;
	if (mode == 0) {
		// Quantized fireball with crisp expanding shock shell + Bayer cooling dissolve.
		float exp_r = mix(0.20, 0.96, 1.0 - pow(1.0 - progress, 3.0));
		float n = fbm(vec2(ang * 2.4, r * 4.5 - progress * 5.2));
		float shell = 1.0 - smoothstep(exp_r * 0.42, exp_r, r + (n - 0.5) * 0.30);
		float ring = step(abs(r - exp_r * 0.88), 0.07 * (1.0 - progress * 0.5));
		val = clamp(max(shell * (0.45 + 0.9 * n), ring * 0.9), 0.0, 1.0) * (1.0 - smoothstep(0.68, 1.0, progress));
		core = clamp((1.0 - smoothstep(0.0, exp_r * 0.52, r)) * (1.0 - progress * 0.85) + ring * 0.6, 0.0, 1.0);
		halo = exp(-r * 2.6) * (1.0 - progress) * 0.48;
	} else if (mode == 1) {
		// Crisp rotating arcane hexagram rune circle.
		float sc = mix(0.50, 1.0, smoothstep(0.0, 0.20, progress));
		vec2 q = p / max(sc, 0.01);
		float qr = length(q);
		float c = cos(progress * spin_speed);
		float s = sin(progress * spin_speed);
		vec2 rq = mat2(vec2(c, -s), vec2(s, c)) * q;

		float outer_r = step(abs(qr - 0.86), 0.038);
		float inner_r = step(abs(qr - 0.62), 0.028);
		float ticks = step(0.45, fract((atan(rq.y, rq.x) / 6.283185 + 0.5) * 24.0)) * step(abs(qr - 0.74), 0.032);
		float tri1 = step(abs(sd_triangle(rq, 0.54)), 0.032);
		float tri2 = step(abs(sd_triangle(vec2(rq.x, -rq.y), 0.54)), 0.032);
		val = clamp(max(max(outer_r, inner_r), max(ticks * 0.85, max(tri1, tri2))) * fade, 0.0, 1.0);
		core = clamp(max(outer_r * 0.8, max(tri1, tri2)) * fade, 0.0, 1.0);
		halo = exp(-qr * 2.2) * fade * 0.42;
	} else if (mode == 2) {
		// Frost Nova: razor-crisp 6-point ice crystal star + frozen ring.
		float exp_r = mix(0.18, 0.96, 1.0 - pow(1.0 - progress, 2.6));
		float spikes = pow(abs(cos(ang * 3.0 + progress * 0.5)), 4.5) * step(r, exp_r);
		float sub = pow(abs(cos(ang * 6.0 - progress * 0.4)), 7.0) * step(r, exp_r * 0.74);
		float ring = step(abs(r - exp_r * 0.86), 0.065 * (1.0 - progress * 0.5));
		float alpha_f = 1.0 - smoothstep(0.66, 1.0, progress);
		val = clamp(max(max(spikes, sub * 0.85), ring) * alpha_f, 0.0, 1.0);
		core = clamp((step(0.45, spikes) + ring * 0.8 + exp(-r * 5.0)) * alpha_f, 0.0, 1.0);
		halo = exp(-r * 2.5) * alpha_f * 0.45;
	} else {
		// Black Hole: pitch-dark event horizon + bright lensed photon ring + swirling accretion arms.
		float swirl = ang + (1.0 / (r + 0.14)) * 1.5 - progress * spin_speed * 2.8;
		float arms = fbm(vec2(swirl * 1.8, r * 5.5 + progress * 3.5));
		float disk = (1.0 - smoothstep(0.22, 0.94, r)) * smoothstep(0.18, 0.28, r);
		float photon_ring = step(abs(r - 0.26), 0.045);
		horizon = step(r, 0.22) * fade;
		val = clamp(max(disk * smoothstep(0.30, 0.78, arms) * 1.25, photon_ring) * fade, 0.0, 1.0);
		core = clamp(photon_ring * fade, 0.0, 1.0);
		halo = exp(-abs(r - 0.26) * 5.0) * fade * 0.55;
	}

	if (horizon > 0.5) {
		COLOR = vec4(0.03, 0.01, 0.06, 0.92 * fade * COLOR.a);
	} else {
		float crisp = step(bay + 0.001, val) * step(0.01, val);
		float edge_fade = 1.0 - smoothstep(0.76, 1.0, r);
		vec3 col;
		if (core > 0.55) {
			col = color_core.rgb;
		} else if (val > 0.52) {
			col = color_mid.rgb;
		} else {
			col = color_edge.rgb;
		}
		vec3 final_rgb = mix(color_mid.rgb * 1.2, col * 1.32, crisp);
		float final_a = clamp(crisp + halo * edge_fade, 0.0, 1.0) * COLOR.a;
		COLOR = vec4(final_rgb * COLOR.rgb, final_a);
	}
}
