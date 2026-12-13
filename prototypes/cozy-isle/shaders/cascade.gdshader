shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float x = floor(UV.x * 42.0);
	float y = floor(UV.y * 64.0) / 64.0;
	float seed = fract(sin(x * 17.13) * 481.71);
	float drop = fract(y * (1.1 + seed) - TIME * (1.3 + seed) + seed);
	float strand = smoothstep(0.75, 1.0, drop) * seed * 0.43;
	float spray = smoothstep(0.81, 1.0, y + 0.09 * sin(TIME * 6.0 + x));
	float foam = clamp(strand + spray + 0.4 * (1.0 - smoothstep(0.0, 0.1, y)), 0.0, 1.0);
	ALBEDO = mix(vec3(0.024,0.25,0.26) * (0.73 + 0.5 * seed), vec3(0.49,0.78,0.72), foam);
	EMISSION = ALBEDO * 0.19;
	ROUGHNESS = 0.42;
}
