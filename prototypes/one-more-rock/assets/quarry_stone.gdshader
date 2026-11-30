shader_type spatial;
uniform vec4 tint : source_color = vec4(0.9,0.83,0.70,1.);
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float hash_grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 4375.5453);
}
float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(
		mix(hash_grain(cell), hash_grain(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_grain(cell + vec2(0.0, 1.0)), hash_grain(cell + vec2(1.0)), f.x), f.y);
}
void fragment() {
	float bedding = pos.y * 5.5 + pos.x * 0.65 + sin(pos.z * 0.9) + 0.25 * sin(pos.x * 4.0 + pos.z);
	float seam = smoothstep(0.82,0.99,sin(bedding));
	float dust = (grain(vec2(pos.x + 0.47 * pos.z, pos.y + 0.33 * pos.z) * 34.0) - 0.5) * (1.0 - smoothstep(0.01,0.04,length(fwidth(pos))));
	ALBEDO = COLOR.rgb * tint.rgb * (1.03 - 0.18 * seam + dust * 0.19);
	ROUGHNESS = 0.94 - 0.15 * seam;
}
