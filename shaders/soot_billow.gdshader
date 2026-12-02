shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// Oily fire soot (PlayerBodycam._spawn_soot): one MultiMesh of camera-facing billows shared by the flamethrower
// stream, clinging wall fire, burning pools, smouldering scorch marks and burning bodies (Forward+ & WebGL2).
//
// Per instance:  COLOR.a        = opacity envelope (fade in / out; GeometryInstance3D.transparency is not honoured by
//                                 the Compatibility renderer, which is why the old per-node puffs popped in as hard
//                                 black discs there)
//                COLOR.r        = warm firelight on the underside (1 = right over a blaze, 0 = cold drifting smoke)
//                INSTANCE_CUSTOM = (seed, age 0..1, mirror -1 / +1, -)
//
// The body is the dense billow sprite thinned by flowing noise into ragged wisps with a soft radial falloff: no hard
// rim on either renderer. Colour keys are per renderer: Compatibility crushes anything under ~0.1 to pure black (the
// "black circles"), AgX lifts a neutral dark grey into a flat slate smudge under the cold bodycam grade, so its key is
// darker and warm-biased.

uniform sampler2D soot_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const vec3 SOOT_DARK = vec3(0.105, 0.092, 0.084);
const vec3 SOOT_LIT = vec3(0.50, 0.185, 0.050);
const float SOOT_ALPHA = 0.46;
#else
const vec3 SOOT_DARK = vec3(0.036, 0.030, 0.026);
const vec3 SOOT_LIT = vec3(0.34, 0.085, 0.014);
const float SOOT_ALPHA = 0.58;
#endif

varying vec4 v_col;
varying vec4 v_cd;

void vertex() {
	v_col = COLOR;
	v_cd = INSTANCE_CUSTOM;
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * sc * (v_cd.z < 0.0 ? -1.0 : 1.0), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * sc, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sc, 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r >= 1.0 || v_col.a < 0.004) {
		discard;
	}
	float age = clamp(v_cd.y, 0.0, 1.0);
	vec2 nuv = UV * 0.85 + vec2(v_cd.x * 7.31, v_cd.x * 3.17 - TIME * 0.045);
	vec4 nz = texture(noise_tex, nuv);
	float n = nz.r * 0.6 + nz.g * 0.4;
	vec4 tex = texture(soot_tex, clamp(UV + (nz.rg - 0.5) * 0.05, vec2(0.01), vec2(0.99)));
	// Soft, noise-broken outline (never a disc), thinning into wisps as the billow ages
	float soft = 1.0 - smoothstep(0.30, 0.98, r + (n - 0.5) * 0.42);
	float thin = mix(1.0, smoothstep(0.30, 0.74, n) * 1.25, 0.25 + 0.60 * age);
	float a = tex.a * soft * thin * v_col.a * SOOT_ALPHA;
	if (a < 0.008) {
		discard;
	}
	// Firelight catches the underside of young smoke right above the flames, and dies as it rises and cools
	float under = v_col.r * smoothstep(0.30, 1.0, UV.y) * (0.55 + 0.45 * n);
	float lum = dot(tex.rgb, vec3(0.333));
	vec3 col = SOOT_DARK * (0.70 + 0.60 * lum);
	col = mix(col, SOOT_LIT * (0.75 + 0.5 * lum), clamp(under, 0.0, 0.85));
	ALBEDO = col;
	ALPHA = a;
}
