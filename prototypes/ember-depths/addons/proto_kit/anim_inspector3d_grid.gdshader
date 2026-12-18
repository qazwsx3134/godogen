shader_type spatial;
render_mode unshaded;
// Ground for anim_inspector3d: 0.5 m cells, 1 m lines darker, the world axes tinted (x red, z blue).
uniform vec3 floor_color : source_color = vec3(0.34, 0.36, 0.39);
uniform vec3 line_color : source_color = vec3(0.16, 0.17, 0.19);
uniform float cell = 0.5;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float lines(vec2 p) {
	vec2 g = abs(fract(p - 0.5) - 0.5) / fwidth(p);
	return 1.0 - min(min(g.x, g.y), 1.0);
}

void fragment() {
	vec3 c = mix(floor_color, line_color, lines(world.xz / cell) * 0.45);
	c = mix(c, line_color, lines(world.xz));
	vec2 axis = abs(world.xz) / fwidth(world.xz);
	c = mix(c, vec3(0.75, 0.25, 0.25), 1.0 - min(axis.y, 1.0));  // x axis (z = 0)
	c = mix(c, vec3(0.25, 0.4, 0.8), 1.0 - min(axis.x, 1.0));   // z axis (x = 0)
	ALBEDO = c;
}
