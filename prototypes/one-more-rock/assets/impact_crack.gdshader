shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform float spread = 1.0;
uniform vec3 contact;
uniform vec3 tangent;
uniform vec3 bitangent;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.0015;
}

float fissure(vec2 p, vec2 a, vec2 b) {
	vec2 edge = b - a;
	float along = clamp(dot(p - a, edge) / dot(edge, edge), 0.0, 1.0);
	return length(p - a - edge * along);
}

void fragment() {
	vec3 delta = world_point - contact;
	if (dot(delta, delta) > 0.12 * spread * spread) { discard; }
	vec2 p = vec2(dot(delta, tangent), dot(delta, bitangent)) / spread;
	p.y += 0.004 * sin(94.0*p.x) + 0.002 * sin(180.0*p.x);
	float d = fissure(p, vec2(-0.21,0.13), vec2(-0.09,0.04));
	d = min(d, fissure(p, vec2(-0.09,0.04), vec2(-0.07,0.06)));
	d = min(d, fissure(p, vec2(-0.07,0.06), vec2(0.02,-0.02)));
	d = min(d, fissure(p, vec2(0.02,-0.02), vec2(0.10,-0.01)));
	d = min(d, fissure(p, vec2(0.10,-0.01), vec2(0.19,-0.12)));
	d = min(d, fissure(p, vec2(0.02,-0.02), vec2(-0.02,-0.17)));
	d = min(d, fissure(p, vec2(-0.09,0.04), vec2(-0.135,-0.06)));
	d = min(d, fissure(p, vec2(0.10,-0.01), vec2(0.165,0.075)));
	float width = max(0.002, 0.016 - length(p) * 0.055);
	if (d > width + 0.004) { discard; }
	ALBEDO = mix(vec3(0.048,0.033,0.022), vec3(0.58,0.47,0.34), smoothstep(0.55,1.0,d/width));
}
