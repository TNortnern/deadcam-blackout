shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// Smooth procedural blackbody fluid fire (Forward+ & WebGL2 Compatibility).
//
// Every flame is computed per pixel from continuous domain-warped gradient-noise FBM advected through time, so there
// are no flipbook cells, no texel blocks and no quad edges at any distance. Three modes:
//   * rising flame tongue  (billboard_y = 1, jet_mode = 0)      - tapered licking tongues that detach into soot
//   * ground fuel sheet    (ground_fire_mode = 1)               - burning liquid fuel licking across a floor sheet
//                                                                 (snow_conform drapes it over the snowfield drifts)
//   * napalm fireball      (jet_mode = 1)                       - rolling billowing fireball / blast puff
// Colour follows a physical blackbody ramp: translucent blue oxygen-rich base at the fuel surface -> yellow-white core
// -> saturated molten orange body -> deep crimson tips -> dark heat-haze soot.

// Legacy photographic sheet: only the napalm fireball (jet_mode) still reads it, when assigned. Flames ignore it.
uniform sampler2D fire_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float has_fire_tex : hint_range(0.0, 1.0) = 0.0;
uniform float atlas_fps : hint_range(4.0, 32.0) = 18.0;
uniform float flip_x : hint_range(-1.0, 1.0) = 1.0;
uniform float age_norm : hint_range(0.0, 1.0) = 0.0;
uniform float blue_core : hint_range(0.0, 1.0) = 0.0;

uniform float flame_speed : hint_range(0.5, 8.0) = 2.6;
uniform float phase_seed = 0.0;
uniform float intensity : hint_range(0.0, 4.0) = 1.45;
uniform float smoke_mix : hint_range(0.0, 1.0) = 0.42;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float billboard_y : hint_range(0.0, 1.0) = 1.0;
uniform float jet_mode : hint_range(0.0, 1.0) = 0.0; // 0 = rising fire plume, 1 = spherical/expanding napalm fireball

// Ground-hugging burning liquid fuel sheet (Molotov / napalm pools)
uniform float ground_fire_mode : hint_range(0.0, 1.0) = 0.0;
uniform float fuel_coverage : hint_range(0.0, 1.0) = 1.0; // how far the burning fuel has run out across the sheet
uniform float base_blue : hint_range(0.0, 1.0) = 0.5; // strength of the translucent blue oxygen-rich base
uniform float snow_conform = 0.0; // set by PlayerBodycam._floor_fx_mesh on the snowfield
uniform float conform_lift = 0.05;
// Free floor around the pool centre along 8 horizontal rays (ray k at angle TAU*k/8 in world XZ), in units of the
// sheet's half extent. The fuel outline stops short of walls and props per direction instead of shrinking the sheet.
uniform float use_wall_clear = 0.0;
uniform float wall_clear[8];
uniform float sheet_half_m = 2.1; // half extent of the fuel sheet in metres: keeps the flame patches world-sized

#include "res://shaders/snow_height.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define FIRE_OCTAVES 3
#else
#define FIRE_OCTAVES 5
#endif

// ---------------------------------------------------------------------------------------------------------------------
// Noise. The lattice wraps at 289 cells so the hash never sees large inputs: float32 fract() precision would otherwise
// degrade into visible blocks as TIME-driven scroll offsets grow over a long session.
// ---------------------------------------------------------------------------------------------------------------------

vec2 fire_hash22(vec2 p) {
	p = mod(p, 289.0);
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy) * 2.0 - 1.0;
}

// Quintic-faded gradient noise, remapped to ~[0, 1] (C2-continuous: no creases, no grid blocks)
float fire_gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(fire_hash22(i), f);
	float b = dot(fire_hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(fire_hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(fire_hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return 0.5 + 0.75 * mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Normalised FBM: same mean / range at 3 (WebGL2) and 5 (desktop) octaves, so thresholds hold on both renderers
float fire_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	float norm = 0.0;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < FIRE_OCTAVES; i++) {
		v += a * fire_gnoise(p);
		norm += a;
		p = rot * p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v / norm;
}

// FBM is centred on 0.5 with a narrow spread; stretch it to a usable 0..1 turbulence value
float fire_contrast(float n, float k) {
	return clamp((n - 0.5) * k + 0.5, 0.0, 1.0);
}

// Physical flame temperature ramp (HDR; the tonemapper rolls the white-hot core off)
vec3 fire_blackbody(float T) {
	T = clamp(T, 0.0, 1.0);
	vec3 c = mix(vec3(0.16, 0.008, 0.002), vec3(0.58, 0.040, 0.006), smoothstep(0.0, 0.20, T)); // deep crimson
	c = mix(c, vec3(1.28, 0.25, 0.020), smoothstep(0.16, 0.44, T)); // molten orange
	c = mix(c, vec3(1.85, 0.76, 0.115), smoothstep(0.40, 0.68, T)); // rich amber-gold
	c = mix(c, vec3(2.40, 1.70, 0.760), smoothstep(0.64, 0.88, T)); // yellow-white
	c = mix(c, vec3(2.85, 2.50, 2.000), smoothstep(0.88, 1.00, T)); // blinding white core
	return c;
}

const vec3 FIRE_BLUE = vec3(0.26, 0.52, 1.90);

// ---------------------------------------------------------------------------------------------------------------------

void vertex() {
	if (ground_fire_mode > 0.5) {
		// Flat floor sheet; on the snowfield every vertex is draped onto the GPU snow surface (same code as the ground)
		if (snow_conform > 0.5) {
			vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			VERTEX.y += snow_height_fast(wp.xz) + conform_lift - wp.y;
		}
	} else if (billboard_y > 0.5) {
		if (jet_mode > 0.5) {
			// Full camera-facing billboard for rolling napalm fireballs & explosive bursts
			MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
			MODELVIEW_MATRIX[0] = vec4(length(MODELVIEW_MATRIX[0].xyz), 0.0, 0.0, 0.0);
			MODELVIEW_MATRIX[1] = vec4(0.0, length(MODELVIEW_MATRIX[1].xyz), 0.0, 0.0);
			MODELVIEW_MATRIX[2] = vec4(0.0, 0.0, length(MODELVIEW_MATRIX[2].xyz), 0.0);
		} else {
			// Cylindrical Y-axis billboard so rising ground flames stay upright & grounded from every angle
			vec3 world_pos = MODEL_MATRIX[3].xyz;
			vec3 to_cam = INV_VIEW_MATRIX[3].xyz - world_pos;
			to_cam.y = 0.0;
			float raw_len = length(to_cam);
			vec3 fwd = raw_len > 0.001 ? (to_cam / raw_len) : vec3(0.0, 0.0, 1.0);
			vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
			float sx = length(MODEL_MATRIX[0].xyz);
			float sy = length(MODEL_MATRIX[1].xyz);
			float sz = length(MODEL_MATRIX[2].xyz);
			mat4 bb = mat4(
				vec4(right * sx, 0.0),
				vec4(0.0, sy, 0.0, 0.0),
				vec4(fwd * sz, 0.0),
				vec4(world_pos, 1.0)
			);
			MODELVIEW_MATRIX = VIEW_MATRIX * bb;
		}
	}
}

// Rising flame tongue on a vertical quad. Returns HDR colour + alpha.
vec4 flame_tongue(vec2 uv, float t) {
	float x = (uv.x - 0.5) * 2.0 * (flip_x < 0.0 ? -1.0 : 1.0);
	float h = 1.0 - uv.y; // 0 at the fuel surface, 1 at the top of the quad
	float sd = phase_seed;

	// Convective sway that grows toward the tips (the base stays anchored to the fuel)
	float sway = (fire_fbm(vec2(h * 1.15 - t * 0.32, sd * 0.73)) - 0.5) * 1.05 * h * h;
	float xs = x + sway;

	// Upward-advected, domain-warped turbulence (the warp rides slower than the flow: curling, not scrolling)
	vec2 P = vec2(xs * 1.55 + sd * 0.31, h * 1.85 - t * 1.10);
	vec2 w = vec2(
		fire_fbm(P * 0.9 + vec2(sd, 0.0) - vec2(0.0, t * 0.20)),
		fire_fbm(P * 1.1 + vec2(3.7, 1.9 + sd) - vec2(0.0, t * 0.38))
	);
	float n = fire_contrast(fire_fbm(P * 1.7 + (w - 0.5) * 3.1 - vec2(0.0, t * 0.70)), 2.5);

	// Tapered tongue envelope: wide at the fuel, pinching to licking tips, edges eaten by the turbulence
	float width = mix(0.86, 0.14, pow(h, 0.78));
	float d = abs(xs) / max(width, 0.05) - (n - 0.5) * (0.85 + 0.55 * h);
	float body = 1.0 - smoothstep(0.30, 1.0, d);
	float top = 1.0 - smoothstep(0.42, 0.98, h - (n - 0.5) * 0.62 * (0.4 + h));
	float heat = body * top * mix(0.30, 1.02, n) * (1.08 - 0.58 * h);
	// Tongues tear off as separate blobs near the top (high threshold up there)
	heat *= smoothstep(0.0, 0.25, n + 0.35 - 0.30 * h);

	// Soft window: zero at every quad border, so the sheet never shows an edge
	float win = (1.0 - smoothstep(0.80, 0.985, abs(x))) * (1.0 - smoothstep(0.90, 0.995, h));
	// Ragged, soft root where the flame lifts off the fuel (no straight cut where the quad meets the floor)
	win *= smoothstep(0.02, 0.24, h + (n - 0.5) * 0.14) * smoothstep(0.0, 0.04, h);

	float fire_a = smoothstep(0.08, 0.34, heat) * win;
	vec3 col = fire_blackbody(heat) * intensity;

	// Translucent blue oxygen-rich base where the vapour meets the air at the fuel surface
	float bz = (1.0 - smoothstep(0.01, 0.13, h)) * (1.0 - smoothstep(0.20, 0.75, abs(xs) / 0.86)) * smoothstep(0.05, 0.30, heat);
	float bw = clamp(bz * (base_blue * 0.75 + blue_core), 0.0, 1.0);
	col = mix(col, FIRE_BLUE * intensity * (0.75 + 0.5 * n), bw * 0.85);
	fire_a = mix(fire_a, fire_a * 0.50, bw);
	if (blue_core > 0.01) {
		// Pilot / burner flame: a taller blue cone in the bottom third
		float cone = (1.0 - smoothstep(0.05, 0.36, h)) * (1.0 - smoothstep(0.10, 0.55, abs(xs))) * smoothstep(0.06, 0.40, heat);
		col = mix(col, FIRE_BLUE * intensity, cone * blue_core * 0.80);
	}

	// Dark heat-haze soot wisps curling off the tips
	float sh = smoothstep(0.38, 0.80, h) * (1.0 - smoothstep(0.86, 0.995, h));
	float sn = fire_fbm(P * 0.75 + (w - 0.5) * 1.6 + vec2(sd * 0.5, -t * 0.18));
	float sr = 1.0 - smoothstep(0.25, 1.0, abs(xs) / (0.32 + 0.55 * h));
	float smoke = sh * sr * smoothstep(0.46, 0.70, sn) * smoke_mix * win * (1.0 - fire_a);
	vec3 soot = mix(vec3(0.030, 0.027, 0.025), vec3(0.11, 0.045, 0.018), 1.0 - smoothstep(0.40, 0.80, h)); // underlit by the flame

	float a = clamp(max(fire_a, smoke * 0.72), 0.0, 1.0);
	float fw = fire_a / max(a, 0.001);
	return vec4(mix(soot, col, clamp(fw, 0.0, 1.0)), a);
}

// Burning liquid fuel sheet on the floor. Returns HDR colour + alpha.
vec4 fuel_sheet(vec2 uv, float t) {
	vec2 p = (uv - 0.5) * 2.0;
	float r = length(p);
	float sd = phase_seed;

	// Irregular splash outline that runs outward as the fuel spreads and draws in as it burns off
	float edge_n = fire_fbm(p * 1.30 + vec2(sd * 1.7, sd));
	float spread = mix(0.30, 0.86, fuel_coverage) * mix(0.50, 1.0, fade_alpha);
	float edge_r = spread * (0.80 + (edge_n - 0.5) * 1.00);
	float pool = 1.0 - smoothstep(edge_r - 0.22, edge_r + 0.02, r);
	if (use_wall_clear > 0.5) {
		// Each ray hit acts as a wall facing the centre: the burning fuel pools up against it with a ragged edge
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.78539816;
			float proj = dot(p, vec2(cos(a), sin(a))) + (edge_n - 0.5) * 0.10;
			float c = wall_clear[k] - 0.03;
			pool *= 1.0 - smoothstep(c - 0.14, c + 0.01, proj);
		}
	}
	// Hard sheet border safety (the plane must never show its square)
	pool *= 1.0 - smoothstep(0.88, 0.99, max(abs(p.x), abs(p.y)));
	if (pool <= 0.001) {
		return vec4(0.0);
	}

	// Boiling, licking liquid fire in world-sized patches (~0.3-0.8 m): two warp layers advected in different directions
	vec2 m = p * sheet_half_m;
	vec2 q = m * 1.30 + vec2(sd * 0.37, sd * 0.11);
	vec2 w = vec2(
		fire_fbm(q * 0.6 + vec2(0.0, t * 0.40)),
		fire_fbm(q * 0.6 + vec2(5.2, 1.3) - vec2(t * 0.33, 0.0))
	);
	float n = fire_contrast(fire_fbm(q + (w - 0.5) * 2.8 + vec2(t * 0.16, -t * 0.52)), 2.6);
	float ridge = 1.0 - abs(n * 2.0 - 1.0); // bright roots where the tongues lift off the liquid
	float flick = fire_contrast(fire_fbm(m * 3.2 + (w - 0.5) * 1.6 - vec2(0.0, t * 1.7)), 2.2);

	float interior = 1.0 - smoothstep(edge_r * 0.25, edge_r, r);
	float heat = pool * (0.06 + 0.56 * n + 0.26 * ridge * flick) * mix(0.70, 1.0, interior);
	heat *= mix(0.45, 1.0, fade_alpha);

	float fire_a = smoothstep(0.22, 0.48, heat);
	vec3 col = fire_blackbody(heat) * intensity;

	// Dark glossy burning fuel film between the flame patches
	vec3 fuel = vec3(0.022, 0.013, 0.008) + vec3(0.20, 0.045, 0.006) * flick * pool; // underlit by the fire above it
	float fuel_a = pool * 0.80;

	// Thin blue fringe at the spreading edge, where the vapour is lean
	float rim = smoothstep(edge_r - 0.30, edge_r - 0.10, r) * (1.0 - smoothstep(edge_r - 0.10, edge_r + 0.02, r));
	float blue_w = rim * base_blue * smoothstep(0.30, 0.75, flick);
	col = mix(col, FIRE_BLUE * intensity * 0.9, blue_w * 0.28 * (1.0 - fire_a * 0.6));

	// Molten ember glints in the char as the pool dies back
	float glint = smoothstep(0.70, 0.86, fire_fbm(m * 6.0 + vec2(sd, t * 0.08))) * pool * (1.0 - fire_a);
	vec3 ember = vec3(2.2, 0.75, 0.12) * glint * (0.55 + 0.45 * flick);

	float a = clamp(max(max(fire_a, fuel_a), blue_w * 0.22), 0.0, 1.0);
	vec3 base_col = mix(fuel, col, fire_a) + ember;
	base_col = mix(base_col, FIRE_BLUE * intensity * 0.9, blue_w * 0.12 * (1.0 - fire_a));
	return vec4(base_col, a);
}

// Rolling napalm fireball / blast puff. Returns HDR colour + alpha.
vec4 napalm_ball(vec2 uv, float t) {
	vec2 p_raw = (uv - 0.5) * 2.0;
	float ang = phase_seed * 2.4 + t * 0.42;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 p = mat2(vec2(ca, sa), vec2(-sa, ca)) * p_raw;
	float rad = length(p_raw);
	vec2 warp = vec2(
		fire_fbm(p * 2.4 + vec2(t * 0.50, -t * 0.80)),
		fire_fbm(p * 2.4 + vec2(-t * 0.58, t * 0.68) + 5.2)
	) - 0.5;
	float n1 = fire_contrast(fire_fbm(p * 3.0 + warp * 2.6 - vec2(0.0, t * 0.95)), 2.3);
	float n2 = fire_contrast(fire_fbm(p * 6.2 - warp * 1.6 + vec2(t * 0.65, -t * 1.45)), 2.3);
	float turb = n1 * 0.66 + n2 * 0.34;
	float shape = clamp(1.0 - rad * (1.02 + 0.10 * age_norm), 0.0, 1.0);
	float heat = clamp(pow(max(shape * 1.50 - (1.0 - turb) * 0.80, 0.0), 1.05), 0.0, 1.0);
	heat *= mix(1.0, 0.45, smoothstep(0.35, 0.95, age_norm));
	float fire_a = smoothstep(0.06, 0.32, heat);
	vec3 col = fire_blackbody(heat * 1.1) * intensity;
	if (blue_core > 0.01) {
		float core = (1.0 - smoothstep(0.0, 0.42, rad)) * smoothstep(0.10, 0.65, heat);
		col = mix(col, FIRE_BLUE * intensity, core * blue_core * 0.82);
	}
	float smoke = smoothstep(0.08, 0.50, shape * (0.45 + turb * 0.9)) * smoke_mix * (1.0 - fire_a);
	vec3 soot = vec3(0.030, 0.027, 0.025);
	float a = clamp(max(fire_a, smoke * 0.80), 0.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, rad));
	float fw = fire_a / max(a, 0.001);
	return vec4(mix(soot, col, clamp(fw, 0.0, 1.0)), a);
}

// Legacy photographic napalm puff (jet_mode with a sheet assigned), softened by a heat-shimmer warp and frame blending
vec4 napalm_sheet(vec2 uv, float t) {
	vec2 cell_uv = uv;
	if (flip_x < 0.0) {
		cell_uv.x = 1.0 - cell_uv.x;
	}
	vec2 centered = cell_uv - 0.5;
	float spin_dir = (fract(phase_seed * 0.37) > 0.5) ? 1.0 : -1.0;
	float ang = phase_seed * 1.9 + TIME * 0.72 * spin_dir;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 rot_uv = mat2(vec2(ca, sa), vec2(-sa, ca)) * centered + 0.5;
	vec2 shimmer = vec2(
		fire_gnoise(rot_uv * 5.0 + vec2(t * 0.65, -t * 0.9)) - 0.5,
		fire_gnoise(rot_uv * 5.0 + vec2(-t * 0.72, t * 0.8) + 4.7) - 0.5
	) * 0.028;
	cell_uv = rot_uv + shimmer;
	float frame_f = phase_seed * 7.13 + TIME * atlas_fps + age_norm * 7.5;
	float idx0 = floor(frame_f);
	float blend_f = smoothstep(0.0, 1.0, fract(frame_f));
	vec2 clamped = clamp(cell_uv, vec2(0.015), vec2(0.985));
	float i0 = mod(idx0, 16.0);
	float i1 = mod(idx0 + 1.0, 16.0);
	vec2 uv0 = (vec2(mod(i0, 4.0), floor(i0 * 0.25)) + clamped) * 0.25;
	vec2 uv1 = (vec2(mod(i1, 4.0), floor(i1 * 0.25)) + clamped) * 0.25;
	vec3 tex_col = mix(texture(fire_tex, uv0).rgb, texture(fire_tex, uv1).rgb, blend_f);
	vec2 edge_d = min(cell_uv, 1.0 - cell_uv);
	tex_col *= smoothstep(0.0, 0.075, min(edge_d.x, edge_d.y));

	float rad = length(centered) * 2.0;
	float sturb = fire_fbm(rot_uv * 4.5 + vec2(t * 0.45, -t * 0.65));
	float s_env = clamp(1.0 - rad * (0.94 - age_norm * 0.14), 0.0, 1.0);
	float smoke_mask = smoothstep(0.14, 0.58, s_env * (0.45 + fire_contrast(sturb, 2.0) * 0.95)) * smoke_mix;

	float peak = max(tex_col.r, max(tex_col.g, tex_col.b));
	float lum = dot(tex_col, vec3(0.299, 0.587, 0.114));
	float fire_alpha = smoothstep(0.032, 0.28, peak);
	vec3 graded = pow(max(tex_col, vec3(0.0001)), vec3(1.12, 1.18, 1.30));
	graded = mix(graded * vec3(1.25, 0.58, 0.14), graded * vec3(1.18, 1.02, 0.78), smoothstep(0.28, 0.85, lum));
	vec3 fire_col = graded * intensity * (1.28 + 0.55 * smoothstep(0.45, 0.95, peak));
	if (blue_core > 0.01) {
		float base_zone = (1.0 - smoothstep(0.0, 0.42, length(cell_uv - 0.5) * 2.0)) * smoothstep(0.10, 0.65, peak);
		fire_col = mix(fire_col, FIRE_BLUE * intensity, base_zone * blue_core * 0.82);
	}
	if (age_norm > 0.35) {
		float cool_w = smoothstep(0.35, 0.95, age_norm);
		fire_col *= mix(vec3(1.0), vec3(0.95, 0.34, 0.08), cool_w * 0.72);
		fire_alpha *= (1.0 - cool_w * 0.62);
	}
	vec3 soot_col = vec3(0.028, 0.025, 0.023);
	float s_alpha = smoke_mask * (1.0 - smoothstep(0.22, 0.68, fire_alpha)) * 0.82;
	float a = clamp(max(fire_alpha, s_alpha), 0.0, 1.0);
	float fw = fire_alpha / max(a, 0.001);
	return vec4(mix(soot_col, fire_col, clamp(fw, 0.0, 1.0)), a);
}

void fragment() {
	float t = TIME * flame_speed * 0.5 + phase_seed * 17.3;
	vec4 res;
	if (ground_fire_mode > 0.5) {
		res = fuel_sheet(UV, t);
	} else if (jet_mode > 0.5) {
		res = (has_fire_tex > 0.5) ? napalm_sheet(UV, t) : napalm_ball(UV, t);
	} else {
		res = flame_tongue(UV, t);
	}
	float alpha = res.a * fade_alpha;
	if (alpha < 0.012) {
		discard;
	}
	ALBEDO = res.rgb;
	ALPHA = alpha;
}
