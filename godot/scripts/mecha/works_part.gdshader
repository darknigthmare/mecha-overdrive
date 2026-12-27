shader_type spatial;
// Factory vertex colors encode the finish. The identifying lights and the
// brushed metal share one draw, including the contact and repair response.
uniform sampler2D panel : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color;
uniform vec3 state; // local load, temperature, wear
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float crush = state.z * smoothstep(0.03,0.65,VERTEX.y+VERTEX.z*0.42);
	VERTEX.y -= crush * 0.12;
	VERTEX.x += crush * (0.03 + 0.035 * sin(7.0*VERTEX.z));
}

void fragment() {
	vec3 grain = texture(panel,UV).rgb;
	float lens = step(0.86,COLOR.b) * (1.-step(0.14,COLOR.r));
	float enamel = step(0.94,COLOR.r)*step(0.94,COLOR.g);
	vec3 colour = mix(COLOR.rgb,paint,enamel);
	vec3 base = colour*(0.47+grain*0.75);
	float heat = smoothstep(0.60,1.0,state.y);
	float chip = 0.;
	if (state.z > 0.0) {
		float scratch = abs(fract(15.0*(rest.y+rest.z*0.33+rest.x*0.18))-0.5);
		chip = (1.-smoothstep(0.025,0.16,scratch))*state.z*smoothstep(-0.2,0.15,rest.z+grain.r*0.15);
		base = mix(base*(1.-state.z*0.46),vec3(0.65,0.55,0.47),chip);
	}
	ALBEDO = base;
	ROUGHNESS = clamp(0.31+(0.5-grain.g)*0.25 + 0.3*state.z-0.31*chip,0.12,0.78);
	METALLIC = mix(0.53,0.28,enamel);
	EMISSION = base*0.13 + lens*mix(vec3(0.01,0.69,1.0),vec3(1.,0.17,0.015),max(heat,state.z))
		* (0.61+state.x*1.6);
}
