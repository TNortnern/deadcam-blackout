shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

// Frag / explosive-bolt ground scar, lit so the flashlight reads it: a fused carbon core, radial soot
// rays thrown by the blast, a pale ash and dust halo, and shrapnel pitting scattered across the radius.
uniform float fade_alpha = 1.0;
uniform float seed = 0.0;
uniform float size_m = 3.8;
uniform float snow_conform = 0.0;
uniform float conform_lift = 0.06;
#include "res://shaders/snow_height.gdshaderinc"

void vertex() {
	if (snow_conform > 0.5) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += snow_height_fast(wp.xz) + conform_lift - wp.y;
	}
}

float h21(vec2 p) { p = fract(p * vec2(127.1, 311.7)); p += dot(p, p + 34.5); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), u.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 dir = p / max(r, 0.0001);
	float n = vn(p * 3.2 + seed) * 0.6 + vn(p * 8.0 - seed * 1.7) * 0.4;
	// Fused carbon at the seat of the blast, with a ragged edge
	float core = (1.0 - smoothstep(0.18, 0.40, r + (n - 0.5) * 0.24)) * (0.80 + 0.20 * vn(p * 22.0 + seed * 1.3));
	// Radial soot rays: angular noise on a domain-warped unit direction, broken into fibres along the radius and
	// tapering to points. The warp is a LOW-frequency position-space FBM (up to ~+-25 deg): every angular lookup bends
	// with the ground under it, so no ray or ash patch keeps a straight radial edge (the old +-0.19 rad warp left
	// straight pale wedges between the rays); kept low-frequency so the streaks bend instead of curling into hair.
	float fb = vn(p * 1.6 + seed * 0.31) * 0.55 + vn(p * 3.7 - seed * 0.77) * 0.30 + vn(p * 8.1 + seed * 1.9) * 0.15;
	float warp = (fb - 0.5) * 0.90 + (vn(p * 6.5 - seed) - 0.5) * 0.12;
	vec2 wdir = vec2(dir.x * cos(warp) - dir.y * sin(warp), dir.x * sin(warp) + dir.y * cos(warp));
	float ang = vn(wdir * 4.6 + seed * 0.37) * 0.6 + vn(wdir * 13.0 - seed) * 0.4;
	// Punchy carbon rays: more of them, reaching further, darker right out to their tips
	float reach = 0.56 + 0.50 * ang;
	float rays = smoothstep(0.34, 0.70, ang) * (1.0 - smoothstep(0.20, reach, r));
	rays *= smoothstep(0.18, 0.62, vn(vec2(r * 11.0, 0.0) + wdir * 22.0 + seed));
	// A second, finer spray of streaks between the main rays
	float ang_f = vn(wdir * 21.0 + seed * 1.9);
	rays = max(rays, smoothstep(0.62, 0.86, ang_f) * (1.0 - smoothstep(0.18, 0.40 + 0.40 * ang, r)) * 0.8);
	// Lobed outline: every radius below is pushed in / out by angular noise, so nothing in the scar is a circle.
	// Its direction is warped far harder (+-1.2 rad) and blended with the position FBM: the ash halo and the lobes
	// follow blotchy ground patches, never angular wedges
	float warp2 = (vn(p * 1.3 + seed * 2.1) - 0.5) * 2.4;
	vec2 wdir2 = vec2(dir.x * cos(warp2) - dir.y * sin(warp2), dir.x * sin(warp2) + dir.y * cos(warp2));
	float ang2 = (vn(wdir2 * 3.1 - seed * 0.53) * 0.65 + vn(wdir2 * 9.0 + seed) * 0.35) * 0.45 + fb * 0.55;
	// Diffuse soot falloff between the rays
	float haze = (1.0 - smoothstep(0.16, 0.44 + 0.38 * ang2, r + (n - 0.5) * 0.34)) * 0.62;
	// Shrapnel gouges: sparse, irregular jagged tears of very uneven size (mostly 1-2 cm, a few 4-5 cm), each on its
	// own heading (radial +-37 deg), asymmetric (blunt where the fragment struck, a long torn tail behind it) with a
	// ragged rim (the old elliptical cells read as a uniform field of round polka dots)
	vec2 pm = p * size_m * 0.5;
	vec2 q = pm * 11.0;
	vec2 cell = floor(q);
	vec2 jitter = vec2(h21(cell + seed), h21(cell.yx - seed)) - 0.5;
	float hs = h21(cell * 2.7 - seed);
	float pit_size = 0.06 + 0.26 * hs * hs;
	vec2 po = fract(q) - 0.5 - jitter * 0.6;
	float head = (h21(cell * 3.3 + seed * 1.1) - 0.5) * 1.3;
	vec2 gdir = vec2(dir.x * cos(head) - dir.y * sin(head), dir.x * sin(head) + dir.y * cos(head));
	vec2 gtan = vec2(-gdir.y, gdir.x);
	float ga = dot(po, gdir);
	float gb = dot(po, gtan);
	float along = ga * (ga > 0.0 ? 0.36 : 0.9);
	float lang = atan(gb, ga);
	float hj = h21(cell * 5.9 + seed * 0.3);
	float jag = 0.62 + 0.76 * vn(vec2(lang * 1.9 + hj * 17.0, hj * 9.0 + lang * 0.4));
	float pit_d = length(vec2(along, gb)) / jag;
	float pit_on = step(1.0 - 0.30 * (1.0 - smoothstep(0.18, 0.72, r)), h21(cell * 1.31 + seed * 3.0));
	float pits = pit_on * (1.0 - smoothstep(pit_size * 0.55, pit_size, pit_d)) * (0.55 + 0.45 * n);
	// Pale ash / pulverised-finish halo pushed out to the rim by the pressure wave
	// (broken into angular patches and streaks: the old even band read as a thin drawn circle round the scar)
	float rim_r = 0.52 + 0.42 * ang2;
	float ash = smoothstep(0.24, 0.44, r) * (1.0 - smoothstep(rim_r - 0.24, rim_r, r + (n - 0.5) * 0.26));
	ash *= smoothstep(0.32, 0.66, ang2 + (vn(p * 5.0 + seed * 0.7) - 0.5) * 0.45);
	ash *= 0.30 + 0.70 * vn(p * 14.0 + seed * 2.3);

	float soot = clamp(max(max(core, rays * 0.96), haze) + pits * 0.80, 0.0, 1.0);
	// Charred finish browns toward burnt umber away from the fused black seat
	// deeper soot (rays almost as black as the seat) against a paler pressure-scoured ash ring: real contrast
	vec3 carbon = mix(vec3(0.030, 0.017, 0.009) * (0.8 + 0.4 * n), vec3(0.004, 0.0035, 0.0035), max(core, rays * 0.7));
	vec3 ash_col = vec3(0.26, 0.245, 0.22) * (0.75 + 0.5 * n);
	float ash_a = ash * 0.55 * (1.0 - soot);
	ALBEDO = mix(ash_col, carbon, soot / max(soot + ash_a, 0.0001));
	// Carbon is matte: it kills the floor varnish highlight, which is what makes the scar read
	ROUGHNESS = mix(0.86, 0.97, soot);
	SPECULAR = mix(0.28, 0.12, soot);
	float edge = 1.0 - smoothstep(0.86, 1.0, r);
	ALPHA = clamp(soot * 0.97 + ash_a, 0.0, 1.0) * edge * fade_alpha;
	if (ALPHA < 0.01) { discard; }
}
