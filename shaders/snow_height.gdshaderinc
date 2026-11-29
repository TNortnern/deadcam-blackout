// Courtyard / forest snowfield surface height, shared by wet_snow_ground.gdshader and every floor FX sheet that has to
// hug the snow (grenade blast ring, scorch, shock corona, fuel char).
// Floor FX must displace on the GPU with this exact code: the hash runs on values in the thousands, so float32 (GPU)
// and float64 (GDScript) disagree by ~0.1 m on average. WorldBuilder._snow_height_at() is only an approximation.

float snowh_hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float snowh_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(snowh_hash21(i), snowh_hash21(i + vec2(1.0, 0.0)), f.x),
		mix(snowh_hash21(i + vec2(0.0, 1.0)), snowh_hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

// Fast pure-ALU snowdrift + wall snowbank height
float snow_height_fast(vec2 ground) {
	float edge = smoothstep(1.5, 5.2, abs(ground.x + 1.4 * sin(ground.y * 0.14)));
	float drift = snowh_vnoise(ground * 0.36) * (0.18 + 0.50 * edge);
	float track_x = ground.x + sin(ground.y * 0.29) * 0.67;
	float rut_d = abs(track_x) - 0.72;
	float rut = exp(-6.5 * rut_d * rut_d);
	float in_yard = smoothstep(-27.8, -28.8, ground.y);
	float wall_bank = in_yard * smoothstep(2.1, 3.8, abs(ground.x)) * exp(-abs(-28.4 - ground.y) * 0.75) * 0.34;
	float fb_u = (abs(ground.x) - 8.4) / 1.45;
	float fence_bank = in_yard * exp(-fb_u * fb_u) * 0.22;
	float cabin_bank = smoothstep(-51.5, -53.4, ground.y) * smoothstep(1.6, 3.4, abs(ground.x)) * 0.28;
	return drift - 0.11 * rut + 0.06 * sin(ground.x * 1.4 + ground.y * 0.9) + wall_bank + fence_bank + cabin_bank;
}
