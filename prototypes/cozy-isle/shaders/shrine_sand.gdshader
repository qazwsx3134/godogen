shader_type spatial;
render_mode cull_back;

// 借鏡 glsl-studies 程序石材／枯山水波紋：神社與鳥居放下時自動補鋪的白砂石板參道
uniform vec4 sand_light : source_color = vec4(0.92, 0.89, 0.82, 1.0);
uniform vec4 sand_dark : source_color = vec4(0.82, 0.78, 0.70, 1.0);
uniform vec4 stone_color : source_color = vec4(0.68, 0.67, 0.64, 1.0);
uniform float pixel_steps = 24.0;

void fragment() {
	vec2 p_uv = floor(UV * pixel_steps) / pixel_steps;
	// 枯山水耙紋
	float rake = sin(p_uv.y * 42.0 + sin(p_uv.x * 8.0) * 0.6) * 0.5 + 0.5;
	vec3 col = mix(sand_dark.rgb, sand_light.rgb, rake * 0.65 + 0.35);

	// 中央微縮踏石參道
	vec2 center_d = abs(p_uv - vec2(0.5, 0.5));
	float stepping_stone = step(center_d.x, 0.22) * step(fract(p_uv.y * 2.0 + 0.15), 0.72);
	float stone_edge = step(0.18, center_d.x) * stepping_stone;
	col = mix(col, stone_color.rgb, stepping_stone * 0.85);
	col = mix(col, sand_dark.rgb * 0.8, stone_edge * 0.45);

	ALBEDO = col;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
