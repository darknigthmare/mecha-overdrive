shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 zenith : source_color;
uniform vec3 nadir : source_color;
uniform float sector = 0.75;
#include "res://scripts/visual/frontier_panorama.gdshaderinc"
uniform bool polar = false;

void sky() {
	float v = sector - asin(clamp(EYEDIR.y,-1.0,1.0))*0.815;
	vec3 scene = hemicycle(panorama,EYEDIR,sector,0.0);
	scene = mix(zenith,scene,smoothstep(0.008,0.14,v));
	scene = mix(scene,nadir,smoothstep(0.92,0.997,v));
	COLOR = scene * (polar ? 1.55 : 1.14);
}
