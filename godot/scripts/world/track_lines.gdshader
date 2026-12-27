shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// The service side has a solid diamond. The fast path uses open chevrons.
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float edge = smoothstep(0.88, 0.93, x);
	if (UV2.x > 0.5) {
		float diamond = x + abs(UV.y / 4.0 - 1.0);
		float mark = max(edge, max(1.0 - smoothstep(0.06, 0.1, abs(diamond - 0.66)), step(diamond, 0.3)));
		ALBEDO = mix(vec3(0.01, 0.09, 0.16), vec3(0.09, 1.1, 1.4), mark);
		ALPHA = 0.94;
	} else {
		float v = mod(UV.y + x * 2.0, 11.0);
		float mark = max(edge, step(x, 0.68) * step(v, 1.05));
		ALBEDO = mix(vec3(0.23, 0.08, 0.015), vec3(1.35, 0.73, 0.07), mark);
		ALPHA = mix(0.22, 0.92, mark);
	}
}
