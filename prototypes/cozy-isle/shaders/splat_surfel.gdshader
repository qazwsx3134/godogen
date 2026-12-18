// Gaussian splats drawn as oriented surfels (one quad per splat, MultiMesh instance).
// ponytail: alpha scissor instead of sorted alpha blending, so no per-frame depth sort and
// shadows work; the cost is a crisp disc edge. Sorted blending only if soft volumetric splats
// (photo scans with fog/hair) are ever needed.
shader_type spatial;
render_mode cull_disabled;

uniform float cutoff : hint_range(0.05, 0.95) = 0.35;

void fragment() {
	// Quad spans ±2 sigma; r = 1 at the quad edge.
	vec2 d = (UV - 0.5) * 4.0;
	float g = exp(-0.5 * dot(d, d)) * COLOR.a;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	ALPHA = g;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
}
