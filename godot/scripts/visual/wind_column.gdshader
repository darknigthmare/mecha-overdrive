shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler3D field : filter_linear, repeat_enable;
uniform int region;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec2 wind;
uniform int detail = 1;
uniform float clock;
uniform float front;
varying vec3 drift;
varying vec3 coat;
varying float edge;
varying vec2 arc;

float shock(float x){
	float i = floor(x);
	return mix(fract(sin(i)*718.417),fract(sin(i+1.0)*718.417),fract(x))-0.5;
}

void vertex(){
	arc = vec2(0.0);
	float seed = dot(MODEL_MATRIX[3].xz, vec2(0.018,0.038));
	float t = clock*(0.6+0.3*front)+seed;
	float h = UV.y;
	float a = TAU*UV.x;
	float shell = VERTEX.y;
	float height = 157.0;
	vec2 lateral = vec2(wind.y,-wind.x);
	float tilt = h*h;
	vec2 core = wind*(24.0+25.0*front)*tilt + 8.0*h*vec2(sin(6.7*h+t),cos(8.0*h+0.71*t));
	float radius = 4.8 + 5.2*pow(max(0.0,1.0-h),8.0) + 32.0*tilt;
	vec2 dir = vec2(cos(a),sin(a));
	if (region==1) {
		height = 90.0+22.0*sin(t);
		core *= 0.62;
		radius = 3.9+21.0*pow(h,4.0)+7.8*pow(1.0-h,8.0);
	} else if (region==2) {
		height = 201.0;
		float sweep = UV.x*2.0-1.0;
		core = (20.0*sin(6.0*sweep+t+2.6*h)+shell*14.0-5.0)*wind*h;
		core += lateral*(sweep+0.27*shell-0.1)*(6.0+88.0*smoothstep(0.0,0.64,h));
		core += wind*(4.0+34.0*h)*sin(3.2*sweep+t*0.68);
		core += lateral*h*14.0*cos(6.0*sweep+0.4*t+4.0*h);
		dir = wind;
		radius = 0.0;
	} else if (region==3) {
		height = 121.0;
		radius = 4.7+27.0*h+6.0*sin(7.5*h-t)*h;
		core *= 1.24;
	} else if (region==4) {
		height = 115.0;
		radius = 10.0+12.0*sin(4.0*h)+13.0*h;
		core = wind*(10.0+20.0*front)*tilt + 14.0*h*vec2(sin(8.5*h+t),cos(6.4*h+t));
	} else if (region==5) {
		height = 195.0;
		// In the five outer strips, map the full length to just the portion
		// between its fork and its tip. Every fork starts on the main path.
		float beat = floor(t*1.12);
		float side = mod(shell,2.0)*2.0-1.0;
		float link = 0.19+0.131*shell;
		float lateral_reach = 13.0+8.0*shell+12.0*sin(beat+shell*2.7);
		float phase = shell>0.0 ? 1.0-UV.y : 0.0;
		h = mix(UV.y,link-phase*(0.12+0.041*shell),step(0.5,shell));
		vec2 twitch = vec2(shock(37.0*h+beat+seed),shock(29.0*h+seed*3.0-beat));
		vec2 trace = vec2(shock(87.0*h+seed+beat),shock(71.0*h+seed-beat));
		core = wind*(21.0+12.0*front)*h+9.0*sin(h*10.0+beat)*lateral*h + (5.0+10.0*h)*twitch;
		core += 3.2*trace + (lateral*side*lateral_reach+wind*(18.0*cos(shell*2.7)))*phase;
		core += 4.2*phase*vec2(shock(23.0*h+beat),shock(60.0*h+seed));
		radius = 0.0;
		arc = vec2(phase,h);
	}
	float fold = 1.0+0.105*sin(4.0*a-17.0*h-t*2.0)+0.085*cos(6.0*a+32.0*h+t*1.6);
	vec2 offset = dir*radius*fold*(0.70+0.54*shell);

	float y = h*(height+front*16.0)-3.5;
	VERTEX = vec3(core.x+offset.x,y,core.y+offset.y);
	if (region==5) {
		// Camera-facing filament with a narrow white core, no opaque tube.
		float thick = shell<0.5 ? 7.5 : 2.45;
		vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
		VERTEX += right*(UV.x*2.0-1.0)*thick;
	}
	float spin = a+h*4.5-1.65*t+shell*1.67;
	if (region==2) spin += t*1.51;
	drift = vec3(0.37*vec2(cos(spin),sin(spin)),h*2.5-t*0.31+shell*1.38);
	coat = vec3(shell,0.5+0.5*dot(dir,normalize(vec2(-0.49,0.87))),t);
	edge = smoothstep(4.0,27.0,length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz));
}

void fragment(){
	float h = UV.y;
	float t = coat.z;
	float shell = coat.x;
	vec3 cell = texture(field,drift).rgb;
	float cloud = cell.r;
	if (detail>0) cloud = cloud*0.69+texture(field,drift*2.41+vec3(0.0,0.0,t*0.31)).g*0.31;
	if (detail==2) cloud += (texture(field,drift*6.37).b-0.5)*0.16;
	float stria = sin(h*74.0-UV.x*TAU*3.0-t*3.1+cloud*13.0)*0.08;
	float shade = clamp(coat.y*0.33+cloud*0.60+0.14*(1.0-shell)+stria,0.02,0.99);
	float opacity = 0.73*smoothstep(0.30,0.72,cloud+stria) + 0.075;
	vec3 tone = mix(low,high,shade);
	float cap = 1.0-smoothstep(0.56,1.0,h);
	if (region==1) {
		float spray = 0.5+0.5*sin(TAU*UV.x*11.0+cloud*18.0-t*4.2);
		tone = mix(tone,high,0.27+0.41*spray);
		opacity *= 0.59+spray*0.65;
	} else if (region==2) {
		float wave = texture(field, vec3(UV.x*6.0,t*0.053,0.12*h)).r;
		float thread = texture(field,vec3(UV.x*1.62,0.24*h,t*0.075)).g;
		thread = smoothstep(0.19,0.84,thread*0.67+wave*0.33);
		float base = 0.083+0.063*sin(UV.x*11.2+t+shell)+0.092*cell.g+0.12*thread;
		float sweep = smoothstep(base-0.095,base,h)*(1.0-smoothstep(base,1.0,h));
		tone = mix(high,low,smoothstep(base,0.77,h+0.17*shell))*(1.04+thread*0.54);
		opacity = (0.13+0.67*thread+0.31*shade)*sweep*smoothstep(0.0,0.24,min(UV.x,1.0-UV.x));
	} else if (region==3) {
		float hot = (1.0-smoothstep(0.05,0.72,h))*smoothstep(0.17,0.8,cloud+stria);
		tone = mix(low*0.48+0.12*shade,mix(high,vec3(1.0,0.15,0.0),h)*1.69,hot);
		opacity *= 1.13;
	} else if (region==4) {
		tone *= 1.27;
		opacity *= 0.37;
	} else if (region==5) {
		float pulse = 0.72+0.28*cos(TAU*t*1.12-PI);
		float d = abs(UV.x*2.0-1.0);
		float core = 1.0-smoothstep(0.017,0.049+0.75*fwidth(d),d);
		float glow = exp(-5.4*d)*(1.0-d);
		tone = mix(mix(low*1.5,high,glow),vec3(1.65,1.58,2.05),core);
		float fade = (1.0-smoothstep(0.24,1.0,arc.x))*(1.0-smoothstep(0.73,1.0,arc.y));
		opacity = (glow*0.70+core)*fade*pulse;
		cap = 1.0;
	}
	ALBEDO = tone;
	ALPHA = clamp(opacity*cap*edge*(0.90+0.22*front)*smoothstep(0.0,0.063,h),0.0,0.92);
}
