shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// Continuous liquid-napalm flamethrower stream (Forward+ & WebGL2 Compatibility).
//
// Ribbon mode (card_mode = 0): PlayerBodycam's persistent crossed-ribbon mesh, three longitudinal planes (0 / 60 / 120
// deg around the stream tangent, plane 0 turned toward the camera) that follow the live gravity-sagging spline from
// the nozzle to the impact point. UV.x runs 0 at the nozzle -> 1 at the stream tip, UV.y 0..1 across the plane,
// COLOR.r = plane id / 2.
// Card mode (card_mode = 1): camera-facing cross-section cards (a MultiMesh) seated on the same spine. Crossed planes
// collapse to thin lines when the stream is seen down its own axis (first person); the cards carry the body of the
// stream there and are faded out by the CPU as the view turns side-on. INSTANCE_CUSTOM = (u, view weight, seed, -).
//
// The image is a 32-frame flipbook (4 x 8 cells, 256 x 128 px each) cut from a high-speed plate of a real horizontal
// napalm jet on black: nozzle core at cell u = 0, rolling flame tip at u = 1. Neighbouring frames are cross-blended so
// it plays like continuous video. Its luminance drives a per-renderer calibrated heat ramp (the plate's own peach
// tint never reaches the screen), so the stream reads white-hot -> gold -> orange -> deep amber-red on both renderers.
// Premultiplied alpha: the black plate background is exactly zero, so no card edge or dark box can ever appear.

uniform sampler2D jet_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float frame_fps : hint_range(4.0, 60.0) = 26.0;
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
uniform float stream_alpha : hint_range(0.0, 1.0) = 1.0;
// Fraction of the full jet image laid on the drawn length (grows from 0 while the fuel front is still in flight)
uniform float tex_reach : hint_range(0.0, 1.0) = 1.0;
// Released trigger: the tail end detaches from the nozzle (0 = attached)
uniform float tail_cut : hint_range(0.0, 1.0) = 0.0;
uniform float stream_len = 8.0; // drawn length in metres: keeps the flowing detail world-sized
uniform float seed = 0.0;
uniform float card_mode : hint_range(0.0, 1.0) = 0.0;
// Ribbon width curve (PlayerBodycam RIB_W0 / RIB_W_FALL, w_far = far_w * RIB_W1K, w_bloom = splash flare). The ribbon
// tapers 8x from the splash to the nozzle. Plain per-triangle (affine) UV interpolation bends every straight line of
// the plate at each quad's diagonal on such a taper, which drew a white saw-tooth down the length of the stream from
// the side. The vertex stage multiplies the UV by the local width and the fragment stage divides it back out, i.e.
// the UVs are interpolated projectively across each trapezoid: continuous across the diagonal and across segments.
uniform float w_tail_s = 0.0;
uniform float w_head_s = 8.0;
uniform float w_far = 1.2;
uniform float w_bloom = 0.0;
// 1 while the trigger is held: the pressurised liquid-fuel core (white-gold rod through the first ~38 % of the jet)
uniform float fuel_core : hint_range(0.0, 1.0) = 0.0;

#include "res://shaders/fire_ramp.gdshaderinc"

// Combined premultiplied density of the three planes + up to 16 cross-section cards, calibrated per renderer on the
// end-on, side-on and close-wall views. Forward+ (AgX + auto exposure) bleached the stacked nozzle core to a white
// blob: it runs a cooler heat scale, a thinner white core and lower layer gains, so the jet keeps its gold / orange
// structure. Compatibility clips later but flattens mid-tones into an even amber disc: it keeps the hotter scale and
// gets its structure from a deeper heat falloff toward the edge of each layer.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float RIB_GAIN = 0.94;
const float CARD_GAIN = 0.76;
const float CORE_MIX = 0.86;
const float HEAT_NEAR = 1.20;
const float HEAT_FAR = 0.84;
const float EDGE_COOL = 0.24;
const float HEAT_CONTRAST = 1.75; // stretch the heat about mid-orange: hot gold tongues over deep red folds
const float OCC_BOOST = 0.14;
const float FUEL_MIX = 0.92;
const float FUEL_BOOST = 0.55;
const float LIP_MIX = 0.34;
#define CORE_COL FIRE_CORE_WHITE
const vec3 FUEL_COL = vec3(1.0, 0.86, 0.58);
#else
// Forward+ (AgX): the cyan lip over the white core and a pale fuel rod read white-lavender. A rich incandescent
// white-gold instead: a warmer core, a gold-leaning rod and only a trace of the lip.
const float LIP_MIX = 0.10;
const vec3 CORE_COL = vec3(4.20, 3.05, 1.55);
const vec3 FUEL_COL = vec3(1.0, 0.79, 0.44);
const float FUEL_MIX = 0.80;
const float FUEL_BOOST = 1.35;
const float HEAT_CONTRAST = 1.0;
const float OCC_BOOST = 0.0;
const float RIB_GAIN = 0.46;
const float CARD_GAIN = 0.34;
const float CORE_MIX = 0.50;
const float HEAT_NEAR = 1.02;
const float HEAT_FAR = 0.82;
const float EDGE_COOL = 0.16;
#endif

varying float v_plane;
varying vec4 v_card;
varying vec3 v_uvq;

void vertex() {
	v_plane = COLOR.r * 2.0;
	v_card = vec4(0.0);
	float rib_s = mix(w_tail_s, w_head_s, UV.x);
	float rib_w = mix(0.15, w_far, 1.0 - exp(-rib_s / 3.0)) * (1.0 + w_bloom * smoothstep(0.62, 1.0, UV.x));
	v_uvq = vec3(UV * rib_w, rib_w);
	if (card_mode > 0.5) {
		v_card = INSTANCE_CUSTOM;
		float sc = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * sc, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * sc, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * sc, 0.0),
			MODEL_MATRIX[3]);
	}
}

vec3 jet_frame(float f, vec2 cuv) {
	f = mod(f, 32.0);
	vec2 cell = vec2(mod(f, 4.0), floor(f * 0.25));
	return texture(jet_tex, (cell + cuv) * vec2(0.25, 0.125)).rgb;
}

void fragment() {
	float t = TIME;
	float u;
	float across;
	float u_jit = 0.0;
	float shape;
	float plane;
	float card_w = 1.0;
	vec2 nuv;
	if (card_mode > 0.5) {
		u = v_card.x;
		card_w = v_card.y;
		plane = 3.0 + floor(v_card.z * 7.0);
		vec2 q = UV * 2.0 - 1.0;
		float ang = v_card.z * 6.2832 + t * (fract(v_card.z * 3.7) > 0.5 ? 0.9 : -0.9);
		q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
		across = q.y * 0.5;
		u_jit = q.x * 0.06;
		nuv = q * 0.55 + vec2(v_card.z * 13.1 - t * 0.9, t * 0.35);
		vec4 nzc = texture(noise_tex, nuv);
		// Billowing round cross-section, eroded into ragged rolling lobes
		float r = length(q) + (nzc.r - 0.5) * 0.55;
		shape = (1.0 - smoothstep(0.10, 0.98, r)) * 0.80;
	} else {
		vec2 ruv = v_uvq.xy / max(v_uvq.z, 1e-4);
		u = ruv.x;
		plane = floor(v_plane + 0.5);
		across = ruv.y - 0.5;
		nuv = vec2(u * stream_len * 0.42 - t * 2.6 + plane * 0.37 + seed, ruv.y * 0.9 + plane * 0.29);
		shape = 1.0;
	}
	float tu = u * tex_reach; // position along the jet image

	// Flowing fine turbulence advected down the stream (world-sized, decorrelated per plane / card)
	vec4 nz = texture(noise_tex, nuv);
	vec4 nz2 = texture(noise_tex, nuv * vec2(2.3, 2.1) + vec2(-t * 1.7, 0.53));

	// Across the stream the plate's jet is gathered toward its centre line: the tight nozzle core fills the narrow
	// shroud end, the wide rolling flame body fills the billowing far end
	float ac = across + (nz.r - 0.5) * 0.10 * smoothstep(0.05, 0.5, u);
	float gather = mix(0.16, 0.40, smoothstep(0.0, 0.70, tu));
	float centre = mix(0.515, 0.55, smoothstep(0.0, 0.4, tu));
	vec2 cuv = vec2(clamp(tu + u_jit + (nz2.g - 0.5) * 0.012, 0.004, 0.996), clamp(centre + ac * gather * 2.0, 0.02, 0.98));

	float ff = t * frame_fps + seed * 7.13 + plane * 10.7;
	float fa = floor(ff);
	vec3 tex = mix(jet_frame(fa, cuv), jet_frame(fa + 1.0, cuv), smoothstep(0.0, 1.0, fract(ff)));
	float lum = max(tex.r, max(tex.g, tex.b));
	lum *= 0.84 + 0.34 * nz.b;
	// Burning sheath round the young jet: the fuel rod is wrapped in a ragged gold envelope well before it billows,
	// so the stream reads as a widening cone (not a thin wire) when seen from behind the nozzle
	float sheath = (1.0 - smoothstep(0.10, 0.95, abs(across) * 2.0 + (nz.g - 0.5) * 0.40)) * smoothstep(0.015, 0.08, u);
	lum = max(lum, sheath * (0.34 + 0.40 * nz2.b) * (1.0 - smoothstep(0.30, 0.62, tu)));
	float rope = 0.0;
	float fuel = 0.0;
	if (card_mode < 0.5) {
		// Pressurised fuel core: a narrow blazing rope down the centre line of every plane, unbroken from the nozzle
		// into the far flame front (u 0 -> ~0.9). Its absolute half-width grows from ~3.5 cm at the shroud to ~11 cm
		// downrange (the planes themselves flare ~9x wider), so in first person it reads as one tapering, sagging jet
		// crossing the frame from the wand to the aim point even with nothing to splash against.
		float rib_w = max(v_uvq.z, 0.05);
		float half_w = mix(0.035, 0.11, smoothstep(0.0, 0.85, u)) / rib_w;
		float wob = (nz.r - 0.5) * 0.05 * smoothstep(0.1, 0.6, u);
		float d_core = abs(across + wob);
		rope = (1.0 - smoothstep(half_w * 0.35, half_w, d_core)) * smoothstep(0.0, 0.012, u) * (1.0 - smoothstep(0.62, 0.95, u + (nz2.g - 0.5) * 0.12));
		// Dense fuel boils at the rope surface: brighter knots streaming downrange, never gaps
		rope *= 0.80 + 0.20 * nz2.b;
		lum = max(lum, rope * mix(0.92, 0.70, smoothstep(0.2, 0.9, u)));
		// Pressurised liquid fuel: an intense narrow white-gold rod inside the rope through the first ~38 % of the jet
		// (1.2 cm at the nozzle, ~2.6 cm where it starts to break up), so spraying reads as burning napalm forced out
		// of the wand under pressure, not as a flame cloud
		if (fuel_core > 0.001) {
			float fw = mix(0.012, 0.026, smoothstep(0.0, 0.38, u)) / rib_w;
			fuel = (1.0 - smoothstep(fw * 0.40, fw, d_core)) * (1.0 - smoothstep(0.22, 0.38, u + (nz2.g - 0.5) * 0.06))
					* smoothstep(0.0, 0.006, u) * fuel_core * (0.86 + 0.14 * nz2.b);
			lum = max(lum, fuel);
		}
	}
	if (card_mode > 0.5) {
		// The cross-section is the dense body of the jet: never let a dark gap of the plate punch a hole in it
		lum = max(lum, shape * (0.16 + 0.22 * nz.g) * smoothstep(0.15, 0.45, tu));
		// Pressurised fuel rod down the middle of the young jet: seen from behind the nozzle the overlapping cards
		// string these gold centres into one continuous bright rope from the shroud out into the billow, so the
		// first-person stream reads as a jet crossing the frame, not as haze in front of the splash
		float rod = (1.0 - smoothstep(0.0, 0.50, length(UV * 2.0 - 1.0))) * (1.0 - smoothstep(0.30, 0.78, tu));
		lum = max(lum, rod * (0.62 + 0.30 * nz2.b));
	}

	// Heat cools down the stream: incandescent white-gold at the nozzle, blazing gold mid-stream, fiery amber-red rolling tip
	float cool = smoothstep(0.14, 1.0, tu);
	float T = lum * mix(HEAT_NEAR, HEAT_FAR, cool) + (nz2.r - 0.5) * 0.10;
	// Each layer cools toward its own rim: stacked layers keep a hot heart inside darker rolling edges
	float rim_d = (card_mode > 0.5) ? length(UV * 2.0 - 1.0) : abs(across) * 2.0;
	T -= EDGE_COOL * smoothstep(0.25, 0.95, rim_d + (nz.b - 0.5) * 0.3);
	T = clamp((T - 0.44) * HEAT_CONTRAST + 0.44, 0.0, 1.0);
	vec3 col = fire_blackbody(T);

	// White-hot pressurised core leaving the nozzle with an electric-cyan outer lip: the first ~1.1 m of the jet in
	// world space (it used to be the first quarter of the drawn length, i.e. almost 3 m of a full stream)
	float core_zone = (1.0 - smoothstep(0.08, 0.26, tu)) * (1.0 - smoothstep(0.35, 1.15, u * stream_len));
	float core = core_zone * smoothstep(0.36, 0.82, lum);
	col = mix(col, CORE_COL, core * CORE_MIX);
	float lip = core_zone * smoothstep(0.10, 0.28, abs(across)) * (1.0 - smoothstep(0.28, 0.46, abs(across)));
	// (no cyan on the fuel rope itself: blue over white-gold bleaches to lavender under the filmic transform)
	col = mix(col, FIRE_CYAN_LIP, lip * smoothstep(0.08, 0.38, lum) * LIP_MIX * (1.0 - rope));
	col = mix(col, FUEL_COL, fuel * FUEL_MIX);

	float a = max(smoothstep(0.030, 0.26, lum) * shape * card_w, fuel * 0.96);
	// Soft feathered edges across the planes, organic (noise-eroded) rather than straight
	if (card_mode < 0.5) {
		a *= 1.0 - smoothstep(0.72 - 0.20 * nz.g, 1.0, abs(across) * 2.0);
	}
	// The flame front / impact tip fades out cleanly
	a *= 1.0 - smoothstep(0.84 - 0.10 * nz2.b, 1.0, u);
	if (tail_cut > 0.001) {
		// Released trigger: the detached tail burns away from the nozzle end first (long ragged fade)
		a *= smoothstep(tail_cut, tail_cut + 0.18, u + (nz.g - 0.5) * 0.12);
	} else {
		// Held trigger: the jet is seated on the nozzle. It grows in over the first 7 cm of world space (not a share
		// of its length: 18 % of a full 11 m stream was a 2 m gap between the blue pilot and the flame).
		a *= smoothstep(0.0, 0.07 / max(stream_len, 0.3), u);
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// With the heat stretched for contrast, the cold folds of a layer must thin out instead of stacking into a dark
	// occluding shell around the jet (it read as a black halo when the stream was seen from behind the nozzle)
	a *= smoothstep(0.02, 0.24, T);
#endif
	a *= stream_alpha;

	// Subtle optical bloom halo on WebGL2 (calibrated so stacked cross-section cards keep crisp fiery contrast!)
	float halo_env = (card_mode > 0.5)
		? (1.0 - smoothstep(0.18, 0.98, length(UV * 2.0 - 1.0))) * card_w
		: (1.0 - smoothstep(0.12, 0.98, abs(across) * 2.0)) * smoothstep(0.0, 0.04, u) * (1.0 - smoothstep(0.82, 1.0, u));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float halo_k = (card_mode > 0.5) ? 0.055 : 0.095;
#else
	float halo_k = 0.012;
#endif
	vec3 halo_rgb = vec3(1.0, 0.32, 0.03) * halo_env * halo_env * halo_k * stream_alpha * (0.75 + 0.25 * nz.b);

	if (a < 0.006 && max(halo_rgb.r, halo_rgb.g) < 0.006) {
		discard;
	}
	// Energy-conserving premultiplied stacking: converged brightness stays rich golden-orange -> crimson tongues
	// with a blinding white-hot nozzle core instead of blowing out to featureless white mist when 16 cards align!
	vec3 rgb = col * intensity * (card_mode > 0.5 ? CARD_GAIN : RIB_GAIN) * (1.0 + FUEL_BOOST * fuel);
	ALBEDO = rgb * a + halo_rgb;
	float occ_lo = ((card_mode > 0.5) ? 0.48 : 0.56) + OCC_BOOST;
	float occ_hi = min(((card_mode > 0.5) ? 0.84 : 0.92) + OCC_BOOST * 0.5, 0.97);
	ALPHA = a * mix(occ_lo, occ_hi, smoothstep(0.28, 0.82, lum));
}
