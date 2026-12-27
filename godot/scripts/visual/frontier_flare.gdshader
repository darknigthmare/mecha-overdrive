shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;

uniform sampler2D veil : repeat_enable, filter_linear_mipmap;
uniform float time;
uniform bool beam;
uniform bool cinders;
uniform vec3 tint : source_color;
uniform float phase;
uniform float extent = 1.0;
varying float h;
varying float seed;

void vertex() {
	h = clamp(0.5+VERTEX.y/extent,0.0,1.0);
	seed = INSTANCE_CUSTOM.r;
	if (cinders) {
		// Closed-form path for every spark. No simulation to desynchronise
		// while a recording seeks backwards or a pilot reads the log.
		h = fract(time*(0.39+0.22*INSTANCE_CUSTOM.b)+seed);
		float lift = 4.0*h*(1.0-h)*(11.0+12.0*INSTANCE_CUSTOM.a);
		VERTEX.y += lift;
		VERTEX.xz += vec2(0.8*h*h,h*(-0.55+INSTANCE_CUSTOM.b)) - vec2(0.0,2.4*h);
	} else if (!beam) {
		VERTEX.xz += h*h*vec2(0.95*sin(phase+time+h*6.0)+3.6,0.82*sin(h*4.3-time*0.52));
		VERTEX.y *= 1.0+0.14*sin(time*1.72+phase);
	}
}

void fragment() {
	vec3 color = tint;
	float fade = 1.0-smoothstep(0.25,1.0,h);
	if (beam) {
		float face = clamp(abs(dot(VIEW,NORMAL)),0.0,1.0);
		float haze = texture(veil,UV*vec2(2.0,0.42)-vec2(time*0.06,phase)).r;
		fade *= (0.25+0.47*haze)*smoothstep(0.0,0.48,face)*(1.0-smoothstep(0.0,0.88,h));
	} else if (cinders) {
		color = mix(tint,vec3(1.0,0.15,0.018),h);
		fade = 0.94*smoothstep(0.0,0.08,h)*(1.0-smoothstep(0.52,0.99,h));
	} else {
		vec2 drift = vec2(0.0,0.37*time+phase);
		float seam = texture(veil,UV*vec2(2.0,0.59)+drift).g;
		float detail = texture(veil,UV*vec2(4.0,1.07)+1.62*drift).r;
		float tongue = smoothstep(0.01,0.23,0.52*seam+0.56*detail+0.082-0.19*h);
		color = mix(tint,tint*vec3(1.0,0.13,0.04),smoothstep(0.0,0.73,h));
		fade = tongue*0.86*(1.0-smoothstep(0.0,0.94,h)) + 0.87*(1.0-smoothstep(0.0,0.31,h));
	}
	ALBEDO = color;
	ALPHA = fade * (cinders ? 0.68 : beam ? 0.49 : 0.28) * smoothstep(3.0,14.0,length(VERTEX));
}
