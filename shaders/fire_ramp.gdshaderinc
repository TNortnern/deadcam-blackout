// Shared per-renderer fire colour ramp (realistic_fire.gdshader, napalm_ribbon.gdshader).
//
// The keys are the reference brush fire's *display* colours run backwards through each renderer's measured output
// transform (a calibration chart rendered in-game), because one set of HDR inputs cannot survive both: Forward+ AgX
// bends orange toward yellow-peach (so its keys hold green very low), while the Compatibility pipeline crushes shadows
// and clips early to salmon-white (so its keys stay low and greener).
//   T 0.00 charred soot   T 0.07 deep crimson edge (~150,30,8)   T 0.25 fiery orange-red (~212,78,18)
//   T 0.45 blazing orange (~238,128,36)   T 0.70 incandescent gold (~250,180,75)   T 1.00 white-yellow core (~255,232,165)
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const vec3 FIRE_K0 = vec3(0.150, 0.034, 0.012);
const vec3 FIRE_K1 = vec3(0.577, 0.151, 0.020);
const vec3 FIRE_K2 = vec3(0.876, 0.209, 0.025);
const vec3 FIRE_K3 = vec3(1.035, 0.347, 0.058);
const vec3 FIRE_K4 = vec3(1.190, 0.572, 0.138);
const vec3 FIRE_K5 = vec3(2.100, 0.700, 0.120);
// Incandescent white-hot napalm core and its faint electric-cyan lip. Compatibility clips each channel near 1.6, so
// the core stays balanced below that (an over-driven red channel is exactly what reads as salmon-pink).
const vec3 FIRE_CORE_WHITE = vec3(1.40, 1.30, 1.06);
const vec3 FIRE_CYAN_LIP = vec3(0.78, 1.02, 1.32);
#else
const vec3 FIRE_K0 = vec3(0.030, 0.010, 0.005);
const vec3 FIRE_K1 = vec3(0.354, 0.023, 0.001);
const vec3 FIRE_K2 = vec3(0.840, 0.028, 0.000);
const vec3 FIRE_K3 = vec3(1.407, 0.084, 0.003);
const vec3 FIRE_K4 = vec3(1.993, 0.271, 0.018);
const vec3 FIRE_K5 = vec3(4.000, 1.035, 0.134);
const vec3 FIRE_CORE_WHITE = vec3(4.20, 3.40, 2.30);
const vec3 FIRE_CYAN_LIP = vec3(1.30, 2.20, 3.40);
#endif

vec3 fire_blackbody(float T) {
	T = clamp(T, 0.0, 1.0);
	vec3 c = mix(FIRE_K0, FIRE_K1, smoothstep(0.0, 0.07, T));
	c = mix(c, FIRE_K2, smoothstep(0.07, 0.25, T));
	c = mix(c, FIRE_K3, smoothstep(0.25, 0.45, T));
	c = mix(c, FIRE_K4, smoothstep(0.45, 0.70, T));
	c = mix(c, FIRE_K5, smoothstep(0.70, 1.00, T));
	return c;
}
