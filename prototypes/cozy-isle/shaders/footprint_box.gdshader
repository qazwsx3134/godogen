shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform bool is_valid = true;
uniform vec2 footprint_size = vec2(1.0, 1.0);
uniform vec4 valid_color : source_color = vec4(0.68, 0.98, 0.82, 0.88);
uniform vec4 invalid_color : source_color = vec4(0.98, 0.36, 0.32, 0.92);

void fragment() {
	vec2 uv = UV * footprint_size;
	float bx = min(uv.x, footprint_size.x - uv.x);
	float by = min(uv.y, footprint_size.y - uv.y);
	float border_dist = min(bx, by);
	float border_thickness = 0.11;
	float border = 1.0 - smoothstep(border_thickness - 0.02, border_thickness, border_dist);

	if (is_valid) {
		// 有效落點：連續粗實線亮框 + 柔和底面發光（即使手指遮住中心也能看清外框）
		float fill = 0.16;
		ALBEDO = valid_color.rgb;
		ALPHA = clamp(max(border * valid_color.a, fill), 0.0, 1.0);
	} else {
		// 衝突格：虛線外框 + 斜紋交叉線（無色覺障礙也能靠形狀一眼辨識衝突）
		float diag1 = abs(fract((uv.x + uv.y) * 3.5) - 0.5);
		float diag2 = abs(fract((uv.x - uv.y) * 3.5) - 0.5);
		float hatch = max(1.0 - smoothstep(0.08, 0.12, diag1), 1.0 - smoothstep(0.08, 0.12, diag2));
		float dash = step(0.35, fract((uv.x + uv.y) * 4.0));
		float mask = max(border * max(dash, 0.45), hatch * 0.72);
		ALBEDO = invalid_color.rgb;
		ALPHA = clamp(mask * invalid_color.a, 0.0, 1.0);
	}
}
