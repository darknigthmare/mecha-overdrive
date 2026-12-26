shader_type spatial;

// All fairings are one unit long along local Z. Damage stays in the same
// place on the paint while the chassis leans, folds and steers.
uniform sampler2D coat : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color;
uniform float metal;
uniform float polish;
uniform float flank;
uniform bool feed;
uniform bool detailed;
uniform vec3 condition; // remaining dent, local heat, weld position (-1 off)
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float depth = condition.x;
	if (feed) {
		// The cable is a cylinder along Y, both sockets stay pinned. Only the
		// intermediate rings droop under gravity once the tensioner slips.
		vec3 down = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.,-1.,0.));
		vec2 sag = down.xz / max(length(down.xz), 0.001);
		float bow = max(0., 1. - 4. * VERTEX.y * VERTEX.y);
		VERTEX.xz += sag * bow * (depth * 4.8);
	} else {
		// The centre belt crushes, the two attachment collars stay circular.
		float x = VERTEX.x * flank;
		float outer = smoothstep(-0.4,0.27,x + VERTEX.y * 0.55);
		float belt = 1. - smoothstep(0.055,0.42,abs(VERTEX.z - 0.08));
		if (condition.z >= 0.) {
			belt *= smoothstep(-0.2,0.02,VERTEX.z - (condition.z * 1.32 - 0.66));
		}
		float buckle = belt * outer * depth;
		VERTEX.x -= flank * buckle * (0.17 + 0.06 * VERTEX.y);
		VERTEX.y -= buckle * (0.11 + 0.18 * VERTEX.y);
		VERTEX.z -= buckle * (0.04 + 0.06 * x);
		NORMAL = normalize(NORMAL + buckle * vec3(-0.15 * flank,-0.2, -sign(rest.z-0.08) * 0.9));
	}
}

void fragment() {
	float depth = condition.x;
	float k = feed ? rest.y : rest.z;
	float band = 0.;
	if (condition.z >= 0.) {
		float offset = k - (condition.z * 1.32 - 0.66);
		band = (1. - smoothstep(0.005,0.057,abs(offset))) + 0.35 * (1. - smoothstep(0.,0.18,abs(offset)));
		depth *= smoothstep(-0.04,0.13,offset);
	}
	if (feed) {
		float crimp = smoothstep(0.10,0.23,abs(fract(k * 8.) - 0.5));
		float collar = smoothstep(0.37,0.41,abs(k));
		ALBEDO = mix(vec3(0.13,0.16,0.19),vec3(0.035,0.018,0.009),crimp * depth);
		METALLIC = 0.62;
		ROUGHNESS = 0.54;
		EMISSION = mix(vec3(0.04,0.53,0.92), vec3(1.,0.19,0.018), depth) * (1. - 0.85 * crimp) * (1. - collar);
	} else {
		vec3 base = texture(coat, UV).rgb * paint;
		float seam = rest.z - 0.085 - 0.13 * rest.x * flank - rest.y * 0.17;
		float rub = smoothstep(-0.46,0.28,rest.x * flank + rest.y * 0.70);
		if (detailed) {
			// Folds are baked into object space so the cap UV seam doesn't split a crack.
			float f = rest.x * flank - 0.59 * rest.y;
			seam += 0.035 * abs(fract(f * 6.) - 0.5) + 0.034 * sin(f * 16.);
		}
		float line = abs(seam);
		float scorch = clamp(depth * (0.14 + rub * (0.98 - 0.76 * smoothstep(0.,0.32,line))), 0., 1.);
		float torn = (1. - smoothstep(0.009,0.034,line)) * depth * rub;
		float rim = (1. - smoothstep(0.005,0.021,abs(line - 0.041))) * depth * rub;
		float chip = 0.5 + 0.5 * sin((rest.y + rest.x * 0.41) * 144.);
		ALBEDO = mix(base,vec3(0.055,0.037,0.024),scorch) + rim * vec3(0.56,0.49,0.39) * chip;
		METALLIC = mix(metal,0.67,rim);
		ROUGHNESS = mix(polish,0.82,scorch);
		EMISSION = base * (0.17 * (1. - scorch)) + vec3(1.,0.16,0.008) * (torn * (0.63 + 1.95 * condition.y) * (0.35 + chip) + scorch * condition.y * 0.10);
	}
	EMISSION += band * vec3(0.19,1.35,0.83);
}
