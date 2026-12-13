shader_type spatial;
uniform sampler2D rock : source_color, filter_nearest_mipmap, repeat_enable;
varying vec3 pos;
varying vec3 face;
void vertex() {
	pos = VERTEX;
	face = NORMAL;
}
void fragment() {
	vec3 p = floor(pos * 18.0) / 18.0;
	vec2 uv = abs(face.x) > abs(face.z) ? p.zy : p.xy;
	float depth = -p.y - 0.36;
	float warp = sin(p.x * 1.8 + p.z * 0.7) + sin(p.z * 2.0 - p.x * 0.65);
	float grain = texture(rock, uv * 0.36).g;
	float ridge = depth + warp * 0.15 + grain * 0.49;
	float beds = fract(ridge * 0.64);
	vec3 basalt = mix(vec3(0.069,0.102,0.105),vec3(0.21,0.235,0.20),smoothstep(0.03,0.55,grain));
	basalt *= 0.72 + 0.28 * smoothstep(0.04,0.16,beds);
	vec3 earth = mix(vec3(0.11,0.065,0.038),vec3(0.26,0.17,0.092),grain);
	vec3 moss = mix(vec3(0.028,0.087,0.054),vec3(0.105,0.226,0.088),grain);
	vec3 surface = mix(earth,basalt,smoothstep(0.64,1.38,ridge));
	surface = mix(surface,moss,1.0-smoothstep(0.14,0.59,ridge + warp*0.16));
	ALBEDO = surface * (1.0 - smoothstep(1.0,14.0,depth)*0.58);
	// Cool bounce from the mist beneath the island brings out the strata.
	EMISSION = ALBEDO * vec3(0.18,0.21,0.24) * (0.75 + face.y * 0.25);
	ROUGHNESS = 0.97;
}
