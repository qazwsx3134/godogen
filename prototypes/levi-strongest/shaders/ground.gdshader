shader_type spatial;
// Arena floor: tiled painted grass plus the 2D ground marks (telegraph circles, aim arrow, gate, trails) rendered by
// the Decals SubViewport, mapped 1:1 onto the playfield. Marks also glow a little so lighting does not drown them.

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D decals : source_color, filter_linear, repeat_disable;
uniform vec2 tiles = vec2(2.25, 4.0);
uniform vec4 grass_tint : source_color = vec4(1.0);
uniform float mark_glow = 0.45;

void fragment() {
	vec3 g = texture(grass, UV * tiles).rgb * grass_tint.rgb;
	vec4 d = texture(decals, UV);
	ALBEDO = mix(g, d.rgb, d.a);
	EMISSION = d.rgb * d.a * mark_glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
