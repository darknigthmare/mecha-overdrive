shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Panels are locked to the individual moving part. Projection in world
// coordinates would visibly slide over the engines as the cargo banked.
uniform sampler2D plating : source_color, repeat_enable, filter_linear_mipmap;
uniform bool economical = false;
uniform int code = 0;
uniform float time;
varying vec3 local;
varying vec3 n;
varying float distance_m;

void vertex() {
	local=VERTEX;
	n=NORMAL;
	distance_m=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
}

void fragment() {
	vec3 base=COLOR.rgb;
	vec3 plate=vec3(0.43);
	if (COLOR.a>0.25 && distance_m<238.0) {
		vec3 w=pow(abs(normalize(n)),vec3(6.0));
		w/=max(dot(w,vec3(1.0)),0.0001);
		vec3 p=local*0.215+vec3(0.14,0.28,0.54);
		if (economical) {
			plate=texture(plating,UV).rgb;
		} else {
			plate=texture(plating,p.yz).rgb*w.x+texture(plating,p.xz).rgb*w.y+texture(plating,p.xy).rgb*w.z;
		}
		plate=mix(plate,vec3(0.43),smoothstep(102.0,230.0,distance_m));
	}
	float paint=dot(plate,vec3(0.25,0.65,0.10));
	vec3 enamel=base*(0.34+1.64*plate)+vec3(0.02)*smoothstep(0.44,0.83,paint);
	float rim=1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
	float apron=0.56+0.40*clamp(n.y+0.44,0.0,1.0);
	vec3 lamp=base*(1.08+0.14*cos(11.0*time+float(code)));
	float light=1.0-step(0.25,COLOR.a);
	ALBEDO=enamel*(1.0-light);
	ROUGHNESS=clamp(0.57-paint*0.68,0.21,0.68);
	METALLIC=0.47;
	SPECULAR=0.48;
	EMISSION=lamp*light+enamel*apron*0.14+vec3(0.18,0.31,0.56)*rim*rim*rim*apron;
}
