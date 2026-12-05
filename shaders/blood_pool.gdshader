shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
// A spreading pool of liquid on the floor (blood from VFXManager, acid from CombatDirector).
// The film is flat and mirror-glossy inside; at its edge the liquid stands up in a meniscus whose curved surface
// throws a thin bright rim of reflected light (the flashlight catches it); just past the edge the floor is soaked
// darker where the liquid wicked into the pores. `age` skins an old pool over: darker, duller, the rim browner.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float growth : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec3 core_color : source_color = vec3(0.055, 0.003, 0.004);
uniform vec3 rim_color : source_color = vec3(0.165, 0.010, 0.012);
uniform float wet_roughness : hint_range(0.02, 0.35) = 0.042;
uniform float rim_roughness : hint_range(0.05, 0.6) = 0.22;
// 0 fresh .. 1 skinned over (VFXManager ages blood pools; acid pools leave it at 0)
uniform float age : hint_range(0.0, 1.0) = 0.0;
// How strongly the meniscus bends the reflection at the liquid edge (0 = flat sheet)
uniform float meniscus : hint_range(0.0, 2.0) = 1.0;
// Damp soak ring on the floor just outside the liquid (0 = none)
uniform float soak : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);

	vec2 uv_a = UV * 1.35 + vec2(seed * 0.37, seed * 0.61);
	vec2 uv_b = UV * 2.85 - vec2(seed * 0.53, seed * 0.19);
	float n1 = texture(noise_tex, uv_a).r;
	float n2 = texture(noise_tex, uv_b).r;
	float organic = (n1 * 0.68 + n2 * 0.32);

	// Grow radially over time with organic creeping fingers along floor micro-lows
	float target_radius = mix(0.14, 0.88, sqrt(clamp(growth, 0.0, 1.0)));
	float edge_r = r - (organic - 0.45) * 0.34;
	// e > 0 inside the liquid: how far in from its edge (in units of half the quad)
	float e = target_radius - edge_r;
	float inner_depth = smoothstep(target_radius * 0.08, target_radius * 0.65, e);

	// Outer bounding fade so quad corners can never appear even at full growth
	float bound = 1.0 - smoothstep(0.84, 0.98, r);
	// The liquid stops at a crisp, anti-aliased line (surface tension), it does not feather out
	float aa = max(fwidth(e) * 0.85, 0.006);
	float liquid = smoothstep(-aa, aa, e - 0.004) * bound;
	// Soak: the floor darkens for a short irregular band past the edge (wider for an old, dried pool)
	float soak_w = (0.045 + 0.05 * n2) * (1.0 + 0.6 * age);
	float soaked = soak * smoothstep(-soak_w, 0.0, e) * (1.0 - liquid) * bound;
	float alpha = liquid * mix(0.78, 0.96, inner_depth) + soaked * (0.30 + 0.2 * age);
	if (alpha < 0.01) {
		discard;
	}

	// ---- Meniscus normal: the surface rises from the floor over the first few cm inside the edge and tilts outward.
	// Edge direction from the analytic gradient of e (radius + noise fingers), so it is smooth at any distance.
	vec2 du = vec2(0.004, 0.0);
	vec2 dv = vec2(0.0, 0.004);
	float o_u = texture(noise_tex, uv_a + du * 1.35).r * 0.68 + texture(noise_tex, uv_b + du * 2.85).r * 0.32;
	float o_v = texture(noise_tex, uv_a + dv * 1.35).r * 0.68 + texture(noise_tex, uv_b + dv * 2.85).r * 0.32;
	vec2 g_org = vec2(o_u - organic, o_v - organic) / 0.004;
	vec2 g_r = 2.0 * p / max(r, 1e-4);
	vec2 g_e = 0.34 * g_org - g_r; // points into the pool
	vec2 inward = g_e / max(length(g_e), 1e-4);
	float menisc_w = 0.05;
	float lip = (1.0 - smoothstep(0.0, menisc_w, e)) * liquid;
	float tilt = meniscus * (1.0 - 0.5 * age) * 0.85 * lip;
	// Faint ripple in the open film so it is never a perfect mirror
	vec2 n_uv = -inward * tilt - g_org * 0.010 * liquid;
	// Soaked floor: no liquid surface of its own, keep the receiver's normal
	vec3 nt = normalize(vec3(n_uv.x, -n_uv.y, 1.0));
	NORMAL_MAP = vec3(nt.xy * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;

	vec3 albedo = mix(rim_color, core_color, inner_depth);
	// Old blood: browner, darker, the thin rim dries first
	vec3 dried = albedo * vec3(0.52, 0.42, 0.40) + vec3(0.010, 0.005, 0.003);
	albedo = mix(albedo, dried, age * (0.65 + 0.35 * (1.0 - inner_depth)));
	// The soak ring is the floor stained darker, not more blood
	albedo = mix(albedo, rim_color * 0.55, (1.0 - liquid) * step(0.0001, soaked));
	ALBEDO = albedo;
	float rough = mix(rim_roughness, wet_roughness, inner_depth);
	// The meniscus is liquid: glossy right at the edge, even where the thin film inside is rougher
	rough = mix(rough, wet_roughness * 1.4, lip * 0.75);
	rough = mix(rough, 0.62, (1.0 - liquid));
	ROUGHNESS = clamp(rough + age * (0.26 + 0.2 * (1.0 - inner_depth)), 0.02, 1.0);
	SPECULAR = mix(0.60, 0.85, max(inner_depth, lip)) * (1.0 - 0.35 * age) * mix(0.35, 1.0, liquid);
	METALLIC = 0.0;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
