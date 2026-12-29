shader_type spatial;
#include "res://scripts/visual/pilot_detail.gdshaderinc"
#include "res://scripts/visual/paddock_textile.gdshaderinc"
#include "res://scripts/visual/paddock_glove.gdshaderinc"
uniform float wrist_roll = 0.0;
uniform vec3 cloth : source_color;
uniform vec3 accent : source_color;
uniform vec3 skin : source_color;
uniform int cut = 0;
uniform bool distant = false;
uniform bool spectator = false;
uniform float stride = 0.0;
uniform float sway = 0.0;
uniform float yaw = 0.0;
uniform float lift = 0.0;
uniform float clock = 0.0;
uniform vec3 leader = vec3(0.0);
varying vec3 dye;
varying flat float finish;
varying vec3 panel;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	// Blender UVs contain discrete finish and joint IDs on every triangle.
	finish = floor(UV.x * 8.0 + 0.5);
	panel = VERTEX;
	vec3 trim = accent;
	vec3 suit = cloth;
	vec3 skin_tone = skin;
	if (distant || spectator) {
		float joint = floor(UV.y * 8.0 + 0.5);
		float side = mod(joint,2.0) > 0.5 ? -1.0 : 1.0;
		float arms = lift + stride * side * 0.83;
		float glance = yaw;
		vec3 shift = vec3(0.024*sway,-0.855*(1.0-cos(stride)),0.0);
		if (spectator) {
			float phase = INSTANCE_CUSTOM.x * 6.283;
			float tempo = clock * (2.0 + INSTANCE_CUSTOM.y * 1.8);
			float beat = sin(tempo + phase);
			float cheer = 1.0 - smoothstep(4.0,20.0,distance(MODEL_MATRIX[3].xz,leader.xz));
			float energy = 0.18 + 0.82 * cheer;
			trim = COLOR.rgb;
			suit = trim * (0.32 + INSTANCE_CUSTOM.z * 0.4);
			skin_tone = mix(vec3(0.88,0.50,0.31),vec3(0.19,0.57,0.78),INSTANCE_CUSTOM.w);
			arms = 0.57 + energy * (1.35 + sin(tempo + phase + side) * 0.69);
			if (INSTANCE_CUSTOM.z < 0.36 && side < 0.0) arms *= 0.21;
			glance = 0.36*sin(tempo*0.37 + phase);
			shift.x = 0.037*VERTEX.y*beat;
			// Only the jumping spectators leave the floor on a close pass.
			shift.y = 0.122*cheer*max(0.0,beat)*step(0.29,INSTANCE_CUSTOM.z);
		}
		if (joint == 5.0) {
			VERTEX.xz = turn(glance)*VERTEX.xz;
			NORMAL.xz = turn(glance)*NORMAL.xz;
		}
		if (joint >= 1.0 && joint <= 4.0) {
			float pivot = joint < 3.0 ? 0.98 : 1.485;
			mat2 tilt = turn(joint < 3.0 ? -stride * side : arms);
			VERTEX.yz = tilt * (VERTEX.yz - vec2(pivot,0.0)) + vec2(pivot,0.0);
			NORMAL.yz = tilt * NORMAL.yz;
		}
		VERTEX += shift;
	}
	if (!spectator && !distant && UV.y > 0.06) {
		flex_glove(VERTEX,NORMAL,floor(UV.y*8.0+0.5));
	}
	if (wrist_roll!=0.0) {
		mat2 wrist = bend_joint(-wrist_roll*smoothstep(0.197,0.282,-panel.y));
		VERTEX.xz = wrist*VERTEX.xz;
		NORMAL.xz = wrist*NORMAL.xz;
	}
	dye = suit;
	if (finish == 1.0) dye = mix(trim,vec3(0.32,0.31,0.29),0.19)*0.78;
	if (finish == 2.0) dye = vec3(0.026,0.041,0.062);
	if (finish == 3.0) dye = vec3(0.34,0.415,0.48);
	if (finish == 4.0) dye = mix(trim,vec3(0.58,0.93,1.0),0.49);
	if (finish == 5.0) dye = vec3(0.78,0.81,0.86);
	if (finish == 6.0) dye = skin_tone;
	if (finish == 7.0) dye = vec3(0.016,0.075,0.118);
	if (finish == 8.0) {
		dye = mix(suit*0.42,vec3(0.085,0.115,0.155),0.39);
		// Blend the soft waistband into the upper thighs below the belt.
		if (!distant && !spectator && panel.y>0.85 && panel.y<1.10) {
			dye = mix(suit,dye,smoothstep(0.935,1.015,panel.y));
		}
	}
}

void fragment() {
	if (distant) {
		if (screen_threshold(FRAGCOORD.xy) < detail) discard;
	} else if (detail < 1.0 && screen_threshold(FRAGCOORD.xy) >= detail) discard;
	vec3 base = dye;
	float rough = 0.64;
	float metal = 0.035;
	if (!spectator && !distant) {
		if (finish==0.0 && panel.y>1.17 && panel.z<0.0) {
			float ribbon = abs(panel.x)-0.055;
			if (cut==1) ribbon = panel.y-1.355+abs(panel.x)*0.7;
			if (cut==2) ribbon = abs(panel.x)-0.17;
			if (cut==3) ribbon = panel.y-1.348+panel.x*0.6;
			base = mix(base,accent,0.44*(1.0-smoothstep(0.003,0.007+fwidth(ribbon),abs(ribbon))));
		}
		vec2 uv = vec2(panel.x+0.74*panel.z,panel.y+0.14*panel.z);
		surface_finish(base,rough,metal,NORMAL,VIEW,VERTEX,uv,finish);
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = dye * (finish == 4.0 ? 0.47 : 0.012);
}
