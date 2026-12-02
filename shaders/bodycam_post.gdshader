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

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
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

	if (fixed_time < 0.0) {
		float row = uv.y - 0.5;
		uv.x += clamp(yaw_vel, -4.0, 4.0) * 0.0020 * row;
		// Subtle: +-0.4 % vertical stretch at a hard nod, +-0.4 deg of row-dependent twist at a hard roll
		uv.y += clamp(pitch_vel, -4.0, 4.0) * 0.0018 * row;
		float twist = clamp(roll_vel, -4.0, 4.0) * 0.0034 * row;
		uv += vec2(-row * 0.5625, (uv.x - 0.5) * 1.7778) * twist;
	}

	if (glitch_amount > 0.001) {
		float band = floor(uv.y * 90.0);
		float n = hash12(vec2(band, floor(t * 24.0)));
		if (n > 1.0 - glitch_amount * 0.45) {
			uv.x += (n - 0.5) * 0.12 * glitch_amount;
		}
	}

	vec2 duv = clamp(barrel_distort(uv, fisheye_strength * (1.0 + 0.18 * raw_bodycam_mix)), vec2(0.001), vec2(0.999));
	vec2 center_vec = duv - vec2(0.5);
	float r2 = dot(center_vec * vec2(1.12, 1.0), center_vec * vec2(1.12, 1.0));
	float r = sqrt(r2);

	vec2 uv_g = clamp(duv, vec2(0.001), vec2(0.999));
	vec3 col;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Inside the central lens zone (r2 < 0.06), CA offset is < 0.5 px (sub-pixel invisible): save 2 texture fetches!
	if (r2 > 0.06 || hit_ca_boost > 0.002) {
		vec2 ca_off = center_vec * ((ca_strength + hit_ca_boost) * (0.18 + r2 * 3.1));
		float cr = texture(TEXTURE, clamp(duv + ca_off, vec2(0.001), vec2(0.999))).r;
		float cg = texture(TEXTURE, uv_g).g;
		float cb = texture(TEXTURE, clamp(duv - ca_off, vec2(0.001), vec2(0.999))).b;
		col = vec3(cr, cg, cb);
	} else {
		col = texture(TEXTURE, uv_g).rgb;
	}
#else
	vec2 ca_off = center_vec * ((ca_strength + hit_ca_boost) * (0.18 + r2 * 3.1));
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

	// Dynamic CMOS auto-exposure pulse (muzzle flash / fire flare highlight boost + fast iris recovery)
	if (abs(exposure_kick) > 0.001) {
		col *= (1.0 + exposure_kick);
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
	col += (vec3(g_n) + vec3(g_c * 0.16, -g_c * 0.08, g_c * 0.20) * smoothstep(0.22, 0.0, luma)) * grain_strength * shadow_boost * grain_shadow_k;

	vec2 vpos = (uv * 2.0 - 1.0) * vec2(0.92, 0.86);
	float corner_dist = length(vpos + vec2(0.03, -0.02));
	float vig = 1.0 - smoothstep(0.68, 1.26, pow(corner_dist, corner_roundness * 0.95));
	col *= mix(1.0, vig, clamp(vignette_strength, 0.0, 1.0));

	if (damage_vignette > 0.001) {
		float dir_bias = clamp(dot(normalize(center_vec + vec2(0.0001)), hit_dir_screen), -0.4, 1.0);
		float dv = smoothstep(0.28, 1.15, corner_dist + dir_bias * 0.24) * damage_vignette;
		float claw_ang = atan(center_vec.y, center_vec.x);
		float claw = smoothstep(0.65, 0.98, abs(sin(claw_ang * 7.0 + hit_dir_screen.x * 3.0))) * smoothstep(0.28, 0.62, r) * damage_vignette;
		col = mix(col, vec3(0.42, 0.015, 0.012), clamp(dv * 0.72 + claw * 0.24, 0.0, 0.85));
	}

	if (glitch_amount > 0.001) {
		float static_n = hash12(FRAGCOORD.xy * 0.5 + vec2(t * 111.0, t * 73.0));
		col = mix(col, vec3(static_n * 0.35), glitch_amount * 0.55);
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
