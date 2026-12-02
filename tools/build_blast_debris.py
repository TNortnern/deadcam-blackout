#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - frag blast debris chips (Blender 5.3 headless).

    blender -b -P tools/build_blast_debris.py -- [--out DIR] [--nocache] [--samples N]
    python tools/glb_requality.py assets/models/debris_blast_chips.glb --q 82 --normal-q 80 --max-kb 146 --orm-half
    (the second step keeps the GLB under its 150 KB budget: Blender's glTF exporter ignores its JPEG quality setting)

Builds assets/models/debris_blast_chips.glb with the photoreal prop pipeline in tools/env_props_kit.py (Cycles data
bakes + numpy compositing -> albedo / normal / ORM, one 512 px atlas). Purpose-built fragments that a frag throws
around its scar (player_bodycam.gd `_add_crater_debris`, one MultiMesh per node):

  * Stone_0..2  - jagged chunks of plaster / screed / concrete, 4-9 cm: flat conchoidal fracture facets, a painted
                  skin on one face, raw lime core and grit elsewhere, soot on the side that faced the blast.
  * Wood_0..2   - splintered, charred floorboard fragments, 7-13 cm: torn fibrous ends with long slivers, blackened
                  alligator char on the blast side, fresh pale splinter wood where it snapped.

Every node is modelled around its own pivot (game coordinates, metres, +Y up), so each exported mesh is centred.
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
from env_props_kit import (PLASTER, RUBBLE, WOOD, T, R, ss, PI)

K.RES = 512
SPACING = 0.22     # node pivots sit side by side along +X so the bake never overlaps


def chunk(part, centre, size, seed, cuts=4, skin_up=True):
    """A fractured mineral chunk: a lumpy ellipsoid cut by a few random planes (flat conchoidal facets)."""
    rnd = random.Random(seed)
    tb = bmesh.new()
    bmesh.ops.create_icosphere(tb, subdivisions=2, radius=1.0)
    sx, sy, sz = size
    for v in tb.verts:
        d = v.co.normalized()
        n = 0.16 * noise.noise(d * 1.7 + Vector((seed, 0.3, 0.7))) + 0.07 * noise.noise(d * 4.3 + Vector((0.1, seed, 0.2)))
        v.co = Vector((d.x * sx, d.y * sy, d.z * sz)) * (1.0 + n)
    planes = []
    if skin_up:
        planes.append((Vector((0.0, sy * rnd.uniform(0.45, 0.62), 0.0)), Vector((rnd.uniform(-0.08, 0.08), 1.0, rnd.uniform(-0.08, 0.08))).normalized()))
    planes.append((Vector((0.0, -sy * rnd.uniform(0.50, 0.70), 0.0)), Vector((rnd.uniform(-0.2, 0.2), -1.0, rnd.uniform(-0.2, 0.2))).normalized()))
    for _ in range(cuts):
        a = rnd.uniform(0, 2 * PI)
        e = rnd.uniform(-0.5, 0.5)
        nrm = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))).normalized()
        r_ = max(sx, sz) * rnd.uniform(0.48, 0.75)
        planes.append((nrm * r_, nrm))
    for co, no in planes:
        geom = list(tb.verts) + list(tb.edges) + list(tb.faces)
        res = bmesh.ops.bisect_plane(tb, geom=geom, plane_co=co, plane_no=no, clear_outer=True)
        cut_edges = [g for g in res["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
        if cut_edges:
            bmesh.ops.holes_fill(tb, edges=cut_edges, sides=0)
    bmesh.ops.triangulate(tb, faces=[f for f in tb.faces if len(f.verts) > 4])
    # a little relief on the fracture facets (they are never mirror flat)
    for v in tb.verts:
        v.co += v.normal * 0.04 * min(sx, sz) * noise.noise(v.co * (6.0 / max(sx, sz)) + Vector((seed, 1.0, 2.0)))
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    part._absorb(tb, m=T(*centre))


def splinter_board(part, centre, length, width, thick, seed, yaw=0.0):
    """A broken floorboard fragment along local X: rectangular section, both ends torn into fibrous teeth and slivers.
    aux = 1 on the torn ends (fresh pale wood)."""
    rnd = random.Random(seed)
    tb = bmesh.new()
    aux_l = tb.verts.layers.float.new("aux")
    n_x = 6
    sec = []
    k = 4
    for i in range(k):
        sec.append((-width / 2 + width * i / k, thick / 2))
    for i in range(2):
        sec.append((width / 2, thick / 2 - thick * i / 2))
    for i in range(k):
        sec.append((width / 2 - width * i / k, -thick / 2))
    for i in range(2):
        sec.append((-width / 2, -thick / 2 + thick * i / 2))
    ns = len(sec)
    rings = []
    for i in range(n_x + 1):
        u = i / n_x
        ring = []
        for j, (zz, yy) in enumerate(sec):
            x = -length / 2 + length * u
            end_w = 0.0
            if i == 0 or i == n_x:
                # torn end: each fibre column snaps at its own length (long slivers, short stubs)
                sgn = -1.0 if i == 0 else 1.0
                jag = rnd.uniform(-0.35, 1.0) ** 2 * length * 0.22
                x += sgn * jag
                end_w = 1.0
            elif i == 1 or i == n_x - 1:
                end_w = 0.5
            # slight warp and crush: boards are never prisms after a blast
            yy2 = yy + 0.0015 * noise.noise(Vector((x * 40.0, zz * 40.0, seed)))
            zz2 = zz * (1.0 + 0.06 * noise.noise(Vector((x * 25.0, seed, 0.3))))
            v = tb.verts.new((x, yy2, zz2))
            v[aux_l] = end_w
            ring.append(v)
        rings.append(ring)
    for i in range(n_x):
        for j in range(ns):
            j2 = (j + 1) % ns
            tb.faces.new([rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]])
    for i, flip in ((0, True), (n_x, False)):
        c = sum((v.co for v in rings[i]), Vector()) / ns
        cv = tb.verts.new(c)
        cv[aux_l] = 1.0
        for j in range(ns):
            j2 = (j + 1) % ns
            f = [cv, rings[i][j], rings[i][j2]] if flip else [cv, rings[i][j2], rings[i][j]]
            tb.faces.new(f)
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    # loose slivers peeling off the torn ends
    for s_ in range(2):
        sgn = -1.0 if s_ == 0 else 1.0
        sl = rnd.uniform(0.25, 0.45) * length
        w = width * rnd.uniform(0.10, 0.18)
        z0 = rnd.uniform(-width * 0.3, width * 0.3)
        x0 = sgn * (length / 2 + sl * 0.35)
        base = [tb.verts.new((x0 - sgn * sl * 0.6, thick * 0.15, z0 - w / 2)), tb.verts.new((x0 - sgn * sl * 0.6, thick * 0.15, z0 + w / 2)),
                tb.verts.new((x0 - sgn * sl * 0.6, -thick * 0.15, z0 + w / 2)), tb.verts.new((x0 - sgn * sl * 0.6, -thick * 0.15, z0 - w / 2))]
        tip = tb.verts.new((x0 + sgn * sl * 0.4, thick * rnd.uniform(0.1, 0.5), z0 + rnd.uniform(-w, w)))
        for v in base + [tip]:
            v[aux_l] = 1.0
        for j in range(4):
            j2 = (j + 1) % 4
            f = [base[j], base[j2], tip] if sgn > 0 else [base[j2], base[j], tip]
            tb.faces.new(f)
        tb.faces.new(list(reversed(base)) if sgn > 0 else base)
    bmesh.ops.recalc_face_normals(tb, faces=list(tb.faces))
    m = T(*centre) @ R('Y', yaw)
    tb.verts.index_update()
    vm = [part.bm.verts.new(m @ v.co) for v in tb.verts]
    for v, nv in zip(tb.verts, vm):
        nv[part.aux] = v[aux_l]
    for f in tb.faces:
        try:
            part.bm.faces.new([vm[v.index] for v in f.verts])
        except ValueError:
            pass
    tb.free()


def build():
    P = K.Prop("debris_blast_chips", ["chips"], edge_r=0.0012, ao_dist=0.025, cav_dist=0.004, voxel=0.002, streak_len=0.01,
               dust=0.35, seed=41, normal_strength=2.8, jpeg_q=86, samples=20, uv_angle=55.0, uv_margin=0.008,
               max_mb=0.15, min_q=60, wood_size=0.55)
    stones = []
    woods = []
    sizes = [(0.040, 0.020, 0.032), (0.030, 0.016, 0.022), (0.048, 0.026, 0.036)]
    for i, sz in enumerate(sizes):
        nm = "Stone_%d" % i
        cx = SPACING * i
        P.node(nm, T(cx, 0.0, 0.0))
        surf = PLASTER if i != 2 else RUBBLE
        part = P.part(surf, node=nm, sharp=38, col=[0.80, 0.78, 0.72])
        chunk(part, (cx, 0.0, 0.0), sz, 17 + i * 5, cuts=4 + i, skin_up=(i != 2))
        stones.append(part.index)
    boards = [(0.115, 0.046, 0.019), (0.085, 0.040, 0.019), (0.130, 0.034, 0.016)]
    for i, (ln, w, t) in enumerate(boards):
        nm = "Wood_%d" % i
        cx = SPACING * (i + 3)
        P.node(nm, T(cx, 0.0, 0.0))
        part = P.part(WOOD, node=nm, sharp=50, tex="oak_dark", col=[0.92, 0.80, 0.66], varnish=0.35)
        splinter_board(part, (cx, 0.0, 0.0), ln, w, t, 61 + i * 7)
        woods.append(part.index)

    def post(tx, a, alb, rough, metal, hgt):
        Pp = tx.P
        part = tx.part
        nA = tx.fbm(160.0, 3, 801)
        nB = tx.fbm(620.0, 2, 802)
        nC = tx.fbm(40.0, 3, 803)
        # -------------------------------------------------- charred boards: alligator char on the blast side
        wm = np.isin(part, woods)
        if wm.any():
            x = Pp[wm, 0]
            local_x = (x + SPACING * 0.5) % SPACING - SPACING * 0.5
            side = ss(-0.03, 0.05, local_x + 0.05 * (nC[wm] - 0.5))          # one end took the blast
            top = ss(-0.2, 0.6, tx.N[wm, 1])
            charm = np.clip(side * (0.55 + 0.45 * top) + ss(0.55, 0.75, nA[wm]) * 0.5, 0, 1)
            # alligator cracking: cell borders deepen into black fissures, the blocks keep a dull grey-black sheen
            X = Pp[wm, 0] * 340.0
            Z = (Pp[wm, 2] + Pp[wm, 1]) * 220.0
            ix, iz = np.floor(X).astype(np.int64), np.floor(Z).astype(np.int64)
            d1 = np.full(len(X), 9.0)
            d2 = np.full(len(X), 9.0)
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    hx = K._hash(ix + ox, iz + oy, np.zeros_like(ix), 77)
                    hz = K._hash(ix + ox, iz + oy, np.ones_like(ix), 79)
                    d = np.hypot(ix + ox + 0.15 + 0.7 * hx - X, iz + oy + 0.15 + 0.7 * hz - Z)
                    closer = d < d1
                    d2 = np.where(closer, d1, np.minimum(d2, d))
                    d1 = np.where(closer, d, d1)
            fiss = ss(0.10, 0.02, d2 - d1) * charm
            char_col = np.array([0.045, 0.038, 0.034], np.float32) * (0.8 + 0.5 * nB[wm, None])
            ember = ss(0.80, 0.95, charm * nA[wm]) * 0.0
            col = alb[wm] * (1.0 - charm[:, None]) + char_col * charm[:, None]
            col = col * (1.0 - 0.85 * fiss[:, None])
            alb[wm] = np.clip(col + ember[:, None], 0, 1)
            rough[wm] = np.clip(rough[wm] * (1.0 - charm) + (0.78 + 0.12 * nB[wm]) * charm, 0.2, 0.98)
            hgt[wm] = hgt[wm] - fiss * 0.0008 + charm * (nA[wm] - 0.5) * 0.0004
        # -------------------------------------------------- mineral chips: soot flash on one side, grit relief
        sm = np.isin(part, stones)
        if sm.any():
            soot = ss(0.25, -0.6, tx.N[sm, 0] + 0.6 * (nC[sm] - 0.5)) * 0.75
            grit = (nB[sm] - 0.5)
            col = alb[sm] * (1.0 - soot[:, None]) + np.array([0.05, 0.045, 0.04], np.float32) * soot[:, None]
            col = col * (0.9 + 0.2 * nA[sm, None])
            alb[sm] = np.clip(col, 0, 1)
            rough[sm] = np.clip(rough[sm] + 0.04 * soot, 0.4, 0.99)
            hgt[sm] = hgt[sm] * 0.7 + (nA[sm] - 0.5) * 0.0006
        # mm-scale pieces: the kit's plaster / oak relief is authored for metre-scale props; at 0.8 mm texels it turns
        # into per-texel noise (crunchy shading and a normal map that will not compress). Keep the broad forms.
        hgt[:] = hgt * 0.45
        return alb, rough, metal, hgt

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
    random.seed(41)
    prop = build()
    if samples:
        prop.opts["samples"] = samples
    prop.finish(out_dir, tex_dir, cache_dir, use_cache)
    print("SUMMARY", prop.name, prop.info)
    print("=== BLAST DEBRIS BUILT ===")


if __name__ == "__main__":
    main()
