shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float span = 0.54;
varying vec3 world_p;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 xz=world_p.xz;
	float depth = smoothstep(-8.1,-1.8,xz.y);
	float radius = length(xz);
	float contact = smoothstep(0.06,1.25,radius/span);
	float pool = exp(-0.15*radius*radius);
	float grooves=0.5+0.5*cos(radius*75.);
	vec3 steel = vec3(0.068,0.106,0.146)+vec3(0.1,0.13,0.144)*pool;
	steel *= (0.28+0.72*contact)*(0.35+0.65*depth);
	ALBEDO=OUTPUT_IS_SRGB ? steel : pow(steel,vec3(2.2));
	METALLIC=0.34;
	ROUGHNESS=mix(0.93,0.66+0.04*grooves,contact*depth);
	SPECULAR=0.26*contact*depth;
}
