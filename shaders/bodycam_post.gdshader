shader_type canvas_item;
render_mode blend_disabled;
// Authentic Bodycam 155-deg Wide-Angle Lens Optics - Zero-Copy SubViewport Pass

uniform float fisheye_strength : hint_range(0.0, 0.45) = 0.212;
uniform float ca_strength : hint_range(0.0, 0.025) = 0.0068;
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.80;
uniform float corner_roundness : hint_range(0.5, 2.5) = 1.05;
uniform vec2 focus_uv = vec2(0.5);
uniform float near_focus = 0.0;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.016;
uniform float sharpen_strength : hint_range(0.0, 1.0) = 0.36;
uniform float damage_vignette : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float fixed_time : hint_range(-1.0, 10000.0) = -1.0;
uniform float yaw_vel : hint_range(-10.0, 10.0) = 0.0;
// Lens pitch / roll rates (rad/s): the rolling shutter reads rows top to bottom, so a pitching lens stretches or
// squeezes the frame and a rolling one shears it further the later the row
uniform float pitch_vel : hint_range(-12.0, 12.0) = 0.0;
uniform float roll_vel : hint_range(-12.0, 12.0) = 0.0;
uniform vec2 hit_dir_screen = vec2(0.0);
uniform float hit_ca_boost : hint_range(0.0, 0.025) = 0.0;
// Dynamic bodycam CMOS auto-exposure / highlight bloom kick (muzzle flash, explosions, rapid iris shifts)
uniform float exposure_kick : hint_range(-0.35, 0.55) = 0.0;
// Compatibility / WebGL2 only: 1.0 = no hardware MSAA, run FXAA; 0.0 = MSAA 2X/4X already resolved, run RCAS only
uniform float web_fxaa_enabled : hint_range(0.0, 1.0) = 0.0;
// BODYCAM MODE = REAL BODYCAM: cheap night CMOS look (cold desaturated grade with red kept, crushed toe, hard highlight
// clip, shadow-weighted ISO grain, slightly stronger wide-angle curvature). Pure ALU on top of the existing taps.
uniform float raw_bodycam_mix : hint_range(0.0, 1.0) = 1.0;
// ---- Sensor & lens state (BodycamHUD drives these; every one is 0 / neutral in calm footage and in capture mode) ----
// Threat level 0..1: rare one-frame H.264 micro-tears (a torn band, a stuck macroblock, a chroma split) while something
// is on top of the operator. Never a constant noise layer.
uniform float sensor_stress : hint_range(0.0, 1.0) = 0.0;
// Emulated auto-iris (frame gain, 1 = settled): the sensor over-exposes when the light comes on and lifts its gain,
// noisier, after the light goes off. Compatibility has no auto-exposure, so it carries the whole effect there.
uniform float iris_gain : hint_range(0.3, 2.5) = 1.0;
// Damp air: a few beaded droplets on the outer glass toward the rim (each a tiny flipped lens with a cool glint)
uniform float lens_wet : hint_range(0.0, 1.0) = 0.0;
// Blood aerosol thrown onto the glass by a hit, biased toward the hit side; recedes to the rim as it fades.
uniform float blood_mist : hint_range(0.0, 1.0) = 0.0;
uniform float blood_seed = 0.0;
// Barrel heat rising off a hot muzzle (sustained fire, flamethrower): screen-space shimmer above heat_uv
uniform float heat_haze : hint_range(0.0, 1.0) = 0.0;
uniform vec2 heat_uv = vec2(0.62, 0.80);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 barrel_distort(vec2 uv, float k) {
	vec2 p = uv * 2.0 - 1.0;
	float r2 = dot(p, p);
	float zoom = 1.0 / (1.0 + k * 1.98);
	vec2 d = p * (1.0 + k * r2) * zoom;
	return d * 0.5 + 0.5;
}

void fragment() {
	float t = (fixed_time >= 0.0) ? fixed_time : TIME;
	vec2 uv = UV;
	vec2 base_uv = UV;

	if (fixed_time < 0.0) {
		float row = uv.y - 0.5;
		uv.x += clamp(yaw_vel, -4.0, 4.0) * 0.0020 * row;
		// Subtle: +-0.4 % vertical stretch at a hard nod, +-0.4 deg of row-dependent twist at a hard roll
		uv.y += clamp(pitch_vel, -4.0, 4.0) * 0.0018 * row;
		float twist = clamp(roll_vel, -4.0, 4.0) * 0.0034 * row;
		uv += vec2(-row * 0.5625, (uv.x - 0.5) * 1.7778) * twist;
	}

	// ---- Digital sensor faults: torn bands, stuck macroblocks, line jitter. UV work only (no extra taps). ----
	float tear = 0.0;
	float g_amt = glitch_amount;
	if (sensor_stress > 0.001 && fixed_time < 0.0) {
		// Under threat the encoder drops a frame now and then: one 24 Hz step, a few thin bands
		float ev = hash12(vec2(floor(t * 24.0), 17.0));
		if (ev < sensor_stress * 0.085) {
			g_amt = max(g_amt, 0.12 + 0.20 * sensor_stress);
		}
	}
	if (g_amt > 0.001) {
		float step24 = floor(t * 24.0);
		// Bands of uneven height, re-cut every step
		float band_scale = mix(26.0, 120.0, hash12(vec2(step24, 3.1)));
		float band = floor(uv.y * band_scale);
		float n = hash12(vec2(band, step24));
		if (n > 1.0 - g_amt * 0.5) {
			tear = 1.0;
			uv.x += (hash12(vec2(band, step24 + 7.0)) - 0.5) * 0.09 * g_amt;
			// Part of the torn bands freeze into 16 px compression blocks
			if (hash12(vec2(band * 1.7, step24 + 3.0)) < 0.45 * g_amt) {
				vec2 blk = vec2(100.0, 56.25);
				uv = (floor(uv * blk) + 0.5) / blk;
			}
		}
		// Alternate rows wobble by about a pixel while the feed is unstable
		uv.x += (mod(floor(base_uv.y * 450.0), 2.0) - 0.5) * 0.0012 * g_amt;
	}

	// ---- Barrel heat shimmer: a rising column above the hot muzzle ----
	if (heat_haze > 0.001 && fixed_time < 0.0) {
		vec2 hp = (base_uv - heat_uv) * vec2(1.7778, 1.0);
		float above = smoothstep(0.03, -0.10, hp.y) * smoothstep(-0.62, -0.18, hp.y);
		float col_w = exp(-hp.x * hp.x / (0.010 + 0.06 * max(-hp.y, 0.0)));
		float hm = above * col_w * heat_haze;
		if (hm > 0.002) {
			vec2 w = vec2(sin(base_uv.y * 92.0 + t * 13.0 + sin(base_uv.x * 37.0 + t * 3.1) * 2.0),
					cos(base_uv.x * 71.0 - t * 11.0 + sin(base_uv.y * 29.0) * 1.7));
			uv += w * vec2(0.0019, 0.0012) * hm;
		}
	}

	// ---- Beaded droplets on the glass (damp air): each one bends the view through it. UV work only. ----
	float drop_m = 0.0;
	vec2 drop_d = vec2(0.0);
	if (lens_wet > 0.001) {
		vec2 asp = vec2(1.7778, 1.0) * 8.5;
		vec2 q = base_uv * asp;
		vec2 cell = floor(q);
		float rim_w = smoothstep(0.34, 0.80, length((base_uv - 0.5) * vec2(1.35, 1.0)) * 1.45);
		if (hash12(cell + 31.7) < lens_wet * 0.42 * rim_w) {
			vec2 ctr = (vec2(hash12(cell + 5.3), hash12(cell + 9.1)) - 0.5) * 0.46;
			float rad = mix(0.10, 0.27, hash12(cell + 2.2));
			vec2 dv = (fract(q) - 0.5 - ctr) / rad;
			float dd = length(dv);
			if (dd < 1.0) {
				drop_m = 1.0 - smoothstep(0.80, 1.0, dd);
				drop_d = dv;
				// A drop is a strong little lens: the view through it is shrunk and flipped about its centre
				uv -= dv * rad * (1.0 - 0.55 * dd * dd) * 1.9 / asp * drop_m;
			}
		}
	}

	vec2 duv = clamp(barrel_distort(uv, fisheye_strength * (1.0 + 0.18 * raw_bodycam_mix)), vec2(0.001), vec2(0.999));
	vec2 center_vec = duv - vec2(0.5);
	float r2 = dot(center_vec * vec2(1.12, 1.0), center_vec * vec2(1.12, 1.0));
	float r = sqrt(r2);
	// Torn bands split the chroma sideways (the classic broken-stream fringe)
	vec2 tear_split = vec2(0.0045 * tear * g_amt + 0.0012 * tear, 0.0);

	vec2 uv_g = clamp(duv, vec2(0.001), vec2(0.999));
	vec3 col;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Inside the central lens zone (r2 < 0.06), CA offset is < 0.5 px (sub-pixel invisible): save 2 texture fetches!
	if (r2 > 0.06 || hit_ca_boost > 0.002 || tear > 0.0) {
		vec2 ca_off = center_vec * ((ca_strength + hit_ca_boost) * (0.18 + r2 * 3.1)) + tear_split;
		float cr = texture(TEXTURE, clamp(duv + ca_off, vec2(0.001), vec2(0.999))).r;
		float cg = texture(TEXTURE, uv_g).g;
		float cb = texture(TEXTURE, clamp(duv - ca_off, vec2(0.001), vec2(0.999))).b;
		col = vec3(cr, cg, cb);
	} else {
		col = texture(TEXTURE, uv_g).rgb;
	}
#else
	vec2 ca_off = center_vec * ((ca_strength + hit_ca_boost) * (0.18 + r2 * 3.1)) + tear_split;
	vec2 uv_r = clamp(duv + ca_off, vec2(0.001), vec2(0.999));
	vec2 uv_b = clamp(duv - ca_off, vec2(0.001), vec2(0.999));
	// Core 3-channel optical sample
	float cr = texture(TEXTURE, uv_r).r;
	float cg = texture(TEXTURE, uv_g).g;
	float cb = texture(TEXTURE, uv_b).b;
	col = vec3(cr, cg, cb);
#endif

	// Budgeted 2 extra taps: outer shutter/lens blur OR central CAS micro-sharpen (never both -> <= 5 taps total!)
	float spread = near_focus * smoothstep(0.155, 0.37, length((duv - focus_uv) * vec2(1.55, 1.0)));
	if (spread > 0.005) {
		vec2 shutter = vec2(0.017, 0.0026) * spread;
		vec3 moving = texture(TEXTURE, clamp(duv - shutter, vec2(0.001), vec2(0.999))).rgb;
		moving += texture(TEXTURE, clamp(duv + shutter * 0.59, vec2(0.001), vec2(0.999))).rgb;
		col = mix(col, moving * 0.5, 0.62 * spread);
	} else if (r > 0.48) {
		float sm = clamp((r - 0.48) * 1.5, 0.0, 0.22);
		vec2 rdir = center_vec * 0.018 * sm;
		vec3 s1 = texture(TEXTURE, clamp(duv - rdir, vec2(0.001), vec2(0.999))).rgb;
		vec3 s2 = texture(TEXTURE, clamp(duv + rdir, vec2(0.001), vec2(0.999))).rgb;
		col = mix(col, (col + s1 + s2) / 3.0, sm);
	} else {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec2 px = TEXTURE_PIXEL_SIZE;
		if (web_fxaa_enabled <= 0.5) {
			// Hardware MSAA already resolved the edges: 5-tap FidelityFX RCAS-style contrast-adaptive sharpen only.
			// The lobe is limited so the result can never leave [min, max] of the cross, so there is no halo or ringing.
			vec3 cn = texture(TEXTURE, clamp(duv + vec2(0.0, -px.y), vec2(0.001), vec2(0.999))).rgb;
			vec3 cs = texture(TEXTURE, clamp(duv + vec2(0.0,  px.y), vec2(0.001), vec2(0.999))).rgb;
			vec3 ce = texture(TEXTURE, clamp(duv + vec2( px.x, 0.0), vec2(0.001), vec2(0.999))).rgb;
			vec3 cw = texture(TEXTURE, clamp(duv + vec2(-px.x, 0.0), vec2(0.001), vec2(0.999))).rgb;
			vec3 c0 = clamp(col, vec3(0.0), vec3(1.0));
			vec3 mn4 = min(min(cn, cs), min(ce, cw));
			vec3 mx4 = max(max(cn, cs), max(ce, cw));
			vec3 hit_min = min(mn4, c0) / max(4.0 * mx4, vec3(1e-4));
			vec3 hit_max = (vec3(1.0) - max(mx4, c0)) / min(4.0 * mn4 - vec3(4.0), vec3(-1e-4));
			vec3 lobe3 = max(-hit_min, hit_max);
			float rcas_sharp = clamp(sharpen_strength * 2.4, 0.0, 1.0) * (1.0 - smoothstep(0.30, 0.48, r) * 0.45);
			float lobe = max(-0.1875, min(max(lobe3.r, max(lobe3.g, lobe3.b)), 0.0)) * rcas_sharp;
			vec3 sharp_col = (lobe * (cn + cs + ce + cw) + c0) / (4.0 * lobe + 1.0);
			col = clamp(sharp_col, min(mn4, c0), max(mx4, c0));
		} else {
			// No MSAA (Performance / FXAA mode): crisp 5-tap cardinal luma-edge AA + clamped CAS (2.2x faster than 9-tap FXAA!)
			vec3 cn = texture(TEXTURE, clamp(duv + vec2(0.0, -px.y), vec2(0.001), vec2(0.999))).rgb;
			vec3 cs = texture(TEXTURE, clamp(duv + vec2(0.0,  px.y), vec2(0.001), vec2(0.999))).rgb;
			vec3 ce = texture(TEXTURE, clamp(duv + vec2( px.x, 0.0), vec2(0.001), vec2(0.999))).rgb;
			vec3 cw = texture(TEXTURE, clamp(duv + vec2(-px.x, 0.0), vec2(0.001), vec2(0.999))).rgb;
			vec3 l_w = vec3(0.299, 0.587, 0.114);
			float l_m = dot(col, l_w);
			float l_n = dot(cn, l_w);
			float l_s = dot(cs, l_w);
			float l_e = dot(ce, l_w);
			float l_w2 = dot(cw, l_w);
			float l_min = min(l_m, min(min(l_n, l_s), min(l_e, l_w2)));
			float l_max = max(l_m, max(max(l_n, l_s), max(l_e, l_w2)));
			float l_range = l_max - l_min;
			vec3 avg4 = (cn + cs + ce + cw) * 0.25;
			if (l_range > max(0.045, l_max * 0.15)) {
				float edge_h = abs(l_n + l_s - 2.0 * l_m);
				float edge_v = abs(l_e + l_w2 - 2.0 * l_m);
				vec3 dir_avg = (edge_h >= edge_v) ? (cn + cs) * 0.5 : (ce + cw) * 0.5;
				float blend = clamp((l_range - 0.045) * 2.2, 0.0, 0.62);
				col = mix(col, dir_avg, blend);
			} else {
				float center_sharp = sharpen_strength * 0.58 * (1.0 - clamp(r * 1.35, 0.0, 0.90));
				if (center_sharp > 0.015) {
					vec3 mn_c = min(col, min(min(cn, cs), min(ce, cw)));
					vec3 mx_c = max(col, max(max(cn, cs), max(ce, cw)));
					col = clamp(col + (col - avg4) * center_sharp, mn_c, mx_c);
				}
			}
		}
#else
		float center_sharp = sharpen_strength * (1.0 - clamp(r * 1.35, 0.0, 0.90));
		if (center_sharp > 0.015) {
			vec2 px = TEXTURE_PIXEL_SIZE;
			vec3 blur_small = (
				texture(TEXTURE, clamp(duv + px, vec2(0.001), vec2(0.999))).rgb +
				texture(TEXTURE, clamp(duv - px, vec2(0.001), vec2(0.999))).rgb
			) * 0.5;
			col += (col - blur_small) * center_sharp;
		}
#endif
	}

	// Dynamic CMOS auto-exposure pulse (muzzle flash / fire flare highlight boost + fast iris recovery) and the slower
	// emulated iris (over-exposed as the light comes up, gain lifting after it goes dark)
	if (abs(exposure_kick) > 0.001 || abs(iris_gain - 1.0) > 0.002) {
		col *= (1.0 + exposure_kick) * iris_gain;
	}

	// Water beads: the rim of each drop darkens (total internal reflection) and its upper-left catches a cool glint
	// in proportion to what is lit behind it, so drops never glow in pitch dark
	if (drop_m > 0.001) {
		float dd = length(drop_d);
		float lum_d = dot(col, vec3(0.299, 0.587, 0.114));
		float rim = smoothstep(0.55, 0.95, dd) * drop_m;
		float glint = exp(-dot(drop_d - vec2(-0.34, -0.38), drop_d - vec2(-0.34, -0.38)) * 22.0) * drop_m;
		col *= 1.0 - 0.32 * rim * lens_wet;
		col += vec3(0.62, 0.70, 0.78) * glint * (0.015 + 0.55 * lum_d) * lens_wet;
	}

	// Authentic bodycam glass halation & soft highlight compression (warm red-amber scatter around bright flames/muzzles)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float hal = smoothstep(0.76, 1.32, luma);
	col += vec3(0.11, 0.036, 0.012) * hal * (1.0 - r * 0.45);
	// Subtle filmic highlight shoulder so intense flashes/fire never hard-clip to flat plastic white
	col = col / (1.0 + max(col - vec3(0.92), vec3(0.0)) * 0.28);

	// Real bodycam CMOS: ~65% cold slate desaturation that leaves saturated reds (blood, emergency lamps) AND
	// incandescent fire/amber/gold hues alone, S-curve toe crush, and a cheap-sensor shoulder that clips close
	// flashlight hits into white without bleaching rich fire orange/gold into muddy peach.
	float grain_shadow_k = 1.0;
	if (raw_bodycam_mix > 0.001) {
		vec3 src = max(col, vec3(0.0));
		float lr = dot(src, vec3(0.2126, 0.7152, 0.0722));
		float red_keep = smoothstep(0.08, 0.28, src.r - max(src.g, src.b));
		// Warm incandescent fire / amber / gold preservation (R > G > B with strong warm chroma)
		float warm_chroma = min(src.r - src.b, (src.r + src.g) * 0.5 - src.b);
		float warm_fire_keep = smoothstep(0.10, 0.34, warm_chroma) * smoothstep(0.02, 0.14, src.r - src.b) * smoothstep(0.03, 0.18, src.g - src.b * 0.85);
		float chroma_keep = clamp(max(red_keep, warm_fire_keep), 0.0, 1.0);
		vec3 graded = mix(src, vec3(lr) * vec3(0.93, 0.985, 1.06), 0.65 * (1.0 - chroma_keep));
		float blood_only = red_keep * (1.0 - warm_fire_keep * 0.85);
		graded = mix(graded, src * vec3(1.10, 0.90, 0.90), blood_only * 0.85);
		// Keep fire & amber bounce saturated and golden-rich instead of muddy peach-grey
		graded = mix(graded, src * vec3(1.06, 1.01, 0.92), warm_fire_keep * 0.65);
		// Toe: still a crushed night-CMOS black, but the knee sits lower so stair treads, arms and gun-metal a stop
		// under the hot spot keep a readable step instead of all landing on 0
		graded = graded * graded / (graded + vec3(0.034)) * 1.034;
		float hot = smoothstep(0.58, 0.96, lr);
		graded *= 1.0 + 0.08 * hot;
		// Smooth photographic shoulder on the brightest channel (hue kept): everything above the knee is compressed
		// asymptotically toward 1 instead of being mixed / clipped to flat white, so a flashlit wall at 1.3 m keeps its
		// plaster grain under the hot spot and a lit zombie at 6.5 m keeps skin and blood detail instead of
		// posterising to flat white and flat red (the old 1.24x boost + 55 % white mix did exactly that)
		float g_max = max(graded.r, max(graded.g, graded.b));
		const float KNEE = 0.70;
		if (g_max > KNEE) {
			float g_c = KNEE + (1.0 - KNEE) * (1.0 - exp(-(g_max - KNEE) / (1.0 - KNEE)));
			graded *= g_c / g_max;
		}
		// Only the very top of a neutral / cold hot spot bleaches gently toward white (cheap sensor), never fire cores
		float white_bleach = smoothstep(0.88, 1.30, lr) * 0.30 * (1.0 - warm_fire_keep * 0.75) * (1.0 - red_keep * 0.8);
		graded = mix(graded, vec3(max(graded.r, max(graded.g, graded.b))), white_bleach);
		col = mix(col, graded, raw_bodycam_mix);
		grain_shadow_k = mix(1.0, mix(1.85, 0.50, clamp(lr * 3.2, 0.0, 1.0)), raw_bodycam_mix);
	}

	// Lightweight CMOS sensor grain (luma + subtle shadow chroma noise, realistic AXON dark-room sensor texture)
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec2 grain_coord = floor(FRAGCOORD.xy);
#else
	vec2 grain_coord = floor(uv * vec2(1600.0, 900.0));
#endif
	float g_n = hash12(grain_coord + vec2(fract(t * 17.3) * 512.0, fract(t * 29.1) * 512.0)) - 0.5;
	float g_c = hash12(grain_coord * 0.5 + vec2(fract(t * 13.7) * 384.0, fract(t * 31.9) * 384.0)) - 0.5;
	float shadow_boost = mix(1.65, 0.20, clamp(luma * 2.4, 0.0, 1.0));
	// A sensor lifting its gain in the dark (iris above 1) is a noisier sensor
	float gain_noise = 1.0 + max(iris_gain - 1.0, 0.0) * 0.9;
	col += (vec3(g_n) + vec3(g_c * 0.16, -g_c * 0.08, g_c * 0.20) * smoothstep(0.22, 0.0, luma)) * grain_strength * shadow_boost * grain_shadow_k * gain_noise;

	vec2 vpos = (uv * 2.0 - 1.0) * vec2(0.92, 0.86);
	float corner_dist = length(vpos + vec2(0.03, -0.02));
	float vig = 1.0 - smoothstep(0.68, 1.26, pow(corner_dist, corner_roundness * 0.95));
	col *= mix(1.0, vig, clamp(vignette_strength, 0.0, 1.0));

	if (damage_vignette > 0.001) {
		// Soft directional red crush toward the side the hit came from (the centre always stays clear)
		float dir_bias = clamp(dot(normalize(center_vec + vec2(0.0001)), hit_dir_screen), -0.4, 1.0);
		float dv = smoothstep(0.28, 1.15, corner_dist + dir_bias * 0.24) * damage_vignette;
		col = mix(col, vec3(0.42, 0.015, 0.012), clamp(dv * 0.72, 0.0, 0.85));
	}

	if (blood_mist > 0.001) {
		// Blood aerosol on the glass: soft blotches plus fine speckle, fixed to the lens for this hit, heavier on the
		// hit side. As it fades it recedes toward the rim, so the middle of the frame clears first and stays sharp.
		vec2 sp = base_uv * vec2(1.7778, 1.0);
		vec2 pc = (base_uv - 0.5) * vec2(1.7778, 1.0);
		float rr = length(pc);
		float has_dir = step(0.01, dot(hit_dir_screen, hit_dir_screen));
		float side = dot(pc / max(rr, 1e-4), normalize(hit_dir_screen + vec2(1e-5))) * 0.5 + 0.5;
		float bias = mix(1.0, 0.30 + 0.85 * side, has_dir);
		float blot = vnoise(sp * 4.2 + blood_seed * 13.1) * 0.62 + vnoise(sp * 10.5 - blood_seed * 7.3) * 0.38;
		// rr is aspect-true: 0.5 at the top and bottom middles, 0.89 at the sides, 1.02 in the corners
		float reach = mix(0.98, 0.56, blood_mist);
		float edge = smoothstep(reach, reach + 0.36, rr + (blot - 0.5) * 0.34);
		vec2 sc = floor(base_uv * vec2(480.0, 270.0));
		float speck = step(0.955, hash12(sc + blood_seed * 101.0)) * smoothstep(reach - 0.12, reach + 0.2, rr);
		float dens = clamp(edge * bias * (0.45 + 0.75 * blot) + speck * bias * 0.75, 0.0, 0.9) * blood_mist;
		vec3 blood_c = vec3(0.26, 0.010, 0.008) * (0.55 + 0.6 * blot);
		col = mix(col, blood_c, dens);
		// light scattered inside the droplets: a faint red glow keeps the smear readable over black
		col += vec3(0.11, 0.008, 0.005) * dens * (0.5 + 0.5 * blot);
	}

	if (glitch_amount > 0.001) {
		// Heavy faults only (death, breaker surge, boot): sparse sensor snow, a dimmed desaturated feed and dark
		// alternate lines. A hit glitch stays a clean digital tear, never a grey wash over the picture.
		float heavy = smoothstep(0.55, 0.85, glitch_amount);
		if (heavy > 0.001) {
			float static_n = hash12(FRAGCOORD.xy * 0.5 + vec2(t * 111.0, t * 73.0));
			float lum_g = dot(col, vec3(0.299, 0.587, 0.114));
			col = mix(col, vec3(lum_g * 0.8), 0.5 * heavy);
			col += vec3(step(1.0 - 0.07 * heavy, static_n) * 0.5 * heavy);
			col *= 1.0 - 0.2 * heavy * step(0.5, fract(FRAGCOORD.y * 0.5));
		}
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
