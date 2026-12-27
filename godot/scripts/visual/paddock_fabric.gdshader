shader_type spatial;
// A dark textile grain keeps the team stripes legible under the pit lamps.
// One pass for the stitched panels and brushed clasps, including the podium.
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 panel = texture(weave, UV * vec2(1.0, 0.62)).rgb;
	float grain = dot(panel, vec3(0.24, 0.66, 0.10));
	vec3 dye = COLOR.rgb * (0.65 + 0.35 * COLOR.rgb);
	ALBEDO = dye * (0.49 + grain * 0.51);
	METALLIC = 0.15 + grain * 0.28;
	ROUGHNESS = 0.79 - 0.35 * grain;
	EMISSION = dye * 0.16;
}
