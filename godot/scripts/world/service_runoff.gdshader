shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform vec4 flow; // seconds, local Z of wash head, runoff, pressure
uniform vec3 sediment; // sand, snow + salt, ash
uniform float span;
uniform float head_height;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	vec2 p = vec2(abs(ground.x),ground.y);
	float t = flow.x;
	float edge = .09*sin(p.y*8.+sin(13.*p.x))+.04*sin(p.x*19.+p.y*11.);
	float deck = (1.-smoothstep(3.08,3.36,p.x+edge))*(1.-smoothstep(3.8,4.,length(p)+edge));
	float wave = p.y-flow.y+.18*p.x+edge;
	float wet = (1.-smoothstep(-.25,.54,wave))*deck*flow.z*smoothstep(.04,.44,t);
	// Compress the streamlines towards the grated portion of each channel.
	float current = (p.x+.41*max(0.,2.8-abs(p.y)))*15.-t*12.+sin(8.*p.y+edge*6.);
	float crest = pow(.5+.5*cos(current),8.);
	float foam = (1.-smoothstep(0.,.24,abs(wave)))*flow.w;
	vec3 tint = mix(vec3(.034,.12,.19),vec3(.36,.185,.064),sediment.x);
	tint = mix(tint,vec3(.29,.51,.58),clamp(sediment.y,0.,1.));
	tint *= 1.-.8*sediment.z;
	ALBEDO = tint + vec3(.24,.57,.67)*(.21*crest+.73*foam);
	// Mirror only the travelling rail and fan beacons. A local ray-plane
	// intersection keeps the highlight attached to the yawed quay platform.
	vec3 world_ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec3 ray = transpose(mat3(MODEL_MATRIX))*world_ray;
	vec2 spot = ground + ray.xz * (head_height/max(.15,ray.y));
	spot.x = abs(spot.x)+.05*cos(current);
	spot.y += edge*.74 - flow.y;
	float rail = (1.-smoothstep(.06,.32,abs(spot.y)))*(1.-smoothstep(span,span+.18,spot.x));
	float fan = 1.-smoothstep(.12,.58,length(spot-vec2(span+.26,0.)));
	EMISSION = flow.w * (vec3(.39,.21,.08)*rail+vec3(.19,.62,.76)*fan);
	ROUGHNESS = .11;
	SPECULAR = .88;
	NORMAL = normalize(NORMAL+vec3(.11*cos(current),.061*sin(current*.59),0.));
	ALPHA = wet*(.48+.17*crest+.24*foam);
}
