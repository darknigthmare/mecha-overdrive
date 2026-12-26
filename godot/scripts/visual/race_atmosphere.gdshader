shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform vec2 wind;
uniform vec3 shape;
uniform bool bubble;
uniform vec4 flight;
uniform float exposure_scale = 1.0;
uniform float squall = 0.0;
uniform float monsoon = 0.0;
uniform float rain_duration = 0.0;

varying float opacity;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 span = vec3(54.0, 30.0, 42.0);
	float phase = flight.x * (0.8 + seed.w * 0.5);
	vec2 drift = wind * phase + vec2(sin(phase + seed.z * 50.0), cos(phase + seed.y * 40.0)) * (0.34 + 0.68*squall);
	// Integrated rainfall keeps the direction continuous on clearing.
	drift.y -= rain_duration * 14.0 * (0.8 + seed.w * 0.5);
	vec3 point = (fract(seed.xyz + vec3(drift, flight.y) / span) - vec3(0.5, 0.5, 1.0)) * span;
	float depth = max(-point.z, 0.5);
	vec2 projection = point.xy / depth;
	float rim = smoothstep(0.13, 0.88, length(projection));
	float rush = flight.w * rim;
	// Align glints to screen-space velocity including perspective expansion.
	vec2 velocity = wind * (1.0 + squall) + projection * flight.z - vec2(0.0, monsoon * 18.0);
	vec2 axis = velocity / max(length(velocity), 0.001);
	if (length(velocity) < 0.001) { axis = vec2(0.0, 1.0); }
	float radius = shape.x * mix(0.5, 1.45, seed.w);
	float trace = shape.y * (0.72 + squall*0.75) + monsoon*0.54 + min(length(velocity) * (0.0012 + 0.018 * rush), 2.2);
	point.xy += axis * VERTEX.y * (2.0 * radius + trace)
		+ vec2(-axis.y, axis.x) * VERTEX.x * (2.0 * radius);
	VERTEX = point;
	opacity = shape.z * exposure_scale * smoothstep(2.4, 7.0, depth)
		* (1.0 - smoothstep(29.0, 42.0, depth)) * mix(0.17, 1.0, rim)
		* mix(0.55, 1.15, seed.w);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.1, 0.99, r);
	if (bubble) { core = 0.8 * (1.0 - smoothstep(0.0, 0.33, abs(r - 0.67))); }
	ALBEDO = mix(mix(tint.rgb, vec3(0.55,0.83,0.98), monsoon), vec3(1.0), core * 0.36);
	ALPHA = min(0.93, core * opacity * (0.70 + 0.58*squall));
}
