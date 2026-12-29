shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;

// The opaque sign batch also carries the small display mechanisms.
// Alpha tags identify the moving parts. No extra transparency pass is needed.
uniform int site;
uniform bool night;
uniform float local_time;
varying vec3 tint;
varying vec3 point;
varying float role;

void vertex() {
	role = COLOR.a;
	tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	point = VERTEX;
	if (role>0.46 && role<0.54) {
		float side = sign(point.x);
		vec3 pivot = vec3(side*3.7,1.52,-0.59);
		vec3 arm = VERTEX-pivot;
		float t = local_time+side*1.3;
		if (site==1 || site==2) {
			float angle = site==1 ? -t*0.35 : t*1.4*side;
			mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
			arm.xy = turn*arm.xy;
		} else if (site==6 || site==5) {
			float angle = site==6 ? 0.39*sin(t*0.65) : t*0.46;
			mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
			arm.xz = turn*arm.xz;
		}
		VERTEX = pivot+arm;
	}
}

void fragment() {
	vec3 color = tint;
	float t = local_time + 0.84*float(site);
	if (role>0.20 && role<0.30) {
		// Shaded wash along the inside of the counter and the display plinths.
		color *= (0.18+0.69*pow(1.0-UV.y,2.0))*(0.6+0.4*sin(UV.x*PI));
	} else if (role>0.70 && role<0.80) {
		if (site==3) {
			// A miniature slalom course in the glass of the arcade cabinets.
			// A BoxMesh face occupies a fraction of its UV atlas. Recover a
			// full 36 by 28 screen in metres so all gates and the craft fit.
			float panel = sign(point.x)*(3.7+0.76*sign(abs(point.x)-3.7));
			vec2 screen = vec2((point.x-panel)/1.09,(1.83-point.y)/0.82)+0.5;
			vec2 p = (floor(screen*vec2(36.0,28.0))+0.5)/vec2(36.0,28.0);
			float scroll = p.y-t*0.52;
			float lane = 0.5+0.19*sin(4.5*scroll+panel);
			float edge = abs(p.x-lane);
			float gate = step(abs(fract(scroll)-0.5),0.055)*step(0.13,edge);
			float rail = step(abs(edge-0.24),0.031);
			float stripe = step(edge,0.023)*step(0.48,fract(scroll*4.0));
			float player = step(abs(p.y-0.79),0.079)*step(edge,0.069);
			color = vec3(0.02,0.045,0.11) + tint*(0.24*step(edge,0.24)+rail+stripe*0.48);
			color = mix(color,vec3(1.0,0.31,0.14),gate);
			color = mix(color,vec3(1.0,0.93,0.62),player);
		} else {
			float running = smoothstep(0.03,0.93,0.5+0.5*sin(point.x*3.0+point.y*1.2-t*1.7));
			color *= 0.33+0.67*running;
		}
	}
	float hot = smoothstep(0.65,0.98,max(max(tint.r,tint.g),tint.b));
	ALBEDO = color * mix(1.0,night ? 1.53 : 1.10,hot);
}
