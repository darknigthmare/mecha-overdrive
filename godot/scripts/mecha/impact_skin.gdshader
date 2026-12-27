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
uniform int livery = 0;
uniform bool wrap = false;
uniform vec3 condition = vec3(0.,0.,-1.); // remaining dent, local heat, weld position (-1 off)
varying vec3 rest;

// Print the design in the undeformed mould. A folded panel carries its
// original stripes, including the detached piece and its moving weld.
float stripe(float d, float half_width, float aa) {
	return 1. - smoothstep(half_width-aa,half_width+aa,abs(d));
}

vec3 vinyl(vec3 base, vec3 grain, vec2 uv) {
	vec2 p = vec2(abs(rest.x) - rest.y * 0.46, rest.z + 0.12 * rest.y);
	if (wrap) {
		p = vec2(abs(fract(uv.x*4.)-0.5),uv.y-0.5);
	}
	float aa = clamp(length(fwidth(p))*0.6, 0.002, 0.038);
	float a = 0.;
	float b = 0.;
	if (livery == 1) {
		float z = p.y - p.x * 0.46;
		a = stripe(z+0.20,0.073,aa) + stripe(z+0.065,0.023,aa);
		b = stripe(z-0.09,0.105,aa);
	} else if (livery == 2) {
		float band = stripe(p.y-0.12,0.245,aa);
		a = band * smoothstep(-aa*10.,aa*10.,sin(p.x*19.)*sin((p.y+0.12)*25.8));
		b = band - a + stripe(p.y+0.17,0.018,aa);
	} else if (livery == 3) {
		float f = p.y + p.x * 0.6;
		float w = 0.035 + 0.032 * p.x;
		a = stripe(f+0.15,w,aa) + stripe(f,w,aa);
		b = stripe(f-0.16,w*1.6,aa);
	} else if (livery == 4) {
		float r = length(vec2((p.x-0.18)*0.82,p.y));
		a = stripe(r-0.245,0.041,aa) + stripe(r-0.36,0.012,aa);
		b = stripe(r,0.18,aa);
	} else if (livery == 5) {
		vec2 period = vec2(1.,1.732);
		vec2 q = p*5.7;
		vec2 h = abs(mod(q,period)-0.5*period);
		vec2 g = abs(mod(q+0.5*period,period)-0.5*period);
		h = dot(h,h) < dot(g,g) ? h : g;
		float cell = max(h.x,dot(h,vec2(0.5,0.866)));
		a = stripe(cell-0.42,0.036,aa*4.);
		b = stripe(cell,0.33,aa*4.) * smoothstep(-0.2,0.25,p.y);
	} else if (livery == 6) {
		float bolt = p.x - p.y*0.73 + 0.33*smoothstep(-0.02,0.06,p.y);
		a = stripe(bolt-0.28,0.066,aa);
		b = stripe(bolt-0.416,0.058,aa);
	} else {
		float edge = p.x - 0.34 * abs(p.y+0.14);
		a = stripe(edge-0.29,0.022,aa) + stripe(edge+0.06,0.045,aa);
		b = stripe(edge-0.14,0.10,aa);
	}
	vec3 ink = mix(vec3(0.91,0.97,1.),vec3(0.008,0.021,0.043),clamp(b,0.,1.));
	return mix(base,ink * (0.50 + grain*0.65),clamp(a+b,0.,1.));
}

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
		float fold = 1. + 0.37 * sin(29. * VERTEX.z + 10. * VERTEX.y);
		float buckle = belt * outer * depth * fold;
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
		vec3 grain = texture(coat, UV).rgb;
		vec3 base = grain * paint;
		if (livery > 0) {
			base = vinyl(base,grain,UV);
		}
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
		if (depth > 0.001) {
			// Raking contact peels the enamel in progressively longer,
			// irregular streaks. Scraped metal shows through the vinyl.
			float run = rest.y - rest.x * flank * 0.64 + rest.z * 0.14;
			float width = clamp(fwidth(run),0.002,0.017);
			float scratches = stripe(run+0.11+0.035*rest.z,0.008,width)
				+ stripe(run+0.06,0.013,width) + stripe(run-0.043,0.006,width);
			float reach = 1. - smoothstep(0.05,0.17+0.34*depth,abs(rest.z-0.06)+0.08*grain.g);
			float exposed = clamp(scratches * rub * reach * min(depth*3.1,1.),0.,1.);
			ALBEDO = mix(ALBEDO,vec3(0.56,0.70,0.79)*(0.55+grain.r),exposed);
			ROUGHNESS = mix(ROUGHNESS,0.19,exposed);
			METALLIC = mix(METALLIC,0.91,exposed);
		}
		EMISSION = base * (0.17 * (1. - scorch)) + vec3(1.,0.16,0.008) * (torn * (0.63 + 1.95 * condition.y) * (0.35 + chip) + scorch * condition.y * 0.10);
	}
	EMISSION += band * vec3(0.19,1.35,0.83);
}
