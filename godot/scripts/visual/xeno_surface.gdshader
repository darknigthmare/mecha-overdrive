shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Procedural microrelief is fixed to the rest frame of the appendage.
uniform bool simple = false;
uniform float variant_id = 0.0;
uniform float voice = 0.0;
uniform float effort = 0.0;
varying vec3 local;
varying vec3 dye;
varying vec2 surface_data;
void vertex(){
	local = VERTEX;
	dye = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	surface_data = UV;
}
float hash3(vec3 p){
	p = fract(p*vec3(0.1031,0.11369,0.13787));
	p += dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float speckle(vec3 p){
	vec3 cell=floor(p);
	vec3 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(mix(hash3(cell),hash3(cell+vec3(1.,0.,0.)),u.x),
		mix(hash3(cell+vec3(0.,1.,0.)),hash3(cell+vec3(1.,1.,0.)),u.x),u.y),
		mix(mix(hash3(cell+vec3(0.,0.,1.)),hash3(cell+vec3(1.,0.,1.)),u.x),
		mix(hash3(cell+vec3(0.,1.,1.)),hash3(cell+vec3(1.)),u.x),u.y),u.z);
}
void fragment(){
	int family=int(surface_data.x+0.5);
	vec3 p=local+vec3(0.34,0.61,0.37)*variant_id;
	vec3 albedo=dye;
	float rough = 0.51;
	float metal = 0.;
	vec3 light = vec3(0.);
	float grazing = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	if(family==8) {
		// Dark limbus, radiating fibres and a glossy corneal highlight.
		vec2 uv=vec2((surface_data.x-8.)*2.5,surface_data.y);
		float r=length(uv);
		float angle=atan(uv.y,uv.x+0.00001);
		float striae=sin(49.*angle+2.2*sin(31.*angle)+3.*r);
		float ring=smoothstep(.35,.52,r)*(1.-smoothstep(.76,.94,r));
		albedo*=vec3(1.,.86,.68)*(.19+ring*(.53+.27*striae));
		light=albedo*(.14+voice*.25);
		rough=.12;
	} else if(family==3) {
		rough=0.25;
		light=dye*(0.6+voice*1.35+effort*0.42);
	} else if(family==4) {
		rough=0.13;
		metal=0.30;
		light=vec3(0.11,0.14,0.15)*grazing;
	} else if(family==2 || family==7) {
		metal=family==2?0.76:0.19;
		rough=family==2?0.32:0.63;
		if(!simple) rough+=0.12*(hash3(floor(p*vec3(64.,627.,32.)))-0.5);
	} else {
		rough=family==6?0.68:(family==1?0.34:0.47);
		metal=family==1?0.19:0.02;
		if(!simple) {
			float fade=1.0-smoothstep(2.4,8.0,-VERTEX.z);
			float large=speckle(p*13.0)-0.5;
			float fine=speckle(p*92.0)-0.5;
			float grain=hash3(floor(p*427.0))-0.5;
			float ridges=sin(dot(p,vec3(151.,103.,137.))+large*9.5+fine*1.33);
			float line=smoothstep(0.67,1.,ridges);
			float islands=smoothstep(0.02,0.30,large+0.36*fine);
			float crease=(1.-smoothstep(0.,0.08,abs(large-0.18+0.32*fine)));
			float fleck=smoothstep(0.23,0.41,fine+0.2*large);
			albedo*=vec3(.85,.84,.80)+large*.50+islands*vec3(.24,.17,.08);
			albedo*=1.+fade*(fine*.41+.14*grain-.13*line-.16*crease);
			albedo=mix(albedo,dye*vec3(1.31,1.19,1.04),fleck*fade);
			rough+=fade*(0.18*grain+0.20*fine+0.12*crease-0.095*line);
			NORMAL=normalize(NORMAL+vec3(grain,fine,ridges*0.16)*fade*(family==6?0.28:0.151));
		}
		if(family==5) {
			albedo=mix(albedo,albedo.brg,0.19*grazing);
			light=albedo*(grazing*0.4+voice*0.24);
		}
		light+=albedo*vec3(0.21,0.13,0.09)*grazing;
	}
	ALBEDO=albedo;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,0.1,0.96);
	SPECULAR=family==4?0.66:0.34;
	EMISSION=light+albedo*0.025;
}
