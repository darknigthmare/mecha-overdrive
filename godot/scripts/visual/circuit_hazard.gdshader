shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 tint : source_color;

void fragment() {
	// Parallel hatching reads as a hazard, distinct from forward boost arrows.
	float edge = min(UV.x, 1.0 - UV.x);
	float outer = 1.0 - smoothstep(0.055, 0.065, edge);
	float hatch = smoothstep(0.05, 0.18, sin(62.83 * UV.y + 44.0 * UV.x));
	float fence = 1.0 - smoothstep(0.008, 0.016, edge);
	float signal = max(fence, outer * hatch);
	ALBEDO = mix(tint, vec3(1.0, 0.47, 0.07), signal);
	ALPHA = 0.12 + 0.065 * hatch + signal * 0.65;
}
