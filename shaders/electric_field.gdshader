// Shock grenade ground corona: an organic ionised plasma field crawling across the floor around the canister.
// Feathered radial haze (no hard disc border), a white-cyan hot core, and jagged branching lightning tendrils
// that re-strike at an AC flicker rate. `impact_ring` 0..1 sweeps the initial EMP shockwave ring outward.
// Plain GLSL ES 3.0 with constant loop bounds: compiles on Forward+ and gl_compatibility (WebGL2).
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, shadows_disabled, cull_disabled, fog_disabled;

uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float pulse_strength : hint_range(0.0, 3.0) = 1.0;
uniform float seed = 0.0;
uniform float impact_ring : hint_range(0.0, 1.0) = 1.0;
uniform float ac_hz = 28.0;
uniform vec3 core_color : source_color = vec3(0.92, 0.98, 1.0);
uniform vec3 arc_color : source_color = vec3(0.36, 0.86, 1.0);
uniform vec3 deep_color : source_color = vec3(0.10, 0.30, 1.0);
// Wall clipping: free floor distance in 16 directions (atan2(z, x) = TAU * k / 16), in units of the plane's
// half size. Set from code by raycasts at spawn so the corona never bleeds through walls into the next room.
uniform float clip_on = 0.0;
uniform float clip_r[16];
// On the snowfield the subdivided sheet is displaced onto the exact GPU snow surface (see snow_height.gdshaderinc)
uniform float snow_conform = 0.0;
uniform float conform_lift = 0.07;

#include "res://shaders/snow_height.gdshaderinc"

const float TAU_F = 6.28318530718;

void vertex() {
	if (snow_conform > 0.5) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += snow_height_fast(wp.xz) + conform_lift - wp.y;
	}
}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const int TENDRILS = 4;
#else
const int TENDRILS = 7;
#endif

float h11(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}

float h21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Piecewise-linear noise: sharp kinks read as lightning, not as smooth wobbles
float jag(float x, float s) {
	float i = floor(x);
	float f = fract(x);
	return mix(h11(i + s), h11(i + 1.0 + s), f) * 2.0 - 1.0;
}

float wrap_angle(float a) {
	return mod(a + 3.14159265, TAU_F) - 3.14159265;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = TIME;
	// AC strike frame: the whole tendril pattern re-strikes ac_hz times a second (crackling, never smooth)
	float frame = floor(t * ac_hz);
	float frame2 = floor(t * ac_hz * 0.5);

	// Organic feather: noise-warped radius so the field never shows a circle edge
	float edge_n = vnoise(p * 3.1 + seed) * 0.6 + vnoise(p * 7.3 - seed * 1.3 + t * 0.35) * 0.4;
	float feather = 1.0 - smoothstep(0.50, 0.92, r + (edge_n - 0.5) * 0.16);
	if (clip_on > 0.5) {
		float fa = mod(ang + TAU_F, TAU_F) / TAU_F * 16.0;
		int i0 = int(floor(fa)) % 16;
		int i1 = (i0 + 1) % 16;
		// Interpolate 1/d: exact for a straight wall between two samples (d = D / cos), so the cut stays straight
		float inv = mix(1.0 / max(clip_r[i0], 0.01), 1.0 / max(clip_r[i1], 0.01), fract(fa));
		float lim = 1.0 / max(inv, 0.01);
		feather *= 1.0 - smoothstep(lim - 0.035, lim, r);
	}

	// Ionised haze: slow-drifting turbulent blue glow concentrated toward the centre
	// Patchy ionisation, not a uniform glow: contrasty drifting noise, falling off quickly from the canister
	float haze_n = vnoise(p * 4.0 + vec2(t * 0.45, -t * 0.31) + seed) * 0.65 + vnoise(p * 9.0 - vec2(t * 0.8, t * 0.6)) * 0.35;
	haze_n = smoothstep(0.35, 0.95, haze_n);
	float haze = (exp(-r * 4.2) * 0.30 + exp(-r * 9.0) * 0.25) * (0.25 + 0.75 * haze_n);

	// Hot core around the canister base
	float core = exp(-r * r * 220.0) * 1.15 + exp(-r * 14.0) * 0.34;

	// Jagged radial lightning tendrils + forked branches
	float bolt_core = 0.0;
	float bolt_glow = 0.0;
	for (int i = 0; i < TENDRILS; i++) {
		float fi = float(i);
		float ks = seed * 3.7 + fi * 17.31;
		float strike = frame + fi * 0.37;
		// Each tendril only strikes on some AC frames
		float on = step(0.30, h11(floor(strike) + ks * 1.9));
		float base_a = (fi + h11(frame2 + ks) * 0.8) / float(TENDRILS) * TAU_F;
		float reach = mix(0.42, 0.90, h11(frame + ks + 5.3)) * clamp(pulse_strength, 0.35, 1.25);
		float jseed = frame + ks * 2.1;
		float lateral = (jag(r * 7.0, jseed) * 0.60 + jag(r * 19.0, jseed + 31.0) * 0.28 + jag(r * 47.0, jseed + 77.0) * 0.12) * 0.11 * smoothstep(0.0, 0.18, r);
		float curve_a = base_a + lateral / max(r, 0.035);
		float d = r * abs(wrap_angle(ang - curve_a));
		float taper = clamp(1.0 - r / max(reach, 0.05), 0.0, 1.0);
		taper = pow(taper, 0.65) * on;
		float w = mix(0.0075, 0.0035, r);
		bolt_core += exp(-(d * d) / (w * w)) * taper;
		bolt_glow += exp(-d / 0.045) * taper;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		// Forked secondary branch leaving the trunk partway out (Forward+ desktop)
		float r0 = mix(0.18, 0.48, h11(jseed + 9.1));
		float side = h11(jseed + 3.3) < 0.5 ? -1.0 : 1.0;
		float br_len = mix(0.12, 0.30, h11(jseed + 4.4));
		float br_in = step(r0, r) * (1.0 - smoothstep(r0 + br_len * 0.6, r0 + br_len, r));
		float lat_b = lateral + side * (r - r0) * 0.75 + jag(r * 31.0, jseed + 55.0) * 0.022;
		float curve_b = base_a + lat_b / max(r, 0.035);
		float db = r * abs(wrap_angle(ang - curve_b));
		float tb = br_in * on * step(0.35, h11(jseed + 12.7)) * (1.0 - (r - r0) / br_len) * 0.75;
		bolt_core += exp(-(db * db) / (w * w * 0.6)) * max(tb, 0.0);
		bolt_glow += exp(-db / 0.035) * max(tb, 0.0) * 0.7;
#endif
	}
	// 20-35 Hz AC flicker on overall brightness
	float ac = 0.72 + 0.28 * h11(frame + seed);
	float pulse = clamp(pulse_strength, 0.0, 3.0);

	// EMP shockwave ring sweeping out on detonation (fades as it travels)
	float ring_r = impact_ring * 0.95;
	float ring_w = mix(0.025, 0.09, impact_ring);
	float ring_x = (r - ring_r) / ring_w;
	float ring = exp(-ring_x * ring_x) * (1.0 - impact_ring) * step(0.001, 1.0 - impact_ring);
	ring *= smoothstep(0.30, 0.78, vnoise(vec2(ang * 8.0, t * 8.0) + seed));
	// Ring flash floods the inside briefly
	float flood = (1.0 - impact_ring) * (1.0 - smoothstep(0.0, ring_r + 0.05, r)) * 0.35;

	vec3 col = vec3(0.0);
	col += deep_color * haze * pulse;
	col += mix(arc_color, deep_color, smoothstep(0.2, 0.8, r)) * bolt_glow * 0.42 * ac * pulse;
	col += mix(core_color, arc_color, smoothstep(0.05, 0.6, r)) * bolt_core * 1.6 * ac * pulse;
	col += mix(core_color, arc_color, smoothstep(0.0, 0.12, r)) * core * (0.8 + 0.2 * ac) * pulse;
	col += mix(core_color, arc_color, 0.35) * ring * 0.78;
	col += arc_color * flood;

	col *= feather * clamp(fade_alpha, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = 1.0;
}
