shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D deck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D substrate : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 accent : source_color;
uniform vec3 asphalt : source_color;
uniform float repeats;
uniform float width;
uniform float wetness;
uniform bool rain;
uniform vec3 sky_tint : source_color;
uniform sampler2D horizon : source_color, filter_linear, repeat_disable;
uniform float row = 0.0;
uniform vec3 dust_color : source_color;
uniform float deposit = 0.0;
uniform float seconds = 0.0;
uniform float front = 0.0;
uniform int detail = 1;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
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
	// Sparse patches fill in the low grain first. Tyre paths clear falling
	// ash/sand while the hard markings and the launch grid remain readable.
	float mask = (1.0-curb)*(1.0-line);
	float spots = smoothstep(0.21,0.76,dirt*1.35+0.14*plate.r);
	float powder = deposit*mask*(1.0-rubber*0.84)*(0.12+0.36*spots+0.14*exp(-edge*0.23));
	road = mix(road,dust_color,powder);
	float pools = wetness*mask*(0.14+0.72*spots);
	road *= 1.0 - pools*0.47;
	float fresnel = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
	float glint = 0.0;
	vec3 reflected = vec3(0.0);
	if (rain && detail > 0) {
		vec3 view = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
		float u = fract(atan(view.x,-view.z)/TAU+0.25)*0.94;
		float d = (dirt-0.3)*0.17;
		float v = clamp(0.74 - max(0.0,view.y)*0.96 + d, 0.04, 0.91);
		vec2 sample_uv = vec2(clamp(u+d*0.026,0.002,0.996),(row+v)*0.25);
		reflected = texture(horizon,sample_uv).rgb;
		if (u < 0.06) {
			reflected = mix(texture(horizon,vec2(min(0.999,sample_uv.x+0.94),sample_uv.y)).rgb,reflected,smoothstep(0.0,0.06,u));
		}
		reflected *= pools * (0.28 + 0.75*fresnel);
	}
	if (rain && detail > 0 && front > 0.01) {
		vec2 grid = world.xz * 1.68;
		float seed = fract(sin(dot(floor(grid),vec2(23.4,17.8)))*514.7);
		float age = fract(seconds*1.87 + seed*4.0);
		float ring = length(fract(grid)-0.35-0.30*vec2(seed,fract(seed*17.0)));
		float aa_rain = max(0.019, length(fwidth(grid)));
		glint = (1.0-smoothstep(0.0,aa_rain,abs(ring-age*0.29))) * (1.0-age)
			* (1.0-smoothstep(0.025,0.11,aa_rain)) * front * step(0.68,seed);
	}
	ALBEDO = mix(road, vec3(0.74), line) * (1.0 - 0.76 * shade);
	EMISSION = (paint * curb * 0.16 + line * 0.08 + reflected + sky_tint * pools * (0.35*fresnel+glint*0.76)) * (1.0 - shade);
	METALLIC = mix(0.16, 0.05, max(curb, line));
	ROUGHNESS = clamp(0.69 - wetness * 0.19 - pools*0.42 + 0.14 * dirt - 0.045 * rubber + powder*0.35, 0.14, 0.87);
	SPECULAR = rain ? 0.23 + 0.41*pools : 0.13 + 0.08*pools;
}
