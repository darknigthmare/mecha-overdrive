shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float strength = 1.0;
varying float height;
void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 2.0);
	float scan = 0.5 + 0.5 * sin(height * 35.0);
	ALBEDO = mix(vec3(0.035, 0.44, 0.58), vec3(0.32, 1.0, 0.90), rim + 0.21 * scan);
	ALPHA = strength * (0.12 + 0.41 * rim + 0.12 * scan);
}
