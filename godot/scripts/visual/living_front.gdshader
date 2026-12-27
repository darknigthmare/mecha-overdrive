shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float seconds;
uniform float front;
uniform int world;
uniform vec3 tint : source_color;
varying vec3 hue;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float cycle = fract(seconds * (0.28 + 0.18 * seed.x) + seed.y);
	float angle = seed.z * 6.28318 + cycle * 4.4;
	float high = 4.0 * cycle * (1.0 - cycle);
	float span = 15.0 + 29.0 * seed.x;
	float spread = 1.8 + seed.w * 3.65;
	float size = mix(0.13, 0.84, seed.w);
	vec3 offset = vec3(sin(angle) * spread, cycle * span, cos(angle) * spread);
	vec3 stretch = vec3(1.0);
	if (world == 0 || world == 7) {
		// Slag vents and lava fountains follow ballistic arcs.
		offset = vec3(cos(angle - cycle * 4.4) * spread * cycle, high * span, sin(angle - cycle * 4.4) * spread * cycle);
		stretch.y = 1.5 + 4.0 * abs(0.5 - cycle);
		if (world == 0) { size *= 0.55; }
	} else if (world == 1) {
		// A widening column of wind-blown gravel.
		offset.xz *= 0.18 + cycle;
		stretch.x = 2.2;
	} else if (world == 2 || world == 3 || world == 5) {
		// Calving ice, fragments of meteorite or a curtain of falling sparks.
		offset.y = span * (1.0 - cycle * cycle);
		offset.xz += vec2(2.0, -2.0) * cycle;
		stretch.y = world == 5 ? 7.5 : 2.0;
		if (world == 5) { size *= 0.43; }
		if (world == 3) { offset.z -= cycle * 8.0; }
	} else if (world == 4) {
		offset.y = span * (1.0 - cycle);
		offset.xz *= 1.45;
		stretch.y = 1.4;
	} else {
		// Rising bioluminescent schools.
		offset.xz *= 0.8;
		stretch.y = 1.8;
	}
	float azimuth = angle * 2.3;
	VERTEX.xz = mat2(vec2(cos(azimuth),sin(azimuth)),vec2(-sin(azimuth),cos(azimuth))) * VERTEX.xz;
	float tilt = world == 4 || world == 2 ? angle : sin(angle) * 0.29;
	VERTEX.xy = mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt))) * VERTEX.xy;
	VERTEX = VERTEX * size * stretch * front * smoothstep(0.0, 0.22, high) + offset;
	hue = COLOR.rgb * tint * (0.6 + seed.x * 0.75);
	if (world == 0 || world == 3 || world > 4) { hue += vec3(0.9,0.8,0.35) * high * 0.57; }
}

void fragment() {
	ALBEDO = hue;
}
