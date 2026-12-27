shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int region = 0;
uniform float seconds;
uniform float lifetime;
varying vec4 stamp;
varying vec2 world;
varying vec2 strip;

void vertex() {
	stamp = INSTANCE_CUSTOM;
	strip = vec2(VERTEX.x*2.0,(0.5-VERTEX.z)*3.6+stamp.z);
	vec3 here = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world = here.xz;
	float age = seconds - stamp.x;
	if (age>=lifetime || age<0.0 || distance(CAMERA_POSITION_WORLD,here)>195.0) {
		VERTEX = vec3(0.0);
	}
}

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(0.103,0.101,0.097));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}

void fragment() {
	float age = seconds-stamp.x;
	bool wet = stamp.y>7.5;
	float style = mod(stamp.y,8.0);
	float speck = grain(floor(world*18.0));
	float clump = grain(floor(world*5.2));
	float u = strip.x;
	float x = abs(u)+0.018*(clump-0.5);
	float y = strip.y;
	float lane = x-0.36;
	float age_fade = 1.0-smoothstep(0.9,lifetime,age);
	float fade = age_fade*stamp.w*(1.0-smoothstep(70.0,170.0,length(VERTEX)));
	float mask = 1.0;
	vec3 ink = vec3(0.09,0.038,0.023);
	if (wet) {
		// Two splayed crests and a translucent turbulent centre.
		float wave = sin(4.0*y+2.6*age+9.0*x)+sin(1.7*y-2.0*age);
		float edge = lane-0.47*smoothstep(0.0,2.4,age)+0.057*wave;
		float crest = 1.0-smoothstep(0.04,0.25,abs(edge)+speck*0.06);
		float froth = smoothstep(0.4,0.98,clump*0.5+speck*0.52+wave*0.13);
		mask = (crest*(0.39+0.57*speck)+froth*0.54*(1.0-smoothstep(-0.2,0.2,edge)))*(1.0-smoothstep(0.92,1.0,x));
		ink = mix(vec3(0.03,0.50,0.58),vec3(0.88,1.0,0.94),min(1.0,crest+froth));
		fade *= 1.0-smoothstep(0.45,3.8,age);
	} else {
		// Boots, chevron treads, paired tyres, central gyro or downwash.
		float r = 0.112;
		float press = 1.0;
		float softness = 0.0;
		if (style<1.5) {
			float step_phase = fract(y/4.8+0.5*step(0.0,u))-0.5;
			// The heel and split toe leave a squared, notched contact patch.
			float heel = smoothstep(0.05,0.12,step_phase);
			lane = max(abs(lane)*(1.12+0.40*heel),abs(step_phase)*0.81)+0.014*speck;
			if (abs(x-0.36)<0.019 && step_phase< -0.07) { lane += 0.16; }
			r = 0.139;
			press = 0.64+0.26*step(0.0,cos(y*24.0));
		} else if (style<2.5) {
			r = 0.145;
			press = 0.48+0.50*smoothstep(-0.3,0.25,sin(y*14.0-abs(lane)*16.0));
		} else if (style<3.5) {
			press = 0.65+0.35*smoothstep(-0.3,0.15,sin(lane*126.0));
		} else if (style<4.5) {
			r = 0.215;
			lane = x;
			press = 0.74+0.26*sin(x*62.0);
		} else {
			r = 0.24;
			lane += 0.032*sin(y*3.0+x*10.0);
			press = 0.63+0.18*sin(y*2.8-x*5.0);
			softness = 1.0;
		}
		float cut = abs(lane)/r;
		float rim = smoothstep(0.78,1.12,cut)*(1.0-smoothstep(1.15,1.65,cut));
		float trough = (1.0-smoothstep(0.75-0.58*softness,1.12+0.25*softness,cut))*press;
		rim *= 1.0-0.52*softness;
		mask = (0.25*rim+trough)*(0.76+0.24*speck);
		if (region==0) {
			ink = mix(vec3(0.096,0.028,0.009),vec3(1.0,0.60,0.25),rim);
		} else if (region==1) {
			ink = mix(vec3(0.037,0.084,0.06),vec3(0.92,0.78,0.56),rim);
		} else if (region==2) {
			float chip = smoothstep(0.68,0.90,speck*clump+rim);
			ink = mix(vec3(0.055,0.19,0.37),vec3(0.74,0.98,1.0),chip);
			mask += 0.28*rim + 0.11*trough;
		} else if (region==4) {
			ink = mix(vec3(0.019,0.041,0.008),vec3(1.0,0.59,0.047),rim*clump);
			mask += speck*rim*0.33;
		} else if (region==5) {
			ink = mix(vec3(0.026,0.011,0.104),vec3(0.71,0.77,1.0),rim);
			ink += vec3(0.37,0.23,0.91)*(1.0-smoothstep(0.09,0.92,age))*speck;
		} else {
			float hot = (1.0-smoothstep(0.08,1.8,age))*smoothstep(0.3,0.75,speck*0.56+clump*0.43);
			ink = vec3(0.014,0.008,0.026) + vec3(1.85,0.34,0.016)*hot;
		}
	}
	ALBEDO = ink;
	ALPHA = clamp(mask*fade,0.0,0.88);
}
