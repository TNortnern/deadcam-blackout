shader_type canvas_item;
render_mode blend_disabled;
// Ultra-fast Title-Screen Bodycam 155-deg Wide-Angle Lens Optics (identical pixels to bodycam_post.gdshader at calm state,
// zero combat/FXAA/glitch/rain branches -> links ~8x faster on cold WebGL2 ANGLE!)

uniform float fisheye_strength = 0.212;
uniform float ca_strength = 0.0068;
uniform float vignette_strength = 0.80;
uniform float corner_roundness = 1.05;
uniform float grain_strength = 0.016;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float k = fisheye_strength * 1.18;
	vec2 p = uv * 2.0 - 1.0;
	float zoom = 1.0 / (1.0 + k * 1.98);
	vec2 duv = clamp((p * (1.0 + k * dot(p, p)) * zoom) * 0.5 + 0.5, vec2(0.001), vec2(0.999));
	vec2 cv = duv - vec2(0.5);
	float r2 = dot(cv * vec2(1.12, 1.0), cv * vec2(1.12, 1.0));

	vec3 col;
	if (r2 > 0.06) {
		vec2 ca = cv * (ca_strength * (0.18 + r2 * 3.1));
		col = vec3(
			texture(TEXTURE, clamp(duv + ca, vec2(0.001), vec2(0.999))).r,
			texture(TEXTURE, duv).g,
			texture(TEXTURE, clamp(duv - ca, vec2(0.001), vec2(0.999))).b
		);
	} else {
		col = texture(TEXTURE, duv).rgb;
	}

	// Authentic raw bodycam CMOS night grade (cold desaturated shadows, red beacon kept, crushed toe, soft shoulder)
	vec3 src = max(col, vec3(0.0));
	float lr = dot(src, vec3(0.2126, 0.7152, 0.0722));
	float red_keep = smoothstep(0.035, 0.18, src.r - max(src.g, src.b));
	vec3 graded = mix(src, vec3(lr) * vec3(0.93, 0.985, 1.06), 0.65 * (1.0 - red_keep));
	graded = mix(graded, src * vec3(1.10, 0.90, 0.90), red_keep * 0.85);
	graded = graded * graded / (graded + vec3(0.034)) * 1.034;
	float g_max = max(graded.r, max(graded.g, graded.b));
	if (g_max > 0.70) {
		float g_c = 0.70 + 0.30 * (1.0 - exp(-(g_max - 0.70) / 0.30));
		graded *= g_c / g_max;
	}
	col = graded;

	float g_n = hash12(floor(FRAGCOORD.xy) + vec2(fract(TIME * 17.3) * 512.0, fract(TIME * 29.1) * 512.0)) - 0.5;
	float shadow_boost = mix(1.65, 0.20, clamp(lr * 2.4, 0.0, 1.0));
	float grain_k = mix(1.85, 0.50, clamp(lr * 3.2, 0.0, 1.0));
	col += vec3(g_n) * grain_strength * shadow_boost * grain_k;

	vec2 vpos = (uv * 2.0 - 1.0) * vec2(0.92, 0.86);
	float vig = 1.0 - smoothstep(0.68, 1.26, pow(length(vpos + vec2(0.03, -0.02)), corner_roundness * 0.95));
	col *= mix(1.0, vig, vignette_strength);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
