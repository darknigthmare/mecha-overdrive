shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float span = 0.54;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_p;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 xz=world_p.xz;
	float depth = smoothstep(-8.1,-2.0,xz.y);
	float radius = length(xz);
	float contact = smoothstep(0.05,1.15,radius/span);
	vec3 deck=texture(grain,xz*0.36).rgb;
	float value=dot(deck,vec3(0.3,0.6,0.1));
	value=OUTPUT_IS_SRGB?value:sqrt(value);
	vec2 slab=abs(fract(xz*0.45+0.5)-0.5);
	vec2 line=1.0-smoothstep(vec2(0.0),0.002+fwidth(xz)*0.48,0.5-slab);
	float seam=max(line.x,line.y);
	float pool=exp(-0.13*radius*radius);
	float wear=0.5+0.5*cos(radius*69.0);
	vec3 concrete=mix(vec3(0.082,0.085,0.088),vec3(0.25,0.24,0.223),value+0.41*pool);
	concrete *= (0.32+0.68*contact)*(0.55+0.45*depth)*(1.0-0.38*seam);
	vec3 windows=textureLod(plate,vec2(SCREEN_UV.x,clamp(0.53-0.04*xz.y,0.14,0.71)),5.2).rgb;
	ALBEDO=OUTPUT_IS_SRGB?concrete:pow(concrete,vec3(2.2));
	EMISSION=windows*depth*contact*(0.08+0.21*value);
	METALLIC=0.18;
	ROUGHNESS=mix(0.97,0.55+0.05*wear+0.21*value,contact*depth);
	SPECULAR=0.34*contact*depth;
}
