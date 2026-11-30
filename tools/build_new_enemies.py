#!/usr/bin/env python3
"""Blender 5.3 builder for the new enemy roster:

    Riot-Shield Trooper kit (tactical body) -> assets/models/zombie_kit_shield.glb
    Banshee Screamer kit    (patient body)  -> assets/models/zombie_kit_screamer.glb   (replaces the old brace/harness kit)
    Apex Ravager boss kit   (tactical body) -> assets/models/zombie_kit_ravager.glb
    Infected K9 Hellhound   (standalone)    -> assets/models/zombie_hellhound.glb

    blender -b -P tools/build_new_enemies.py -- --kit all                 # build, bake, export, preview renders
    blender -b -P tools/build_new_enemies.py -- --kit hellhound --stage geo  # geometry preview only

Kits follow tools/build_zombie_kits.py: nodes named `<BoneKey>__<Part>`, vertices in the game's rest-pose character
space (metres, +Y up, facing +Z, character's left = +X), identity node transforms, fitted to the reference bodies in
<scratch>/zombie_refs, one 1024px base/normal/ORM atlas per final material.

The hellhound is not a kit: it is a free-standing quadruped split into articulated rigid nodes whose origins sit on
their joints (Body > Head > Jaw / Eyes, Body > Leg?? > Leg??_Lower, Body > Tail), so scripts/zombie_ai.gd can gallop,
bite and tumble it procedurally by rotating the nodes about their local X / Y axes.

Photo sources: <scratch>/zombie_kits/tex (shared kit sources) plus tex/gen (mangy fur, bone, wet hair photos).
Every GLB is rewritten with metadata-free JPEGs (Blender's OIIO APPn segments break Godot 4.7's JPEG loader).
"""
import bpy, bmesh, math, os, sys, random, struct, json
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zombie_kit_lib as K
from zombie_kit_lib import V, smoothstep, lerp

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_MODELS = os.path.join(REPO, "assets", "models")
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
RAD = math.radians
SKIN_EDGE = (0.062, 0.046, 0.040)

# =========================================================================== source materials
_POLY = dict(tex="src_armor_shell.jpg", scale=2.6, rough=(0.78, 0.52), lum_range=(0.03, 0.35), bump=0.8, bump_dist=0.004, tint=(0.62, 0.63, 0.64),
             wear=dict(color=(0.24, 0.24, 0.25), amount=0.85, rough=0.45, radius=0.005, lo=0.90),
             blood=dict(amount=0.85, lo=0.55, scale=4.5, rough=0.35, color=(0.060, 0.005, 0.004)),
             grime=dict(amount=0.45, color=(0.09, 0.08, 0.065), scale=3.0, rough=0.9))
_GSTEEL = dict(tex="src_rust_steel.jpg", scale=5.0, hsv=(0.5, 0.35, 0.70), tint=(0.46, 0.46, 0.48), rough=(0.80, 0.38), metal=(0.55, 0.95),
               lum_range=(0.05, 0.35), bump=0.7, bump_dist=0.004, wear=dict(color=(0.48, 0.48, 0.50), amount=0.7, rough=0.30, metal=1.0, radius=0.002))
_WEB = dict(tex="src_armor_fabric.jpg", scale=7.0, rough=(0.98, 0.84), bump=1.0, bump_dist=0.004, tint=(0.40, 0.40, 0.38),
            blood=dict(amount=0.55, lo=0.58, rough=0.6), grime=dict(amount=0.45, color=(0.07, 0.06, 0.05), scale=5.0))
_BONE = dict(tex="gen/src_bone.jpg", scale=3.2, rough=(0.82, 0.55), lum_range=(0.25, 0.85), bump=1.1, bump_dist=0.005,
             hsv=(0.5, 0.80, 0.82), tint=(0.78, 0.72, 0.62),
             blood=dict(amount=0.75, lo=0.55, scale=6.0, rough=0.30, color=(0.055, 0.006, 0.004)),
             grime=dict(amount=0.45, color=(0.16, 0.12, 0.08), scale=4.0, rough=0.9))

K.SRC_SPECS.update({
    # ---- riot-shield trooper
    "sh_body": dict(final="ShieldShell", **_POLY),
    "sh_paint": dict(final="ShieldShell", tex="src_canvas.jpg", scale=9.0, hsv=(0.5, 0.15, 1.15), tint=(0.86, 0.86, 0.84), rough=(0.80, 0.62),
                     bump=0.5, bump_dist=0.002,
                     grime=dict(amount=0.75, color=(0.10, 0.10, 0.10), scale=22.0, rough=0.7),
                     blood=dict(amount=0.7, lo=0.56, scale=5.0, rough=0.4)),
    "sh_rubber": dict(final="ShieldShell", tex="src_armor_shell.jpg", scale=6.0, rough=(0.92, 0.72), lum_range=(0.03, 0.30), tint=(0.30, 0.30, 0.30),
                      bump=0.6, bump_dist=0.003, grime=dict(amount=0.5, color=(0.08, 0.07, 0.06), scale=6.0)),
    "sh_steel": dict(final="ShieldShell", **_GSTEEL),
    "sh_lead": dict(final="ShieldShell", tex="src_rust_steel.jpg", scale=14.0, hsv=(0.5, 0.0, 1.25), tint=(0.62, 0.62, 0.63), rough=(0.62, 0.38),
                    metal=(0.70, 0.95), lum_range=(0.05, 0.6), bump=1.4, bump_dist=0.002),
    "sh_strap": dict(final="ShieldShell", **_WEB),
    "sh_glass": dict(final="ShieldGlass", tex="src_visor.jpg", proj=True, crop=(0.10, 0.10, 0.90, 0.90), rough=(0.34, 0.12), lum_range=(0.15, 0.6),
                     tint=(0.52, 0.55, 0.57), bump=0.6, bump_dist=0.003),
    "th_shell": dict(final="TrooperHelmet", tex="src_armor_shell.jpg", scale=3.4, rough=(0.80, 0.55), lum_range=(0.03, 0.35), bump=0.9, bump_dist=0.004,
                     tint=(0.55, 0.57, 0.47),
                     wear=dict(color=(0.30, 0.30, 0.27), amount=0.85, rough=0.45, radius=0.004, lo=0.90),
                     blood=dict(amount=0.65, lo=0.58, scale=7.0, rough=0.35), grime=dict(amount=0.45, color=(0.09, 0.08, 0.06), scale=4.0)),
    "th_rubber": dict(final="TrooperHelmet", tex="src_armor_shell.jpg", scale=6.0, rough=(0.94, 0.75), lum_range=(0.03, 0.30), tint=(0.26, 0.26, 0.25),
                      bump=0.5, bump_dist=0.002),
    "th_steel": dict(final="TrooperHelmet", **_GSTEEL),
    "th_strap": dict(final="TrooperHelmet", **_WEB),
    "tv_fabric": dict(final="TrooperVest", tex="src_armor_fabric.jpg", scale=5.0, rough=(0.98, 0.84), bump=1.1, bump_dist=0.005, tint=(0.55, 0.50, 0.40),
                      blood=dict(amount=0.75, lo=0.55, rough=0.55), grime=dict(amount=0.55, color=(0.08, 0.065, 0.05), scale=4.0)),
    "tv_plate": dict(final="TrooperVest", tex="src_chest_plate.jpg", proj=True, crop=(0.07, 0.08, 0.93, 0.92), rough=(0.70, 0.40), lum_range=(0.03, 0.40),
                     tint=(0.78, 0.78, 0.76), bump=0.9, bump_dist=0.006,
                     wear=dict(color=(0.55, 0.53, 0.50), amount=0.85, rough=0.55, radius=0.004, lo=0.90),
                     blood=dict(amount=0.6, lo=0.60, scale=8.0)),
    "tv_steel": dict(final="TrooperVest", **_GSTEEL),
    # ---- banshee screamer
    "bh_hair": dict(final="BansheeHair", tex="gen/src_wet_hair.jpg", scale=6.5, hsv=(0.5, 0.75, 0.70), tint=(0.62, 0.56, 0.52), rough=(0.62, 0.30),
                    lum_range=(0.04, 0.35), bump=1.4, bump_dist=0.002,
                    blood=dict(amount=0.55, lo=0.58, scale=9.0, rough=0.25, color=(0.07, 0.006, 0.005)),
                    grime=dict(amount=0.40, color=(0.045, 0.035, 0.028), scale=6.0, rough=0.45),
                    prox=dict(color=(0.030, 0.022, 0.018), rough=0.55, lo=0.35, hi=0.95, breakup=0.4)),
    "bh_dress": dict(final="BansheeDress", tex="src_canvas.jpg", scale=6.0, hsv=(0.5, 0.30, 0.92), tint=(0.50, 0.53, 0.47), rough=(0.97, 0.84),
                     bump=0.9, bump_dist=0.004,
                     blood=dict(amount=0.92, lo=0.50, scale=5.0, rough=0.50, color=(0.075, 0.006, 0.005)),
                     grime=dict(amount=0.70, color=(0.11, 0.10, 0.07), scale=3.6, rough=0.95),
                     prox=dict(color=(0.090, 0.025, 0.018), rough=0.62, lo=0.30, hi=0.90, breakup=0.55)),
    "bh_flesh": dict(final="BansheeDress", tex="src_infected_flesh.jpg", scale=4.0, rough=(0.45, 0.22), bump=1.8, bump_dist=0.006,
                     hsv=(0.5, 1.15, 0.72), tint=(0.62, 0.14, 0.11),
                     veins=dict(scale=11.0, width=0.03, amount=0.55, color=(0.04, 0.006, 0.012), warp=0.12),
                     blood=dict(amount=0.85, lo=0.48, scale=10.0, rough=0.22, color=(0.10, 0.006, 0.004)),
                     prox=dict(color=(0.20, 0.17, 0.165), rough=0.75, lo=0.30, hi=0.95, breakup=0.45)),
    "bh_tooth": dict(final="BansheeDress", tex="gen/src_bone.jpg", scale=9.0, rough=(0.55, 0.32), hsv=(0.5, 0.6, 0.95), tint=(0.86, 0.80, 0.66),
                     bump=0.6, bump_dist=0.002, blood=dict(amount=0.6, lo=0.52, scale=18.0, rough=0.25)),
    # ---- ravager
    "rv_bone": dict(final="RavagerBoneA", **dict(_BONE, tint=(0.62, 0.56, 0.48))),
    "rv_horn": dict(final="RavagerBoneA", tex="gen/src_bone.jpg", scale=5.0, hsv=(0.5, 0.45, 0.45), tint=(0.36, 0.28, 0.22), rough=(0.70, 0.36),
                    lum_range=(0.2, 0.85), bump=1.6, bump_dist=0.004,
                    wear=dict(color=(0.55, 0.48, 0.38), amount=0.75, rough=0.35, radius=0.004, lo=0.88),
                    blood=dict(amount=0.65, lo=0.56, scale=7.0, rough=0.25)),
    "rv_tooth": dict(final="RavagerBoneA", tex="gen/src_bone.jpg", scale=9.0, rough=(0.58, 0.30), hsv=(0.5, 0.7, 0.95), tint=(0.84, 0.77, 0.62),
                     bump=0.7, bump_dist=0.002, blood=dict(amount=0.8, lo=0.50, scale=16.0, rough=0.22, color=(0.08, 0.005, 0.004))),
    "rv_plate": dict(final="RavagerBoneB", **dict(_BONE, tint=(0.30, 0.26, 0.22), scale=2.6, hsv=(0.5, 0.55, 0.62))),
    "rv_blade": dict(final="RavagerBoneB", tex="gen/src_bone.jpg", scale=4.0, hsv=(0.5, 0.65, 0.80), tint=(0.70, 0.64, 0.54), rough=(0.66, 0.32),
                     lum_range=(0.2, 0.85), bump=1.2, bump_dist=0.003,
                     wear=dict(color=(0.86, 0.82, 0.72), amount=0.85, rough=0.25, radius=0.004, lo=0.86),
                     blood=dict(amount=0.9, lo=0.50, scale=6.0, rough=0.22, color=(0.075, 0.005, 0.004))),
    "rv_spike": dict(final="RavagerBoneB", tex="gen/src_bone.jpg", scale=5.0, hsv=(0.5, 0.45, 0.50), tint=(0.40, 0.32, 0.25), rough=(0.70, 0.38),
                     lum_range=(0.2, 0.85), bump=1.3, bump_dist=0.004, wear=dict(color=(0.62, 0.56, 0.45), amount=0.8, rough=0.35, radius=0.004, lo=0.88),
                     blood=dict(amount=0.6, lo=0.56, scale=8.0)),
    "rv_flesh": dict(final="RavagerFlesh", tex="src_infected_flesh.jpg", scale=3.0, rough=(0.62, 0.32), bump=1.6, bump_dist=0.007,
                     hsv=(0.5, 0.95, 0.50), tint=(0.36, 0.15, 0.13),
                     veins=dict(scale=10.0, width=0.03, amount=0.6, color=(0.05, 0.008, 0.015), warp=0.14),
                     blood=dict(amount=0.8, lo=0.50, scale=8.0, rough=0.25),
                     prox=dict(color=SKIN_EDGE, rough=0.75, lo=0.35, hi=0.95, breakup=0.5)),
    # ---- hellhound
    "d_fur": dict(final="HoundFur", tex="gen/src_mangy_fur.jpg", scale=3.4, rough=(0.95, 0.72), lum_range=(0.03, 0.45), bump=1.5, bump_dist=0.003,
                  hsv=(0.5, 0.85, 0.92),
                  blood=dict(amount=0.80, lo=0.56, scale=5.0, rough=0.35, color=(0.065, 0.006, 0.004)),
                  grime=dict(amount=0.40, color=(0.05, 0.04, 0.035), scale=3.0, rough=0.95),
                  prox=dict(tex="src_infected_flesh.jpg", scale=3.5, hsv=(0.5, 1.0, 0.62), tint=(0.50, 0.24, 0.22), rough=0.45, lo=0.25, hi=0.80, breakup=0.55)),
    "d_tuft": dict(final="HoundFur", tex="gen/src_mangy_fur.jpg", scale=6.0, rough=(0.95, 0.80), lum_range=(0.03, 0.45), bump=1.0, bump_dist=0.002,
                   hsv=(0.5, 0.7, 0.75)),
    "d_wound": dict(final="HoundFur", tex="src_infected_flesh.jpg", scale=3.2, rough=(0.42, 0.20), bump=1.8, bump_dist=0.007, hsv=(0.5, 1.15, 0.70),
                    tint=(0.60, 0.13, 0.10), veins=dict(scale=11.0, width=0.03, amount=0.55, color=(0.04, 0.006, 0.012), warp=0.12),
                    blood=dict(amount=0.85, lo=0.48, scale=9.0, rough=0.20, color=(0.10, 0.006, 0.004))),
    "d_bone": dict(final="HoundBone", **dict(_BONE, tint=(0.62, 0.55, 0.44), scale=4.0)),
    "d_tooth": dict(final="HoundBone", tex="gen/src_bone.jpg", scale=10.0, rough=(0.50, 0.28), hsv=(0.5, 0.6, 1.0), tint=(0.90, 0.84, 0.70),
                    bump=0.6, bump_dist=0.002, blood=dict(amount=0.75, lo=0.50, scale=20.0, rough=0.22, color=(0.09, 0.005, 0.004))),
    "d_claw": dict(final="HoundBone", tex="src_leather.jpg", scale=10.0, rough=(0.60, 0.35), tint=(0.10, 0.09, 0.085), bump=0.6, bump_dist=0.002,
                   wear=dict(color=(0.30, 0.27, 0.24), amount=0.6, rough=0.4, radius=0.002)),
    "d_gum": dict(final="HoundWet", tex="src_infected_flesh.jpg", scale=5.0, rough=(0.32, 0.14), bump=1.2, bump_dist=0.003, hsv=(0.5, 1.2, 0.75),
                  tint=(0.66, 0.18, 0.17), blood=dict(amount=0.8, lo=0.48, scale=14.0, rough=0.12, color=(0.12, 0.006, 0.004))),
    "d_nose": dict(final="HoundWet", tex="src_leather.jpg", scale=14.0, rough=(0.45, 0.22), tint=(0.07, 0.06, 0.06), bump=1.4, bump_dist=0.002),
    "d_eye": dict(final="HoundWet", tex="src_bile_sac.jpg", scale=8.0, hsv=(0.5, 0.0, 1.7), tint=(1.0, 0.34, 0.05), rough=(0.18, 0.06), bump=0.2,
                  bump_dist=0.001),
})


# =========================================================================== shared geometry helpers
def nearest_index(pts, fn):
    return min(range(len(pts)), key=lambda i: fn(pts[i]))


def bvh_of(body, prefix=None, ymin=None):
    verts, polys = [], []
    for o in body.objects:
        if prefix and not o.name.startswith(prefix):
            continue
        base = len(verts)
        verts += [v.co.copy() for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def tapered_tube(pts, r_fn, sides=8, up=(0, 1, 0), squash=(1.0, 1.0), tip=True, ridge=None):
    """Tube along pts with radius r_fn(t) (t 0..1), elliptical section, optional pointed tip cap."""
    pts = [V(p) for p in pts]
    n = len(pts)
    verts, faces = [], []
    u_prev = V(up)
    for i, p in enumerate(pts):
        t = i / (n - 1)
        tan = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        tt, u, w = K.frame_from(tan, u_prev)
        u_prev = u
        r = r_fn(t) * (ridge(t) if ridge else 1.0)
        for k in range(sides):
            a = 2 * math.pi * k / sides
            verts.append(p + (u * (math.cos(a) * squash[1]) + w * (math.sin(a) * squash[0])) * r)
    for i in range(n - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(sides - 1, -1, -1)))
    if tip:
        tip_i = len(verts)
        verts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * r_fn(1.0) * 1.5)
        for k in range(sides):
            faces.append(((n - 1) * sides + k, (n - 1) * sides + (k + 1) % sides, tip_i))
    else:
        faces.append(tuple((n - 1) * sides + k for k in range(sides)))
    return verts, faces


def cone_spike(base, direction, length, r0, bend=None, sides=8, segs=8, ridge=0.0):
    d = V(direction).normalized()
    bend = V(bend) if bend is not None else V((0, 0, 0))
    pts = [V(base) + d * (length * t) + bend * (length * t * t) for t in K.linspace(0, 1, segs)]
    rf = lambda t: r0 * (1.0 - t) ** 1.15 + 0.0008
    rg = (lambda t: 1.0 + ridge * max(0.0, math.sin(t * 34.0))) if ridge else None
    return tapered_tube(pts, rf, sides, up=d.orthogonal(), ridge=rg)


def box(center, ax, ay, az, hx, hy, hz):
    """Oriented box (ax, ay, az unit axes) -> verts, faces."""
    c = V(center)
    vs = []
    for (sx, sy, sz) in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
        vs.append(c + V(ax) * (sx * hx) + V(ay) * (sy * hy) + V(az) * (sz * hz))
    return vs, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def bevel_obj(name, vf, mat, width=0.003, segments=2, sharp=40):
    ob = K.new_obj(name, vf[0], vf[1], mat)
    K.fix_normals(ob)
    K.mod(ob, 'BEVEL', width=width, segments=segments)
    K.shade(ob, sharp)
    return ob


def obj_from_buf(buf, name, mat, sharp=40):
    return buf.obj(name, mat, sharp)


def front_panel(body, name, mat, hw_fn, y0, y1, sign=1.0, kx=1.6, clear=0.016, ny=15, nx=13, zmax=0.45, thick=0.008, bevel=0.0025, corner=6.0,
                zbias=0.0, proj=True):
    """Curved panel in front of (sign=+1) or behind (-1) the torso that clears every body hit in its footprint."""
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
    req = [r + clear for r in K.smooth_list(req, 3)]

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
    ob = K.new_obj(name, gv, gf, mat, proj=pr if proj else None)
    K.fix_normals(ob, toward_dir=Z * sign)
    K.plate(ob, thick, bevel=bevel, offset=1.0, sharp=45)
    return ob, fn


def loop_strap(body, c, e1, e2, n, width, thick, R=0.45, rmax=0.30, clearance=0.003, lift=None, smooth=3):
    pts, nr, an = K.arc_path(body, c, e1, e2, 0, 0, n, R=R, clearance=clearance, smooth=smooth, closed=True, rmax=rmax, lift=lift)
    return K.strap(pts, nr, width, thick, closed=True), pts, nr, an


def torso_cloth(body, name, mat, cx, cz, y_lo_fn, y_hi_fn, a0, a1, na=64, nv=20, clear=0.006, slack=0.006, rmax=0.30,
                holes=0.0, seed=1, thick=0.0026, flutter=0.004, flare=None):
    """Cloth wrapped round the torso (vertical axis through (cx, cz)); angle 0 faces +Z, +pi/2 is the character's left.
    flare(y, a) adds extra radius (skirts)."""
    closed = abs((a1 - a0) - 2 * math.pi) < 1e-6
    angs = [a0 + (a1 - a0) * i / (na if closed else na - 1) for i in range(na)]
    ylo = min(y_lo_fn(a) for a in angs)
    yhi = max(y_hi_fn(a) for a in angs)
    ys = K.linspace(ylo - 0.01, yhi + 0.01, 30)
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
            extra = flare(y, a) if flare else 0.0
            verts.append(V((cx, y, cz)) + d * (rad(y, i) + clear + loose + fold + extra))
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
    ob = K.new_obj(name, verts, faces, mat)
    K.fix_normals(ob, away_from=V((cx, (ylo + yhi) * 0.5, cz)))
    K.mod(ob, 'SOLIDIFY', thickness=thick, offset=1.0, use_even_offset=True)
    K.shade(ob, 60)
    return ob, rad, angs


def cloth_strip(top, down, side, length, width, mat, thick=0.0022, curl=0.012, seg=8, seed=0):
    rnd = random.Random(seed)
    down, side = V(down).normalized(), V(side).normalized()
    out = side.cross(down).normalized()
    verts, faces = [], []
    for i in range(seg):
        t = i / (seg - 1)
        p = V(top) + down * (length * t) + out * (curl * t * t) + side * (0.006 * math.sin(t * 5.0 + seed))
        ww = width * (1.0 - 0.8 * t) * (1.0 + 0.25 * math.sin(i * 2.1 + seed)) * rnd.uniform(0.9, 1.1)
        verts.append(p - side * ww * 0.5)
        verts.append(p + side * ww * 0.5)
    for i in range(seg - 1):
        faces.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
    ob = K.new_obj("strip", verts, faces, mat)
    K.fix_normals(ob, toward_dir=out)
    K.mod(ob, 'SOLIDIFY', thickness=thick, offset=1.0)
    K.shade(ob, 60)
    return ob


def text_mesh(text, size, extrude=0.0005, spacing=1.12):
    """Blender font text -> (verts, faces) in a local plane: x right, y up, z out of the face."""
    cu = bpy.data.curves.new("txt_" + text, 'FONT')
    cu.body = text
    cu.size = size
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.extrude = extrude
    cu.space_character = spacing
    try:
        cu.offset_x = 0.0
    except Exception:
        pass
    ob = bpy.data.objects.new("txt_" + text, cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    verts = [v.co.copy() for v in me.vertices]
    faces = [tuple(p.vertices) for p in me.polygons]
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return verts, faces


class PointField:
    """sdist() stand-in for K.set_prox when there is no reference body: distance to the nearest sphere surface."""
    def __init__(self, spheres):
        self.spheres = [(V(c), r) for c, r in spheres]

    def sdist(self, p):
        p = V(p)
        return min(((p - c).length - r) for c, r in self.spheres) if self.spheres else 9.0


# =========================================================================== RIOT-SHIELD TROOPER (tactical)
SHIELD_W, SHIELD_H, SHIELD_T, SHIELD_R = 0.56, 0.96, 0.016, 1.05


def kit_shield(body):
    parts = []
    el, wr = body.bone("LeftForeArm"), body.bone("LeftHand")
    Lf = (wr - el).length
    f = (wr - el).normalized()
    beta = math.atan2(f.z, f.x)
    # shield frame in REST space: u = attacker's right, w = outward (front) normal.  zombie_ai.gd rotates the forearm
    # by (PI + beta) about the character's up axis for the guard pose, which maps u -> +X and w -> +Z (facing forward).
    u = V((-math.cos(beta), 0.0, -math.sin(beta)))
    w = V((math.sin(beta), 0.0, -math.cos(beta)))
    v = Y
    print(f"[shield] forearm beta={beta:.4f} rad (guard yaw = PI + beta)")
    # forearm radius (max over the section) so the arm strap wraps it without clipping
    mid = el + f * (Lf * 0.5)
    a_, uu, ww = K.frame_from(f, Y)
    angs = [2 * math.pi * i / 24 for i in range(24)]
    rads = K.fill_none(K.polar_radii(body, mid, uu, ww, angs, R=0.25, rmax=0.13), True, 0.05)
    r_arm = max(rads)
    back_off = r_arm + 0.058   # stand-off keeps the plate clear of the plate carrier in the guard pose
    C = el + f * (Lf * 0.52) + w * back_off + Y * 0.07       # centre of the BACK surface of the shield
    W, H, T, R = SHIELD_W, SHIELD_H, SHIELD_T, SHIELD_R

    def surf(s, t, depth=0.0):
        """s: arc length across (+ = attacker's right), t: height, depth: outward from the back surface."""
        ang = s / R
        nrm = (w * math.cos(ang) + u * math.sin(ang)).normalized()
        base = C + u * (R * math.sin(ang)) + w * (R * math.cos(ang) - R) + v * t
        return base + nrm * depth, nrm

    win = (-0.155, 0.155, H * 0.5 - 0.215, H * 0.5 - 0.085)   # viewport window (s0, s1, t0, t1)

    def fn(p, q):
        p_, q_ = K.squircle(p, q, 7.0)
        return p_ * W * 0.5, q_ * H * 0.5

    nu, nv = 30, 50
    gv, gf, gst = [], [], []
    for j in range(nv):
        for i in range(nu):
            s, t = fn(-1 + 2 * i / (nu - 1), -1 + 2 * j / (nv - 1))
            gst.append((s, t))
            gv.append(surf(s, t)[0])
    for j in range(nv - 1):
        for i in range(nu - 1):
            a = j * nu + i
            quad = (a, a + 1, a + 1 + nu, a + nu)
            cs = sum(gst[k][0] for k in quad) / 4.0
            ct = sum(gst[k][1] for k in quad) / 4.0
            if win[0] < cs < win[1] and win[2] < ct < win[3]:
                continue
            gf.append(quad)
    panel = K.new_obj("panel", gv, gf, "sh_body")
    K.fix_normals(panel, toward_dir=w)
    K.plate(panel, T, bevel=0.0025, offset=1.0, sharp=40)

    steel, rub, lead, strap = K.Buf(), K.Buf(), K.Buf(), K.Buf()
    mid_d = T * 0.5
    # rubber edge guard right round the perimeter
    perim = []
    for k in range(120):
        th = 2 * math.pi * k / 120
        s, t = K.squircle(math.cos(th), math.sin(th), 7.0)
        perim.append(surf(s * W * 0.5, t * H * 0.5, mid_d)[0])
    rub.add(K.tube(perim, T * 0.5 + 0.0035, 8, closed=True))
    # bolted steel U-channels reinforcing the top and bottom edges
    chan_prof = [(-T * 0.5 - 0.004, -0.040), (-T * 0.5 - 0.004, 0.006), (T * 0.5 + 0.004, 0.006), (T * 0.5 + 0.004, -0.040),
                 (T * 0.5 + 0.0005, -0.040), (T * 0.5 + 0.0005, 0.0), (-T * 0.5 - 0.0005, 0.0), (-T * 0.5 - 0.0005, -0.040)]
    for sgn in (1.0, -1.0):
        tt = sgn * (H * 0.5 - 0.004)
        ss = K.linspace(-W * 0.5 + 0.045, W * 0.5 - 0.045, 26)
        pts = [surf(s, tt, mid_d)[0] for s in ss]
        nrm = [Y * sgn] * len(pts)
        steel.add(K.sweep(pts, nrm, [(x, y) for (x, y) in chan_prof], closed=False))
        for s in K.linspace(-W * 0.5 + 0.07, W * 0.5 - 0.07, 6):
            p, n_ = surf(s, sgn * (H * 0.5 - 0.022), T + 0.004)
            steel.add(K.dome(p, n_, 0.0062, 0.0036, hex_head=True))
            p, n_ = surf(s, sgn * (H * 0.5 - 0.022), -0.004)
            steel.add(K.dome(p, -n_, 0.0058, 0.0030, seg=8, rings=1))
    # steel viewport frame + bolts
    fr = []
    s0, s1, t0, t1 = win
    m = 0.012
    for (sa, ta, sb, tb) in ((s0 - m, t0 - m, s1 + m, t0 - m), (s1 + m, t0 - m, s1 + m, t1 + m), (s1 + m, t1 + m, s0 - m, t1 + m), (s0 - m, t1 + m, s0 - m, t0 - m)):
        for k in range(10):
            q = k / 10.0
            fr.append(surf(lerp(sa, sb, q), lerp(ta, tb, q), T + 0.0005)[0])
    fn_ = [surf(0, 0)[1]] * len(fr)
    steel.add(K.strap(fr, [w] * len(fr), 0.020, 0.004, closed=True))
    for (s, t) in ((s0 - m, t0 - m), (s1 + m, t0 - m), (s1 + m, t1 + m), (s0 - m, t1 + m), (0.0, t0 - m), (0.0, t1 + m)):
        p, n_ = surf(s, t, T + 0.0045)
        steel.add(K.dome(p, n_, 0.0050, 0.0030, hex_head=True))
    # ballistic viewport pane (own material)
    gv2, gf2, pr2 = K.grid(lambda a, b: surf(lerp(s0 - 0.006, s1 + 0.006, a), lerp(t0 - 0.006, t1 + 0.006, b), T * 0.30)[0],
                          K.linspace(0, 1, 9), K.linspace(0, 1, 5))
    pane = K.new_obj("pane", gv2, gf2, "sh_glass", proj=pr2)
    K.fix_normals(pane, toward_dir=w)
    K.plate(pane, T * 0.42, bevel=0.0008, offset=1.0, sharp=50, segments=1)
    # flattened lead splatters from rounds that hit the face
    rnd = random.Random(17)
    hits = [(-0.14, 0.12), (0.09, 0.02), (0.18, -0.16), (-0.05, -0.27), (0.21, 0.24), (-0.20, -0.06), (0.02, -0.38), (-0.11, 0.33), (0.13, -0.31)]
    for (s, t) in hits:
        p, n_ = surf(s, t, T + 0.0004)
        rr = rnd.uniform(0.008, 0.014)
        t1v = n_.orthogonal().normalized()
        t2v = n_.cross(t1v)
        vs = [p + n_ * 0.0018]
        nseg = 14
        for k in range(nseg):
            a = 2 * math.pi * k / nseg
            spike = rr * (1.0 + 0.55 * max(0.0, math.sin(a * 5.0 + rnd.uniform(0, 6))) + rnd.uniform(-0.15, 0.2))
            vs.append(p + (t1v * math.cos(a) + t2v * math.sin(a)) * spike + n_ * 0.0005)
        fs = [(0, 1 + k, 1 + (k + 1) % nseg) for k in range(nseg)]
        lead.add((vs, fs))
    # back: padded arm strap round the forearm, foam cuff pad and the vertical grip handle
    for t_along in (0.30, 0.62):
        cpt = el + f * (Lf * t_along)
        rr = K.fill_none(K.polar_radii(body, cpt, uu, ww, angs, R=0.25, rmax=0.13), True, 0.05)
        ring = [cpt + (uu * math.cos(a) + ww * math.sin(a)) * (rr[i] + 0.006) for i, a in enumerate(angs)]
        rn = [(uu * math.cos(a) + ww * math.sin(a)) for a in angs]
        strap.add(K.strap(K.smooth_list(ring, 1, True) if False else ring, rn, 0.042, 0.0045, closed=True))
        # bracket from the strap to the shield back
        # bracket spans from the outside of the strap ring to the shield back (no gap, no floating)
        ring_out = max(rr) + 0.006 + 0.0045
        half_d = (back_off - ring_out) * 0.5 + 0.003
        bv, bf = box(cpt + w * ((back_off + ring_out) * 0.5), u, Y, w, 0.030, 0.024, half_d)
        steel.add((bv, bf))
    # foam forearm cuff: fills the stand-off between the shield back and the forearm
    pad_back = back_off
    pad_front = r_arm + 0.004
    pad_c = el + f * (Lf * 0.46) + w * ((pad_back + pad_front) * 0.5)
    pv, pf = box(pad_c, f, Y, w, Lf * 0.36, 0.040, (pad_back - pad_front) * 0.5)
    pad = bevel_obj("pad", (pv, pf), "sh_strap", width=0.008, segments=3, sharp=60)
    grip_c = wr + f * 0.075 + w * (back_off - 0.034)
    steel.add(K.tube([grip_c - Y * 0.068, grip_c + Y * 0.068], 0.0145, 12))
    for sgn in (1.0, -1.0):
        a0 = grip_c + Y * (0.062 * sgn)
        steel.add(K.tube([a0, a0 + w * 0.036], 0.0085, 10))
    # POLICE / SWU stencil (thin raised paint layer that follows the curved face)
    paint = K.Buf()
    for (txt, size, t_c) in (("POLICE", 0.092, 0.115), ("SWU", 0.070, -0.035)):
        tv, tf = text_mesh(txt, size)
        mapped = []
        for p in tv:
            pos, n_ = surf(p.x, t_c + p.y, T + 0.0003 + p.z)
            mapped.append(pos)
        paint.add((mapped, tf))
    shield = K.join([panel, pane, rub.obj("s_rub", "sh_rubber", 50), steel.obj("s_steel", "sh_steel", 40), lead.obj("s_lead", "sh_lead", 60),
                     strap.obj("s_strap", "sh_strap", 50), pad, paint.obj("s_paint", "sh_paint", 70)], "LeftForeArm__RiotShield")
    parts.append(("LeftForeArm__RiotShield", shield))

    # ------------------------------------------------------------------ ballistic high-cut helmet
    hb = bvh_of(body, "REF_LeePerry")
    hc = V((0.004, 0.748, 0.006))
    e_ax = (1.0, 1.04, 1.12)
    k_need = 0.0
    for el_deg in K.linspace(22, 88, 12):
        for az_deg in K.linspace(-180, 180, 37):
            ea, aa = RAD(el_deg), RAD(az_deg)
            d = V((math.cos(ea) * math.sin(aa), math.sin(ea), math.cos(ea) * math.cos(aa)))
            hit = hb.ray_cast(hc + d * 0.5, -d, 0.5)[0]
            if hit is None:
                continue
            r = (hit - hc).length
            e = 1.0 / math.sqrt((d.x / e_ax[0]) ** 2 + (d.y / e_ax[1]) ** 2 + (d.z / e_ax[2]) ** 2)
            k_need = max(k_need, r / e)
    k_need += 0.011
    ax, ay, az = k_need * e_ax[0], k_need * e_ax[1], k_need * e_ax[2]
    print(f"[shield] helmet shell radii {ax:.3f} {ay:.3f} {az:.3f}")

    def rim_y(th):
        a = abs(math.atan2(math.sin(th), math.cos(th)))
        keys = [(0.0, 0.808), (RAD(45), 0.800), (RAD(70), 0.782), (RAD(98), 0.772), (RAD(125), 0.722), (math.pi, 0.700)]
        for (a0, y0), (a1, y1) in zip(keys, keys[1:]):
            if a <= a1:
                return lerp(y0, y1, smoothstep(a0, a1, a))
        return keys[-1][1]

    def hpt(th, phi, grow=0.0):
        return hc + V(((ax + grow) * math.sin(phi) * math.sin(th), (ay + grow) * math.cos(phi), (az + grow) * math.sin(phi) * math.cos(th)))

    def phi_rim(th):
        return math.acos(max(-0.95, min(0.95, (rim_y(th) - hc.y) / ay)))

    nth = 56
    ths = [2 * math.pi * i / nth for i in range(nth)]
    hv, hf, _ = K.grid(lambda th, s: hpt(th, s * phi_rim(th)), ths, K.linspace(0.06, 1.0, 16), close_u=True)
    pole = len(hv)
    hv.append(hc + V((0, ay, 0)))
    hf += [(pole, (i + 1) % nth, i) for i in range(nth)]
    helmet = K.new_obj("helmet", hv, hf, "th_shell")
    K.fix_normals(helmet, away_from=hc)
    K.plate(helmet, 0.009, bevel=0.0025, offset=1.0, sharp=45)
    hs, hr, hw_, hm = K.Buf(), K.Buf(), K.Buf(), K.Buf()
    rim = [hpt(2 * math.pi * i / 112, phi_rim(2 * math.pi * i / 112), 0.004) for i in range(112)]
    hr.add(K.tube(rim, 0.0062, 7, closed=True))
    # ARC side rails with bolts, NVG shroud on the brow
    for sgn in (1.0, -1.0):
        tlist = K.linspace(RAD(52), RAD(128), 24)
        pts = []
        for t in tlist:
            th = t * sgn
            ph = phi_rim(th) - 0.17
            pts.append(hpt(th, ph, 0.009))
        nrm = [(p - hc).normalized() for p in pts]
        hs.add(K.strap(pts, nrm, 0.020, 0.0055))
        for i in (3, 12, 20):
            hs.add(K.dome(pts[i] + nrm[i] * 0.0055, nrm[i], 0.0052, 0.0032, hex_head=True))
    sh_pts = [hpt(t, phi_rim(0.0) - 0.22, 0.009) for t in K.linspace(RAD(-17), RAD(17), 9)]
    sh_n = [(p - hc).normalized() for p in sh_pts]
    hs.add(K.strap(sh_pts, sh_n, 0.036, 0.0065))
    cb = sh_pts[4] + sh_n[4] * 0.012
    bv, bf = box(cb, X, sh_n[4].cross(X).normalized(), sh_n[4], 0.016, 0.011, 0.007)
    hs.add((bv, bf))
    for i in (1, 7):
        hs.add(K.dome(sh_pts[i] + sh_n[i] * 0.0065, sh_n[i], 0.0045, 0.0028, hex_head=True))
    # velcro crown patch
    pv, pf, _ = K.grid(lambda a, b: hpt(a, b, 0.0105), K.linspace(RAD(-28), RAD(28), 7), K.linspace(0.18, 0.55, 5))
    patch = K.new_obj("velcro", pv, pf, "th_strap")
    K.fix_normals(patch, away_from=hc)
    K.plate(patch, 0.0025, bevel=0.0008, offset=1.0, sharp=50, segments=1)
    # 4-point chin harness: helmet rail -> down the cheek -> under the chin
    c4 = V((0.004, 0.690, 0.040))
    e2c = V((0.0, -0.94, 0.34)).normalized()
    pL = hpt(RAD(74), phi_rim(RAD(74)), 0.0)
    pR = hpt(RAD(-74), phi_rim(RAD(-74)), 0.0)
    aL, aR = K.ang(c4, X, e2c, pL), K.ang(c4, X, e2c, pR)
    if aR > aL:
        aR -= 2 * math.pi
    cpts, cn, cang = K.arc_path(body, c4, X, e2c, aL, aR, 44, R=0.22, clearance=0.0035, smooth=3, rmax=0.20)
    hw_.add(K.strap(cpts, cn, 0.018, 0.0032))
    ib = len(cpts) // 2 + 5
    hm.add_all(K.buckle(cpts[ib] + cn[ib] * 0.0032, cn[ib], cpts[ib + 1] - cpts[ib - 1], w=0.026, h=0.020, bar=0.0034, lift=0.0015))
    cup_i = len(cpts) // 2
    cv_, cf_ = box(cpts[cup_i] + cn[cup_i] * 0.006, X, cn[cup_i].cross(X).normalized(), cn[cup_i], 0.030, 0.020, 0.004)
    hw_.add((cv_, cf_))
    for sgn in (1.0, -1.0):
        top = hpt(RAD(118) * sgn, phi_rim(RAD(118) * sgn), 0.0)
        j = nearest_index(cpts, lambda p: abs(p.x - sgn * 0.075) + abs(p.y - 0.640))
        low = cpts[j]
        path = [top.lerp(low, t) for t in K.linspace(0, 1, 10)]
        nrm = [V((p.x - hc.x, 0.0, p.z - hc.z)).normalized() for p in path]
        path = K.drape(body, path, nrm, clearance=0.004, iters=3, reach=0.10)
        hw_.add(K.strap(path, nrm, 0.016, 0.0030))
    helm = K.join([helmet, patch, hr.obj("h_rub", "th_rubber", 50), hs.obj("h_rails", "th_steel", 40), hw_.obj("h_strap", "th_strap", 50),
                   hm.obj("h_buckle", "th_steel", 40)], "Head__BallisticHelmet")
    parts.append(("Head__BallisticHelmet", helm))

    # ------------------------------------------------------------------ plate carrier
    def carrier(sign):
        yc, hh = (0.322, 0.165) if sign > 0 else (0.338, 0.152)
        hwf = (lambda q: lerp(0.168, 0.128, smoothstep(0.30, 1.0, q))) if sign > 0 else (lambda q: lerp(0.158, 0.130, smoothstep(0.4, 1.0, q)))
        bag, bag_fn = front_panel(body, "carrier", "tv_fabric", lambda q: hwf(q) * 1.10, yc - hh * 1.07, yc + hh * 1.07, sign=sign,
                                  kx=1.45 if sign > 0 else 1.10, clear=0.014, ny=15, nx=13, thick=0.034, bevel=0.006, corner=6.0, proj=False)
        plt, plt_fn = front_panel(body, "plate", "tv_plate", hwf, yc - hh, yc + hh, sign=sign, kx=1.45 if sign > 0 else 1.10, clear=0.050,
                                  ny=13, nx=13, thick=0.010, bevel=0.0028, corner=6.0)
        bolts, web = K.Buf(), K.Buf()
        for (uu_, vv_) in ((-0.80, 0.82), (0.80, 0.82), (-0.84, 0.0), (0.84, 0.0)):
            bolts.add(K.dome(plt_fn(uu_, vv_) + Z * (sign * 0.0105), Z * sign, 0.0060, 0.0034, hex_head=True))
        for sx in (1, -1):
            x = 0.108 * sx
            c = V((x, 0.36, 0.02))
            edge = bag_fn(0.78 * sx, 0.98) + Z * (sign * 0.030)
            a_e = K.ang(c, Z, Y, edge)
            a0, a1 = (a_e - 0.08, RAD(92)) if sign > 0 else (RAD(88), a_e + 0.08)
            pts, nr, _ = K.arc_path(body, c, Z, Y, a0, a1, 22, R=0.28, clearance=0.004, smooth=5, rmax=0.28)
            web.add(K.strap(pts, nr, 0.050, 0.0055))
            i = 8 if sign > 0 else 13
            bolts.add_all(K.buckle(pts[i] + nr[i] * 0.0055, nr[i], pts[i + 1] - pts[i - 1], w=0.060, h=0.030, bar=0.0050, lift=0.002))
        obs = [bag, plt, bolts.obj("cb", "tv_steel", 40), web.obj("cw", "tv_fabric", 50)]
        if sign > 0:
            # three rifle-mag pouches with flaps + an admin pouch up top
            pch = K.Buf()
            for k, uu_ in enumerate((-0.50, 0.0, 0.50)):
                base = bag_fn(uu_, -0.42) + Z * 0.034
                obs.append(bevel_obj("pouch", box(base + Z * 0.017 + Y * 0.012, X, Y, Z, 0.032, 0.066, 0.017), "tv_fabric", 0.005, 3, 50))
                obs.append(bevel_obj("flap", box(base + Z * 0.035 + Y * 0.064, X, Y, Z, 0.034, 0.022, 0.004), "tv_fabric", 0.003, 2, 50))
                pch.add(K.dome(base + Z * 0.040 + Y * 0.056, Z, 0.0050, 0.0024, seg=8, rings=1))
            base = bag_fn(0.0, 0.20) + Z * 0.034
            obs.append(bevel_obj("admin", box(base + Z * 0.012, X, Y, Z, 0.085, 0.040, 0.012), "tv_fabric", 0.005, 2, 50))
            obs.append(pch.obj("snaps", "tv_steel", 40))
        return obs

    front = carrier(1.0)
    back = carrier(-1.0)
    cum, _p, _n, _a = loop_strap(body, V((0.0, 0.205, -0.01)), Z, X, 72, 0.090, 0.008, R=0.55, rmax=0.34, clearance=0.012, smooth=4)
    cum_ob = K.new_obj("cummer", cum[0], cum[1], "tv_fabric")
    K.fix_normals(cum_ob, away_from=V((0.0, 0.205, -0.01)))
    K.shade(cum_ob, 50)
    vest = K.join(front + back + [cum_ob], "Spine2__TacticalPlate")
    parts.append(("Spine2__TacticalPlate", vest))
    return parts


# =========================================================================== BANSHEE SCREAMER (patient)
def kit_screamer(body):
    parts = []
    rnd = random.Random(31)
    hcen = V((0.005, 2.072, 0.018))
    hb = bvh_of(body)

    def head_r(d):
        hit = hb.ray_cast(hcen + d * 0.45, -d, 0.45)[0]
        return (hit - hcen).length if hit is not None else 0.12

    def hairline_y(th):
        a = abs(math.atan2(math.sin(th), math.cos(th)))
        keys = [(0.0, 2.150), (RAD(40), 2.140), (RAD(75), 2.080), (RAD(100), 2.060), (RAD(140), 1.985), (math.pi, 1.955)]
        for (a0, y0), (a1, y1) in zip(keys, keys[1:]):
            if a <= a1:
                return lerp(y0, y1, smoothstep(a0, a1, a))
        return keys[-1][1]

    def scalp(th, phi, lift):
        d = V((math.sin(phi) * math.sin(th), math.cos(phi), math.sin(phi) * math.cos(th)))
        return hcen + d * (head_r(d) + lift), d

    def phi_line(th):
        # polar angle where the scalp reaches the hairline height
        lo, hi = 0.0, math.pi * 0.95
        for _ in range(22):
            m = (lo + hi) * 0.5
            if scalp(th, m, 0.0)[0].y > hairline_y(th):
                lo = m
            else:
                hi = m
        return lo

    # --- scalp cap: matted hair mass hugging the skull
    nth = 48
    ths = [2 * math.pi * i / nth for i in range(nth)]
    plines = [phi_line(t) for t in ths]
    cv, cf = [], []
    nrow = 14
    for j in range(nrow):
        for i, t in enumerate(ths):
            ph = plines[i] * (0.04 + 0.96 * j / (nrow - 1))
            p, d = scalp(t, ph, 0.0075 + 0.0035 * noise.noise(V((math.sin(t) * 3, ph * 3, math.cos(t) * 3))))
            cv.append(p)
    for j in range(nrow - 1):
        for i in range(nth):
            a, b = j * nth + i, j * nth + (i + 1) % nth
            cf.append((a, b, b + nth, a + nth))
    pole = len(cv)
    cv.append(scalp(0.0, 0.0, 0.009)[0])
    cf += [(pole, (i + 1) % nth, i) for i in range(nth)]
    cap = K.new_obj("cap", cv, cf, "bh_hair")
    K.fix_normals(cap, away_from=hcen)
    K.mod(cap, 'SOLIDIFY', thickness=0.004, offset=-1.0)
    K.shade(cap, 70)

    # --- long wet locks: integrated from the scalp, pushed out of the body, falling under gravity, parted on her left
    locks = K.Buf()
    part_th = RAD(18)        # side part a little to her left of centre
    n_locks = 235
    for k in range(n_locks):
        th = rnd.uniform(-math.pi, math.pi)
        i = int(((th % (2 * math.pi)) / (2 * math.pi)) * nth) % nth
        ph = plines[i] * rnd.uniform(0.10, 0.97)
        p, d = scalp(th, ph, 0.010)
        side = 1.0 if math.sin(th - part_th) > 0 else -1.0
        front = math.cos(th) > 0.55
        # tangent down/away from the part
        sd = V((side * math.cos(th), 0.0, -side * math.sin(th)))
        dirv = (sd * 0.55 - Y * 0.55 + d * 0.15)
        dirv = (dirv - d * dirv.dot(d)).normalized()
        long_ = rnd.uniform(0.26, 0.47)
        if front:
            long_ = rnd.uniform(0.24, 0.40)
        width = rnd.uniform(0.011, 0.024)
        pts = [p.copy()]
        L = 0.0
        step = 0.018
        while L < long_ and len(pts) < 34:
            g = -Y * (0.30 + 0.5 * min(1.0, L / 0.12))
            nz = V((noise.noise(V((k * 1.3, L * 8.0, 0.0))), 0.0, noise.noise(V((0.0, L * 8.0, k * 1.7))))) * 0.10
            dirv = (dirv * 0.78 + g + nz).normalized()
            q = pts[-1] + dirv * step
            clear = 0.013 if (front and q.z > 0.05) else 0.009
            loc, nrm, dist = body.near(q)
            if loc is not None:
                sdv = body.sdist(q)
                if sdv < clear:
                    q = loc + nrm.normalized() * clear
                    dirv = (q - pts[-1]).normalized()
            if q.y < 1.745 and abs(q.x) > 0.12 and abs(q.z) < 0.12:
                break        # stop on the shoulders: the hair rides the head bone, so it must not sink into them when she turns
            if q.y < 1.69:
                break
            pts.append(q)
            L += step
        if len(pts) < 4:
            continue
        pts = K.resample(pts, 0.02)
        n_ = len(pts)
        verts, faces = [], []
        sides = 4
        u_prev = d
        for ii, pp in enumerate(pts):
            t = ii / (n_ - 1)
            tan = pts[min(ii + 1, n_ - 1)] - pts[max(ii - 1, 0)]
            tt, uu_, ww_ = K.frame_from(tan, u_prev)
            u_prev = uu_
            wdt = width * (1.0 - 0.80 * t ** 1.3) * (1.0 + 0.2 * math.sin(t * 9.0 + k))
            thk = 0.0050 * (1.0 - 0.65 * t)
            for s in range(sides):
                a = 2 * math.pi * s / sides
                verts.append(pp + uu_ * (math.cos(a) * thk) + ww_ * (math.sin(a) * wdt * 0.5))
        for ii in range(n_ - 1):
            for s in range(sides):
                a = ii * sides + s
                b = ii * sides + (s + 1) % sides
                faces.append((a, b, b + sides, a + sides))
        tip = len(verts)
        verts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.012)
        for s in range(sides):
            faces.append(((n_ - 1) * sides + s, (n_ - 1) * sides + (s + 1) % sides, tip))
        locks.add((verts, faces))
    lock_ob = locks.obj("locks", "bh_hair", 70)
    hair = K.join([cap, lock_ob], "Head__BansheeHair")
    K.set_prox(hair, body, 0.0, 0.03)
    parts.append(("Head__BansheeHair", hair))

    # --- torn jaw: ragged flesh wound along her left jawline and chin, a hanging skin flap, exposed lower teeth
    blobs = []
    jaw_pts = [V((0.075, 1.915, 0.090)), V((0.060, 1.895, 0.125)), V((0.035, 1.880, 0.150)), V((0.008, 1.874, 0.160)), V((-0.020, 1.880, 0.150))]
    for k, jp in enumerate(jaw_pts):
        loc, nrm, _d = body.near(jp)
        n_ = nrm.normalized()
        t1v = n_.orthogonal().normalized()
        blobs.append(dict(c=loc + n_ * 0.004, r=rnd.uniform(0.016, 0.024), frame=(t1v, n_.cross(t1v), n_), scale=(1.4, 1.0, 0.45), lump=0.22, freq=9.0))
    wound = K.blob_union("jawwound", blobs, "bh_flesh", voxel=0.0026, smooth=2, tris=3800, seed=8)
    K.cull_inside(wound, body, 0.004)
    K.set_prox(wound, body, 0.0015, 0.008)
    tb = K.Buf()
    for k in range(7):
        x = lerp(0.050, -0.010, k / 6.0)
        jp = V((x, 1.893, 0.170 - abs(x - 0.02) * 0.55))
        loc, nrm, _d = body.near(jp)
        base = loc + nrm.normalized() * 0.003
        tb.add(cone_spike(base, (Y * 0.85 + nrm.normalized() * 0.2).normalized(), rnd.uniform(0.010, 0.016), 0.0045, sides=6, segs=4))
    teeth = tb.obj("teeth", "bh_tooth", 50)
    flap_top = body.near(V((0.062, 1.888, 0.118)))[0]
    flap = cloth_strip(flap_top + V((0.004, 0, 0.004)), V((0.15, -1.0, 0.35)), V((0.0, 0.0, 1.0)).cross(V((0.15, -1.0, 0.35))).normalized() * -1,
                       0.055, 0.030, "bh_flesh", thick=0.0026, curl=0.010, seg=6, seed=3)
    K.set_prox(flap, body, 0.0, 0.01)
    parts.append(("Head__JawWound", K.join([wound, teeth, flap], "Head__JawWound")))

    # --- shredded hospital gown top (Spine2) and skirt (Hips)
    cx, cz = 0.005, -0.010

    def top_lo(a):
        return 1.330 + 0.025 * noise.noise(V((math.sin(a) * 3.0, 4.1, math.cos(a) * 3.0)))

    def top_hi(a):
        c = math.cos(a)
        neck = 0.095 * math.exp(-(math.atan2(math.sin(a), c) / 0.55) ** 2)
        back = 0.030 * math.exp(-((abs(math.atan2(math.sin(a), c)) - math.pi) / 0.8) ** 2)
        return 1.740 - neck + back + 0.018 * noise.noise(V((math.sin(a) * 5.0, 7.3, c * 5.0)))

    gown, grad, gangs = torso_cloth(body, "gown", "bh_dress", cx, cz, top_lo, top_hi, 0.0, 2 * math.pi, na=72, nv=22, clear=0.006, slack=0.014,
                                    rmax=0.27, holes=0.13, seed=5, thick=0.0026, flutter=0.006)
    extras = [gown]
    for sx in (1, -1):         # gown shoulder straps / torn sleeve caps
        c = V((0.115 * sx, 1.70, -0.02))
        f_lo = body.ray(V((0.115 * sx, 1.70, 1.0)), (0, 0, -1))
        b_lo = body.ray(V((0.115 * sx, 1.72, -1.0)), (0, 0, 1))
        a0, a1 = K.ang(c, Z, Y, f_lo), K.ang(c, Z, Y, b_lo)
        if a1 < a0:
            a1 += 2 * math.pi
        pts, nr, _ = K.arc_path(body, c, Z, Y, a0, a1, 40, R=0.26, clearance=0.006, smooth=3, rmax=0.26)
        st = K.new_obj("sstrap", *K.strap(pts, nr, 0.075, 0.0026), "bh_dress")
        K.fix_normals(st, away_from=c)
        K.shade(st, 60)
        extras.append(st)
    gown_ob = K.join(extras, "Spine2__TornDress")
    K.set_prox(gown_ob, body, 0.0, 0.02)
    parts.append(("Spine2__TornDress", gown_ob))

    def sk_hi(a):
        return 1.375 + 0.01 * noise.noise(V((math.sin(a) * 2.0, 1.1, math.cos(a) * 2.0)))

    def sk_lo(a):
        c = math.cos(a)
        return (0.860 + 0.05 * (1.0 - c) * 0.5 + 0.075 * noise.noise(V((math.sin(a) * 2.6, 3.7, c * 2.6)))
                - 0.06 * max(0.0, noise.noise(V((math.sin(a) * 6.5, 1.9, c * 6.5)))))

    # Skirt: radius = the widest hip section per angle, flaring out as it falls, plus 9 soft folds
    hip_ys = K.linspace(1.12, 1.33, 8)
    na = 72
    angs = [2 * math.pi * i / na for i in range(na)]
    hip_r = []
    for a in angs:
        d = V((math.sin(a), 0.0, math.cos(a)))
        best = 0.10
        for y in hip_ys:
            c = V((cx, y, cz))
            h = body.ray(c + d * 0.6, -d, 0.6)
            if h is not None and (h - c).length < 0.34:
                best = max(best, (h - c).length)
        hip_r.append(best)
    hip_r = K.smooth_list(hip_r, 4, True)
    verts, faces = [], []
    nv = 24
    for j in range(nv):
        vv = j / (nv - 1)
        for i, a in enumerate(angs):
            y = lerp(sk_lo(a), sk_hi(a), vv)
            drop = max(0.0, 1.30 - y)
            fold = 0.024 * min(1.0, drop / 0.35) * math.sin(a * 7.0 + 1.1 * noise.noise(V((math.sin(a), y * 4.0, math.cos(a)))))
            r = hip_r[i] * 0.55 + 0.135 * 0.45 + 0.018 + 0.22 * drop + fold
            if y > 1.24:
                d = V((math.sin(a), 0.0, math.cos(a)))
                c = V((cx, y, cz))
                h = body.ray(c + d * 0.6, -d, 0.6)
                if h is not None and (h - c).length < 0.34:
                    r = max(r * 0.0 + (h - c).length + 0.010, r if y < 1.28 else 0.0)
            d = V((math.sin(a), 0.0, math.cos(a)))
            verts.append(V((cx, y, cz)) + d * r)
    for j in range(nv - 1):
        for i in range(na):
            p_, q_ = j * na + i, j * na + (i + 1) % na
            faces.append((p_, q_, q_ + na, p_ + na))
    keep = []
    for fc in faces:
        cc = sum((verts[k] for k in fc), V((0, 0, 0))) / 4.0
        if cc.y < 1.22 and noise.noise(V((cc.x * 8.0 + 4.0, cc.y * 8.0, cc.z * 8.0))) > 0.86:
            continue
        keep.append(fc)
    skirt = K.new_obj("skirt", verts, keep, "bh_dress")
    K.fix_normals(skirt, away_from=V((cx, 1.10, cz)))
    K.mod(skirt, 'SOLIDIFY', thickness=0.0026, offset=1.0, use_even_offset=True)
    K.shade(skirt, 60)
    strips = [skirt]
    for k in range(10):
        a = 2 * math.pi * (k + rnd.uniform(-0.3, 0.3)) / 10
        i = int(round(a / (2 * math.pi) * na)) % na
        y0 = sk_lo(a) + 0.03
        drop = max(0.0, 1.30 - y0)
        r = hip_r[i] * 0.55 + 0.135 * 0.45 + 0.018 + 0.22 * drop + 0.004
        d = V((math.sin(a), 0.0, math.cos(a)))
        strips.append(cloth_strip(V((cx, y0, cz)) + d * r, -Y + d * 0.12, Y.cross(d), rnd.uniform(0.08, 0.17), rnd.uniform(0.03, 0.05), "bh_dress",
                                  seed=k))
    sk_ob = K.join(strips, "Hips__DressSkirt")
    K.set_prox(sk_ob, body, 0.0, 0.02)
    parts.append(("Hips__DressSkirt", sk_ob))
    return parts


# =========================================================================== RAVAGER (tactical)
def kit_ravager(body):
    parts = []
    rnd = random.Random(53)
    hb = bvh_of(body, "REF_LeePerry")
    hc = V((0.004, 0.748, 0.006))

    def head_hit(d):
        h = hb.ray_cast(hc + d * 0.5, -d, 0.5)[0]
        return (h - hc).length if h is not None else 0.13

    # ------------------------------------------------------------------ crest mask: bony shell over the crown and face
    def mask_lo(th):
        a = abs(math.atan2(math.sin(th), math.cos(th)))
        keys = [(0.0, 0.640), (RAD(40), 0.655), (RAD(80), 0.720), (RAD(120), 0.735), (math.pi, 0.720)]
        for (a0, y0), (a1, y1) in zip(keys, keys[1:]):
            if a <= a1:
                return lerp(y0, y1, smoothstep(a0, a1, a))
        return keys[-1][1]

    def mdir(th, ph):
        return V((math.sin(ph) * math.sin(th), math.cos(ph), math.sin(ph) * math.cos(th)))

    _prim = {}

    def phi_rim(th):
        key = round(th, 5)
        if key in _prim:
            return _prim[key]
        lo, hi = 0.0, 2.5
        for _ in range(24):
            m = (lo + hi) * 0.5
            if (hc + mdir(th, m) * head_hit(mdir(th, m))).y > mask_lo(th):
                lo = m
            else:
                hi = m
        _prim[key] = lo
        return lo

    def mpt(th, s):
        ph = max(s, 0.0) * phi_rim(th)
        d = mdir(th, ph)
        crest = 0.055 * math.exp(-(math.sin(th) / 0.18) ** 2) * smoothstep(0.0, 0.25, s) * (1.0 - smoothstep(0.45, 0.85, s)) * (1.0 if math.cos(th) < 0.6 else 0.35)
        lump = 0.006 * noise.noise(V((math.sin(th) * 4.0, s * 5.0, math.cos(th) * 4.0)))
        return hc + d * (head_hit(d) + 0.016 + crest + lump)

    nth = 52
    ths = [2 * math.pi * i / nth for i in range(nth)]
    ss = K.linspace(0.04, 1.0, 18)
    mv, mf = [], []
    st = []
    for j, s in enumerate(ss):
        for i, t in enumerate(ths):
            mv.append(mpt(t, s))
            st.append((t, s))
    eyes = [(RAD(24), 0.0), (RAD(-24), 0.0)]
    for j in range(len(ss) - 1):
        for i in range(nth):
            a, b = j * nth + i, j * nth + (i + 1) % nth
            quad = (a, b, b + nth, a + nth)
            cc = sum((mv[k] for k in quad), V((0, 0, 0))) / 4.0
            # eye holes: around the eyes and the nose cavity
            hole = False
            for sx in (1, -1):
                if (cc - V((0.040 * sx, 0.765, 0.150))).length < 0.026:
                    hole = True
            if abs(cc.x) < 0.012 and 0.70 < cc.y < 0.735 and cc.z > 0.13:
                hole = True
            if not hole:
                mf.append(quad)
    pole = len(mv)
    mv.append(mpt(0.0, 0.0))
    mf += [(pole, (i + 1) % nth, i) for i in range(nth)]
    mask = K.new_obj("mask", mv, mf, "rv_bone")
    K.fix_normals(mask, away_from=hc)
    K.mod(mask, 'SOLIDIFY', thickness=0.010, offset=-1.0, use_even_offset=True)
    K.mod(mask, 'BEVEL', width=0.002, segments=1, limit_method='ANGLE', angle_limit=math.radians(50))
    K.shade(mask, 55)
    K.set_prox(mask, body, 0.0, 0.025)
    hn = K.Buf()
    # sweeping horns from the temples: back, out and curling up at the tips, ringed
    for sx in (1, -1):
        base = mpt(RAD(68) * sx, 0.28)
        out = V((sx, 0.0, 0.0))
        pts = []
        for t in K.linspace(0, 1, 34):
            pts.append(base + out * (0.11 * math.sin(t * 2.0)) + V((0, 0, -1)) * (0.30 * t) + Y * (0.05 * t + 0.16 * t * t * t) + out * (0.02 * t))
        hn.add(tapered_tube(pts, lambda t: 0.034 * (1.0 - t) ** 0.85 + 0.0022, 12, up=Y, ridge=lambda t: 1.0 + 0.07 * max(0.0, math.sin(t * 46.0))))
        # brow spikes
        for k in range(3):
            bp = mpt(RAD(14 + 14 * k) * sx, 0.40)
            n_ = (bp - hc).normalized()
            hn.add(cone_spike(bp - n_ * 0.006, (n_ + Y * 0.7).normalized(), 0.030 + 0.012 * (2 - k), 0.0085, sides=8, segs=6))
    # crest spikes along the midline ridge
    for k in range(6):
        s = lerp(0.12, 0.62, k / 5.0)
        th = math.pi if s > 0.22 else 0.0
        bp = mpt(math.pi, s) if k > 0 else mpt(0.0, 0.10)
        n_ = (bp - hc).normalized()
        hn.add(cone_spike(bp - n_ * 0.008, (n_ + V((0, 0, -0.6))).normalized(), 0.05 + 0.03 * math.sin(k * 1.3 + 0.5), 0.011, sides=8, segs=6))
    horns = hn.obj("horns", "rv_horn", 45)
    # jagged fangs hanging from the mask's lower rim over the mouth
    tb = K.Buf()
    for k in range(13):
        th = lerp(RAD(-44), RAD(44), k / 12.0) + rnd.uniform(-0.03, 0.03)
        bp = mpt(th, 0.985)
        n_ = (bp - hc)
        n_.y = 0.0
        n_.normalize()
        L = (0.055 if abs(th) > RAD(25) and abs(th) < RAD(33) else rnd.uniform(0.022, 0.042))
        tb.add(cone_spike(bp, (-Y * 0.92 - n_ * 0.12).normalized(), L, 0.0065, bend=-n_ * 0.12, sides=7, segs=6))
    fangs = tb.obj("fangs", "rv_tooth", 50)
    parts.append(("Head__RavagerCrest", K.join([mask, horns, fangs], "Head__RavagerCrest")))

    # ------------------------------------------------------------------ bone carapace (Spine2): chest plates, back plates, dorsal spines
    plates = []

    def jag_panel(sign, y0, y1, hw0, hw1, clear, name):
        ob, fn = front_panel(body, name, "rv_plate", lambda q: lerp(hw0, hw1, smoothstep(-1, 1, q)), y0, y1, sign=sign,
                             kx=1.9 if sign > 0 else 1.5, clear=clear, ny=11, nx=19, thick=0.020, bevel=0.003, corner=3.0, proj=False)
        # jagged bottom edge + organic lumps
        for vtx in ob.data.vertices:
            p = vtx.co
            q = (p.y - y0) / max(y1 - y0, 1e-6)
            if q < 0.30:
                p.y -= 0.040 * max(0.0, math.sin(p.x * 34.0 + sign)) ** 0.7 * (1.0 - q / 0.30)
            p.z += sign * 0.004 * noise.noise(V((p.x * 18.0, p.y * 18.0, sign * 3.0)))
        ob.data.update()
        return ob, fn

    rows = [(0.36, 0.52, 0.195, 0.150, 0.024), (0.22, 0.38, 0.205, 0.195, 0.036), (0.08, 0.24, 0.195, 0.195, 0.046)]
    for k, (y0, y1, a0, a1, cl) in enumerate(rows):
        ob, _fn = jag_panel(1.0, y0, y1, a0, a1, cl, "chest%d" % k)
        plates.append(ob)
    back_fns = []
    for k, (y0, y1, a0, a1, cl) in enumerate([(0.38, 0.54, 0.190, 0.150, 0.024), (0.22, 0.40, 0.200, 0.190, 0.034), (0.07, 0.25, 0.190, 0.190, 0.044)]):
        ob, fn = jag_panel(-1.0, y0, y1, a0, a1, cl, "back%d" % k)
        plates.append(ob)
        back_fns.append(fn)
    sp = K.Buf()
    for k in range(7):
        fn = back_fns[min(k // 3, 2)]
        v_ = lerp(0.85, -0.55, (k % 3) / 2.0)
        bp = fn(0.0, v_) + V((0, 0, -0.012))
        L = 0.20 - 0.022 * k
        sp.add(cone_spike(bp, V((0.0, 0.55, -0.85)).normalized(), L, 0.022 - 0.0015 * k, bend=V((0, 0.35, 0)), sides=10, segs=9, ridge=0.04))
    for sx in (1, -1):
        for k in range(3):
            fn = back_fns[k]
            bp = fn(0.55 * sx, 0.3) + V((0, 0, -0.010))
            sp.add(cone_spike(bp, V((0.35 * sx, 0.45, -0.82)).normalized(), 0.07, 0.012, sides=8, segs=6))
    sinew = []
    car = K.join(plates + [sp.obj("spines", "rv_spike", 45)] + sinew, "Spine2__BoneCarapace")
    K.set_prox(car, body, 0.0, 0.03)
    parts.append(("Spine2__BoneCarapace", car))

    # ------------------------------------------------------------------ shoulder spike ridges
    for side, sx in (("Left", 1), ("Right", -1)):
        c = body.bone(side + "Arm") + V((-0.012 * sx, 0.020, 0.0))
        pole = V((0.40 * sx, 1.0, 0.0)).normalized()
        blobs = []
        for k in range(7):
            ang = 2 * math.pi * k / 7
            d = (pole * 0.9 + V((math.cos(ang) * 0.5, 0.0, math.sin(ang) * 0.5))).normalized()
            hit = body.ray(c + d * 0.4, -d, 0.4)
            r0 = (hit - c).length if hit is not None else 0.10
            blobs.append(dict(c=c + d * (r0 + 0.010), r=0.066, scale=(1.0, 0.55, 1.0), lump=0.20, freq=6.0))
        hit = body.ray(c + pole * 0.4, -pole, 0.4)
        r0 = (hit - c).length if hit is not None else 0.10
        blobs.append(dict(c=c + pole * (r0 + 0.012), r=0.070, scale=(1.0, 0.6, 1.1), lump=0.15, freq=5.0))
        mass = K.blob_union("smass", blobs, "rv_plate", voxel=0.0045, smooth=2, tris=4500, seed=9 + sx)
        K.cull_inside(mass, body, 0.008)
        top = c + pole * (r0 + 0.040)
        spk = K.Buf()
        for (dv, L, r_) in ((pole, 0.20, 0.024), ((pole + V((0.5 * sx, -0.1, 0.25))).normalized(), 0.15, 0.019),
                            ((pole + V((0.3 * sx, 0.0, -0.6))).normalized(), 0.17, 0.020), ((pole + V((0.65 * sx, -0.35, -0.15))).normalized(), 0.11, 0.016)):
            spk.add(cone_spike(top - dv * 0.02, dv, L, r_, bend=V((0, 0.0, -0.08)), sides=10, segs=8, ridge=0.05))
        node = side + "Shoulder__SpikeRidge"
        ob = K.join([mass, spk.obj("sspk", "rv_spike", 45)], node)
        K.set_prox(ob, body, 0.0, 0.03)
        parts.append((node, ob))

    # ------------------------------------------------------------------ bone scythes growing out of the wrists
    for side, sx in (("Left", 1), ("Right", -1)):
        fa, hb_ = body.bone(side + "ForeArm"), body.bone(side + "Hand")
        a = (hb_ - fa).normalized()                       # along the arm toward the fingers
        up = (Y - a * Y.dot(a)).normalized()              # back of the hand (palm faces down in the rest pose)
        side_v = a.cross(up).normalized()
        root = hb_ - a * 0.05 + up * 0.050
        # blade spine: along the arm past the fist, then hooking down (palm side) like a scythe
        L1, L2 = 0.34, 0.30
        ctrl = [root, root + a * (L1 * 0.5) + up * 0.020, root + a * L1 + up * 0.010, root + a * (L1 + L2 * 0.55) - up * 0.10,
                root + a * (L1 + L2 * 0.70) - up * 0.26]
        spine = K.resample([K.catmull(ctrl, t) for t in K.linspace(0, 1, 80)], 0.010)
        n_ = len(spine)
        verts, faces = [], []
        prof = [(1.0, 0.0), (0.55, 0.55), (0.0, 0.80), (-0.55, 0.55), (-1.0, 0.0), (-0.55, -0.55), (0.0, -0.80), (0.55, -0.55)]
        m = len(prof)
        for i, p in enumerate(spine):
            t = i / (n_ - 1)
            tan = (spine[min(i + 1, n_ - 1)] - spine[max(i - 1, 0)]).normalized()
            nrm = side_v.cross(tan).normalized()             # in the blade plane, toward the outer (convex) edge
            wout = 0.016 + 0.020 * math.sin(math.pi * min(1.0, t * 1.15)) * (1.0 - t) ** 0.4
            win_ = (0.022 + 0.040 * math.sin(math.pi * min(1.0, t * 1.1))) * (1.0 - t) ** 0.7
            saw = 1.0 + 0.30 * max(0.0, math.sin(t * 95.0)) * smoothstep(0.15, 0.3, t) * (1.0 - smoothstep(0.85, 1.0, t))
            th = 0.0085 * (1.0 - t) ** 0.6 + 0.0012
            for (pn, pb) in prof:
                ww_ = wout if pn > 0 else win_ * saw
                verts.append(p + nrm * (pn * ww_) + side_v * (pb * th * (0.35 if abs(pn) > 0.9 else 1.0)))
        for i in range(n_ - 1):
            for k in range(m):
                a0 = i * m + k
                b0 = i * m + (k + 1) % m
                faces.append((a0, b0, b0 + m, a0 + m))
        faces.append(tuple(range(m - 1, -1, -1)))
        tip = len(verts)
        verts.append(spine[-1] + (spine[-1] - spine[-2]).normalized() * 0.012)
        for k in range(m):
            faces.append(((n_ - 1) * m + k, (n_ - 1) * m + (k + 1) % m, tip))
        blade = K.new_obj("blade", verts, faces, "rv_blade")
        K.fix_normals(blade, away_from=spine[n_ // 3] - side_v * 0.0)
        K.shade(blade, 35)
        # bony growth fused round the wrist where the blade erupts
        blobs = []
        nt = 9
        rads = K.fill_none(K.polar_radii(body, hb_ - a * 0.04, up, side_v, [2 * math.pi * i / nt for i in range(nt)], R=0.2, rmax=0.12), True, 0.045)
        for i in range(nt):
            ang = 2 * math.pi * i / nt
            d = up * math.cos(ang) + side_v * math.sin(ang)
            blobs.append(dict(c=hb_ - a * 0.04 + d * (rads[i] - 0.004), r=0.018 + (0.010 if math.cos(ang) > 0.5 else 0.0), scale=(1.0, 0.7, 1.8),
                              frame=(side_v, up, a), lump=0.15, freq=8.0))
        blobs.append(dict(c=root + a * 0.01, r=0.030, scale=(1.0, 0.7, 1.8), frame=(side_v, up, a), lump=0.18, freq=7.0))
        growth = K.blob_union("growth", blobs, "rv_flesh", voxel=0.0032, smooth=2, tris=4000, seed=31 + sx)
        K.cull_inside(growth, body, 0.006)
        node = side + "Hand__BoneScythe"
        ob = K.join([blade, growth], node)
        K.set_prox(ob, body, 0.0, 0.025)
        parts.append((node, ob))
    return parts


# =========================================================================== HELLHOUND (standalone quadruped)
HOUND_PIVOTS = {
    "Body": (0.0, 0.50, 0.0),
    "Head": (0.0, 0.705, 0.455),
    "Jaw": (0.0, 0.684, 0.540),
    "Eyes": (0.0, 0.705, 0.455),
    "LegFL": (0.105, 0.475, 0.225), "LegFL_Lower": (0.100, 0.300, 0.172),
    "LegFR": (-0.105, 0.475, 0.225), "LegFR_Lower": (-0.100, 0.300, 0.172),
    "LegBL": (0.090, 0.505, -0.365), "LegBL_Lower": (0.108, 0.312, -0.258),
    "LegBR": (-0.090, 0.505, -0.365), "LegBR_Lower": (-0.108, 0.312, -0.258),
    "Tail": (0.0, 0.565, -0.470),
}
HOUND_PARENTS = {
    "Head": "Body", "Jaw": "Head", "Eyes": "Head", "Tail": "Body",
    "LegFL": "Body", "LegFR": "Body", "LegBL": "Body", "LegBR": "Body",
    "LegFL_Lower": "LegFL", "LegFR_Lower": "LegFR", "LegBL_Lower": "LegBL", "LegBR_Lower": "LegBR",
}


def _b(c, r, sc=(1, 1, 1), lump=0.04, freq=6.0, frame=None):
    d = dict(c=V(c), r=r, scale=sc, lump=lump, freq=freq)
    if frame is not None:
        d["frame"] = frame
    return d


def organic(name, meshes, blobs, mat, voxel=0.005, smooth=3, tris=8000, seed=1):
    """Voxel-remeshed union of closed meshes (lofts / tubes) and lumpy ellipsoid blobs -> one smooth organic surface."""
    bm = bmesh.new()
    rnd = random.Random(seed)
    for (vs, fs) in meshes:
        base = len(bm.verts)
        bvs = [bm.verts.new(V(p)) for p in vs]
        for f in fs:
            try:
                bm.faces.new([bvs[i] for i in f])
            except ValueError:
                pass
    for bl in blobs:
        off = V((rnd.uniform(-50, 50), rnd.uniform(-50, 50), rnd.uniform(-50, 50)))
        r = bl["r"]
        sc = bl.get("scale", (1, 1, 1))
        ex, ey, ez = bl.get("frame", (V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))))
        lump, freq = bl.get("lump", 0.04), bl.get("freq", 6.0)
        res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
        for v in res["verts"]:
            d = v.co.normalized()
            m = 1.0 + lump * noise.noise(d * (freq * 0.35) + off) + lump * 0.45 * noise.noise(d * freq * 0.9 + off * 1.7)
            v.co = V(bl["c"]) + (ex * (d.x * sc[0]) + ey * (d.y * sc[1]) + ez * (d.z * sc[2])) * (r * m)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = K.link(bpy.data.objects.new(name, me))
    K.mod(ob, 'REMESH', mode='VOXEL', voxel_size=voxel, adaptivity=0.0, use_smooth_shade=True)
    if smooth:
        K.mod(ob, 'SMOOTH', factor=0.6, iterations=smooth)
    n = K.tri_count(ob)
    if n > tris:
        K.mod(ob, 'DECIMATE', ratio=tris / n)
    ob.data.materials.append(K.src_material(mat))
    K.shade(ob)
    return ob


def loft_sections(stations, nring=40, nth=28, cap0=True, cap1=True):
    """Closed organic loft.  stations: [(centre Vector, half_w, half_h_top, half_h_bottom, keel)] along a curved centreline.
    Sections are superellipse-ish (flatter back), the belly narrows into a keel by `keel`."""
    cs = [V(s[0]) for s in stations]
    verts, faces = [], []
    rows = []
    for j in range(nring):
        t = j / (nring - 1)
        c = K.catmull(cs, t)
        tan = (K.catmull(cs, min(t + 0.01, 1.0)) - K.catmull(cs, max(t - 0.01, 0.0))).normalized()
        up = (Y - tan * Y.dot(tan)).normalized()
        right = up.cross(tan).normalized()
        hw = K.catmull_f([s[1] for s in stations], t)
        ht = K.catmull_f([s[2] for s in stations], t)
        hb = K.catmull_f([s[3] for s in stations], t)
        kl = K.catmull_f([s[4] for s in stations], t)
        ring = []
        for i in range(nth):
            th = 2 * math.pi * i / nth
            cth, sth = math.cos(th), math.sin(th)
            hh = ht if cth > 0 else hb
            ex = 2.0 / (2.6 if cth > 0 else 2.0)
            x = math.copysign(abs(sth) ** ex, sth) * hw * (1.0 - kl * max(0.0, -cth) ** 1.5)
            y = math.copysign(abs(cth) ** ex, cth) * hh
            ring.append(c + right * x + up * y)
        rows.append(ring)
    for ring in rows:
        verts += ring
    for j in range(nring - 1):
        for i in range(nth):
            a, b = j * nth + i, j * nth + (i + 1) % nth
            faces.append((a, b, b + nth, a + nth))
    if cap0:
        p0 = len(verts)
        verts.append(sum(rows[0], V((0, 0, 0))) / nth)
        faces += [(p0, (i + 1) % nth, i) for i in range(nth)]
    if cap1:
        p1 = len(verts)
        verts.append(sum(rows[-1], V((0, 0, 0))) / nth)
        base = (nring - 1) * nth
        faces += [(p1, base + i, base + (i + 1) % nth) for i in range(nth)]
    return verts, faces


def limb(pts, radii, sides=16, n=None):
    """Smooth closed tapered limb tube through pts (Catmull-Rom), radii per control point."""
    n = n or 18
    cpts = [K.catmull([V(p) for p in pts], t) for t in K.linspace(0, 1, n)]
    rr = [K.catmull_f(radii, t) for t in K.linspace(0, 1, n)]
    return tapered_tube(cpts, lambda t: rr[min(int(round(t * (n - 1))), n - 1)], sides, up=V((1, 0, 0)), tip=False)


def ear_shell(base, up_dir, out_dir, w=0.058, h=0.085, torn=False, seed=0):
    """Erect, cupped, pointed shepherd ear (thin shell), optionally torn and notched."""
    up_dir = V(up_dir).normalized()
    out_dir = (V(out_dir) - up_dir * V(out_dir).dot(up_dir)).normalized()
    side = up_dir.cross(out_dir).normalized()
    verts, faces, keep = [], [], []
    nu, nv = 9, 11
    rnd = random.Random(seed)
    for j in range(nv):
        v = j / (nv - 1)
        half = (1.0 - v) ** 0.9 * w * 0.5
        for i in range(nu):
            u = -1 + 2 * i / (nu - 1)
            cup = 0.018 * (1.0 - u * u) * (1.0 - v * 0.6)
            verts.append(V(base) + up_dir * (h * v) + side * (u * half) - out_dir * cup)
    for j in range(nv - 1):
        for i in range(nu - 1):
            a = j * nu + i
            q = (a, a + 1, a + 1 + nu, a + nu)
            if torn:
                cv = (j + 0.5) / (nv - 1)
                cu = -1 + 2 * (i + 0.5) / (nu - 1)
                if cv > 0.62 and cu > -0.1:
                    continue
                if 0.35 < cv < 0.5 and cu > 0.55:
                    continue
            faces.append(q)
    return verts, faces


def _paw(c, rnd, front=True):
    c = V(c)
    blobs = [_b(c, 0.034 if front else 0.032, (0.95, 0.60, 1.15), 0.05)]
    claws = []
    for k, ox in enumerate((-0.024, -0.008, 0.008, 0.024)):
        toe = c + V((ox, -0.004, 0.028 - abs(ox) * 0.45))
        blobs.append(_b(toe, 0.0128, (1.0, 0.85, 1.25), 0.06))
        tipd = V((ox * 0.6, -0.55, 1.0)).normalized()
        claws.append(cone_spike(toe + V((0, -0.004, 0.010)), tipd, 0.020, 0.0046, bend=V((0, -0.35, 0)), sides=6, segs=5))
    return blobs, claws


def kit_hellhound(_body=None):
    rnd = random.Random(7)
    parts = []
    wounds = [((0.140, 0.44, 0.02), 0.085), ((-0.120, 0.50, -0.10), 0.05), ((0.09, 0.53, -0.34), 0.04), ((-0.05, 0.63, 0.38), 0.04),
              ((0.0, 0.695, 0.705), 0.012)]
    wfield = PointField(wounds)

    # ------------------------------------------------------------------ BODY: lean deep-chested torso + neck (lofted), then bony detail
    st = [
        ((0, 0.535, -0.505), 0.055, 0.040, 0.050, 0.0),
        ((0, 0.540, -0.445), 0.098, 0.058, 0.082, 0.1),
        ((0, 0.535, -0.355), 0.106, 0.058, 0.092, 0.15),
        ((0, 0.540, -0.250), 0.088, 0.050, 0.068, 0.25),
        ((0, 0.536, -0.150), 0.098, 0.054, 0.090, 0.30),
        ((0, 0.520, -0.040), 0.118, 0.064, 0.150, 0.28),
        ((0, 0.505, 0.070), 0.124, 0.074, 0.180, 0.30),
        ((0, 0.500, 0.170), 0.118, 0.082, 0.192, 0.32),
        ((0, 0.515, 0.255), 0.104, 0.075, 0.160, 0.28),
        ((0, 0.565, 0.325), 0.082, 0.064, 0.090, 0.2),
        ((0, 0.625, 0.385), 0.066, 0.056, 0.066, 0.1),
        ((0, 0.672, 0.432), 0.060, 0.052, 0.056, 0.05),
        ((0, 0.705, 0.462), 0.056, 0.048, 0.050, 0.0),
    ]
    torso_vf = loft_sections(st, nring=56, nth=32)
    tbvh0 = BVHTree.FromPolygons(torso_vf[0], torso_vf[1])

    def top_at(x, z):
        h = tbvh0.ray_cast(V((x, 1.5, z)), V((0, -1, 0)), 2.0)[0]
        return h.y if h is not None else 0.58

    def side_at(y, z, sx):
        h = tbvh0.ray_cast(V((0.6 * sx, y, z)), V((-sx, 0, 0)), 1.0)
        return (h[0], h[1]) if h[0] is not None else (None, None)

    det = []
    for k in range(17):          # starved spine: vertebrae ridge
        z = lerp(0.27, -0.44, k / 16.0)
        det.append(_b((0.0, top_at(0.0, z) - 0.004, z), 0.0125, (0.85, 0.75, 0.7), 0.12, 9.0))
    for sx in (1, -1):
        det.append(_b((0.062 * sx, top_at(0.062 * sx, -0.33) - 0.006, -0.33), 0.020, (1, 0.9, 1), 0.1))      # hip points
        det.append(_b((0.074 * sx, 0.505, 0.215), 0.060, (0.55, 1.45, 0.95), 0.05))                           # scapula
        det.append(_b((0.050 * sx, top_at(0.05 * sx, 0.22) - 0.002, 0.22), 0.020, (0.6, 0.55, 1.9), 0.1))     # scapula spine
        det.append(_b((0.098 * sx, 0.460, -0.350), 0.080, (0.62, 1.15, 1.05), 0.05))                          # haunch root
    for k in range(5):           # faint rib ridges under the skin (right flank)
        z = lerp(0.13, -0.06, k / 4.0)
        for y in K.linspace(0.36, 0.50, 4):
            p, n_ = side_at(y, z - (y - 0.43) * 0.15, -1)
            if p is not None:
                det.append(_b(p - n_ * 0.004, 0.009, (0.7, 1.4, 0.7), 0.1))
    det.append(_b((0, 0.585, 0.40), 0.052, (0.9, 0.9, 1.1), 0.06))      # throat / dewlap
    torso = organic("torso", [torso_vf], det, "d_fur", voxel=0.0050, smooth=3, tris=13000, seed=3)
    K.set_prox(torso, wfield, 0.0, 0.045)
    tbvh = BVHTree.FromPolygons([v.co.copy() for v in torso.data.vertices], [list(p.vertices) for p in torso.data.polygons])

    def flank(y, z, sx=1.0):
        h = tbvh.ray_cast(V((0.6 * sx, y, z)), V((-sx, 0, 0)), 1.0)
        return (h[0], h[1]) if h[0] is not None else (None, None)

    # torn-open LEFT flank: raw wound bed hugging the skin, pale yellowed ribs arching over it, two of them snapped
    bed_v, bed_f = [], []
    ys = K.linspace(0.355, 0.535, 13)
    zs = K.linspace(-0.10, 0.13, 15)
    idx = {}
    for j, y in enumerate(ys):
        for i, z in enumerate(zs):
            p, n_ = flank(y, z)
            e = ((y - 0.445) / 0.088) ** 2 + ((z - 0.015) / 0.112) ** 2
            if p is None or e > 1.0 + 0.25 * noise.noise(V((y * 20, z * 20, 1.0))):
                continue
            idx[(j, i)] = len(bed_v)
            bed_v.append(p + n_ * (0.0025 + 0.002 * noise.noise(V((y * 40, z * 40, 2.0)))))
    for j in range(len(ys) - 1):
        for i in range(len(zs) - 1):
            q = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
            if all(k in idx for k in q):
                bed_f.append(tuple(idx[k] for k in q))
    bed = K.new_obj("bed", bed_v, bed_f, "d_wound")
    K.fix_normals(bed, toward_dir=X)
    K.mod(bed, 'SOLIDIFY', thickness=0.004, offset=1.0)
    K.mod(bed, 'SUBSURF', levels=1)
    K.shade(bed, 60)
    ribs = K.Buf()
    for k in range(8):
        z = lerp(0.118, -0.082, k / 7.0) + rnd.uniform(-0.004, 0.004)
        y0 = 0.532 - 0.003 * k
        y1 = 0.362 + (0.055 if k in (2, 5) else 0.0) + rnd.uniform(0, 0.010)   # two snapped short
        pts = []
        for y in K.linspace(y0, y1, 16):
            q = (y0 - y) / 0.17
            zz = z - 0.055 * q - 0.030 * q * q
            p, n_ = flank(y, zz)
            if p is None:
                continue
            bulge = math.sin(min(1.0, (y0 - y) / max(y0 - y1, 0.01)) * math.pi)
            pts.append(p + n_ * (0.0055 + 0.0045 * bulge))
        if len(pts) > 4:
            ribs.add(tapered_tube(pts, lambda t: 0.0060 * (0.8 + 0.2 * math.sin(t * math.pi)) + 0.0008, 7, up=V((1, 0, 0)), squash=(1.0, 0.6),
                                  tip=False))
    rib_ob = ribs.obj("ribs", "d_bone", 50)
    # hackles: matted tufts standing up along the neck and spine ridge
    tufts = K.Buf()
    for k in range(70):
        z = rnd.uniform(-0.15, 0.44)
        x = rnd.gauss(0.0, 0.022)
        h = tbvh.ray_cast(V((x, 1.5, z)), V((0, -1, 0)), 2.0)
        if h[0] is None:
            continue
        p, n_ = h[0], h[1]
        d = (n_ * 0.7 + V((0, 0.15, -0.65)) + V((rnd.uniform(-0.3, 0.3), 0, rnd.uniform(-0.1, 0.1)))).normalized()
        L = rnd.uniform(0.014, 0.030) * (1.35 if 0.25 < z < 0.44 else 1.0)
        pts = [p - n_ * 0.003 + d * (L * t) + V((0, -0.010, -0.008)) * (t * t) for t in K.linspace(0, 1, 4)]
        tufts.add(tapered_tube(pts, lambda t: 0.008 * (1 - t) + 0.0006, 5, up=V((1, 0, 0)), squash=(1.0, 0.4)))
    tuft_ob = tufts.obj("tufts", "d_tuft", 70)
    parts.append(("Body", K.join([torso, bed, rib_ob, tuft_ob], "Body")))

    # ------------------------------------------------------------------ HEAD: wedge skull, long snarling muzzle, erect ears
    muz = loft_sections([((0, 0.738, 0.565), 0.056, 0.040, 0.050, 0.1), ((0, 0.734, 0.615), 0.046, 0.034, 0.044, 0.15),
                         ((0, 0.729, 0.670), 0.036, 0.029, 0.038, 0.15), ((0, 0.724, 0.718), 0.028, 0.024, 0.030, 0.1),
                         ((0, 0.722, 0.738), 0.020, 0.018, 0.020, 0.0)], nring=22, nth=24)
    hb = [
        _b((0, 0.755, 0.515), 0.072, (1.05, 0.82, 1.20), 0.04),
        _b((0, 0.745, 0.465), 0.058, (1.0, 0.95, 1.0), 0.04),
        _b((0.050, 0.712, 0.528), 0.044, (0.8, 1.0, 1.15), 0.05), _b((-0.050, 0.712, 0.528), 0.044, (0.8, 1.0, 1.15), 0.05),  # masseters
        _b((0.054, 0.732, 0.568), 0.030, (0.8, 0.7, 1.2), 0.05), _b((-0.054, 0.732, 0.568), 0.030, (0.8, 0.7, 1.2), 0.05),    # zygomatic
        _b((0, 0.712, 0.470), 0.058, (0.95, 1.0, 0.9), 0.04),
        _b((0.032, 0.708, 0.640), 0.022, (0.8, 0.9, 1.9), 0.08), _b((-0.032, 0.708, 0.640), 0.022, (0.8, 0.9, 1.9), 0.08),     # flews
    ]
    for sx in (1, -1):
        hb.append(_b((0.036 * sx, 0.774, 0.588), 0.017, (1.4, 0.6, 1.0), 0.1))       # heavy brow over sunken sockets
    for k in range(3):
        hb.append(_b((0, 0.758 - 0.004 * k, 0.612 + 0.020 * k), 0.012, (2.8, 0.5, 0.55), 0.15, 10.0))   # snarl wrinkles
    head = organic("head", [muz], hb, "d_fur", voxel=0.0036, smooth=3, tris=7000, seed=11)
    K.set_prox(head, wfield, 0.0, 0.03)
    ears = []
    for sx in (1, -1):
        torn = sx > 0
        vf = ear_shell(V((0.046 * sx, 0.783, 0.478)), V((0.38 * sx, 1.0, -0.45)), V((0.55 * sx, 0.1, 0.8)), torn=torn, seed=sx)
        eo = K.new_obj("ear", vf[0], vf[1], "d_fur")
        K.fix_normals(eo, toward_dir=V((0.4 * sx, 0.0, 1.0)))
        K.mod(eo, 'SOLIDIFY', thickness=0.0045, offset=0.0)
        K.mod(eo, 'SUBSURF', levels=1)
        K.shade(eo, 70)
        K.set_prox(eo, PointField([((0.075, 0.83, 0.47), 0.02)] if torn else []), 0.0, 0.025)
        ears.append(eo)
    gum_bl = []
    teeth = K.Buf()
    arc = [(0.040, 0.690, 0.590), (0.036, 0.687, 0.640), (0.028, 0.686, 0.690), (0.012, 0.692, 0.722), (-0.012, 0.692, 0.722),
           (-0.028, 0.686, 0.690), (-0.036, 0.687, 0.640), (-0.040, 0.690, 0.590)]
    arc_pts = [K.catmull([V(p) for p in arc], t) for t in K.linspace(0, 1, 26)]
    for p in arc_pts:
        gum_bl.append(_b(p + V((0, 0.005, 0)), 0.0095, (1.0, 0.8, 1.0), 0.12))
    for p in K.resample(arc_pts, 0.0100):
        canine = abs(p.x) > 0.022 and 0.675 < p.z < 0.705
        carn = p.z < 0.62
        L = 0.036 if canine else (0.016 if carn else 0.010)
        r0 = 0.0058 if canine else (0.0042 if carn else 0.0030)
        teeth.add(cone_spike(p - V((0, 0.002, 0)), V((0.0, -1.0, 0.12 if canine else 0.0)), L, r0, bend=V((0, 0, -0.18 if canine else 0.0)), sides=6, segs=5))
    gums = organic("gums", [], gum_bl, "d_gum", voxel=0.0024, smooth=2, tris=1800, seed=12)
    nose = organic("nose", [], [_b((0, 0.724, 0.738), 0.022, (1.2, 0.82, 0.85), 0.08), _b((0.009, 0.721, 0.748), 0.007, (1, 1, 1), 0.2),
                                _b((-0.009, 0.721, 0.748), 0.007, (1, 1, 1), 0.2)], "d_nose", voxel=0.0020, smooth=2, tris=1200, seed=13)
    parts.append(("Head", K.join([head] + ears + [gums, teeth.obj("uteeth", "d_tooth", 50), nose], "Head")))
    eye_buf = K.Buf()
    for sx in (1, -1):
        ec = V((0.036 * sx, 0.757, 0.596))
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=0.0135)
        eye_buf.add(([ec + v.co for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]))
        bm.free()
    parts.append(("Eyes", eye_buf.obj("Eyes", "d_eye", 60)))
    # ------------------------------------------------------------------ JAW (open snarl gap, lower fangs, tongue)
    jl = loft_sections([((0, 0.668, 0.535), 0.048, 0.026, 0.030, 0.1), ((0, 0.664, 0.600), 0.038, 0.020, 0.024, 0.1),
                        ((0, 0.664, 0.660), 0.030, 0.017, 0.020, 0.1), ((0, 0.668, 0.705), 0.020, 0.014, 0.014, 0.0)], nring=18, nth=20)
    jaw = organic("jaw", [jl], [_b((0.040 * s, 0.666, 0.560), 0.022, (0.8, 1.0, 1.5), 0.05) for s in (1, -1)], "d_fur", voxel=0.0032,
                  smooth=2, tris=3000, seed=14)
    K.set_prox(jaw, PointField([((0.0, 0.672, 0.66), 0.012)]), 0.0, 0.02)
    larc = [(0.032, 0.679, 0.590), (0.028, 0.680, 0.640), (0.021, 0.681, 0.680), (0.008, 0.682, 0.700), (-0.008, 0.682, 0.700),
            (-0.021, 0.681, 0.680), (-0.028, 0.680, 0.640), (-0.032, 0.679, 0.590)]
    lpts = [K.catmull([V(p) for p in larc], t) for t in K.linspace(0, 1, 20)]
    lgum = organic("lgum", [], [_b(p - V((0, 0.003, 0)), 0.008, (1, 0.8, 1), 0.12) for p in lpts] +
                   [_b((0, 0.678, 0.625), 0.022, (1.0, 0.32, 2.2), 0.06)], "d_gum", voxel=0.0022, smooth=2, tris=1600, seed=15)
    lt = K.Buf()
    for p in K.resample(lpts, 0.0105):
        canine = abs(p.x) > 0.016 and 0.665 < p.z < 0.695
        L = 0.030 if canine else 0.010
        lt.add(cone_spike(p, V((0, 1.0, 0.08)), L, 0.0052 if canine else 0.0030, bend=V((0, 0, -0.12 if canine else 0.0)), sides=6, segs=5))
    parts.append(("Jaw", K.join([jaw, lgum, lt.obj("lteeth", "d_tooth", 50)], "Jaw")))

    # ------------------------------------------------------------------ LEGS (smooth tapered tubes + joint/muscle blobs)
    for sx, sfx in ((1, "L"), (-1, "R")):
        up_ = organic("fu", [limb([(0.100 * sx, 0.490, 0.232), (0.103 * sx, 0.400, 0.196), (0.100 * sx, 0.300, 0.170)], [0.050, 0.040, 0.031])],
                      [_b((0.100 * sx, 0.395, 0.168), 0.044, (0.70, 1.35, 1.0), 0.04), _b((0.098 * sx, 0.46, 0.225), 0.05, (0.7, 1, 1), 0.04),
                       _b((0.100 * sx, 0.300, 0.170), 0.032, (1, 1, 1), 0.03)],
                      "d_fur", voxel=0.0040, smooth=2, tris=2000, seed=40 + sx)
        pb, claws = _paw((0.090 * sx, 0.030, 0.248), rnd, True)
        lo_ = organic("fl", [limb([(0.100 * sx, 0.305, 0.170), (0.096 * sx, 0.20, 0.186), (0.092 * sx, 0.108, 0.203)], [0.028, 0.022, 0.017]),
                             limb([(0.092 * sx, 0.108, 0.203), (0.091 * sx, 0.070, 0.215), (0.090 * sx, 0.040, 0.232)], [0.018, 0.016, 0.017])],
                      [_b((0.100 * sx, 0.300, 0.152), 0.019, (1, 1, 1), 0.06), _b((0.092 * sx, 0.104, 0.205), 0.020, (1, 1, 1.05), 0.05),
                       _b((0.100 * sx, 0.305, 0.170), 0.029, (1, 1, 1), 0.03),
                       _b((0.098 * sx, 0.24, 0.175), 0.026, (0.8, 1.6, 0.9), 0.05)] + pb,
                      "d_fur", voxel=0.0030, smooth=2, tris=2600, seed=50 + sx)
        cl = K.Buf()
        cl.add_all(claws)
        parts.append(("LegF" + sfx, up_))
        parts.append(("LegF" + sfx + "_Lower", K.join([lo_, cl.obj("fclaws", "d_claw", 50)], "LegF" + sfx + "_Lower")))
        th_ = organic("bu", [limb([(0.090 * sx, 0.510, -0.368), (0.104 * sx, 0.410, -0.318), (0.108 * sx, 0.312, -0.262)], [0.060, 0.050, 0.035])],
                      [_b((0.096 * sx, 0.445, -0.350), 0.085, (0.62, 1.22, 1.05), 0.04), _b((0.104 * sx, 0.37, -0.300), 0.050, (0.7, 1.2, 1.1), 0.04),
                       _b((0.108 * sx, 0.312, -0.262), 0.037, (1, 1, 1), 0.03)],
                      "d_fur", voxel=0.0045, smooth=2, tris=2400, seed=60 + sx)
        K.set_prox(th_, wfield, 0.0, 0.04)
        pb, claws = _paw((0.095 * sx, 0.030, -0.368), rnd, False)
        ga_ = organic("bl", [limb([(0.108 * sx, 0.312, -0.258), (0.104 * sx, 0.232, -0.338), (0.100 * sx, 0.152, -0.420)], [0.034, 0.025, 0.017]),
                             limb([(0.100 * sx, 0.152, -0.420), (0.097 * sx, 0.095, -0.404), (0.095 * sx, 0.042, -0.388)], [0.017, 0.015, 0.016])],
                      [_b((0.104 * sx, 0.255, -0.318), 0.032, (0.8, 1.6, 1.0), 0.05), _b((0.100 * sx, 0.155, -0.432), 0.017, (0.9, 1.0, 1.2), 0.06),
                       _b((0.108 * sx, 0.310, -0.258), 0.035, (1, 1, 1), 0.03), _b((0.100 * sx, 0.152, -0.420), 0.019, (1, 1, 1), 0.03)] + pb,
                      "d_fur", voxel=0.0030, smooth=2, tris=2600, seed=70 + sx)
        cl = K.Buf()
        cl.add_all(claws)
        parts.append(("LegB" + sfx, th_))
        parts.append(("LegB" + sfx + "_Lower", K.join([ga_, cl.obj("bclaws", "d_claw", 50)], "LegB" + sfx + "_Lower")))

    # ------------------------------------------------------------------ TAIL: long mangy shepherd tail hanging low
    tpts = [(0, 0.560, -0.480), (0, 0.535, -0.545), (0, 0.475, -0.610), (0, 0.405, -0.655), (0, 0.345, -0.680)]
    tail = organic("tail", [limb(tpts, [0.026, 0.024, 0.020, 0.015, 0.009], sides=12, n=20)], [_b((0, 0.556, -0.478), 0.028, (1, 1, 1), 0.04)],
                   "d_fur", voxel=0.0030, smooth=2, tris=1500, seed=80)
    tt = K.Buf()
    for k in range(24):
        t = rnd.uniform(0.12, 0.98)
        c = K.catmull([V(p) for p in tpts], t)
        ang = rnd.uniform(0, 2 * math.pi)
        r = K.catmull_f([0.026, 0.024, 0.020, 0.015, 0.009], t)
        rad_d = V((math.cos(ang), math.sin(ang) * 0.6, 0.0)).normalized()
        d = (rad_d * 0.6 + V((0, -0.35, -0.6))).normalized()
        base = c + rad_d * r * 0.7
        pts = [base + d * (0.026 * s) for s in K.linspace(0, 1, 3)]
        tt.add(tapered_tube(pts, lambda q: 0.006 * (1 - q) + 0.0006, 4, up=V((0, 0, 1)), squash=(1.0, 0.45)))
    parts.append(("Tail", K.join([tail, tt.obj("ttufts", "d_tuft", 70)], "Tail")))
    return parts


def rig_hound(nodes):
    """Move each node's origin onto its joint and parent it, keeping world positions (mesh data is Blender Z-up after freeze)."""
    by = {o.name: o for o in nodes}
    piv_b = {}
    for nm, p in HOUND_PIVOTS.items():
        piv_b[nm] = V((p[0], -p[2], p[1]))            # character (Y-up) -> Blender (Z-up)
    for nm, o in by.items():
        pv = piv_b[nm]
        o.data.transform(Matrix.Translation(-pv))
        o.data.update()
    for nm, o in by.items():
        par = HOUND_PARENTS.get(nm)
        if par:
            o.parent = by[par]
            o.matrix_parent_inverse = Matrix.Identity(4)
            o.location = piv_b[nm] - piv_b[par]
        else:
            o.location = piv_b[nm]
    bpy.context.view_layer.update()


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
def _shots_tac(extra):
    return [("front", (0, -0.1, 0), (0, 0, 1), 2.45, (1000, 1000)), ("34", (0, -0.1, 0), (0.62, 0.22, 0.75), 2.45, (1000, 1000)),
            ("back", (0, -0.1, 0), (-0.3, 0.2, -1), 2.45, (1000, 1000))] + extra


KITS = {
    "shield": dict(variant="tactical", build=kit_shield, file="zombie_kit_shield.glb", body=dict(fit_skip=("SkiGoggle", "WinterHelmet")),
                   hide=("SkiGoggle", "WinterHelmet"), bake=dict(ao_dist=0.08),
                   shots=_shots_tac([("s_back", (0.70, 0.45, -0.20), (-0.2, 0.25, -1.0), 1.25, (900, 900)),
                                     ("s_front", (0.62, 0.45, -0.10), (0.15, 0.1, 1.0), 1.25, (900, 900)),
                                     ("s_side", (0.62, 0.45, -0.15), (1.0, 0.15, -0.2), 1.25, (900, 900)),
                                     ("h_front", (0, 0.76, 0.0), (0, 0, 1), 0.50, (900, 900)), ("h_34", (0, 0.76, 0.0), (0.62, 0.2, 0.75), 0.50, (900, 900)),
                                     ("h_back", (0, 0.76, 0.0), (-0.5, 0.25, -0.8), 0.50, (900, 900)),
                                     ("t_front", (0, 0.28, 0.0), (0, 0, 1), 1.10, (900, 900)), ("t_34", (0, 0.28, 0.0), (0.62, 0.3, 0.72), 1.10, (900, 900))])),
    "screamer": dict(variant="patient", build=kit_screamer, file="zombie_kit_screamer.glb", bake=dict(ao_dist=0.06, ao_tint=0.45),
                     shots=[("front", (0, 1.12, 0), (0, 0, 1), 2.45, (1000, 1000)), ("34", (0, 1.12, 0), (0.62, 0.22, 0.75), 2.45, (1000, 1000)),
                            ("back", (0, 1.12, 0), (-0.3, 0.2, -1), 2.45, (1000, 1000)),
                            ("h_front", (0, 1.98, 0.02), (0, 0, 1), 0.62, (900, 900)), ("h_34", (0, 1.98, 0.02), (0.62, 0.15, 0.75), 0.62, (900, 900)),
                            ("h_left", (0, 1.98, 0.02), (1, 0.05, 0.1), 0.62, (900, 900)), ("h_back", (0, 1.98, 0.02), (-0.4, 0.25, -0.9), 0.62, (900, 900)),
                            ("t_front", (0, 1.30, 0.0), (0, 0, 1), 1.30, (900, 900)), ("t_34", (0, 1.30, 0.0), (0.62, 0.2, 0.75), 1.30, (900, 900))]),
    "ravager": dict(variant="tactical", build=kit_ravager, file="zombie_kit_ravager.glb", body=dict(fit_skip=("SkiGoggle", "WinterHelmet")),
                    hide=("SkiGoggle", "WinterHelmet"), bake=dict(ao_dist=0.08),
                    shots=_shots_tac([("h_front", (0, 0.80, 0.0), (0, 0, 1), 0.75, (900, 900)), ("h_34", (0, 0.80, 0.0), (0.62, 0.2, 0.75), 0.75, (900, 900)),
                                      ("h_left", (0, 0.80, -0.05), (1, 0.1, 0.0), 0.75, (900, 900)),
                                      ("t_front", (0, 0.32, 0.0), (0, 0, 1), 1.25, (900, 900)), ("t_back", (0, 0.40, -0.1), (-0.35, 0.3, -1), 1.25, (900, 900)),
                                      ("a_right", (-0.85, 0.40, 0.0), (-0.3, 0.6, 0.7), 0.95, (900, 900)),
                                      ("a_left", (0.85, 0.40, 0.0), (0.3, 0.3, 0.9), 0.95, (900, 900))])),
    "hellhound": dict(variant=None, build=kit_hellhound, file="zombie_hellhound.glb", bake=dict(ao_dist=0.06, ao_tint=0.45), rig=True,
                      shots=[("side", (0, 0.42, 0.05), (1, 0.08, 0.0), 1.55, (1100, 800)), ("34", (0, 0.42, 0.05), (0.75, 0.30, 0.65), 1.55, (1100, 900)),
                             ("front", (0, 0.42, 0.05), (0.0, 0.12, 1.0), 1.20, (900, 900)), ("rside", (0, 0.42, 0.05), (-1, 0.1, -0.1), 1.55, (1100, 800)),
                             ("head", (0, 0.70, 0.62), (0.55, 0.15, 0.85), 0.42, (900, 900)), ("head_f", (0, 0.70, 0.62), (0.0, 0.05, 1.0), 0.38, (900, 900)),
                             ("top", (0, 0.42, 0.0), (0.15, 1.0, 0.25), 1.55, (900, 1000)), ("ribs", (0.12, 0.45, 0.0), (1.0, 0.25, 0.2), 0.55, (900, 900))]),
}


def build(kit, stage):
    spec = KITS[kit]
    K.reset_scene()
    K._SRC.clear()
    body = K.Body(spec["variant"], **spec.get("body", {})) if spec["variant"] else None
    if body is not None:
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
            K.shot(cam, c, d, s, os.path.join(K.RENDERS, f"new_{kit}_geo{tag}_{nm}.jpg"), res)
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
    if spec.get("rig"):
        rig_hound(nodes)
    out = os.path.join(OUT_MODELS, spec["file"])
    K.export_glb(out, nodes)
    stripped, nimg = clean_glb(out)
    print(f"[kit] exported {out} ({os.path.getsize(out) / 1e6:.2f} MB, {nimg} images, {stripped} bytes of JPEG metadata stripped)")
    for o in nodes:
        print(f"[node] {kit} {o.name} tris={K.tri_count(o)} parent={o.parent.name if o.parent else '-'} mats={[m.name for m in o.data.materials]}")
    os.makedirs(os.path.join(K.KITDIR, "work"), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(K.KITDIR, "work", f"new_{kit}.blend"), compress=True)
    cam = K.setup_studio('BLENDER_EEVEE')
    for (nm, c, d, s, res) in spec["shots"]:
        K.shot(cam, c, d, s, os.path.join(K.RENDERS, f"new_{kit}{tag}_{nm}.jpg"), res)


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
