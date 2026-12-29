shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float strength;
void fragment() {
	vec3 srgb = COLOR.rgb;
	float hot = smoothstep(0.7,0.96,max(max(srgb.r,srgb.g),srgb.b));
	vec3 base = OUTPUT_IS_SRGB ? srgb : pow(srgb,vec3(2.2));
	ALBEDO = base*mix(1.0,strength,hot);
}
