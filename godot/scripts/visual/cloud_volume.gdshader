shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// The sky probe stays static. Integrate the visible volume once, only behind
// opaque scenery. The camera may climb or descend without dragging the layer.
uniform sampler3D field : filter_linear, repeat_enable;
uniform vec3 underside : source_color;
uniform vec3 rim : source_color;
uniform vec3 sun;
uniform int world;
uniform int quality = 1;
uniform float cover;
uniform float seconds;
uniform float front;
uniform float flash;
uniform vec2 drift;

varying vec3 direction;
void vertex() {
	direction = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz - CAMERA_POSITION_WORLD;
}

float density(vec3 p) {
	vec3 v = textureLod(field, p, 0.0).rgb;
	float base = v.r * 0.76 + textureLod(field, p * 3.65 - vec3(drift, 0.0).xzy, 0.0).g * 0.24;
	return base + (v.b - 0.5) * 0.085;
}

vec3 storm_bolt(vec3 ray) {
	// Four bearings around the circuit. Forks follow the same root.
	float az = atan(ray.x, ray.z) * 0.63662;
	float t = ray.y;
	float x = fract(az + 0.05 + floor(seconds / 4.0) * 0.23) - 0.5;
	float branch = sin(t*26.0 + 1.0)*0.018 + sin(t*83.0)*0.009 + sin(t*213.0)*0.004;
	float d = abs(x - branch);
	float fork = abs(x - branch + min(t-0.27,0.0)*0.38 + sin(180.0*t)*0.005);
	float width = clamp(fwidth(x), 0.0007, 0.006);
	float glow = 0.014 / (0.012 + d);
	float bolt = 1.0 - smoothstep(0.0004, width + 0.0016, min(d, fork + 0.0009));
	return (vec3(0.52,0.71,1.0)*glow + bolt*vec3(1.25,1.45,1.65)) * (1.0-smoothstep(0.19,0.48,t));
}

void fragment() {
	vec3 ray = normalize(direction);
	float y = ray.y;
	if (y < 0.003) { discard; }
	float fade = smoothstep(0.005,0.135,y);
	vec3 rgb = vec3(0.0);
	float opacity = 0.0;
	vec3 uv = vec3(ray.xz / (0.19 + y), seconds * 0.008);
	if (world == 3) {
		// In vacuum narrow meteors cross fixed star fields instead of clouds.
		vec2 trail = vec2(uv.x - uv.y*0.84, uv.y + uv.x*0.84);
		float row = floor(trail.x*4.0);
		float age = fract(trail.y * 0.37 - seconds * 0.53 + sin(row*35.6)*73.4);
		float width = abs(fract(trail.x * 4.0)-0.5);
		float head = pow(age, 20.0) * (1.0-smoothstep(0.005,0.05,width));
		float nebula = smoothstep(0.45,0.65,textureLod(field, uv*0.65,0.0).r);
		rgb = rim * (0.3 + head * 2.0);
		opacity = head * front + 0.18 * nebula * front;
	} else if (world == 6) {
		// Shafts through the refracting ceiling of Nereid.
		vec2 flow = uv.xy * vec2(0.65,0.11) + drift;
		float beam = textureLod(field,vec3(flow,uv.z),0.0).r;
		float raylet = textureLod(field,vec3(flow*vec2(4.0,1.0),uv.z),0.0).g;
		opacity = smoothstep(0.43,0.79,beam * 0.75 + raylet * 0.25) * (0.34 + 0.48*front);
		rgb = mix(underside,rim,clamp(0.4+y,0.0,1.0));
	} else {
		// A curved approximation to the lower boundary keeps near-horizontal
		// rays finite. Integrate backscatter with front-to-back extinction.
		float incline = sqrt(y*y + 0.019);
		float entry = (220.0 - CAMERA_POSITION_WORLD.y) / incline;
		float span = 116.0 / incline;
		int count = quality == 2 ? 14 : (quality == 1 ? 7 : 3);
		float slice = 1.0 / float(count);
		float daylight = max(dot(ray,sun),0.0);
		float halo = pow(daylight,16.0);
		vec3 base = (CAMERA_POSITION_WORLD + ray*entry) * 0.00134;
		base.xz += drift;
		vec3 step_uv = ray * (span * 0.00134);
		for (int i=0; i<14; i++) {
			if (i >= count || opacity > 0.982) {break;}
			float h = (float(i)+0.5)*slice;
			vec3 p = base + step_uv*h;
			p.y = h*0.37 + 0.036*front;
			float n = density(p);
			float edge = pow(abs(h*2.0-1.0),2.0);
			float rho = smoothstep(0.0,0.21,n - (0.64 - cover*0.24 - 0.105*front) - edge*0.115);
			if (rho > 0.001) {
				float lighting = 0.24 + 0.58*h + 0.16*(1.0-rho);
				if (quality > 0) {
					float toward_sun = textureLod(field,p+sun*vec3(0.072,0.134,0.072),0.0).r;
					lighting += (n - toward_sun)*2.12;
				}
				if (quality == 2) {
					lighting += (n - density(p+sun*vec3(0.032,0.06,0.032))) * 1.9;
				}
				vec3 shade = mix(underside,rim,clamp(lighting + halo*0.25,0.0,1.0));
				shade *= 1.0 - 0.32*front;
				float a = 1.0-exp(-rho*slice*3.4/(0.54+incline));
				rgb += (1.0-opacity)*a*shade;
				opacity += (1.0-opacity)*a;
			}
		}
		rgb /= max(opacity,0.0001);
		float disc = (pow(daylight,64.0)*0.26 + smoothstep(0.99967,0.99988,daylight)) * (1.0-opacity) * (1.0 - 0.78*front) * smoothstep(0.21,0.34,y);
		rgb = mix(rgb, rim*1.5, clamp(disc / max(opacity+disc,0.001),0.0,1.0));
		opacity += disc;
		if (world == 2) {
			float wave = sin(uv.x*4.2 + seconds*0.14 + sin(uv.y*3.0));
			float arc = exp(-abs(uv.y+0.65+wave*0.12)*9.0) * (0.47+0.23*sin(uv.x*72.0+wave*6.0));
			rgb += vec3(0.08,0.84,0.52)*arc;
			opacity += arc;
		}
		if (world == 5 && flash > 0.001) {
			vec3 bolt = storm_bolt(ray)*flash;
			rgb += bolt + vec3(0.12,0.14,0.23)*flash;
			opacity += bolt.b;
		}
	}
	ALBEDO = rgb;
	ALPHA = clamp(opacity,0.0,1.0)*fade;
}
