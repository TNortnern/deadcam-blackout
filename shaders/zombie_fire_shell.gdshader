shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;

// Body-hugging fire shell for burning zombies (Forward+ & WebGL2 Compatibility).
//
// ZombieAI sets one instance of this as the `next_pass` of every body surface (skin, clothing, kit-free) while the body
// burns, so the flames are the zombie's own skinned silhouette pushed out along its normals: legs, torso, arms and head
// all burn in flames that follow every limb, every animation frame and the ragdoll, instead of a handful of flat cards
// floating over a grey body. Turbulence is advected upward in body space (stretched into rising tongues), cut into
// ragged sheets by a threshold that opens with `burn`, and coloured with the shared calibrated blackbody ramp. Grazing
// (silhouette) angles burn densest, so the outline wears a licking fringe while the faces turned to the camera show the
// charring body through the gaps. A few larger rising plume cards (zombie_ai.gd) leap above the shoulders and head.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float burn : hint_range(0.0, 1.0) = 0.0;   // live burn strength (0 = invisible)
uniform float thickness = 0.034;                    // metres of normal push at full burn
uniform float seed = 0.0;
uniform float intensity : hint_range(0.0, 3.0) = 1.0;

#include "res://shaders/fire_ramp.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float SHELL_GAIN = 0.66;
const float SHELL_OCC = 0.56;
const float SHELL_SMOKE = 0.42;
#else
const float SHELL_GAIN = 0.56;
const float SHELL_OCC = 0.62;
const float SHELL_SMOKE = 0.48;
#endif

varying vec3 v_body;   // metres, body space
varying float v_lick;  // 0..1 how far this vertex was pushed (flame tongue depth)
varying vec3 v_bn;     // body-space normal: picks the projection, so the pattern never swims with the camera

void vertex() {
	float msc = max(length(MODEL_MATRIX[0].xyz), 1e-4);
	vec3 bp = VERTEX * msc;
	v_body = bp;
	v_bn = NORMAL;
	float t = TIME;
	// Slow rising lumps make the shell breathe and lick instead of sitting at a constant offset
	float n = texture(noise_tex, vec2(bp.x * 0.42 + bp.z * 0.31 + seed, bp.y * 0.55 - t * 0.62)).r;
	float n2 = texture(noise_tex, vec2(bp.z * 0.9 - bp.x * 0.7 - seed * 1.3, bp.y * 1.1 - t * 1.05)).g;
	float lick = clamp(n * 0.65 + n2 * 0.35, 0.0, 1.0);
	v_lick = lick;
	float b = clamp(burn, 0.0, 1.0);
	// Push out along the normal (in metres), and drag the push up: flames are carried by the rising air
	vec3 push = NORMAL * thickness * b * (0.45 + 1.25 * lick);
	push.y += thickness * b * 1.6 * lick * lick * (0.35 + 0.65 * clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0));
	VERTEX += push / msc;
}

void fragment() {
	float b = clamp(burn, 0.0, 1.0);
	if (b < 0.004) {
		discard;
	}
	vec3 p = v_body;
	float t = TIME;
	// Two decorrelated planar projections of body space (front/side) blended by the normal, each a rising field
	// stretched vertically into tongues, with a curl-ish warp from a third, slower layer
	vec3 an = abs(v_bn);
	float wx = an.x / max(an.x + an.z + 0.0001, 0.0001);
	float hx = mix(p.x, p.z, wx);
	vec2 warp = vec2(texture(noise_tex, vec2(hx * 0.6 + seed, p.y * 0.5 - t * 0.35)).g - 0.5, 0.0) * 0.9;
	vec2 q1 = vec2(hx * 2.3 + seed * 0.7, p.y * 1.25 - t * 1.85) + warp;
	vec2 q2 = vec2(hx * 4.6 - seed * 1.9, p.y * 2.6 - t * 3.20) + warp * 1.6;
	vec2 q3 = vec2(hx * 9.0 + seed * 2.3, p.y * 5.4 - t * 5.10);
	float n1 = texture(noise_tex, q1 * 0.125).r;
	float n2 = texture(noise_tex, q2 * 0.125).g;
	float n3 = texture(noise_tex, q3 * 0.125).a;
	float f = n1 * 0.56 + n2 * 0.29 + n3 * 0.15;
	f = clamp((f - 0.5) * 2.1 + 0.5, 0.0, 1.0);

	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	// Soft per-pixel breakup of the fresnel term: on low-poly limbs (and WebGL2's coarser interpolation) the raw term
	// stepped from triangle to triangle into flat facets; a little rising noise dissolves the steps across the edges
	float jit = texture(noise_tex, vec2(hx * 5.3 + seed * 1.7, p.y * 5.1 - t * 0.45) * 0.5).r - 0.5;
	ndv = clamp(ndv + jit * 0.14, 0.0, 1.0);
	// Fresnel edge mask: the flames live on the silhouette (limbs, shoulders, flanks seen edge-on) and thin out over the
	// faces turned to the camera, where the charred body shows through dark turbulent smoke instead of a uniform glowing
	// sheet (the old flat-alpha shell read as an orange mannequin)
	float edge = smoothstep(0.0, 1.0, pow(1.0 - ndv, 1.65));
	// Large slow cells cut dark gaps through the fire: burning flesh never burns as one continuous film
	float cell = texture(noise_tex, vec2(hx * 0.85 - seed * 0.6, p.y * 0.62 - t * 0.55) * 0.5).b;
	float gap = smoothstep(0.36, 0.52, cell + edge * 0.10);
	// Discrete rising tongues: slowly wandering vertical columns of flame with wide charred gaps between them. Front
	// faces keep only the strongest few columns (coverage <= ~0.12), the silhouette many more. Inside a column the
	// threshold climbs toward its rim, so every tongue is widest at its root and pinches to a point as it rises.
	float colv = texture(noise_tex, vec2(hx * 4.2 + seed * 0.37, p.y * 0.55 - t * 0.30) * 0.5).r;
	float col_thr = mix(0.535, 0.45, edge);
	float core = clamp((colv - col_thr) / 0.17, 0.0, 1.0);
	// The threshold opens with the burn; the silhouette opens far wider than the front faces
	float thr = mix(0.86, 0.50, b) - edge * 0.22 + (1.0 - edge) * 0.10 - v_lick * 0.06 + (1.0 - core) * 0.24;
	float aa = max(fwidth(f) * 0.9, 0.02);
	float sheet = smoothstep(thr - aa, thr + aa + 0.08, f) * gap * smoothstep(0.0, 0.30, core);
	// Separate rising tongues along the silhouette (a continuous glowing band there read as an outline, not fire)
	float tongue = texture(noise_tex, vec2(hx * 3.1 + seed * 2.1, p.y * 0.85 - t * 1.7) * 0.5).g;
	sheet *= mix(1.0, smoothstep(0.38, 0.60, tongue + v_lick * 0.25), edge);
	// Fine shredded fringe at the tongue edges (razor detail up close, never a soft blob)
	sheet *= smoothstep(0.18, 0.42, n3 + (f - thr) * 1.6);
	// Front-facing charring smoke: a dark, slowly rolling soot film where the flames are thin
	float smoke_n = texture(noise_tex, vec2(hx * 1.4 + seed * 1.7, p.y * 0.9 - t * 0.42) * 0.25).r;
	float smoke = (1.0 - edge) * smoothstep(0.30, 0.70, smoke_n) * smoothstep(0.08, 0.45, b) * (1.0 - sheet) * SHELL_SMOKE;
	if (sheet < 0.01 && smoke < 0.01) {
		discard;
	}
	float heat = clamp((f - thr) * 1.55 + 0.16 + 0.20 * edge * b, 0.0, 1.0);
	// Cooler crimson tips where the flames lift off (high v_lick)
	heat -= v_lick * 0.12;
	// Front faces stay in the orange-red end of the ramp; the silhouette tongues may reach gold (a full-body gold sheet
	// read as molten metal, not burning flesh)
	vec3 col = fire_blackbody(clamp(heat, 0.0, mix(0.58, 0.70, edge))) * intensity * SHELL_GAIN;
	float a = sheet * mix(0.45, 1.0, edge) * smoothstep(0.0, 0.25, b);
	vec3 soot = vec3(0.016, 0.011, 0.008);
	ALBEDO = col * a + soot * smoke;
	ALPHA = clamp(a * SHELL_OCC * smoothstep(0.05, 0.5, heat) + smoke, 0.0, 1.0);
}
