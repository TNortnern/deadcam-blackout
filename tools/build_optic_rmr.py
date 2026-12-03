#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - miniature reflex sight (RMR-pattern) for the optional pistol / rifle red-dot (Blender 5.3 headless).

    blender -b -P tools/build_optic_rmr.py -- [--out DIR] [--nocache] [--samples N]

Builds assets/models/optic_reflex_rmr.glb with the photoreal prop pipeline in tools/env_props_kit.py (Cycles data
bakes + numpy compositing -> albedo / normal / ORM). One 1024 px atlas.

Coordinates are the viewmodel's (metres, +Y up, objective toward -Z), origin on the sight window centre, exactly the
envelope of the primitive hood it replaces (PlayerBodycam.optic_hood): footprint 24 x 47 mm, base underside y -0.019,
hood top y +0.0124. Nodes:
  * Body   - one-piece hard-anodised housing: forged hood with chamfered window frame, sloped hood shoulders,
             LED emitter housing, battery tray / elevation screw, windage screw on the right flank, side buttons
  * Lens   - the recessed, slightly canted objective (PlayerBodycam gives it a transparent coated-glass material)
  * Clamp  - low picatinny cross-bolt clamp under the base (rifles; hidden on slide-cut pistols)
  * CarryRiser - M16A2 carry-handle mount: saddle over the handle with a slotted picatinny rail crown, clamp bolt
             through the handle's mounting hole, arched saddle washer and knurled thumbwheel underneath (M16 only)
"""
import os
import sys
import math
import random

import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_props_kit as K
from env_props_kit import (STEEL, RUBBER, GLASS, T, R, V, orient, ss, PI)

K.RES = 1024

W = 0.0240          # housing width (x)
Y_BOT = -0.0190     # base underside
Y_BASE = -0.0065    # top of the base deck behind the hood
Y_TOP = 0.0124      # hood top
Z_R = 0.0235        # rear face
Z_F = -0.0235       # front face
WIN_W, WIN_H, WIN_Y = 0.0184, 0.0148, 0.0021   # sight window (x, y extents, centre height)


def bm_from_object(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    tb = bmesh.new()
    tb.from_mesh(me)
    tb.transform(ob.matrix_world)
    bpy.data.meshes.remove(me)
    return tb


def obj_from_bm(name, tb):
    me = bpy.data.meshes.new(name)
    tb.to_mesh(me)
    tb.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def side_extrude(profile_zy, width, bevel=0.0, segs=2):
    """bmesh of a side profile [(z, y)] extruded across X (centred), edges bevelled."""
    poly = [(-z, y) for z, y in profile_zy]
    area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))
    if area < 0:
        poly = list(reversed(poly))
    tb = bmesh.new()
    f = [tb.verts.new((x, y, width / 2)) for x, y in poly]
    b = [tb.verts.new((x, y, -width / 2)) for x, y in poly]
    n = len(poly)
    tb.faces.new(f)
    tb.faces.new(list(reversed(b)))
    for i in range(n):
        j = (i + 1) % n
        tb.faces.new([f[i], b[i], b[j], f[j]])
    if bevel > 0:
        bmesh.ops.bevel(tb, geom=list(tb.edges), offset=bevel, segments=segs, profile=0.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    # extrusion axis Z -> X  (x' = z, z' = -x): rotate +90 deg about Y
    tb.transform(R('Y', 90))
    return tb


def rr_prism(w, h, depth, r, n=6, m=None):
    """Rounded-rectangle prism (w across X, h along Y) running along Z, centred."""
    pts = K.rr_points(w, h, r, n)          # XZ plane outline
    tb = bmesh.new()
    f = [tb.verts.new((x, y, depth / 2)) for x, y in pts]
    b = [tb.verts.new((x, y, -depth / 2)) for x, y in pts]
    k = len(pts)
    tb.faces.new(f)
    tb.faces.new(list(reversed(b)))
    for i in range(k):
        j = (i + 1) % k
        tb.faces.new([f[i], b[i], b[j], f[j]])
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    if m is not None:
        tb.transform(m)
    return tb


def boolean(base_bm, cutters, op='DIFFERENCE'):
    ob = obj_from_bm("bool_base", base_bm)
    cut_obs = []
    for i, c in enumerate(cutters):
        co = obj_from_bm("bool_cut%d" % i, c)
        cut_obs.append(co)
        md = ob.modifiers.new("b%d" % i, 'BOOLEAN')
        md.operation = op
        md.solver = 'EXACT'
        md.object = co
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=md.name)
    res = bm_from_object(ob)
    for o in [ob] + cut_obs:
        bpy.data.objects.remove(o, do_unlink=True)
    return res


def build():
    P = K.Prop("optic_reflex_rmr", ["optic"], edge_r=0.0007, ao_dist=0.014, cav_dist=0.0025, voxel=0.0008, streak_len=0.006,
               dust=0.0, seed=41, normal_strength=2.2, jpeg_q=88, samples=24, uv_angle=58.0, uv_margin=0.006,
               max_mb=0.75, min_q=70)
    P.node("Lens", Matrix.Identity(4))
    P.node("Clamp", Matrix.Identity(4))

    # ---------------------------------------------------------------- housing: one forged piece
    prof = [(Z_R, Y_BOT), (Z_R, -0.0094), (Z_R - 0.0032, Y_BASE), (0.0068, Y_BASE), (0.0016, 0.0072),
            (-0.0030, Y_TOP), (-0.0168, Y_TOP), (-0.0212, 0.0098), (Z_F, 0.0004), (Z_F, Y_BOT)]
    body_bm = side_extrude(prof, W, bevel=0.00075, segs=2)
    # sight window through the hood, plus a shallow chamfered lip on the objective side
    win = rr_prism(WIN_W, WIN_H, 0.050, 0.0032, n=8, m=T(0.0, WIN_Y, -0.010))
    lip = rr_prism(WIN_W + 0.0024, WIN_H + 0.0022, 0.0030, 0.0042, n=8, m=T(0.0, WIN_Y, Z_F - 0.0004))
    # battery tray pocket (top rear) and the two flank relief cuts that give the hood its RMR waist
    tray = rr_prism(0.0105, 0.0105, 0.0016, 0.0016, n=4, m=T(0.0, Y_BASE, 0.0138) @ R('X', 90))
    flank_l = rr_prism(0.0022, 0.0060, 0.0150, 0.0010, n=3, m=T(-W / 2, -0.0120, 0.0110))
    flank_r = rr_prism(0.0022, 0.0060, 0.0150, 0.0010, n=3, m=T(W / 2, -0.0120, 0.0110))
    body_bm = boolean(body_bm, [win, lip, tray, flank_l, flank_r])
    body = P.part(STEEL, sharp=34, col=[1.0, 1.0, 1.0], rust=0.0)
    body._absorb(body_bm)

    # LED emitter housing on the deck behind the window (faces the objective)
    em = P.part(STEEL, sharp=40, rust=0.0)
    em.box(0.0064, 0.0034, 0.0042, m=T(0.0, Y_BASE + 0.0016, 0.0020), bevel=0.0007, segs=2)
    em.lathe([(0.0, 0.0), (0.0011, 0.0), (0.0011, 0.0006), (0.0, 0.0007)], segs=12,
             m=orient((0.0, Y_BASE + 0.0018, -0.0001), (0, 0, -1)))
    # elevation screw in the battery tray: knurled rim + slot
    el = P.part(STEEL, sharp=40, rust=0.0)
    el.lathe([(0.0, -0.0006), (0.0036, -0.0006), (0.0036, 0.0003), (0.0031, 0.0006), (0.0, 0.0006)], segs=20,
             m=orient((0.0, Y_BASE - 0.0010, 0.0138), (0, 1, 0)))
    # windage screw on the right flank of the hood
    wd = P.part(STEEL, sharp=40, rust=0.0)
    wd.lathe([(0.0, -0.0004), (0.0030, -0.0004), (0.0030, 0.0006), (0.0026, 0.0009), (0.0, 0.0009)], segs=20,
             m=orient((W / 2 - 0.0002, -0.0024, -0.0040), (1, 0, 0)))
    # rubberised brightness buttons, one per flank
    for sx in (-1.0, 1.0):
        bt = P.part(RUBBER, sharp=50)
        bt.box(0.0016, 0.0042, 0.0062, m=T(sx * (W / 2 + 0.0005), -0.0118, 0.0110), bevel=0.0006, segs=2)

    # ---------------------------------------------------------------- objective lens (recessed, canted 4 deg)
    ln = P.part(GLASS, node="Lens", sharp=60)
    lens_m = T(0.0, WIN_Y, -0.0150) @ R('X', -4.0)
    tb = rr_prism(WIN_W + 0.0008, WIN_H + 0.0008, 0.0011, 0.0034, n=8, m=lens_m)
    ln._absorb(tb)

    # ---------------------------------------------------------------- picatinny cross-bolt clamp (rifles)
    cl = P.part(STEEL, node="Clamp", sharp=36, rust=0.0)
    cprof = [(0.0170, -0.0262), (0.0170, Y_BOT - 0.0002), (-0.0170, Y_BOT - 0.0002), (-0.0170, -0.0262)]
    cbm = side_extrude(cprof, 0.0262, bevel=0.0006, segs=2)
    # the rail channel (dovetail) underneath
    rail = rr_prism(0.0214, 0.0040, 0.040, 0.0004, n=2, m=T(0.0, -0.0266, 0.0))
    cbm = boolean(cbm, [rail])
    cl._absorb(cbm)
    # recoil lug across the channel and the clamp jaw on the left
    cl.box(0.0214, 0.0030, 0.0040, m=T(0.0, -0.0248, -0.0040), bevel=0.0004)
    cl.box(0.0030, 0.0034, 0.0300, m=T(-0.0128, -0.0262, 0.0), bevel=0.0005, segs=2)
    # cross bolt: hex nut on the right, slotted head on the left
    cl.lathe([(0.0, 0.0), (0.0034, 0.0), (0.0034, 0.0028), (0.0029, 0.0034), (0.0, 0.0034)], segs=6,
             m=orient((0.0133, -0.0240, -0.0040), (1, 0, 0), spin=0.26))
    cl.lathe([(0.0, 0.0), (0.0030, 0.0), (0.0030, 0.0016), (0.0024, 0.0022), (0.0, 0.0022)], segs=18,
             m=orient((-0.0133, -0.0240, -0.0040), (-1, 0, 0)))

    # ---------------------------------------------------------------- M16A2 carry-handle mount ("CarryRiser")
    # The RMR's clamp rides a short picatinny rail on a saddle that wraps the top of the M16A2 carry handle and is
    # drawn down by a bolt through the handle's mounting hole onto a saddle washer + knurled thumbwheel underneath.
    # All dimensions are measured on the game's M16A2 mesh in this optic frame (the hood sits at holo_pos):
    # handle flanks x -13.0 / +11.4 mm, groove floor y -40.7 mm, arched underside -47.9 mm (centre) .. -43 mm (edges),
    # mounting hole ~11 mm at (x -1.0, z -0.5). Faces that meet the handle interfere by 0.1 - 0.3 mm: zero daylight.
    P.node("CarryRiser", Matrix.Identity(4))
    H_L, H_R = -0.0129, 0.0112          # skirt inner faces (handle flanks -13.0 / +11.4 mm)
    S_L, S_R = -0.0150, 0.0134          # skirt outer faces
    DECK = -0.0300                      # saddle top = foot of the rail
    FLOOR = -0.0410                     # saddle underside inside the handle groove (floor at -40.7)
    SKIRT = -0.0422                     # skirt lower edge (flanks stay vertical down to -42 mm)
    HOLE_X, HOLE_Z = -0.0010, -0.0005
    rs = P.part(STEEL, node="CarryRiser", sharp=36, rust=0.0)
    rs.extrude([(S_L, DECK - 0.0010), (S_L + 0.0010, DECK), (S_R - 0.0010, DECK), (S_R, DECK - 0.0010), (S_R, SKIRT),
                (H_R, SKIRT), (H_R, FLOOR), (H_L, FLOOR), (H_L, SKIRT), (S_L, SKIRT)], 0.038, bevel=0.0005, segs=2)
    # picatinny rail crown (the RMR clamp channel is 21.4 mm wide), cross slots at a 10 mm pitch; the slot at z -4 mm
    # takes the clamp's recoil lug
    crown = [(-0.0080, DECK - 0.0002), (0.0080, DECK - 0.0002), (0.0080, -0.0284), (0.0106, -0.0260), (0.0106, -0.0252),
             (0.0102, -0.0248), (-0.0102, -0.0248), (-0.0106, -0.0252), (-0.0106, -0.0260), (-0.0080, -0.0284)]
    tb = bmesh.new()
    fr = [tb.verts.new((x, y, 0.021)) for x, y in crown]
    bk = [tb.verts.new((x, y, -0.021)) for x, y in crown]
    tb.faces.new(fr)
    tb.faces.new(list(reversed(bk)))
    for i in range(len(crown)):
        j = (i + 1) % len(crown)
        tb.faces.new([fr[i], bk[i], bk[j], fr[j]])
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    slots = []
    for sz in (-0.014, -0.004, 0.006, 0.016):
        sb = bmesh.new()
        bmesh.ops.create_cube(sb, size=1.0, matrix=T(0.0, -0.0234, sz) @ Matrix.Diagonal((0.026, 0.0062, 0.0052, 1.0)))
        slots.append(sb)
    tb = boolean(tb, slots)
    bmesh.ops.bevel(tb, geom=[e for e in tb.edges if e.calc_face_angle(0.0) > 0.6], offset=0.00025, segments=1,
                    profile=0.5, affect='EDGES', clamp_overlap=True)
    rail = P.part(STEEL, node="CarryRiser", sharp=36, rust=0.0)
    rail._absorb(tb)
    # clamp bolt through the handle's mounting hole
    bolt = P.part(STEEL, node="CarryRiser", sharp=40, rust=0.0)
    bolt.lathe([(0.0, 0.0), (0.0042, 0.0), (0.0042, 0.0098), (0.0, 0.0098)], segs=20,
               m=orient((HOLE_X, -0.0506, HOLE_Z), (0, 1, 0)))
    # saddle washer: its top follows the arched handle underside (y = -47.9 + 0.033 (x + 1)^2 mm) with a 0.2 - 1.0 mm bite (the arch is slightly asymmetric)
    arch = lambda x: -0.0479 + 33.0 * (x - HOLE_X) ** 2 + 0.0010
    xs = [-0.0095 + k * 0.001 for k in range(18)]
    wpoly = [(x, arch(x)) for x in xs] + [(x, arch(x) - 0.0018) for x in reversed(xs)]
    wsh = P.part(STEEL, node="CarryRiser", sharp=40, rust=0.0)
    wsh.extrude(list(reversed(wpoly)), 0.014, m=T(0.0, 0.0, HOLE_Z), bevel=0.0003, segs=1)
    # knurled thumbwheel + bolt tip under the washer
    W_TOP = arch(HOLE_X) - 0.0018
    wheel = P.part(STEEL, node="CarryRiser", sharp=40, rust=0.0)
    wheel.lathe([(0.0, 0.0), (0.0068, 0.0), (0.0072, 0.0008), (0.0072, 0.0038), (0.0068, 0.0046), (0.0, 0.0046)], segs=40,
                m=orient((HOLE_X, W_TOP - 0.0046 + 0.0001, HOLE_Z), (0, 1, 0)))
    tip = P.part(STEEL, node="CarryRiser", sharp=40, rust=0.0)
    tip.lathe([(0.0, 0.0), (0.0026, 0.0), (0.0026, 0.0008), (0.0022, 0.0012), (0.0, 0.0012)], segs=6,
              m=orient((HOLE_X, W_TOP - 0.0046 - 0.0011, HOLE_Z), (0, 1, 0)))
    wheel_idx = wheel.index
    W_MID = W_TOP - 0.0023

    body_idx = body.index
    lens_idx = ln.index
    knurl_parts = {el.index, wd.index}
    emitter_idx = em.index

    def hook(tx, a):
        tx.gnd[:] = 0.0             # hand-held: no floor grime
        tx.F["dirt"] = np.zeros(len(tx.P), np.float32)

    def post(tx, a, alb, rough, metal, hgt):
        n = len(tx.P)
        Pp = tx.P
        n_lo = tx.fbm(260.0, 3, 501)
        n_hi = tx.fbm(1900.0, 2, 502)
        # Hard-anodised 7075: near-black satin with faint blasted grain, honed bright on worn convex edges
        metal_m = (tx.surf == STEEL)
        if metal_m.any():
            # (wave F: ~22 % darker than wave E's 0.040 / bare 0.56 so the housing matches the parkerised M16 receiver
            # under a bright lamp instead of reading pale grey)
            base = np.array([0.031, 0.032, 0.034], np.float32)
            a_ = base[None, :] * (0.86 + 0.22 * n_lo[metal_m, None] + 0.10 * n_hi[metal_m, None])
            wear = np.clip(tx.conv[metal_m] * 1.6, 0, 1) * ss(0.42, 0.70, n_lo[metal_m] + 0.25 * n_hi[metal_m])
            # holster / hand wear concentrates on the hood top and the front corners
            hood = ss(0.004, 0.011, Pp[metal_m, 1]) * 0.6 + ss(-0.016, -0.023, Pp[metal_m, 2]) * 0.4
            wear = np.clip(wear * (0.55 + 0.9 * hood), 0, 1)
            bare = np.array([0.43, 0.43, 0.45], np.float32)
            a_ = a_ * (1.0 - wear[:, None]) + bare[None, :] * wear[:, None]
            # cavity grime (old lube + dust) darkens the corners a touch further
            a_ = a_ * (1.0 - 0.35 * np.clip(tx.cav[metal_m] * 1.2, 0, 1))[:, None]
            alb[metal_m] = a_
            rough[metal_m] = np.clip(0.62 + 0.10 * n_lo[metal_m] - 0.28 * wear, 0.18, 0.92)
            metal[metal_m] = np.clip(0.06 + 0.85 * wear, 0, 1)
            hgt[metal_m] = hgt[metal_m] * 0.0 + n_hi[metal_m] * 0.000012
        # knurled screw rims + driver slots
        kn = np.isin(tx.part, list(knurl_parts))
        if kn.any():
            L, LN = tx.local()
            ang = np.arctan2(L[kn, 2], L[kn, 0])
            rr = np.hypot(L[kn, 0], L[kn, 2])
            ridge = ss(0.0026, 0.0030, rr) * (0.5 + 0.5 * np.cos(ang * 36.0))
            slot = ss(0.00045, 0.00030, np.abs(L[kn, 0])) * ss(0.0028, 0.0022, rr) * ss(0.0003, 0.0006, L[kn, 1])
            hgt[kn] = hgt[kn] + ridge * 0.00012 - slot * 0.0004
            alb[kn] = alb[kn] * (1.0 - 0.6 * slot[:, None]) + ridge[:, None] * 0.05
        # thumbwheel: straight knurl round the rim (48 ridges), honed bright on the ridge tops
        wm = tx.part == wheel_idx
        if wm.any():
            dx = Pp[wm, 0] - HOLE_X
            dz = Pp[wm, 2] - HOLE_Z
            rr = np.hypot(dx, dz)
            ang = np.arctan2(dz, dx)
            band = ss(0.0062, 0.0068, rr) * ss(0.00215, 0.0015, np.abs(Pp[wm, 1] - W_MID))
            ridge = band * (0.5 + 0.5 * np.cos(ang * 48.0))
            hgt[wm] = hgt[wm] + ridge * 0.00016
            alb[wm] = alb[wm] * (1.0 - 0.35 * band[:, None] * (1.0 - ridge[:, None])) + ridge[:, None] * 0.10
            rough[wm] = np.clip(rough[wm] - 0.18 * ridge, 0.15, 1.0)
        # emitter: a tiny dark LED window in the housing face
        emm = tx.part == emitter_idx
        if emm.any():
            dd = np.hypot(Pp[emm, 0], Pp[emm, 1] - (Y_BASE + 0.0018))
            led = ss(0.0010, 0.0006, dd) * ss(0.0012, -0.0004, Pp[emm, 2])
            alb[emm] = alb[emm] * (1.0 - led[:, None]) + np.array([0.12, 0.02, 0.02], np.float32) * led[:, None]
            rough[emm] = rough[emm] * (1.0 - led) + 0.08 * led
        # rubber buttons: dark matte with a moulded grip dimple
        rb = tx.surf == RUBBER
        if rb.any():
            alb[rb] = np.array([0.030, 0.030, 0.032], np.float32) * (0.9 + 0.2 * n_lo[rb, None])
            rough[rb] = 0.82
            metal[rb] = 0.0
            hgt[rb] = n_hi[rb] * 0.000015
        # objective glass: dark amber-cyan AR coating (the game draws it transparent; this is its tint reference)
        lm = tx.part == lens_idx
        if lm.any():
            alb[lm] = np.array([0.10, 0.16, 0.15], np.float32)
            rough[lm] = 0.04
            metal[lm] = 0.0
            hgt[lm] = 0.0
        return alb, rough, metal, hgt

    P.hook = hook
    P.opts["post"] = post
    return P


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.join(K.REPO, "assets", "models")
    use_cache, samples = True, None
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--out":
            out_dir = argv[i + 1]
            i += 1
        elif a == "--nocache":
            use_cache = False
        elif a == "--samples":
            samples = int(argv[i + 1])
            i += 1
        i += 1
    try:
        sys.stdout.reconfigure(line_buffering=True)
    except Exception:
        pass
    tex_dir = os.path.join(K.SCRATCH, "tex")
    cache_dir = os.path.join(K.SCRATCH, "cache")
    for d in (out_dir, tex_dir, cache_dir):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(77)
    prop = build()
    if samples:
        prop.opts["samples"] = samples
    prop.finish(out_dir, tex_dir, cache_dir, use_cache)
    print("SUMMARY", prop.name, prop.info)
    print("=== OPTIC BUILT ===")


if __name__ == "__main__":
    main()
