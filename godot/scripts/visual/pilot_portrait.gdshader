shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/visual/pilot_detail.gdshaderinc"
uniform vec3 tint : source_color;
uniform vec3 skin : source_color;
uniform int species;
uniform bool active = true;
uniform bool onboard = false;
uniform bool inspection = false;
uniform float phase = 0.0;
uniform float steering = 0.0;
uniform float speech : hint_range(0.0,1.0) = 0.0;
uniform float rounding : hint_range(0.0,1.0) = 0.0;
varying vec3 pigment;
varying vec3 local_mm;
varying float region;
varying vec3 gaze;
varying float aperture;

void vertex() {
	region = COLOR.a;
	pigment = region < 0.16 ? tint : (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)));
	local_mm = VERTEX*1000.0;
	gaze = vec3(0.0);
	aperture = 0.0;
	if (active) {
		float t = TIME + phase;
		float cycle = mod(t,9.34);
		float blink = 1.0-smoothstep(0.02,0.118,min(abs(cycle-2.27),abs(cycle-6.49)));
		blink = max(blink,0.83*(1.0-smoothstep(0.012,0.105,abs(cycle-6.81))));
		float glance = smoothstep(0.27,0.43,sin(t*1.63))-smoothstep(0.46,0.65,sin(t*0.81));
		gaze = vec3(glance,blink,0.43*sin(t*0.72)+0.4*glance);
		aperture = clamp(speech,0.0,1.0);
		float oo = clamp(rounding,0.0,1.0);
		float lift = smoothstep(0.27,0.91,sin(t*0.77+0.7))*0.77+aperture*0.42;
		// Shape the whole oral region, including the chin and folds. The
		// headset boom is rigid and follows only the neck rotation.
		if (region > 0.92 || (region > 0.27 && region < 0.34)) {
			vec3 p = local_mm;
			float front = 1.0-smoothstep(-84.0,-29.0,p.z);
			float jaw = (1.0-smoothstep(-76.0,-55.0,p.y))*front;
			float cheek = (1.0-smoothstep(9.0,42.0,abs(p.x)))*(1.0-smoothstep(7.0,24.0,abs(p.y+65.0)))*front;
			float corner = smoothstep(11.0,25.0,abs(p.x))*(1.0-smoothstep(28.0,39.0,abs(p.x)));
			float breath = 0.23*sin(t*2.7+0.37);
			float travel = jaw*(-7.9*aperture+breath);
			if (region < 0.34) {
				float seal = max(0.0,1.0-UV.x*UV.x);
				float lip = UV.y > 0.0 ? 1.45 : -8.7;
				travel = seal*(aperture*lip+breath*0.52);
				p.z -= oo*seal*1.3;
			}
			p.y += travel+cheek*corner*(lift*(1.5+0.024*p.x)-oo*0.65);
			p.z += jaw*aperture*1.4-oo*cheek*3.6;
			p.x *= 1.0-oo*cheek*0.18;
			VERTEX = p*0.001;
		}
		if (region > 0.38 && region < 0.46) {
			VERTEX.y += (lift*(2.4+0.017*local_mm.x)-blink*0.87)*(1.0-UV.x*0.73)*0.001;
		}
		float yaw = (onboard ? -steering*0.37 : sin(t*0.84)*0.043+sin(t*0.51)*0.018) * smoothstep(-0.165,-0.087,VERTEX.y);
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
	float matte = 0.65;
	float metal = 0.0;
	float gloss = 0.32;
	float detail_gain = 1.0-smoothstep(0.43,2.4,-VERTEX.z);
	float rim = pow(max(0.0,1.0-dot(NORMAL,VIEW)),3.0);
	float glow = 0.0;
	vec3 gleam = vec3(0.0);
	if (region > 0.50 && region < 0.66) {
		bool human = region < 0.58;
		float u = UV.x;
		float v = UV.y;
		float arc = pow(max(0.002,1.0-u*u),0.73);
		float tilt = sign(local_mm.x)*u;
		vec2 p = vec2(u-gaze.x*0.085,v*arc*(human ? 0.338 : 0.421)+tilt*0.065-gaze.z*0.045);
		float r = length(p);
		float angle = atan(p.y,p.x+0.0001);
		float strand = sin(angle*49.0+sin(angle*13.0)*3.0+r*11.0);
		float fiber = cos(angle*77.0-r*19.0);
		float iris = 1.0-smoothstep(0.375,0.416,r);
		float pupil = 1.0-smoothstep(0.137,0.167,length(p*vec2(human ? 1.0 : 1.6,1.0)));
		vec3 sclera = human ? vec3(0.64,0.606,0.568) : vec3(0.14,0.11,0.13);
		float corners = smoothstep(0.52,0.99,abs(u));
		sclera = mix(sclera,skin*vec3(0.78,0.57,0.56),corners*0.61);
		vec3 ring = pigment*(0.91+0.13*strand+0.10*fiber-0.60*smoothstep(0.296,0.375,r));
		ring += vec3(0.126,0.069,0.017)*(1.0-smoothstep(0.17,0.29,r));
		base = mix(sclera,ring,iris);
		base = mix(base,vec3(0.022,0.018,0.016),pupil);
		float arch = 0.89-0.11*tilt;
		float lower = -0.90-0.07*tilt+gaze.y*0.38;
		float upper = mix(arch,lower-0.032,gaze.y);
		float lid = smoothstep(upper-0.028,upper+0.032,v);
		float bag = 1.0-smoothstep(lower-0.055,lower+0.055,v);
		float shadow = 1.0-smoothstep(0.0,0.94,upper-v);
		float margin = max(lid,bag);
		base *= (0.95-0.52*shadow)*(1.0-0.12*corners);
		float lash = 1.0-smoothstep(0.022,0.205,abs(v-upper-0.086));
		float fold = 1.0-smoothstep(0.003,0.112,abs(v-mix(1.69,1.02,gaze.y)));
		float wet = 1.0-smoothstep(0.02,0.12,abs(v-lower+0.07));
		float spark = 1.0-smoothstep(0.021,0.059,length((p-vec2(0.104,0.114))*vec2(0.69,1.1)));
		float catchlight = spark+0.31*(1.0-smoothstep(0.008,0.035,length(p+vec2(0.16,0.067))));
		vec3 lids = skin*(0.78-0.20*fold+0.125*wet-0.094*smoothstep(0.54,1.0,abs(u)));
		lids = mix(lids,skin*(0.78+0.13*smoothstep(1.0,1.66,-v)),bag);
		base = mix(base,lids,margin)*(1.0-0.79*lash);
		base = mix(base,skin*0.86,smoothstep(1.48,1.96,abs(v)));
		matte = mix(0.18,0.65,margin);
		gloss = mix(0.45,0.22,margin);
		gleam = vec3((1.0-margin)*catchlight*0.83+0.081*wet*arc)*(1.0-gaze.y);
		glow = human ? 0.0 : iris*0.12*(1.0-margin);
	} else if (region > 0.79 && region < 0.89) {
		float sweep = UV.x*302.0+2.3*sin(UV.y*5.0+UV.x*3.0);
		float comb = 0.19*sin(sweep)+0.085*sin(sweep*2.39)+0.091*sin(sweep*0.33);
		float filament = grain(vec3(UV.x*390.0,UV.y*5.0,0.0));
		base *= (0.78+0.21*smoothstep(0.02,0.21,UV.y))*(1.0+(comb+filament*0.47)*detail_gain);
		matte = 0.55+0.23*comb;
		gloss = 0.19;
		gleam = vec3(0.055,0.052,0.047)*rim;
	} else if (region < 0.16) {
		glow = 0.57;
		matte = 0.32;
	} else if (region < 0.25) {
		bool foam = region > 0.179 && region < 0.20;
		bool steel = region > 0.20;
		float machining = grain(local_mm*vec3(0.66,4.0,0.96))*detail_gain;
		metal = foam ? 0.0 : (steel ? 0.74 : 0.43);
		matte = foam ? 0.81 : (steel ? 0.29 : 0.42)+machining*0.16;
		base *= 1.0+machining*(foam ? 0.33 : 0.10);
		gleam = vec3(0.061,0.078,0.09)*rim*metal;
	} else if (region > 0.38 && region < 0.46) {
		float t = UV.x;
		float w = UV.y;
		float hair = sin(t*342.0+sin(t*33.0)*2.5-w*(3.0+7.0*t));
		float edge = smoothstep(0.24,0.54,abs(w-0.5))+0.71*(1.0-smoothstep(0.0,0.14,t));
		base = mix(base*(0.84+0.18*hair*detail_gain),skin*0.82,clamp(edge*(0.64+0.21*hair),0.0,1.0));
		matte = 0.75;
		gloss = 0.13;
	} else if (region > 0.28 && region < 0.34) {
		float half_gap = inspection ? 0.077 : onboard ? 0.20 : 0.143;
		float v = UV.y/half_gap;
		float mouth = 1.0-smoothstep(0.53,1.07,abs(v));
		float fissures = sin(UV.x*164.0+sin(UV.y*5.7+UV.x*9.0));
		base *= 0.99+0.039*fissures*detail_gain-0.21*smoothstep(0.0,0.52,UV.y);
		float teeth = smoothstep(0.13,0.52,v)*smoothstep(0.21,0.77,aperture)*(1.0-smoothstep(0.42,0.76,abs(UV.x)));
		vec3 cavity = mix(vec3(0.14,0.048,0.041),vec3(0.66,0.57,0.48),teeth);
		base = mix(base,cavity,mouth);
		float moisture = (1.0-smoothstep(0.04,0.29,abs(UV.y+0.48)))*(1.0-abs(UV.x));
		matte = 0.60-0.21*moisture;
		gleam = vec3(0.056,0.042,0.036)*moisture;
	} else if (region > 0.68 && region < 0.76) {
		float ridge = sin(UV.y*162.0+sin(UV.x*22.2));
		base *= 0.72+0.27*UV.y+0.08*ridge*detail_gain;
		matte = 0.53;
	} else if (!onboard) {
		vec3 p = local_mm;
		float pore = grain(p*1.72)*detail_gain;
		float mottling = grain(p*0.37)*detail_gain;
		base *= 1.0+0.076*pore+0.033*mottling;
		matte += pore*0.12;
		// Subtle differences in the oily T-zone and the drier cheekbone.
		float bridge = 1.0-smoothstep(7.0,20.0,abs(p.x));
		matte -= bridge*(1.0-smoothstep(-87.0,-81.0,p.z))*0.063;
		float front = 1.0-smoothstep(-63.0,-29.0,p.z);
		float cheek = (1.0-smoothstep(8.0,27.0,abs(p.y+17.0)))*smoothstep(11.0,37.0,abs(p.x))*front;
		if (species==0) {
			float line = smoothstep(-4.0,13.0,-p.y-76.0+max(0.0,abs(p.x)-14.0)*0.91+1.6*mottling)*front;
			float mustache = (1.0-smoothstep(2.0,8.0,abs(p.y+54.0+abs(p.x)*0.24)))*(1.0-smoothstep(16.0,29.0,abs(p.x)))*front;
			float stubble = grain(vec3(p.xy*vec2(2.7,1.6),p.z*0.63))*detail_gain;
			float beard = max(line,mustache*0.88);
			if (inspection) {
				// Faint healed scar on the left cheek, below the eye socket.
				float d = abs(p.y+24.0-0.72*(p.x+50.0)+0.32*mottling);
				float scar = (1.0-smoothstep(0.28,1.26,d))*(1.0-smoothstep(3.0,6.8,abs(p.x+50.0)))*front;
				base = mix(base,vec3(0.64,0.40,0.32),scar*0.47);
				matte -= scar*0.17;
			}
			base = mix(base,vec3(0.125,0.092,0.085),beard*(0.74+0.34*stubble));
			matte += 0.11*beard;
		} else if (species==1) {
			float freckles = 1.0-smoothstep(0.05,0.39,length(fract(p.xy*0.53)-0.5));
			base *= 1.0-cheek*detail_gain*0.33*smoothstep(0.27,0.48,grain(vec3(p.xy*0.53,1.0)))*freckles;
		} else {
			vec2 cells = p.xy*vec2(0.194,0.35);
			cells.x+=mod(floor(cells.y),2.0)*0.5;
			float spots = 1.0-smoothstep(0.05,0.43,length(fract(cells)-0.5));
			base += pigment*(0.24+mottling*0.33)*spots*cheek*detail_gain;
		}
		if (inspection && species<2) {
			float side = abs(p.x);
			float orbit = length(vec2((side-31.0)/23.0,(p.y-0.6)/17.0));
			float fold = (1.0-smoothstep(0.04,0.17,abs(orbit-0.94)))*(1.0-smoothstep(-10.0,-6.0,p.y));
			float socket = 1.0-smoothstep(0.35,1.48,orbit);
			base *= 1.0-front*(0.092*fold+0.138*socket);
			base *= mix(vec3(1.0),vec3(1.015,0.952,0.94),cheek);
			float smile = abs(side-17.5+0.45*(p.y+37.0));
			float nasolabial = (1.0-smoothstep(0.0,2.7,smile))*(1.0-smoothstep(4.0,18.0,abs(p.y+47.0)));
			base *= 1.0-front*nasolabial*0.095;
		}
		NORMAL = normalize(NORMAL+vec3(pore,mottling,0.0)*0.04);
		base += vec3(0.08,0.033,0.019)*rim;
	}
	ALBEDO = base*0.94;
	ROUGHNESS = matte;
	METALLIC = metal;
	SPECULAR = gloss;
	EMISSION = base*((onboard ? 0.37 : 0.096)+glow)+gleam;
}
