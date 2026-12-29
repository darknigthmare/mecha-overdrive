shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/visual/pilot_detail.gdshaderinc"
uniform vec3 tint : source_color;
uniform vec3 skin : source_color;
uniform int species;
uniform bool active = true;
uniform bool onboard = false;
uniform float phase = 0.0;
uniform float steering = 0.0;
varying vec3 pigment;
varying vec3 local_mm;
varying float region;
varying vec2 gaze;

void vertex() {
	region = COLOR.a;
	pigment = region < 0.16 ? tint : (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)));
	local_mm = VERTEX*1000.0;
	gaze = vec2(0.0);
	if (active) {
		float t = TIME + phase;
		float blink = 1.0 - smoothstep(0.022,0.12,abs(mod(t,3.83)-1.34));
		float glance = smoothstep(0.12,0.66,sin(t*1.4))-0.46;
		gaze = vec2(glance,blink);
		float jaw = (0.33+0.67*abs(sin(t*8.0))) * smoothstep(0.26,0.83,sin(t*1.54));
		// Deform the lips and their supporting jaw together. Avoid making
		// an independent layer that can leave holes in a three-quarter view.
		float lower = 1.0-smoothstep(-0.078,-0.058,VERTEX.y);
		VERTEX.y -= jaw*lower*0.0025*(1.0-smoothstep(-0.081,-0.035,VERTEX.z));
		if (region > 0.38 && region < 0.46) VERTEX.y += jaw * 0.0016 - blink * 0.001;
		float yaw = (onboard ? -steering*0.37 : glance*0.14) * smoothstep(-0.165,-0.087,VERTEX.y);
		mat2 turn = mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
		VERTEX.xz = turn*VERTEX.xz;
		NORMAL.xz = turn*NORMAL.xz;
	}
}

// A stable, local pore pattern. Attenuate sub-pixel detail at distance.
float grain(vec3 p) {
	vec3 seed = fract(floor(p)*vec3(0.109,0.103,0.113));
	seed += dot(seed,seed.zyx+31.71);
	return fract((seed.x+seed.y)*seed.z)-0.5;
}

void fragment() {
	if (detail<1.0 && screen_threshold(FRAGCOORD.xy)>=detail) discard;
	vec3 base = pigment;
	float matte = 0.61;
	float detail_gain = 1.0-smoothstep(0.43,2.4,-VERTEX.z);
	float rim = pow(max(0.0,1.0-dot(NORMAL,VIEW)),3.0);
	float glow = 0.0;
	if (region > 0.50 && region < 0.66) {
		bool human = region < 0.58;
		vec2 p = vec2(UV.x-gaze.x*0.18, UV.y*(human ? 0.35 : 0.45));
		float radius = length(p);
		float ray = sin(atan(p.y,p.x+0.0001)*29.0+radius*7.0);
		float iris = 1.0-smoothstep(0.381,0.426,radius);
		float pupil = 1.0-smoothstep(0.16,0.194,length(p*vec2(human ? 1.0 : 1.78,1.0)));
		vec3 sclera = human ? vec3(0.82,0.77,0.72) : vec3(0.091,0.059,0.093);
		vec3 ring = pigment*(0.66+0.23*ray-0.51*smoothstep(0.29,0.38,radius));
		base = mix(sclera,ring,iris);
		base = mix(base,vec3(0.016,0.012,0.018),pupil);
		base *= 0.93-0.38*smoothstep(0.21,0.86,UV.y);
		float spark = 1.0-smoothstep(0.025,0.082,length(p-vec2(0.114,0.115)));
		float arc = pow(max(0.001,1.0-UV.x*UV.x),0.73);
		float v = UV.y/arc;
		float lid = mix(0.93,-0.85,gaze.y);
		float lash = 1.0-smoothstep(0.03,0.24,abs(v-lid));
		float fold = 1.0-smoothstep(0.0,0.16,abs(v-lid-0.41));
		float lower = 1.0-smoothstep(-1.09,-0.83,v);
		base += vec3(spark);
		base = mix(base,skin*0.74,max(smoothstep(lid-0.04,lid+0.04,v),lower));
		base *= 1.0-0.27*fold-0.13*smoothstep(0.62,1.0,abs(UV.x));
		base *= 1.0-0.86*lash-0.13*lower;
		matte = mix(0.27,0.69,step(lid,v));
		glow = (1.0-gaze.y)*(0.18*spark + (human ? 0.0 : iris*0.21));
	} else if (region > 0.79 && region < 0.89) {
		// UVs flow from the root to the tip of each swept lock.
		float strand = UV.x*109.0+2.3*sin(UV.y*5.0+UV.x*3.0);
		float comb = 0.13*sin(strand)+0.085*sin(strand*1.78);
		base *= 0.94+comb*detail_gain;
		matte = 0.63+0.25*comb;
	} else if (region < 0.16) {
		glow = 0.42;
		matte = 0.32;
	} else if (region > 0.38 && region < 0.46) {
		base *= 0.9+0.14*sin(UV.x*238.0-UV.y*5.0)*detail_gain;
	} else if (region > 0.28 && region < 0.34) {
		matte = 0.48;
	} else if (!onboard) {
		float pore = grain(local_mm*1.25)*detail_gain;
		base *= 1.0+0.073*pore;
		matte += pore*0.13;
		float cheek = (1.0-smoothstep(9.0,24.0,abs(local_mm.y+17.0)))*smoothstep(20.0,39.0,abs(local_mm.x))*(1.0-smoothstep(-54.0,-24.0,local_mm.z));
		if (species==0) {
			float line = smoothstep(0.0,9.0,-local_mm.y-77.0+max(0.0,abs(local_mm.x)-12.0)*0.91)*(1.0-smoothstep(-54.0,-32.0,local_mm.z));
			base *= 1.0-line*detail_gain*grain(local_mm*1.54)*0.51;
		} else if (species==1) {
			float freckles = 1.0-smoothstep(0.17,0.43,length(fract(local_mm.xy*0.64)-0.5));
			base *= 1.0-cheek*detail_gain*0.25*smoothstep(0.31,0.49,grain(vec3(local_mm.xy*0.64,1.0)))*freckles;
		} else {
			vec2 cells = local_mm.xy*vec2(0.15,0.26);
			cells.x+=mod(floor(cells.y),2.0)*0.5;
			float spots = 1.0-smoothstep(0.12,0.29,length(fract(cells)-0.5));
			base += pigment*0.55*spots*cheek*detail_gain;
		}
		base += vec3(0.08,0.033,0.019)*rim;
	}
	ALBEDO = base*0.91;
	ROUGHNESS = matte;
	SPECULAR = region > 0.79 && region < 0.89 ? 0.16 : 0.36;
	EMISSION = base*((onboard ? 0.37 : 0.102)+glow);
}
