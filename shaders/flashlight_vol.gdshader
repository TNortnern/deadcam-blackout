shader_type spatial;
// Weapon-light haze: the light scattered toward the lens by damp, dusty air inside the beam.
//
// The mesh is the open CylinderMesh player_bodycam.gd builds for the cone (axis local +Y, 2.5 cm end at y = -h on the
// emitter, 1.15 m end at y = +h, h = 2.5). The shell itself is never shaded: every view ray that crosses the beam gets
// exactly one fragment (the entry face; the exit face if the lens is ever inside the cone), and that fragment
// integrates the in-scattered light along the ray through the TRUE cone, from where it enters to where it leaves the
// beam or meets the world (Forward+: depth buffer; Compatibility: the surfaces VFXManager's beam probes hit).
// So the haze is a soft column, brightest at the reflector and fading down the beam, with no bright shell rim, no ring
// at the open far end and no hard cut where the cone passes into a wall or floor. Dust density drifts and swirls in
// WORLD space, so sweeping the light reveals still air instead of dragging a pattern along with the beam.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 beam_color : source_color = vec3(0.84, 0.89, 0.97);
// player_bodycam.gd sets 0.009; haze_gain turns that into on-screen density
uniform float intensity : hint_range(0.0, 0.5) = 0.009;
uniform float haze_gain : hint_range(0.0, 200.0) = 7.0;
// Live 0..1 scale of the lamp (VFXManager: off, sputter, battery dip)
uniform float energy : hint_range(0.0, 2.0) = 1.0;
uniform float cone_half_height = 2.5;
uniform float cone_r_near = 0.025;
uniform float cone_r_far = 1.15;
// Radial profile: higher = the haze hugs the axis more (soft "Fresnel" shoulder, never a hard rim at the cone wall)
uniform float core_power : hint_range(1.0, 5.0) = 2.2;
// Distance falloff from the reflector: 1 / (1 + (d / falloff_dist) ^ falloff_pow)
uniform float falloff_dist : hint_range(0.2, 4.0) = 1.15;
uniform float falloff_pow : hint_range(0.5, 3.0) = 1.55;
// Share of the cone length over which the haze fades out before the far end
uniform float far_fade : hint_range(0.05, 1.0) = 0.5;
// The first metres in front of the lens: ramp in so the reflector never reads as a blob on the glass
uniform float near_ramp : hint_range(0.0, 1.5) = 0.35;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.42;
uniform float dust_scale : hint_range(0.1, 6.0) = 1.3;
uniform vec3 dust_drift = vec3(0.05, 0.022, -0.035);
uniform int march_steps : hint_range(2, 16) = 8;
// World planes the light lands on (xyz = unit normal facing the lens, w = dot(normal, point)). Used where there is no
// depth buffer to read (Compatibility); 0 = unclipped (the cone length only)
uniform int clip_plane_count : hint_range(0, 5) = 0;
uniform vec4 clip_planes[5];
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
#endif

varying vec3 v_local;
varying vec3 v_cam;

void vertex() {
	vec3 v = VERTEX;
	// The CylinderMesh has no caps: fold the 2.5 cm emitter ring onto the axis so a ray aimed into the reflector still
	// meets an entry face. The far end stays open: the lens sits behind the emitter, so no view ray enters there.
	if (v.y < 0.01 - cone_half_height) {
		v.xz = vec2(0.0);
	}
	VERTEX = v;
	v_local = v;
	v_cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

// Slow turbulent density in world space, -1..1 (sums of warped sines: smooth, no hash lattice to break on any compiler)
float dust_swirl(vec3 w, float t) {
	vec3 q = (w + dust_drift * t) * dust_scale;
	q += 0.62 * sin(q.zxy * 1.31 + vec3(0.0, 2.1, 4.2) + vec3(0.13, 0.17, 0.11) * t);
	float a = sin(q.x * 1.70 + q.z * 0.60) * sin(q.y * 1.30 - q.x * 0.50);
	float b = sin(dot(q, vec3(0.83, -0.61, 0.57)) * 2.6 - t * 0.21);
	return a * 0.62 + b * 0.38;
}

void fragment() {
	float h = cone_half_height;
	float k = max((cone_r_far - cone_r_near) / (2.0 * h), 1e-4); // radius gained per metre of axis
	float ya = -h - cone_r_near / k;                                // apex of the true cone, just behind the emitter
	vec3 ro = v_cam;
	vec3 rd = normalize(v_local - ro);
	vec3 ca = ro - vec3(0.0, ya, 0.0);
	float kk = k * k;
	bool cam_inside = ro.y > -h && ro.y < h && dot(ca.xz, ca.xz) < kk * ca.y * ca.y;
	// One fragment per ray: the entry face from outside, the exit face from inside
	if (FRONT_FACING == cam_inside) {
		discard;
	}
	float t_hit = length(v_local - ro);
	float t0 = cam_inside ? 0.0 : t_hit;
	float t1 = cam_inside ? t_hit : 1e5;
	if (!cam_inside) {
		// Where the ray leaves the cone: the next root of |p.xz|^2 = k^2 (p.y - ya)^2 on the forward nappe, or an end plane
		float qa = rd.x * rd.x + rd.z * rd.z - kk * rd.y * rd.y;
		float qb = ca.x * rd.x + ca.z * rd.z - kk * ca.y * rd.y;
		float qc = dot(ca.xz, ca.xz) - kk * ca.y * ca.y;
		float disc = qb * qb - qa * qc;
		if (disc > 0.0 && abs(qa) > 1e-6) {
			float sq = sqrt(disc);
			float ra = (-qb - sq) / qa;
			float rb = (-qb + sq) / qa;
			float lo = min(ra, rb);
			float hi = max(ra, rb);
			if (lo > t0 + 1e-3 && ro.y + rd.y * lo >= ya) {
				t1 = lo;
			} else if (hi > t0 + 1e-3 && ro.y + rd.y * hi >= ya) {
				t1 = hi;
			}
		}
		if (rd.y > 1e-5) {
			t1 = min(t1, (h - ro.y) / rd.y);
		} else if (rd.y < -1e-5) {
			t1 = min(t1, (-h - ro.y) / rd.y);
		}
	}
	vec3 ro_w = (MODEL_MATRIX * vec4(ro, 1.0)).xyz;
	vec3 rd_w = normalize(mat3(MODEL_MATRIX) * rd);
	// World metres per local unit (the cone node is normally unscaled)
	float inv_sc = 1.0 / max(length(MODEL_MATRIX[1].xyz), 1e-4);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// The first opaque surface along this ray
	float raw_depth = texture(depth_tex, SCREEN_UV).x;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	t1 = min(t1, length(sv.xyz / max(sv.w, 1e-6)) * inv_sc);
#endif
	for (int i = 0; i < 5; i++) {
		if (i >= clip_plane_count) {
			break;
		}
		vec4 pl = clip_planes[i];
		float pd = dot(pl.xyz, rd_w);
		if (pd < -1e-4) {
			float tp = (pl.w - dot(pl.xyz, ro_w)) / pd;
			if (tp > 0.0) {
				t1 = min(t1, tp * inv_sc);
			}
		}
	}
	if (t1 <= t0 + 1e-3) {
		discard;
	}

	int n = clamp(march_steps, 2, 16);
	float dt = (t1 - t0) / float(n);
	// Per-pixel stagger of the samples (interleaved gradient noise): no banding, no time shimmer on Compatibility
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	// Dust density at the near and far third of the lit segment (the eye cannot resolve more along one ray)
	float tt = TIME;
	float dn0 = 1.0 + dust_amount * dust_swirl(ro_w + rd_w * (t0 + (t1 - t0) * 0.25), tt);
	float dn1 = 1.0 + dust_amount * dust_swirl(ro_w + rd_w * (t0 + (t1 - t0) * 0.75), tt);
	float L = 2.0 * h;
	float sum = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= n) {
			break;
		}
		float f = (float(i) + jit) / float(n);
		float s = t0 + (t1 - t0) * f;
		vec3 p = ro + rd * s;
		float ax = max(p.y - ya, 1e-3);
		float q = length(p.xz) / (k * ax);                // 0 on the axis .. 1 on the cone wall
		float prof = pow(clamp(1.0 - q * q, 0.0, 1.0), core_power);
		float d = p.y + h;                                // metres down the beam from the reflector
		float fall = 1.0 / (1.0 + pow(max(d, 0.0) / falloff_dist, falloff_pow));
		float ff = 1.0 - smoothstep(L * (1.0 - far_fade), L, d);
		float nr = smoothstep(0.0, max(near_ramp, 1e-3), s);
		sum += prof * fall * ff * nr * mix(dn0, dn1, f);
	}
	sum *= dt;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// No auto-exposure lifts the dark frame on Compatibility / WebGL2: the same air needs more gain to read the same
	float r_gain = 8.0;
#else
	float r_gain = 1.0;
#endif
	float haze = 1.0 - exp(-intensity * haze_gain * r_gain * energy * sum);
	ALBEDO = beam_color;
	ALPHA = clamp(haze, 0.0, 1.0);
}
