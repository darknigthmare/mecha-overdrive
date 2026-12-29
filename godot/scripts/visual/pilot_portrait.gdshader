shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://scripts/visual/pilot_detail.gdshaderinc"
uniform vec3 tint : source_color;
uniform bool active = true;
uniform bool onboard = false;
uniform float phase = 0.0;
uniform float steering = 0.0;
varying vec3 pigment;

void vertex() {
	float region = COLOR.a;
	pigment = region < 0.16 ? tint : COLOR.rgb;
	if (active) {
		float t = TIME + phase;
		float blink = 1.0 - smoothstep(0.023,0.117,abs(mod(t,3.83)-1.34));
		float glance = smoothstep(0.12,0.66,sin(t*1.4))-0.46;
		float jaw = (0.33+0.67*abs(sin(t*11.0))) * smoothstep(0.26,0.83,sin(t*1.54));
		if (region > 0.2 && region < 0.35) {
			VERTEX.y -= jaw * (region < 0.28 ? 0.012 : 0.005);
			if (region > 0.28) VERTEX.y += (VERTEX.y + 0.108 + jaw * 0.005)*jaw*0.75;
		} else if (region > 0.38 && region < 0.46) {
			VERTEX.y += jaw * 0.008 - blink * 0.005;
		} else if (region > 0.5 && region < 0.78) {
			float middle = region > 0.65 ? 0.098 : 0.013;
			VERTEX.y = mix(VERTEX.y,middle,blink*0.98);
			if ((region > 0.57 && region < 0.62) || region > 0.69) VERTEX.x += glance*0.014;
		}
		float yaw = (onboard ? -steering*0.37 : glance*0.14) * smoothstep(-0.22,-0.14,VERTEX.y);
		mat2 turn = mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
		VERTEX.xz = turn*VERTEX.xz;
		NORMAL.xz = turn*NORMAL.xz;
	}
}

void fragment() {
	if (detail < 1.0 && screen_threshold(FRAGCOORD.xy) >= detail) discard;
	vec3 base = pigment * (0.28 + 0.72*pigment);
	ALBEDO = base * (onboard ? 0.89 : 0.60);
	ROUGHNESS = 0.67;
	EMISSION = base * (onboard ? 0.58 : 0.16);
}
