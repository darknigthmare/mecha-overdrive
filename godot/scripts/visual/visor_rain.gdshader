shader_type canvas_item;
render_mode unshaded;

// Condensation on the visor rim. No framebuffer copy, just two tiny
// highlights per bead. Leave the racing line and instruments unobstructed.
uniform float amount;
uniform float seconds;
uniform float speed;

vec2 drops(vec2 p, float scale) {
	vec2 cell = p * vec2(scale*1.78, scale);
	vec2 noise = fract(sin(vec2(dot(floor(cell),vec2(27.5,31.7)),dot(floor(cell),vec2(19.2,68.4))))*1492.45);
	float age = fract(seconds*(0.47+noise.x*0.43)+noise.y);
	float fall = age*age - 0.3;
	vec2 d = fract(cell)-0.3-noise*0.4;
	d -= vec2(sign(p.x-0.5)*speed*fall*0.26,fall*(0.23-speed*0.33));
	d.y *= 1.0 - 0.32*speed;
	d /= 0.04+noise.y*0.09;
	float visibility = smoothstep(0.0,0.12,age)*(1.0-smoothstep(0.67,1.0,age));
	float edge = 1.0-smoothstep(0.75,1.0,length(d));
	float spec = 1.0-smoothstep(0.15,0.48,length(d+vec2(0.26,0.38)));
	float rim = smoothstep(0.41,0.82,length(d))*smoothstep(-0.2,0.6,d.y);
	return vec2((spec+rim*0.85)*edge,edge) * visibility;
}

void fragment() {
	vec2 uv = UV;
	float perimeter = smoothstep(0.22,0.47,length((uv-0.5)*vec2(1.0,0.88)));
	float mask = perimeter * (1.0-smoothstep(0.72,0.86,uv.y)) * smoothstep(0.09,0.21,uv.y);
	vec2 sample_a = drops(uv, 12.0) + drops(uv+0.07, 25.0)*0.82;
	COLOR = vec4(mix(vec3(0.008,0.026,0.058),vec3(0.74,0.91,1.0),sample_a.x),min(0.86,0.42*sample_a.y + sample_a.x) * mask * amount);
}
