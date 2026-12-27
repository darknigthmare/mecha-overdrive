shader_type spatial;
render_mode unshaded, cull_disabled;

// Vertex alpha selects self-lit glass (0), metal (.5) or rock/foliage (1).
// All three share the same opaque pass. Urban glass and stone use their
// own projection while braces and beacons retain the painted finish.
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
uniform sampler2D facade : source_color, repeat_enable, filter_linear_mipmap;
uniform bool city = false;
uniform bool alloy = false;
uniform sampler2D strata : source_color, repeat_disable, filter_linear_mipmap;
uniform int rock = -1;
uniform bool outlands = false;
uniform float cycle;
uniform vec3 atmosphere : source_color;
uniform vec4 illumination = vec4(0.43,0.78,0.45,1.0);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform float front;
uniform float flash;
varying float diffuse;
varying float distance_fade;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// The large crowns are batched. Only the coloured leaf tips flex.
	if (outlands && rock == 4 && COLOR.a > 0.28 && COLOR.a < 0.36) {
		vec3 root = MODEL_MATRIX[3].xyz;
		float gust = cycle*1.52+root.x*0.045+root.z*0.063+VERTEX.x*1.7;
		float tip = 1.0-fract(UV.y*2.0);
		VERTEX.xz += vec2(sin(gust),cos(0.72*gust))*(0.012+0.029*front)*VERTEX.y*tip;
		VERTEX.y += cos(gust+cycle*0.85)*0.024*tip;
	}
	world_normal = n;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	diffuse = 0.60 + 0.43 * max(0.0, dot(n, illumination.xyz)) + 0.13 * n.y;
	distance_fade = smoothstep(44.0, 355.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

// Mirror within the selected quadrant. Explicit LOD keeps atlas borders
// out of the samples and avoids a white line at wrapped derivatives.
vec3 mineral(vec2 p, float lod) {
	vec2 quadrant = vec2(float(rock % 2),float(rock / 2));
	vec2 st = abs(fract(p*0.5)*2.0-1.0);
	vec2 coord = outlands ? (st*0.998+0.001) : quadrant*0.5 + 0.014 + st*0.472;
	return textureLod(strata,coord,lod).rgb;
}

void fragment() {
	float heat = 0.0;
	vec3 tex = texture(finish, UV).rgb;
	vec3 grain = vec3(0.30) + tex * 1.45;
	if (COLOR.a > 0.75 && rock < 0 && !city) {
		// Irregular, world-aligned striations break up the large silhouettes
		// without another material or an extra draw on the organic biomes.
		vec2 layer_uv = vec2((world_pos.x + 0.68 * world_pos.z) * 0.044, world_pos.y * 0.21 + tex.r * 0.23);
		float layer = texture(finish, layer_uv).g;
		float detail = dot(tex, vec3(0.38, 0.36, 0.26));
		grain = vec3(0.38 + layer * 1.80 + 1.58 * detail);
	}
	vec3 body = COLOR.rgb * diffuse * grain;
	if (alloy && COLOR.a > 0.25 && COLOR.a < 0.75) {
		// Triplanar cladding keeps a fixed world-space grain on the harbour
		// structures regardless of the aspect ratio of each component.
		vec3 n = normalize(world_normal);
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
		vec3 w = pow(abs(n),vec3(5.0));
		w /= max(dot(w,vec3(1.0)),0.0001);
		vec3 p = world_pos * 0.043;
		vec3 seam = texture(finish,p.zy).rgb*w.x + texture(finish,p.xz).rgb*w.y + texture(finish,p.xy).rgb*w.z;
		float fill = dot(seam,vec3(0.35,0.5,0.15));
		float rim = pow(1.0-clamp(abs(dot(n,eye)),0.0,1.0),2.6);
		float edge = clamp(fill*2.7+tex.g*1.6,0.0,1.4);
		vec3 specular = reflect(-eye,n);
		float glint = pow(clamp(dot(specular,illumination.xyz),0.0,1.0),28.0);
		vec3 enamel = mix(COLOR.rgb,sqrt(COLOR.rgb),0.60);
		vec3 reflection = mix(vec3(0.095,0.059,0.041),vec3(0.33,0.53,0.81),0.5+specular.y*0.49);
		body = enamel * diffuse * (0.61+0.69*edge) * (0.86+0.73*seam);
		body += reflection*(0.11+rim*0.50)*(0.62+0.38*edge);
		body += (0.29+0.73*edge)*sun_color*glint*illumination.w;
		body += vec3(0.03,0.52,0.68)*smoothstep(0.06,0.29,seam.b-seam.r);
	}
	if (city && COLOR.a > 0.75) {
		vec2 walls = vec2((world_pos.x*world_normal.z-world_pos.z*world_normal.x)*0.064, -world_pos.y*0.053);
		vec3 windows = texture(facade,walls).rgb;
		body = windows * vec3(1.68,1.58,1.87) + vec3(0.005,0.008,0.021);
	}
	if (rock >= 0 && COLOR.a > 0.75) {
		vec3 coord = world_pos * vec3(0.074,0.086,0.074);
		if (outlands) {
			// Offset the mirror seams in world space with the same continuous
			// distortion at every triangle and every material boundary.
			coord = world_pos * vec3(0.047,0.061,0.047);
			coord += sin(coord.zxy*1.72+coord.yzx*0.41)*vec3(0.09,0.126,0.09);
		}
		vec3 weights = pow(abs(world_normal),vec3(4.0));
		weights /= max(dot(weights,vec3(1.0)),0.0001);
		float lod = clamp(log2(max(length(fwidth(coord))*(outlands ? 560.0 : 310.0),1.0)),0.0,outlands ? 7.0 : 4.0);
		vec3 stone = mineral(vec2(coord.z,-coord.y),lod)*weights.x
			+ mineral(coord.xz,lod)*weights.y
			+ mineral(vec2(coord.x,-coord.y),lod)*weights.z;
		float cavities = dot(stone,vec3(0.36,0.48,0.16));
		heat = stone.r-stone.g;
		vec3 albedo = mix(COLOR.rgb * (0.33 + 1.38*cavities), stone,0.64);
		body = albedo * diffuse * 1.48;
		if (outlands) {
			// Reconstruct the visible surface gradient from the three-way
			// sample. No tangent seams or additional normal-map fetches.
			vec3 n = normalize(world_normal);
			vec3 dx = dFdx(world_pos);
			vec3 dy = dFdy(world_pos);
			vec3 r = cross(dy,n);
			vec3 s = cross(n,dx);
			float det = dot(dx,r);
			vec3 g = (r*dFdx(cavities)+s*dFdy(cavities))*sign(det);
			float detail = 1.0 - smoothstep(20.0,88.0,length(CAMERA_POSITION_WORLD-world_pos));
			vec3 surface = normalize(n-max(0.0,detail*0.16)*g/max(0.0001,abs(det)));
			float key = max(0.0,dot(illumination.xyz,surface));
			float sky = 0.5 + 0.5*surface.y;
			float light = (0.32+0.49*sky+0.64*key)*(0.72+0.28*illumination.w);
			vec3 grain_tint = mix(COLOR.rgb,stone,0.78);
			body = grain_tint*light*(1.03+0.55*cavities);
			vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
			float rim = 1.0-clamp(abs(dot(n,eye)),0.0,1.0);
			if (rock==1 || rock==3) {
				float glint = pow(max(0.0,dot(reflect(-eye,surface),illumination.xyz)),26.0);
				body += vec3(0.46,0.71,0.91)*(glint*0.68+0.11*rim*rim)*(rock==1?1.0:0.31);
			}
			if (rock==4) {
				body = body*vec3(1.13,0.91,0.62) + vec3(0.13,0.048,0.009)*rim*rim;
			}
			if (rock==5) {
				vec3 facet = reflect(-eye,surface);
				float spectral = 0.5+0.5*sin(6.5*facet.y+rim*7.0+facet.x*2.35);
				vec3 prism = mix(vec3(0.16,0.41,0.99),vec3(0.81,0.17,0.62),spectral);
				float line = smoothstep(0.9,1.0,max(0.0,dot(facet,illumination.xyz)));
				body = body*0.83+prism*(0.067+0.32*rim*rim+0.25*flash)+0.58*line*sun_color;
			}
			if (rock==0) {
				body += vec3(0.11,0.041,0.014)*(1.0-key)*(0.82-surface.y*0.44);
			}
		}
		if (rock == 1 || rock == 3) {
			// Approximate backlit transmission on ice and leaves. Thickness
			// follows the mineral texture, keeping dense inclusions opaque.
			vec3 n = normalize(world_normal);
			vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
			float back = max(0.0,dot(-n,illumination.xyz));
			float grazing = 1.0-clamp(abs(dot(n,eye)),0.0,1.0);
			vec3 absorption = rock == 1 ? vec3(2.4,0.54,0.24) : vec3(1.6,0.42,2.4);
			vec3 attenuation = exp(-absorption*(1.15-clamp(cavities,0.0,1.0)));
			body += attenuation*(0.16+0.38*grazing)*back*illumination.w;
		}
		if (rock == 2 && !outlands) {
			body += vec3(1.0,0.12,0.009)*smoothstep(0.18,0.71,stone.r-stone.g);
		}
	}
	if (outlands && rock==4 && COLOR.a>0.28 && COLOR.a<0.36) {
		vec4 leaf = texture(facade,UV);
		if (leaf.a<0.42) { discard; }
		vec3 n = normalize(world_normal);
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
		float rim = 1.0-abs(dot(eye,n));
		float transmit = max(dot(-illumination.xyz,eye),0.0);
		body = leaf.rgb * (0.54+0.63*abs(n.y)+0.22*sin(world_pos.y*0.47)) + vec3(0.018,0.006,0.002);
		body += vec3(1.0,0.37,0.038)*transmit*transmit*(0.45+0.74*rim)*illumination.w;
	}
	if (!city) { body += vec3(0.03, 0.027, 0.034) * step(0.75, COLOR.a); }
	vec3 sky_fill = mix(vec3(0.23,0.36,0.65),vec3(1.0),illumination.w);
	vec3 direct = mix(sky_fill,sun_color,0.34+0.31*max(0.0,dot(world_normal,illumination.xyz)));
	vec3 glow = body * (city && COLOR.a > 0.75 ? 0.47 : 0.0);
	body = (body-glow)*(direct*(1.0-0.18*front)+0.48*flash) + glow;
	if (outlands && rock == 2 && COLOR.a > 0.75) {
		body += vec3(1.0,0.102,0.003)*smoothstep(0.014,0.24,heat)*(1.36-0.52*illumination.w);
	}
	vec3 result = mix(COLOR.rgb * 1.58, body, step(0.25, COLOR.a));
	ALBEDO = mix(result, atmosphere, (outlands && rock>=4 ? 0.15 : 0.33) * distance_fade);
}
