shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2DArray species : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D type_table : filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float plant_size = 0.27;
uniform float scatter = 0.32;
uniform float wind : hint_range(0.0, 2.0) = 0.65;
uniform bool ao = true;
uniform bool palette = true;
uniform bool shade = true;
uniform bool shake = false;
uniform bool outline = false;
uniform bool wind_field = false;
uniform sampler2D gusts : filter_linear, repeat_enable;
varying flat float layer;
varying vec3 color_scale;

float hash(float x) {
	float h = fract(x * 0.1031);
	h *= h + 33.33;
	return fract(h * (h + h));
}

void vertex() {
	float id = INSTANCE_CUSTOM.z + float(VERTEX_ID / 12);
	int kind = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 params = texelFetch(type_table, ivec2(0, kind), 0);
	float growth = INSTANCE_CUSTOM.y;
	vec3 p = VERTEX * ((0.8 + 0.4 * hash(id + 1.0)) * growth);
	p.y *= params.x;
	vec2 offset = UV2 * scatter;
	vec2 loc = MODEL_MATRIX[3].xz + MODEL_MATRIX[0].xz * offset.x + MODEL_MATRIX[2].xz * offset.y;
	float breeze = wind * params.y;
	if (wind_field) {
		breeze *= textureLod(gusts, loc * 0.04 - TIME * 0.015, 0.0).r;
	}
	if (breeze > 0.0) {
		float phase = dot(loc, vec2(1.7,0.6)) + TIME * 1.9;
		p.xz += vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[2].x) * (p.y * breeze * 0.19 * sin(phase));
	}
	if (shake) { p.z += 0.045 * p.y * sin(TIME * 13.0 + id); }
	layer = float(kind);
	color_scale = tint;
	if (palette) { color_scale *= texelFetch(type_table, ivec2(1,kind),0).rgb; }
	if (ao) { color_scale *= mix(params.z, 1.0, VERTEX.y); }
	if (shade) { color_scale *= 0.86 + 0.14 * hash(id + 2.0); }
	// Grass has no flower head. Collapse its transparent top before rasterization.
	if (kind == 3 && VERTEX_ID % 12 >= 8) { p = vec3(0.0); }
	VERTEX = p * plant_size + vec3(offset.x, 0.0, offset.y);
}

void fragment() {
	vec4 sample_color = texture(species, vec3(UV, layer));
	if (sample_color.a < 0.42) { discard; }
	vec3 rgb = sample_color.rgb * color_scale;
	if (outline) {
		vec2 step_uv = 1.0 / vec2(textureSize(species,0).xy);
		float edge = min(texture(species,vec3(UV+vec2(step_uv.x,0.0),layer)).a,
			texture(species,vec3(UV-vec2(step_uv.x,0.0),layer)).a);
		rgb *= mix(0.45,1.0,edge);
	}
	ALBEDO = rgb;
}
