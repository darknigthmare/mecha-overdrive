shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, blend_add, depth_draw_never;
uniform float t;
uniform bool linked;
void fragment() {
	float pulse=cos(17.0*t+UV.y*5.0+UV.x*6.2832);
	float ray=pow(max(0.0,cos(UV.x*62.832)),4.0);
	float facing=abs(dot(NORMAL,VIEW));
	float base=pow(clamp(UV.y,0.0,1.0),2.1);
	vec3 core=linked ? vec3(0.05,0.96,0.63) : vec3(1.0,0.22,0.03);
	ALBEDO=mix(core,vec3(1.0,0.94,0.72),base*0.71);
	ALPHA=base*(0.30+0.17*pulse+0.21*ray+0.18*facing)*smoothstep(1.0,5.0,length(VERTEX));
}
