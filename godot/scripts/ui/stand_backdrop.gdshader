shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform float seam=0.56;
uniform float defocus=1.7;
void fragment() {
	vec2 uv=SCREEN_UV;
	// Align the far lip of the inspection bay to the edge of the real deck.
	uv.y = 0.794+(uv.y-seam)*min(0.86,0.79/seam);
	uv.x = 0.5+(uv.x-0.5)*0.966;
	vec3 room=textureLod(plate,uv,defocus).rgb;
	float foot=smoothstep(seam-0.06,seam,SCREEN_UV.y);
	vec3 pigment=mix(room*0.88,vec3(0.068,0.073,0.076),foot*0.69);
	ALBEDO=OUTPUT_IS_SRGB?pigment:mix(room*0.76,vec3(0.0045),foot*0.69);
}
