shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float clock;
uniform sampler2D spray : repeat_enable, filter_linear_mipmap;

void vertex() {
	float t = UV.y;
	VERTEX.z += t*t*2.7 + 0.63*sin(clock*1.73+UV.x*7.7+t*11.0)*t;
	VERTEX.x *= 0.65+0.57*t;
}
void fragment() {
	vec2 uv = UV;
	float depth = clamp(uv.y,0.0,1.0);
	float veil = texture(spray,uv*vec2(0.65,0.23)-vec2(0.0,clock*0.20)).r;
	float strands = texture(spray,uv*vec2(1.33,0.21)-vec2(0.0,clock*0.33)).g;
	float edge = smoothstep(0.0,0.21,0.52-abs(uv.x-0.5)+0.085*(veil-0.5));
	float fizz = smoothstep(0.78,1.0,depth+veil*0.05);
	float w = smoothstep(0.28,0.59,0.52*veil+0.48*strands+0.19*fizz);
	vec3 sun = mix(vec3(0.16,0.68,0.85),vec3(0.79,1.0,1.0),w);
	ALBEDO = sun * (0.65+0.31*depth);
	ALPHA = (0.22+0.44*w+0.20*fizz)*edge*smoothstep(1.6,9.0,length(VERTEX));
}
