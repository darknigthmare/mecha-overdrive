shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Distant service bays behind the inspection rail. Analytic penumbra
// and out-of-focus lamps, no sampling or blurring of the pilot.
uniform float defocus = 0.075;
varying vec3 world_p;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
float soft(float d,float w,float blur) {
	return 1.0-smoothstep(w-blur,w+blur,d);
}
void fragment() {
	vec2 p = world_p.xy;
	vec2 bay = mod(p+vec2(1.7,0.0),vec2(3.4,2.7))-vec2(1.7,1.35);
	float occlusion = smoothstep(0.0,1.9,p.y);
	float blur = defocus;
	float wash = exp(-abs(p.x)*0.26);
	vec3 steel = vec3(0.034,0.058,0.084) + vec3(0.13,0.21,0.28)*wash;
	steel *= 0.52+0.48*occlusion;
	steel *= 1.0-0.60*soft(abs(bay.x),0.40,blur);
	steel *= 1.0-0.63*soft(abs(bay.y+0.38),0.24,blur);
	steel += vec3(0.022,0.037,0.05)*soft(abs(bay.x+0.62),0.08,blur);
	float strip = soft(abs(bay.x-0.53),0.035,blur)*soft(abs(bay.y-0.38),0.52,blur);
	steel += vec3(0.39,0.63,0.75)*strip*0.52;
	steel += vec3(0.03,0.08,0.10)*exp(-length((bay-vec2(0.53,0.38))*vec2(3.0,1.2)));
	vec2 pair = vec2(abs(abs(bay.x)-1.21)-0.115,bay.y+0.39);
	float lamps = soft(length(pair),0.062,blur)+0.4*exp(-length(pair)*5.5);
	steel += vec3(1.,0.46,0.145)*lamps*0.65;
	steel += vec3(0.28,0.12,0.05)*soft(abs(bay.y+0.60),0.017,blur)*occlusion;
	steel *= smoothstep(-0.2,0.5,p.y);
	ALBEDO=OUTPUT_IS_SRGB ? steel : pow(steel,vec3(2.2));
}
