shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int region;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec2 wind;
uniform float clock;
uniform float front;
varying vec4 tint;

void vertex(){
	vec4 k = INSTANCE_CUSTOM;
	float id = dot(MODEL_MATRIX[3].xz,vec2(0.0007,-0.009));
	float t = clock*(0.78+0.36*front);
	float life = fract(k.r+t*(0.13+0.12*k.g)+id);
	float a = TAU*k.b+11.0*life;
	float fall = life*(1.0-life);
	float h = (0.25+k.g*0.75)*life*112.0;
	float arc = (8.0+25.0*k.a)*(0.55+life);
	vec2 size = vec2(0.52,0.44)*(0.4+k.g);
	float rotation = k.g*TAU+t*1.6;
	vec3 color = mix(low,high,k.g);
	if (region==1 || region==3){
		h = (134.0+270.0*k.g)*fall;
		arc = 1.7+(20.0+36.0*k.a)*life;
		a = k.b*TAU;
		size = region==1 ? vec2(0.28,1.26) : vec2(0.47,1.10);
		rotation = atan(arc*0.012,1.0-life*2.0)*(k.b>0.5?1.0:-1.0);
		color = mix(high,vec3(1.0),k.a*0.6)*(region==3?1.68:1.04);
	} else if (region==2){
		h = 84.0*(1.0-life)*(0.51+0.73*k.a);
		size = vec2(0.43,0.86)*(1.43-k.g*0.86);
		color += 0.47;
	} else if (region==4){
		size = vec2(1.23,1.97)*(0.39+0.98*k.a);
		size.x *= 0.31+abs(cos(4.0*t+TAU*k.r));
		arc += 7.0*sin(6.6*life+k.a*4.8);
		h += 7.0*(sin(life*TAU*1.45+k.b*TAU)+0.4);
		color = mix(color, vec3(1.0,0.107,0.23),step(0.44,k.b))*(0.85+0.44*k.r);
	} else if (region==5){
		arc *= 0.58;
		size = vec2(0.31,1.60)*(1.42-0.8*k.a);
		rotation = 0.56*sin(TAU*k.a+t);
		color *= 1.93;
	}
	vec2 offset = arc*vec2(cos(a),sin(a))+wind*h*(front*0.28+0.12);
	vec4 view = MODELVIEW_MATRIX*vec4(offset.x,h,offset.y,1.0);
	vec2 quad = VERTEX.xy*size;
	view.xy += mat2(vec2(cos(rotation),sin(rotation)),vec2(-sin(rotation),cos(rotation)))*quad;
	POSITION = PROJECTION_MATRIX*view;
	tint = vec4(color, smoothstep(0.0,0.14,fall)*smoothstep(4.0,12.0,-view.z)*(1.0-smoothstep(164.0,472.0,-view.z)));
}

void fragment(){
	vec2 p = abs(UV*2.0-1.0);
	float shape = 1.0-smoothstep(0.21,1.0,dot(p,p));
	if (region==2 || region==4) shape=1.0-smoothstep(0.76,1.0,p.x+p.y*p.y);
	ALBEDO = tint.rgb;
	ALPHA = shape*tint.a;
}
