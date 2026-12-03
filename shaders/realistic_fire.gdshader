shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// Dense procedural blackbody brush fire (Forward+ & WebGL2 Compatibility).
//
// Every flame is computed per pixel from curl-warped, ridged gradient-noise turbulence advected through time: no
// flipbook cells, no texel blocks, no quad edges. Flame outlines are a hard iso-contour of that turbulence field,
// anti-aliased with screen-space derivatives, so tongues stay razor sharp at every distance without pixel stair-steps.
// Three modes:
//   * rising flame mass    (billboard_y = 1, jet_mode = 0)      - a packed wall of licking tongues per quad, with dark
//                                                                 soot pockets curling into the upper body
//   * ground fuel bed      (ground_fire_mode = 1)               - charred fuel bed laced with molten ember cracks and
//                                                                 low ground-hugging flames (snow_conform drapes it)
//   * napalm fireball      (jet_mode = 1)                       - rolling billowing fireball / blast puff
// blend_mix keeps overlapping layers a rich crimson-orange-gold (additive would blow out to milky white), and the
// colour ramp is pre-saturated so the AgX tonemapper does not wash it to peach.

// Legacy photographic sheet: only the napalm fireball (jet_mode) still reads it, when assigned. Flames ignore it.
uniform sampler2D fire_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float has_fire_tex : hint_range(0.0, 1.0) = 0.0;
uniform float atlas_fps : hint_range(4.0, 32.0) = 18.0;
uniform float flip_x : hint_range(-1.0, 1.0) = 1.0;
uniform float age_norm : hint_range(0.0, 1.0) = 0.0;
uniform float blue_core : hint_range(0.0, 1.0) = 0.0;
// Flamethrower stream puffs only: 1 at the nozzle (white-hot pressurised core), easing to 0 downrange
uniform float nozzle_core : hint_range(0.0, 1.0) = 0.0;

uniform float flame_speed : hint_range(0.5, 8.0) = 2.6;
uniform float phase_seed = 0.0;
uniform float intensity : hint_range(0.0, 4.0) = 1.45;
uniform float smoke_mix : hint_range(0.0, 1.0) = 0.42;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float billboard_y : hint_range(0.0, 1.0) = 1.0;
uniform float jet_mode : hint_range(0.0, 1.0) = 0.0; // 0 = rising fire plume, 1 = spherical/expanding napalm fireball
// Rising flames: 0 = tall wall of tongues, 1 = low wide ground-licking flames hugging the fuel
uniform float low_lick : hint_range(0.0, 1.0) = 0.0;
// World-anchored 3D crossed-volume fire planes: fade gracefully at grazing angles so strafing has true 3D parallax
uniform float view_fade : hint_range(0.0, 1.0) = 0.0;
// Dedicated billowing fire-underlit smoke plume rising above burning pools
uniform float smoke_plume_mode : hint_range(0.0, 1.0) = 0.0;
// Rising flames from the 32-frame video plume (fire_plume_sheet_64.png, which keeps its historical name: 4 x 8 cells,
// 256 x 128 px each, of a real rising liquid-fuel fire on black) instead of the procedural tongue field. Neighbouring
// frames cross-blend so it plays like continuous video.
uniform sampler2D plume_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float use_plume : hint_range(0.0, 1.0) = 0.0;
uniform float plume_fps : hint_range(4.0, 60.0) = 24.0;
// Upright (Y-billboard) flames lean back toward a camera that looks down on them, pivoting on their root: from a
// balcony the cards still present their face instead of collapsing into a ring of edge-on lines. 0 = always vertical.
uniform float cam_tilt : hint_range(0.0, 1.0) = 0.62;
// 1 = the quad's origin already sits on its root (QuadMesh.center_offset = half its height): burner jets and clinging
// sheets that are scaled / canted from the root. 0 = centred quad.
uniform float root_pivot : hint_range(0.0, 1.0) = 0.0;
// Metres an upright flame card is moved toward the viewer before it is drawn. A card anchored on a bone sits on the
// limb's axis, i.e. inside the body mesh: without this the body depth-hides everything but the tips that poke past the
// silhouette. Pushed out by the limb's radius, the flames wrap the surface facing the camera from every side.
uniform float view_push : hint_range(0.0, 0.5) = 0.0;
// Video-plume cards: turbulent erosion of ALL FOUR card edges (wall-clinging fire seen from 2 m must never show a
// straight card border or a stair-stepped edge). 0 = the plume's own side / base / top fades only.
uniform float edge_erode : hint_range(0.0, 1.0) = 0.0;

// Ground-hugging burning fuel bed (Molotov / napalm pools)
uniform float ground_fire_mode : hint_range(0.0, 1.0) = 0.0;
uniform float fuel_coverage : hint_range(0.0, 1.0) = 1.0; // how far the burning fuel has run out across the sheet
uniform float base_blue : hint_range(0.0, 1.0) = 0.5; // strength of the faint blue oxygen-rich root at the fuel surface
uniform float snow_conform = 0.0; // set by PlayerBodycam._floor_fx_mesh on the snowfield
uniform float conform_lift = 0.05;
// Free floor around the pool centre along 8 horizontal rays (ray k at angle TAU*k/8 in world XZ), in units of the
// sheet's half extent. The fuel outline stops short of walls and props per direction instead of shrinking the sheet.
uniform float use_wall_clear = 0.0;
uniform float wall_clear[8];
uniform float sheet_half_m = 2.1; // half extent of the fuel sheet in metres: keeps the flame patches world-sized
// Rising flames on the snowfield: re-seat the quad's root on the GPU snow surface (the CPU height the spawner used is
// off by 0.1-0.5 m on the drifts, which buried the root and depth-clipped it into a straight line)
uniform float seat_conform = 0.0;
uniform float quad_half_h = 0.5; // half the QuadMesh height in metres (before node scale)

#include "res://shaders/snow_height.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Precomputed seamless 256x256 3-octave gradient/ridged LUT: 15x faster fragment shading + 5x faster ANGLE/HLSL
// compile on WebGL2 laptops (Intel UHD / Iris / Radeon) while keeping the exact crisp procedural flame aesthetic!
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

float fire_gnoise(vec2 p) {
	return texture(noise_tex, p * 0.125).r;
}

float fire_fbm(vec2 p) {
	vec3 s = texture(noise_tex, p * 0.125).rgb;
	return s.r * 0.5714 + s.g * 0.2857 + s.b * 0.1429;
}

float fire_fbm2(vec2 p) {
	vec2 s = texture(noise_tex, p * 0.125).rg;
	return s.r * 0.6667 + s.g * 0.3333;
}

float fire_ridged(vec2 p) {
	float a = texture(noise_tex, p * 0.125).a;
	return a * a;
}

float fire_contrast(float n, float k) {
	return clamp((n - 0.5) * k + 0.5, 0.0, 1.0);
}

float fire_cell_edge(vec2 p) {
	vec2 s1 = texture(noise_tex, p * 0.125).rg;
	vec2 s2 = texture(noise_tex, p * 0.125 + vec2(0.37, 0.61)).rg;
	return clamp(abs(s1.r - s2.g) * 1.45, 0.0, 1.0);
}
#else
#define FIRE_OCTAVES 5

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

// Two-octave FBM for the low-frequency curl warp (cheap on every renderer)
float fire_fbm2(vec2 p) {
	float v = fire_gnoise(p) * 0.6667;
	p = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * 2.03 + vec2(17.3, 9.1);
	return v + fire_gnoise(p) * 0.3333;
}

// Ridged multifractal: sharp creases where the noise crosses its mean (licking tongue edges, molten crevices).
// Each octave is weighted by the previous one, so detail gathers along the creases instead of spreading as fuzz.
float fire_ridged(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	float norm = 0.0;
	float prev = 1.0;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < FIRE_OCTAVES; i++) {
		float n = 1.0 - abs(fire_gnoise(p) * 2.0 - 1.0);
		n *= n;
		v += a * n * mix(1.0, prev, 0.6);
		norm += a;
		prev = n;
		p = rot * p * 2.07 + vec2(5.9, 13.7);
		a *= 0.5;
	}
	return v / norm;
}

// FBM is centred on 0.5 with a narrow spread; stretch it to a usable 0..1 turbulence value
float fire_contrast(float n, float k) {
	return clamp((n - 0.5) * k + 0.5, 0.0, 1.0);
}

// Cellular crack network: ~0 on the boundaries between fuel cells (where the char splits and the embers glow)
float fire_cell_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = fire_hash22(i + g) * 0.42 + 0.5;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}
#endif

// Physical flame temperature ramp (HDR), calibrated per renderer: see fire_ramp.gdshaderinc
#include "res://shaders/fire_ramp.gdshaderinc"

const vec3 FIRE_BLUE = vec3(0.26, 0.52, 1.90);

// Anti-aliased hard edge of an iso-contour: razor sharp up close, never stair-stepped far away
float fire_edge(float field) {
	float aa = max(fwidth(field) * 0.85, 0.010);
	return smoothstep(-aa, aa, field);
}

// ---------------------------------------------------------------------------------------------------------------------

varying float v_elev; // camera elevation above a cylindrical billboard card (radians, 0 = eye level)

void vertex() {
	v_elev = 0.0;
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
			if (seat_conform > 0.5) {
				float root_y = world_pos.y - length(MODEL_MATRIX[1].xyz) * quad_half_h;
				world_pos.y += clamp(snow_height_fast(world_pos.xz) - 0.02 - root_y, -0.7, 0.7);
			}
			vec3 to_cam = INV_VIEW_MATRIX[3].xyz - world_pos;
			if (view_push > 0.0) {
				world_pos += normalize(to_cam) * min(view_push, length(to_cam) * 0.5);
				to_cam = INV_VIEW_MATRIX[3].xyz - world_pos;
			}
			float cam_dy = to_cam.y;
			to_cam.y = 0.0;
			float raw_len = length(to_cam);
			v_elev = clamp(atan(cam_dy, max(raw_len, 0.05)), 0.0, 1.5);
			vec3 fwd = raw_len > 0.001 ? (to_cam / raw_len) : vec3(0.0, 0.0, 1.0);
			vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
			float sx = length(MODEL_MATRIX[0].xyz);
			float sy = length(MODEL_MATRIX[1].xyz);
			float sz = length(MODEL_MATRIX[2].xyz);
			// Lean back toward a camera above the fire (0 at eye level, up to ~44 deg from straight overhead),
			// pivoting on the root so the base never leaves the fuel
			float tilt = clamp(atan(cam_dy, max(raw_len, 0.05)), 0.0, 1.25) * cam_tilt;
			vec3 up2 = vec3(0.0, cos(tilt), 0.0) - fwd * sin(tilt);
			vec3 nrm2 = fwd * cos(tilt) + vec3(0.0, sin(tilt), 0.0);
			world_pos += (up2 - vec3(0.0, 1.0, 0.0)) * sy * abs(VERTEX.y) * (1.0 - root_pivot);
			mat4 bb = mat4(
				vec4(right * sx, 0.0),
				vec4(up2 * sy, 0.0),
				vec4(nrm2 * sz, 0.0),
				vec4(world_pos, 1.0)
			);
			MODELVIEW_MATRIX = VIEW_MATRIX * bb;
		}
	} else if (seat_conform > 0.5) {
		// World-anchored crossed 3D flame plane on the snowfield: re-seat root cleanly on GPU snow height
		vec3 wp = MODEL_MATRIX[3].xyz;
		float root_y = wp.y - length(MODEL_MATRIX[1].xyz) * quad_half_h;
		VERTEX.y += clamp(snow_height_fast(wp.xz) - 0.02 - root_y, -0.7, 0.7) / max(length(MODEL_MATRIX[1].xyz), 0.001);
	}
}

// Rising volumetric billowing fire mass: turbulent chaotic flame sheets, tattered wisps, interwoven soot smoke & flying sparks.
vec4 flame_tongue(vec2 uv, float t) {
	float x = (uv.x - 0.5) * 2.0 * (flip_x < 0.0 ? -1.0 : 1.0);
	float h = 1.0 - uv.y; // 0 at the fuel surface, 1 at the top of the quad
	float sd = phase_seed;
	float ik = pow(max(intensity, 0.0), 0.65);

	// Broad convective sway + gusting curl toward the upper body (base stays firmly anchored on fuel)
	float sway = (fire_gnoise(vec2(h * 1.15 - t * 0.42, sd * 0.73)) - 0.5) * 0.72 * h * (0.4 + 0.6 * h);
	float xs = x + sway;

	// Isotropic billowing turbulence (wider, bushier chaotic masses instead of thin parallel vertical needles)
	vec2 P = vec2(xs * mix(2.20, 2.85, low_lick) + sd * 0.37, h * 1.85 - t * 1.68);
	vec2 w1 = vec2(
		fire_fbm2(P * 0.72 + vec2(sd * 0.9, -t * 0.35)),
		fire_fbm2(P * 0.72 + vec2(4.3, 2.1 + sd) - vec2(0.0, t * 0.58))
	) - 0.5;
	// Curl-advected coordinates + fine billowing eddies so flame masses roll, fold and shred organically
	vec2 Q = P + vec2(w1.y, -w1.x) * 1.85 + w1 * 1.20;
	float n_broad = fire_contrast(fire_fbm(Q * vec2(0.95, 0.92) - vec2(0.0, t * 0.55)), 2.55);
	float n_shred = fire_contrast(fire_fbm(Q * vec2(2.35, 1.90) + vec2(sd * 1.3, -t * 1.35)), 2.40);
	float rid = fire_ridged(Q * vec2(1.55, 1.25) + vec2(4.1, -t * 0.92));
	float n = n_broad * 0.68 + n_shred * 0.32;

	// Bushy, full-bodied fire dome (matches dense billowing brush/napalm fire rather than thin spikes)
	float top_h = mix(0.96, 0.84, low_lick);
	float hh = clamp(h / top_h, 0.0, 1.2);
	float width = mix(0.76, 0.34, pow(clamp(hh, 0.0, 1.0), 0.85)) * mix(1.0, 1.14, low_lick);
	float ex = abs(xs) / width;
	float env = 1.0 - ex * ex;
	float turb = (n - 0.5) * (1.28 + 1.18 * hh) + (rid - 0.45) * (0.28 + 0.34 * hh);
	float field = 0.60 * env + (0.58 - 1.26 * hh) + turb;
	// Detached fluttering fire wisps near the top of the plume
	float wisp_cut = smoothstep(0.46, 0.98, hh) * (1.0 - n_shred) * 0.46;
	field -= wisp_cut;
	// Organic ragged root & side erosion so quad borders are completely invisible
	float root_lift = fire_gnoise(vec2(x * 2.4 + sd * 1.3, t * 0.62)) * 0.78 + fire_gnoise(vec2(x * 6.2 - sd, t * 1.25)) * 0.22;
	float root = h - root_lift * 0.20 - (rid - 0.5) * 0.06 + 0.08;
	field -= smoothstep(0.56, 0.96, abs(x)) * 1.65;
	field -= (1.0 - smoothstep(0.0, 0.11, root)) * 1.85;
	field -= smoothstep(0.78, 0.98, h + (n - 0.5) * 0.14) * 1.45;

	float win = (1.0 - smoothstep(0.93, 0.995, abs(x))) * (1.0 - smoothstep(0.90, 0.995, h)) * smoothstep(0.0, 0.02, h);
	// Soft optically-bloomed ragged flame edge (eliminates flat cel-shaded vector outline!)
	float fine = fire_gnoise(Q * vec2(5.6, 4.2) + vec2(sd * 1.9, -t * 2.9));
	float fire_a = smoothstep(-0.075, 0.145, field + (fine - 0.5) * 0.16) * win;

	// Photorealistic internal flame structure: deep crimson turbulent edges, rich fiery orange folds, incandescent gold pockets
	float T = field * 0.78 + 0.24 + (rid - 0.5) * 0.56 * (1.0 - 0.45 * hh) + (n_shred - 0.5) * 0.28;
	// Keep outer edges & upper tips deeply saturated crimson-orange (prevents pale peach washout at night under AgX)
	T -= (1.0 - smoothstep(0.04, 0.46, field)) * 0.18;
	T -= smoothstep(0.45, 0.95, hh) * 0.14;
	T -= (1.0 - smoothstep(0.0, 0.18, root)) * 0.26;
	T += (fine - 0.5) * 0.36 * smoothstep(-0.05, 0.25, field);

	// Billowing dark soot/char pockets interwoven through the upper flame body (key hallmark of real brush/gasoline fire)
	float sn = fire_contrast(fire_fbm(Q * vec2(1.15, 1.05) + vec2(sd * 0.6 + 7.1, -t * 0.42)), 2.2);
	float pocket = smoothstep(0.50, 0.78, sn) * smoothstep(0.16, 0.58, hh) * smoothstep(-0.05, 0.32, field);
	T -= pocket * 0.76;
	// Turbulent openings tear between overlapping flame sheets so background & deeper fire peek through
	fire_a *= 1.0 - smoothstep(0.78, 0.94, sn) * smoothstep(0.28, 0.65, hh) * 0.55;

	vec3 col = fire_blackbody(T) * ik;
	// Warm subsurface glow where bright fire back-lights a dark curling smoke pocket
	col += vec3(0.24, 0.036, 0.004) * pocket * (1.0 - smoothstep(0.0, 0.28, -T)) * ik;

	// Tiny incandescent spark flecks breaking free into the smoke above the flames
	float sp_n = fire_gnoise(Q * vec2(13.5, 9.5) + vec2(sd * 3.7, -t * 4.4));
	float sp_mask = smoothstep(0.84, 0.94, sp_n) * smoothstep(0.25, 0.82, h) * smoothstep(-0.55, 0.08, field) * (1.0 - fire_a) * win;
	col += fire_blackbody(0.88) * sp_mask * 1.45 * ik;
	fire_a = clamp(fire_a + sp_mask * 0.85, 0.0, 1.0);

	// Faint blue oxygen-rich root (pilot flame / gas burner cone)
	float bz = (1.0 - smoothstep(0.0, 0.09, h)) * (1.0 - smoothstep(0.15, 0.60, ex)) * fire_a;
	float bw = clamp(bz * (base_blue * 0.14 + blue_core), 0.0, 1.0);
	col = mix(col, FIRE_BLUE * ik * (0.75 + 0.5 * n), bw * 0.72);
	if (blue_core > 0.01) {
		// blue_core >= ~0.95 is the flamethrower's gas pilot: an electric-blue cone with a white-hot inner tip
		float pilot = smoothstep(0.90, 1.0, blue_core);
		// (pilot: the orange is cut back to a small tip and the cone is a green-leaning blue, because blue blended
		// over orange lands on magenta / lavender under both output transforms)
		// (kept moderate: the filmic transform bleaches a bright saturated blue toward lavender-white)
		vec3 pblue = mix(FIRE_BLUE, vec3(0.06, 0.34, 1.20), pilot);
		col *= mix(1.0, 0.15, pilot * (1.0 - smoothstep(0.62, 0.90, h)));
		float cone = (1.0 - smoothstep(0.05, mix(0.36, 0.82, pilot), h)) * (1.0 - smoothstep(0.10, mix(0.55, 0.75, pilot), abs(xs))) * smoothstep(0.1, 0.5, field);
		col = mix(col, pblue * ik, cone * blue_core * mix(0.80, 0.98, pilot));
		float tip = pilot * (1.0 - smoothstep(0.04, 0.30, h)) * (1.0 - smoothstep(0.0, 0.22, abs(xs))) * smoothstep(0.2, 0.6, field);
		col = mix(col, vec3(0.55, 0.80, 1.30) * ik, tip * 0.55);
	}

	// Rich rolling dark soot smoke billowing above and around the tips, underlit glowing orange from the blaze below
	float sh = smoothstep(0.22, 0.64, h) * (1.0 - smoothstep(0.84, 0.995, h));
	float smoke_n = fire_contrast(fire_fbm2(Q * 0.68 + vec2(sd * 0.5, -t * 0.28)), 2.1);
	float smoke_f = smoothstep(0.32, 0.66, smoke_n) * smoothstep(-1.45, 0.05, field) * (1.0 - smoothstep(0.34, 0.92, abs(xs)));
	float smoke = sh * smoke_f * smoke_mix * win * (1.0 - smoothstep(0.58, 0.96, abs(x))) * (1.0 - fire_a);
	vec3 soot = mix(vec3(0.026, 0.023, 0.022), vec3(0.22, 0.064, 0.014), smoothstep(-0.38, 0.04, field));

	float a = clamp(max(fire_a, smoke * 0.74), 0.0, 1.0);
	float fw = fire_a / max(a, 0.001);
	return vec4(mix(soot, col, clamp(fw, 0.0, 1.0)), a);
}

vec3 plume_frame(float f, vec2 cuv) {
	// 4 x 8 seamless looping wide-base practical gasoline fire atlas (32 frames, 256 x 128 px each)
	// (the texture file is still called fire_plume_sheet_64.png; it has never held 64 frames)
	f = mod(f, 32.0);
	vec2 cell = vec2(mod(f, 4.0), floor(f * 0.25));
	return texture(plume_tex, (cell + cuv) * vec2(0.25, 0.125)).rgb;
}

// Rising fire from the wide-base practical gasoline video plate. Returns premultiplied RGB + luminous occlusion alpha
// so thin fiery tongues & sparks glow semi-additively while dense hot cores & soot smoke properly occlude!
vec4 flame_plume(vec2 uv, float t, out float out_occ) {
	float sd = phase_seed;
	float ik = pow(max(intensity, 0.0), 0.65);
	float h = 1.0 - uv.y; // 0 at the fuel surface, 1 at top
	vec2 cuv = uv;
	if (flip_x < 0.0) {
		cuv.x = 1.0 - cuv.x;
	}
	// Per-card framing of the plate: each card shows its own window (a different horizontal stretch and shift, a
	// different slice of the plate's base cropped away), so neighbouring cards never repeat one silhouette and the
	// plate's own level base line never lands on the same height twice
	float r_shift = fract(sd * 0.173);
	float r_str = fract(sd * 0.417 + 0.31);
	float r_crop = fract(sd * 0.731 + 0.57);
	cuv.x = (cuv.x - 0.5) * mix(0.80, 1.04, r_str) + 0.5;
	cuv.x = clamp(cuv.x + (r_shift - 0.5) * 0.14 * (1.0 - abs(uv.x - 0.5) * 1.4), 0.01, 0.99);
	cuv.y *= 1.0 - mix(0.035, 0.14, r_crop);
	vec2 w = vec2(fire_gnoise(vec2(uv.x * 3.2 + sd, h * 2.4 - t * 1.4)), fire_gnoise(vec2(uv.x * 2.6 - sd, h * 2.1 - t * 1.2) + 5.3)) - 0.5;
	cuv += w * vec2(0.036, 0.024) * smoothstep(0.04, 0.55, h);
	// Ground-licking variant: focus on the roaring wide lower base of the gasoline fire wall
	cuv.y = mix(cuv.y, 0.34 + cuv.y * 0.66, low_lick);
	cuv = clamp(cuv, vec2(0.008), vec2(0.992));

	// Sub-texel micro-turbulence: the 256 x 128 plate cells are magnified ~6x on a close card, so a high-frequency
	// rising warp and a ridged micro-flame field are layered over them (razor-sharp licks and filaments at 1.5 m
	// instead of smeared texels). Both are world-rate procedural noise advected up with the flame.
	vec2 mq = vec2(uv.x * 22.0 + sd * 1.3, h * 17.0 - t * 4.6);
	float micro_w = fire_gnoise(mq * 0.55 + vec2(0.0, -t * 0.8)) - 0.5;
	cuv += vec2(micro_w * 0.010, (fire_gnoise(mq * 0.5 + 3.7) - 0.5) * 0.006) * smoothstep(0.05, 0.5, h);
	cuv = clamp(cuv, vec2(0.008), vec2(0.992));
	float ff = TIME * plume_fps * (0.72 + 0.06 * flame_speed) + sd * 9.71;
	float fa = floor(ff);
	vec3 tex = mix(plume_frame(fa, cuv), plume_frame(fa + 1.0, cuv), smoothstep(0.0, 1.0, fract(ff)));
	float lum = max(tex.r, max(tex.g, tex.b));
	float fine = fire_gnoise(vec2(uv.x * 8.5 - sd, h * 6.5 - t * 2.8));
	float micro = fire_ridged(mq + vec2(micro_w * 1.4, 0.0));
	float micro2 = fire_gnoise(mq * 2.3 + vec2(sd, -t * 2.2));
	// Close-up detail: when a card is magnified (1-2 m away, plate texels several pixels wide) a second, finer ridged
	// octave carves crisp internal tendrils and the filament contrast rises; far away it stays out (no shimmer)
	float mag = 1.0 - smoothstep(0.0025, 0.012, fwidth(uv.y));
	float micro3 = fire_ridged(mq * 2.6 + vec2(micro_w * 2.2 + sd, -t * 3.1));
	float fil = fire_contrast(micro * 0.6 + micro3 * 0.4, 1.0 + 1.4 * mag);
	lum *= 0.80 + 0.22 * fine + mix(0.30, 0.62, mag) * (fil - 0.45) + 0.10 * (micro2 - 0.5);

	// Deep turbulent base erosion. The bottom 28 % and both sides of every card are eaten away by flowing
	// multi-octave noise that rides up with the flame, over a curved footprint (the root line bows up toward the
	// sides: a flame stands on a round patch of fuel, never on a ruler). The lowest 9 % is always clear, so a card on
	// a floor, a wall, a body or a burner can never show a straight horizontal bottom edge or a clipped base line.
	float ex = abs(uv.x - 0.5) * 2.0;
	float e1 = fire_fbm2(vec2(uv.x * 2.6 + sd * 1.7, h * 1.9 - t * 0.85));
	float e2 = fire_gnoise(vec2(uv.x * 6.5 - sd * 0.9, h * 4.6 - t * 1.9));
	float er = e1 * 0.56 + e2 * 0.30 + fine * 0.14;
	float foot = 0.085 + 0.13 * ex * ex + 0.03 * sin(uv.x * 9.0 + sd * 5.0);
	float base_h = clamp(foot + (er - 0.42) * 0.40, 0.075, 0.28);
	float base_curve = smoothstep(base_h - 0.03, base_h + 0.07, h) * smoothstep(0.03, 0.08, h);
	float x_fade = 1.0 - smoothstep(0.56, 0.97, ex + (er - 0.5) * 0.36 + (1.0 - smoothstep(0.0, 0.30, h)) * 0.10);
	float win = x_fade * (1.0 - smoothstep(0.84, 0.995, h)) * base_curve;
	float edge_env = 1.0;
	if (edge_erode > 0.001) {
		// Smooth elliptical envelope (wider at the root, tapering up), eaten by flowing turbulence and broken by an
		// angular noise around it: no straight card edge and no diagonal min() seam can survive on any of the 4 sides
		vec2 eq = vec2((uv.x - 0.5) * 2.0 / mix(1.0, 0.78, smoothstep(0.2, 1.0, h)), (h - 0.42) * 1.72);
		float er_r = length(eq);
		float ea = atan(eq.y, eq.x);
		float en = e1 * 0.55 + e2 * 0.30 + micro2 * 0.15;
		float ang_n = fire_gnoise(vec2(cos(ea) * 1.9 + sd, sin(ea) * 1.9 - t * 0.6));
		float env = 1.0 - smoothstep(0.46, 0.90, er_r + (en - 0.5) * 0.36 + (ang_n - 0.5) * 0.24);
		edge_env = mix(1.0, env, edge_erode);
		win *= edge_env;
	}
	// Guaranteed noise-free border taper on all 4 quad sides so negative noise offsets can never touch a card edge
	float safe_x = 1.0 - smoothstep(0.68, 0.94, ex);
	float safe_top = 1.0 - smoothstep(0.76, 0.95, h);
	float safe_bot = smoothstep(0.03, 0.10, h);
	float safe_box = safe_x * safe_top * safe_bot;
	win *= safe_box;
	// alpha edge follows the micro field: crisp torn flame outlines, no soft texel ramp
	float fire_a = smoothstep(0.05, 0.28, lum + (micro2 - 0.5) * 0.08) * win;

	// Blackbody heat ramp: preserve crisp fiery white-gold lower core -> rich orange tongues -> deep crimson tips
	float T = pow(lum, 1.18) * 0.96 - smoothstep(0.46, 0.95, h) * 0.18 + (fine - 0.5) * 0.10;
	vec3 col = fire_blackbody(T) * mix(0.92, ik, 0.30);
	// Faint blue oxygen-rich vapour root along the burning fuel base
	float bz = (1.0 - smoothstep(0.0, 0.08, h)) * x_fade * fire_a;
	col = mix(col, FIRE_BLUE * ik * 0.72, clamp(bz * (base_blue * 0.12 + blue_core), 0.0, 1.0) * 0.62);

	// Subtle optical lens halo (keeps WebGL2 fire glowing warmly without washing out high-contrast tongue detail!)
	vec2 hq = vec2((uv.x - 0.5) * 2.0, (h - 0.34) * 1.45);
	float halo_r = length(hq);
	float halo_shape = (1.0 - smoothstep(0.12, 1.0, halo_r)) * smoothstep(0.0, 0.16, h) * edge_env * safe_box;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float halo_k = 0.095 * clamp(intensity, 0.0, 1.4);
#else
	float halo_k = 0.018 * clamp(intensity, 0.0, 1.4);
#endif
	vec3 halo_rgb = vec3(1.0, 0.30, 0.03) * halo_shape * halo_shape * halo_k * (0.85 + 0.15 * fine);

	// Smoke has its own narrowing cross-section, even on cards without flame edge erosion.
	float smoke_n = fire_contrast(fire_fbm2(vec2(uv.x * 2.2 + sd * 0.5, h * 1.7 - t * 0.55)), 2.1);
	vec2 sq = vec2((uv.x - 0.5) * 2.25 / mix(1.0, 0.62, smoothstep(0.35, 0.90, h)), (h - 0.60) * 3.1);
	float smoke_r = length(sq) + (smoke_n - 0.5) * 0.42 + (e1 - 0.5) * 0.30;
	float smoke_env = (1.0 - smoothstep(0.28, 0.85, smoke_r)) * smoothstep(0.32, 0.58, h) * safe_x * safe_top * edge_env;
	float smoke_a = smoothstep(0.34, 0.68, smoke_n) * smoke_mix * smoke_env * (1.0 - fire_a * 0.85);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	smoke_a *= 0.18 * (1.0 - smoothstep(0.45, 1.0, v_elev));
#else
	smoke_a *= 0.68;
#endif
	vec3 soot = mix(vec3(0.020, 0.018, 0.018), vec3(0.24, 0.068, 0.012), (1.0 - smoothstep(0.38, 0.82, h)) * 0.75);

	// Energy-conserving premultiplied fire: thin tips glow gently semi-additively, while overlapping layers converge
	// cleanly to rich saturated orange/gold/crimson detail instead of blowing out into flat white fog!
	float fire_occ = fire_a * mix(0.62, 0.92, smoothstep(0.22, 0.82, lum));
	vec3 premul_rgb = soot * smoke_a + col * fire_a * (1.0 - smoke_a * 0.40) + halo_rgb;
	out_occ = clamp(smoke_a + fire_occ * (1.0 - smoke_a), 0.0, 0.96);
	float vis_mask = max(out_occ, max(premul_rgb.r, max(premul_rgb.g, premul_rgb.b)));
	return vec4(premul_rgb, vis_mask);
}

// Burning ground fuel bed: feathered dark scorched soot, dense boiling low flames & fine glowing cinders (ZERO lava cracks!).
vec4 fuel_sheet(vec2 uv, float t, float top_k) {
	vec2 p = (uv - 0.5) * 2.0;
	float r = length(p);
	float sd = phase_seed;
	float ik = pow(max(intensity, 0.0), 0.65);

	// Irregular splashing fuel perimeter that spreads outward and recedes organically as fuel burns off
	float edge_n = fire_fbm2(p * 1.45 + vec2(sd * 1.7, sd));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float edge_fine = 0.5;
#else
	float edge_fine = fire_gnoise(p * 3.8 - vec2(sd, sd * 2.1));
#endif
	float spread = mix(0.28, 0.88, fuel_coverage) * mix(0.52, 1.0, fade_alpha);
	float edge_r = spread * (0.78 + (edge_n - 0.5) * 1.05 + (edge_fine - 0.5) * 0.22);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// deeply feathered outline: the wet film thins out over ~a third of the radius instead of a cut-out edge
	float pool = 1.0 - smoothstep(edge_r - 0.52, edge_r + 0.10, r + (edge_n - 0.5) * 0.12);
#else
	float pool = 1.0 - smoothstep(edge_r - 0.34, edge_r + 0.06, r);
#endif
	if (use_wall_clear > 0.5) {
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.78539816;
			float proj = dot(p, vec2(cos(a), sin(a))) + (edge_n - 0.5) * 0.10;
			float c = wall_clear[k] - 0.03;
			pool *= 1.0 - smoothstep(c - 0.16, c + 0.02, proj);
		}
	}
	pool *= 1.0 - smoothstep(0.86, 0.99, max(abs(p.x), abs(p.y)));
	if (pool <= 0.001) {
		return vec4(0.0);
	}

	vec2 m = p * sheet_half_m;
	vec2 q = m * 1.35 + vec2(sd * 0.37, sd * 0.11);
	vec2 w = vec2(
		fire_fbm2(q * 0.60 + vec2(0.0, t * 0.38)),
		fire_fbm2(q * 0.60 + vec2(5.2, 1.3) - vec2(t * 0.32, 0.0))
	) - 0.5;
	float interior = 1.0 - smoothstep(edge_r * 0.12, edge_r * 0.90, r);

	// Swirling ground-hugging flames boiling over the whole fuel surface, densest in the middle: seen from above the
	// bed itself is a solid roaring surface, so the pool never reads as a ring of cards round an empty sheet
	float n = fire_contrast(fire_fbm(q + w * 2.6 + vec2(t * 0.18, -t * 0.56)), 2.5);
	float flick = fire_ridged(m * 2.6 + w * 1.7 - vec2(0.0, t * 1.65));
	float fl = (n - 0.70 + 0.28 * interior) * 2.2 + (flick - 0.45) * 0.60;
	fl -= (1.0 - pool) * 1.35 + (1.0 - fade_alpha) * 0.55;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// No flat orange puddle: on this renderer the low flames are only scattered dancing licks (thinned hard, broken
	// by fast flicker noise, feathered), the standing flame cards carry the fire, and the bed below reads as a dark
	// wet char film with embers
	// Looking steeply down (the standing cards have handed the view over, see fragment) the bed becomes the solid
	// boiling flame surface instead: scattered licks over a black film read from above as a patchwork with voids
	fl -= 0.34 * (1.0 - top_k);
	fl += (flick - 0.5) * 0.35 * (1.0 - top_k);
	// Straight down (75-90 deg) the gaps between the boiling flames still left ~44 % black voids: lift the whole
	// burning core so the low flames close up into one continuous blaze over the fuel
	float core_k = top_k * smoothstep(0.12, 0.62, pool);
	fl += 0.30 * core_k;
	float fire_a = mix(smoothstep(-0.16, 0.30, fl) * smoothstep(0.30, 0.62, fire_gnoise(m * 3.4 + vec2(t * 1.9, -t * 2.6))),
			smoothstep(-0.10, 0.18, fl), top_k);
#else
	float fire_a = smoothstep(-0.10, 0.18, fl);
#endif
	// Low flames on the fuel stay in the deep orange-red of the ramp: the hot gold belongs to the standing flames.
	// (Up at gold / white the wide flat sheet bleached to a milky peach swirl under the tonemapper.)
	vec3 fcol = fire_blackbody(clamp(fl * 0.46 + 0.06 + (flick - 0.5) * 0.24, 0.0, 0.52)) * ik * 0.82;

	// Wet-charred fuel surface: a near-black film (dark enough to read as burnt liquid on wood, concrete or snow) with
	// only a little warm underlight from the flames standing on it (NO magma cracks, no orange paint)
	float near = smoothstep(-0.65, 0.08, fl);
	float soot_var = fire_fbm2(m * 2.2 + vec2(sd * 1.9, 3.3));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// lifted a little so the charred wet film survives the crushed toe, with blistered char flakes
	float flake = smoothstep(0.55, 0.75, fire_gnoise(m * 9.0 + vec2(sd * 3.1, 1.7)));
	vec3 bed = mix(vec3(0.030, 0.024, 0.020), vec3(0.060, 0.044, 0.034), soot_var) * (1.0 - 0.45 * flake)
		+ vec3(0.20, 0.050, 0.008) * near * pool * (0.10 + 0.16 * interior + 0.55 * top_k);
	// ...and between them the fuel itself glows: from above a burning napalm bed is a sheet of deep crimson to amber
	// heat (marbled by the same turbulence), never a black film with holes
	vec3 hot_bed = fire_blackbody(clamp(0.08 + 0.20 * n + 0.10 * flick + 0.06 * interior, 0.0, 0.40)) * ik * 0.78;
	bed = mix(bed, hot_bed, core_k);
#else
	vec3 bed = mix(vec3(0.010, 0.008, 0.007), vec3(0.030, 0.021, 0.016), soot_var)
		+ vec3(0.20, 0.045, 0.006) * near * pool * (0.16 + 0.26 * interior);
#endif
	// Gloss: stretched amber glints of the fire above sliding over the wet film
	float film = fire_gnoise(m * vec2(3.1, 7.4) + w * 3.0 + vec2(t * 0.22, sd));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// wet fuel catches the firelight in long stretched amber glints over the whole film, not only beside a flame
	float gloss = smoothstep(0.60, 0.88, film) * pool * (0.35 + 0.65 * near);
	bed += fire_blackbody(0.42) * gloss * 0.22;
#else
	float gloss = smoothstep(0.64, 0.90, film) * near * pool;
	bed += fire_blackbody(0.50) * gloss * 0.30;
#endif

	// Crisp dancing embers: hard-edged pinpricks that wink on and off as the fuel film boils
	float pulse = 0.50 + 0.50 * fire_gnoise(m * 1.8 + vec2(t * 0.45, -t * 0.30));
	float wink = smoothstep(0.30, 0.62, fire_gnoise(m * 4.2 + vec2(t * 1.7, -t * 1.2)));
	float cinder_big = smoothstep(0.83, 0.90, fire_gnoise(m * 6.8 + vec2(sd, t * 0.08))) * pool * (1.0 - fire_a) * wink;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// crisp scattered molten embers (two sizes, one LUT fetch each)
	float cinder_tiny = smoothstep(0.84, 0.90, fire_gnoise(m * 14.0 - vec2(sd * 2.1, t * 0.14))) * pool * (1.0 - fire_a) * wink;
	vec3 ember = fire_blackbody(0.40 + 0.25 * pulse) * cinder_big * 1.05
		+ fire_blackbody(0.55 + 0.22 * pulse) * cinder_tiny * 1.10;
#else
	float cinder_tiny = smoothstep(0.86, 0.92, fire_gnoise(m * 14.0 - vec2(sd * 2.1, t * 0.14))) * pool * (1.0 - fire_a) * wink;
	vec3 ember = fire_blackbody(0.34 + 0.24 * pulse) * cinder_big * 0.85
		+ fire_blackbody(0.55 + 0.25 * pulse) * cinder_tiny * 1.25;
#endif

	// Feathered edge so the stain blends into snow, wood, concrete or carpet; dense in the body so it reads as a film
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float bed_a = smoothstep(0.02, 0.85, pool) * (0.66 + 0.24 * soot_var) * mix(0.60, 1.0, fade_alpha);
	// the burning core covers the floor (and any blood on it) completely when seen from above
	bed_a = mix(bed_a, smoothstep(0.04, 0.50, pool) * 0.97 * mix(0.60, 1.0, fade_alpha), core_k);
#else
	float bed_a = smoothstep(0.04, 0.72, pool) * (0.60 + 0.26 * soot_var) * mix(0.60, 1.0, fade_alpha);
#endif

	// Subtle warm amber ground bounce hugging the fuel outline (it used to be a milky red-orange disc as wide as the
	// whole sheet). The surrounding floor is lit by the real firelight, not by this term.
	float spill_r = 1.0 - smoothstep(edge_r * 0.50, edge_r + 0.26, r);
	vec3 floor_spill = vec3(0.34, 0.115, 0.016) * spill_r * spill_r * 0.20 * ik * fade_alpha;
	vec3 flame_rgb = fcol * (fire_a * pool);
	vec3 premul = (bed + ember * ik) * bed_a * (1.0 - fire_a * pool * 0.7) + flame_rgb + floor_spill;
	float occ = clamp(bed_a + fire_a * pool * 0.45 * (1.0 - bed_a), 0.0, 0.93);
	// Pack premultiplied RGB with occ in alpha (fragment handles ground_fire_mode directly as premul)
	return vec4(premul, occ);
}

// Rolling procedural turbulent napalm fireball / flamethrower billow (zero flipbook grid!).
vec4 napalm_ball(vec2 uv, float t) {
	vec2 p_raw = (uv - 0.5) * 2.0;
	float spin_dir = (fract(phase_seed * 0.37) > 0.5) ? 1.0 : -1.0;
	float ang = phase_seed * 2.4 + t * 0.62 * spin_dir;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 p = mat2(vec2(ca, sa), vec2(-sa, ca)) * p_raw;
	float rad = length(p_raw);
	vec2 warp = vec2(
		fire_fbm2(p * 2.2 + vec2(t * 0.58, -t * 0.92)),
		fire_fbm2(p * 2.2 + vec2(-t * 0.64, t * 0.78) + 5.2)
	) - 0.5;
	float n1 = fire_contrast(fire_fbm(p * 2.8 + vec2(warp.y, -warp.x) * 2.6 + warp * 1.4 - vec2(0.0, t * 1.15)), 2.45);
	float rid = fire_ridged(p * 3.4 + warp * 1.9 - vec2(0.0, t * 1.30));
	// (one LUT fetch on Compatibility: the second octave band costs nothing there and is what tears the outline)
	float n2 = fire_contrast(fire_fbm(p * 5.8 - warp * 1.8 + vec2(t * 0.72, -t * 1.65)), 2.40);
	float turb = n1 * 0.58 + n2 * 0.26 + rid * 0.16;

	// Exploding liquid fire, never a sphere: the outline is torn by flowing turbulence, flung out into jagged radial
	// tongues and splash fingers (ridged noise over angle, streaming outward), and it shreds into holes as it ages
	float f_ang = atan(p_raw.y, p_raw.x);
	float fingers = fire_ridged(vec2(f_ang * 2.6 + phase_seed * 1.7, rad * 2.4 - t * 2.4));
	float rad_w = rad + (n1 - 0.5) * 0.62 + (rid - 0.5) * 0.30 + (n2 - 0.5) * 0.22 - fingers * fingers * 0.42 * smoothstep(0.15, 0.7, rad);
	float shape = clamp(1.0 - rad_w * (0.98 + 0.14 * age_norm), 0.0, 1.0);
	shape -= smoothstep(0.15, 0.85, age_norm) * (1.0 - turb) * 0.55;
	float heat_raw = shape * 1.56 - (1.0 - turb) * 0.86;
	float heat = clamp(pow(max(heat_raw, 0.0), 1.04), 0.0, 1.0);
	// Young muzzle napalm burns incandescent gold-orange; ages into deep crimson-orange then thick oily smoke
	heat *= mix(1.04, 0.22, smoothstep(0.24, 0.92, age_norm));
	// feathered, noise-broken edge (a hard iso-line around a smooth envelope is what read as a glowing ball)
	float fire_a = smoothstep(0.03, 0.34, heat) * (0.72 + 0.28 * smoothstep(0.35, 0.65, n2));
	vec3 col = fire_blackbody(clamp(heat * 0.94 + (rid - 0.45) * 0.24, 0.0, 1.0)) * intensity;
	if (blue_core > 0.01) {
		float core = (1.0 - smoothstep(0.0, 0.42, rad)) * smoothstep(0.10, 0.65, heat);
		col = mix(col, FIRE_BLUE * intensity, core * blue_core * 0.82);
	}
	if (nozzle_core > 0.01) {
		// Pressurised fuel leaving the nozzle: a dense incandescent white-hot core with a faint pale-cyan rim (the
		// first ~0.14 s of flight), cooling into saturated gold and amber further down the stream
		float core_r = 1.0 - smoothstep(0.0, 0.46, rad_w);
		float hot = core_r * smoothstep(0.10, 0.45, heat_raw) * nozzle_core;
		col = mix(col, vec3(1.0, 0.88, 0.60) * intensity * 1.15, hot * 0.72);
		float rim = smoothstep(0.30, 0.50, rad_w) * (1.0 - smoothstep(0.50, 0.70, rad_w)) * fire_a;
		col = mix(col, vec3(0.70, 0.84, 1.0) * intensity, rim * nozzle_core * 0.14);
		fire_a = max(fire_a, hot * 0.9);
	}
	// Thick dark-brown oily napalm smoke curling around cooling edges & tail
	float smoke_env = clamp(1.0 - mix(rad, rad_w, 0.7) * (0.90 + 0.06 * age_norm), 0.0, 1.0);
	float smoke = smoothstep(0.06, 0.46, smoke_env * (0.42 + turb * 0.95)) * smoke_mix * (1.0 - fire_a * 0.85);
	vec3 soot = mix(vec3(0.024, 0.021, 0.020), vec3(0.24, 0.065, 0.012), smoothstep(0.0, 0.22, heat));
	float a = clamp(max(fire_a, smoke * 0.88), 0.0, 1.0) * (1.0 - smoothstep(0.84, 1.0, rad));
	float fw = fire_a / max(a, 0.001);
	return vec4(mix(soot, col, clamp(fw, 0.0, 1.0)), a);
}

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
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
#endif

// Volumetric rolling smoke plume rising above burning pools: thick oily dark soot on top, fire-underlit orange on bottom!
vec4 smoke_plume(vec2 uv, float t) {
	vec2 p_raw = (uv - 0.5) * 2.0;
	float rad = length(p_raw);
	float sd = phase_seed;
	vec2 warp = vec2(
		fire_fbm2(p_raw * 1.9 + vec2(sd, -t * 0.42)),
		fire_fbm2(p_raw * 1.9 + vec2(4.7 + sd, t * 0.36))
	) - 0.5;
	float n = fire_contrast(fire_fbm(p_raw * 2.4 + vec2(warp.y, -warp.x) * 1.8 - vec2(0.0, t * 0.65)), 2.2);
	float rad_w = rad + (n - 0.5) * 0.42;
	float env = 1.0 - smoothstep(0.28, 0.96, rad_w);
	float a = smoothstep(0.10, 0.62, env * (0.48 + n * 0.85)) * smoke_mix * (1.0 - smoothstep(0.86, 1.0, rad));
	// Warm firelight scattering on the underside of the rolling smoke cloud facing the flames below
	float h_inv = clamp(uv.y, 0.0, 1.0); // 1 near bottom of quad (closest to fire), 0 near top
	float underlit = smoothstep(0.32, 0.95, h_inv) * (0.45 + 0.55 * n) * clamp(intensity, 0.0, 1.5);
	vec3 dark_soot = mix(vec3(0.022, 0.020, 0.020), vec3(0.055, 0.048, 0.045), n);
	vec3 lit_soot = vec3(0.42, 0.115, 0.018);
	vec3 col = mix(dark_soot, lit_soot, clamp(underlit * 0.78, 0.0, 0.88));
	return vec4(col, a);
}

void fragment() {
	// Napalm billows and smoke plumes are round: their alpha is exactly 0 outside the unit circle of the quad
	// ((1 - smoothstep(0.84|0.86, 1.0, rad)) factor), so those corner pixels (~21% of every quad) are discarded
	// before any noise is evaluated. Flame tongues and fuel sheets keep their own envelopes.
	bool round_mode = smoke_plume_mode > 0.5 || (ground_fire_mode <= 0.5 && jet_mode > 0.5
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		&& has_fire_tex <= 0.5
#endif
	);
	if (round_mode && dot(UV - 0.5, UV - 0.5) >= 0.25) {
		discard;
	}
	float t = TIME * flame_speed * 0.5 + phase_seed * 17.3;
	float vf = 1.0;
	if (view_fade > 0.5) {
		// Smooth grazing-angle fade on world-anchored 3D crossed fire planes (eliminates edge slicing when orbiting!)
		float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		vf = smoothstep(0.14, 0.52, ndv);
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	if (use_plume > 0.5 && billboard_y > 0.5 && jet_mode < 0.5) {
		// Seen from above a tall plume card lies back as a flat cut-out over the pool (with its soot reading as black
		// holes): it hands the view over to the fuel bed below as the camera climbs, gone completely by ~60 deg (the
		// old 22 % residue still tiled the pool into a flat patchwork with black voids)
		vf *= 1.0 - smoothstep(0.60, 1.05, v_elev);
	}
#endif
	float w_fade = fade_alpha * vf;
	if (smoke_plume_mode > 0.5) {
		vec4 res = smoke_plume(UV, t);
		float a = res.a * w_fade;
		if (a < 0.012) {
			discard;
		}
		ALBEDO = res.rgb * a;
		ALPHA = a;
	} else if (ground_fire_mode > 0.5) {
		float top_k = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		top_k = smoothstep(0.62, 0.92, abs(dot(normalize(NORMAL), normalize(VIEW))));
#endif
		vec4 res = fuel_sheet(UV, t, top_k);
		vec3 premul = res.rgb * w_fade;
		float a = res.a * w_fade;
		if (a < 0.006 && max(premul.r, max(premul.g, premul.b)) < 0.008) {
			discard;
		}
		ALBEDO = premul;
		ALPHA = a;
	} else if (jet_mode > 0.5) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec4 res = napalm_ball(UV, t);
#else
		vec4 res = (has_fire_tex > 0.5) ? napalm_sheet(UV, t) : napalm_ball(UV, t);
#endif
		float a = res.a * w_fade;
		if (a < 0.012) {
			discard;
		}
		// Luminous premultiplied fireball: hot bright regions glow semi-additively instead of opaque paint
		float luma = max(res.r, max(res.g, res.b));
		ALBEDO = res.rgb * a;
		ALPHA = a * mix(0.88, 0.52, smoothstep(0.25, 0.95, luma));
	} else if (use_plume > 0.5) {
		float occ = 0.0;
		vec4 res = flame_plume(UV, t, occ);
		vec3 premul = res.rgb * w_fade;
		float a = occ * w_fade;
		if (res.a * w_fade < 0.008) {
			discard;
		}
		ALBEDO = premul;
		ALPHA = a;
	} else {
		vec4 res = flame_tongue(UV, t);
		float a = res.a * w_fade;
		if (a < 0.012) {
			discard;
		}
		float luma = max(res.r, max(res.g, res.b));
		ALBEDO = res.rgb * a;
		ALPHA = a * mix(0.86, 0.48, smoothstep(0.25, 0.95, luma));
	}
}
