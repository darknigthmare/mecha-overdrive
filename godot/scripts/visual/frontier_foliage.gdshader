shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 window;
uniform int region;
uniform vec4 wakes[8]; // ground position and projected horizontal velocity
uniform int count;
uniform vec2 wind;
uniform float time;
uniform float storm;
uniform vec3 sun;
uniform float reach;
uniform bool still;
varying float height;
varying float variation;
varying float transmittance;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float gap = distance(CAMERA_POSITION_WORLD, base);
	float seed = fract(base.x*0.32439+base.z*0.73495);
	// Gradually sink distant foliage into the ground. Do not dither fingers of
	// vegetation across the view when an entire group enters the camera frustum.
	float growth = (1.0-smoothstep(reach*0.56,reach,gap)) * smoothstep(0.65,3.8,gap);
	vec2 bend = vec2(0.0);
	float down = 0.0;
	if (!still && gap < reach) {
		float wave = dot(base.xz,wind)*0.188+time*(1.9+storm*2.7);
		float sway = sin(wave)*0.07+cos(0.64*wave+seed*3.1)*0.075+0.07;
		bend = wind*(sway*(0.62+storm*1.50));
		for (int i=0;i<count;i++) {
			vec2 delta = base.xz-wakes[i].xy;
			if (dot(delta,delta)>1225.0) { continue; }
			vec2 back = -wakes[i].zw;
			float pace = length(back);
			back /= max(0.001,pace);
			float aft = clamp(dot(delta,back),0.0,pace*0.29);
			vec2 offset = delta-aft*back;
			float width = 4.3 + min(1.0,pace*0.012)*2.8+aft*0.15;
			float force = (1.0-smoothstep(width*0.25,width,length(offset))) * (1.0-smoothstep(0.5,max(1.0,pace*0.30),aft));
			bend += force*(offset*0.16+back*0.39);
			down = max(down,force);
		}
	}
	float top = UV.y;
	vec3 displacement = vec3(bend.x,-down*0.60,bend.y)*top;
	VERTEX = (VERTEX+displacement)*growth;
	VERTEX.y -= 0.45*(1.0-growth);
	height = top;
	variation = seed;
	vec3 ray = normalize(CAMERA_POSITION_WORLD-base+vec3(0.0,0.008,0.0));
	transmittance = pow(max(0.0,dot(-ray,sun)),4.0)*(1.0-storm*0.7);
}
void fragment() {
	vec2 cell = vec2(UV.x,1.0-UV.y);
	vec2 texcoord = mix(window.xy,window.zw,cell);
	vec4 albedo = texture(leaves,texcoord);
	float edge = smoothstep(0.0,0.06,min(UV.x,1.0-UV.x));
	if (albedo.a*edge < 0.48) { discard; }
	vec3 tint = albedo.rgb * mix(vec3(0.82,0.96,1.0),vec3(1.16,1.04,0.79),variation);
	ALBEDO = tint * mix(0.24,1.06,height) * (1.0-0.18*storm);
	ROUGHNESS = 0.74-0.19*storm;
	EMISSION = tint*height*(transmittance*0.51+0.03);
	if (region==3 || region==5) {
		float fruit = smoothstep(0.34,0.82,region==3 ? tint.r-tint.b : tint.b-tint.r);
		EMISSION += tint*fruit*height*0.69;
	}
}
