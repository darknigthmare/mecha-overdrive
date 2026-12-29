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
uniform int district;
uniform bool convoy;
uniform float phase_time;
uniform vec4 chassis[4];
uniform vec4 livery[4];
uniform vec2 shops[8];
uniform vec3 signs[8];
varying float deck;
varying vec3 world;
varying vec3 paint;
varying vec3 normal_world;
void vertex() {
	deck = float(COLOR.a < 0.75);
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_world = MODEL_NORMAL_MATRIX*NORMAL;
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
}
// Analytic ripples remain attached to paving in every camera and playback rate.
float drops(vec2 uv, float t, float aa) {
	vec2 cell = floor(uv);
	vec3 m = fract(vec3(cell.xyx)*vec3(0.1131,0.1099,0.1371));
	m += dot(m,m.zyx+31.7);
	vec3 seed = fract((m.xxy+m.yzz)*m.zyx);
	float life = fract(t+seed.z);
	float rim = length(fract(uv)-0.25-0.5*seed.xy)-life*0.24;
	return (1.0-smoothstep(0.004,0.023+aa,abs(rim)))*smoothstep(0.0,0.16,life)*(1.0-life);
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
	vec3 base = paint;
	float film = 0.0;
	float width_m = max(length(dFdx(p)),length(dFdy(p)));
	vec3 pools = vec3(0.0);
	// Panel seams, pressed edges, captive fasteners. Align to the route
	// instead of reprojecting the world grid across hairpins. Fade details
	// smaller than the pixel footprint before they can shimmer in motion.
	float panel_length = deck>0.5 ? 3.2 : 4.0;
	vec2 panel_uv = deck>0.5 ? vec2(UV.x,UV.y/2.64) : (p+vec2(0.0,4.0))/vec2(4.0,2.0);
	vec2 edge_dist = min(fract(panel_uv),1.0-fract(panel_uv))*vec2(panel_length,deck>0.5 ? 2.64 : 2.0);
	float aa = clamp(width_m*0.52,0.004,0.085);
	float seal = min(edge_dist.x,edge_dist.y);
	float reveal = horizontal*(1.0-smoothstep(0.10,0.29,width_m));
	float joint = (1.0-smoothstep(0.009,0.023+aa,seal))*reveal;
	float lip = (1.0-smoothstep(0.009,0.020+aa,abs(seal-0.058)))*reveal;
	float radius = length(edge_dist-vec2(0.141,0.114));
	float fastener = (1.0-smoothstep(0.028,0.045+aa,radius))*reveal;
	float head = (1.0-smoothstep(0.011,0.024+aa,radius))*reveal;
	float wear = (0.32+0.69*grain.g)*lip;
	detail += 0.22*wear-0.41*joint-0.34*fastener+0.56*head;
	height += 0.24*wear-0.37*joint-0.39*fastener+0.29*head;
	occlusion *= 1.0-0.23*joint;
	if (deck>0.5) {
		float offset = abs(UV.y);
		float edge_shade = smoothstep(4.36,5.25,offset);
		occlusion *= 1.0-edge_shade*0.49;
		float ribbon = 1.0-smoothstep(0.04,0.09+aa,abs(offset-4.58));
		float stripe = 1.0-smoothstep(0.026,0.065+aa,offset);
		stripe *= 1.0-smoothstep(0.16,0.215+aa*0.4,abs(fract(UV.x)-0.5));
		base = mix(base,vec3(0.72,0.82,0.90),max(ribbon*0.76,stripe)*(0.57+grain.r*0.4));
		float slots = 1.0-smoothstep(0.055,0.08+aa,abs(offset-4.86));
		slots *= (1.0-smoothstep(0.15,0.26+aa,abs(fract(UV.x*14.0)-0.5)))*reveal;
		height -= slots*0.49;
		occlusion *= 1.0-0.6*slots;
		pools += accent*(night ? 0.21 : 0.08)*edge_shade;
	}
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
		puddle *= 1.0-0.78*arcade;
		float sediment = smoothstep(0.39,0.72,plate.g*0.34+grain.r*0.31+grain.b*0.35)*(1.0-arcade)*horizontal;
		if (district==1) { base = mix(base,vec3(0.62,0.35,0.13),0.42*sediment); }
		if (district==2) {
			base = mix(base,vec3(0.71,0.91,1.0),0.53*sediment);
			film = 0.35*sediment;
		}
		if (district==7) { base *= 1.0-0.32*sediment; }
		if (district==4) { base = mix(base,vec3(0.13,0.32,0.099),0.29*sediment); }
		if (level>0 && convoy) {
			for(int i=0;i<4;i++) {
				vec4 pose = chassis[i];
				float contact = (1.0-smoothstep(0.24,2.01,length(p-pose.xz)))*(1.0-smoothstep(0.45,1.6,abs(pose.y-world.y)))*step(0.0,pose.w);
				occlusion *= 1.0-0.49*contact;
				pools += contact*(0.075*livery[i].rgb+vec3(0.14,0.43,0.84)*livery[i].w);
			}
		}
		// Project each store's footprint onto the lower street only. Bounds
		// use the actual setbacks, and stay valid when the camera hides a roof.
		if (deck<0.5 && world.y<0.08) {
			float shade = 0.0;
			for (int k=0; k<8; k++) {
				vec2 d = p-shops[k];
				vec2 gap = max(abs(d)-vec2(5.96,2.1),vec2(0.0));
				float local = 1.0-smoothstep(0.0,1.22,length(gap));
				shade = max(shade,local);
				if (level>0) {
					float sign_strip = (1.0-smoothstep(3.5,6.6,abs(d.x)))*(1.0-smoothstep(0.0,3.8,abs(d.y-2.34)));
					pools += signs[k]*(night ? 0.24 : 0.055)*sign_strip*(0.8+0.6*grain.b);
					if (!night) {
						vec2 cast_gap = max(abs(d+vec2(1.13,1.46))-vec2(6.34,2.51),vec2(0.0));
						shade = max(shade,0.64*(1.0-smoothstep(0.0,0.76,length(cast_gap))));
					}
				}
			}
			occlusion *= 1.0-0.43*shade;
			puddle *= 1.0-0.69*shade;
		}
		float gutter = 1.0-smoothstep(0.1,1.4,abs(abs(p.x)-6.0));
		pools += accent*(night ? 0.17 : 0.07)*gutter;
		if (level>0 && rain>0.0) {
			vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
			r.xz += (grain.rg-0.45)*0.026;
			float fresnel = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
			vec2 led = p+r.xz*(7.4-world.y)/max(r.y,0.18);
			float strip = 1.0-smoothstep(0.04,0.54,abs(mod(led.x,3.2)-1.6));
			float panel = strip*float(gallery)*(1.0-smoothstep(8.0,10.0,abs(led.x)))*(1.0-smoothstep(4.0,6.0,abs(led.y-0.8)));
			pools += puddle*accent*(0.085+0.52*fresnel+0.62*panel);
			if (level==2) {
				float ripples = drops(p*1.72,phase_time*1.85,width_m)+drops(p.yx*2.08+3.1,phase_time*2.35,width_m);
				ripples *= puddle*(1.0-smoothstep(0.019,0.072,width_m))*close;
				pools += ripples*vec3(0.37,0.69,0.84);
				height += ripples*0.64;
			}
			if (convoy) {
				// Intersect the reflected view with each pilot's coloured hull proxy.
				for(int j=0;j<4;j++) {
					vec4 pose = chassis[j];
					vec2 spot = p+r.xz*max(pose.y-world.y+0.91,0.0)/max(r.y,0.18);
					float echo = (1.0-smoothstep(0.23,1.32,length(spot-pose.xz)))*step(0.0,pose.w);
					echo *= 1.0-smoothstep(1.0,2.1,abs(world.y-pose.y));
					pools += puddle*echo*(livery[j].rgb*(0.33+0.64*fresnel)+vec3(0.17,0.43,0.91)*livery[j].w);
					occlusion *= 1.0-puddle*echo*0.33;
				}
			}
		}
	}
	ALBEDO = base*clamp(1.0+detail*horizontal,0.60,1.32)*occlusion*(1.0-0.21*puddle);
	ROUGHNESS = clamp((workshop ? 0.78 : 0.69)-film-puddle*0.64-detail*0.15,0.13,0.94);
	METALLIC = workshop ? 0.22 : 0.29;
	EMISSION = pools*horizontal;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 u = cross(dy,NORMAL), v = cross(NORMAL,dx);
	float area = dot(dx,u);
	vec3 slope = sign(area)*(dFdx(height)*u+dFdy(height)*v)/max(0.000001,abs(area));
	NORMAL = normalize(NORMAL-clamp(slope*0.014,vec3(-0.22),vec3(0.22))*close*horizontal);
}
