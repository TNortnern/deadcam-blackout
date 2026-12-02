shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

uniform sampler2D billow : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
varying vec4 lobe;

void vertex() {
	lobe = INSTANCE_CUSTOM;
	vec3 right = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	vec3 up = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = 2.0 * UV - 1.0;
	float angle = (lobe.x - 0.5) * 4.0;
	vec2 uv = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * q;
	vec2 noise_uv = uv * 0.39 + vec2(lobe.x * 4.7, lobe.x * 2.6 - lobe.y * 0.23);
	vec3 n = texture(noise_map, noise_uv).rgb;
	vec4 tex = texture(billow, clamp(uv * 0.48 + 0.5 + (n.rg - 0.5) * 0.12, 0.0, 1.0));
	float density = tex.a * (1.0 - smoothstep(0.54, 0.98, length(q) + (n.r - 0.5) * 0.30));
	float alpha = density * lobe.z * mix(0.45, 1.35, n.g);
	if (alpha < 0.009) { discard; }
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 charcoal = vec3(0.083, 0.080, 0.077);
	vec3 ash = vec3(0.31, 0.30, 0.28);
#else
	vec3 charcoal = vec3(0.009, 0.008, 0.008);
	vec3 ash = vec3(0.092, 0.086, 0.079);
#endif
	ALBEDO = mix(charcoal, ash, clamp(n.r * 0.71 + tex.r * 0.30 + (0.45 - UV.y) * 0.28, 0.0, 1.0));
	ALBEDO += vec3(0.20, 0.072, 0.015) * smoothstep(0.25, 0.88, UV.y) * lobe.w;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
