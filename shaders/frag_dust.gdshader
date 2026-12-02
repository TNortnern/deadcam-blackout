shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

// Frag concussion dust / smoke plume (camera-facing lobes of one MultiMesh, Forward+ & WebGL2 Compatibility).
// LIT, not unshaded: in a dark room the cloud is only as bright as the light reaching it - the weapon light carving a
// bright wedge through it, the blast flash, lamps and firelight - with a soft wrapped diffuse and a forward-scatter lobe
// (light behind the dust glows through its thin edges). Only the first ~110 ms carry the blast's own warm emission
// (INSTANCE_CUSTOM.w, set by PlayerBodycam._update_frag_blast).

uniform sampler2D billow : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
varying vec4 lobe;
varying float v_dens;
varying vec2 v_suv;    // billow-texture coordinate of this fragment
varying vec2 v_rot;    // (cos, sin) of the lobe's spin: turns the light direction into billow space
varying float v_fold;  // 0 = lit outer puff .. 1 = deep interior fold

// Compatibility / WebGL2 has no auto exposure to open up on a beam-lit cloud in a dark room: the weapon light at 6 m
// left the plume thin dark wisps. There the dust answers light ~5x harder (diffuse and through-scatter) and its lit
// outer puffs warm slightly, so the billows read with dark folds and warm rims as on Forward+.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DUST_LIGHT_GAIN = 5.2;
const float DUST_FWD = 1.7;
const float DUST_RIM_WARM = 1.0;
#else
const float DUST_LIGHT_GAIN = 1.0;
const float DUST_FWD = 0.55;
const float DUST_RIM_WARM = 0.0;
#endif

void vertex() {
	lobe = INSTANCE_CUSTOM;
	vec3 right = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	vec3 up = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(INV_VIEW_MATRIX);
}

void fragment() {
	vec2 q = 2.0 * UV - 1.0;
	float angle = (lobe.x - 0.5) * 4.0;
	vec2 uv = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * q;
	vec2 noise_uv = uv * 0.39 + vec2(lobe.x * 4.7, lobe.x * 2.6 - lobe.y * 0.23);
	vec3 n = texture(noise_map, noise_uv).rgb;
	vec2 suv = clamp(uv * 0.48 + 0.5 + (n.rg - 0.5) * 0.12, 0.0, 1.0);
	vec4 tex = texture(billow, suv);
	v_suv = suv;
	v_rot = vec2(cos(angle), sin(angle));
	// Cauliflower outline: two octaves of noise push the lobe's edge in and out, so a cloud of lobes reads as many
	// churning puffs instead of one round ball
	float n2 = texture(noise_map, uv * 0.95 + vec2(lobe.y * 0.31, lobe.x * 3.3)).g;
	float density = tex.a * (1.0 - smoothstep(0.50, 0.98, length(q) + (n.r - 0.5) * 0.36 + (n2 - 0.5) * 0.24));
	// wispy, uneven density: the billow breaks into curls and holes instead of an even puff
	float alpha = density * lobe.z * mix(0.30, 1.45, n.g) * smoothstep(0.12, 0.55, n.b + tex.a * 0.4);
	if (alpha < 0.009) { discard; }
	// Pulverised plaster / concrete dust: pale grey-brown where thin, charcoal where the soot is dense
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 charcoal = vec3(0.050, 0.046, 0.042);
	vec3 ash = vec3(0.40, 0.355, 0.30);
#else
	// (Forward+ auto exposure opens up in a dark room: a darker, sootier albedo keeps the beam-lit cloud a dirty
	// grey-brown instead of white cotton)
	vec3 charcoal = vec3(0.030, 0.027, 0.025);
	vec3 ash = vec3(0.235, 0.205, 0.168);
#endif
	float pale = clamp(n.r * 0.71 + tex.r * 0.30 + (0.45 - UV.y) * 0.28, 0.0, 1.0);
	// Interior folds: thick dust at the heart of the lobe is darker and sootier (light never gets that deep);
	// warm pale plaster only on the thin outer puffs
	float fold = smoothstep(0.35, 0.95, tex.a) * (1.0 - smoothstep(0.30, 0.85, length(q))) * (0.6 + 0.4 * n2);
	v_fold = fold;
	ALBEDO = mix(charcoal, ash, pale) * mix(1.0, 0.52, fold);
	// bulge the billboard normal so the lobe shades like a puffy volume, not a flat card
	vec2 qn = q * 0.75;
	NORMAL = normalize(vec3(qn.x, -qn.y, sqrt(max(1.0 - dot(qn, qn), 0.05))));
	v_dens = clamp(alpha, 0.0, 1.0);
	// Blast heat: a brief warm glow from the hot core of the cloud only (first ~110 ms)
	EMISSION = vec3(1.10, 0.42, 0.10) * lobe.w * lobe.w * smoothstep(0.20, 0.90, UV.y) * (0.6 + 0.4 * n.b);
	ROUGHNESS = 1.0;
	ALPHA = clamp(alpha, 0.0, 1.0);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// soft wrapped diffuse: dust is lit well past its terminator
	float wrap = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	// Per-lobe density self-shadowing: march two taps of the billow density from this fragment toward the light
	// (in the billboard plane). Light reaching the far side of a dense lobe has gone through dust: lit rims, dark folds.
	vec2 lq = vec2(LIGHT.x, -LIGHT.y);
	vec2 ld = vec2(v_rot.x * lq.x - v_rot.y * lq.y, v_rot.y * lq.x + v_rot.x * lq.y) * 0.48;
	float d1 = texture(billow, clamp(v_suv + ld * 0.16, 0.0, 1.0)).a;
	float d2 = texture(billow, clamp(v_suv + ld * 0.34, 0.0, 1.0)).a;
	float self_shadow = mix(exp(-2.6 * (d1 * 0.65 + d2 * 0.45)), 1.0, 0.18) * mix(1.0, 0.7, v_fold);
	// forward scatter: a light behind the cloud (flashlight beam passing through it, the blast core behind a lobe)
	// makes its thin parts glow
	float fwd = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 5.0) * (1.0 - v_dens * 0.6);
	float rim = smoothstep(0.55, 1.0, self_shadow) * (1.0 - v_fold) * wrap;
	vec3 tint = mix(vec3(1.0), vec3(1.12, 0.97, 0.80), rim * DUST_RIM_WARM);
	DIFFUSE_LIGHT += LIGHT_COLOR * tint * ATTENUATION * (wrap * 0.318309886 * self_shadow * 1.35 * DUST_LIGHT_GAIN + fwd * DUST_FWD);
}
