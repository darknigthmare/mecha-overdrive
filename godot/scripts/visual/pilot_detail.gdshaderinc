// Complementary, stable screen-door masks on opaque materials. No alpha
// sorting, transparent depth pass or per-instance uniforms on Compatibility.
uniform float detail = 1.0;
float screen_threshold(vec2 pixel) {
	return fract(52.982 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}
