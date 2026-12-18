shader_type spatial;
// Arena floor: tiled painted grass plus the 2D ground marks (telegraph circles, aim arrow, gate, trails) rendered by
// the Decals SubViewport, mapped 1:1 onto the playfield. Marks also glow a little so lighting does not drown them.
// Two octaves of value noise break the tiling into lighter and darker patches, with worn dirt in places.

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D decals : source_color, filter_linear, repeat_disable;
uniform vec2 tiles = vec2(2.25, 4.0);
uniform vec4 grass_tint : source_color = vec4(1.0);
uniform bool courtyard = false;
uniform sampler2D streets : filter_linear, repeat_disable; // distance to the paving's edge: 0.5 = edge, 4 m range
uniform float mark_glow = 0.45;
uniform vec4 dirt : source_color = vec4(0.4, 0.35, 0.26, 1.0);
uniform float dirt_amount = 0.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * tiles;
	vec3 g = texture(grass, p).rgb * grass_tint.rgb;
	g *= 0.75 + 0.5 * (vnoise(p * 0.7) * 0.65 + vnoise(p * 2.9) * 0.35);
	g = mix(g, dirt.rgb, smoothstep(0.6, 0.85, vnoise(p * 0.4 + 7.0)) * dirt_amount);
	if (courtyard) {
		// Metres to the edge of the paving, negative on it. The same surface also receives aim decals.
		float road = (texture(streets, UV).r - 0.5) * 4.0;
		vec2 stones = UV * vec2(210.0, 480.0);  // 64 x 50 cm
		stones.x += 0.5 * mod(floor(stones.y), 2.0);
		vec2 edge = abs(fract(stones) - 0.5);
		float far = smoothstep(0.25, 1.0, max(length(dFdx(stones)), length(dFdy(stones))));  // joints thinner than a pixel shimmer
		float joint = mix(smoothstep(0.43, 0.49, max(edge.x, edge.y)), 0.15, far);
		float wear = vnoise(p * 9.0);
		vec3 stone = vec3(0.33, 0.29, 0.24) * (0.75 + 0.25 * mix(hash(floor(stones)), 0.5, far) + wear * 0.18);
		vec3 paving = stone * (1.0 - 0.32 * joint);
		paving *= 0.81 + 0.16 * smoothstep(-1.0, 0.0, road);
		paving += vec3(0.115, 0.094, 0.065) * (1.0 - smoothstep(0.26, 0.36, abs(road)));
		vec3 verge = mix(g, dirt.rgb, smoothstep(0.14, 0.7, wear));
		g = mix(paving, verge, smoothstep(0.35, 0.95, road + 0.35 * wear));
	}
	vec4 d = texture(decals, UV);
	ALBEDO = mix(g, d.rgb, d.a);
	EMISSION = d.rgb * d.a * mark_glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
