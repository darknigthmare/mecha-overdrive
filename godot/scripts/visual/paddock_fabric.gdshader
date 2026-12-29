shader_type spatial;
// A dark textile grain keeps the team stripes legible under the pit lamps.
// One pass for the stitched panels and brushed clasps, including the podium.
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 panel = texture(weave, UV * vec2(1.0, 0.62)).rgb;
	float grain = dot(panel, vec3(0.24, 0.66, 0.10));
	vec3 dye = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float rim = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	ALBEDO = dye * (0.68 + grain * 0.32) + vec3(0.06,0.08,0.09)*rim*rim;
	METALLIC = 0.15 + grain * 0.28;
	ROUGHNESS = 0.79 - 0.35 * grain;
	EMISSION = dye * 0.08;
}
