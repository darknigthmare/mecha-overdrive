shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 thrust;
uniform float clock;
void vertex() {
	// Billboard in the local nozzle plane. The camera may roll with the pod.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	vec2 x = UV*2.0-1.0;
	float radius = dot(x,x);
	float mask = (1.0-smoothstep(0.06,0.93,radius))*thrust.x;
	vec2 wave = vec2(sin(x.y*17.0-clock*16.0+x.x*3.0),cos(x.x*13.0-clock*24.0));
	vec2 displacement = (1.6*wave+x*1.1)*mask/VIEWPORT_SIZE;
	ALBEDO = texture(frame,clamp(SCREEN_UV+displacement,vec2(0.0),vec2(1.0))).rgb;
	ALPHA = mask * 0.88;
}
