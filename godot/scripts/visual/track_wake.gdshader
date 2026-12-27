shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color;
uniform bool water;
uniform int fleet = 1;
uniform vec4 centres[8];
uniform vec4 sides[8];
uniform vec4 backs[8];
uniform vec2 storm;
varying float strength;
varying float mist;

void vertex() {
	int n = INSTANCE_ID % max(fleet,1);
	vec4 r = INSTANCE_CUSTOM;
	vec4 origin = centres[n];
	vec4 side = sides[n];
	vec4 rear = backs[n];
	vec3 up = cross(rear.xyz,side.xyz);
	float t = fract(storm.x * (2.1 + 1.8*r.g) + r.b);
	float sign_x = r.r > 0.5 ? 1.0 : -1.0;
	float pace = rear.w;
	mist = step(0.64,r.a);
	float spread = 0.32*origin.w + t*(0.1+1.6*r.g)*pace;
	float height = (0.40+1.16*r.a)*pace*4.0*t*(1.0-t);
	vec3 pos = origin.xyz + side.xyz*sign_x*spread + up*(0.10+height);
	pos += rear.xyz * (side.w*0.37 + t*(2.5+r.b*4.5)*(0.4+pace*0.6));
	float radius = mix(0.03+0.07*r.r,0.59+t*1.04,mist);
	vec2 local = VERTEX.xy * radius;
	local.y *= water ? mix(1.95,0.8,mist) : 1.15;
	VERTEX = (VIEW_MATRIX*vec4(pos,1.0)).xyz + vec3(local,0.0);
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.0);
	strength = (1.0-t*t)*pace*storm.y*smoothstep(1.6,4.0,-VERTEX.z);
}

void fragment() {
	vec2 q = 2.0*UV-1.0;
	float shape = max(0.0, 1.0-dot(q,q));
	ALBEDO = tint * (0.72 + 0.58*(1.0-mist));
	ALPHA = strength*shape*mix(0.84,0.36*shape,mist);
}
