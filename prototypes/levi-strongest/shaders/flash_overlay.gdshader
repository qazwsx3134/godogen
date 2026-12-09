shader_type spatial;
// Hit flash on a 3D model: drawn over every surface as material_overlay, adds white by `flash` (0..1).
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = flash;
}
