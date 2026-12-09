shader_type canvas_item;
// Battle sprites (scripts/iso_view.gd): the texture times modulate, recoloured toward `tint` by its brightness
// (`tint_amount`, so one model can play Levi and every titan kind), and whitened by `flash` (0..1) when hit.

uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float luma = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, tint.rgb * luma * 2.2, tint_amount);
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c;
}
