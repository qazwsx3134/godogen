shader_type spatial;
// The 50 m arena walls (view3d.tscn): staggered stone courses laid out in world metres, each block a little lighter or
// darker, mortar joints, and a darker damp band near the ground. No texture, so any wall size tiles the same.
render_mode cull_back;

uniform vec4 stone : source_color = vec4(0.70, 0.66, 0.58, 1.0);
uniform vec4 mortar : source_color = vec4(0.42, 0.40, 0.36, 1.0);
uniform vec2 block = vec2(4.0, 1.6); // metres
uniform float joint = 0.08; // metres
uniform float damp_height = 10.0; // metres of darker stone above the ground

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = abs(wnorm.x) > 0.5 ? wpos.zy : (abs(wnorm.z) > 0.5 ? wpos.xy : wpos.xz);
	vec2 uv = p / block;
	uv.x += 0.5 * mod(floor(uv.y), 2.0);
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float edge = min(min(f.x, 1.0 - f.x) * block.x, min(f.y, 1.0 - f.y) * block.y);
	float m = smoothstep(joint * 0.5, joint, edge);
	vec3 c = mix(mortar.rgb, stone.rgb * (0.88 + 0.24 * hash(cell)), m);
	c *= mix(0.72, 1.0, smoothstep(0.0, damp_height, wpos.y));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
