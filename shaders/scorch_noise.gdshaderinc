// Adjacent cells share exactly the same corner values on GLSL ES and desktop.
// Wrap before mixing and convert only the upper 24 bits to a float.
float scorch_corner(ivec2 cell) {
	uvec2 ij = uvec2(cell & ivec2(1023));
	uint v = ij.x * 0x9e3779b9u + ij.y * 0x85ebca6bu;
	v ^= v >> 16u;
	v *= 0x7feb352du;
	v ^= v >> 15u;
	v *= 0x846ca68bu;
	return float((v ^ (v >> 16u)) >> 8u) / 16777216.0;
}

float h21(vec2 p) {
	return scorch_corner(ivec2(floor(p)));
}

float vn(vec2 p) {
	ivec2 cell = ivec2(floor(p));
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float lower = mix(scorch_corner(cell), scorch_corner(cell + ivec2(1, 0)), u.x);
	float upper = mix(scorch_corner(cell + ivec2(0, 1)), scorch_corner(cell + ivec2(1, 1)), u.x);
	return mix(lower, upper, u.y);
}
