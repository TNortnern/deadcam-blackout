#!/usr/bin/env python3
"""Blender 5.3 builder for the heavy / silhouette zombie kits:

    Butcher       (tactical body)  -> assets/models/zombie_kit_butcher.glb
    Siege Brute   (tactical body)  -> assets/models/zombie_kit_siege.glb
    Runner        (runner body)    -> assets/models/zombie_kit_runner.glb
    Spitter hazmat companion (patient body) -> assets/models/zombie_kit_spitter_hazmat.glb

    blender -b -P tools/build_bulky_zombie_kits.py -- --kit all              # build, bake, export, preview
    blender -b -P tools/build_bulky_zombie_kits.py -- --kit siege --stage geo  # geometry preview only

Same conventions as tools/build_zombie_kits.py (shared helpers in tools/zombie_kit_lib.py):
mesh nodes are named `<BoneKey>__<PartName>`, vertices live in the game's rest-pose character space
(metres, +Y up, facing +Z, character's left = +X) with identity node transforms, fitted against the
reference bodies in <scratch>/zombie_refs.  Surface sources are the photo textures in
<scratch>/zombie_kits/tex, layered with procedural wear / blood / grime and baked to one 1024px
atlas per final material (base colour, tangent normal, occlusion-roughness-metallic).

After export every GLB is rewritten with metadata-free JPEGs: Blender 5.3 writes OIIO comment + ICC
APPn segments that Godot 4.7's libjpeg-turbo loader rejects (same fix as tools/env_props_kit.py).
"""
import bpy, bmesh, math, os, sys, random, struct, json
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zombie_kit_lib as K
from zombie_kit_lib import V, smoothstep, lerp

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_MODELS = os.path.join(REPO, "assets", "models")
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
RAD = math.radians
SKIN_EDGE = (0.062, 0.046, 0.040)

# =========================================================================== source materials
_IRON = dict(tex="src_rust_steel.jpg", scale=4.5, rough=(0.94, 0.52), metal=(0.30, 0.90), lum_range=(0.08, 0.55), bump=0.9, bump_dist=0.006,
             wear=dict(color=(0.30, 0.29, 0.28), amount=0.65, rough=0.40, metal=1.0, radius=0.003))
K.SRC_SPECS.update({
    # ---- butcher
    "b_leather": dict(final="ButcherLeather", tex="src_leather.jpg", scale=4.0, rough=(0.80, 0.50), tint=(0.42, 0.33, 0.27), bump=1.0, bump_dist=0.007,
                      wear=dict(color=(0.26, 0.15, 0.08), amount=0.55, rough=0.70, radius=0.003),
                      blood=dict(amount=0.92, lo=0.50, scale=5.5, rough=0.38, color=(0.050, 0.004, 0.003)),
                      grime=dict(amount=0.40, scale=4.0, color=(0.06, 0.035, 0.025))),
    "b_strap": dict(final="ButcherLeather", tex="src_leather.jpg", scale=6.0, rough=(0.86, 0.56), tint=(0.36, 0.28, 0.22), bump=0.9, bump_dist=0.005,
                    wear=dict(color=(0.30, 0.18, 0.10), amount=0.5, rough=0.72, radius=0.002), blood=dict(amount=0.6, lo=0.58),
                    grime=dict(amount=0.35, scale=6.0)),
    "b_grip": dict(final="ButcherLeather", tex="src_leather.jpg", scale=9.0, rough=(0.74, 0.46), tint=(0.25, 0.19, 0.15), bump=1.1, bump_dist=0.004,
                   wear=dict(color=(0.40, 0.26, 0.15), amount=0.6, rough=0.55, radius=0.0015), blood=dict(amount=0.7, lo=0.55, scale=14.0)),
    "b_iron": dict(final="ButcherIron", **_IRON),
    "b_blade": dict(final="ButcherBlade", tex="src_rust_steel.jpg", scale=3.2, hsv=(0.5, 0.55, 1.05), tint=(0.62, 0.60, 0.58),
                    rough=(0.86, 0.30), metal=(0.55, 0.98), lum_range=(0.10, 0.60), bump=0.8, bump_dist=0.004,
                    wear=dict(color=(0.58, 0.58, 0.59), amount=0.95, rough=0.22, metal=1.0, radius=0.004, lo=0.86),
                    blood=dict(amount=0.75, lo=0.54, scale=6.0, rough=0.30, color=(0.055, 0.004, 0.003)),
                    grime=dict(amount=0.25, scale=5.0, color=(0.10, 0.06, 0.04), rough=0.8)),
    # ---- siege brute
    "s_iron": dict(final="SiegeIron", tex="src_rust_steel.jpg", scale=3.6, hsv=(0.5, 0.75, 0.80), rough=(0.92, 0.48), metal=(0.35, 0.92),
                   lum_range=(0.06, 0.50), bump=1.0, bump_dist=0.007,
                   wear=dict(color=(0.27, 0.26, 0.25), amount=0.7, rough=0.38, metal=1.0, radius=0.004),
                   grime=dict(amount=0.45, scale=3.5, color=(0.05, 0.04, 0.035), rough=0.9), blood=dict(amount=0.45, lo=0.62)),
    "s_weld": dict(final="SiegeIron", tex="src_rust_steel.jpg", scale=11.0, hsv=(0.5, 0.6, 0.6), rough=(0.96, 0.66), metal=(0.30, 0.80),
                   lum_range=(0.05, 0.45), bump=1.3, bump_dist=0.003),
    "s_trim": dict(final="SiegeIron", tex="src_brass.jpg", scale=6.0, rough=(0.74, 0.36), metal=(0.55, 0.96), lum_range=(0.15, 0.7),
                   tint=(0.80, 0.68, 0.46), bump=0.6, bump_dist=0.004, wear=dict(color=(0.70, 0.52, 0.20), amount=0.55, rough=0.3, metal=1.0, radius=0.002),
                   grime=dict(amount=0.35, scale=5.0)),
    "s_brass": dict(final="SiegeTank", tex="src_brass.jpg", scale=7.0, rough=(0.72, 0.34), metal=(0.55, 0.96), lum_range=(0.15, 0.7),
                    tint=(0.86, 0.74, 0.50), bump=0.6, bump_dist=0.004, wear=dict(color=(0.72, 0.55, 0.22), amount=0.55, rough=0.28, metal=1.0, radius=0.0015)),
    "s_steel": dict(final="SiegeTank", **_IRON),
    "s_leather": dict(final="SiegeTank", tex="src_leather.jpg", scale=5.5, rough=(0.86, 0.56), tint=(0.40, 0.32, 0.27), bump=0.9, bump_dist=0.006,
                      wear=dict(color=(0.30, 0.18, 0.10), amount=0.5, rough=0.72, radius=0.002), grime=dict(amount=0.4, scale=6.0)),
    "s_gauge": dict(final="SiegeTank", tex="src_visor.jpg", scale=9.0, tint=(0.80, 0.80, 0.74), rough=(0.30, 0.10), lum_range=(0.15, 0.6), bump=0.3, bump_dist=0.002),
    "s_visor": dict(final="SiegeVisor", tex="src_visor.jpg", scale=6.0, tint=(1.00, 0.62, 0.20), rough=(0.32, 0.10), lum_range=(0.15, 0.6),
                    bump=0.5, bump_dist=0.003),
    # ---- runner
    # heavy asylum straitjacket canvas: filthy off-white, soaked with old brown and fresh arterial blood
    "r_suit": dict(final="RunnerTatters", tex="src_canvas.jpg", scale=4.5, hsv=(0.5, 0.40, 1.0), tint=(0.66, 0.62, 0.54), rough=(0.96, 0.76), bump=1.1, bump_dist=0.006,
                   blood=dict(amount=1.0, lo=0.46, scale=5.0, rough=0.42, color=(0.16, 0.008, 0.006)),
                   grime=dict(amount=0.62, color=(0.16, 0.12, 0.08), scale=4.0, rough=0.95)),
    "r_strap": dict(final="RunnerTatters", tex="src_leather.jpg", scale=6.0, rough=(0.84, 0.52), tint=(0.27, 0.16, 0.11), bump=1.0, bump_dist=0.006,
                    wear=dict(color=(0.34, 0.20, 0.12), amount=0.55, rough=0.70, radius=0.002), blood=dict(amount=0.6, lo=0.56),
                    grime=dict(amount=0.35, scale=6.0)),
    "r_steel": dict(final="RunnerSteel", **_IRON),
    "r_brass": dict(final="RunnerSteel", tex="src_brass.jpg", scale=7.0, rough=(0.74, 0.36), metal=(0.55, 0.96), lum_range=(0.15, 0.7),
                    tint=(0.78, 0.64, 0.42), bump=0.6, bump_dist=0.004, wear=dict(color=(0.70, 0.52, 0.20), amount=0.5, rough=0.3, metal=1.0, radius=0.0015),
                    grime=dict(amount=0.45, scale=5.0)),
    # raw, wet sinew and vertebrae showing through the torn back
    "r_sinew": dict(final="RunnerFlesh", tex="src_infected_flesh.jpg", scale=3.4, rough=(0.50, 0.20), bump=1.6, bump_dist=0.006,
                    hsv=(0.5, 1.10, 0.80), tint=(0.62, 0.20, 0.17),
                    veins=dict(scale=12.0, width=0.03, amount=0.45, color=(0.05, 0.008, 0.012), warp=0.14),
                    blood=dict(amount=0.70, lo=0.48, scale=11.0, rough=0.22, color=(0.10, 0.006, 0.004)),
                    prox=dict(color=SKIN_EDGE, rough=0.80, lo=0.35, hi=0.95, breakup=0.45)),
    # ---- spitter hazmat companion
    "h_suit": dict(final="HazmatTatters", tex="src_canvas.jpg", scale=4.0, tint=(0.80, 0.62, 0.18), rough=(0.80, 0.52), bump=0.9, bump_dist=0.006,
                   blood=dict(amount=0.55, lo=0.60, color=(0.18, 0.20, 0.03), rough=0.3),
                   grime=dict(amount=0.65, color=(0.11, 0.09, 0.04), scale=3.5, rough=0.9)),
    "h_rubber": dict(final="HazmatTatters", tex="src_armor_shell.jpg", scale=5.0, rough=(0.82, 0.55), lum_range=(0.03, 0.35), tint=(0.62, 0.62, 0.60),
                     bump=0.7, bump_dist=0.003, grime=dict(amount=0.45, color=(0.16, 0.14, 0.06), scale=5.0)),
    "h_brass": dict(final="HazmatTatters", tex="src_brass.jpg", scale=7.0, rough=(0.72, 0.34), metal=(0.55, 0.96), lum_range=(0.15, 0.7),
                    tint=(0.80, 0.70, 0.48), bump=0.6, bump_dist=0.004),
    "h_blister": dict(final="SpitterBlister", tex="src_bile_sac.jpg", scale=2.6, offset=(0.40, 0.20, 0.15), rough=(0.40, 0.18), bump=0.6, bump_dist=0.006,
                      hsv=(0.5, 1.15, 1.0),
                      veins=dict(scale=10.0, width=0.020, amount=0.45, color=(0.07, 0.015, 0.03), warp=0.22, warp_scale=7.0, break_scale=5.0),
                      prox=dict(tex="src_infected_flesh.jpg", scale=3.5, tint=(0.42, 0.34, 0.36), rough=0.55, lo=0.30, hi=0.85)),
    "h_flesh": dict(final="SpitterBlister", tex="src_infected_flesh.jpg", scale=3.2, rough=(0.72, 0.42), bump=0.8, bump_dist=0.008,
                    tint=(0.46, 0.40, 0.34),
                    veins=dict(scale=11.0, width=0.03, amount=0.5, color=(0.05, 0.02, 0.03), warp=0.12),
                    prox=dict(color=SKIN_EDGE, rough=0.75, lo=0.45, hi=0.95, breakup=0.5)),
})


def paint_material(key, final, paint=(0.36, 0.035, 0.022)):
    """Chipped, rust-bleeding enamel over rusted steel (the Siege Brute's pressure tank).
    Built with the same HOLD_ / BAKE_EMIT / BAKE_TARGET contract as zombie_kit_lib.src_material."""
    mat = bpy.data.materials.new("SRC_" + key)
    nt = K.node_tree(mat)
    nt.nodes.clear()
    L = nt.links
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    obj = tc.outputs["Object"]
    rust = K._box_tex(nt, obj, "src_rust_steel.jpg", 4.0)
    rlum = K._lum(nt, rust)
    # enamel: two-tone red with sun-faded patches and grime streaks running down (+Z in Blender = up)
    fade, _c = K._noise(nt, obj, 3.0, 4.0, 0.6, offset=2.7)
    pcol = K._mix(nt, K._ramp(nt, fade, 0.35, 0.70), paint, (paint[0] * 1.45, paint[1] * 1.6, paint[2] * 1.5))
    streak_vec = nt.nodes.new("ShaderNodeMapping")
    streak_vec.inputs["Scale"].default_value = (14.0, 14.0, 1.2)
    L.new(obj, streak_vec.inputs["Vector"])
    st = nt.nodes.new("ShaderNodeTexNoise")
    st.inputs["Scale"].default_value = 3.0
    st.inputs["Detail"].default_value = 6.0
    L.new(streak_vec.outputs["Vector"], st.inputs["Vector"])
    streak = K._math(nt, 'MULTIPLY', K._ramp(nt, st.outputs[0], 0.52, 0.70), 0.65, clamp=True)
    pcol = K._mix(nt, streak, pcol, (0.10, 0.035, 0.02))
    # chips: large flakes + edge wear expose the rust underneath
    ch1, _c = K._noise(nt, obj, 7.0, 8.0, 0.62, offset=5.3)
    ch2, _c = K._noise(nt, obj, 22.0, 6.0, 0.6, offset=8.1)
    chips = K._math(nt, 'MAXIMUM', K._ramp(nt, ch1, 0.60, 0.635), K._math(nt, 'MULTIPLY', K._ramp(nt, ch2, 0.64, 0.66), 0.85))
    bev = nt.nodes.new("ShaderNodeBevel")
    bev.samples = 6
    bev.inputs["Radius"].default_value = 0.005
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = 'DOT_PRODUCT'
    L.new(bev.outputs["Normal"], dot.inputs[0])
    L.new(geo.outputs["Normal"], dot.inputs[1])
    edge = K._ramp(nt, dot.outputs["Value"], 0.88, 0.99, 1.0, 0.0)
    eb, _c = K._noise(nt, obj, 40.0, 5.0, 0.7, offset=1.9)
    edge = K._math(nt, 'MULTIPLY', edge, K._ramp(nt, eb, 0.30, 0.6), clamp=True)
    expose = K._math(nt, 'MAXIMUM', chips, edge, clamp=True)
    col = K._mix(nt, expose, pcol, rust)
    rough = K._mix(nt, expose, K._ramp(nt, fade, 0.3, 0.8, 0.42, 0.62), K._ramp(nt, rlum, 0.08, 0.55, 0.92, 0.55))
    metal = K._mix(nt, expose, 0.0, K._ramp(nt, rlum, 0.0, 1.0, 0.3, 0.85))
    height = K._mix(nt, expose, 0.62, K._math(nt, 'MULTIPLY', rlum, 0.8))
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.8
    bump.inputs["Distance"].default_value = 0.004
    L.new(height, bump.inputs["Height"])
    hold = {}
    for nm, sock in (("col", col), ("rough", rough), ("metal", metal)):
        m = nt.nodes.new("ShaderNodeMix")
        m.data_type = 'RGBA'
        m.inputs[0].default_value = 0.0
        L.new(sock, m.inputs[6])
        m.name = "HOLD_" + nm
        hold[nm] = m.outputs[2]
    L.new(hold["col"], bsdf.inputs["Base Color"])
    L.new(hold["rough"], bsdf.inputs["Roughness"])
    L.new(hold["metal"], bsdf.inputs["Metallic"])
    L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    em = nt.nodes.new("ShaderNodeEmission")
    em.name = "BAKE_EMIT"
    L.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    tgt = nt.nodes.new("ShaderNodeTexImage")
    tgt.name = "BAKE_TARGET"
    mat["final"] = final
    K._SRC[key] = mat
    return mat


# =========================================================================== generic shapes
def nearest_index(pts, fn):
    return min(range(len(pts)), key=lambda i: fn(pts[i]))


def front_panel(body, name, mat, hw_fn, y0, y1, sign=1.0, kx=1.6, clear=0.016, ny=15, nx=13, zmax=0.45, drape_below=None,
                thick=0.008, bevel=0.0025, corner=6.0, zbias=0.0, offset=1.0):
    """Curved panel (apron / breastplate) in front of (sign=+1) or behind (-1) the torso.
    Its depth per row clears every body hit within the panel footprint (hits deeper than zmax are ignored)."""
    ys = K.linspace(y0, y1, 41)
    req = []
    for y in ys:
        hw = hw_fn((y - y0) / (y1 - y0) * 2 - 1)
        zr = -9.0
        for p in K.linspace(-1.0, 1.0, 17):
            x = p * hw
            h = body.ray((x, y, sign * 1.5), (0, 0, -sign))
            if h is not None and sign * h.z < zmax:
                zr = max(zr, sign * h.z + kx * x * x)
        req.append(zr)
    known = [r for r in req if r > -8]
    fill = min(known) if known else 0.2
    req = [r if r > -8 else fill for r in req]
    sm = K.smooth_list(req, 4)
    req = [max(a, b) for a, b in zip(req, sm)]
    req = K.smooth_list(req, 3)
    req = [max(a, b) + clear for a, b in zip(req, [r for r in req])]
    if drape_below is not None:          # below this height the panel hangs: never tucks back in
        for i in range(len(ys) - 1, -1, -1):
            pass
        order = sorted(range(len(ys)), key=lambda i: -ys[i])
        prev = None
        for i in order:
            if ys[i] < drape_below and prev is not None:
                req[i] = max(req[i], req[prev] + 0.012 * (ys[prev] - ys[i]) / 0.05)
            prev = i

    def zrow(y):
        t = (y - y0) / (y1 - y0) * (len(ys) - 1)
        j = min(max(int(t), 0), len(ys) - 2)
        return lerp(req[j], req[j + 1], t - j) + zbias

    def fn(u, v):
        p_, q_ = K.squircle(u, v, corner)
        y = lerp(y0, y1, (q_ + 1) * 0.5)
        x = p_ * hw_fn(q_)
        return V((x, y, sign * (zrow(y) - kx * x * x)))

    gv, gf, pr = K.grid(fn, K.linspace(-1, 1, nx), K.linspace(-1, 1, ny))
    ob = K.new_obj(name, gv, gf, mat, proj=pr)
    K.fix_normals(ob, toward_dir=Z * sign)
    K.plate(ob, thick, bevel=bevel, offset=offset, sharp=45)
    return ob, fn


def loop_strap(body, c, e1, e2, n, width, thick, R=0.45, rmax=0.30, clearance=0.003, lift=None, rmin=None, smooth=3):
    pts, nr, an = K.arc_path(body, c, e1, e2, 0, 0, n, R=R, clearance=clearance, smooth=smooth, closed=True, rmax=rmax, lift=lift, rmin=rmin)
    return K.strap(pts, nr, width, thick, closed=True), pts, nr, an


def chain(start, direction, n_links, link_len=0.034, link_w=0.020, wire=0.0042, sag=None, seed=3):
    """Hanging chain of alternating oval links from `start` along `direction` (each link turned 90 deg)."""
    rnd = random.Random(seed)
    d = V(direction).normalized()
    side = d.orthogonal().normalized()
    out = []
    p = V(start)
    pitch = link_len - wire * 2.2
    for i in range(n_links):
        ax = side if i % 2 == 0 else d.cross(side).normalized()
        ax = (ax + V((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15)))).normalized()
        ax = (ax - d * ax.dot(d)).normalized()
        c = p + d * (pitch * 0.5)
        path = []
        for k in range(16):
            t = 2 * math.pi * k / 16
            path.append(c + d * (math.cos(t) * (link_len * 0.5 - wire)) + ax * (math.sin(t) * (link_w * 0.5 - wire)))
        out.append(K.tube(path, wire, 6, closed=True, up=ax))
        p = p + d * pitch
    return out, p


def meat_hook(top, down, side, size=0.15, wire=0.0058):
    """Rusted S-shaped butcher's hook hanging from `top`: small top eye-curl, long shank, big lower curl ending in a point."""
    down, side = V(down).normalized(), V(side).normalized()
    pts = []
    # upper curl (hangs over a link)
    for k in range(10):
        t = math.pi * (0.15 + 1.0 * k / 9)
        pts.append(V(top) + side * (math.cos(t) * size * 0.11) - down * (math.sin(t) * size * 0.11) + down * (size * 0.02))
    pts.reverse()
    shank_top = pts[-1]
    for k in range(1, 6):
        pts.append(shank_top + down * (size * 0.55 * k / 5))
    base = pts[-1]
    rr = size * 0.20
    cc = base + side * rr
    for k in range(1, 16):
        t = math.pi + math.pi * 1.25 * k / 15
        pts.append(cc + side * (math.cos(t) * rr) - down * (math.sin(t) * rr * 1.05))
    n = len(pts)
    verts, faces = [], []
    sides = 7
    u_prev = side.cross(down)
    for i, p in enumerate(pts):
        tan = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t_, u_, w_ = K.frame_from(tan, u_prev)
        u_prev = u_
        r = wire * (1.0 if i < n - 6 else max(0.12, (n - 1 - i) / 6.0))
        for k in range(sides):
            a = 2 * math.pi * k / sides
            verts.append(p + (u_ * math.cos(a) + w_ * math.sin(a)) * r)
    for i in range(n - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(sides - 1, -1, -1)))
    tip = len(verts)
    verts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * wire * 0.8)
    for k in range(sides):
        faces.append(((n - 1) * sides + k, (n - 1) * sides + (k + 1) % sides, tip))
    return verts, faces


def eye_bolt(pos, nrm, ring_axis, r=0.011, wire=0.0035):
    n = V(nrm).normalized()
    a = V(ring_axis).normalized()
    a = (a - n * a.dot(n)).normalized()
    parts = [K.dome(pos, n, wire * 2.4, wire * 1.6, hex_head=True)]
    c = pos + n * (r + wire * 1.2)
    path = [c + n * (math.cos(2 * math.pi * k / 14) * r) + a * (math.sin(2 * math.pi * k / 14) * r) for k in range(14)]
    parts.append(K.tube(path, wire, 6, closed=True, up=n.cross(a)))
    return parts, c - n * 0.0 + n * (r * 1.0)


def dome_lame(name, mat, c, pole, lateral, R, p0, p1, a_half, nu, nv, thick, corner=4.0, full=False, roll=0.0045, bevel=0.0018):
    """One lame of a pauldron: a spherical band around `pole` (polar p0..p1), azimuth +-a_half around `lateral`.
    full=True makes a closed cap (p0 = 0).  Returns (object, surface fn, rolled-edge tube verts/faces)."""
    e3 = V(pole).normalized()
    e1 = (V(lateral) - e3 * V(lateral).dot(e3)).normalized()
    e2 = e3.cross(e1)

    def pt(ph, az, grow=0.0):
        d = e3 * math.cos(ph) + (e1 * math.cos(az) + e2 * math.sin(az)) * math.sin(ph)
        return V(c) + d * (R(ph, az) + grow)

    if full:
        nth = nu
        ths = [2 * math.pi * i / nth for i in range(nth)]
        phs = K.linspace(p1 / nv, p1, nv)
        v_, f_, _ = K.grid(lambda th, ph: pt(ph, th), ths, phs, close_u=True)
        pole_i = len(v_)
        v_.append(pt(0.0, 0.0))
        f_ += [(pole_i, (i + 1) % nth, i) for i in range(nth)]
        ob = K.new_obj(name, v_, f_, mat)
        rim = [pt(p1, th, 0.0) for th in ths]
        edge = K.tube(rim, roll, 6, closed=True)

        def fn(u, v):
            return pt(lerp(0.0, p1, (v + 1) * 0.5), u * math.pi)
    else:
        def fn(u, v):
            pu, qv = K.squircle(u, v, corner)
            return pt(lerp(p0, p1, (qv + 1) * 0.5), a_half * pu)
        v_, f_, _ = K.grid(fn, K.linspace(-1, 1, nu), K.linspace(-1, 1, nv))
        ob = K.new_obj(name, v_, f_, mat)
        rim = [fn(u, 1.0) for u in K.linspace(-0.97, 0.97, 30)]
        edge = K.tube(rim, roll, 6)
    K.fix_normals(ob, away_from=V(c))
    K.plate(ob, thick, bevel=bevel, offset=1.0, sharp=42)
    return ob, fn, edge, pt


def body_radius_max(body, c, pole, lateral, p0, p1, a_half, rmax=0.26, n=9, full=False):
    e3 = V(pole).normalized()
    e1 = (V(lateral) - e3 * V(lateral).dot(e3)).normalized()
    e2 = e3.cross(e1)
    best = 0.0
    for ph in K.linspace(p0, p1, n):
        for az in (K.linspace(-math.pi, math.pi, 24) if full else K.linspace(-a_half, a_half, n + 4)):
            d = (e3 * math.cos(ph) + (e1 * math.cos(az) + e2 * math.sin(az)) * math.sin(ph)).normalized()
            h = body.ray(V(c) + d * 0.5, -d, 0.5)
            if h is not None:
                r = (h - V(c)).dot(d)
                if r < rmax:
                    best = max(best, r)
    return best


def torso_cloth(body, name, mat, cx, cz, y_lo_fn, y_hi_fn, a0, a1, na=64, nv=20, clear=0.006, slack=0.006, rmax=0.30,
                tear=None, holes=0.0, seed=1, thick=0.0026, flutter=0.004, cut=None):
    """Cloth wrapped round the torso (vertical axis through (cx, cz)).  Angle 0 faces +Z, +pi/2 is the character's left.
    y_lo_fn / y_hi_fn(angle) give the ragged hem and top edge; holes > 0 punches noise-shaped tears."""
    closed = abs((a1 - a0) - 2 * math.pi) < 1e-6
    angs = [a0 + (a1 - a0) * i / (na if closed else na - 1) for i in range(na)]
    ylo = min(y_lo_fn(a) for a in angs)
    yhi = max(y_hi_fn(a) for a in angs)
    ys = K.linspace(ylo - 0.01, yhi + 0.01, 26)
    table = []
    for y in ys:
        c = V((cx, y, cz))
        raw = []
        for a in angs:
            d = V((math.sin(a), 0.0, math.cos(a)))
            h = body.ray(c + d * 0.6, -d, 0.6)
            r = (h - c).length if h is not None else None
            if r is not None and r > rmax:
                r = None
            raw.append(r)
        raw = K.fill_none(raw, closed, 0.15)
        sm = K.smooth_list(raw, 3, closed)
        table.append([max(p, q) for p, q in zip(raw, sm)])
    for i in range(na):
        col = [row[i] for row in table]
        sm = K.smooth_list(col, 2)
        for j, row in enumerate(table):
            row[i] = max(col[j], sm[j])

    def rad(y, i):
        t = (min(max(y, ys[0]), ys[-1]) - ys[0]) / (ys[-1] - ys[0]) * (len(ys) - 1)
        j = min(int(t), len(ys) - 2)
        return lerp(table[j][i], table[j + 1][i], t - j)

    verts, faces = [], []
    for j in range(nv):
        v = j / (nv - 1)
        for i, a in enumerate(angs):
            y = lerp(y_lo_fn(a), y_hi_fn(a), v)
            d = V((math.sin(a), 0.0, math.cos(a)))
            fold = flutter * noise.noise(V((math.sin(a) * 2.2, y * 9.0, math.cos(a) * 2.2 + seed)))
            loose = slack * (1.0 - v) ** 2
            verts.append(V((cx, y, cz)) + d * (rad(y, i) + clear + loose + fold))
    for j in range(nv - 1):
        for i in range(na if closed else na - 1):
            p_, q_ = j * na + i, j * na + (i + 1) % na
            faces.append((p_, q_, q_ + na, p_ + na))
    if holes > 0.0:
        keep = []
        for f in faces:
            cc = sum((verts[k] for k in f), V((0, 0, 0))) / 4.0
            nz = noise.noise(V((cc.x * 9.0 + seed, cc.y * 9.0, cc.z * 9.0)))
            if nz > 1.0 - holes:
                continue
            keep.append(f)
        faces = keep
    if cut is not None:                  # explicit rips: drop every face whose centre the callback claims
        faces = [f for f in faces if not cut(sum((verts[k] for k in f), V((0, 0, 0))) / float(len(f)))]
    ob = K.new_obj(name, verts, faces, mat)
    K.fix_normals(ob, away_from=V((cx, (ylo + yhi) * 0.5, cz)))
    K.mod(ob, 'SOLIDIFY', thickness=thick, offset=1.0, use_even_offset=True)
    K.shade(ob, 60)
    return ob, rad, angs


def corrugated_hose(pts, r, rib=0.018, depth=0.18, sides=10, torn_end=True, seed=4):
    pts = K.resample(pts, 0.004)
    n = len(pts)
    acc = [0.0]
    for a, b in zip(pts, pts[1:]):
        acc.append(acc[-1] + (b - a).length)
    verts, faces = [], []
    u_prev = V((0, 1, 0))
    rnd = random.Random(seed)
    for i, p in enumerate(pts):
        tan = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t_, u_, w_ = K.frame_from(tan, u_prev)
        u_prev = u_
        rr = r * (1.0 + depth * 0.5 * math.cos(acc[i] / rib * 2 * math.pi))
        for k in range(sides):
            a = 2 * math.pi * k / sides
            ragged = 1.0
            if torn_end and i == n - 1:
                ragged = 1.0 + rnd.uniform(-0.05, 0.25)
            verts.append(p + (u_ * math.cos(a) + w_ * math.sin(a)) * rr * ragged + (t_ * rnd.uniform(0.0, 0.010) if (torn_end and i == n - 1) else V((0, 0, 0))))
    for i in range(n - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(sides - 1, -1, -1)))
    return verts, faces



def head_bvh(body):
    from mathutils.bvhtree import BVHTree
    verts, polys = [], []
    for o in body.objects:
        if not o.name.startswith("REF_LeePerry"):
            continue
        base = len(verts)
        verts += [v.co.copy() for v in o.data.vertices]
        polys += [[base + i for i in pp.vertices] for pp in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def scalp_arc(bvh, c, e1, e2, a0, a1, n, clear=0.004, lift=None):
    """Path lying directly on the scalp (head mesh only), outward normals in the (e1, e2) plane."""
    c, e1, e2 = V(c), V(e1).normalized(), V(e2).normalized()
    rs = []
    angs = K.linspace(a0, a1, n)
    for a in angs:
        d = e1 * math.cos(a) + e2 * math.sin(a)
        hit = bvh.ray_cast(c + d * 0.4, -d, 0.4)[0]
        rs.append((hit - c).length if hit is not None else None)
    rs = K.fill_none(rs, False, 0.12)
    sm = K.smooth_list(rs, 2)
    rs = [max(a_, b_) for a_, b_ in zip(rs, sm)]
    pts = [c + (e1 * math.cos(a) + e2 * math.sin(a)) * r for a, r in zip(angs, rs)]
    pn = e1.cross(e2)
    out, nrm = [], []
    for i in range(n):
        tan = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        nn = tan.cross(pn).normalized()
        dd = e1 * math.cos(angs[i]) + e2 * math.sin(angs[i])
        if nn.dot(dd) < 0:
            nn = -nn
        out.append(pts[i] + nn * (clear + (lift(pts[i]) if lift else 0.0)))
        nrm.append(nn)
    return out, nrm

# =========================================================================== BUTCHER (tactical)
def kit_butcher(body):
    parts = []
    # ------------------------------------------------------------------ apron bib (Spine2) + skirt (Hips)
    bib, bib_fn = front_panel(body, "bib", "b_leather", lambda q: lerp(0.235, 0.150, smoothstep(-1.0, 1.0, q)), 0.090, 0.585,
                              kx=1.35, clear=0.018, ny=17, nx=13, thick=0.009, bevel=0.003, corner=7.0)
    skirt, skirt_fn = front_panel(body, "skirt", "b_leather", lambda q: lerp(0.300, 0.250, smoothstep(-1.0, 1.0, q)), -0.385, 0.150,
                                  kx=1.05, clear=0.024, ny=15, nx=13, zmax=0.40, drape_below=0.06, thick=0.009, bevel=0.003, corner=8.0, zbias=0.004)
    hem, iron, strap = K.Buf(), K.Buf(), K.Buf()
    # rolled + stitched hems: a low welt just inside the edge
    for fn_, ulim, vlim, z_off in ((bib_fn, 0.97, 0.97, 0.009), (skirt_fn, 0.975, 0.975, 0.009)):
        path = []
        for u in K.linspace(-ulim, ulim, 30):
            path.append(fn_(u, -vlim))
        for v in K.linspace(-vlim, vlim, 26)[1:]:
            path.append(fn_(ulim, v))
        for u in K.linspace(ulim, -ulim, 30)[1:]:
            path.append(fn_(u, vlim))
        for v in K.linspace(vlim, -vlim, 26)[1:-1]:
            path.append(fn_(-ulim, v))
        hem.add(K.tube([p + Z * z_off for p in path], 0.0028, 5, closed=True))
    # waist belt (Spine2): heavy leather round the vest, iron roller buckle at the front-left
    yb = 0.120
    belt_vf, bpts, bnr, ban = loop_strap(body, V((0.0, yb, -0.01)), Z, X, 72, 0.050, 0.0065, R=0.6, rmax=0.36, clearance=0.0,
                                         rmin=None, smooth=4)
    # push the belt out over the apron where they overlap
    zb = bib_fn(0.0, -1.0).z
    bpts2 = []
    for p, n_ in zip(bpts, bnr):
        if p.z > 0.0 and abs(p.x) < 0.30:
            need = (zb - 0.0012 * 0) + 0.010 - 1.05 * p.x * p.x - p.z
            if need > 0:
                p = p + n_ * need
        bpts2.append(p)
    strap.add(K.strap(bpts2, bnr, 0.050, 0.0065, closed=True))
    ib = nearest_index(bpts2, lambda p: abs(p.x - 0.13) + (0 if p.z > 0 else 9))
    nb = len(bpts2)
    tan = bpts2[(ib + 1) % nb] - bpts2[(ib - 1) % nb]
    iron.add_all(K.buckle(bpts2[ib] + bnr[ib] * 0.0065, bnr[ib], tan, w=0.066, h=0.052, bar=0.0075, lift=0.003))
    tail_idx = [(ib - k) % nb for k in range(1, 7)]
    tail = [bpts2[j] + bnr[j] * (0.0080 + (0.006 if k >= 4 else 0.0)) for k, j in enumerate(tail_idx)]
    strap.add(K.strap(tail, [bnr[j] for j in tail_idx], 0.044, 0.005))
    for k in (-0.36, -0.16, 0.20, 0.40):
        j = nearest_index(bpts2, lambda p: abs(p.x - k) + (0 if p.z > 0 else 9))
        iron.add(K.dome(bpts2[j] + bnr[j] * 0.0065, bnr[j], 0.0068, 0.0040, seg=8, rings=1))
    # shoulder straps: bib top corners -> over the shoulders -> down the back into the belt
    for sx in (1, -1):
        top = bib_fn(0.86 * sx, 0.97)
        c = V((0.118 * sx, 0.36, -0.01))
        b_lo = body.ray(V((0.118 * sx, yb + 0.02, -1.0)), (0, 0, 1))
        a0 = K.ang(c, Z, Y, top + Z * 0.004)
        a1 = K.ang(c, Z, Y, b_lo if b_lo is not None else V((0.118 * sx, yb, -0.28)))
        if a1 < a0:
            a1 += 2 * math.pi
        pts, nr, _ = K.arc_path(body, c, Z, Y, a0, a1, 54, R=0.42, clearance=0.0035, smooth=4, rmax=0.295)  # rmax drops head / ear hits
        pts[0] = top + Z * 0.0045
        strap.add(K.strap(pts, nr, 0.040, 0.0055))
        # D-ring + rivets where the strap meets the bib
        iron.add_all(K.buckle(pts[3] + nr[3] * 0.0055, nr[3], pts[4] - pts[2], w=0.052, h=0.036, bar=0.0060, lift=0.002))
        for i in (1, len(pts) - 3):
            iron.add(K.dome(pts[i] + nr[i] * 0.0055, nr[i], 0.0060, 0.0036, seg=8, rings=1))
    for (u, v) in ((-0.86, 0.90), (0.86, 0.90), (-0.80, -0.86), (0.80, -0.86)):
        p = bib_fn(u, v)
        iron.add(K.dome(p + Z * 0.0095, Z, 0.0062, 0.0038, seg=8, rings=1))
    for (u, v) in ((-0.82, 0.86), (0.82, 0.86)):
        p = skirt_fn(u, v)
        iron.add(K.dome(p + Z * 0.0095, Z, 0.0062, 0.0038, seg=8, rings=1))
    apron = K.join([bib, hem.obj("a_hem", "b_strap", 50), strap.obj("a_strap", "b_strap", 50), iron.obj("a_iron", "b_iron", 40)], "Spine2__ButcherApron")
    parts.append(("Spine2__ButcherApron", apron))
    parts.append(("Hips__ApronSkirt", skirt))

    # ------------------------------------------------------------------ hook pauldrons (on the clavicle bones)
    for side, sx in (("Left", 1), ("Right", -1)):
        c = body.bone(side + "Arm") + V((-0.010 * sx, 0.018, 0.0))
        pole = V((0.42 * sx, 1.0, 0.0)).normalized()
        lat = V((sx, -0.25, 0.0))
        # cap clears the shoulder; the lower lames flare over the deltoid (the T-posed arm runs through them in the rest pose,
        # in game the arm hangs underneath), so they step out from the cap instead of being fitted to the body
        r_cap = body_radius_max(body, c, pole, lat, 0.0, 0.62, math.pi, rmax=0.20, full=True) + 0.016
        r1 = r_cap + 0.010
        r2 = r1 + 0.010
        print(f"[butcher] {side} pauldron radii cap={r_cap:.3f} l1={r1:.3f} l2={r2:.3f}")
        bolts, hooks = K.Buf(), K.Buf()
        cap, cap_fn, e0, cap_pt = dome_lame("cap", "b_iron", c, pole, lat, lambda ph, az: r_cap + 0.010 * math.cos(ph * 2.0), 0.0, 0.62, math.pi, 36, 9, 0.0060,
                                            full=True)
        l1, l1_fn, e1_, l1_pt = dome_lame("l1", "b_iron", c, pole, lat, lambda ph, az: r1, 0.52, 0.98, RAD(112), 17, 7, 0.0058)
        l2, l2_fn, e2_, l2_pt = dome_lame("l2", "b_iron", c, pole, lat, lambda ph, az: r2, 0.88, 1.34, RAD(100), 17, 7, 0.0058)
        bolts.add(e0).add(e1_).add(e2_)
        for (fn_, vv, us, rr) in ((l1_fn, 0.0, (-0.75, -0.25, 0.25, 0.75), r1), (l2_fn, 0.0, (-0.7, 0.0, 0.7), r2)):
            for u in us:
                p = fn_(u, vv)
                n_ = (p - c).normalized()
                bolts.add(K.dome(p + n_ * 0.0058, n_, 0.0072, 0.0046, hex_head=True))
        for th in K.linspace(0, 2 * math.pi, 9)[:-1]:
            p = cap_pt(0.40, th, 0.0)
            n_ = (p - c).normalized()
            bolts.add(K.dome(p + n_ * 0.0060, n_, 0.0058, 0.0036, seg=8, rings=1))
        # meat hooks on short chains hanging from eye bolts along the lowest lame's front and outer edge
        for k, (u, nlinks, hsz) in enumerate(((0.62 * sx, 2, 0.15), (0.05 * sx, 3, 0.13))):
            p = l2_fn(u, 0.80)
            n_ = (p - c).normalized()
            parts_e, ring_c = eye_bolt(p + n_ * 0.0058, n_, Y)
            hooks.add_all(parts_e)
            down = (V((0, -1, 0)) + n_ * 0.18).normalized()
            links, endp = chain(ring_c + down * 0.004, down, nlinks, seed=7 + k + (10 if sx < 0 else 0))
            hooks.add_all(links)
            hooks.add(meat_hook(endp + down * 0.002, down, n_.cross(down).normalized() if k == 0 else Z, size=hsz))
        node = side + "Shoulder__HookPauldron"
        parts.append((node, K.join([cap, l1, l2, bolts.obj("p_bolts", "b_iron", 40), hooks.obj("p_hooks", "b_iron", 40)], node)))

    # ------------------------------------------------------------------ iron face cage strapped round the head
    iron, lea, brs = K.Buf(), K.Buf(), K.Buf()
    hc = V((0.0, 0.735, 0.030))
    tau = RAD(9.0)
    bf = V((0, math.sin(tau), math.cos(tau)))
    bnorm = bf.cross(X).normalized()
    band_w, band_t = 0.026, 0.0045
    bpts, bn, _ba = K.arc_path(body, V((0.0, 0.790, 0.030)), bf, X, 0, 0, 64, R=0.35, clearance=0.0035, smooth=3, closed=True, rmax=0.22)
    iron.add(K.strap(bpts, bn, band_w, band_t, closed=True))
    # jaw band: under the chin and round the nape, in a plane tilted up toward the back
    tilt = RAD(-24.0)
    jf = V((0, math.sin(tilt), math.cos(tilt)))
    jc = V((0.0, 0.600, 0.010))
    jpts, jn, _ja = K.arc_path(body, jc, jf, X, 0, 0, 64, R=0.35, clearance=0.012, smooth=4, closed=True, rmax=0.21)
    iron.add(K.strap(jpts, jn, 0.024, band_t, closed=True))
    # vertical cage bars over the face: brow band -> jaw band, standing off the face
    for az in (RAD(-58), RAD(-30), RAD(0), RAD(30), RAD(58)):
        d = V((math.sin(az), 0.0, math.cos(az)))
        ib_ = nearest_index(bpts, lambda p: (V((p.x, 0, p.z - hc.z)).normalized() - d).length if p.z > -0.05 else 9)
        ij_ = nearest_index(jpts, lambda p: (V((p.x, 0, p.z - hc.z)).normalized() - d).length if p.z > -0.05 else 9)
        top = bpts[ib_] + bn[ib_] * band_t
        bot = jpts[ij_] + jn[ij_] * band_t
        # smooth bowed bar from band to band: a quadratic bulge just big enough to clear the face by 18 mm
        need = 0.0
        for t in K.linspace(0.08, 0.92, 22):
            cpt = bot.lerp(top, t)
            h = body.ray(cpt + d * 0.30, -d, 0.30)
            if h is not None:
                o = (h - cpt).dot(d) + 0.018
                need = max(need, o / (4.0 * t * (1.0 - t)))
        out_pts = [bot.lerp(top, t) + d * (need * 4.0 * t * (1.0 - t)) for t in K.linspace(0, 1, 26)]
        nrm = [(V((p.x - hc.x, 0, p.z - hc.z))).normalized() for p in out_pts]
        iron.add(K.strap(out_pts, nrm, 0.014, 0.0050))
        iron.add(K.dome(top + bn[ib_] * 0.0048, bn[ib_], 0.0058, 0.0036, hex_head=True))
        iron.add(K.dome(bot + jn[ij_] * 0.0048, jn[ij_], 0.0058, 0.0036, hex_head=True))
    # horizontal mouth bar across the cage bars (riveted to each)
    mid_pts = []
    for az in K.linspace(RAD(-62), RAD(62), 21):
        d = V((math.sin(az), 0.0, math.cos(az)))
        h = body.ray(V((hc.x, 0.655, hc.z)) + d * 0.35, -d, 0.35)
        r = ((h - V((hc.x, 0.655, hc.z))).length if h is not None else 0.13) + 0.026
        mid_pts.append(V((hc.x, 0.655, hc.z)) + d * r)
    rr = K.smooth_list([(p - V((hc.x, 0.655, hc.z))).length for p in mid_pts], 3)
    rr = [max(a, b) for a, b in zip(rr, [(p - V((hc.x, 0.655, hc.z))).length for p in mid_pts])]
    mid_pts = [V((hc.x, 0.655, hc.z)) + V((math.sin(az), 0, math.cos(az))) * (r + 0.005) for az, r in zip(K.linspace(RAD(-62), RAD(62), 21), rr)]
    iron.add(K.strap(mid_pts, [V((math.sin(az), 0, math.cos(az))) for az in K.linspace(RAD(-62), RAD(62), 21)], 0.014, 0.0045))
    # rivets round the brow band
    for i in range(0, 64, 4):
        iron.add(K.dome(bpts[i] + bn[i] * band_t, bn[i], 0.0040, 0.0026, seg=8, rings=1))
    # leather crown straps (ear to ear and front to back) with an iron buckle
    hcc = V((0.006, 0.760, -0.005))   # just off the midline: the head mesh has a seam at x = 0

    def over_band(p):
        dd = abs((p - V((0.0, 0.790, 0.030))).dot(bnorm))
        return (band_t + 0.001) * (1.0 - smoothstep(band_w * 0.5 + 0.002, band_w * 0.5 + 0.03, dd))
    a0, a1 = K.ang(hcc, X, Y, bpts[16]), K.ang(hcc, X, Y, bpts[48])
    hb_ = head_bvh(body)
    kpts, kn = scalp_arc(hb_, hcc, X, Y, a0, a1, 36, clear=0.0012, lift=over_band)
    lea.add(K.strap(kpts, kn, 0.026, 0.0042))
    a0, a1 = K.ang(hcc, Z, Y, bpts[0]), K.ang(hcc, Z, Y, bpts[32])
    spts, sn = scalp_arc(hb_, hcc, Z, Y, a0, a1, 36, clear=0.0012,
                           lift=lambda p: over_band(p) + (0.0050 * (1.0 - smoothstep(0.010, 0.040, abs(p.x)))))
    # (front-to-back strap dropped: the occiput has a midline hollow it cannot follow without bridging)
    ik = len(kpts) // 2 + 6
    brs.add_all(K.buckle(kpts[ik] + kn[ik] * 0.0042, kn[ik], kpts[ik + 1] - kpts[ik - 1], w=0.036, h=0.028, bar=0.0045, lift=0.002))
    cage = K.join([iron.obj("c_iron", "b_iron", 40), lea.obj("c_leather", "b_strap", 50), brs.obj("c_buckle", "b_iron", 40)], "Head__IronCage")
    parts.append(("Head__IronCage", cage))

    # ------------------------------------------------------------------ the bone cleaver, seated in the right fist
    hb, mid = body.bone("RightHand"), body.bone("RightHandMiddle1")
    a = (mid - hb).normalized()                    # wrist -> knuckles (the chop / edge direction)
    w = (Z - a * Z.dot(a)).normalized()            # across the palm (pinky -> index): handle axis, blade ahead
    n = w.cross(a).normalized()                    # palm normal (into the curled fingers)
    grip_c = mid + a * 0.012 + n * 0.030           # centre of the fist
    blade, grip, fit = K.Buf(), K.Buf(), K.Buf()
    L_handle, r_h = 0.155, 0.0175
    h0 = grip_c - w * (L_handle * 0.56)
    h1 = grip_c + w * (L_handle * 0.44)
    # leather-wrapped handle (oval section, spiral wrap ridges)
    verts, faces = [], []
    ns, nr = 40, 14
    for i in range(ns):
        t = i / (ns - 1)
        p = h0.lerp(h1, t)
        swell = 1.0 + 0.10 * math.sin(t * math.pi) - 0.06 * (1.0 - smoothstep(0.0, 0.08, t))
        for k in range(nr):
            ang_ = 2 * math.pi * k / nr
            wrap = 1.0 + 0.055 * max(0.0, math.sin(ang_ + t * 2 * math.pi * 9.0))
            off = a * (math.cos(ang_) * r_h * 1.18) + n * (math.sin(ang_) * r_h * 0.88)
            verts.append(p + off * swell * wrap)
    for i in range(ns - 1):
        for k in range(nr):
            p_, q_ = i * nr + k, i * nr + (k + 1) % nr
            faces.append((p_, q_, q_ + nr, p_ + nr))
    faces.append(tuple(range(nr - 1, -1, -1)))
    faces.append(tuple((ns - 1) * nr + k for k in range(nr)))
    grip.add((verts, faces))
    # pommel cap + bolster ring + tang rivets
    fit.add(K.dome(h0 - w * 0.002, -w, r_h * 1.22, 0.010, seg=12, rings=2))
    fit.add(K.tube([h1 - w * 0.004, h1 + w * 0.016], r_h * 1.20, 12))
    for t in (0.22, 0.55, 0.82):
        p = h0.lerp(h1, t)
        fit.add(K.dome(p + n * (r_h * 0.92), n, 0.0055, 0.0030, seg=8, rings=1))
        fit.add(K.dome(p - n * (r_h * 0.92), -n, 0.0055, 0.0030, seg=8, rings=1))
    # blade: 0.68 m slab ahead of the index finger, spine toward the wrist, edge leading, nicked and notched
    L_blade, H_blade = 0.68, 0.205
    b0 = h1 + w * 0.016
    spine_off = -a * 0.030                          # the spine sits a little above the handle line
    nu, nv = 64, 18
    rnd = random.Random(11)
    nicks = [(rnd.uniform(0.15, 0.95), rnd.uniform(0.004, 0.012), rnd.uniform(0.006, 0.016)) for _ in range(9)]

    def edge_cut(t):
        cut = 0.0
        for (tc_, depth, width) in nicks:
            cut = max(cut, depth * max(0.0, 1.0 - abs(t - tc_) * L_blade / width))
        return cut

    def blade_pt(t, s, side):
        # t: 0 heel -> 1 tip; s: 0 spine -> 1 edge; side +-1 face
        x = t * L_blade
        heel_h = lerp(0.055, H_blade, smoothstep(0.0, 0.10, t))
        tip_round = 1.0 - 0.10 * smoothstep(0.86, 1.0, t)
        hh = heel_h * tip_round
        depth = s * hh
        if s > 0.999:
            depth -= edge_cut(t)
        # bevel: full thickness on the flat, grinding to the edge over the last 28%
        th_spine = 0.0052 * (1.0 - 0.25 * t)
        thick = th_spine * (1.0 - smoothstep(0.66, 1.0, s) * 0.92)
        return b0 + w * x + spine_off + a * depth + n * (side * thick)

    verts, faces = [], []
    for side in (1.0, -1.0):
        for j in range(nv):
            s = j / (nv - 1)
            for i in range(nu):
                t = i / (nu - 1)
                tt = t
                if i == nu - 1:
                    tt = 1.0
                verts.append(blade_pt(tt, s, side))
    off2 = nu * nv
    for j in range(nv - 1):
        for i in range(nu - 1):
            a_ = j * nu + i
            faces.append((a_, a_ + 1, a_ + nu + 1, a_ + nu))
            faces.append((off2 + a_, off2 + a_ + nu, off2 + a_ + nu + 1, off2 + a_ + 1))
    for i in range(nu - 1):                          # spine strip, edge strip
        faces.append((i, off2 + i, off2 + i + 1, i + 1))
        e = (nv - 1) * nu
        faces.append((e + i, e + i + 1, off2 + e + i + 1, off2 + e + i))
    for j in range(nv - 1):                          # heel and tip end caps
        faces.append((j * nu, (j + 1) * nu, off2 + (j + 1) * nu, off2 + j * nu))
        faces.append((j * nu + nu - 1, off2 + j * nu + nu - 1, off2 + (j + 1) * nu + nu - 1, (j + 1) * nu + nu - 1))
    blade_ob = K.new_obj("blade", verts, faces, "b_blade")
    K.fix_normals(blade_ob)
    # hanging hole near the spine at the tip end
    hole_c = blade_pt(0.88, 0.22, 0.0)
    bm = bmesh.new()
    bm.from_mesh(blade_ob.data)
    dead = [f for f in bm.faces if (f.calc_center_median() - hole_c - n * n.dot(f.calc_center_median() - hole_c)).length < 0.017
            and abs(f.normal.dot(n)) > 0.7]
    bmesh.ops.delete(bm, geom=dead, context='FACES')
    bm.to_mesh(blade_ob.data)
    bm.free()
    K.mod(blade_ob, 'BEVEL', width=0.0012, segments=1, limit_method='ANGLE', angle_limit=RAD(40))
    K.shade(blade_ob, 32)
    hole_ring = [hole_c + w * (math.cos(2 * math.pi * k / 18) * 0.0175) + a * (math.sin(2 * math.pi * k / 18) * 0.0175) for k in range(18)]
    fit.add(K.tube(hole_ring, 0.0042, 6, closed=True, up=n))
    # tang rivets through the blade heel
    for (t, s) in ((0.035, 0.30), (0.035, 0.62)):
        p = blade_pt(t, s, 0.0)
        fit.add(K.dome(p + n * 0.0052, n, 0.0060, 0.0030, seg=8, rings=1))
        fit.add(K.dome(p - n * 0.0052, -n, 0.0060, 0.0030, seg=8, rings=1))
    cleaver = K.join([blade_ob, grip.obj("g_grip", "b_grip", 50), fit.obj("g_fit", "b_iron", 40)], "RightHand__BoneCleaver")
    parts.append(("RightHand__BoneCleaver", cleaver))
    return parts


# =========================================================================== SIEGE BRUTE (tactical)
def kit_siege(body):
    parts = []
    # ------------------------------------------------------------------ boiler-plate breastplate (Spine2) + belly guard (Spine1)
    hw_b = lambda q: lerp(0.250, 0.205, smoothstep(-0.2, 1.0, q))
    breast, br_fn = front_panel(body, "breast", "s_iron", hw_b, 0.230, 0.625, kx=1.30, clear=0.026, ny=15, nx=15, thick=0.014,
                                bevel=0.0035, corner=7.0, zbias=0.010)
    hw_l = lambda q: lerp(0.235, 0.255, smoothstep(-1.0, 1.0, q))
    belly, be_fn = front_panel(body, "belly", "s_iron", hw_l, -0.090, 0.300, kx=1.20, clear=0.022, ny=11, nx=15, thick=0.013,
                               bevel=0.0035, corner=6.0, zmax=0.42)
    weld, bolts, band = K.Buf(), K.Buf(), K.Buf()
    rnd = random.Random(5)

    def bead(path, r=0.0042, seed=1):
        pts = K.resample(path, 0.006)
        out = []
        for i, p in enumerate(pts):
            out.append(p)
        vv, ff = K.tube(out, r, 7)
        rr = random.Random(seed)
        # lumpy weld: jitter ring radii
        for i in range(len(out)):
            k = 1.0 + 0.22 * math.sin(i * 1.7) + rr.uniform(-0.08, 0.08)
            c_ = out[i]
            for s in range(7):
                idx = i * 7 + s
                vv[idx] = c_ + (vv[idx] - c_) * k
        return vv, ff

    # vertical weld seam down the breastplate centre and a horizontal seam where two boiler sheets meet
    weld.add(bead([br_fn(0.0, v) + Z * 0.0140 for v in K.linspace(-0.90, 0.92, 24)], seed=2))
    weld.add(bead([br_fn(u, -0.15) + Z * 0.0140 for u in K.linspace(-0.92, 0.92, 26)], seed=3))
    for u in (-0.86, -0.43, 0.43, 0.86):
        for v in (0.82, -0.82):
            p = br_fn(u, v)
            bolts.add(K.dome(p + Z * 0.0140, Z, 0.0098, 0.0060, hex_head=True))
    for u in K.linspace(-0.88, 0.88, 7):
        p = be_fn(u, -0.80)
        bolts.add(K.dome(p + Z * 0.0130, Z, 0.0088, 0.0052, hex_head=True))
    for v in (0.55, -0.1):
        for u in (-0.90, 0.90):
            p = br_fn(u, v)
            bolts.add(K.dome(p + Z * 0.0140, Z, 0.0080, 0.0050, seg=10, rings=1))
    # pressure-plate rivet rows along the breastplate's upper edge
    for u in K.linspace(-0.75, 0.75, 9):
        p = br_fn(u, 0.93)
        bolts.add(K.dome(p + Z * 0.0140, Z, 0.0058, 0.0036, seg=8, rings=1))
    # steel bands round the torso at two heights (under the back tank), riveted to the plate edges
    for yb, wb in ((0.505, 0.040), (0.270, 0.042)):
        vf, pts, nr, an = loop_strap(body, V((0.0, yb, -0.01)), Z, X, 80, wb, 0.0060, R=0.6, rmax=0.36, clearance=0.002, smooth=5)
        zf = br_fn(0.0, -1.0 + 2.0 * (yb - 0.230) / (0.625 - 0.230)).z
        pts2 = []
        for p, n_ in zip(pts, nr):
            if p.z > 0.0 and abs(p.x) < 0.30:
                need = zf + 0.016 - 1.30 * p.x * p.x - p.z
                if need > 0:
                    p = p + n_ * need
            pts2.append(p)
        band.add(K.strap(pts2, nr, wb, 0.0060, closed=True))
        for k in (-0.24, 0.24, -0.32, 0.32):
            j = nearest_index(pts2, lambda p: abs(p.x - k) + (0 if p.z < 0 else 9))
            bolts.add(K.dome(pts2[j] + nr[j] * 0.006, nr[j], 0.0070, 0.0042, seg=8, rings=1))
    armor = K.join([breast, weld.obj("w_weld", "s_weld", 60), bolts.obj("w_bolts", "s_iron", 40), band.obj("w_band", "s_iron", 40)], "Spine2__BoilerArmor")
    parts.append(("Spine2__BoilerArmor", armor))
    bb = K.Buf()
    bb.add(bead([be_fn(u, 0.60) + Z * 0.013 for u in K.linspace(-0.92, 0.92, 26)], seed=8))
    parts.append(("Spine1__BellyGuard", K.join([belly, bb.obj("bg_weld", "s_weld", 60)], "Spine1__BellyGuard")))

    # ------------------------------------------------------------------ boiler pauldrons: three heavy overlapping lames
    for side, sx in (("Left", 1), ("Right", -1)):
        c = body.bone(side + "Arm") + V((-0.020 * sx, 0.024, 0.0))
        pole = V((0.48 * sx, 1.0, 0.0)).normalized()
        lat = V((sx, -0.15, 0.0))
        r_cap = body_radius_max(body, c, pole, lat, 0.0, 0.70, math.pi, rmax=0.21, full=True) + 0.024
        r1 = r_cap + 0.014
        r2 = r1 + 0.015
        print(f"[siege] {side} pauldron radii cap={r_cap:.3f} l1={r1:.3f} l2={r2:.3f}")
        bolts = K.Buf()
        cap, cap_fn, e0, cap_pt = dome_lame("cap", "s_iron", c, pole, lat, lambda ph, az: r_cap + 0.014 * math.cos(ph * 2.0), 0.0, 0.70, math.pi, 32, 8, 0.0110,
                                            full=True, roll=0.0065, bevel=0.0028)
        l1, l1_fn, e1_, _ = dome_lame("l1", "s_iron", c, pole, lat, lambda ph, az: r1, 0.58, 1.06, RAD(118), 15, 6, 0.0100, roll=0.0062, bevel=0.0026)
        l2, l2_fn, e2_, _ = dome_lame("l2", "s_iron", c, pole, lat, lambda ph, az: r2, 0.95, 1.42, RAD(106), 15, 6, 0.0100, roll=0.0062, bevel=0.0026)
        bolts.add(e0).add(e1_).add(e2_)
        for (fn_, us, rr) in ((l1_fn, (-0.8, -0.4, 0.0, 0.4, 0.8), r1), (l2_fn, (-0.75, -0.25, 0.25, 0.75), r2)):
            for u in us:
                p = fn_(u, -0.1)
                n_ = (p - c).normalized()
                bolts.add(K.dome(p + n_ * 0.0100, n_, 0.0105, 0.0064, hex_head=True))
        for th in K.linspace(0, 2 * math.pi, 11)[:-1]:
            p = cap_pt(0.46, th, 0.0)
            n_ = (p - c).normalized()
            bolts.add(K.dome(p + n_ * 0.0110, n_, 0.0080, 0.0048, seg=10, rings=1))
        # raised weld ridge over the crown of the cap
        ridge = [cap_pt(ph, 0.0 if ph >= 0 else math.pi, 0.011) for ph in K.linspace(-0.62, 0.62, 30)]
        ridge = [cap_pt(abs(ph), 0.0 if ph >= 0 else math.pi, 0.011) for ph in K.linspace(-0.62, 0.62, 30)]
        bolts.add(K.tube(ridge, 0.0060, 7))
        node = side + "Shoulder__BoilerPauldron"
        parts.append((node, K.join([cap, l1, l2, bolts.obj("p_bolts", "s_iron", 40)], node)))

    # ------------------------------------------------------------------ welder / furnace helmet with a glowing slit visor
    hc = V((0.000, 0.770, 0.004))
    ax, ay, az = 0.188, 0.196, 0.206
    S_EQ = 0.56

    def front_angle(th):
        return abs(math.atan2(math.sin(th), math.cos(th)))

    def rim_y(th):
        return lerp(0.585, 0.600, smoothstep(RAD(30), RAD(80), front_angle(th)))

    def shell_xy(th, y, grow=0.0):
        if y >= hc.y:
            k = math.sqrt(max(0.0, 1.0 - ((y - hc.y) / (ay + grow)) ** 2))
        else:
            k = 1.0 - 0.10 * ((hc.y - y) / 0.19) ** 2
        return V((hc.x + (ax + grow) * math.sin(th) * k, y, hc.z + (az + grow) * math.cos(th) * k))

    def shell(th, s):
        if s <= S_EQ:
            ph = (s / S_EQ) * math.pi / 2
            return hc + V((ax * math.sin(th) * math.sin(ph), ay * math.cos(ph), az * math.cos(th) * math.sin(ph)))
        return shell_xy(th, lerp(hc.y, rim_y(th), (s - S_EQ) / (1 - S_EQ)))

    nth = 44
    ths = [2 * math.pi * i / nth for i in range(nth)]
    v_, f_, _ = K.grid(shell, ths, K.linspace(0.06, 1.0, 13), close_u=True)
    pole_i = len(v_)
    v_.append(hc + V((0, ay, 0)))
    f_ += [(pole_i, (i + 1) % nth, i) for i in range(nth)]
    # cut the face window out of the shell (the bolted face plate covers it)
    keep = []
    for f in f_:
        cc = sum((v_[k] for k in f), V((0, 0, 0))) / len(f)
        th = math.atan2(cc.x - hc.x, cc.z - hc.z)
        if abs(th) < RAD(52) and 0.585 < cc.y < 0.835:
            continue
        keep.append(f)
    helmet = K.new_obj("helmet", v_, keep, "s_iron")
    K.fix_normals(helmet, away_from=hc)
    K.plate(helmet, 0.010, bevel=0.0026, offset=-1.0, sharp=45)
    worst = 0.0
    bad = 0
    for o in body.objects:
        if not o.name.startswith("REF_LeePerry"):
            continue
        for vtx in o.data.vertices:
            p = vtx.co
            if p.y < 0.60:
                continue
            th = math.atan2(p.x - hc.x, p.z - hc.z)
            lim = shell_xy(th, max(p.y, 0.60), -0.012)
            ex = math.hypot(p.x - hc.x, p.z - hc.z) - math.hypot(lim.x - hc.x, lim.z - hc.z)
            if ex > 0:
                bad += 1
                worst = max(worst, ex)
    print(f"[siege] head verts outside helmet shell: {bad} (worst {worst * 1000:.1f} mm)")
    # face plate: thick curved iron plate bolted over the window, with the visor slit
    fz = 0.012
    slit_y0, slit_y1, slit_hw = 0.708, 0.734, 0.098

    def face(u, v):
        th = u * RAD(56)
        y = lerp(0.575, 0.842, (v + 1) * 0.5)
        p = shell_xy(th, y, fz)
        bulge = 0.010 * math.cos(u * math.pi / 2) * math.sin((v + 1) * math.pi / 2)
        return p + V((math.sin(th), 0, math.cos(th))) * bulge

    fv, ff, fpr = K.grid(face, K.linspace(-1, 1, 21), K.linspace(-1, 1, 23))
    keep = []
    for f in ff:
        cc = sum((fv[k] for k in f), V((0, 0, 0))) / 4.0
        if slit_y0 < cc.y < slit_y1 and abs(cc.x) < slit_hw:
            continue
        keep.append(f)
    plate_ob = K.new_obj("faceplate", fv, keep, "s_iron")
    K.fix_normals(plate_ob, away_from=hc)
    K.plate(plate_ob, 0.011, bevel=0.0028, offset=-1.0, sharp=40)
    trim, bolts = K.Buf(), K.Buf()
    rim_pts = [shell_xy(2 * math.pi * i / 112, rim_y(2 * math.pi * i / 112), -0.004) for i in range(112)]
    trim.add(K.tube(rim_pts, 0.0072, 7, closed=True))
    edge = [face(u, -0.985) for u in K.linspace(-0.985, 0.985, 24)] + [face(0.985, v) for v in K.linspace(-0.985, 0.985, 24)[1:]] + \
           [face(u, 0.985) for u in K.linspace(0.985, -0.985, 24)[1:]] + [face(-0.985, v) for v in K.linspace(0.985, -0.985, 24)[1:-1]]
    trim.add(K.tube(edge, 0.0060, 7, closed=True))
    # slit frame (brass) + bolts round the face plate
    slit = [V((x, slit_y0 - 0.004, 0)) for x in K.linspace(-slit_hw - 0.004, slit_hw + 0.004, 12)] + \
           [V((slit_hw + 0.004, y, 0)) for y in K.linspace(slit_y0 - 0.004, slit_y1 + 0.004, 4)[1:]] + \
           [V((x, slit_y1 + 0.004, 0)) for x in K.linspace(slit_hw + 0.004, -slit_hw - 0.004, 12)[1:]] + \
           [V((-slit_hw - 0.004, y, 0)) for y in K.linspace(slit_y1 + 0.004, slit_y0 - 0.004, 4)[1:-1]]

    def onface(p):
        th = math.asin(max(-1.0, min(1.0, p.x / (ax + fz))))
        u = th / RAD(56)
        v = (p.y - 0.575) / (0.842 - 0.575) * 2 - 1
        return face(u, v)
    trim.add(K.tube([onface(p) + (onface(p) - hc).normalized() * 0.003 for p in slit], 0.0046, 6, closed=True))
    for (u, v) in ((-0.88, -0.86), (-0.30, -0.90), (0.30, -0.90), (0.88, -0.86), (-0.90, 0.0), (0.90, 0.0), (-0.88, 0.86), (-0.3, 0.90), (0.3, 0.90), (0.88, 0.86),
                   (-0.90, 0.45), (0.90, 0.45)):
        p = face(u, v)
        n_ = (p - hc).normalized()
        bolts.add(K.dome(p + n_ * 0.003, n_, 0.0092, 0.0058, hex_head=True))
    # pivot bosses at the temples (welding-helmet hinge) + crown ridge + breathing grille studs
    for sx in (1, -1):
        th = RAD(90 * sx)
        p = shell_xy(th, 0.735, 0.0)
        n_ = V((math.sin(th), 0, math.cos(th)))
        bolts.add(K.dome(p, n_, 0.034, 0.016, seg=16, rings=2))
        bolts.add(K.dome(p + n_ * 0.0155, n_, 0.0135, 0.0072, hex_head=True))
    crest = [shell(0.0, s) + (shell(0.0, s) - hc).normalized() * 0.006 for s in K.linspace(0.06, 0.55, 16)][::-1] + \
            [shell(math.pi, s) + (shell(math.pi, s) - hc).normalized() * 0.006 for s in K.linspace(0.06, 0.62, 18)]
    crest = [shell(0.0, s) + (shell(0.0, s) - hc).normalized() * 0.008 for s in K.linspace(0.0, 0.50, 16)][::-1][:-1] + \
            [shell(math.pi, s) + (shell(math.pi, s) - hc).normalized() * 0.008 for s in K.linspace(0.0, 0.66, 18)]
    trim.add(K.tube(crest, 0.0075, 7))
    for k in range(5):
        p = face(-0.36 + 0.18 * k, -0.62)
        n_ = (p - hc).normalized()
        bolts.add(K.dome(p + n_ * 0.003, n_, 0.0105, 0.0055, seg=10, rings=1))
    helm = K.join([helmet, plate_ob, trim.obj("h_trim", "s_trim", 45), bolts.obj("h_bolts", "s_iron", 40)], "Head__WelderMask")
    parts.append(("Head__WelderMask", helm))
    # visor glass behind the slit (its own material so the game can light it)

    def visor_pt(u, v):
        x = u * (slit_hw + 0.016)
        y = lerp(slit_y0 - 0.012, slit_y1 + 0.012, (v + 1) * 0.5)
        th = math.asin(max(-1.0, min(1.0, x / (ax + fz))))
        p = shell_xy(th, y, fz - 0.011 - 0.0035)
        return p
    vv, vf, vpr = K.grid(visor_pt, K.linspace(-1, 1, 15), K.linspace(-1, 1, 5))
    visor = K.new_obj("visor", vv, vf, "s_visor", proj=vpr)
    K.fix_normals(visor, away_from=hc)
    K.plate(visor, 0.003, bevel=0.0008, offset=-1.0, sharp=50, segments=1)
    parts.append(("Head__WelderVisor", visor))

    # ------------------------------------------------------------------ pressurised back tank (the weak spot)
    tank_r, ty0, ty1 = 0.112, 0.175, 0.585
    zc_ = -9.0
    for y in K.linspace(0.30, ty1, 10):           # seat it on the shoulder blades; the lower end may overhang the coat
        for x in K.linspace(-tank_r, tank_r, 9):
            h = body.ray((x, y, -1.5), (0, 0, 1))
            if h is not None and h.z > -0.42:
                zc_ = max(zc_, -h.z + math.sqrt(max(0.0, tank_r * tank_r - x * x)) * 0.0)
    tcz = -(zc_ + 0.028 + tank_r)
    tc = V((0.0, (ty0 + ty1) * 0.5, tcz))
    print(f"[siege] back tank centre z={tcz:.3f}")
    nth = 40
    rows = []
    cap_h = 0.070
    for k in range(9):                          # bottom dome
        ph = math.pi / 2 * (1.0 - k / 8)
        rows.append((ty0 + cap_h * (1.0 - math.sin(ph)) - 0.0, tank_r * math.cos(ph)))
    for y in K.linspace(ty0 + cap_h, ty1 - cap_h, 14)[1:-1]:
        rows.append((y, tank_r))
    for k in range(9):                          # top dome
        ph = math.pi / 2 * (k / 8)
        rows.append((ty1 - cap_h + cap_h * math.sin(ph), tank_r * math.cos(ph)))
    tv, tf = [], []
    for (y, r) in rows:
        for i in range(nth):
            a_ = 2 * math.pi * i / nth
            tv.append(V((tc.x + math.sin(a_) * max(r, 0.0005), y, tc.z + math.cos(a_) * max(r, 0.0005))))
    for j in range(len(rows) - 1):
        for i in range(nth):
            p_, q_ = j * nth + i, j * nth + (i + 1) % nth
            tf.append((p_, q_, q_ + nth, p_ + nth))
    tank = K.new_obj("tank", tv, tf, "tank_paint")
    K.fix_normals(tank, away_from=tc)
    K.shade(tank, 60)
    steel, brass, lea, hbrs = K.Buf(), K.Buf(), K.Buf(), K.Buf()
    for y in (ty0 + cap_h, ty1 - cap_h, tc.y):    # weld seams / hoops
        ring = [V((tc.x + math.sin(2 * math.pi * i / 48) * (tank_r + 0.002), y, tc.z + math.cos(2 * math.pi * i / 48) * (tank_r + 0.002))) for i in range(48)]
        steel.add(K.tube(ring, 0.0045, 6, closed=True))
    # two steel hoop straps holding it on, bolted to bracket plates that sit on the back
    for y in (ty0 + 0.11, ty1 - 0.11):
        ring = [V((tc.x + math.sin(2 * math.pi * i / 48) * (tank_r + 0.0075), y, tc.z + math.cos(2 * math.pi * i / 48) * (tank_r + 0.0075))) for i in range(48)]
        nrm = [V((math.sin(2 * math.pi * i / 48), 0, math.cos(2 * math.pi * i / 48))) for i in range(48)]
        steel.add(K.strap(ring, nrm, 0.030, 0.0050, closed=True))
        for sx in (1, -1):
            p = V((tc.x + sx * (tank_r + 0.012), y, tc.z + 0.03))
            steel.add(K.dome(p, V((sx, 0, 0)), 0.010, 0.006, hex_head=True))
        # bracket from hoop to the back: a short web + plate on the band
        hb_ = body.ray((0.0, y, -1.5), (0, 0, 1))
        bz = hb_.z if hb_ is not None else -0.18
        br_pts = [V((0.0, y, tc.z + tank_r + 0.005)), V((0.0, y, bz - 0.004))]
        steel.add(K.strap(br_pts, [Y, Y], 0.090, 0.012))
        for sx in (1, -1):
            steel.add(K.dome(V((0.032 * sx, y + 0.016, bz - 0.010)), V((0, 1, 0)), 0.0070, 0.0042, hex_head=True))
    # leather shoulder harness: tank top -> over each shoulder -> down to the breastplate's upper bolts
    for sx in (1, -1):
        c = V((0.135 * sx, 0.40, -0.02))
        top_f = br_fn(0.78 * sx, 0.88) + Z * 0.016
        back = V((0.060 * sx, ty1 - 0.08, tc.z + tank_r * 0.6))
        a0 = K.ang(c, Z, Y, top_f)
        a1 = K.ang(c, Z, Y, back)
        if a1 < a0:
            a1 += 2 * math.pi
        pts, nr, _ = K.arc_path(body, c, Z, Y, a0, a1, 48, R=0.42, clearance=0.006, smooth=5, rmax=0.30, rmin=0.16)
        lea.add(K.strap(pts, nr, 0.046, 0.0060))
        hbrs.add_all(K.buckle(pts[6] + nr[6] * 0.006, nr[6], pts[7] - pts[5], w=0.058, h=0.040, bar=0.0062, lift=0.002))
    # brass pressure gauge on the upper right flank + valve wheel on the top dome + bleed pipe
    g_dir = V((-0.70, 0.0, -0.72)).normalized()
    gp = V((tc.x, ty1 - cap_h - 0.035, tc.z)) + g_dir * tank_r
    brass.add(K.tube([gp - g_dir * 0.004, gp + g_dir * 0.022], 0.0085, 10))
    gc = gp + g_dir * 0.022
    gu = Y
    gw = g_dir.cross(gu).normalized()
    housing = []
    for k in range(25):
        a_ = 2 * math.pi * k / 24
        housing.append(gc + g_dir * 0.018 + (gu * math.cos(a_) + gw * math.sin(a_)) * 0.040)
    brass.add(K.tube([gc + g_dir * 0.004, gc + g_dir * 0.030], 0.040, 24))
    brass.add(K.tube(housing[:-1], 0.0050, 8, closed=True, up=g_dir))
    face_ = K.Buf()
    fvv = [gc + g_dir * 0.0305]
    for k in range(24):
        a_ = 2 * math.pi * k / 24
        fvv.append(gc + g_dir * 0.0305 + (gu * math.cos(a_) + gw * math.sin(a_)) * 0.036)
    face_.add((fvv, [(0, 1 + k, 1 + (k + 1) % 24) for k in range(24)]))
    needle = [gc + g_dir * 0.033, gc + g_dir * 0.033 + (gu * math.cos(RAD(-35)) + gw * math.sin(RAD(-35))) * 0.030]
    steel.add(K.tube(needle, 0.0016, 5))
    steel.add(K.dome(gc + g_dir * 0.032, g_dir, 0.0040, 0.0020, seg=8, rings=1))
    vt = V((tc.x + 0.025, ty1 + 0.004, tc.z - 0.010))
    brass.add(K.tube([vt - Y * 0.012, vt + Y * 0.040], 0.0100, 10))
    wc = vt + Y * 0.044
    wheel = [wc + X * (math.cos(2 * math.pi * k / 28) * 0.040) + Z * (math.sin(2 * math.pi * k / 28) * 0.040) for k in range(28)]
    steel.add(K.tube(wheel, 0.0058, 7, closed=True))
    for k in range(4):
        a_ = math.pi / 2 * k + 0.4
        steel.add(K.tube([wc, wc + X * (math.cos(a_) * 0.038) + Z * (math.sin(a_) * 0.038)], 0.0040, 6))
    steel.add(K.dome(wc, Y, 0.010, 0.008, hex_head=True))
    pipe = [V((tc.x - 0.035, ty1 - 0.012, tc.z + 0.010)), V((tc.x - 0.040, ty1 + 0.035, tc.z + 0.020)), V((tc.x - 0.050, ty1 + 0.060, tc.z + 0.065)),
            V((tc.x - 0.055, ty1 + 0.055, tc.z + 0.100))]
    pipe = K.resample([K.catmull(pipe, t) for t in K.linspace(0, 1, 20)], 0.006)
    brass.add(K.tube(pipe, 0.0085, 10))
    brass.add(K.tube([pipe[-1], pipe[-1] + (pipe[-1] - pipe[-2]).normalized() * 0.012], 0.0125, 10))
    tank_node = K.join([tank, steel.obj("t_steel", "s_steel", 40), brass.obj("t_brass", "s_brass", 40), face_.obj("t_gauge", "s_gauge", 30)],
                       "Spine2__BackTank")
    parts.append(("Spine2__BackTank", tank_node))
    # the shoulder harness is its own node so the tank's bounds (the game's weak-spot centre) stay on the tank
    parts.append(("Spine2__TankHarness", K.join([lea.obj("t_leather", "s_leather", 50), hbrs.obj("t_buckles", "s_brass", 40)], "Spine2__TankHarness")))
    return parts


# =========================================================================== RUNNER (runner body)
def _bent_bar(p0, p1, bend_dir, bend, n=14):
    """Polyline from p0 to p1 that bows / kinks along bend_dir (bend metres at the far end, growing quadratically)."""
    pts = []
    for t in K.linspace(0.0, 1.0, n):
        pts.append(p0.lerp(p1, t) + bend_dir * (bend * t * t))
    return pts


def _snapped_end(buf, tip, axis, r, seed):
    """Jagged sheared stump on a snapped steel bar: a short tapered tube with a crooked tooth."""
    rnd = random.Random(seed)
    a = axis.normalized()
    side = a.orthogonal().normalized()
    jag = tip + a * (r * 1.6) + side * (r * rnd.uniform(-0.6, 0.6))
    buf.add(K.tube([tip - a * (r * 0.5), tip + a * (r * 0.6), jag], r * 0.82, 6))


def _limb_ring(body, c, a, u, w, n=28, rmax=0.13, clear=0.006):
    angs = [2 * math.pi * i / n for i in range(n)]
    raw = K.fill_none(K.polar_radii(body, c, u, w, angs, R=0.25, rmax=rmax), True, 0.05)
    raw = K.smooth_list(raw, 2, True)
    return angs, [r + clear for r in raw]


def _sleeve(body, side, rnd):
    """Torn straitjacket sleeve stump round the upper arm, ragged hem around mid-biceps."""
    s0, h = body.bone(side + "Arm"), body.bone(side + "ForeArm")
    a, u, w = K.frame_from(h - s0, Y)
    L = (h - s0).length
    n, nv = 30, 12
    rings = []
    for j in range(nv):
        s = lerp(0.10, 0.62, j / (nv - 1))
        angs, rr = _limb_ring(body, s0 + a * (s * L), a, u, w, n, rmax=0.12, clear=0.007 + 0.006 * (j / (nv - 1)))
        rings.append((s, rr))
    verts, faces = [], []
    hem = [0.42 + 0.14 * noise.noise(V((math.cos(t) * 1.8, math.sin(t) * 1.8, 3.0 + (side == "Left") * 5.0)))
           - 0.10 * max(0.0, noise.noise(V((math.cos(t) * 5.0, math.sin(t) * 5.0, 1.0)))) for t in angs]
    for j, (s, rr) in enumerate(rings):
        for i, t in enumerate(angs):
            d = u * math.cos(t) + w * math.sin(t)
            sj = min(s, lerp(0.10, hem[i] + 0.12, j / (nv - 1)))
            fold = 0.004 * noise.noise(V((math.cos(t) * 3.0, sj * 14.0, math.sin(t) * 3.0)))
            verts.append(s0 + a * (sj * L) + d * (rr[i] + fold))
    for j in range(nv - 1):
        for i in range(n):
            p_, q_ = j * n + i, j * n + (i + 1) % n
            faces.append((p_, q_, q_ + n, p_ + n))
    ob = K.new_obj(side + "_sleeve", verts, faces, "r_suit")
    K.fix_normals(ob, away_from=s0 + a * (0.3 * L))
    K.mod(ob, 'SOLIDIFY', thickness=0.0028, offset=1.0, use_even_offset=True)
    K.shade(ob, 60)
    return ob


def _shackle(body, f, h, s_c, sx, seed, heavy=1.0, n_links=6, droop_hint=None, snapped=True):
    """Heavy rusted steel cuff round a limb at fraction s_c of f -> h, with hinge, lock box, rivets and a dangling
    chain of thick links whose last link is sheared open."""
    Lf = (h - f).length
    a, u, w = K.frame_from(h - f, Y)
    c0 = f + a * (s_c * Lf)
    nt_ = 32
    angs_ = [2 * math.pi * i / nt_ for i in range(nt_)]
    raw = K.fill_none(K.polar_radii(body, c0, u, w, angs_, R=0.25, rmax=0.13), True, 0.05)
    r_cuff = max(raw) + 0.009
    steel_b = K.Buf()
    hw, th = 0.026 * heavy, 0.014 * heavy
    prof = [(-hw, 0.0), (hw, 0.0), (hw, th * 0.72), (hw - 0.004, th), (-hw + 0.004, th), (-hw, th * 0.72)]
    ring = [c0 + (u * math.cos(t) + w * math.sin(t)) * r_cuff for t in angs_]
    rn = [(u * math.cos(t) + w * math.sin(t)) for t in angs_]
    steel_b.add(K.sweep(ring, rn, prof, closed=True))
    # raised edge beads (forged lips) both sides
    for sgn in (-1, 1):
        lip = [c0 + a * (sgn * (hw - 0.002)) + d * (r_cuff + th + 0.0012) for d in rn]
        steel_b.add(K.tube(lip, 0.0022 * heavy, 6, closed=True))
    hp_ = c0 + u * (r_cuff + th * 0.55)
    steel_b.add(K.tube([hp_ - a * hw * 1.05, hp_ + a * hw * 1.05], 0.0095 * heavy, 10))
    lb = c0 - u * (r_cuff + 0.011 * heavy)
    lv = []
    for (dx, dy, dz) in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
        lv.append(lb + a * (dx * 0.019 * heavy) + w * (dy * 0.026 * heavy) - u * (dz * 0.012 * heavy - 0.004))
    lf_ = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    lock = K.new_obj("lock", lv, lf_, "r_steel")
    K.fix_normals(lock, away_from=lb + u * 0.01)
    K.mod(lock, 'BEVEL', width=0.0025, segments=2)
    K.shade(lock, 40)
    steel_b.add(K.dome(lb - u * (0.017 * heavy), -u, 0.0050, 0.0016, seg=8, rings=1))        # keyhole boss
    for t in (RAD(55), RAD(-55), RAD(125), RAD(-125), RAD(180)):
        p = c0 + (u * math.cos(t) + w * math.sin(t)) * (r_cuff + th)
        steel_b.add(K.dome(p, (u * math.cos(t) + w * math.sin(t)), 0.0046, 0.0026, seg=8, rings=1))
    t_eye = RAD(-150) if sx > 0 else RAD(150)
    en = (u * math.cos(t_eye) + w * math.sin(t_eye))
    eye_p = c0 + en * (r_cuff + th * 0.6)
    ep, ec = eye_bolt(eye_p, en, a, r=0.011 * heavy, wire=0.0042 * heavy)
    steel_b.add_all(ep)
    droop = droop_hint if droop_hint is not None else (a * 0.55 - u * 0.80)
    droop = droop.normalized()
    links, _endp = chain(ec + droop * 0.004, droop, n_links, link_len=0.040 * heavy, link_w=0.025 * heavy, wire=0.0052 * heavy, seed=seed)
    steel_b.add_all(links[:-1] if snapped else links)
    if snapped:
        # sheared last link: half a link, the cut ends left jagged
        lv_, lf2 = links[-1]
        half = [fc for fc in lf2 if all(k < len(lv_) // 2 for k in fc)]
        steel_b.add((lv_, half))
    return steel_b, lock


def kit_runner(body):
    """Feral asylum escapee: busted riveted leather-and-steel bite-muzzle with its jaw bars ripped open, a shredded,
    blood-soaked straitjacket with dangling buckled restraint straps and brass D-rings, the gaunt spine ridge showing
    raw through the torn back, heavy snapped wrist shackles and a broken ankle restraint dragging its chain."""
    parts = []
    rnd = random.Random(21)
    cx, cz = 0.005, -0.010

    # ------------------------------------------------------------------ straitjacket: shredded canvas, slit up the back
    def lo(a):          # ragged hem above the waistband, hanging lower at the back
        c = math.cos(a)
        return 1.340 - 0.020 * (1.0 - c) + 0.040 * noise.noise(V((math.sin(a) * 2.6, 3.1, c * 2.6))) - 0.040 * max(0.0, noise.noise(V((math.sin(a) * 6.0, 1.7, c * 6.0))))

    def hi(a):          # high collar at the back / sides, torn open in a deep V at the throat
        c, s = math.cos(a), math.sin(a)
        v_neck = 0.12 * math.exp(-(math.atan2(s, c) / 0.40) ** 2)
        return 1.735 - v_neck + 0.020 * noise.noise(V((s * 5.0, 7.7, c * 5.0)))

    def back_rip(p):    # ragged slit torn up the back from the hem to the shoulder blades: the spine ridge shows through
        a = math.atan2(p.x - cx, p.z - cz)
        da = abs(math.atan2(math.sin(a - math.pi), math.cos(a - math.pi)))
        y = p.y
        w = 0.55 + 0.28 * smoothstep(1.66, 1.38, y) + 0.06 * noise.noise(V((y * 18.0, 2.0, 5.0))) \
            + 0.09 * max(0.0, noise.noise(V((y * 41.0, 7.0, 1.0))))
        return y < 1.70 + 0.03 * noise.noise(V((a * 3.0, 4.0, 0.0))) and da < w

    tat, rad, angs = torso_cloth(body, "jacket", "r_suit", cx, cz, lo, hi, 0.0, 2 * math.pi, na=72, nv=22, clear=0.006, slack=0.010,
                                 rmax=0.26, holes=0.10, seed=3, thick=0.0034, flutter=0.006, cut=back_rip)
    straps, steel, brass = K.Buf(), K.Buf(), K.Buf()
    # hanging torn canvas strips off the hem
    for k in range(9):
        a = 2 * math.pi * (k + rnd.uniform(-0.25, 0.25)) / 9
        if abs(math.atan2(math.sin(a - math.pi), math.cos(a - math.pi))) < 0.45:
            continue                                    # not inside the back rip
        d = V((math.sin(a), 0, math.cos(a)))
        y0 = lo(a) + 0.03
        top = V((cx, y0, cz)) + d * (rad(y0, int(round(a / (2 * math.pi) * 72)) % 72) + 0.011)
        ln = rnd.uniform(0.08, 0.15)
        wd = rnd.uniform(0.022, 0.040)
        pts = [top + V((0, -ln * t, 0)) + d * (0.010 * t + 0.012 * t * t) for t in K.linspace(0, 1, 8)]
        verts, faces = [], []
        side = Y.cross(d).normalized()
        for i, p in enumerate(pts):
            t = i / 7
            ww = wd * (1.0 - 0.75 * t) * (1.0 + 0.2 * math.sin(i * 2.3))
            verts.append(p - side * ww * 0.5)
            verts.append(p + side * ww * 0.5)
        for i in range(7):
            faces.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
        so = K.new_obj("strip", verts, faces, "r_suit")
        K.fix_normals(so, toward_dir=d)
        K.mod(so, 'SOLIDIFY', thickness=0.0026, offset=1.0)
        K.shade(so, 60)
        straps.add((list(v.co for v in so.data.vertices), [tuple(p.vertices) for p in so.data.polygons]))
        bpy.data.objects.remove(so)
    strips = straps.obj("r_strips", "r_suit", 60)
    parts.append(("Spine2__TornStraitjacket", K.join([o for o in (tat, strips) if o is not None], "Spine2__TornStraitjacket")))
    for side in ("Left", "Right"):                       # torn sleeve stumps ride the upper-arm bones
        sl = _sleeve(body, side, rnd)
        sl.name = side + "Arm__TornSleeve"
        parts.append((side + "Arm__TornSleeve", sl))

    # ------------------------------------------------------------------ restraint straps: buckled chest belts, cross strap,
    # dangling cut straps with roller buckles and brass D-rings
    hb = K.Buf()
    for y, side_x in ((1.475, -0.07), (1.600, 0.08)):
        vf, pts, nr, an = loop_strap(body, V((cx, y, cz)), Z, X, 72, 0.042, 0.0055, R=0.5, rmax=0.30, clearance=0.014, smooth=4)
        hb.add(vf)
        i = nearest_index(pts, lambda p: abs(p.x - side_x) + (0 if p.z > 0 else 9))
        steel.add_all(K.buckle(pts[i] + nr[i] * 0.0055, nr[i], pts[(i + 1) % 72] - pts[(i - 1) % 72], w=0.056, h=0.040, bar=0.0062, lift=0.002))
        tail = [pts[(i + k) % 72] + nr[(i + k) % 72] * (0.0065 + (0.006 if k >= 4 else 0)) - Y * (0.012 * max(0, k - 4)) for k in range(1, 8)]
        hb.add(K.strap(tail, [nr[(i + k) % 72] for k in range(1, 8)], 0.036, 0.0048))
        # brass D-rings riveted to the belt on both flanks
        for side_s in (-1, 1):
            j = nearest_index(pts, lambda p, side_s=side_s: abs(p.x - side_s * 0.16) + abs(p.z + 0.01) * 0.5)
            dn = nr[j]
            dc = pts[j] + dn * 0.012
            along = (pts[(j + 1) % 72] - pts[(j - 1) % 72]).normalized()
            ring_pts = [dc - Y * 0.016 + (along * math.cos(t) * 0.020 + (-Y) * math.sin(t) * 0.018) for t in K.linspace(-math.pi * 0.5, math.pi * 1.5, 20)]
            brass.add(K.tube(ring_pts[:-1], 0.0034, 6, closed=True))
            brass.add(K.dome(pts[j] + dn * 0.0055, dn, 0.0050, 0.0028, seg=8, rings=1))
    # diagonal strap over the right shoulder to the left hip
    c = V((cx, 1.55, cz))
    pts, nr, an = K.arc_path(body, c, V((0.0, 0.0, 1.0)), V((-0.45, 1.0, 0.0)).normalized(), RAD(-60), RAD(215), 70, R=0.5, clearance=0.022, smooth=5, rmax=0.36)
    hb.add(K.strap(pts, nr, 0.036, 0.0050))
    for i in (8, 30, 52):
        steel.add(K.dome(pts[i] + nr[i] * 0.0050, nr[i], 0.0060, 0.0034, seg=8, rings=1))
    # cut restraint straps dangling off the hem at the hips, each with a roller buckle on its free end
    for k, a in enumerate((RAD(62), RAD(-58), RAD(118), RAD(-125))):
        d = V((math.sin(a), 0, math.cos(a)))
        y0 = lo(a) + 0.045
        top = V((cx, y0, cz)) + d * (rad(y0, int(round((a % (2 * math.pi)) / (2 * math.pi) * 72)) % 72) + 0.016)
        ln = 0.16 + 0.05 * (k % 2)
        pp = [top + V((0, -ln * t, 0)) + d * (0.012 * t + 0.016 * t * t) for t in K.linspace(0, 1, 10)]
        nn = [d for _ in pp]
        hb.add(K.strap(pp, nn, 0.034, 0.0046))
        end = pp[-1]
        steel.add_all(K.buckle(end + d * 0.0046, d, -Y, w=0.044, h=0.034, bar=0.0056, lift=0.001))
        steel.add(K.dome(top + d * 0.0046, d, 0.0060, 0.0032, seg=8, rings=1))
    harness = hb.obj("r_harness", "r_strap", 50)
    parts.append(("Spine1__StraitStraps", K.join([o for o in (harness, steel.obj("r_buckles", "r_steel", 40), brass.obj("r_drings", "r_brass", 40)) if o is not None],
                                                "Spine1__StraitStraps")))

    # ------------------------------------------------------------------ gaunt spine ridge + raw sinew through the back rip
    def ridge(y0, y1, node, seed):
        blobs, strands = [], []
        ys = K.linspace(y0, y1, max(3, int((y1 - y0) / 0.021) + 1))
        for j, y in enumerate(ys):
            hit = body.ray(V((cx, y, -0.5)), (0, 0, 1), 0.6)
            if hit is None:
                continue
            loc, nrm, _d = body.near(hit)
            n = nrm.normalized()
            t1 = V((1, 0, 0))
            t2 = n.cross(t1).normalized()
            fr = (t1, t2, n)
            blobs.append(dict(c=loc + n * 0.002, r=0.017, frame=fr, scale=(1.20, 0.95, 0.62), lump=0.10, freq=6.0))       # spinous process
            blobs.append(dict(c=loc - n * 0.001, r=0.020, frame=fr, scale=(1.5, 1.4, 0.40), lump=0.20, freq=7.0))         # raw torn tissue bed
            for sgn in (-1, 1):                                                                                        # torn erector sinew
                blobs.append(dict(c=loc + t1 * (sgn * 0.026) + n * (-0.002), r=0.013, frame=fr, scale=(0.9, 1.9, 0.55), lump=0.22, freq=9.0))
            if j % 2 == 0:
                for sgn in (-1, 1):                                                                                    # starved rib stubs
                    blobs.append(dict(c=loc + t1 * (sgn * 0.050) - Y * 0.006 + n * (-0.004), r=0.010, frame=(n.cross(Y).normalized() * sgn, Y, n),
                                      scale=(1.8, 0.55, 0.45), lump=0.15, freq=8.0))
        ob = K.blob_union(node + "_ridge", blobs, "r_sinew", voxel=0.0024, smooth=2, tris=2600, seed=seed)
        K.cull_inside(ob, body, 0.004)
        _decimate_to(ob, 1500)
        K.shade(ob)
        K.set_prox(ob, body, 0.0, 0.012)
        return ob

    parts.append(("Spine1__SpineRidge", ridge(1.365, 1.585, "Spine1__SpineRidge", 61)))
    parts.append(("Spine2__SpineRidge", ridge(1.585, 1.765, "Spine2__SpineRidge", 62)))

    # ------------------------------------------------------------------ busted bite-muzzle: riveted leather straps + steel cage
    lea, iron, brs = K.Buf(), K.Buf(), K.Buf()
    hc = V((0.005, 1.90, 0.020))
    # nose band: across the bridge of the nose under the eyes, rising behind the ears
    tilt_u = RAD(-12.0)
    nf = V((0, math.sin(tilt_u), math.cos(tilt_u)))
    npts, nn_, _na = K.arc_path(body, V((0.005, 1.995, 0.000)), nf, X, 0, 0, 64, R=0.30, clearance=0.0040, smooth=3, closed=True, rmax=0.20)
    lea.add(K.strap(npts, nn_, 0.030, 0.0050, closed=True))
    # chin band: under the jaw and round the nape
    tilt = RAD(-26.0)
    jf = V((0, math.sin(tilt), math.cos(tilt)))
    jpts, jn, _ja = K.arc_path(body, V((0.005, 1.905, 0.000)), jf, X, 0, 0, 64, R=0.30, clearance=0.008, smooth=4, closed=True, rmax=0.20)
    lea.add(K.strap(jpts, jn, 0.028, 0.0050, closed=True))
    # steel rim plates riveted along the front of both bands
    for (bp, bn) in ((npts, nn_), (jpts, jn)):
        front = [i for i in range(64) if bp[i].z > 0.04]
        front.sort(key=lambda i: math.atan2(bp[i].x - hc.x, bp[i].z - hc.z))
        fp = [bp[i] + bn[i] * 0.0052 for i in front]
        fn = [bn[i] for i in front]
        if len(fp) >= 3:
            iron.add(K.strap(fp, fn, 0.014, 0.0030))
            for i in range(0, len(fp), 3):
                iron.add(K.dome(fp[i] + fn[i] * 0.0030, fn[i], 0.0038, 0.0024, seg=8, rings=1))
    # cage bars from the nose band to the chin band, bowed 18 mm off the face; the middle three are ripped open:
    # their upper halves wrenched forward and out, the lower stubs bent down, sheared ends jagged
    for k, az in enumerate((RAD(-62), RAD(-36), RAD(-12), RAD(12), RAD(36), RAD(62))):
        d = V((math.sin(az), 0.0, math.cos(az)))
        ib_ = nearest_index(npts, lambda p: (V((p.x - hc.x, 0, p.z - hc.z)).normalized() - d).length if p.z > -0.03 else 9)
        ij_ = nearest_index(jpts, lambda p: (V((p.x - hc.x, 0, p.z - hc.z)).normalized() - d).length if p.z > -0.03 else 9)
        top = npts[ib_] + nn_[ib_] * 0.006
        bot = jpts[ij_] + jn[ij_] * 0.006
        need = 0.0
        for t in K.linspace(0.08, 0.92, 22):
            cpt = bot.lerp(top, t)
            h = body.ray(cpt + d * 0.30, -d, 0.30)
            if h is not None:
                o = (h - cpt).dot(d) + 0.018
                need = max(need, o / (4.0 * t * (1.0 - t)))
        bow = lambda t: bot.lerp(top, t) + d * (need * 4.0 * t * (1.0 - t))
        broken = k in (2, 3) or (k == 1)
        if not broken:
            pts_ = [bow(t) for t in K.linspace(0, 1, 22)]
            iron.add(K.tube(pts_, 0.0040, 6))
        else:
            out = (d + V((math.copysign(0.55, az if az != 0 else 1.0), 0.0, 0.0))).normalized()
            t_cut = 0.50 + 0.10 * rnd.uniform(-1, 1)
            upper = [bow(t) for t in K.linspace(1.0, t_cut + 0.05, 12)]
            upper = [p + out * (0.040 * ((1.0 - tt) / (1.0 - t_cut)) ** 2) - Y * (0.010 * ((1.0 - tt) / (1.0 - t_cut)) ** 2)
                     for p, tt in zip(upper, K.linspace(1.0, t_cut + 0.05, 12))]
            iron.add(K.tube(upper, 0.0040, 6))
            _snapped_end(iron, upper[-1], upper[-1] - upper[-2], 0.0040, 70 + k)
            lower = [bow(t) for t in K.linspace(0.0, t_cut - 0.12, 7)]
            lower = [p + out * (0.016 * (tt / max(t_cut - 0.12, 0.05)) ** 2) - Y * (0.012 * (tt / max(t_cut - 0.12, 0.05)) ** 2)
                     for p, tt in zip(lower, K.linspace(0.0, t_cut - 0.12, 7))]
            iron.add(K.tube(lower, 0.0040, 6))
            _snapped_end(iron, lower[-1], lower[-1] - lower[-2], 0.0040, 80 + k)
        iron.add(K.dome(top + nn_[ib_] * 0.0034, nn_[ib_], 0.0058, 0.0034, hex_head=True))
        iron.add(K.dome(bot + jn[ij_] * 0.0034, jn[ij_], 0.0058, 0.0034, hex_head=True))
    # horizontal mouth bar: snapped in the middle, both halves bent outward
    ym = 1.905
    for sgn in (-1, 1):
        azs = K.linspace(RAD(64) * sgn, RAD(16) * sgn, 10)
        mp = []
        for az in azs:
            d = V((math.sin(az), 0.0, math.cos(az)))
            h = body.ray(V((hc.x, ym, hc.z)) + d * 0.30, -d, 0.30)
            r = ((h - V((hc.x, ym, hc.z))).length if h is not None else 0.13) + 0.026
            mp.append(V((hc.x, ym, hc.z)) + d * r)
        rr = K.smooth_list([(p - V((hc.x, ym, hc.z))).length for p in mp], 2)
        mp = [V((hc.x, ym, hc.z)) + V((math.sin(az), 0, math.cos(az))) * (r + 0.003) for az, r in zip(azs, rr)]
        n_b = len(mp)
        mp = [p + V((math.sin(az), 0, math.cos(az))) * (0.030 * max(0.0, (i - 4) / (n_b - 5)) ** 2) - Y * (0.006 * max(0.0, (i - 4) / (n_b - 5)) ** 2)
              for i, (p, az) in enumerate(zip(mp, azs))]
        iron.add(K.tube(mp, 0.0046, 6))
        _snapped_end(iron, mp[-1], mp[-1] - mp[-2], 0.0046, 90 + sgn)
    # crown strap ear to ear over the scalp + back strap, buckled
    hcc = V((0.006, 1.985, 0.000))
    i_l = nearest_index(npts, lambda p: abs(p.x - 0.09) + abs(p.z) * 0.6 + (9 if p.x < 0 else 0))
    i_r = nearest_index(npts, lambda p: abs(p.x + 0.09) + abs(p.z) * 0.6 + (9 if p.x > 0 else 0))
    a0, a1 = K.ang(hcc, X, Y, npts[i_l]), K.ang(hcc, X, Y, npts[i_r])
    if a1 < a0:
        a1 += 2 * math.pi
    kpts, kn, _ka = K.arc_path(body, hcc, X, Y, a0, a1, 40, R=0.30, clearance=0.0030, smooth=3, rmax=0.22)
    lea.add(K.strap(kpts, kn, 0.026, 0.0045))
    ik = len(kpts) // 2 + 7
    brs.add_all(K.buckle(kpts[ik] + kn[ik] * 0.0045, kn[ik], kpts[ik + 1] - kpts[ik - 1], w=0.036, h=0.028, bar=0.0046, lift=0.002))
    i_b = nearest_index(npts, lambda p: abs(p.x - 0.005) + (9 if p.z > -0.02 else 0))
    i_b2 = nearest_index(jpts, lambda p: abs(p.x - 0.005) + (9 if p.z > -0.02 else 0))
    bk = [npts[i_b] + nn_[i_b] * 0.005, jpts[i_b2] + jn[i_b2] * 0.005]
    bpts = [bk[0].lerp(bk[1], t) for t in K.linspace(0, 1, 10)]
    bn_ = []
    for i, p in enumerate(bpts):
        hit = body.ray(V((p.x, p.y, -0.40)), (0, 0, 1), 0.6)
        if hit is not None and hit.z > p.z - 0.004:
            bpts[i] = V((p.x, p.y, hit.z - 0.004))
        bn_.append(V((0, 0, -1)))
    lea.add(K.strap(bpts, bn_, 0.024, 0.0045))
    for p_ in (bk[0], bk[1]):
        brs.add(K.dome(p_ - Z * 0.004, -Z, 0.0055, 0.0030, seg=8, rings=1))
    muzzle = [lea.obj("m_leather", "r_strap", 50), iron.obj("m_iron", "r_steel", 40), brs.obj("m_buckle", "r_brass", 40)]
    parts.append(("Head__BrokenMuzzle", K.join([o for o in muzzle if o is not None], "Head__BrokenMuzzle")))

    # ------------------------------------------------------------------ heavy snapped wrist shackles (names kept: __Shackle)
    for side, sx in (("Left", 1), ("Right", -1)):
        f, h = body.bone(side + "ForeArm"), body.bone(side + "Hand")
        steel_b, lock = _shackle(body, f, h, 0.88, sx, 31 if sx > 0 else 33, heavy=1.0, n_links=6)
        node = side + "ForeArm__Shackle"
        parts.append((node, K.join([steel_b.obj("s_" + side, "r_steel", 40), lock], node)))

    # ------------------------------------------------------------------ snapped ankle restraint with a dragging chain stub
    f, h = body.bone("LeftLeg"), body.bone("LeftFoot")
    steel_b, lock = _shackle(body, f, h, 0.86, 1, 41, heavy=1.05, n_links=3, droop_hint=V((0.15, -0.55, -0.82)))
    parts.append(("LeftLeg__AnkleShackle", K.join([steel_b.obj("s_ankle", "r_steel", 40), lock], "LeftLeg__AnkleShackle")))
    return parts


def _decimate_to(ob, tris):
    n = K.tri_count(ob)
    if n > tris:
        K.mod(ob, 'DECIMATE', ratio=tris / n)


# =========================================================================== SPITTER hazmat companion (patient body)
def kit_spitter_hazmat(body):
    parts = []
    cx, cz = 0.005, -0.012

    def lo(a):
        c = math.cos(a)
        # the front panels are torn away above the Spitter's swollen belly (Spine__Belly reaches y 1.59, +-0.19 m)
        fa = abs(math.atan2(math.sin(a), c))
        over_belly = 0.265 * (1.0 - smoothstep(RAD(62), RAD(84), fa))
        return 1.335 + over_belly + 0.030 * noise.noise(V((math.sin(a) * 3.0, 5.1, c * 3.0))) - 0.040 * max(0.0, noise.noise(V((math.sin(a) * 7.0, 2.2, c * 7.0))))

    def hi(a):
        # high at the sides (armpits), torn low across the upper back where the dorsal sacs burst through
        back = math.exp(-((abs(math.atan2(math.sin(a), math.cos(a))) - math.pi) / 0.95) ** 2)
        return 1.735 - 0.150 * back + 0.025 * noise.noise(V((math.sin(a) * 5.0, 9.3, math.cos(a) * 5.0)))

    # open at the front (|angle| < 42 deg) so the goitre and swollen belly stay exposed
    suit, rad, angs = torso_cloth(body, "hazmat", "h_suit", cx, cz, lo, hi, RAD(48), RAD(312), na=64, nv=22, clear=0.008, slack=0.012,
                                  rmax=0.27, holes=0.14, seed=9, thick=0.0034, flutter=0.006)
    extras = K.Buf()
    # rolled torn front edges
    for a in (RAD(48), RAD(312)):
        d = V((math.sin(a), 0, math.cos(a)))
        i = 0 if a < math.pi else len(angs) - 1
        pts = [V((cx, y, cz)) + d * (rad(y, i) + 0.012) for y in K.linspace(lo(a) + 0.005, hi(a) - 0.005, 14)]
        extras.add(K.tube(pts, 0.0050, 6))
    # ruptured respirator hose: from a canister clip at the right hip, up across the back, over the left shoulder, torn end on the chest
    rubber = K.Buf()
    c0 = V((-0.150, 1.420, -0.130))
    route = [c0, V((-0.120, 1.560, -0.175)), V((-0.020, 1.690, -0.165)), V((0.110, 1.800, -0.090)), V((0.150, 1.845, 0.010)),
             V((0.140, 1.800, 0.110)), V((0.115, 1.700, 0.150)), V((0.120, 1.610, 0.150))]
    route = [K.catmull(route, t) for t in K.linspace(0, 1, 60)]
    fixed = []
    for p in route:
        loc, nrm, dist = body.near(p)
        n_ = (p - loc).normalized() if (p - loc).length > 1e-5 else nrm
        if (p - loc).dot(nrm) < 0:
            n_ = nrm.normalized()
        fixed.append(loc + n_ * 0.030)
    fixed = K.resample([K.catmull(fixed, t) for t in K.linspace(0, 1, 60)], 0.006)
    sm = list(fixed)
    for _ in range(4):
        sm = [sm[0]] + [(sm[i - 1] + sm[i] * 2 + sm[i + 1]) * 0.25 for i in range(1, len(sm) - 1)] + [sm[-1]]
    for i, p in enumerate(sm):
        loc, nrm, dist = body.near(p)
        if body.sdist(p) < 0.026:
            sm[i] = loc + nrm.normalized() * 0.027
    rubber.add(corrugated_hose(sm, 0.0135, rib=0.011, depth=0.22, sides=12, torn_end=True))
    # canister + clip at the hip end
    cd = (sm[0] - sm[3]).normalized()
    rubber.add(K.tube([sm[0] - cd * 0.002, sm[0] + cd * 0.050], 0.030, 16))
    extras.add(K.tube([sm[0] + cd * 0.048, sm[0] + cd * 0.060], 0.022, 16))
    extras.add(K.tube([sm[0] - cd * 0.006, sm[0] + cd * 0.004], 0.018, 12))
    hazmat = K.join([suit, extras.obj("h_extras", "h_brass", 40), rubber.obj("h_rubber", "h_rubber", 40)], "Spine2__HazmatTatters")
    parts.append(("Spine2__HazmatTatters", hazmat))

    # glowing dorsal acid blisters bursting through the suit across the upper back and shoulders
    rnd = random.Random(77)
    majors_raw = [
        (V((0.000, 1.700, -0.175)), 0.060, 0.55), (V((-0.080, 1.740, -0.160)), 0.048, 0.5), (V((0.085, 1.735, -0.160)), 0.050, 0.5),
        (V((-0.150, 1.790, -0.110)), 0.042, 0.5), (V((0.150, 1.790, -0.105)), 0.044, 0.5), (V((-0.040, 1.640, -0.180)), 0.040, 0.5),
        (V((0.050, 1.630, -0.180)), 0.036, 0.5), (V((-0.210, 1.830, -0.060)), 0.036, 0.5), (V((0.215, 1.825, -0.055)), 0.038, 0.5),
        (V((0.000, 1.790, -0.140)), 0.040, 0.5),
    ]
    majors = []
    for (p, r, k) in majors_raw:
        loc, nrm, _d = body.near(p)
        n_ = nrm.normalized()
        majors.append(dict(p=loc, n=n_, r=r, c=loc + n_ * (r * k)))
    sats = []
    tries = 0
    while len(sats) < 16 and tries < 500:
        tries += 1
        m = rnd.choice(majors)
        r = rnd.uniform(0.014, 0.026)
        t = m["n"].orthogonal().normalized()
        t.rotate(Matrix.Rotation(rnd.uniform(0, 2 * math.pi), 3, m["n"]))
        q = m["c"] + t * (m["r"] + r) * rnd.uniform(0.8, 1.0)
        loc, nrm, _d = body.near(q)
        if loc.z > -0.02 or loc.y < 1.58:
            continue
        c = loc + nrm.normalized() * (r * rnd.uniform(0.35, 0.6))
        if any((c - o["c"]).length < (o["r"] + r) * 0.62 for o in majors + sats):
            continue
        sats.append(dict(p=loc, n=nrm.normalized(), r=r, c=c))
    sacs = majors + sats
    blobs, bases = [], []
    r2 = random.Random(5)
    for s in sacs:
        n_ = s["n"]
        t1 = n_.orthogonal().normalized()
        t2 = n_.cross(t1)
        blobs.append(dict(c=s["c"], r=s["r"], frame=(t1, t2, n_), scale=(r2.uniform(0.92, 1.08), r2.uniform(0.92, 1.08), r2.uniform(0.95, 1.15)),
                          lump=0.07 if s["r"] > 0.035 else 0.05, freq=5.0))
        bases.append(dict(c=s["p"] - n_ * 0.004, r=s["r"] * 1.30 + 0.014, frame=(t1, t2, n_), scale=(1.0, 1.0, 0.24), lump=0.16, freq=7.0))
    sac_ob = K.blob_union("dorsal_sacs", blobs, "h_blister", voxel=0.0034, smooth=2, tris=12000, seed=12)
    K.cull_inside(sac_ob, body, 0.010)
    n = K.tri_count(sac_ob)
    if n > 8200:
        K.mod(sac_ob, 'DECIMATE', ratio=8200 / n)
    K.shade(sac_ob)
    K.set_prox(sac_ob, body, 0.001, 0.022)
    base_ob = K.blob_union("dorsal_base", bases, "h_flesh", voxel=0.0040, smooth=3, tris=5000, seed=13)
    K.cull_inside(base_ob, body, 0.005)
    n = K.tri_count(base_ob)
    if n > 3000:
        K.mod(base_ob, 'DECIMATE', ratio=3000 / n)
    for vtx in base_ob.data.vertices:
        loc, _nrm, _d = body.near(vtx.co)
        sd = body.sdist(vtx.co)
        if sd > 0.0:
            vtx.co = loc + (vtx.co - loc).normalized() * (0.014 * (1.0 - math.exp(-sd / 0.014)))
    base_ob.data.update()
    K.shade(base_ob)
    K.set_prox(base_ob, body, 0.003, 0.011)
    parts.append(("Spine2__DorsalSacs", K.join([sac_ob, base_ob], "Spine2__DorsalSacs")))
    return parts


# =========================================================================== JPEG metadata strip (Godot 4.7 decoder)
def _strip_jpeg(raw):
    if raw[:2] != b"\xff\xd8":
        return raw
    out = bytearray(raw[:2])
    i = 2
    while i + 4 <= len(raw) and raw[i] == 0xFF:
        m = raw[i + 1]
        ln = struct.unpack(">H", raw[i + 2:i + 4])[0]
        if m == 0xDA:
            out += raw[i:]
            return bytes(out)
        if not (m == 0xFE or 0xE1 <= m <= 0xEF):
            out += raw[i:i + 2 + ln]
        i += 2 + ln
    return raw


def clean_glb(path):
    d = open(path, "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    b0 = 20 + jl + 8
    img_views = {im["bufferView"] for im in j.get("images", []) if "bufferView" in im}
    out = bytearray()
    stripped = 0
    for i, bv in enumerate(j["bufferViews"]):
        off = bv.get("byteOffset", 0)
        raw = d[b0 + off:b0 + off + bv["byteLength"]]
        if i in img_views:
            new = _strip_jpeg(raw)
            stripped += len(raw) - len(new)
            raw = new
        while len(out) % 4:
            out += b"\x00"
        bv["byteOffset"] = len(out)
        bv["byteLength"] = len(raw)
        out += raw
    while len(out) % 4:
        out += b"\x00"
    j["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(path, "wb") as f:
        f.write(b"glTF" + struct.pack("<II", 2, total))
        f.write(struct.pack("<I", len(js)) + b"JSON" + js)
        f.write(struct.pack("<I", len(out)) + b"BIN\x00" + bytes(out))
    return stripped, len(img_views)


# =========================================================================== registry / build
def _shots_heavy(extra):
    base = [("front", (0, -0.1, 0), (0, 0, 1), 2.45, (1000, 1000)), ("left", (0, -0.1, 0), (1, 0, 0), 2.45, (700, 1000)),
            ("34", (0, -0.1, 0), (0.62, 0.22, 0.75), 2.45, (1000, 1000)), ("back", (0, -0.1, 0), (-0.3, 0.2, -1), 2.45, (1000, 1000))]
    return base + extra


KITS = {
    "butcher": dict(variant="tactical", build=kit_butcher, file="zombie_kit_butcher.glb", body=dict(fit_skip=("SkiGoggle", "WinterHelmet")),
                    hide=("SkiGoggle", "WinterHelmet"), bake=dict(ao_dist=0.08),
                    shots=_shots_heavy([("h_front", (0, 0.70, 0.0), (0, 0, 1), 0.55, (900, 900)), ("h_34", (0, 0.70, 0.0), (0.62, 0.2, 0.75), 0.55, (900, 900)),
                                        ("h_left", (0, 0.70, 0.0), (1, 0.05, 0.0), 0.55, (900, 900)),
                                        ("t_front", (0, 0.15, 0.0), (0, 0, 1), 1.30, (900, 900)), ("t_34", (0, 0.15, 0.0), (0.62, 0.3, 0.72), 1.30, (900, 900)),
                                        ("s_left", (0.24, 0.45, -0.05), (0.7, 0.4, 0.6), 0.70, (900, 900)),
                                        ("c_hand", (-0.95, 0.30, 0.25), (-0.45, 0.35, 0.82), 1.00, (900, 900)),
                                        ("c_top", (-0.95, 0.30, 0.25), (0.0, 1.0, 0.15), 1.00, (900, 900))])),
    "siege": dict(variant="tactical", build=kit_siege, file="zombie_kit_siege.glb", body=dict(fit_skip=("SkiGoggle", "WinterHelmet")),
                  hide=("SkiGoggle", "WinterHelmet"), bake=dict(ao_dist=0.08),
                  shots=_shots_heavy([("h_front", (0, 0.72, 0.0), (0, 0, 1), 0.60, (900, 900)), ("h_34", (0, 0.72, 0.0), (0.62, 0.2, 0.75), 0.60, (900, 900)),
                                      ("h_back", (0, 0.72, 0.0), (-0.5, 0.25, -0.8), 0.60, (900, 900)),
                                      ("t_front", (0, 0.30, 0.0), (0, 0, 1), 1.20, (900, 900)), ("t_34", (0, 0.30, 0.0), (0.62, 0.3, 0.72), 1.20, (900, 900)),
                                      ("t_back", (0, 0.35, -0.1), (-0.35, 0.3, -1), 1.00, (900, 900)), ("t_backside", (0, 0.35, -0.2), (-1, 0.2, -0.35), 1.00, (900, 900))])),
    # <= 2.2 MB: canvas/leather + steel/brass at 1024, raw sinew at 512, bake quality 72
    "runner": dict(variant="runner", build=kit_runner, file="zombie_kit_runner.glb",
                   bake=dict(ao_tint=0.40, quality=64, res_map={"RunnerFlesh": 512}),
                   shots=[("front", (0, 1.08, 0), (0, 0, 1), 2.40, (1000, 1000)), ("34", (0, 1.08, 0), (0.62, 0.22, 0.75), 2.40, (1000, 1000)),
                          ("back", (0, 1.08, 0), (-0.3, 0.2, -1), 2.40, (1000, 1000)),
                          ("h_front", (0, 1.95, 0.05), (0, 0.05, 1), 0.42, (900, 900)), ("h_34", (0, 1.95, 0.05), (0.62, 0.15, 0.75), 0.42, (900, 900)),
                          ("h_side", (0, 1.95, 0.05), (1, 0.05, 0.1), 0.42, (900, 900)), ("h_back", (0, 1.95, 0.0), (-0.4, 0.2, -1), 0.42, (900, 900)),
                          ("ankle", (0.12, 0.22, -0.05), (0.6, 0.25, 0.75), 0.40, (900, 900)),
                          ("t_front", (0, 1.55, 0.0), (0, 0, 1), 0.80, (900, 900)), ("t_34", (0, 1.55, 0.0), (0.62, 0.22, 0.75), 0.80, (900, 900)),
                          ("t_back", (0, 1.55, 0.0), (-0.3, 0.2, -1), 0.80, (900, 900)),
                          ("a_right", (-0.85, 1.70, 0.0), (-0.3, 0.3, 1), 0.40, (900, 900)), ("a_left", (0.85, 1.70, 0.0), (0.3, -0.2, 1), 0.40, (900, 900))]),
    "spitter_hazmat": dict(variant="patient", build=kit_spitter_hazmat, file="zombie_kit_spitter_hazmat.glb", bake=dict(ao_tint=0.35),
                           shots=[("front", (0, 1.12, 0), (0, 0, 1), 2.45, (1000, 1000)), ("34", (0, 1.12, 0), (0.62, 0.22, 0.75), 2.45, (1000, 1000)),
                                  ("back", (0, 1.12, 0), (-0.3, 0.2, -1), 2.45, (1000, 1000)),
                                  ("t_front", (0, 1.60, 0.0), (0, 0, 1), 0.80, (900, 900)), ("t_34", (0, 1.60, 0.0), (0.62, 0.22, 0.75), 0.80, (900, 900)),
                                  ("t_back", (0, 1.65, 0.0), (-0.3, 0.3, -1), 0.80, (900, 900)), ("t_left", (0, 1.62, 0.0), (1, 0.1, 0.1), 0.80, (900, 900))]),
}


def build(kit, stage):
    spec = KITS[kit]
    K.reset_scene()
    K._SRC.clear()
    paint_material("tank_paint", "SiegeTank")
    body = K.Body(spec["variant"], **spec.get("body", {}))
    for o in body.objects:
        if any(o.name[4:].startswith(p) for p in spec.get("hide", ())):
            o.hide_render = True
    parts = spec["build"](body)
    names = [n for n, _o in parts]
    print(f"[kit] {kit}: " + ", ".join(f"{n}={K.tri_count(o)}" for n, o in parts) + f"  TOTAL={sum(K.tri_count(o) for _n, o in parts)}")
    tag = os.environ.get("KIT_TAG", "")
    if stage == "geo":
        cam = K.setup_studio('BLENDER_EEVEE')
        for (nm, c, d, s, res) in spec["shots"]:
            K.shot(cam, c, d, s, os.path.join(K.RENDERS, f"{kit}_geo{tag}_{nm}.jpg"), res)
        return
    for i, (_n, o) in enumerate(parts):
        K.ensure_prox(o)
        K.tag_part(o, i)
    kit_ob = K.join([o for _n, o in parts], "KIT_" + kit)
    finals = []
    for m in kit_ob.data.materials:
        if m["final"] not in finals:
            finals.append(m["final"])
    K.unwrap_atlases(kit_ob, finals)
    mats = K.bake_atlases(kit, kit_ob, finals, **spec.get("bake", {}))
    K.assign_finals(kit_ob, mats)
    nodes = K.split_parts(kit_ob, names)
    for o in nodes:
        K.freeze(o)
    out = os.path.join(OUT_MODELS, spec["file"])
    K.export_glb(out, nodes)
    stripped, nimg = clean_glb(out)
    print(f"[kit] exported {out} ({os.path.getsize(out) / 1e6:.2f} MB, {nimg} images, {stripped} bytes of JPEG metadata stripped)")
    for o in nodes:
        print(f"[node] {kit} {o.name} tris={K.tri_count(o)} mats={[m.name for m in o.data.materials]}")
    os.makedirs(os.path.join(K.KITDIR, "work"), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.KITDIR, "work", f"{kit}.blend"), compress=True)
    cam = K.setup_studio('BLENDER_EEVEE')
    for (nm, c, d, s, res) in spec["shots"]:
        K.shot(cam, c, d, s, os.path.join(K.RENDERS, f"{kit}{tag}_{nm}.jpg"), res)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    kit, stage = "all", "full"
    for i, a in enumerate(argv):
        if a == "--kit":
            kit = argv[i + 1]
        if a == "--stage":
            stage = argv[i + 1]
    for k in (list(KITS) if kit == "all" else kit.split(",")):
        build(k, stage)


main()
