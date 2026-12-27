shader_type spatial;
render_mode unshaded, cull_disabled;

// Vertex alpha selects self-lit glass (0), metal (.5) or rock/foliage (1).
// All three share the same opaque pass. Urban glass and stone use their
// own projection while braces and beacons retain the painted finish.
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
uniform sampler2D facade : source_color, repeat_enable, filter_linear_mipmap;
uniform bool city = false;
uniform sampler2D strata : source_color, repeat_disable, filter_linear_mipmap;
uniform int rock = -1;
uniform vec3 atmosphere : source_color;
uniform vec4 illumination = vec4(0.43,0.78,0.45,1.0);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform float front;
uniform float flash;
varying float diffuse;
varying float distance_fade;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_normal = n;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	diffuse = 0.60 + 0.43 * max(0.0, dot(n, illumination.xyz)) + 0.13 * n.y;
	distance_fade = smoothstep(44.0, 355.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

// Mirror within the selected quadrant. Explicit LOD keeps atlas borders
// out of the samples and avoids a white line at wrapped derivatives.
vec3 mineral(vec2 p, float lod) {
	vec2 quadrant = vec2(float(rock % 2),float(rock / 2));
	vec2 st = abs(fract(p*0.5)*2.0-1.0);
	vec2 coord = quadrant*0.5 + 0.014 + st*0.472;
	return textureLod(strata,coord,lod).rgb;
}

void fragment() {
	vec3 tex = texture(finish, UV).rgb;
	vec3 grain = vec3(0.30) + tex * 1.45;
	if (COLOR.a > 0.75 && rock < 0 && !city) {
		// Irregular, world-aligned striations break up the large silhouettes
		// without another material or an extra draw on the organic biomes.
		vec2 layer_uv = vec2((world_pos.x + 0.68 * world_pos.z) * 0.044, world_pos.y * 0.21 + tex.r * 0.23);
		float layer = texture(finish, layer_uv).g;
		float detail = dot(tex, vec3(0.38, 0.36, 0.26));
		grain = vec3(0.38 + layer * 1.80 + 1.58 * detail);
	}
	vec3 body = COLOR.rgb * diffuse * grain;
	if (city && COLOR.a > 0.75) {
		vec2 walls = vec2((world_pos.x*world_normal.z-world_pos.z*world_normal.x)*0.064, -world_pos.y*0.053);
		vec3 windows = texture(facade,walls).rgb;
		body = windows * vec3(1.68,1.58,1.87) + vec3(0.005,0.008,0.021);
	}
	if (rock >= 0 && COLOR.a > 0.75) {
		vec3 coord = world_pos * vec3(0.074,0.086,0.074);
		vec3 weights = pow(abs(world_normal),vec3(4.0));
		weights /= max(dot(weights,vec3(1.0)),0.0001);
		float lod = clamp(log2(max(length(fwidth(coord))*310.0,1.0)),0.0,4.0);
		vec3 stone = mineral(vec2(coord.z,-coord.y),lod)*weights.x
			+ mineral(coord.xz,lod)*weights.y
			+ mineral(vec2(coord.x,-coord.y),lod)*weights.z;
		float cavities = dot(stone,vec3(0.36,0.48,0.16));
		vec3 albedo = mix(COLOR.rgb * (0.33 + 1.38*cavities), stone,0.64);
		body = albedo * diffuse * 1.48;
		if (rock == 1 || rock == 3) {
			// Approximate backlit transmission on ice and leaves. Thickness
			// follows the mineral texture, keeping dense inclusions opaque.
			vec3 n = normalize(world_normal);
			vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
			float back = max(0.0,dot(-n,illumination.xyz));
			float grazing = 1.0-abs(dot(n,eye));
			vec3 absorption = rock == 1 ? vec3(2.4,0.54,0.24) : vec3(1.6,0.42,2.4);
			vec3 attenuation = exp(-absorption*(1.15-clamp(cavities,0.0,1.0)));
			body += attenuation*(0.16+0.38*grazing)*back*illumination.w;
		}
		if (rock == 2) {
			body += vec3(1.0,0.12,0.009)*smoothstep(0.18,0.71,stone.r-stone.g);
		}
	}
	if (!city) { body += vec3(0.03, 0.027, 0.034) * step(0.75, COLOR.a); }
	vec3 sky_fill = mix(vec3(0.23,0.36,0.65),vec3(1.0),illumination.w);
	vec3 direct = mix(sky_fill,sun_color,0.34+0.31*max(0.0,dot(world_normal,illumination.xyz)));
	vec3 glow = body * (city && COLOR.a > 0.75 ? 0.47 : 0.0);
	body = (body-glow)*(direct*(1.0-0.18*front)+0.48*flash) + glow;
	vec3 result = mix(COLOR.rgb * 1.58, body, step(0.25, COLOR.a));
	ALBEDO = mix(result, atmosphere, 0.33 * distance_fade);
}
