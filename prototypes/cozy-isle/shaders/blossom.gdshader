shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap;
void fragment() {
	vec4 leaf = texture(leaves, UV);
	float value = dot(leaf.rgb, vec3(0.24,0.66,0.10));
	ALBEDO = mix(vec3(0.28,0.14,0.19),vec3(0.95,0.64,0.69),smoothstep(0.08,0.89,value));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.95;
}
