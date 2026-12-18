shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled, specular_schlick_ggx;

// One skinned overlay replaces the hit flash pass. UV facets stay attached during motion.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 deep : source_color = vec3(0.20, 0.55, 0.74);
uniform vec3 frost : source_color = vec3(0.78, 0.97, 1.0);

void vertex() {
	VERTEX += NORMAL * 0.009;
}

void fragment() {
	vec2 p = UV * 33.0;
	p.x += p.y * 0.43;
	vec2 f = fract(p);
	vec2 cell = floor(p);
	float tri = step(1.0, f.x + f.y);
	float facet = fract(dot(cell, vec2(0.711, 0.397)) + tri * 0.37);
	float seam = min(min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)), abs(f.x + f.y - 1.0));
	float vein = (1.0 - smoothstep(0.0, 0.035, seam)) * smoothstep(0.56, 0.92, facet);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
	float glint = smoothstep(0.80, 0.99, dot(NORMAL, normalize(vec3(-0.4, 0.62, 0.65))) + 0.12 * facet);
	float crystal = clamp(rim + 0.38 * facet + 0.36 * glint + 0.36 * vein, 0.0, 1.0);
	ALBEDO = mix(deep, frost, crystal);
	ROUGHNESS = 0.19;
	SPECULAR = 0.74;
	EMISSION = frost * (rim * 0.44 + vein * 0.20 + glint * 0.18) + vec3(flash);
	ALPHA = clamp(0.48 + 0.14 * facet + 0.46 * rim + 0.15 * vein + flash, 0.0, 1.0);
}
