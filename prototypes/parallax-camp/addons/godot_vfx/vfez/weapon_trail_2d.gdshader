shader_type canvas_item;
render_mode unshaded;

uniform int shape : hint_enum("Blade", "Arrow", "Orb", "Ring") = 0;
uniform vec4 tint : source_color = vec4(1.0, 0.58, 0.24, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float blade_inner = 0.30;
uniform sampler2D arc_art : source_color, hint_default_transparent, filter_nearest;
uniform float blade_half_angle = 1.047198;
uniform vec2 ring_radii = vec2(0.29, 0.83);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float mask;
	float core;
	if (shape == 0) {
		float angle = atan(p.y, p.x);
		float sweep = clamp(0.5 + angle / (2.0 * blade_half_angle), 0.0, 1.0);
		float edge = 1.0 - smoothstep(blade_half_angle - 0.10, blade_half_angle, abs(angle));
		float band = smoothstep(blade_inner, blade_inner + 0.07, radius)
			* (1.0 - smoothstep(0.94, 1.0, radius)) * edge;
		float rim = abs(radius - mix(0.75, 0.87, sweep));
		float stroke = 1.0 - smoothstep(0.04, 0.17, rim);
		vec4 accent = texture(arc_art, vec2(1.0 - p.x, UV.y));
		mask = band * max(0.38 + stroke * 0.62, accent.a);
		core = band * max(1.0 - smoothstep(0.025, 0.065, rim), accent.a * 0.8);
	} else if (shape == 1) {
		float shaft = abs(p.y) + 0.02 * abs(p.x);
		float taper = smoothstep(-1.0, 0.48, p.x) * (1.0 - smoothstep(0.85, 1.0, p.x));
		float arrow = (1.0 - smoothstep(0.11, 0.27, abs(p.y) + abs(p.x - 0.68) * 0.8));
		mask = max((1.0 - smoothstep(0.07, 0.25, shaft)) * taper, arrow);
		core = (1.0 - smoothstep(0.025, 0.1, shaft)) * taper;
	} else if (shape == 2) {
		float ray = min(abs(p.x), abs(p.y));
		mask = max(1.0 - smoothstep(0.11, 0.76, radius),
			(1.0 - smoothstep(0.028, 0.13, ray)) * (1.0 - smoothstep(0.25, 0.98, radius)));
		core = 1.0 - smoothstep(0.05, 0.29, radius);
	} else {
		float distance_to_ring = abs(radius - mix(ring_radii.x, ring_radii.y, progress));
		mask = 1.0 - smoothstep(0.025, 0.14, distance_to_ring);
		if (ring_radii.x > 0.8) { mask = max(mask, 0.33 * (1.0 - smoothstep(0.9, 1.0, radius))); }
		core = 1.0 - smoothstep(0.008, 0.046, distance_to_ring);
	}
	vec4 modulation = COLOR;
	COLOR = vec4(mix(tint.rgb, vec3(1.0, 0.98, 0.90), core) * modulation.rgb,
		mask * modulation.a * tint.a);
}
