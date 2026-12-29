shader_type spatial;
#include "res://scripts/visual/pilot_detail.gdshaderinc"
uniform vec3 cloth : source_color;
uniform vec3 accent : source_color;
uniform vec3 skin : source_color;
uniform bool distant = false;
uniform bool spectator = false;
uniform float stride = 0.0;
uniform float lift = 0.0;
uniform float clock = 0.0;
uniform vec3 leader = vec3(0.0);
varying vec3 dye;
varying float finish;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	// Blender UVs contain discrete finish and joint IDs on every triangle.
	finish = floor(UV.x * 8.0 + 0.5);
	vec3 trim = accent;
	vec3 suit = cloth;
	vec3 skin_tone = skin;
	if (distant || spectator) {
		float joint = floor(UV.y * 8.0 + 0.5);
		float side = mod(joint,2.0) > 0.5 ? -1.0 : 1.0;
		float arms = lift + stride * side * 0.83;
		if (spectator) {
			float phase = INSTANCE_CUSTOM.x * 6.283;
			float tempo = clock * (2.0 + INSTANCE_CUSTOM.y * 1.8);
			float beat = sin(tempo + phase);
			float cheer = 1.0 - smoothstep(4.0, 20.0, distance(MODEL_MATRIX[3].xz, leader.xz));
			float energy = 0.18 + 0.82 * cheer;
			trim = COLOR.rgb;
			suit = trim * (0.32 + INSTANCE_CUSTOM.z * 0.4);
			skin_tone = mix(vec3(0.88,0.50,0.31),vec3(0.19,0.57,0.78),INSTANCE_CUSTOM.w);
			arms = 0.57 + energy * (1.35 + sin(tempo + phase + side) * 0.69);
			// Some spectators hold one arm high, others pump both fists.
			if (INSTANCE_CUSTOM.z < 0.36 && side < 0.0) arms *= 0.21;
			if (joint == 5.0) {
				mat2 yaw = turn(0.36 * sin(tempo * 0.37 + phase));
				VERTEX.xz = yaw * VERTEX.xz;
				NORMAL.xz = yaw * NORMAL.xz;
			}
			VERTEX.x += 0.047 * VERTEX.y * beat;
			VERTEX.y += energy * 0.137 * max(0.0,beat);
		}
		if (joint >= 1.0 && joint <= 4.0) {
			float pivot = joint < 3.0 ? 0.98 : 1.465;
			mat2 tilt = turn(joint < 3.0 ? -stride * side : arms);
			VERTEX.yz = tilt * (VERTEX.yz - vec2(pivot,0.0)) + vec2(pivot,0.0);
			NORMAL.yz = tilt * NORMAL.yz;
		}
	}
	dye = suit;
	if (finish == 1.0) dye = trim;
	if (finish == 2.0) dye = vec3(0.012,0.022,0.046);
	if (finish == 3.0) dye = vec3(0.29,0.38,0.48);
	if (finish == 4.0) dye = mix(trim,vec3(0.58,0.93,1.0),0.49);
	if (finish == 5.0) dye = vec3(0.78,0.81,0.86);
	if (finish == 6.0) dye = skin_tone;
	if (finish == 7.0) dye = vec3(0.016,0.075,0.118);
}

void fragment() {
	if (distant) {
		if (screen_threshold(FRAGCOORD.xy) < detail) discard;
	} else if (detail < 1.0 && screen_threshold(FRAGCOORD.xy) >= detail) discard;
	ALBEDO = dye;
	ROUGHNESS = finish == 0.0 ? 0.81 : (finish == 2.0 ? 0.65 : 0.36);
	METALLIC = finish == 3.0 ? 0.72 : 0.08;
	EMISSION = dye * (finish == 4.0 ? 0.91 : 0.051);
}
