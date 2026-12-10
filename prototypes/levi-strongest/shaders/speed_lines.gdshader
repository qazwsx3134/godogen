shader_type canvas_item;
// Cut-in banner background: dark band with horizontal speed streaks rushing right.

uniform vec4 base : source_color = vec4(0.05, 0.07, 0.12, 0.92);
uniform vec4 streak_color : source_color = vec4(0.75, 0.9, 1.0, 0.6);
uniform float speed = 2.5;
uniform float rows = 26.0;

void fragment() {
	float row = floor(UV.y * rows);
	float h = fract(sin(row * 91.7) * 4375.85);
	float x = fract(UV.x * (0.6 + h) - TIME * speed * (0.5 + h) + h * 7.0);
	float streak = smoothstep(0.0, 0.05, x) * (1.0 - smoothstep(0.05, 0.4, x)) * step(0.4, h);
	float edge = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	COLOR = vec4(mix(base.rgb, streak_color.rgb, streak * edge * streak_color.a), base.a);
}
