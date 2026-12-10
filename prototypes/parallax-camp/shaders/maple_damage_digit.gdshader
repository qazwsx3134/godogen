shader_type canvas_item;
// MapleStory-style damage digit shader:
// Applies a bottom-to-top 3-stop vertical gradient + subtle top gloss ONLY to the inner glyph fill
// (marked via sentinel vertex color), while leaving the outer dark rim, pure white inner border,
// and crit starburst untouched. Preserves MSDF anti-aliasing and parent modulate.a fade-out.

uniform vec4 grad_bottom : source_color = vec4(0.82, 0.16, 0.0, 1.0);
uniform vec4 grad_mid : source_color = vec4(1.0, 0.50, 0.02, 1.0);
uniform vec4 grad_top : source_color = vec4(1.0, 0.95, 0.40, 1.0);
uniform float y_top = -34.0;
uniform float y_bottom = 14.0;

varying float v_local_y;
varying float v_is_fill;

void vertex() {
	v_local_y = VERTEX.y;
	// Sentinel color (1.0, 0.0, 1.0) marks the inner glyph fill pass.
	v_is_fill = step(0.99, COLOR.r) * step(COLOR.g, 0.01) * step(0.99, COLOR.b);
	if (v_is_fill > 0.5) {
		COLOR = vec4(1.0, 1.0, 1.0, COLOR.a);
	}
}

void fragment() {
	if (v_is_fill > 0.5) {
		float t = clamp((y_bottom - v_local_y) / max(1.0, y_bottom - y_top), 0.0, 1.0);
		vec3 grad = t < 0.52
			? mix(grad_bottom.rgb, grad_mid.rgb, t / 0.52)
			: mix(grad_mid.rgb, grad_top.rgb, (t - 0.52) / 0.48);
		// Subtle glossy highlight along upper curve of MapleStory digits.
		float gloss = smoothstep(0.66, 0.86, t) * (1.0 - smoothstep(0.86, 1.0, t)) * 0.22;
		COLOR.rgb = clamp(grad + vec3(gloss), 0.0, 1.0);
	}
}
