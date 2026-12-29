shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform vec3 extent;
uniform float power;
uniform float clock;
varying vec3 box;
void vertex() { box = VERTEX / extent; }
void fragment() {
	// Depth-tested dust inside the opening. The upper edge follows the shutter.
	float top = 1.0 - smoothstep(power*0.87,power,box.y+0.5);
	float fringe = 1.0 - smoothstep(0.26,0.5,abs(box.x));
	float motes = sin(39.0*box.x+box.y*8.0+clock*0.64)*0.09;
	float face = abs(dot(NORMAL,VIEW));
	ALBEDO = tint;
	ALPHA = (0.082+motes*0.22)*face*power*top*fringe;
}
