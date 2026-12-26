shader_type spatial;
render_mode unshaded, cull_disabled;

// Vertex alpha selects self-lit glass (0), metal (.5) or rock/foliage (1).
// All three share the same opaque pass and a single texture lookup.
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
uniform vec3 atmosphere : source_color;
varying float diffuse;
varying float distance_fade;
varying vec3 world_pos;

void vertex() {
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	diffuse = 0.60 + 0.43 * max(0.0, dot(n, vec3(0.43, 0.78, 0.45))) + 0.13 * n.y;
	distance_fade = smoothstep(44.0, 355.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec3 tex = texture(finish, UV).rgb;
	vec3 grain = vec3(0.30) + tex * 1.45;
	if (COLOR.a > 0.75) {
		// Irregular, world-aligned striations break up the large silhouettes
		// without another material or an extra draw on the organic biomes.
		vec2 layer_uv = vec2((world_pos.x + 0.68 * world_pos.z) * 0.044, world_pos.y * 0.21 + tex.r * 0.23);
		float layer = texture(finish, layer_uv).g;
		float detail = dot(tex, vec3(0.38, 0.36, 0.26));
		grain = vec3(0.38 + layer * 1.80 + 1.58 * detail);
	}
	vec3 body = COLOR.rgb * diffuse * grain;
	body += vec3(0.045, 0.038, 0.047) * step(0.75, COLOR.a);
	vec3 result = mix(COLOR.rgb * 1.58, body, step(0.25, COLOR.a));
	ALBEDO = mix(result, atmosphere, 0.33 * distance_fade);
}
