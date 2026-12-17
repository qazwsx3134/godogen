shader_type canvas_item;
// Local texels keep the rim fixed to the platform when the camera pans.
varying vec2 local;
varying float world_x;

void vertex() {
	local = VERTEX;
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

float noise1(float x) {
	return fract(sin(x * 17.73) * 1381.5);
}

void fragment() {
	float x = floor(world_x);
	float y = floor(local.y);
	float edge = min(local.x, REGION_RECT.z / TEXTURE_PIXEL_SIZE.x - local.x);
	float stone = noise1(floor(x * 0.09));
	float chip = noise1(floor(x * 0.32));
	float lip = floor(1.5 * chip + 1.5 * sin(x * 0.13) + 1.0);
	float belly = 20.0 + 3.0 * sin(x * 0.055) + stone * 4.0 + chip * 3.0;
	float depth = min(belly, 5.0 + 0.84 * edge + chip * 5.0);
	if (y < lip || y > depth) discard;
	if (y > depth - 2.0) {
		COLOR.rgb *= vec3(0.44, 0.45, 0.54);
	} else if (y > 14.0) {
		COLOR.rgb *= mix(vec3(0.99, 0.95, 0.94), vec3(0.53, 0.55, 0.68), smoothstep(14.0, max(15.0, depth), y));
	}
}
