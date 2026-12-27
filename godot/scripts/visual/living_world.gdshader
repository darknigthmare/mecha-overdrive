shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Opaque actors in a single batch per species. Only the race clock is sampled
// so wings, the crowd wave and a replay all stop precisely on the same frame.
uniform float seconds;
uniform float front;
uniform int role;
uniform vec3 sun = vec3(0.43, 0.78, 0.45);
varying vec3 lumens;
varying vec3 coating;

void vertex() {
	float phase = INSTANCE_CUSTOM.w * 6.283185;
	bool lamp = COLOR.a < 0.1;
	bool membrane = COLOR.a > 0.1 && COLOR.a < 0.4;
	bool paint = COLOR.a > 0.4 && COLOR.a < 0.9;
	vec3 tint = INSTANCE_CUSTOM.rgb;
	coating = COLOR.rgb * (membrane || paint ? tint : vec3(1.0));
	lumens = lamp ? 2.4 * COLOR.rgb : vec3(0.0);
	if (role == 0) {
		// Hands pivot about the shoulders independently of the helmet.
		float wave = sin(phase + seconds * 4.5 + VERTEX.x);
		if ((COLOR.a > 0.6 && COLOR.a < 0.9) || (lamp && VERTEX.y > 1.48)) {
			float angle = -(wave * 0.67 + 0.77);
			vec2 joint = VERTEX.yz - vec2(1.05, 0.0);
			VERTEX.yz = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * joint + vec2(1.05,0.0);
		}
		VERTEX.y += (0.5 + 0.5 * wave) * 0.095 * smoothstep(0.03, 0.74, VERTEX.y);
	} else if (role == 1) {
		lumens *= 0.92 + 0.08 * sin(seconds * 6.0 + phase);
	} else if (role == 2) {
		float reach = max(0.0, abs(VERTEX.x) - 0.55);
		float stroke = phase + seconds * 3.8 - reach * 0.65;
		float amplitude = 0.41 + 0.09 * front;
		VERTEX.y += amplitude * reach * sin(stroke);
		NORMAL.x -= sign(VERTEX.x) * amplitude * (sin(stroke) - 0.65 * reach * cos(stroke)) * NORMAL.y;
		NORMAL = normalize(NORMAL);
		VERTEX.x += max(0.0, VERTEX.z - 1.2) * 0.18 * cos(phase + seconds * 3.8);
		if (membrane) {
			// Thin-wing transmission approximation. Ignore triangle winding,
			// transmit most at the wing tips under backlighting.
			vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
			vec3 view = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
			float through = max(-dot(sun, n) * sign(dot(view, n)), 0.0);
			lumens += tint * (0.1 + through * 0.8) * (0.46 + reach * 0.22);
		}
	}
}

void fragment() {
	ALBEDO = coating;
	EMISSION = lumens;
	ROUGHNESS = role == 1 ? 0.36 : 0.78;
	METALLIC = role == 1 ? 0.56 : 0.04;
}
