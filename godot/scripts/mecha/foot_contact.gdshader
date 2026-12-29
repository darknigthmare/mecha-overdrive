shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A single batch per running gear. Instance alpha follows sole clearance.
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float falloff = 1.0 - smoothstep(0.27, 1.0, length(p));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * falloff;
}
