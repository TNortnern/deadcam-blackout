shader_type spatial;
render_mode cull_disabled;

// Torn neck / limb wound: an irregular ragged rim of muscle, clot and stray fascia. Value noise in object space
// (no periodic sin ruffles or stripes) so the collar never reads as a pleated ring.
varying vec3 tissue;

float h31(vec3 p) { p = fract(p * vec3(127.1, 311.7, 74.7)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float vn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), u.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), u.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void vertex() {
	tissue = VERTEX;
	vec3 d = normalize(VERTEX + vec3(0.0001));
	float torn = vn3(d * 2.6 + 3.1) * 0.65 + vn3(d * 6.3 - 1.7) * 0.35;
	// Ragged rim: lumps and hanging flaps that vary irregularly around the wound
	VERTEX.xz *= 0.86 + 0.32 * torn;
	float flap = smoothstep(0.55, 0.85, vn3(d * 3.4 + 7.0));
	VERTEX.y -= flap * (1.0 - abs(VERTEX.y)) * 0.70;
	VERTEX.y += (torn - 0.5) * 0.45 * (0.6 + VERTEX.y);
}

void fragment() {
	vec3 q = tissue * 3.0;
	float fib = vn3(q * vec3(5.0, 1.4, 5.0)) * 0.6 + vn3(q * 11.0) * 0.4;
	float clot = smoothstep(0.52, 0.78, vn3(q * 2.2 + 11.0));
	float fascia = smoothstep(0.80, 0.93, vn3(q * 6.5 - 4.0));
	vec3 muscle = mix(vec3(0.085, 0.006, 0.008), vec3(0.20, 0.018, 0.020), fib);
	vec3 col = mix(muscle, vec3(0.035, 0.003, 0.005), clot * 0.85);
	col = mix(col, vec3(0.30, 0.12, 0.095), fascia * 0.7);
	// Pooled wet blood catches the light in irregular patches
	float wet = smoothstep(0.45, 0.80, vn3(q * 3.3 + vec3(0.0, TIME * 0.12, 0.0)));
	ALBEDO = col;
	ROUGHNESS = mix(0.52, 0.20, wet);
	SPECULAR = 0.5;
}
