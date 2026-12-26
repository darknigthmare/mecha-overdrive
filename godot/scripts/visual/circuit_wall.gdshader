shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D panel : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 accent : source_color;
void fragment() {
	vec3 sample_led = texture(panel, UV).rgb;
	float arrow = smoothstep(0.35, 0.85, sample_led.r) * COLOR.r;
	float trim = step(0.935, UV.y) + (1.0 - step(0.038, UV.y));
	float light = max(arrow, trim);
	float led = smoothstep(0.255, 0.32, UV.y) * (1.0 - smoothstep(0.67, 0.74, UV.y));
	vec3 enamel = mix(sample_led, vec3(0.045, 0.06, 0.085), led * (1.0 - COLOR.r));
	ALBEDO = enamel * 0.63 + accent * (light * 1.42 + led * 0.05) + vec3(0.27) * arrow;
}
