shader_type spatial;
uniform sampler2D servo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color;
uniform vec4 pressure; // left/right travel, left/right temperature
varying float part;
varying float heat;
varying float opening;
varying vec3 steel;

void vertex() {
	part = UV2.x;
	opening = VERTEX.x < 0.0 ? pressure.x : pressure.y;
	heat = VERTEX.x < 0.0 ? pressure.z : pressure.w;
	steel = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	if (part > 0.5 && part < 4.5) {
		float angle = mix(0.17,1.27,opening);
		vec2 radial = vec2(cos(angle),-sin(angle));
		mat2 turn = mat2(radial,vec2(-radial.y,radial.x));
		vec2 pin = -0.084 * radial;
		if (part < 1.5) {
			vec2 hinge = vec2(UV2.y,0.0);
			VERTEX.yz = hinge + turn * (VERTEX.yz - hinge);
			NORMAL.yz = turn * NORMAL.yz;
		} else if (part < 2.5) {
			VERTEX.yz += pin + vec2(0.084,0.0);
		} else {
			vec2 base = vec2(0.436,-0.293);
			vec2 tip = vec2(0.429,0.0) + pin;
			vec2 axis = normalize(tip-base);
			mat2 joint = mat2(vec2(axis.y,-axis.x),axis);
			VERTEX.yz = (part<3.5 ? base : tip) + joint * VERTEX.yz;
			NORMAL.yz = joint * NORMAL.yz;
		}
	}
}

void fragment() {
	vec3 brushed = texture(servo,UV).rgb;
	float polished = dot(brushed,vec3(0.29,0.58,0.13));
	vec3 tint = steel;
	if (part>0.5 && part<1.5) {
		float rim = smoothstep(0.015,0.075,min(UV.x,1.0-UV.x));
		tint = mix(steel,paint,0.49*rim);
	}
	ALBEDO = tint*(0.78+0.42*polished);
	METALLIC = 0.71;
	ROUGHNESS = 0.42-0.18*polished;
	if (part>4.5) {
		// Inset channels are exposed as the shutters rotate outwards.
		float pipes = smoothstep(0.12,0.34,abs(fract(UV.x*7.0)-0.5));
		float edge = smoothstep(0.0,0.18,min(UV.y,1.0-UV.y));
		vec3 temp = mix(vec3(0.07,0.66,0.95),vec3(1.0,0.19,0.025),smoothstep(0.42,0.92,heat));
		ALBEDO = vec3(0.025,0.045,0.064);
		EMISSION = temp*(0.17+0.76*opening+0.5*heat)*(0.26+0.74*pipes)*edge;
	}
}
