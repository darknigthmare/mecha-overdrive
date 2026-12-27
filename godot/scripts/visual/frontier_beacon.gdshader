shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 tint : source_color;
uniform float time;
uniform float beam = 0.0;
uniform bool spring = false;
void fragment() {
	float t = fract(UV.x*32.0 - time*0.52);
	float fade = smoothstep(0.0,0.12,UV.y)*(1.0-smoothstep(0.16,1.0,UV.y));
	float scan = 0.5+0.5*cos(30.0*UV.y+time*5.0);
	float strip = 1.0-smoothstep(0.024,0.075,abs(UV.y-0.18));
	float pattern = smoothstep(0.03,0.13,t)*(1.0-smoothstep(0.71,0.78,t));
	float field = (0.082+0.18*scan)*fade + strip*(0.62+pattern*0.35) + 0.40*pattern*(1.0-smoothstep(0.0,0.028,abs(UV.y-0.32)));
	if (beam>0.5) {
		field = 0.32*pow(max(0.0,UV.y),0.78)*(0.75+0.25*scan);
	}
	if (spring) {
		float chevron = abs(fract(UV.x*18.0)-0.5);
		float lift = abs(fract(UV.y*2.3+chevron*0.86-time*1.12)-0.5);
		float lit = (1.0-smoothstep(0.07,0.15,lift))*smoothstep(0.0,0.18,UV.y)*(1.0-smoothstep(0.59,1.0,UV.y));
		field = max(field,lit*0.83);
	}
	ALBEDO = tint * 1.12;
	ALPHA = field * smoothstep(1.4,11.0,length(VERTEX));
}
