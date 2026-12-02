shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// Heat shimmer above large roaring fires (desktop Forward+ only; PlayerBodycam never creates this card on the
// Compatibility / WebGL2 renderer).
//
// An upright card over the blaze re-draws the opaque scene behind it with a small rising, flowing UV offset, so brick
// courses, door frames and railings behind the flames visibly waver in the hot air. It draws before the flame cards
// (render_priority -3), which then paint over it: only the background is refracted, never the fire itself.
// Samples whose refracted position would land on something in front of the card (the weapon, an arm, a pillar) are
// left undistorted, so no foreground colour ever smears into the haze.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float strength : hint_range(0.0, 0.02) = 0.0055;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

void vertex() {
	// Cylindrical Y billboard: stays upright over the fire from every side
	vec3 world_pos = MODEL_MATRIX[3].xyz;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - world_pos;
	to_cam.y = 0.0;
	float l = length(to_cam);
	vec3 fwd = l > 0.001 ? to_cam / l : vec3(0.0, 0.0, 1.0);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(fwd * length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(world_pos, 1.0));
}

void fragment() {
	float h = 1.0 - UV.y; // 0 at the flame tips, 1 at the top of the column
	float x = abs(UV.x - 0.5) * 2.0;
	// Column of hot air: full strength low and central, thinning upward and to the sides
	float mask = (1.0 - smoothstep(0.35, 1.0, x + h * 0.25)) * smoothstep(0.0, 0.10, h) * (1.0 - smoothstep(0.45, 1.0, h));
	mask *= fade_alpha;
	if (mask < 0.01) {
		discard;
	}
	vec2 nuv = vec2(UV.x * 1.7 + seed, UV.y * 1.25 + TIME * 0.62);
	vec2 n = texture(noise_tex, nuv).rg - 0.5;
	n += (texture(noise_tex, nuv * 2.7 + vec2(TIME * 0.21, TIME * 0.95)).gb - 0.5) * 0.5;
	vec2 off = n * strength * mask * vec2(1.0, 0.6);
	// Reject offsets that would pull in geometry standing in front of this card
	float d_off = texture(depth_tex, SCREEN_UV + off).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4((SCREEN_UV + off) * 2.0 - 1.0, d_off, 1.0);
	float scene_z = -vp.z / vp.w;
	if (scene_z < -VERTEX.z - 0.05) {
		off = vec2(0.0);
	}
	ALBEDO = texture(screen_tex, SCREEN_UV + off).rgb;
	ALPHA = smoothstep(0.0, 0.25, mask);
}
