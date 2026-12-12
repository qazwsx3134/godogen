shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.36;
uniform float softness : hint_range(0.1, 1.0) = 0.55;
uniform vec4 tint : source_color = vec4(0.07, 0.05, 0.09, 1.0);

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.18, 1.32);
	float dist = length(centered);
	float vig = smoothstep(0.42, 0.42 + softness, dist);
	COLOR = vec4(tint.rgb, vig * strength);
}
