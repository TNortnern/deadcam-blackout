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
	float core = 1.0 - smoothstep(0.16, 0.36, r + (n - 0.5) * 0.24);
	// Radial soot rays: angular noise on a domain-warped unit direction (no seam, no straight wedge edges),
	// broken into fibres along the radius and tapering to points
	float warp = (vn(p * 2.3 + seed * 0.9) - 0.5) * 0.9 + (vn(p * 6.5 - seed) - 0.5) * 0.35;
	vec2 wdir = vec2(dir.x * cos(warp) - dir.y * sin(warp), dir.x * sin(warp) + dir.y * cos(warp));
	float ang = vn(wdir * 4.6 + seed * 0.37) * 0.6 + vn(wdir * 13.0 - seed) * 0.4;
	float reach = 0.55 + 0.45 * ang;
	float rays = smoothstep(0.50, 0.86, ang) * (1.0 - smoothstep(0.22, reach, r));
	rays *= smoothstep(0.25, 0.75, vn(vec2(r * 11.0, 0.0) + wdir * 22.0 + seed));
	// Diffuse soot falloff between the rays
	float haze = (1.0 - smoothstep(0.20, 0.72, r + (n - 0.5) * 0.34)) * 0.50;
	// Shrapnel gouges: sparse, irregular 1-3 cm tears stretched along the blast direction, only near the seat
	vec2 pm = p * size_m * 0.5;
	vec2 tang = vec2(-dir.y, dir.x);
	vec2 q = vec2(dot(pm, dir) * 0.55, dot(pm, tang));
	vec2 cell = floor(q * 13.0);
	vec2 jitter = vec2(h21(cell + seed), h21(cell.yx - seed)) - 0.5;
	float pit_size = mix(0.12, 0.30, h21(cell * 2.7 - seed));
	float pit_d = length(fract(q * 13.0) - 0.5 - jitter * 0.7);
	float pit_on = step(1.0 - 0.34 * (1.0 - smoothstep(0.18, 0.70, r)), h21(cell * 1.31 + seed * 3.0));
	float pits = pit_on * (1.0 - smoothstep(pit_size * 0.6, pit_size, pit_d)) * (0.55 + 0.45 * n);
	// Pale ash / pulverised-finish halo pushed out to the rim by the pressure wave
	float ash = smoothstep(0.30, 0.55, r) * (1.0 - smoothstep(0.70, 0.98, r + (n - 0.5) * 0.2));
	ash *= 0.40 + 0.60 * vn(p * 14.0 + seed * 2.3);

	float soot = clamp(max(max(core, rays * 0.80), haze) + pits * 0.75, 0.0, 1.0);
	// Charred finish browns toward burnt umber away from the fused black seat
	vec3 carbon = mix(vec3(0.050, 0.028, 0.015) * (0.8 + 0.4 * n), vec3(0.006, 0.005, 0.005), core);
	vec3 ash_col = vec3(0.19, 0.18, 0.165) * (0.75 + 0.5 * n);
	float ash_a = ash * 0.42 * (1.0 - soot);
	ALBEDO = mix(ash_col, carbon, soot / max(soot + ash_a, 0.0001));
	// Carbon is matte: it kills the floor varnish highlight, which is what makes the scar read
	ROUGHNESS = mix(0.86, 0.97, soot);
	SPECULAR = mix(0.28, 0.12, soot);
	float edge = 1.0 - smoothstep(0.86, 1.0, r);
	ALPHA = clamp(soot * 0.97 + ash_a, 0.0, 1.0) * edge * fade_alpha;
	if (ALPHA < 0.01) { discard; }
}
