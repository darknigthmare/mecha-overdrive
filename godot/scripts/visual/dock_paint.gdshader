shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D tread : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alloy : repeat_enable, filter_linear_mipmap;
uniform float spacing = 4.0;
uniform float wall_scale = 1.65;
uniform vec2 alignment;
uniform float ink = 0.55;
uniform vec3 accent : source_color;
uniform bool hall = false;
varying vec3 local_point;
varying vec3 local_n;
varying vec3 dye;

void vertex() {
	local_point = VERTEX;
	local_n = NORMAL;
	// Batch colours are sRGB, including in the compatibility renderer.
	dye = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 n = abs(normalize(local_n));
	bool top_face = n.y > max(n.x,n.z);
	vec2 uv = (n.x > n.z ? local_point.zy : local_point.xy)/wall_scale;
	vec3 grain = texture(alloy,uv).rgb;
	vec3 plate = texture(tread,local_point.xz/spacing+alignment).rgb;
	float base = top_face ? 0.47 : 0.25;
	vec3 coat = top_face ? plate : grain;
	float detail = dot(coat,vec3(0.27,0.55,0.18));
	float value = mix(1.0, clamp(detail/base,0.18,1.56), ink);
	// A soft lip at the slipways, plus darker recesses under the shuttles.
	float cavity = top_face ? 0.86 : 0.95;
	float pool = 0.0;
	if (hall && top_face) {
		float offset = abs(mod(local_point.x,22.0)-11.0);
		float bay = (1.0-smoothstep(3.2,6.6,offset)) * (1.0-smoothstep(-3.2,-0.27,local_point.z));
		cavity -= 0.36*bay;
		pool = (1.0-smoothstep(0.0,1.5,abs(offset-8.92))) * (1.0-smoothstep(-2.0,0.0,local_point.z));
	}
	float cut = clamp((base - detail)*1.3,0.0,0.65);
	ALBEDO = dye * value * cavity * mix(vec3(1.0), clamp(coat/base,vec3(0.55),vec3(1.4)),0.13);
	ROUGHNESS = clamp(0.55 + cut * 0.90 + (0.50-coat.g)*0.26,0.33,0.9);
	METALLIC = top_face ? 0.21 : 0.36;
	SPECULAR = 0.43;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 x_axis = cross(dy,NORMAL);
	vec3 y_axis = cross(NORMAL,dx);
	float area = dot(dx,x_axis);
	vec3 slope = (x_axis*dFdx(detail) + y_axis*dFdy(detail)) * sign(area);
	float closeup = 1.0-smoothstep(10.0,24.0,-VERTEX.z);
	NORMAL = normalize(NORMAL - clamp(slope*0.012/max(abs(area),0.0000001),vec3(-0.25),vec3(0.25))*closeup);
	EMISSION = accent * (0.052 * pool);
}
