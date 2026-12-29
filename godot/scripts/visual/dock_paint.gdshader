shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D tread : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alloy : repeat_enable, filter_linear_mipmap;
uniform float spacing = 4.0;
uniform float wall_scale = 1.65;
uniform vec2 alignment;
uniform float ink = 0.55;
uniform vec3 accent : source_color;
uniform vec3 bay_color[4];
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
	vec3 spill = vec3(0.0);
	float polish = 0.0;
	// Only the ground plates share these joins. The service pad, consoles
	// and hull tops are in the same mesh but have their own surface detail.
	vec2 footprint = max(fwidth(local_point.xz),vec2(0.002));
	if (hall && top_face && abs(local_point.y)<0.004) {
		vec2 tile = 2.0-abs(mod(local_point.xz+2.0,4.0)-2.0);
		float edge = min(tile.x,tile.y);
		float aa = max(footprint.x,footprint.y);
		float near_tile = 1.0-smoothstep(0.035,0.12,aa);
		float lip = 1.0-smoothstep(0.0,0.017+aa,abs(edge-0.058));
		float pin = length(tile-vec2(0.15));
		float recess = 1.0-smoothstep(0.033,0.043+aa,pin);
		float cap = 1.0-smoothstep(0.008,0.020+aa,pin);
		polish = (lip*0.65+cap)*near_tile;
		cavity += (0.18*lip - 0.5*recess + 0.54*cap)*near_tile;
		float offset = abs(mod(local_point.x,22.0)-11.0);
		float apron = (1.0-smoothstep(0.0,1.7,abs(local_point.z+11.1)-10.85))*(1.0-smoothstep(43.0,44.0,abs(local_point.x)));
		float bay = (1.0-smoothstep(3.2,6.6,offset)) * (1.0-smoothstep(-3.2,-0.27,local_point.z));
		cavity *= 1.0-0.42*bay*apron;
		// Inset light bars repeat every 3.6 m. Integrate their reflection
		// into a wider lobe at grazing angles, in each crew's livery.
		float rim = abs(offset-8.92);
		float face = clamp(1.0-dot(NORMAL,VIEW),0.0,1.0);
		float gloss = face*face;
		float run = abs(mod(local_point.z+3.4,3.6)-1.8);
		float source = 1.0-smoothstep(1.18,1.70,run);
		float glow = 0.16*(1.0-smoothstep(0.0,0.77,rim))*source;
		glow += (0.06+gloss*0.21)*(1.0-smoothstep(0.0,2.1,rim))*(0.66+0.34*source);
		glow += 0.043*(1.0-smoothstep(0.0,1.25,offset))*(1.0-smoothstep(0.0,3.0,abs(local_point.z+2.0)));
		int berth = int(clamp(floor(local_point.x/22.0)+2.0,0.0,3.0));
		spill = bay_color[berth]*glow*apron*clamp(value,0.43,1.23);
	}
	float cut = clamp((base - detail)*1.3,0.0,0.65);
	ALBEDO = dye * value * cavity * mix(vec3(1.0), clamp(coat/base,vec3(0.55),vec3(1.4)),0.13);
	ROUGHNESS = clamp(0.55 - polish*0.27 + cut * 0.90 + (0.50-coat.g)*0.26,0.33,0.9);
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
	EMISSION = spill + accent*polish*0.018;
}
