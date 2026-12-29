shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 tint : source_color;
uniform float reach = 120.0;
varying float shade;
void vertex() {
	float distance_to_view = length(MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD);
	float presence = 1.0-smoothstep(reach*0.57,reach,distance_to_view);
	shade = smoothstep(-0.04,0.61,VERTEX.y);
	VERTEX *= presence;
}
void fragment() {
	ALBEDO = tint * COLOR.rgb * (0.57+0.46*shade);
	METALLIC = 0.18;
	ROUGHNESS = 0.79-0.29*shade;
}
