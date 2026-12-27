shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;

uniform float clock=0.0;
uniform float span=302.0;
uniform bool riding=false;
uniform vec3 tint : source_color = vec3(1.0,0.22,0.41);
uniform sampler2D skin : source_color, filter_linear_mipmap,repeat_enable;
varying vec3 world_p;

void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float line(float at,float thickness) {
	return 1.0-smoothstep(thickness,thickness+max(fwidth(at)*0.8,0.045),abs(at));
}

void fragment() {
	vec2 p=vec2(abs(UV.x), min(UV.y,span-UV.y));
	float h=COLOR.r;
	float dist=distance(world_p,CAMERA_POSITION_WORLD);
	float strength=1.0-smoothstep(280.0,760.0,dist);
	float nearby=1.0-smoothstep(72.0,167.0,dist);
	float v=p.x;
	float shoulder=smoothstep(11.9,12.0,v);
	float cable=line(v-13.62,0.235)+0.4*line(v-12.14,0.08);
	float seam=line(fract(p.y/6.0+0.5)-0.50,0.014)*nearby;
	float studs=step(0.1,fract(p.y*0.5+v*0.2))*line(v-12.95,0.16)*nearby;
	float rim=clamp(cable+studs,0.0,1.0);
	float event=1.0-smoothstep(27.5,31.0,p.y);
	float foot=line(p.y-1.42,0.60);
	float stripe=p.y+0.53*v;
	float marks=line(fract(stripe/7.6+0.5)-0.50,0.11)*(1.0-smoothstep(6.7,7.0,v));
	marks *= mix(0.27,1.0,event)*(1.0-smoothstep(span*0.43,span*0.5,p.y));
	float pulse=pow(max(0.0,cos(p.y*0.40-clock*6.8)),3.0);
	float track=line(v-8.5,0.092)*0.71;
	float induction=(1.0-step(0.92,fract(p.y*0.073)))*line(v-10.0,0.14);
	vec3 steel=texture(skin,UV*0.043).rgb;
	vec3 base=vec3(0.016,0.025,0.068)+steel*vec3(0.15,0.15,0.22);
	base*=1.0-0.40*seam;
	base+=vec3(0.13,0.22,0.33)*shoulder;
	base+=tint*(0.05+shoulder*0.19+induction*(0.22+0.76*pulse)+rim*(1.15+0.65*pulse));
	base+=vec3(1.0,0.80,0.70)*(track+foot+0.66*rim+marks*mix(0.50,1.0,pulse));
	float lines=clamp(marks+rim+track+foot+shoulder*0.9,0.0,1.0);
	float coverage=mix(0.63+h*0.27,1.0,lines);
	// A driver crossing underneath keeps a full line of sight. Fade only the
	// local projection in front of this camera, never the driving surface.
	if (!riding) {
		coverage*=mix(1.0, smoothstep(13.0,37.0,dist),smoothstep(0.02,0.28,h));
		coverage*=mix(0.19,1.0,smoothstep(-1.9,2.4,CAMERA_POSITION_WORLD.y-world_p.y));
	}
	ALBEDO=base;
	ALPHA=coverage*strength;
}
