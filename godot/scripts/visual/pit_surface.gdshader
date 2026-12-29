shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tread : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 accent : source_color;
uniform bool workshop;
uniform bool night;
uniform bool gallery;
uniform float rain;
uniform float opening;
uniform int level;
uniform vec4 driver;
varying vec3 world;
varying vec3 paint;
varying vec3 normal_world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_world = MODEL_NORMAL_MATRIX*NORMAL;
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
}
void fragment() {
	vec2 p = world.xz;
	vec2 uv = p/(workshop ? 4.0 : 5.8);
	vec3 plate = texture(tread,uv+0.5).rgb;
	vec3 grain = texture(tread,mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*uv*2.7).rgb;
	float close = 1.0-smoothstep(13.0,42.0,length(VERTEX));
	float horizontal = smoothstep(0.78,0.98,normal_world.y);
	float height = dot(plate,vec3(0.22,0.64,0.14));
	float detail = (height-0.45)*0.72+close*(grain.r-0.5)*0.18;
	float puddle = rain*smoothstep(0.22,0.68,grain.b*0.4+plate.g*0.65)*horizontal;
	float occlusion = 1.0;
	vec3 pools = vec3(0.0);
	if (workshop) {
		float under = 1.0-smoothstep(0.18,1.0,length((p-driver.xz)/vec2(2.7,3.3)));
		occlusion -= 0.48*under;
		occlusion -= 0.24*smoothstep(10.5,12.5,abs(p.x));
		float edge = 1.0-smoothstep(0.05,0.62,abs(abs(p.x)-3.76));
		pools += vec3(1.0,0.54,0.13)*edge*(1.0-smoothstep(3.2,4.0,abs(p.y)))*0.11;
		pools += vec3(1.0,0.84,0.57)*0.22*opening*(1.0-smoothstep(3.4,4.7,abs(p.x)))*(1.0-smoothstep(-10.0,-0.5,p.y));
	} else {
		float arcade = (gallery ? 1.0 : 0.0)*(1.0-smoothstep(7.7,9.8,abs(p.x)))*(1.0-smoothstep(4.6,6.6,abs(p.y-0.8)));
		occlusion -= 0.25*arcade;
		float gutter = 1.0-smoothstep(0.1,1.4,abs(abs(p.x)-6.0));
		pools += accent*(night ? 0.17 : 0.07)*gutter;
		if (level>0 && rain>0.0) {
			vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
			r.xz += (grain.rg-0.45)*0.026;
			float fresnel = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
			vec2 led = p+r.xz*(7.4-world.y)/max(r.y,0.18);
			float strip = 1.0-smoothstep(0.04,0.54,abs(mod(led.x,3.2)-1.6));
			float panel = strip*float(gallery)*(1.0-smoothstep(8.0,10.0,abs(led.x)))*(1.0-smoothstep(4.0,6.0,abs(led.y-0.8)));
			vec2 spot = p+r.xz*max(driver.y-world.y+1.1,0.0)/max(r.y,0.18);
			float echo = 1.0-smoothstep(0.35,1.78,length(spot-driver.xz));
			pools += puddle*(accent*(0.14+0.63*fresnel+0.62*panel)+vec3(0.18,0.60,1.0)*echo*(0.3+driver.w));
			occlusion -= puddle*echo*0.32;
		}
	}
	ALBEDO = paint*clamp(1.0+detail*horizontal,0.60,1.32)*occlusion*(1.0-0.21*puddle);
	ROUGHNESS = clamp((workshop ? 0.78 : 0.69)-puddle*0.64-detail*0.15,0.13,0.94);
	METALLIC = workshop ? 0.22 : 0.29;
	EMISSION = pools*horizontal;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 u = cross(dy,NORMAL), v = cross(NORMAL,dx);
	float area = dot(dx,u);
	vec3 slope = sign(area)*(dFdx(height)*u+dFdy(height)*v)/max(0.000001,abs(area));
	NORMAL = normalize(NORMAL-clamp(slope*0.014,vec3(-0.22),vec3(0.22))*close*horizontal);
}
