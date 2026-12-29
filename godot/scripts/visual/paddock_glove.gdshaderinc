// One surface for the whole forearm. Bending distal to proximal lets each
// hinge inherit the preceding rotation. Mesh rings blend across the crease.
uniform vec4 finger_curl = vec4(0.0);
uniform float opposition = 0.0;

mat2 bend_joint(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void flex_glove(inout vec3 p, inout vec3 n, float digit) {
	float depth = -p.y;
	if (digit == 5.0) {
		// Interphalangeal flexion, followed by opposition across the palm.
		mat2 tip = bend_joint(-0.87*opposition*smoothstep(0.331,0.341,depth));
		p.yz = tip*(p.yz-vec2(-0.336,-0.044))+vec2(-0.336,-0.044);
		n.yz = tip*n.yz;
		mat2 base = bend_joint(-0.54*opposition*smoothstep(0.305,0.314,depth));
		p.xz = base*(p.xz-vec2(-0.021,-0.041))+vec2(-0.021,-0.041);
		n.xz = base*n.xz;
	} else if (digit > 0.0 && digit < 5.0) {
		int i = int(digit)-1;
		float span = vec4(0.081,0.088,0.082,0.069)[i];
		float t = (depth-0.345)/span;
		float curl = -finger_curl[i];
		vec2 mcp = vec2(0.006,-0.345);
		vec2 pip = mcp-vec2(0.0,span*0.461);
		vec2 dip = mcp-vec2(0.0,span*0.75);
		mat2 distal = bend_joint(0.98*curl*smoothstep(0.705,0.794,t));
		mat2 middle = bend_joint(1.47*curl*smoothstep(0.40,0.526,t));
		mat2 proximal = bend_joint(1.17*curl*smoothstep(-0.105,0.105,t));
		p.xy = distal*(p.xy-dip)+dip;
		p.xy = middle*(p.xy-pip)+pip;
		p.xy = proximal*(p.xy-mcp)+mcp;
		n.xy = proximal*middle*distal*n.xy;
	}
}
