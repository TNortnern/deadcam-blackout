shader_type fog;
// Cold drifting mist for FogVolume boxes (Forward+ volumetric fog; Compatibility has no FogVolume and never builds one).
// The noise lives in WORLD space, two layers drifting at different speeds on crossing headings, so a long tunnel box no
// longer stretches the mist into streaks along its length, and the box itself never shows: the sides thin out over
// metres along a wavering line, the floor edge is soft, and the top of the mist is a layer that rises and sinks
// instead of a flat lid.

uniform sampler3D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 fog_albedo : source_color = vec3(0.42, 0.49, 0.56);
uniform vec3 fog_emission : source_color = vec3(0.002, 0.003, 0.004);
uniform float base_density : hint_range(0.0, 1.5) = 0.14;
// 0 = the mist fills the box evenly; 1+ = it settles into a low layer along the floor
uniform float floor_hug : hint_range(0.0, 3.0) = 0.85;
uniform vec3 drift_speed = vec3(0.028, -0.006, 0.014);
// World size of the mist (1.25 = the tuned size: broad banks about 3.5 m across, wisps about 1.3 m)
uniform float noise_scale : hint_range(0.2, 4.0) = 1.25;
// Share of each horizontal side over which the mist thins out (at least edge_min_m metres)
uniform float fade_edge : hint_range(0.05, 0.48) = 0.24;
uniform float edge_min_m : hint_range(0.1, 3.0) = 0.9;

void fog() {
	float sc = noise_scale / 1.25;
	vec3 w = WORLD_POSITION;
	float big = texture(noise_tex, w * vec3(0.105, 0.15, 0.105) * sc + TIME * drift_speed).r;
	vec3 fine_drift = vec3(-drift_speed.z, drift_speed.y * 0.5, drift_speed.x) * 2.4;
	float fine = texture(noise_tex, w * vec3(0.30, 0.40, 0.30) * sc + TIME * fine_drift + vec3(0.37, 0.11, 0.73)).r;
	float mist = smoothstep(0.24, 0.86, big * 0.72 + fine * 0.28);

	// Sides: metres to the nearest x / z face, with a boundary that wavers with the wisps
	vec3 face_m = (vec3(0.5) - abs(UVW - vec3(0.5))) * SIZE;
	vec2 fw = clamp(max(SIZE.xz * fade_edge, vec2(edge_min_m)), vec2(0.05), max(SIZE.xz * 0.5, vec2(0.06)));
	vec2 sxz = clamp((face_m.xz + (fine - 0.5) * fw * 0.6) / fw, 0.0, 1.0);
	sxz = sxz * sxz * (3.0 - 2.0 * sxz);
	float side = sxz.x * sxz.y;

	// Height: soft floor edge, a gradient that thickens toward the floor, and a top that rises and sinks with the banks
	float hug = clamp(floor_hug, 0.0, 1.0);
	float y01 = UVW.y;
	float top = mix(1.0, 0.55 + 0.38 * big, hug);
	float vprof = smoothstep(0.0, 0.12, y01) * (1.0 - smoothstep(top * 0.55, top, y01));
	vprof *= mix(1.0, 1.5 - y01, hug);

	DENSITY = base_density * side * vprof * (0.30 + mist) * 1.12;
	ALBEDO = fog_albedo;
	EMISSION = fog_emission;
}
