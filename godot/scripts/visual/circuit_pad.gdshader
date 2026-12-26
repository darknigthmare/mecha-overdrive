shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 accent : source_color;
uniform bool grid = false;
void fragment() {
	vec2 d = abs(UV - 0.5);
	float border = max(d.x, d.y);
	if (grid) {
		// Open rear, painted corners and a discrete centre registration mark.
		if (border < 0.47 || UV.y > 0.98 || (d.y < 0.25 && d.x > 0.39)) { discard; }
		ALBEDO = mix(accent, vec3(1.0), 0.46) + accent * 0.34;
	} else {
		float phase = fract(UV.y * 3.0 - d.x * 1.5);
		float mark = smoothstep(0.13, 0.19, phase) * (1.0 - smoothstep(0.47, 0.54, phase));
		float lit = max(mark, step(0.45, d.x));
		ALBEDO = mix(vec3(0.035, 0.064, 0.09), accent, lit);
		ALBEDO += accent * (1.25 * lit + 0.08) + vec3(0.42) * mark;
	}
}
