// Shared procedural VFX primitives inspired by VFEZ-godot & vfx.lab.
// Designed for Godot 4.7 GL Compatibility (zero external textures required).

float vfez_hash21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float vfez_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = vfez_hash21(i);
	float b = vfez_hash21(i + vec2(1.0, 0.0));
	float c = vfez_hash21(i + vec2(0.0, 1.0));
	float d = vfez_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float vfez_fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.52;
	vec2 q = p;
	for (int idx = 0; idx < 3; idx++) {
		total += vfez_noise(q) * amp;
		q = q * 2.07 + vec2(13.7, 7.3);
		amp *= 0.5;
	}
	return total;
}

vec2 vfez_polar_uv(vec2 uv) {
	vec2 centered = uv * 2.0 - vec2(1.0);
	float radius = length(centered);
	float angle = atan(centered.y, centered.x) / 6.28318530718 + 0.5;
	return vec2(angle, radius);
}

vec3 vfez_prismatic(float phase) {
	// Smooth saturated 7-color spectral cycle (red -> orange -> gold -> emerald -> cyan -> indigo -> violet).
	vec3 shift = vec3(0.0, 0.3333, 0.6667);
	vec3 rgb = 0.55 + 0.45 * cos(6.28318530718 * (vec3(phase) + shift));
	return clamp(rgb * 1.18, vec3(0.0), vec3(1.4));
}

float vfez_fresnel(vec3 normal_vec, vec3 view_vec, float power_val) {
	float ndv = clamp(abs(dot(normalize(normal_vec), normalize(view_vec))), 0.0, 1.0);
	return pow(1.0 - ndv, max(power_val, 0.05));
}

