shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool wake;
uniform bool gallery;
uniform float phase_time;
uniform float luminance;
uniform vec3 anchor;
uniform vec3 drift;
uniform vec3 pigment : source_color;
uniform vec2 size_m;
uniform vec2 shop[8];
uniform vec4 chassis[4];
uniform vec4 rear[4];
uniform int region;
varying vec4 light;
float hash(float n) {
	vec3 v = fract(vec3(n) * vec3(0.1031,0.11369,0.13787));
	v += dot(v,v.yzx + 19.19);
	return fract((v.x+v.y)*v.z);
}
void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = vec3(hash(id+1.0),hash(id+7109.0),hash(id+3621.0));
	vec3 pos;
	vec3 velocity;
	vec2 radius = size_m*(0.62+seed.z*0.68);
	vec3 tint = pigment;
	float strength;
	if (wake) {
		int k = INSTANCE_ID % 4;
		vec4 rig = chassis[k];
		vec3 back = rear[k].xyz;
		vec3 wing = vec3(back.z,0.0,-back.x)*sign(seed.x-0.5);
		float age = fract(phase_time*(1.9+seed.z*0.7)+seed.y);
		float speed = clamp(rig.w,0.0,1.3);
		velocity = (back*(1.9+speed*2.7)+wing*abs(seed.x-0.5)*2.1)*speed;
		pos = rig.xyz+wing*0.48+back*0.28+velocity*age;
		pos.y += (0.32+seed.z*0.74)*4.0*age*(1.0-age)*speed;
		velocity.y += (1.0-2.0*age)*3.2;
		tint = mix(tint,vec3(0.42,0.86,1.0),0.74*rear[k].w);
		radius = vec2(0.035,0.095)*(0.65+seed.z)*(1.0-0.54*age);
		strength = smoothstep(0.12,0.52,speed)*(1.0-age)*0.82;
	} else {
		velocity = drift*(0.78+0.44*seed.x);
		float wave = phase_time*(0.6+seed.z)+seed.y*42.0;
		vec3 extent = vec3(42.0,15.0,42.0);
		pos = extent*seed+phase_time*velocity;
		pos.xz += vec2(sin(wave),cos(wave*0.84))*(abs(drift.y)>6.0 ? 0.18 : 1.0);
		pos = mod(pos-vec3(anchor.x,0.0,anchor.z)+extent*vec3(0.5,0.0,0.5),extent);
		pos.xz += anchor.xz-vec2(21.0);
		strength = (1.0-smoothstep(14.0,21.0,distance(anchor.xz,pos.xz)))*smoothstep(0.0,0.42,pos.y)*(1.0-smoothstep(12.0,15.0,pos.y));
		if (gallery && pos.y<7.5 && abs(pos.x)<9.0 && abs(pos.z-0.8)<5.9) { strength = 0.0; }
		if (pos.y<4.2) {
			for(int i=0;i<8;i++){
				vec2 d = abs(pos.xz-shop[i]);
				if(d.x<6.2 && d.y<1.78) { strength = 0.0; }
			}
		}
		strength *= (region==5 || region==6) ? 0.47 : 0.82;
	}
	vec4 view = VIEW_MATRIX*vec4(pos,1.0);
	vec2 tangent = (VIEW_MATRIX*vec4(velocity,0.0)).xy;
	tangent = length(tangent)>0.001 ? normalize(tangent) : vec2(0.0,1.0);
	vec2 pad = VERTEX.xy*radius;
	view.xy += tangent*pad.y+vec2(tangent.y,-tangent.x)*pad.x;
	light = vec4(tint*luminance,strength*smoothstep(1.0,3.8,-view.z));
	POSITION = PROJECTION_MATRIX*view;
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	ALBEDO = light.rgb;
	ALPHA = light.a*(1.0-smoothstep(0.14,1.0,dot(p,p)));
}
