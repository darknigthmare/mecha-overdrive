shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D hide_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int species;
uniform float time;
uniform float storm;
varying float edge;
varying vec3 tint;

// Motion in anatomical coordinates. Wing and feather roots are fixed.
// Flexible appendages follow a wave which travels away from the head.
void vertex() {
	float t=time+INSTANCE_CUSTOM.x;
	vec3 p=VERTEX;
	float width=abs(p.x);
	int part=int(round(UV2.x));
	float span=clamp((width-1.6)/21.0,0.0,1.0);
	if (part==1 || part==2) {
		float beat=(species==0 ? 1.48 : species==4 ? 3.64 : 1.81)*t;
		float amplitude=species==0 ? 0.39 : species==4 ? 0.59 : 0.46;
		float wave=beat-span*0.89-p.z*0.042-UV2.y*0.47;
		float arc=amplitude*sin(wave)+0.085;
		float a=sign(p.x)*arc;
		mat2 fold=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xy=fold*(p.xy-vec2(sign(p.x)*1.5,0.0))+vec2(sign(p.x)*1.5,0.0);
		VERTEX.y+=0.68*span*span*sin(beat-1.85);
		NORMAL.xy=fold*NORMAL.xy;
	} else if (part==3) {
		VERTEX.y+=smoothstep(3.0,12.0,width)*2.1*sin(t*1.86-p.x*0.26+sin(p.z*0.42));
	} else if (part==4 || part==6) {
		float far_end=clamp((p.z-6.0)/29.0,0.0,1.0);
		if (part==6) far_end=clamp((-p.y-2.0)/16.0,0.0,1.0);
		float phase=UV2.y+1.82*t-6.8*far_end;
		float bend=species==2 ? 0.65 : species==0 ? 6.9 : 3.74;
		VERTEX.x+=sin(phase)*far_end*bend;
		VERTEX.y+=cos(phase*0.79+UV2.y)*far_end*bend*0.79;
		if (part==6) VERTEX.z+=sin(t*0.94+UV2.y+p.y*0.23)*3.1*far_end;
	} else if (part==5) {
		float pulse=sin(t*1.85+p.y*0.111);
		VERTEX.xz*=1.0+0.12*pulse;
		VERTEX.y*=1.0-0.16*pulse;
	} else if (part==7) {
		float wave=(p.z+16.0)*0.103-1.4*t;
		float amplitude=1.6+0.127*(p.z+19.0);
		VERTEX.x+=sin(wave)*amplitude;
		VERTEX.y+=cos(wave*0.86)*amplitude*0.62;
	}
	edge=span;
	tint=vec3(0.7+0.3*abs(NORMAL.y));
}

void fragment() {
	vec2 cell=vec2(float(species%2),float(species/2));
	vec2 st=(cell+vec2(0.024)+UV*0.952)/vec2(2.0,3.0);
	vec3 skin=texture(hide_atlas,st).rgb;
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.0) n=-n;
	NORMAL=n;
	float rim=1.0-clamp(dot(n,VIEW),0.0,1.0);
	float pulse=0.76+0.23*cos(time*1.75-UV.y*5.2);
	vec3 body=COLOR.a<0.24 ? skin : COLOR.rgb;
	body*=tint;
	vec3 luminous=species==1 ? vec3(0.20,0.74,0.85) : species==5 ? vec3(0.28,0.27,0.99) : species==2 ? vec3(0.38,0.68,0.91) : vec3(0.92,0.346,0.043);
	float pad=species==1 || species==5 ? 0.92 : 0.29;
	vec3 light=luminous*(rim*rim*pad+0.09*edge);
	if (species==3) {
		light+=vec3(1.0,0.138,0.016)*smoothstep(0.09,0.38,body.r-body.g)*1.04;
		light+=vec3(1.0,0.365,0.056)*rim*rim*rim*0.26;
	}
	if (species==0) light+=vec3(0.82,0.5,0.13)*smoothstep(0.31,0.79,body.r)*0.24;
	if (species==5) light+=vec3(0.14,0.83,0.96)*smoothstep(0.47,0.91,skin.b)*(0.38+storm*0.65);
	if (species==1) light+=skin*0.21*pulse;
	if (COLOR.a>0.85) light+=COLOR.rgb*(1.09+0.62*pulse+storm);
	ALBEDO=body*0.75;
	ROUGHNESS=species==3 ? 0.42 : 0.69;
	SPECULAR=species==1 ? 0.49 : 0.25;
	EMISSION=body*0.141+light;
}
