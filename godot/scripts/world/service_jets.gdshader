shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 flow; // seconds, height, pivot, pressure

void vertex() {
	float side = COLOR.r < .2 ? -1. : (COLOR.r > .8 ? 1. : 0.);
	VERTEX.y *= flow.y;
	VERTEX.x -= VERTEX.y * tan(flow.z) * side;
}

void fragment() {
	float striation = pow(abs(cos(UV.x*56.5487)),8.);
	float ripple = sin(UV.y*74.-flow.x*33.+UV.x*25.);
	ALBEDO = mix(vec3(.22,.62,.86),vec3(.86,.99,1.),striation);
	ALPHA = flow.w * (.125+.24*striation+.047*ripple) * (1.-.7*UV.y);
}
