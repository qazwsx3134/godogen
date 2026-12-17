shader_type spatial;
render_mode cull_back;

// 附圖風格連續清澈水塘（不透明渲染確保 100% 永不隱形！）：
// 莫蘭迪青綠水色 + 細緻同心水波圓環 + 柔和陽光閃光 + 自然水岸泛白微沫
uniform vec2 cursor = vec2(-2.0);
uniform float grid_cells = 12.0;
uniform float pixels_per_cell = 22.0;
uniform vec4 shallow_color : source_color = vec4(0.21, 0.52, 0.49, 1.0);
uniform vec4 deep_color : source_color = vec4(0.09, 0.33, 0.34, 1.0);
uniform vec4 ripple_color : source_color = vec4(0.84, 0.96, 0.95, 1.0);

void fragment() {
	vec2 world_uv = UV * grid_cells;
	vec2 p_uv = floor(world_uv * pixels_per_cell) / pixels_per_cell;
	float t = TIME * 0.95;

	// A ring dies inside its own tile, so the crest never wraps at a seam.
	vec2 tile = p_uv * 0.48;
	float seed = fract(sin(dot(floor(tile), vec2(27.13, 61.7))) * 437.53);
	float age = fract(t * 0.29 + seed);
	vec2 center = vec2(0.40 + seed * 0.2, 0.56 - seed * 0.12);
	float radius = length(fract(tile) - center);
	float crest = 1.0 - smoothstep(0.006, 0.025, abs(radius - age * 0.37));
	float fine_ring = crest * smoothstep(0.0, 0.13, age) * (1.0 - smoothstep(0.38, 1.0, age));

	// 柔和像素水波閃點（夜晚微光）
	float shimmer = smoothstep(0.78, 0.93, sin(p_uv.x * 9.0 + t * 1.3) * cos(p_uv.y * 13.0 - t * 0.8));
	float depth_var = sin(p_uv.x * 1.6 + cos(p_uv.y * 1.4)) * 0.5 + 0.5;

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(0.35 + depth_var * 0.45 + shimmer * 0.25, 0.0, 1.0));
	col = mix(col, ripple_color.rgb, clamp(fine_ring * 0.62 + shimmer * 0.32, 0.0, 1.0));

	ALBEDO = col;
	EMISSION = vec3(0.09,0.16,0.14) * (1.0 - smoothstep(0.39,0.48,length(world_uv-cursor)));
	ROUGHNESS = 0.16;
	METALLIC = 0.06;
}
