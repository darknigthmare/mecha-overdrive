shader_type canvas_item;
render_mode unshaded;
uniform bool contrast = false;
uniform bool still = false;
void fragment() {
	vec3 base = texture(TEXTURE,UV).rgb;
	vec2 p = UV;
	float rim = smoothstep(0.54,1.,p.x)*(1.-smoothstep(0.12,0.42,abs(p.y-0.42)));
	// Moving specular response of the gantry lights. The plate stays fixed.
	float sweep = fract(TIME/11.0)*1.95-0.46;
	float pass = max(0.,1.0-abs(p.x+0.27*p.y-sweep)*8.0);
	vec3 shine = pow(base,vec3(1.7))*vec3(0.38,0.5,0.6)*pass*pass*rim;
	base += still ? vec3(0.) : shine;
	float top = 1.-smoothstep(0.01,0.19,p.y);
	float bottom = smoothstep(0.75,0.98,p.y);
	float left = 1.-smoothstep(0.25,0.53,p.x);
	float shade = max(max(top*0.68,bottom*0.92),left*(contrast ? 0.99 : 0.38));
	base = mix(base,vec3(0.009,0.017,0.024),shade);
	COLOR=vec4(base,1.0);
}
