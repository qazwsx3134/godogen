shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float grid_cells = 12.0;
uniform float line_width = 0.032;
uniform vec4 line_color : source_color = vec4(1.0, 0.97, 0.88, 0.32);
uniform float opacity = 0.0;

void fragment() {
	vec2 g = UV * grid_cells;
	vec2 cell = abs(fract(g - 0.5) - 0.5) / fwidth(g);
	float line = 1.0 - min(min(cell.x, cell.y), 1.0);
	float edge = max(step(0.992, UV.x) + step(UV.x, 0.008), step(0.992, UV.y) + step(UV.y, 0.008));
	float mask = clamp(max(line * 0.85, edge), 0.0, 1.0);
	ALBEDO = line_color.rgb;
	ALPHA = mask * line_color.a * opacity;
}
