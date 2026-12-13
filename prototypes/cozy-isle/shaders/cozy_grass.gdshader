shader_type spatial;
render_mode cull_back;

// 附圖風格平滑有機地形 Shader：
// 依實際世界高度與坡度自然融合「水底泥沙 → 岸邊沙土 → 溫潤苔蘚草坡 → 陡坡自然岩壁」
uniform sampler2D ground_contact : filter_linear, repeat_disable, hint_default_black;
uniform vec2 cursor = vec2(-2.0);
uniform float grid_cells = 12.0;
uniform float pixels_per_cell = 24.0;
uniform vec4 grass_a : source_color = vec4(0.33, 0.54, 0.34, 1.0);
uniform vec4 grass_b : source_color = vec4(0.22, 0.41, 0.30, 1.0);
uniform vec4 grass_light : source_color = vec4(0.52, 0.65, 0.42, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.27, 0.39, 0.26, 1.0);
uniform vec4 sand_bank : source_color = vec4(0.69, 0.62, 0.47, 1.0);
uniform vec4 pond_mud : source_color = vec4(0.34, 0.44, 0.40, 1.0);
uniform vec4 rock_cliff : source_color = vec4(0.50, 0.49, 0.46, 1.0);
uniform vec4 rock_dark : source_color = vec4(0.34, 0.34, 0.33, 1.0);

varying vec3 local_pos;
varying vec3 local_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	local_pos = VERTEX;
	local_nrm = normalize(NORMAL);
}

void fragment() {
	vec2 world_cell = UV * grid_cells;
	vec2 px_id = floor(world_cell * pixels_per_cell);
	float r = hash21(px_id);

	// 1. 柔和苔蘚草地
	float moss = smoothstep(-0.9, 0.9, sin(world_cell.x * 1.7 + sin(world_cell.y)) + cos(world_cell.y * 2.3) + r * 0.45);
	vec3 grass_col = mix(grass_a.rgb, grass_b.rgb, moss);
	float patch_n = sin(world_cell.x * 0.85 + cos(world_cell.y * 0.72)) * 0.5 + 0.5;
	grass_col = mix(grass_col, grass_light.rgb, patch_n * 0.24);
	if (r > 0.87) {
		grass_col = mix(grass_col, grass_light.rgb, 0.40);
	} else if (r < 0.14) {
		grass_col = mix(grass_col, grass_dark.rgb, 0.36);
	}
	// 2. 陡峭坡面自動露出自然岩石（告別方塊階梯！）
	float slope = 1.0 - clamp(local_nrm.y, 0.0, 1.0);
	float rock_mask = smoothstep(0.16, 0.38, slope);
	vec3 rock_col = mix(rock_cliff.rgb, rock_dark.rgb, step(0.55, r) * 0.45);
	vec3 col = mix(grass_col, rock_col, rock_mask);

	// 3. 低於水岸線自動過渡成溫暖泥沙岸緣與深水塘底
	float bank_mask = 1.0 - smoothstep(-0.15, -0.025, local_pos.y);
	col = mix(col, sand_bank.rgb * (0.92 + r * 0.14), bank_mask * 0.88);
	float mud_mask = 1.0 - smoothstep(-0.34, -0.14, local_pos.y);
	col = mix(col, pond_mud.rgb, mud_mask * 0.90);

	float contact = texture(ground_contact, UV).r;
	float verge = smoothstep(0.04, 0.52, contact + (r - 0.5) * 0.07);
	col = mix(col, vec3(0.125, 0.095, 0.05), verge * 0.47);
	col *= 1.0 - smoothstep(0.15, 0.8, contact) * 0.63;
	vec2 wind = world_cell * 0.56 + vec2(TIME * 0.105, TIME * 0.046);
	float cloud = sin(wind.x + 0.65 * cos(wind.y)) + cos(1.37 * wind.y - wind.x * 0.42);
	ALBEDO = col * mix(vec3(1.0), vec3(0.82, 0.89, 0.96), smoothstep(0.45, 1.7, cloud));
	float hover = 1.0 - smoothstep(0.39, 0.48, length(world_cell - cursor));
	EMISSION = vec3(0.14, 0.19, 0.074) * hover;
	ROUGHNESS = mix(0.94, 0.86, rock_mask);
	METALLIC = 0.0;
}
