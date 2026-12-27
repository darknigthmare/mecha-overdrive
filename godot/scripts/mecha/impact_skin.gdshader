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
uniform int finish = 0;
uniform vec3 accent : source_color;
uniform bool pinstripe = false;
uniform sampler2D ink_atlas : filter_linear_mipmap, repeat_disable;
uniform vec4 symbols = vec4(-1.);
uniform vec4 mount = vec4(0.);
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
	vec3 border = accent.r + accent.g + accent.b < 0.50 ? vec3(0.94) : vec3(0.008,0.021,0.043);
	vec3 ink = mix(accent, border, clamp(b,0.,1.));
	return mix(base,ink * (0.50 + grain*0.65),clamp(a+b,0.,1.));
}

// In the local mould +Z points aft. Flip the reading direction on the
// opposite flank, keeping both numbers and lettering legible from outside.
float glyph(vec2 uv, float tile, float span) {
	vec2 cell = vec2(mod(tile, 8.), floor(tile / 8.));
	vec2 sample_uv = (cell + clamp(uv, 0.01, 0.99) * vec2(span, 1.)) / vec2(8., 4.);
	vec2 edge = abs(uv - 0.5);
	return texture(ink_atlas, sample_uv).a * (1. - step(0.5, max(edge.x, edge.y)));
}

vec4 insignia() {
	vec2 p = vec2(-sign(rest.x) * (rest.z - mount.z), mount.w - rest.y) / mount.xy;
	// A clipped-corner frame and a black or ivory ground maintain contrast
	// independently of hull paint. Fade subpixel frames to avoid flicker.
	vec2 d = abs(p) - 0.5;
	float edge = max(max(d.x, d.y), d.x + d.y + 0.076);
	float aa = max(0.001, fwidth(edge) * 0.55);
	float coverage = (1. - smoothstep(-aa, aa, edge)) * (1. - smoothstep(0.065, 0.18, aa));
	vec3 paper = vec3(0.96, 0.99, 1.);
	vec3 carbon = vec3(0.003, 0.008, 0.015);
	bool dark_ink = accent.g + accent.r + accent.b < 0.50;
	vec3 text_color = dark_ink ? carbon : paper;
	vec3 panel = mix(dark_ink ? paper : carbon, accent, smoothstep(-0.035-aa, -0.035+aa, edge));
	bool emblem = symbols.x >= 0.;
	bool sponsor = symbols.y >= 0.;
	bool number = symbols.z >= 0.;
	float height = sponsor ? 0.65 : 0.91;
	float line_y = (p.y + (sponsor ? 0.135 : 0.)) / height + 0.5;
	if (emblem) {
		float x = number ? (p.x + 0.27) / 0.40 : p.x / (height * 0.55);
		panel = mix(panel, accent, glyph(vec2(x + 0.5, line_y), symbols.x, 1.));
	}
	if (number) {
		float x = emblem ? (p.x - 0.17) / 0.265 : p.x / 0.34;
		float digit = glyph(vec2(x + 1., line_y), symbols.z, 1.) + glyph(vec2(x, line_y), symbols.w, 1.);
		panel = mix(panel, text_color, min(digit, 1.));
	}
	if (sponsor) {
		float y = number || emblem ? (p.y - 0.297) / 0.295 : p.y / 0.51;
		panel = mix(panel, text_color, glyph(vec2(p.x / 0.89, y) + 0.5, symbols.y, 4.));
	}
	return vec4(panel, coverage);
}

vec3 enamel(vec3 base, vec3 grain, float grazing) {
	vec3 silver = (grain * 0.72 + 0.22) * vec3(0.88, 0.94, 1.);
	if (finish == 1) {
		return mix(base, silver, 0.54);
	} else if (finish == 2) {
		return mix(base * 0.62, silver * vec3(0.26, 0.28, 0.37), 0.50);
	} else if (finish == 3) {
		return mix(base, silver, 0.70 + grazing * 0.24);
	} else if (finish == 4) {
		return base + silver * 0.065;
	} else if (finish == 5) {
		vec3 shift = 0.5 + 0.5 * cos(grazing * 7. + vec3(1.7, 3.8, 0.));
		return mix(base, silver * shift, 0.48 + 0.34 * grazing);
	}
	return base;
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
		vec3 base = enamel(grain * paint, grain, 1. - clamp(dot(NORMAL, VIEW), 0., 1.));
		if (livery > 0) {
			base = vinyl(base,grain,UV);
		} else if (pinstripe) {
			float line_z = wrap ? UV.y - 0.5 : rest.z;
			base = mix(base, accent, stripe(line_z + 0.305, 0.034, max(0.002, fwidth(line_z) * 0.55)));
		}
		float inked = 0.;
		if (mount.x > 0.) {
			vec4 mark = insignia();
			inked = mark.a;
			base = mix(base, mark.rgb, inked);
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
		METALLIC = mix(mix(metal,0.06,inked),0.67,rim);
		ROUGHNESS = mix(mix(polish,0.55,inked),0.82,scorch);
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
		EMISSION = base * ((0.17 + 0.18 * inked) * (1. - scorch)) + vec3(1.,0.16,0.008) * (torn * (0.63 + 1.95 * condition.y) * (0.35 + chip) + scorch * condition.y * 0.10);
	}
	EMISSION += band * vec3(0.19,1.35,0.83);
}
