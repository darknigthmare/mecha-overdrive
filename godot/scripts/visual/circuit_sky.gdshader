shader_type sky;

uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform float sector = 0.0;
uniform vec3 zenith : source_color;
uniform vec3 nadir : source_color;

uniform bool space = false;

// Fade between overlapping ends of the same strip at the rear join.
// Compress vertical angles toward the edge so a steep ramp still sees sky.
void sky() {
	float u = fract(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.25) * 0.94;
	float angle = asin(clamp(EYEDIR.y, -1.0, 1.0));
	float v = space ? 0.51 - atan(angle * 2.45) * 0.44 : 0.745 - atan(angle * 2.75) * 0.665;
	float y = (sector + clamp(v, 0.028, 0.963)) * 0.25;
	vec3 scene = texture(panorama, vec2(u, y)).rgb;
	if (u < 0.06) {
		vec3 tail = texture(panorama, vec2(u + 0.94, y)).rgb;
		scene = mix(tail, scene, smoothstep(0.0, 0.06, u));
	}
	scene = mix(zenith, scene, smoothstep(0.028, 0.16, v));
	COLOR = mix(scene, nadir, smoothstep(0.845, 0.963, v));
}
