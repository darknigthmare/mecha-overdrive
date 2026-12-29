shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The albedo sheet is four horizontal materials. The indicators use live
// readings sampled from the current vehicle rather than an animation timer.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 trim : source_color;
uniform float repeat_x = 1.0;
uniform int kind = 0;
uniform vec3 readings = vec3(0.0);
varying vec3 local;
varying vec3 n;
varying vec4 paint;

void vertex() {
	local = VERTEX;
	n = NORMAL;
	paint = COLOR;
}

float fill(float value, float low, float high) {
	return 1.0-smoothstep(low,high,value);
}

void fragment() {
	vec3 base = vec3(0.025,0.038,0.060);
	float diffuse = 0.41 + 0.44*max(0.0,dot(NORMAL,normalize(vec3(-0.4,0.7,0.67))));
	float edge = pow(clamp(1.0-abs(dot(NORMAL,VIEW)),0.0,1.0),2.0);
	vec3 reflection = vec3(0.19,0.29,0.36)*edge;
	if (kind==0) {
		// Indexed sleeves, articulated digits, caps and cuffs in a single draw.
		float mat = paint.a;
		vec2 uv = vec2(0.03+0.94*UV.x,fract(UV.y*3.0));
		float gloss = 0.22;
		if (mat>0.82) {
			vec3 fibre = texture(atlas,vec2(uv.x,0.758+0.235*uv.y)).rgb;
			base = paint.rgb*mix(vec3(0.42),fibre,0.86)*1.95;
		} else if (mat>0.48) {
			vec3 hide = texture(atlas,vec2(uv.x,0.505+0.23*uv.y)).rgb;
			base = paint.rgb*(0.36+1.68*hide);
		} else {
			base = paint.rgb*1.12;
			gloss = 0.76;
		}
		base = base*diffuse+reflection*gloss + vec3(0.17,0.22,0.25)*gloss*pow(max(0.0,dot(NORMAL,normalize(vec3(0.23,0.58,0.78)))),14.0);
		if (mat<0.10) {
			// Induction ring. Each side reports steering, thrust and impact.
			vec3 charge = mix(trim,vec3(0.27,0.93,1.0),0.51);
			base = mix(charge*(0.36+0.69*readings.x+0.42*readings.y),vec3(1.0,0.17,0.05),clamp(readings.z*4.0,0.0,1.0));
		}
	} else {
		// Planar UVs on each bevel and on the face. Keep the hardware's
		// pitch constant instead of stretching it down the whole pillar.
		vec2 panel_uv = local.xy;
		if (abs(n.y)>0.68) {panel_uv = vec2(local.x,-local.z);}
		if (abs(n.x)>0.68) {panel_uv = vec2(local.z,local.y);}
		if (kind==2) {panel_uv = vec2(panel_uv.y,-panel_uv.x);}
		vec2 uv = clamp(panel_uv+0.5,vec2(0.0),vec2(1.0));
		uv.x = fract(uv.x*repeat_x);
		vec2 metal = vec2(0.01+uv.x*0.98,0.01+0.228*(1.0-uv.y));
		vec3 frame = texture(atlas,metal).rgb;
		base = frame*(0.28+0.52*diffuse)+reflection*0.17;
		if (kind==2) {
			float groove = fill(abs(abs(panel_uv.y)-0.345),0.012,0.048);
			base += vec3(0.065,0.084,0.1)*groove*diffuse;
		}
		if (kind==3) {
			vec3 rubber = texture(atlas,vec2(uv.x,0.502+uv.y*0.235)).rgb;
			base = rubber*0.65*diffuse+reflection*0.15;
		}
		if (kind==4) {
			base = texture(atlas,vec2(0.006+uv.x*0.988,0.254+(1.0-uv.y)*0.229)).rgb*(0.45+0.67*diffuse);
		}
		if ((kind==1 || kind==2) && abs(n.z)>0.43) {
			float seam = fill(abs(panel_uv.y+0.32),0.015,0.046);
			base += trim*(seam*0.42);
		}
		if (kind==5 && abs(n.z)>0.34) {
			// Speed, heat and boost state.
			vec2 panel = vec2(2.0*abs(panel_uv.x),panel_uv.y);
			float level = panel_uv.x<0.0 ? readings.x : readings.y;
			float bar = (0.18+0.82*step(panel.x,level*0.86+0.07))*step(0.09,panel.x);
			float pitch = smoothstep(0.03,0.20,fract(panel.x*17.0));
			float h = fill(abs(panel.y-0.01),0.175,0.20);
			vec3 light = panel_uv.x<0.0 ? vec3(0.17,0.85,1.0) : vec3(1.0,0.58,0.085);
			if (readings.y>0.83 && panel_uv.x>0.0) {light = vec3(1.0,0.094,0.028);}
			float ticks = fill(abs(panel.y-0.28),0.02,0.046)*step(0.15,fract(panel.x*21.0));
			float hub = step(panel.x,0.066)*fill(abs(panel.y),0.15,0.22);
			base = vec3(0.01,0.03,0.065)+light*(ticks*0.67+pitch*h*(0.12+0.84*bar))+hub*(0.17+readings.z)*trim;
		}
	}
	ALBEDO = base;
}
