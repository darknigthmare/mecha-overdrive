shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D beach : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler3D clouds : filter_linear, repeat_enable;
uniform vec3 sky_tint : source_color;
uniform vec3 dust_color : source_color;
uniform vec3 solar_tint : source_color;
uniform vec3 sun;
uniform int region;
uniform int detail = 1;
uniform float seconds;
uniform float wetness;
uniform bool tides = false;
uniform vec2 waterline;
uniform float front;
uniform float day;
uniform float deposit;
uniform vec2 wind;
uniform bool rain;
uniform bool atmospheric;
uniform float row = 0.75;
#include "res://scripts/visual/frontier_panorama.gdshaderinc"
uniform vec4 footprints[8];
uniform int racers;
uniform int mirrors;
uniform bool shipping = false;
uniform vec4 hulls[3];
uniform int tow_ship = -1;
uniform bool tow_link = false;
uniform float tow_time;
uniform vec4 units[8];
uniform vec4 paints[8];

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float dist = length(VERTEX);
	float shelter = COLOR.b;
	float soft = COLOR.r;
	if (tides) soft = (soft*(1.0-UV.x-UV.y)+dot(UV,waterline))*(1.0-COLOR.a);
	float near_detail = 1.0-smoothstep(30.0,155.0,dist);
	float wet = smoothstep(0.35,0.95,soft);
	vec2 uv = p*(region==2 ? 0.031 : 0.052);
	vec2 uv_big = mat2(vec2(0.71,0.70),vec2(-0.70,0.71)) * uv * 0.27;
	vec3 grain = texture(beach,uv).rgb;
	vec3 broad = texture(beach,uv_big).rgb;
	vec3 road = mix(grain,broad,0.23 + 0.38*(1.0-near_detail));
	float relief = dot(grain,vec3(0.35,0.48,0.17));
	float glint = 0.0;
	float gloss = 0.82;
	float pools = 0.0;
	vec3 fire = vec3(0.0);
	vec3 reflected = vec3(0.0);
	float phase = seconds*0.83;
	// Wind aligns long waves. Advect shorter ones with broad colour noise so
	// that a moving camera never sees the regular interference of two sines.
	vec2 ripple = vec2(0.0);
	if (region == 0) {
		road *= mix(vec3(0.54,0.39,0.41),vec3(1.04,1.10,1.04),soft);
		road += vec3(0.13,0.029,0.011)*(1.0-soft)*(0.5+0.5*sin(p.y*0.48+p.x*0.087+grain.r*4.0));
		glint = pow(max(0.0,grain.r),14.0) * 0.38;
	} else if (region == 1) {
		road = mix(road*vec3(0.74,0.85,0.70),vec3(0.024,0.22,0.25)+0.29*road*vec3(0.2,0.95,1.2),wet);
		pools = max(wet,wetness*0.6*(1.0-shelter));
		vec2 swell = p*vec2(0.094,0.062) + vec2(phase*0.041, -phase*0.072);
		vec2 currents = texture(beach,swell*0.18+vec2(-0.02,0.018)*phase).rg - vec2(0.52,0.43);
		vec2 distorted = mat2(vec2(0.79,0.61),vec2(-0.61,0.79)) * swell + 0.25*currents;
		float capillary = texture(beach,distorted*vec2(0.93,2.1)-0.05*phase).g;
		float bank = sin(p.y*0.435+p.x*0.32-phase*1.04+currents.g*2.7+0.58*sin(p.x*0.29));
		float trough = sin(p.x*0.86-p.y*1.16+phase*1.63+3.8*currents.r+0.98*bank+2.7*capillary);
		ripple = 0.42*vec2(bank,trough)+currents*1.53+vec2(capillary-0.45,0.26-broad.g)*0.63;
		float edge_light = 1.0-abs(0.61*bank+0.39*trough+0.7*(capillary-0.38));
		float caustic = pow(clamp(edge_light,0.0,1.0),13.0);
		float foam = smoothstep(0.39,0.71,soft+0.15*ripple.x)*(1.0-smoothstep(0.69,0.98,soft+0.05*trough));
		float shallows = clamp(0.50+currents.r*0.8-0.6*currents.g+0.17*bank,0.0,1.0);
		road = mix(road,vec3(0.002,0.048,0.12)+vec3(0.00,0.16,0.155)*shallows,wet*0.61);
		road += vec3(0.29,0.61,0.54)*foam*(0.6+0.65*relief);
		road += vec3(0.045,0.117,0.13)*caustic*near_detail*wet;
		gloss = mix(0.73,0.155,pools);
		if (tides) {
			float terrace = COLOR.a;
			float strip = 4.0*terrace*(1.0-terrace);
			float flood = dot(UV,waterline);
			road = mix(road,vec3(0.24,0.137,0.042)+grain*vec3(0.97,0.71,0.33),terrace);
			fire = vec3(1.0,0.61,0.09)*strip*(0.22+0.51*relief);
			road += vec3(0.023,0.25,0.29)*flood*(0.78+0.14*bank+0.09*capillary);
			float wash = smoothstep(0.41,0.72,flood)*(1.0-smoothstep(0.72,1.0,flood));
			road += vec3(0.24,0.47,0.42)*wash*(0.55+0.45*trough);
			gloss = mix(gloss,0.83,terrace);
			pools *= 1.0-terrace;
		}
	} else if (region==2) {
		road = mix(vec3(0.33,0.47,0.65)+broad*0.40,road*0.81,soft);
		pools = wet*0.90;
		gloss = mix(0.75,0.19,pools);
		glint = smoothstep(0.5,0.94,grain.b)*0.16*wet;
		ripple = grain.rg - vec2(0.38);
	} else if (region==4) {
		// Dry root ridges are visibly firmer than loose amber leaf beds.
		float leaves = smoothstep(0.08,0.36,grain.r-0.64*grain.g);
		vec3 roots = (road+0.037)*vec3(0.60,1.39,0.83);
		road = mix(roots,vec3(0.093,0.043,0.012)+road*vec3(1.65,0.91,0.42),soft);
		vec2 sway = 0.023*vec2(sin(phase*0.71),cos(phase*0.93));
		vec3 dapple = texture(beach,p*0.0067+0.19*broad.gb+sway).rgb;
		float sun_patch = smoothstep(0.032,0.29,dapple.r*0.56+broad.g*0.31+grain.b*0.13);
		road *= mix(vec3(0.71,0.78,0.84),vec3(1.1,1.08,1.06),sun_patch);
		road = mix(road,road.rrg*vec3(0.94,0.47,0.37),0.14);
		road *= 0.95-0.42*COLOR.g*(0.92-0.54*sun_patch);
		glint = 0.076*sun_patch*near_detail*leaves*soft;
		pools = wetness*0.43*(1.0-shelter)*(1.0-0.45*soft);
		gloss = 0.84-0.61*pools;
	} else if (region==5) {
		// Salt ridges break up the reflection of the storm, with ripples
		// only on the flooded flats. Dry mica sparkles at a grazing angle.
		float crystal = smoothstep(0.32,0.71,relief+0.32*grain.b);
		float fringe = 1.0-smoothstep(0.0,0.23,abs(soft-0.55));
		vec2 tiny = texture(beach,p*0.038+vec2(0.04,-0.01)*phase).gb - vec2(0.41);
		ripple = tiny*0.26+vec2(sin(p.x*1.46+p.y+phase),cos(p.y*1.4-phase+tiny.x))*0.11;
		pools = clamp(0.23+0.71*wet+0.16*wetness*(1.0-shelter),0.0,1.0);
		road = mix((road+0.064)*vec3(0.81,0.83,1.1),vec3(0.016,0.012,0.056)+road*0.083,wet);
		road += vec3(0.14,0.18,0.33)*fringe*crystal;
		gloss = mix(0.46,0.079,pools);
		glint = pow(crystal,3.0)*near_detail*(1.0-wet)*0.084;
		fire = vec3(0.31,0.13,0.71)*fringe*crystal*(0.1+0.22*front);
	} else {
		float pressure = sin(p.y*0.38+1.49*sin(p.x*0.092)+p.x*0.031+3.1*broad.r);
		float pores = smoothstep(0.025,0.19,grain.r-0.98*grain.g);
		float gash = 1.0-smoothstep(0.0,0.16,abs(pressure+0.93-0.33*relief));
		float pulse = 0.85+0.15*sin(phase*1.6+p.x*0.038+p.y*0.097);
		fire = vec3(1.0,0.135,0.014) * (pores*near_detail*1.2 + gash*gash*(0.12+0.85*pores)) * pulse * (1.0+0.48*front);
		road = mix(road*vec3(0.57,0.59,0.82),vec3(0.059,0.043,0.073)+broad*vec3(0.61,0.44,0.36),soft);
		pools = 0.74*(1.0-soft);
		gloss = mix(0.74,0.22,pools);
		ripple = grain.rg-vec2(0.21);
	}
	if (detail>0 && dist<160.0) {
		vec2 layer = uv*vec2(4.3,4.1);
		float micro = texture(beach,layer).g;
		road *= 1.0+near_detail*0.42*(micro-broad.g)*(1.0-wet*0.68);
		vec3 east = (VIEW_MATRIX*vec4(1.0,0.0,0.0,0.0)).xyz;
		vec3 south = (VIEW_MATRIX*vec4(0.0,0.0,1.0,0.0)).xyz;
		vec2 bump = mix(vec2(relief-micro,grain.g-broad.g)*0.34,ripple*0.074,pools);
		NORMAL = normalize(NORMAL+(east*bump.x+south*bump.y)*near_detail);
	}
	if (pools>0.01) {
		vec3 echo = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
		float rim = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.0);
		reflected = hemicycle(horizon,vec3(echo.x,abs(echo.y),echo.z),row,2.25) * (0.055+0.33*rim) * pools * (0.65+0.35*day);
	}
	if (region==5) reflected *= vec3(1.12,1.06,1.23);
	// Intersect the reflected ray with local paint volumes. The banked
	// surface supplies the reflection plane; no second camera on WebGL.
	if (mirrors > 0 && pools > 0.03 && length(VERTEX) < 70.0) {
		vec3 up = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
		vec3 bounced = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
		bounced = normalize(bounced + (grain-vec3(0.38))*0.065);
		float nearest = 14.0;
		vec3 coat = vec3(0.0);
		float mask_car = 0.0;
		for (int i=0; i<mirrors; i++) {
			vec3 delta = units[i].xyz - world + up * (0.52 * paints[i].a);
			float along = dot(bounced,delta);
			if (along < 0.0 || along >= nearest || units[i].w <= 0.0) { continue; }
			vec3 sep = delta-bounced*along;
			float h = dot(up,sep);
			float ratio = length(vec2(length(sep-up*h)/max(units[i].w*0.49,0.4),h/max(paints[i].a*0.46,0.45)));
			if (ratio < 1.0) {
				nearest = along;
				mask_car = 1.0-smoothstep(0.38,1.0,ratio);
				coat = paints[i].rgb*0.62+vec3(0.17,0.4,0.51)*pow(max(1.0-abs(h+0.15),0.0),9.0);
			}
		}
		float amount = mask_car*pools*(1.0-smoothstep(5.0,14.0,nearest));
		road *= 1.0-0.7*amount;
		reflected = mix(reflected,coat*0.68,amount);
		float sheen = max(0.0,dot(sun,bounced));
		reflected += solar_tint*pow(sheen,140.0)*pools*0.26*(1.0-0.7*front);
	}
	float shade = 0.57 * COLOR.g;
	if (atmospheric && detail > 0) {
		float low = textureLod(clouds,vec3(p.x*0.0026+wind.x,0.31,p.y*0.0026+wind.y),0.0).r;
		shade += smoothstep(0.39,0.71,low)*(0.19+front*0.21);
	}
	road = mix(road,dust_color,deposit*(0.28+0.3*relief)*(1.0-shelter));
	if (dist<110.0) {
		for (int i=0; i<racers; i++) {
			vec2 d = (p-footprints[i].xy)*footprints[i].zw;
			shade = max(shade,0.71*(1.0-smoothstep(0.18,1.0,dot(d,d))));
		}
	}
	// Exact orientation and extent of the three passing carriers. The
	// luminous capture zone follows the actual terrain, even at a ford.
	vec3 tow=vec3(0.0);
	if (shipping && dist<350.0) {
		for (int i=0;i<3;i++) {
			vec2 d=hulls[i].xy-p;
			vec2 axis=hulls[i].zw;
			float along=dot(d,axis);
			float side=abs(dot(d,vec2(-axis.y,axis.x)));
			vec2 patch_uv=vec2(along,side)*vec2(0.073,0.087);
			float penumbra=(1.0-smoothstep(0.20,1.22,dot(patch_uv,patch_uv)));
			shade=max(shade,0.55*penumbra*(1.0-smoothstep(200.0,345.0,dist)));
			if (i==tow_ship && along>3.0 && along<92.0 && side<28.0) {
				float inside=smoothstep(3.0,8.0,along)*(1.0-smoothstep(87.0,92.0,along));
				float edge=1.0-smoothstep(0.36,1.31,abs(side-26.2));
				float repeat_line=fract((along-side*0.42)*0.065+tow_time*0.79);
				float bars=(1.0-smoothstep(0.035,0.11,abs(repeat_line-0.5)))*(1.0-smoothstep(6.0,9.0,side));
				vec3 light=tow_link ? vec3(0.05,0.87,0.57) : vec3(1.0,0.29,0.012);
				tow+=light*inside*(0.09+0.86*edge+0.66*bars);
			}
		}
	}
	float border = max(abs(p.x),abs(p.y));
	float fence = smoothstep(914.0,957.0,border);
	vec3 safety = vec3(0.92,0.28,0.044)*fence*smoothstep(0.2,0.58,cos(border*0.78));
	road = mix(road,road*vec3(0.7,0.83,0.9),COLOR.g);
	road *= (region==2 ? 0.70 : region==1 ? 0.64 : 0.85);
	// Permanent skylight occlusion also works with shadow maps off.
	shade = max(shade,shelter*0.63);
	vec3 minerals = region==0 ? vec3(1.0,0.31,0.04) : region==1 ? vec3(0.06,0.96,0.74) : region==2 ? vec3(0.09,0.43,1.0) : vec3(1.0,0.12,0.037);
	if (region==4) minerals = vec3(1.0,0.55,0.021);
	if (region==5) minerals = vec3(0.55,0.17,1.0);
	float mouth = (1.0-abs(2.0*shelter-1.0));
	vec3 bounce = minerals*(shelter*0.041+mouth*mouth*0.10)*(0.47+0.61*relief);
	reflected *= 1.0-shelter*0.87;
	ALBEDO = road*(1.0-shade);
	ROUGHNESS = gloss;
	SPECULAR = 0.14+pools*0.17;
	METALLIC = 0.12 + pools*0.10;
	EMISSION = (reflected + glint*solar_tint + road*(0.046+0.07*(1.0-day)))*(1.0-shade)+safety+fire+bounce+tow;
}
