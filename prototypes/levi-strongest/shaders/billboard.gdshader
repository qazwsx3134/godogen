shader_type spatial;
// 2.5D character billboard (skill sprite-actors-3d §3, §5, §6): quad with its origin at the feet, turned toward the
// camera around Y with the top leaning toward the camera's up by `lean`. Opaque alpha-scissor (no sorting), unshaded,
// hit flash, hit squash and a walking bob. HD art: linear filtering with mipmaps (the kit shader is pixel-art only).
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float lean : hint_range(0.0, 1.0) = 0.35;
uniform float facing = 1.0;       // -1 mirrors the art
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float squash = 0.0;       // 0..1 hit squash
uniform float bob = 0.0;          // 0..1 walk bob amount, uses `phase`
uniform float phase = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;  // 1 = solid; below, a dither dissolves it (death)
uniform float tilt = 0.0;         // radians, roll around the view axis (flying pose)
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, lean));
	vec3 back = cross(right, up);
	float b = sin(phase) * bob;
	float sx = (1.0 + 0.35 * squash) * (1.0 - 0.6 * b);
	float sy = (1.0 - 0.3 * squash) * (1.0 + b);
	vec2 p = VERTEX.xy * vec2(sx, sy);
	// Roll around the body centre (half height).
	vec2 c = vec2(0.0, 0.5);
	p = c + mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * (p - c);
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 world = MODEL_MATRIX[3].xyz + right * p.x * scale.x + up * p.y * scale.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	UV.x = facing < 0.0 ? 1.0 - UV.x : UV.x;
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5) discard;
	// Ordered dither for the fade so it stays opaque (no sorting).
	const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 cell = ivec2(mod(floor(FRAGCOORD.xy), 4.0));
	if (fade < 1.0 && (BAYER[cell.x + cell.y * 4] + 0.5) / 16.0 >= fade) discard;
	ALBEDO = mix(c.rgb * tint.rgb, flash_color.rgb, flash);
}
