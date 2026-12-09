shader_type canvas_item;
// Vertical gradient for damage digits. damage_number.gd draws the fill glyphs in a marker colour
// (magenta = normal, cyan = critical); everything else (white outline, burst) passes through unchanged.

uniform vec4 normal_top : source_color = vec4(1.0, 0.48, 0.0, 1.0);
uniform vec4 normal_bottom : source_color = vec4(1.0, 0.88, 0.29, 1.0);
uniform vec4 critical_top : source_color = vec4(0.9, 0.05, 0.2, 1.0);
uniform vec4 critical_bottom : source_color = vec4(1.0, 0.62, 0.75, 1.0);
uniform float gradient_top = -12.0;
uniform float gradient_bottom = 10.0;

varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	float t = clamp((local_y - gradient_top) / (gradient_bottom - gradient_top), 0.0, 1.0);
	if (COLOR.r > 0.98 && COLOR.g < 0.02 && COLOR.b > 0.98) {
		COLOR.rgb = mix(normal_top.rgb, normal_bottom.rgb, t);
	} else if (COLOR.r < 0.02 && COLOR.g > 0.98 && COLOR.b > 0.98) {
		COLOR.rgb = mix(critical_top.rgb, critical_bottom.rgb, t);
	}
}
