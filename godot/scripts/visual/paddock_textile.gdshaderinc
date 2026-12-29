// The same cloth response is used on the live pilot and the batched crew.
// The atlas is sampled in object space so the nap follows the moving sleeve.
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;

void surface_finish(inout vec3 base, inout float rough, inout float metal,
		inout vec3 normal, vec3 view_dir, vec3 view_pos, vec2 cut_uv, float finish_id) {
	vec3 fibre = texture(weave,cut_uv*vec2(0.86,0.65)).rgb;
	float dirt = dot(fibre,vec3(0.28,0.60,0.12));
	float seam = dot(cut_uv,vec2(0.15,1.0));
	float fade = 1.0-smoothstep(0.0014,0.0063,fwidth(seam));
	float twill = sin(982.0*seam)*fade;
	float ridge = sin(363.0*seam)*(1.0-smoothstep(0.004,0.012,fwidth(seam)));
	float grazing = 1.0-clamp(dot(normal,view_dir),0.0,1.0);
	float edge = smoothstep(0.05,0.24,length(fwidth(normal)));
	float wear = clamp(0.72*dirt+0.46*edge,0.0,1.0);
	bool textile = finish_id==0.0 || finish_id==8.0;
	if (textile) {
		float rib = finish_id==8.0 ? 0.066 : 0.022;
		base *= 0.78+0.26*dirt+rib*ridge+0.045*twill;
		base += vec3(0.052,0.061,0.067)*grazing*grazing*(0.62+dirt);
		rough = clamp(0.88-0.17*dirt+0.046*twill,0.64,0.96);
		metal = 0.0;
	} else if (finish_id==3.0) {
		metal = 0.71;
		rough = 0.44-0.21*wear;
		base *= 0.76+0.38*wear+0.03*twill;
	} else if (finish_id==2.0) {
		metal = 0.0;
		rough = 0.77-0.29*wear;
		base = mix(base,vec3(0.19,0.17,0.14),wear*0.15);
	} else {
		rough = 0.60-0.24*wear;
		base *= 0.79+0.22*dirt;
	}
	// Screen derivatives recover the tangent direction even on meshes with
	// discrete material UVs. Suppress the small relief at a grazing angle.
	vec3 across = dFdx(view_pos)*dFdx(seam)+dFdy(view_pos)*dFdy(seam);
	float length_sq = max(1e-16,dot(across,across));
	float bump = textile ? 0.073*ridge+0.052*twill : 0.013*twill;
	normal = normalize(normal + bump*across*inversesqrt(length_sq)*(1.0-grazing));
}
