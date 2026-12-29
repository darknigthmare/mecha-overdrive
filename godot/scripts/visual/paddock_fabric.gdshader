shader_type spatial;
#include "res://scripts/visual/paddock_textile.gdshaderinc"
#include "res://scripts/visual/paddock_glove.gdshaderinc"
// Technician arms use one surface for tool, upper arm and wrist. Take
// digit vertices back to elbow space before applying the same grip.
uniform vec4 elbow_frame = vec4(0.0,0.0,0.0,1.0);
varying vec2 cloth_uv;
varying flat float finish;

void vertex() {
	finish = floor(COLOR.a*12.0+0.5)-1.0;
	cloth_uv = UV;
	if (UV.x>10.5) {
		mat2 frame = bend_joint(elbow_frame.z);
		VERTEX.yz = transpose(frame)*(VERTEX.yz-elbow_frame.xy);
		NORMAL.yz = transpose(frame)*NORMAL.yz;
		VERTEX.x *= elbow_frame.w;
		NORMAL.x *= elbow_frame.w;
		flex_glove(VERTEX,NORMAL,floor(UV.x-9.5));
		VERTEX.x *= elbow_frame.w;
		NORMAL.x *= elbow_frame.w;
		VERTEX.yz = frame*VERTEX.yz+elbow_frame.xy;
		NORMAL.yz = frame*NORMAL.yz;
		cloth_uv = vec2(VERTEX.x+VERTEX.z,VERTEX.y);
	}
}

void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float metal = 0.08;
	float rough = 0.68;
	surface_finish(base,rough,metal,NORMAL,VIEW,VERTEX,cloth_uv,finish);
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = base * (finish==4.0 ? 0.37 : 0.015);
}
