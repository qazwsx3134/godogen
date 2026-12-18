shader_type spatial;
// Stone for the 50 m walls: staggered courses laid out in world metres, each block a little lighter or darker, mortar
// joints, a darker damp band near the ground and rain streaks from the top. No texture, so any wall size tiles the same.
// Far away the joints blend into one tone: thinner than a pixel they would shimmer.
render_mode cull_back;

uniform vec4 stone : source_color = vec4(0.70, 0.66, 0.58, 1.0);
uniform vec4 mortar : source_color = vec4(0.42, 0.40, 0.36, 1.0);
uniform vec2 block = vec2(4.0, 1.6); // metres
uniform float joint = 0.08; // metres
uniform float damp_height = 10.0; // metres of darker stone above the ground
uniform float streaks = 0.0; // how dark the rain streaks get

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = abs(wnorm.y) > 0.8 ? wpos.xz : (abs(wnorm.x) > abs(wnorm.z) ? wpos.zy : wpos.xy);
	vec2 uv = p / block;
	uv.x += 0.5 * mod(floor(uv.y), 2.0);
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float edge = min(min(f.x, 1.0 - f.x) * block.x, min(f.y, 1.0 - f.y) * block.y);
	float far = smoothstep(0.15, 0.6, max(length(dFdx(p)), length(dFdy(p))));
	float m = mix(smoothstep(joint * 0.5, joint, edge), 0.9, far);
	vec3 c = mix(mortar.rgb, stone.rgb * (0.88 + 0.24 * mix(hash(cell), 0.5, far)), m);
	float run = vnoise(vec2(p.x * 0.55, p.y * 0.035)) * 0.65 + vnoise(vec2(p.x * 2.1, p.y * 0.06)) * 0.35;
	c *= 1.0 - streaks * smoothstep(0.45, 0.8, run) * (0.35 + 0.65 * smoothstep(0.0, 50.0, wpos.y));
	c *= mix(0.72, 1.0, smoothstep(0.0, damp_height, wpos.y));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
