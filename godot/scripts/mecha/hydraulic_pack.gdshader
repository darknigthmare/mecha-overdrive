shader_type spatial;

// One indexed draw per flank. UV2 contains stroke weight and finish index.
// The rod telescopes without stretching. The spring and hoses deform between
// the two fixed-length end fittings instead of sliding through the mounts.
uniform sampler2D servo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color;
uniform vec3 pressure; // compression, temperature, damage
varying float finish;
varying float axial;

void vertex() {
	finish = UV2.y;
	axial = VERTEX.z;
	float travel = pressure.x * 0.135;
	VERTEX.z -= travel * UV2.x;
	if (finish > 4.5 && finish < 5.5) {
		float slack = 4.0 * UV2.x * (1.0 - UV2.x);
		VERTEX.y += slack * (travel * 0.31 - pressure.z * 0.09);
	}
}

void fragment() {
	vec3 base = texture(servo, UV).rgb;
	float grain = dot(base, vec3(0.30, 0.59, 0.11));
	vec3 steel = vec3(0.54, 0.65, 0.71);
	vec3 colour = steel;
	EMISSION = vec3(0.);
	float polish = 0.22;
	float metal = 0.82;
	float pattern = 0.28;
	if (finish < 0.5) {
		colour = mix(vec3(0.042,0.058,0.078), steel, 0.09);
		polish = 0.47;
		pattern = 0.64;
	} else if (finish < 1.5) {
		colour = mix(vec3(0.41), paint, 0.74);
		polish = 0.33;
		metal = 0.33;
		pattern = 0.78;
	} else if (finish > 2.5 && finish < 3.5) {
		colour = vec3(0.93,0.31,0.063);
		polish = 0.31;
		metal = 0.56;
	} else if (finish > 3.5 && finish < 4.5) {
		colour = vec3(0.045,0.20,0.26);
		EMISSION = mix(vec3(0.025,0.78,1.0),vec3(1.,0.105,0.012),smoothstep(0.58,0.94,max(pressure.y,pressure.z))) * (1.42 + pressure.x * 0.50);
	} else if (finish > 4.5) {
		// Insulated braid with alternating diagonal strands.
		float weave = sin(UV.x*38.0 + UV.y*84.0) * sin(UV.x*38.0 - UV.y*84.0);
		colour = vec3(0.085,0.101,0.134) * (1.0 + 0.35*weave);
		metal = 0.16;
		polish = 0.65;
	}
	float soot = pressure.z * smoothstep(0.15,0.72,axial) * (0.32 + grain*0.56);
	ALBEDO = colour * mix(vec3(1.), 0.32 + 1.22*base, pattern) * (1. - soot);
	ROUGHNESS = clamp(polish + (0.5-grain)*0.18 + soot*0.42, 0.12, 0.95);
	METALLIC = metal;
	EMISSION += ALBEDO * 0.11;
}
