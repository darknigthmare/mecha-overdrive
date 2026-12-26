shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D deck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D substrate : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 accent : source_color;
uniform vec3 asphalt : source_color;
uniform float repeats;
uniform float width;
uniform float wetness;
uniform vec4 footprints[8];
uniform int racers = 0;
uniform float lap_meters;

void fragment() {
	vec2 deck_uv = vec2(UV.x * 6.0, UV.y * repeats);
	vec3 plate = texture(deck, deck_uv).rgb;
	vec3 grain = texture(substrate, vec2(UV.x * 2.0, UV.y * repeats * 0.5)).rgb;
	float dirt = dot(grain, vec3(0.3, 0.55, 0.15));
	vec3 road = plate * (vec3(0.62) + grain * 0.52) * mix(vec3(1.0), asphalt, 0.28);
	// Rubber from two wheel paths per lane. Fade high frequencies at distance.
	float path = abs(fract(UV.x * 3.0) - 0.5);
	float rubber = 1.0 - smoothstep(0.015, 0.115, abs(path - 0.104));
	road *= 1.0 - rubber * (0.18 + 0.12 * dirt);
	float edge = min(UV.x, 1.0 - UV.x) * width;
	float aa = max(fwidth(edge), 0.012);
	float curb = 1.0 - smoothstep(1.32 - aa, 1.32 + aa, edge);
	float stripe = sin((UV.y - edge * 0.68) * 1.42);
	float feather = max(fwidth(stripe), 0.04);
	vec3 paint = mix(accent, vec3(0.8), smoothstep(-feather, feather, stripe));
	float line = 1.0 - smoothstep(0.075, 0.075 + aa, abs(edge - 1.65));
	line *= 1.0 - smoothstep(0.09, 0.55, aa);
	road = mix(road, paint * (0.69 + dirt * 0.27), curb);
	float shade = 0.0;
	for (int i = 0; i < racers; i++) {
		vec4 body = footprints[i];
		float z = abs(UV.y - body.y);
		vec2 local = vec2((UV.x - 0.5) * width - body.x, min(z, lap_meters - z)) * body.zw;
		shade = max(shade, 1.0 - smoothstep(0.05, 1.0, dot(local, local)));
	}
	ALBEDO = mix(road, vec3(0.74), line) * (1.0 - 0.76 * shade);
	EMISSION = (paint * curb * 0.16 + line * 0.08) * (1.0 - shade);
	METALLIC = mix(0.16, 0.05, max(curb, line));
	ROUGHNESS = clamp(0.70 - wetness * 0.17 + 0.14 * dirt - 0.045 * rubber, 0.48, 0.82);
	SPECULAR = 0.25 + 0.10 * wetness;
}
