shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, cull_back;

uniform sampler2D stain : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bloody_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
varying mat4 view_to_stamp;
varying vec3 stamp_normal;

void vertex() {
	view_to_stamp = inverse(MODELVIEW_MATRIX);
	stamp_normal = normalize(MODELVIEW_MATRIX[2].xyz);
	// Include shallow wall trim in the receiver volume without offsetting the artwork.
	VERTEX.xy *= 1.38;
}

void fragment() {
	float depth = texture(opaque_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(2.0 * SCREEN_UV - 1.0, depth, 1.0);
	vec3 receiver = view.xyz / view.w;
	vec3 face = cross(dFdx(receiver), dFdy(receiver));
	float facing = abs(dot(face, stamp_normal)) / max(length(face), 0.000001);
	vec3 local = (view_to_stamp * vec4(receiver, 1.0)).xyz;
	vec2 uv = vec2(local.x, -local.y) + 0.5;
	if (facing < 0.48 || local.z > 0.05 || local.z < -0.28 || any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		discard;
	}
	vec2 warp = vec2(sin(uv.y * 20.0 + sin(uv.x * 11.0)), cos(uv.x * 17.0 + uv.y * 8.0));
	uv += warp * 0.011;
	vec4 blood = texture(stain, uv);
	if (blood.a < 0.04) { discard; }
	// Thick pooled centres go almost black-maroon; thin spatter rims keep a deeper arterial red.
	float body = smoothstep(0.35, 0.95, blood.a);
	ALBEDO = blood.rgb * mix(vec3(0.58, 0.40, 0.42), vec3(0.47, 0.27, 0.29), body);
	NORMAL_MAP = texture(bloody_normal, uv).rgb;
	// Compatibility has no auto-exposure: a glossy lobe under the hot flashlight greys the pool out.
	ROUGHNESS = mix(0.66, 0.54, body);
	SPECULAR = 0.10;
	ALPHA = blood.a * smoothstep(0.48, 0.76, facing);
}
