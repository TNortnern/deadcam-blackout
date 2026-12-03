#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - torn wound stumps for dismemberment (Blender 5.3 headless).

    blender -b -P tools/build_wound_stumps.py -- [--out DIR] [--nocache] [--samples N]

Builds assets/models/wound_neck_stump.glb with the photoreal prop pipeline in tools/env_props_kit.py (Cycles data
bakes + numpy compositing -> albedo / normal / ORM, one 1024 px atlas). Every texel is painted from 3D anatomy masks
(not tiling photos), so the cross-section lines up with the sculpted geometry.

The cut face is sculpted, not painted: a ragged concave bowl where the severed muscle groups retract unevenly (each
group bulges on its own, fascia grooves between them, domain-warped so they never tile), a proud skin lip, the bones
and airway recessed in their own pockets, and dark wet clots heaped on it. Blood on the skin is an irregular soaked
band under the torn rim, never painted rivulets.

Stump space (metres): +Y runs out of the body along the severed bone (the cut face sits at y ~ 0), +Z is the front
of the neck (ZombieAI turns it to face the character's front). Nodes:
  * Body       - decapitation stump, neck radius ~58 mm: ragged torn skin collar with a hanging flap and blood runs,
                 yellow subcutaneous fat at the torn edge, wet dark-crimson striated muscle cross-section (fascicle
                 bundles + pale fascia sheets + clots), the off-centre cervical vertebra (body, lamina ring around the
                 spinal canal with the cord stub, spinous and transverse processes), the trachea (cartilage ring around a
                 dark lumen) and the flattened oesophagus.
  * LimbStump  - arm / leg stump, radius ~45 mm: uneven angled cut through the muscle, a ragged dark torn skin rim
                 tucking into the sleeve, a splintered cortical bone ring around dark red marrow with a long fractured
                 shard (and a short one) torn up out of the shaft wall.
  * LimbStumpB - a second limb stump: tilted the other way, bone off-centre toward the back, its own clots, muscle
                 groups and a single bent splinter, so two severed limbs never look identical. ZombieAI scales all to
                 the limb (alternating per limb).
"""
import os
import sys
import math
import random

import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_props_kit as K
from env_props_kit import (LEATHER, RUBBER, PLASTER, T, R, V, orient, ss, PI)

K.RES = 1024     # 1024 px: the cut face is seen up close on every decapitation
LIMB_X = 0.25           # the limb stumps are modelled beside the neck one (their node pivots sit there)
LIMB_XB = 0.40          # second limb stump variant (LimbStumpB)

# anatomy anchors (neck)
VERT_C = (0.004, -0.016)      # vertebral body centre (x, z)
CANAL_C = (0.004, -0.031)     # spinal canal centre
TRACH_C = (-0.002, 0.034)     # trachea centre
ESO_C = (0.0, 0.019)          # oesophagus centre
BONE_C = (LIMB_X + 0.003, -0.002)   # limb bone centre
BONE_CB = (LIMB_XB - 0.004, 0.005)  # variant B: the bone sits off-centre toward the back
# Cut-plane tilt (dy/dx, dy/dz) + undulation: a limb torn off by a round / blade never leaves a flat, square end
TILT = {"neck": (0.0, 0.0, 0.0), "limb": (0.26, 0.10, 0.0040), "limbB": (-0.18, -0.30, 0.0052)}


def n1(x, s=0.0):
    return noise.noise(Vector((x, s * 1.37 + 0.5, s * 0.71 + 0.2)))


def ring_radius(th, rx, rz, seed):
    r = 1.0 / math.sqrt((math.cos(th) / rx) ** 2 + (math.sin(th) / rz) ** 2)
    c, s = math.cos(th), math.sin(th)
    return r * (1.0 + 0.035 * noise.noise(Vector((c * 1.6, s * 1.6, seed))) + 0.015 * noise.noise(Vector((c * 4.1, s * 4.1, seed + 3.0))))


def cells(x, z, scale, seed):
    """2D jittered cell noise: (d1, d2, id) - muscle groups / fascicle bundles (numpy arrays)."""
    X = np.asarray(x, np.float64) * scale
    Z = np.asarray(z, np.float64) * scale
    ix = np.floor(X).astype(np.int64)
    iz = np.floor(Z).astype(np.int64)
    d1 = np.full(X.shape, 9.0)
    d2 = np.full(X.shape, 9.0)
    cid = np.zeros(X.shape)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx_ = ix + ox
            cz_ = iz + oy
            hx = K._hash(cx_, cz_, np.zeros_like(cx_), seed)
            hz = K._hash(cx_, cz_, np.ones_like(cx_), seed + 3)
            px = cx_ + 0.1 + 0.8 * hx
            pz = cz_ + 0.1 + 0.8 * hz
            d = np.hypot(px - X, pz - Z)
            closer = d < d1
            d2 = np.where(closer, d1, np.minimum(d2, d))
            cid = np.where(closer, hx * 0.7 + hz * 0.3, cid)
            d1 = np.where(closer, d, d1)
    return d1, d2, cid


GROUP_SCALE = 62.0      # muscle groups ~16 mm, each wrapped in fascia (geometry grooves + texture sheets line up)
# Anatomy pits: (x, z, radius) of the structures the muscle shrinks back from (they sit recessed in a pocket)
PITS = {"neck": [(VERT_C[0], VERT_C[1], 0.0125), (CANAL_C[0], CANAL_C[1], 0.0105), (TRACH_C[0], TRACH_C[1], 0.0110),
                 (ESO_C[0], ESO_C[1], 0.0088)],
        "limb": [(BONE_C[0], BONE_C[1], 0.0135)],
        "limbB": [(BONE_CB[0], BONE_CB[1], 0.0130)]}
# Dark wet clots: lumps of congealed blood on the cut (x, z, radius, height), local to each stump's centre
CLOTS = {"neck": [(-0.026, 0.004, 0.0085, 0.0026), (0.021, 0.022, 0.0060, 0.0019), (-0.010, -0.040, 0.0070, 0.0022),
                  (0.034, -0.012, 0.0050, 0.0016)],
         "limb": [(-0.018, 0.012, 0.0065, 0.0022), (0.020, -0.016, 0.0055, 0.0018)],
         "limbB": [(0.017, 0.018, 0.0075, 0.0026), (-0.022, -0.010, 0.0050, 0.0017), (0.004, -0.030, 0.0045, 0.0015)]}


def tilt_y(xl, zl, key, seed):
    """The (uneven) cut plane of a limb stump at local (x, z)."""
    sx, sz, und = TILT[key]
    if und == 0.0:
        return 0.0
    return sx * xl + sz * zl + und * noise.noise(Vector((xl * 34.0, zl * 34.0, seed + 41.0)))


def group_warp(xl, zl):
    """Analytic domain warp of the muscle-group cells (same in the geometry and the texture): irregular groups, never
    a regular polygon tiling."""
    wx = xl + 0.0042 * np.sin(zl * 230.0 + 1.3) + 0.0030 * np.sin(xl * 310.0 + zl * 120.0 + 0.7)
    wz = zl + 0.0042 * np.sin(xl * 210.0 + 2.1) + 0.0030 * np.sin(zl * 290.0 - xl * 140.0 + 0.2)
    return wx, wz


def face_y(x, z, seed, cx=0.0, rx=0.058, rz=0.054, key="neck"):
    """Height of the muscle cross-section: a ragged concave cut - the severed muscle groups retract unevenly into the
    stump (each group bulging on its own, fascia grooves between them), the skin edge stands proud as a lip, the bones
    and airway sit recessed in pockets and dark clots pile on the low side."""
    xl, zl = x - cx, z
    rn = math.hypot(xl / rx, zl / rz)
    y = -0.0052 * (1.0 - min(rn, 1.0) ** 2)
    wx, wz = group_warp(np.array([xl]), np.array([zl]))
    d1, d2, cid = cells(wx, wz, GROUP_SCALE, int(seed * 7) + 3)
    edge = float(d2[0] - d1[0])
    y += 0.0030 * ss(0.0, 0.42, edge) * (0.45 + 0.9 * float(cid[0])) - 0.0012
    y += 0.0017 * noise.noise(Vector((x * 52.0, z * 52.0, seed))) + 0.0008 * noise.noise(Vector((x * 150.0, z * 150.0, seed + 7.0)))
    y += 0.0030 * ss(0.78, 1.0, rn)
    y += tilt_y(xl, zl, key, seed)
    for px, pz, pr in PITS[key]:
        d = math.hypot(x - px, z - pz)
        y -= 0.0072 * ss(pr + 0.0045, pr - 0.0008, d)
    for qx, qz, qr, qh in CLOTS[key]:
        d = math.hypot(xl - qx, zl - qz)
        y += qh * ss(qr, 0.0, d) ** 0.7
    return y


def collar_and_face(part_skin, part_face, cx, rx, rz, seed, n_th=96, key="neck"):
    """Torn skin collar (outside wall, ragged rim, inner torn edge) + the cut face disc, as two parts."""
    bm_s = bmesh.new()
    bm_f = bmesh.new()
    rings_th = []
    for i in range(n_th):
        th = 2 * PI * i / n_th
        c, s = math.cos(th), math.sin(th)
        R0 = ring_radius(th, rx, rz, seed)
        # ragged torn rim: lumpy height, sharp tears, and one hanging flap that curls out and down
        jag = 0.55 * noise.noise(Vector((c * 2.3, s * 2.3, seed + 11.0))) + 0.30 * noise.noise(Vector((c * 7.0, s * 7.0, seed + 13.0))) \
            + 0.15 * noise.noise(Vector((c * 19.0, s * 19.0, seed + 17.0)))
        ytop = 0.0042 + 0.0070 * jag + tilt_y(R0 * c, R0 * s, key, seed)
        flap = max(0.0, math.cos(th - 2.1)) ** 6        # hangs on the front-left
        ytop -= flap * 0.012
        if key == "neck":
            # (wave F) a torn neck, not a puck: in profile the collar rim rises in 6-7 ragged tongues of skin of
            # uneven height, split by deep V tears, so the side silhouette reads scalloped and torn instead of a level
            # round rim. The tongues are pointed (|sin|^2.4) and their spacing wanders (phase noise).
            ph = th * 3.25 + 1.9 * noise.noise(Vector((c * 1.3, s * 1.3, seed + 29.0)))
            lobe = abs(math.sin(ph)) ** 2.4
            tongue_h = 0.0105 + 0.0060 * noise.noise(Vector((c * 2.7, s * 2.7, seed + 31.0)))
            ytop += tongue_h * (lobe - 0.42) + 0.0030 * noise.noise(Vector((c * 11.0, s * 11.0, seed + 37.0)))
        flare = 0.0016 + 0.0042 * max(0.0, jag) + flap * 0.010
        rin = R0 - 0.0032
        xin, zin = cx + rin * c, rin * s
        yedge = face_y(xin, zin, seed, cx, rx, rz, key)
        ytop = max(ytop, yedge + 0.0018)
        # the wall under the torn rim tucks in (a rounded, retracted skin edge sinking into the body / sleeve), never
        # a straight drum standing proud of the collar
        yb = min(ytop - 0.012 - flap * 0.004, -0.004)
        prof = [(R0 * 0.70, yb - 0.050), (R0 * 0.86, yb - 0.030), (R0 * 0.965, yb - 0.012), (R0, ytop - 0.012 - flap * 0.004),
                (R0 + flare * 0.55, ytop - 0.0028), (R0 + flare, ytop), (R0 + flare * 0.6 - 0.0018, ytop + 0.0006),
                (rin + 0.0006, ytop - 0.0012), (rin, yedge + 0.0004)]
        rings_th.append([(cx + r * c, y, r * s) for r, y in prof])
    nv = len(rings_th[0])
    vs = [[bm_s.verts.new(p) for p in ring] for ring in rings_th]
    for i in range(n_th):
        i2 = (i + 1) % n_th
        for j in range(nv - 1):
            bm_s.faces.new([vs[i][j], vs[i][j + 1], vs[i2][j + 1], vs[i2][j]])
    # cut face: polar grid out to the inner torn edge
    n_r = 26
    centre = bm_f.verts.new((cx, face_y(cx, 0.0, seed, cx, rx, rz, key), 0.0))
    grid = []
    for i in range(n_th):
        th = 2 * PI * i / n_th
        c, s = math.cos(th), math.sin(th)
        rin = ring_radius(th, rx, rz, seed) - 0.0032
        row = []
        for k in range(1, n_r + 1):
            r = rin * (k / n_r) ** 0.85
            x, z = cx + r * c, r * s
            row.append(bm_f.verts.new((x, face_y(x, z, seed, cx, rx, rz, key) + (0.0004 if k == n_r else 0.0), z)))
        grid.append(row)
    for i in range(n_th):
        i2 = (i + 1) % n_th
        bm_f.faces.new([centre, grid[i2][0], grid[i][0]])
        for k in range(n_r - 1):
            bm_f.faces.new([grid[i][k], grid[i2][k], grid[i2][k + 1], grid[i][k + 1]])
    bmesh.ops.recalc_face_normals(bm_s, faces=list(bm_s.faces))
    # the collar is an open tube: make sure its normals face outward (sample the bottom ring)
    f0 = bm_s.faces[0]
    f0.normal_update()
    cen = f0.calc_center_median()
    if f0.normal.dot(Vector((cen.x - cx, 0.0, cen.z))) < 0.0:
        bmesh.ops.reverse_faces(bm_s, faces=list(bm_s.faces))
    for f in bm_f.faces:
        f.normal_update()
    if sum(f.normal.y for f in bm_f.faces) < 0.0:
        bmesh.ops.reverse_faces(bm_f, faces=list(bm_f.faces))
    part_skin._absorb(bm_s)
    part_face._absorb(bm_f)


def jag_top(part, centre, amp, seed, above=0.002):
    """Splinter the top of a lathed bone: vertices above the cut get a ragged height."""
    for v in part.bm.verts:
        if v.co.y > above:
            d = Vector((v.co.x - centre[0], 0.0, v.co.z - centre[1]))
            a = math.atan2(d.z, d.x)
            v.co.y += amp * (0.6 * noise.noise(Vector((math.cos(a) * 3.0, math.sin(a) * 3.0, seed))) +
                             0.4 * noise.noise(Vector((math.cos(a) * 9.0, math.sin(a) * 9.0, seed + 2.0))))


def splinter(part, base, ang, length, w, t, lean, twist, y0=0.0):
    """A jagged, tapering, flattened cortical bone splinter rising out of the cut at `base` (x, z), leaning outward
    `lean` degrees toward angle `ang` (rad) and twisted `twist` degrees: its section shrinks to a ragged point."""
    tb = bmesh.new()
    n_l, n_s = 9, 6
    rings = []
    for i in range(n_l + 1):
        u = i / n_l
        wid = w * (1.0 - u) ** 0.8 + 0.00025
        thk = t * (1.0 - 0.75 * u) + 0.0002
        ring = []
        for j in range(n_s):
            a = 2 * PI * j / n_s
            # an irregular, faceted (fractured) cross-section, never a smooth tube
            rr = 1.0 + 0.22 * noise.noise(Vector((i * 0.9, j * 1.7, ang * 3.0)))
            ring.append(tb.verts.new((math.cos(a) * wid * 0.5 * rr, u * length - 0.006, math.sin(a) * thk * 0.5 * rr)))
        rings.append(ring)
    tip = tb.verts.new((0.0006, length - 0.006 + 0.0012, 0.0))
    for i in range(n_l):
        for j in range(n_s):
            j2 = (j + 1) % n_s
            tb.faces.new([rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]])
    for j in range(n_s):
        tb.faces.new([rings[n_l][j], rings[n_l][(j + 1) % n_s], tip])
    tb.faces.new(list(reversed(rings[0])))
    # bend: the splinter curls outward as it rises
    for v in tb.verts:
        u = max(v.co.y, 0.0) / length
        v.co.x += 0.0035 * u * u
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    m = T(base[0], y0, base[1]) @ R('Y', -math.degrees(ang)) @ R('Z', -lean) @ R('Y', twist)
    part._absorb(tb, m)


def build():
    P = K.Prop("wound_neck_stump", ["wound"], edge_r=0.0008, ao_dist=0.03, cav_dist=0.004, voxel=0.001, streak_len=0.01,
               dust=0.0, seed=23, normal_strength=3.4, jpeg_q=95, samples=24, uv_angle=60.0, uv_margin=0.006,
               max_mb=0.98, min_q=80)
    P.node("LimbStump", T(LIMB_X, 0.0, 0.0))

    # ------------------------------------------------------------------ neck
    skin = P.part(LEATHER, sharp=70)
    face = P.part(RUBBER, sharp=70)
    collar_and_face(skin, face, 0.0, 0.060, 0.054, 3.0)
    vb = P.part(PLASTER, sharp=55)                  # vertebral body: rounded oval column, cut top slightly domed
    DROP = -0.0100     # cut bone and airway sit recessed below the retracting muscle, in their own pockets
    vb.lathe([(0.0102, -0.0045), (0.0102, 0.0006), (0.0096, 0.0036), (0.0078, 0.0054), (0.0042, 0.0062), (0.0, 0.0064)], segs=22,
             m=T(VERT_C[0], DROP, VERT_C[1]) @ R('Y', 18.0) @ Matrix.Diagonal((1.16, 1.0, 0.92, 1.0)))
    jag_top(vb, VERT_C, 0.0012, 5.0, above=0.002 + DROP)
    lam = P.part(PLASTER, sharp=55)                 # lamina ring around the spinal canal, floor = cord stub
    lam.lathe([(0.0096, -0.0045), (0.0092, 0.0026), (0.0083, 0.0041), (0.0061, 0.0041), (0.0053, 0.0029), (0.0051, -0.0026),
               (0.0, -0.0026)], segs=20, m=T(CANAL_C[0], DROP, CANAL_C[1]) @ Matrix.Diagonal((1.12, 1.0, 0.95, 1.0)))
    jag_top(lam, CANAL_C, 0.0008, 9.0, above=0.002 + DROP)
    lam.box(0.0042, 0.0058, 0.0110, m=T(CANAL_C[0] + 0.0004, 0.0004 + DROP, CANAL_C[1] - 0.0128) @ R('Y', -6.0), bevel=0.0012, segs=2)
    for sx in (-1.0, 1.0):
        lam.box(0.0105, 0.0042, 0.0048, m=T(VERT_C[0] + sx * 0.0150, 0.0002 + DROP, VERT_C[1] - 0.0055) @ R('Y', sx * 14.0), bevel=0.0012, segs=2)
    tr = P.part(PLASTER, sharp=60)                  # trachea: cartilage ring around a dark lumen
    tr.lathe([(0.0099, -0.0045), (0.0097, 0.0038), (0.0091, 0.0053), (0.0075, 0.0053), (0.0068, 0.0040), (0.0067, -0.0120),
              (0.0060, -0.0200), (0.0, -0.0215)], segs=22, m=T(TRACH_C[0], DROP * 0.9, TRACH_C[1]) @ Matrix.Diagonal((1.08, 1.0, 0.92, 1.0)))
    es = P.part(RUBBER, sharp=60)                   # oesophagus: flattened muscular tube, collapsed slit lumen
    es.lathe([(0.0078, -0.0040), (0.0074, 0.0006), (0.0055, 0.0019), (0.0028, 0.0024), (0.0, 0.0025)], segs=18,
             m=T(ESO_C[0], DROP * 0.75, ESO_C[1]) @ Matrix.Diagonal((1.0, 1.0, 0.42, 1.0)))

    # ------------------------------------------------------------------ limb
    lskin = P.part(LEATHER, node="LimbStump", sharp=70)
    lface = P.part(RUBBER, node="LimbStump", sharp=70)
    collar_and_face(lskin, lface, LIMB_X, 0.046, 0.043, 8.0, n_th=72, key="limb")
    bn = P.part(PLASTER, node="LimbStump", sharp=55)
    tya = tilt_y(BONE_C[0] - LIMB_X, BONE_C[1], "limb", 8.0)
    bn.lathe([(0.0126, -0.0045), (0.0124, 0.0040), (0.0119, 0.0082), (0.0108, 0.0098), (0.0081, 0.0090), (0.0073, 0.0070),
              (0.0071, 0.0030), (0.0, 0.0026)], segs=28, m=T(BONE_C[0], -0.0045 + tya, BONE_C[1]))
    jag_top(bn, BONE_C, 0.0050, 14.0, above=-0.0010 + tya)
    # a long splinter of cortical bone torn up out of the shaft wall (front-right), bent and flattened, and a short one
    sh = P.part(PLASTER, node="LimbStump", sharp=50)
    splinter(sh, (BONE_C[0] + 0.0084, BONE_C[1] + 0.0042), 0.40, 0.038, 0.0060, 0.0026, 15.0, 8.0, y0=tya)
    sh2 = P.part(PLASTER, node="LimbStump", sharp=50)
    splinter(sh2, (BONE_C[0] - 0.0090, BONE_C[1] - 0.0030), 3.55, 0.017, 0.0040, 0.0020, 12.0, 27.0, y0=tya)

    # ------------------------------------------------------------------ limb variant B (different tear, bone and clots)
    P.node("LimbStumpB", T(LIMB_XB, 0.0, 0.0))
    bskin = P.part(LEATHER, node="LimbStumpB", sharp=70)
    bface = P.part(RUBBER, node="LimbStumpB", sharp=70)
    collar_and_face(bskin, bface, LIMB_XB, 0.045, 0.044, 17.0, n_th=72, key="limbB")
    tyb = tilt_y(BONE_CB[0] - LIMB_XB, BONE_CB[1], "limbB", 17.0)
    bnb = P.part(PLASTER, node="LimbStumpB", sharp=55)
    bnb.lathe([(0.0120, -0.0045), (0.0118, 0.0030), (0.0112, 0.0060), (0.0098, 0.0072), (0.0076, 0.0066), (0.0068, 0.0050),
               (0.0066, 0.0020), (0.0, 0.0016)], segs=28,
              m=T(BONE_CB[0], -0.0045 + tyb, BONE_CB[1]) @ Matrix.Diagonal((1.0, 1.0, 0.86, 1.0)))
    jag_top(bnb, BONE_CB, 0.0050, 31.0, above=-0.0010 + tyb)
    shb = P.part(PLASTER, node="LimbStumpB", sharp=50)
    splinter(shb, (BONE_CB[0] - 0.0070, BONE_CB[1] + 0.0060), 2.3, 0.031, 0.0062, 0.0024, 17.0, 15.0, y0=tyb)

    idx = dict(skin=skin.index, face=face.index, vb=vb.index, lam=lam.index, tr=tr.index, es=es.index,
               lskin=lskin.index, lface=lface.index, bn=bn.index, sh=sh.index, sh2=sh2.index,
               bskin=bskin.index, bface=bface.index, bnb=bnb.index, shb=shb.index)

    def hook(tx, a):
        tx.gnd[:] = 0.0
        tx.F["dirt"] = np.zeros(len(tx.P), np.float32)

    def cells(x, z, scale, seed):
        """2D jittered cell noise: (d1, d2, id) - fascicle bundles."""
        X = x * scale
        Z = z * scale
        ix = np.floor(X).astype(np.int64)
        iz = np.floor(Z).astype(np.int64)
        d1 = np.full(len(x), 9.0)
        d2 = np.full(len(x), 9.0)
        cid = np.zeros(len(x))
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                cx_ = ix + ox
                cz_ = iz + oy
                hx = K._hash(cx_, cz_, np.zeros_like(cx_), seed)
                hz = K._hash(cx_, cz_, np.ones_like(cx_), seed + 3)
                px = cx_ + 0.1 + 0.8 * hx
                pz = cz_ + 0.1 + 0.8 * hz
                d = np.hypot(px - X, pz - Z)
                closer = d < d1
                d2 = np.where(closer, d1, np.minimum(d2, d))
                cid = np.where(closer, hx * 0.7 + hz * 0.3, cid)
                d1 = np.where(closer, d, d1)
        return d1, d2, cid

    def C3(r, g, b):
        return np.array([r, g, b], np.float32)

    def post(tx, a, alb, rough, metal, hgt):
        n = len(tx.P)
        Pp = tx.P
        x, y, z = Pp[:, 0], Pp[:, 1], Pp[:, 2]
        part = tx.part
        metal[:] = 0.0
        nA = tx.fbm(140.0, 3, 701)
        nB = tx.fbm(520.0, 2, 702)
        nC = tx.fbm(45.0, 3, 703)
        limbA = np.isin(part, [idx["lskin"], idx["lface"], idx["bn"], idx["sh"], idx["sh2"]])
        limbB = np.isin(part, [idx["bskin"], idx["bface"], idx["bnb"], idx["shb"]])
        limb = limbA | limbB
        xr = np.where(limbA, x - LIMB_X, np.where(limbB, x - LIMB_XB, x))
        # measure heights from each limb's (tilted) cut plane, so the masks below follow the uneven cut
        y = y.copy()
        for msk, key_, sd in ((limbA, "limb", 8.0), (limbB, "limbB", 17.0)):
            if msk.any():
                y[msk] -= np.array([tilt_y(float(a_), float(b_), key_, sd) for a_, b_ in zip(xr[msk], z[msk])])
        # the bones / airway were dropped into their pockets: their masks below are authored in the undropped frame
        yl = y.copy()
        for pk, off in (("vb", 0.0100), ("lam", 0.0100), ("tr", 0.0090), ("es", 0.0075), ("bn", 0.0045), ("bnb", 0.0045)):
            yl = np.where(part == idx[pk], y + off, yl)
        # ---------------------------------------------------------------- muscle cross-section
        fm = np.isin(part, [idx["face"], idx["lface"], idx["bface"]])
        if fm.any():
            xx, zz = xr[fm], z[fm]
            d1, d2, cid = cells(xx, zz, 260.0, 11)          # fascicle bundles ~4 mm
            # muscle groups: the same cells the geometry bulges / grooves along (neck seed 24, limb seed 59)
            lf = limb[fm]
            lfb = limbB[fm]
            gx, gz = group_warp(xx, zz)
            D1n, D2n, gidn = cells(gx, gz, GROUP_SCALE, 24)
            D1l, D2l, gidl = cells(gx, gz, GROUP_SCALE, 59)
            D1b, D2b, gidb = cells(gx, gz, GROUP_SCALE, 122)
            D1l, D2l, gidl = np.where(lfb, D1b, D1l), np.where(lfb, D2b, D2l), np.where(lfb, gidb, gidl)
            D1 = np.where(lf, D1l, D1n)
            D2 = np.where(lf, D2l, D2n)
            gid = np.where(lf, gidl, gidn)
            fasc_line = ss(0.07, 0.015, d2 - d1) * (0.35 + 0.65 * nB[fm])   # thin, broken bundle borders
            # pale glistening fascia sheets in the grooves between groups (broken, not drawn lines)
            fascia = ss(0.06, 0.012, D2 - D1) * ss(0.42, 0.70, nA[fm])
            shade = 0.80 + 0.30 * cid + 0.20 * (nA[fm] - 0.5)
            col = C3(0.30, 0.034, 0.030)[None, :] * shade[:, None]
            col = col * (1.0 - 0.18 * gid[:, None]) + C3(0.12, 0.012, 0.01)[None, :] * 0.0
            col = col * (1.0 - 0.32 * fasc_line[:, None]) + C3(0.30, 0.05, 0.045)[None, :] * 0.32 * fasc_line[:, None]
            col = col * (1.0 - 0.38 * fascia[:, None]) + C3(0.46, 0.27, 0.24)[None, :] * 0.38 * fascia[:, None]
            # fine fibre speckle (end-on muscle fibres)
            col = col * (0.88 + 0.24 * nB[fm, None])
            # clots: the sculpted lumps (CLOTS) plus thin congealed films, glossy black-red, no painted drips
            lump = np.zeros(len(xx))
            for key_, lst in (("neck", CLOTS["neck"]), ("limb", CLOTS["limb"]), ("limbB", CLOTS["limbB"])):
                sel = (lf & ~lfb) if key_ == "limb" else (lfb if key_ == "limbB" else ~lf)
                for qx, qz, qr, qh in lst:
                    dq = np.hypot(xx - qx, zz - qz) / qr
                    lump = np.maximum(lump, sel * ss(1.25 + 0.3 * (nB[fm] - 0.5), 0.55, dq))
            clot = np.clip(np.maximum(lump, ss(0.56, 0.72, nC[fm] + 0.12 * nB[fm]) * 0.8), 0, 1)
            col = col * (1.0 - 0.85 * clot[:, None]) + C3(0.085, 0.010, 0.009)[None, :] * 0.85 * clot[:, None]
            # subcutaneous fat band where the face meets the torn skin
            rr = np.hypot(xx, zz)
            rim_r = np.where(limb[fm], 0.042, 0.054)
            fat = ss(rim_r - 0.0055, rim_r - 0.0012, rr) * (0.45 + 0.55 * nA[fm])
            fat_col = C3(0.66, 0.50, 0.28) * (0.8 + 0.3 * nB[fm, None]) * (1.0 - 0.45 * ss(0.45, 0.7, nC[fm]))[:, None]
            col = col * (1.0 - 0.7 * fat[:, None]) + fat_col * (0.7 * fat * (1.0 - clot))[:, None]
            # severed vessels: a few dark open lumens and pale artery walls
            vd1, vd2, vid = cells(xx, zz, 120.0, 31)
            vessel = (vid > 0.86) * ss(0.16, 0.08, vd1)
            vwall = (vid > 0.86) * ss(0.24, 0.16, vd1) * (1.0 - vessel)
            col = col * (1.0 - vessel[:, None]) + C3(0.05, 0.006, 0.006)[None, :] * vessel[:, None]
            col = col * (1.0 - 0.6 * vwall[:, None]) + C3(0.62, 0.36, 0.33)[None, :] * 0.6 * vwall[:, None]
            alb[fm] = np.clip(col, 0, 1)
            rough[fm] = np.clip(0.30 + 0.12 * nA[fm] - 0.14 * clot + 0.12 * fascia + 0.08 * fat, 0.12, 0.8)
            # high-relief detail for the baked normal map: fibre grain, bundle ridges, wet clot crust, torn fibre ends
            fibre = (nB[fm] - 0.5) * 0.00016 + (tx.fbm(900.0, 2, 711)[fm] - 0.5) * 0.00012
            groove = (0.05 - np.minimum(D2 - D1, 0.05)) * -0.0040 * (0.4 + 0.6 * nA[fm])
            hgt[fm] = (fascia * 0.00035 + groove + (0.06 - np.minimum(d2 - d1, 0.06)) * -0.0020 + clot * 0.0009 * (0.6 + 0.4 * nB[fm])
                       + (cid - 0.5) * 0.00025 + fibre - vessel * 0.0006)
        # ---------------------------------------------------------------- bone (vertebra, lamina, limb shaft)
        bm_ = np.isin(part, [idx["vb"], idx["lam"], idx["bn"], idx["bnb"], idx["sh"], idx["sh2"], idx["shb"]])
        if bm_.any():
            top = ss(0.0010, 0.0030, yl[bm_]) * ss(0.4, 0.8, tx.N[bm_, 1])
            pores_d1, pores_d2, pid = cells(xr[bm_] + yl[bm_] * 0.3, z[bm_], 900.0, 41)
            # splinters: fractured cortical bone, ivory above the cut, blood-soaked only at the root
            shm = np.isin(part[bm_], [idx["sh"], idx["sh2"], idx["shb"]])
            top = np.where(shm, ss(0.0005, 0.0050, yl[bm_]), top)
            pore = ss(0.30, 0.12, pores_d1) * top
            # cut cortical bone: ivory-yellow, never paper white, smeared with blood and marrow fat
            col = C3(0.55, 0.46, 0.34)[None, :] * (0.80 + 0.22 * nA[bm_, None])
            col = col * (1.0 - 0.55 * pore[:, None]) + C3(0.48, 0.20, 0.15)[None, :] * 0.55 * pore[:, None]
            # blood soaks the bone where it meets the muscle and runs into the porous cut
            soak = np.clip(ss(0.0030, -0.0025, yl[bm_]) * 0.9 + ss(0.40, 0.70, nC[bm_]) * 0.65 + ss(0.55, 0.8, nB[bm_]) * 0.35, 0, 1)
            col = col * (1.0 - soak[:, None] * 0.85) + C3(0.26, 0.035, 0.03)[None, :] * (soak * 0.85)[:, None]
            alb[bm_] = np.clip(col, 0, 1)
            rough[bm_] = np.clip(0.52 - 0.20 * soak + 0.10 * pore, 0.15, 0.85)
            hgt[bm_] = -pore * 0.00045 + (nB[bm_] - 0.5) * 0.00014
            # spinal canal floor: the cord stub (pale grey-pink) inside a dark ring
            lm = part == idx["lam"]
            if lm.any():
                dc = np.hypot((x[lm] - CANAL_C[0]) / 1.12, (z[lm] - CANAL_C[1]) / 0.95)
                floor = ss(-0.0018, -0.0024, yl[lm])
                cord = ss(0.0040, 0.0034, dc) * floor
                dark = ss(0.0034, 0.0042, dc) * floor + ss(0.0050, 0.0054, dc) * ss(0.0025, -0.0015, yl[lm]) * (dc < 0.0056)
                ca = alb[lm]
                ca = ca * (1.0 - dark[:, None]) + C3(0.08, 0.012, 0.012)[None, :] * dark[:, None]
                ca = ca * (1.0 - cord[:, None]) + (C3(0.64, 0.50, 0.46) * (0.9 + 0.2 * nA[lm, None]))* cord[:, None]
                alb[lm] = ca
                rough[lm] = np.where(cord > 0.5, 0.38, rough[lm])
            # limb marrow
            bl = np.isin(part, [idx["bn"], idx["bnb"]])
            if bl.any():
                bcx = np.where(part[bl] == idx["bnb"], BONE_CB[0], BONE_C[0])
                bcz = np.where(part[bl] == idx["bnb"], BONE_CB[1], BONE_C[1])
                db = np.hypot(x[bl] - bcx, z[bl] - bcz)
                marrow = ss(0.0074, 0.0066, db) * ss(0.0020, 0.0032, yl[bl] + 0.003)
                mc = C3(0.42, 0.07, 0.05) * (0.7 + 0.5 * nB[bl, None])
                alb[bl] = alb[bl] * (1.0 - marrow[:, None]) + mc * marrow[:, None]
                rough[bl] = rough[bl] * (1.0 - marrow) + 0.30 * marrow
                hgt[bl] = hgt[bl] + marrow * (nB[bl] - 0.5) * 0.0004
        # ---------------------------------------------------------------- trachea
        tm = part == idx["tr"]
        if tm.any():
            dt = np.hypot((x[tm] - TRACH_C[0]) / 1.08, (z[tm] - TRACH_C[1]) / 0.92)
            lip = ss(0.0030, 0.0046, yl[tm])
            inner = (dt < 0.0072) & (yl[tm] < 0.0045)
            # cut cartilage: dull pinkish grey and blood-soaked, sunk in its pocket (a clean white ring read as a glyph)
            col = C3(0.52, 0.42, 0.39)[None, :] * (0.80 + 0.22 * nA[tm, None])
            tsoak = ss(0.42, 0.72, nC[tm] + 0.25 * nB[tm])
            col = col * (1.0 - 0.6 * tsoak[:, None]) + C3(0.24, 0.04, 0.035)[None, :] * 0.6 * tsoak[:, None]
            col = col * (1.0 - 0.25 * (1.0 - lip)[:, None]) + C3(0.45, 0.08, 0.07)[None, :] * 0.25 * (1.0 - lip)[:, None]
            # lumen: pink mucosa darkening to black as it goes down
            depth = ss(0.002, -0.016, yl[tm])
            muc = C3(0.46, 0.17, 0.15) * (1.0 - 0.92 * depth[:, None])
            col = np.where(inner[:, None], muc, col)
            alb[tm] = np.clip(col, 0, 1)
            rough[tm] = np.where(inner, 0.26, 0.38)
            # cartilage rings show as faint ridges on the inner wall
            hgt[tm] = np.where(inner, np.cos(yl[tm] * 2 * PI / 0.0042) * 0.00008, (nB[tm] - 0.5) * 0.00005)
        # ---------------------------------------------------------------- oesophagus
        em = part == idx["es"]
        if em.any():
            ds = np.abs(x[em] - ESO_C[0])
            slit = ss(0.0045, 0.0, ds) * ss(0.0012, 0.00035, np.abs(z[em] - ESO_C[1]))
            col = C3(0.50, 0.19, 0.17)[None, :] * (0.85 + 0.25 * nA[em, None])
            col = col * (1.0 - slit[:, None]) + C3(0.07, 0.012, 0.012)[None, :] * slit[:, None]
            alb[em] = col
            rough[em] = 0.30
            hgt[em] = -slit * 0.0004 + (nB[em] - 0.5) * 0.00006
        # ---------------------------------------------------------------- torn skin collar
        sm = np.isin(part, [idx["skin"], idx["lskin"], idx["bskin"]])
        if sm.any():
            xs, ys, zs = xr[sm], y[sm], z[sm]
            th = np.arctan2(zs, xs)
            Ns = tx.N[sm]
            outward = (Ns[:, 0] * np.cos(th) + Ns[:, 2] * np.sin(th))
            # dead skin matching the zombie bodies (pale grey-tan, mottled, faint veins)
            mott = tx.fbm(70.0, 3, 721)[sm]
            vein = ss(0.06, 0.0, np.abs(tx.fbm(110.0, 2, 722)[sm] - 0.5)) * 0.5
            col = C3(0.47, 0.43, 0.39)[None, :] * (0.80 + 0.30 * mott[:, None])
            col = col * (1.0 - 0.25 * vein[:, None]) + C3(0.36, 0.32, 0.38)[None, :] * 0.25 * vein[:, None]
            # the tucked-in wall below the rim is bruised, blood-flushed and in the body's shadow: dark, never a pale drum
            deep = ss(-0.004, -0.020, ys + 0.008 * (mott - 0.5))
            col = col * (1.0 - 0.86 * deep[:, None]) + C3(0.15, 0.050, 0.046)[None, :] * (0.86 * deep)[:, None]
            # bruised, blood-flushed skin near the torn edge
            near = ss(-0.026, 0.002, ys + 0.006 * (nC[sm] - 0.5))
            col = col * (1.0 - 0.72 * near[:, None]) + C3(0.26, 0.075, 0.07)[None, :] * 0.72 * near[:, None]
            # blood: an irregular soaked, smeared band under the torn rim that breaks up into blotches lower down
            # (no painted rivulets: those read as cartoon drips)
            soakn = tx.fbm(60.0, 3, 731)[sm]
            reach = 0.006 + 0.022 * tx.fbm(14.0, 2, 732)[sm]
            blood = ss(-reach - 0.006, -reach, ys) * ss(0.46, 0.66, soakn + 0.25 * ss(-0.02, 0.004, ys))
            blood = np.clip(blood * (0.55 + 0.45 * nB[sm]), 0, 1)
            col = col * (1.0 - 0.85 * blood[:, None]) + C3(0.17, 0.020, 0.018)[None, :] * 0.85 * blood[:, None]
            # torn edge cross-section (inner wall / top of the rim): dermis + yellow fat, blood-soaked
            edge = ss(0.2, -0.4, outward) * ss(-0.010, -0.002, ys)
            fat_k = ss(0.40, 0.70, tx.fbm(160.0, 3, 723)[sm])
            edge_col = C3(0.34, 0.05, 0.04)[None, :] * (1.0 - fat_k[:, None]) + C3(0.62, 0.47, 0.27)[None, :] * fat_k[:, None]
            col = col * (1.0 - edge[:, None]) + edge_col * edge[:, None]
            alb[sm] = np.clip(col, 0, 1)
            rough[sm] = np.clip(0.64 - 0.38 * blood - 0.25 * edge + 0.08 * mott, 0.14, 0.9)
            # loose, irregular creases (noise-driven: a regular sine read as a ribbed collar)
            wrink = ss(0.40, 0.62, tx.fbm(190.0, 3, 725)[sm]) * 0.00010
            pores = (tx.fbm(700.0, 2, 724)[sm] - 0.5) * 0.00008
            hgt[sm] = wrink + blood * 0.00012 + (nB[sm] - 0.5) * 0.00010 + pores + edge * (nA[sm] - 0.5) * 0.0004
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
    random.seed(23)
    prop = build()
    if samples:
        prop.opts["samples"] = samples
    prop.finish(out_dir, tex_dir, cache_dir, use_cache)
    print("SUMMARY", prop.name, prop.info)
    print("=== WOUND STUMPS BUILT ===")


if __name__ == "__main__":
    main()
