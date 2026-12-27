// Two opposing wide plates, with 8% overlap at both edges. The sky and
// reflective surfaces must use exactly the same projection and seams.
uniform sampler2D west_plate : source_color, filter_linear_mipmap, repeat_disable;
uniform float bearing = 0.62;

vec3 hemicycle(sampler2D primary, vec3 ray, float horizon_height, float lod) {
	float longitude = fract(atan(ray.x,-ray.z) / TAU + 0.5*bearing);
	float east = fract(longitude+0.25)-0.25;
	float west = fract(longitude-0.25)-0.25;
	float t = 1.0-smoothstep(0.21,0.29,abs(east-0.25));
	float latitude = asin(clamp(ray.y,-1.0,1.0));
	float v = clamp(horizon_height - 0.815 * latitude,0.008,0.995);
	vec2 a = vec2(clamp((east+0.04)/0.58,0.001,0.999),v);
	vec2 b = vec2(clamp((west+0.04)/0.58,0.001,0.999),v);
	vec3 left = textureLod(primary,a,lod).rgb;
	vec3 right = textureLod(west_plate,b,lod).rgb;
	return mix(right,left,t);
}
