shader_type spatial;
uniform sampler2D pattern : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 pigment : source_color = vec4(1.0);
uniform mat3 model_axes;
uniform bool shingles = false;
varying vec3 local;
varying vec3 face;
void vertex() {
	local = model_axes * VERTEX;
	face = normalize(model_axes * NORMAL);
}
void fragment() {
	vec3 n = abs(face);
	vec2 uv = n.x > n.z ? local.zy : local.xy;
	if (n.y > max(n.x,n.z) && !shingles) { uv = local.xz; }
	if (shingles) { uv.y /= max(0.45, length(n.xz)); }
	vec2 texel = floor(uv * 64.0) / 64.0;
	float detail = textureGrad(pattern, texel * 1.35, dFdx(uv)*1.35, dFdy(uv)*1.35).g;
	float lightness = floor(clamp(detail * 1.7, 0.0, 1.0) * 7.0) / 7.0;
	vec3 color = pigment.rgb * (0.73 + lightness * 0.96);
	if (shingles) {
		float row = floor(texel.y * 7.0);
		vec2 tile = fract(vec2(texel.x * 6.0 + row * 0.5, texel.y * 7.0));
		color *= 0.61 + 0.39 * step(0.18,tile.y) * step(0.09,tile.x);
		color += vec3(0.032,0.046,0.019) * smoothstep(0.76,1.0,lightness);
	}
	ALBEDO = color;
	ROUGHNESS = 0.89;
}
