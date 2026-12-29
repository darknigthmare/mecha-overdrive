shader_type sky;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
void sky() {
	vec3 d = EYEDIR;
	float az = atan(d.x,-d.z) / 3.141593;
	vec2 panel = vec2(abs(fract(az+0.25)*2.0-1.0),clamp(0.674-0.8*d.y,0.02,0.99));
	vec3 room=textureLod(plate, panel,1.5).rgb;
	vec3 ground=vec3(0.044,0.042,0.04);
	vec3 sky=mix(ground,room,smoothstep(-0.49,-0.05,d.y));
	// Emulate the overhead strip banks and the much brighter open windows.
	float bank=1.0-smoothstep(0.028,0.078,abs(abs(d.x)-0.56));
	bank*=smoothstep(0.48,0.59,d.y);
	float window=pow(max(0.0,dot(d,normalize(vec3(0.85,0.25,-0.38)))),32.0);
	COLOR=sky*(0.62+room*1.6)+vec3(1.7,1.84,1.96)*bank+vec3(2.5,1.87,1.25)*window;
}
