shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;

// 100% 兼容 Mobile 渲染器且不吃掉透明粒子/火焰/螢火蟲：只以 ALPHA 疊加極細深墨綠輪廓線！
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform float pixel_size : hint_range(1.0, 4.0) = 2.0;
uniform float outline_strength : hint_range(0.0, 1.0) = 0.56;
uniform float depth_threshold : hint_range(0.001, 0.05) = 0.0038;
uniform float luma_threshold : hint_range(0.05, 0.5) = 0.16;
uniform vec4 outline_color : source_color = vec4(0.09, 0.13, 0.12, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 vp = vec2(textureSize(screen_tex, 0));
	vec2 step_uv = pixel_size / vp;
	vec2 uv = (floor(SCREEN_UV / step_uv) + 0.5) * step_uv;

	float d_c = texture(depth_tex, uv).r;
	float edge = 0.0;
	if (d_c > 0.0005 && outline_strength > 0.01) {
		float d_r = texture(depth_tex, uv + vec2(step_uv.x, 0.0)).r;
		float d_l = texture(depth_tex, uv - vec2(step_uv.x, 0.0)).r;
		float d_u = texture(depth_tex, uv + vec2(0.0, step_uv.y)).r;
		float d_d = texture(depth_tex, uv - vec2(0.0, step_uv.y)).r;

		float d_diff = max(max(abs(d_c - d_r), abs(d_c - d_l)), max(abs(d_c - d_u), abs(d_c - d_d)));
		float depth_edge = smoothstep(depth_threshold * 0.45, depth_threshold * 1.5, d_diff);

		vec3 col = texture(screen_tex, uv).rgb;
		vec3 col_r = texture(screen_tex, uv + vec2(step_uv.x, 0.0)).rgb;
		vec3 col_u = texture(screen_tex, uv + vec2(0.0, step_uv.y)).rgb;
		float c_diff = max(length(col - col_r), length(col - col_u));
		float crease_edge = smoothstep(luma_threshold, luma_threshold + 0.25, c_diff) * 0.38;

		edge = clamp(max(depth_edge, crease_edge), 0.0, 1.0);
	}

	ALBEDO = outline_color.rgb;
	ALPHA = edge * outline_strength;
}
