#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - Wave 2C campaign props (Blender 5.3 headless + system Python with Pillow).

Seven GLBs in assets/models/:
  * four in-place upgrades that keep the pivot, facing and footprint of the shipped file, so every Chapter 1-5
    placement upgrades by itself:
      prop_campaign_shroud_floor / _seated / _heap   cloth-simulated burial linen over the CURRENT posed patient body
      prop_campaign_winch                            geared wire-rope hand winch (Ch1 gate), "Crank" node kept as is
  * three new close-up storytelling props: prop_campaign_medkit, prop_campaign_radio, prop_campaign_generator

    python  tools/overnight_blender_wave2.py all [prop ...] [--nocache] [--resim]
    python  tools/overnight_blender_wave2.py decals                  # Pillow: placards, dials, labels, stamp, toe tag
    blender -b --factory-startup -P tools/overnight_blender_wave2.py -- build   [prop ...] [--out DIR] [--nocache]
    blender -b --factory-startup -P tools/overnight_blender_wave2.py -- shrouds [--out DIR] [--resim]
    python  tools/overnight_blender_wave2.py pack   [prop ...]       # Pillow: re-embed the baked maps as budgeted JPEGs
    blender -b --factory-startup -P tools/overnight_blender_wave2.py -- verify  [prop ...] [--models DIR]
    blender -b --factory-startup -P tools/overnight_blender_wave2.py -- inspect [prop ...] [--models DIR]
    blender -b --factory-startup -P tools/overnight_blender_wave2.py -- legacy                # renders of the old GLBs
    python  tools/overnight_blender_wave2.py sheet  [prop ...]       # contact sheet, before/after strip, manifest

Hard-surface props use tools/env_props_kit.py exactly like tools/overnight_blender_props.py (Wave 1C): bmesh parts in
game coordinates, smart-unwrapped 1024 px atlases, Cycles data bakes, numpy wear compositing, albedo + normal + ORM
embedded as JPEG. Conventions: metres, +Y up, front toward +Z; named child nodes have their origin on the stated pivot.

The shrouds follow the contract of scripts/campaign/campaign_shroud.gd (not changed by this wave):
  * one mesh, one surface, one material; FLOOR and SEATED carry the blend shape "slid" (the same sheet thrown into the
    heap at CampaignShroud.HEAP_AT); all three sheets share one low grid, so the heap GLB is that "slid" state;
  * COLOR_0 vertex colours (AO, damp, seepage) - the game multiplies them into the albedo and stains them at runtime;
  * UV v (Godot) <= 0.8125 is linen, > 0.8125 the strip holding the feet / hand (and the toe tag) that peek out;
  * one atlas for all three (the game draws every sheet and heap with the SEATED material and builds the body-bag
    material from the FLOOR one), embedded in each GLB under the same image names.
The poses come from the live game: run tools/export_campaign_poses.gd from a COPY of the repo (it never needs the real
.godot folder), e.g.
    robocopy <repo> %TEMP%\\w2c_proj /MIR /XD .git
    godot --headless --path %TEMP%\\w2c_proj --script tools/export_campaign_poses.gd -- <WORK>\\poses
"""
import json
import math
import os
import random
import struct
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
WORK = r"C:\Users\trayn\.t3\scratch\deadcam_overnight\wave2c_blender_wave2"
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
MODELS = os.path.join(REPO, "assets", "models")
DECAL_DIR = os.path.join(WORK, "src", "decal")
TEX_DIR = os.path.join(WORK, "tex")
CACHE_DIR = os.path.join(WORK, "cache")
RENDER_DIR = os.path.join(WORK, "renders")
LEGACY_DIR = os.path.join(WORK, "legacy")
PREVIEW = os.path.join(WORK, "wave2_props_preview.jpg")
BEFORE_AFTER = os.path.join(WORK, "wave2_before_after.jpg")
MANIFEST = os.path.join(WORK, "wave2_props_manifest.json")
HARD = ["winch", "medkit", "radio", "generator"]
SHROUDS = ["shroud_floor", "shroud_seated", "shroud_heap"]
UPGRADED = ["shroud_floor", "shroud_seated", "shroud_heap", "winch"]
PROPS = SHROUDS + HARD
PI = math.pi

try:
    import bpy
    import bmesh
    import numpy as np
    from mathutils import Vector, Matrix, noise, kdtree
    from mathutils.bvhtree import BVHTree
    sys.path.insert(0, HERE)
    import env_props_kit as K
    from env_props_kit import (IRON, PAINT, ENAMEL, BRASS, STEEL, WOOD, GLASS, BOTTLE, CANVAS, LEATHER, RUBBER, DECAL,
                               GALV, SOOT, LAMP, T, R, V, orient, round_path, arc_pts, ss, mix, C, lum, Tex)
    IN_BLENDER = True
except ImportError:
    IN_BLENDER = False

# surface ids added by this file (the kit owns 1..19; Wave 1C used the same three numbers for the same recipes)
COPPER, PLASTIC, FABRIC = 20, 21, 22


def glb_path(name, folder=None):
    return os.path.join(folder or MODELS, "prop_campaign_%s.glb" % name)


# =====================================================================================================================
# Shared dimensions (builders, manifest and review cameras read the same numbers)
# =====================================================================================================================
# Winch: the legacy file's contract. Crank wheel pivot (0, 1.08, 0.615), spun about local +Z by the game; Chapter 1's
# code-built chain starts at local (0, 1.25, 0.232) and runs straight up to the roof pulleys; Ch1 collider box
# centre (0, 0.675, 0.325) size (0.60, 1.35, 0.65). The drum now sits on its own shaft, geared 4:1 below the crank.
WIN = dict(axis_y=1.08, wheel_z=0.615, chain=(0.0, 1.25, 0.232), drum_y=0.84, drum_r=0.050, rope_r=0.0045,
           flange_r=0.094, drum_z=(0.084, 0.366), cheek_back=(0.060, 0.078), cheek_front=(0.372, 0.390),
           cheek_y=(0.60, 1.17), box_r=(0.212, 0.068), box_z=(0.390, 0.512), ratio=4.0, upright_x=0.265, top=1.44)
WIN["rA"] = WIN["drum_r"] + 2.6 * WIN["rope_r"]              # full layer of wire rope on the drum (centre line)
WIN["rB"] = WIN["rA"] + math.sqrt(3.0) * WIN["rope_r"]       # the partial top layer, nested in its grooves
WIN["drum"] = (-WIN["rB"], WIN["drum_y"])                    # so the rope leaves the top layer straight up at x = 0
WIN["link_y"] = 1.25 + 0.024 - 0.0255 * 1.25                 # Chapter 1 _chain(): link 0's bottom bar centre line
MED = dict(w=0.42, d=0.25, h=0.135, lid_h=0.050, lid_open_deg=108.0)
RAD = dict(w=0.40, d=0.29, h=0.135, dial=(0.0, 0.0, 0.0))
GEN = dict(l=0.82, w=0.56, h=0.64, tube_r=0.0165)

NOTES = {}      # filled next to each builder


# =====================================================================================================================
# Blender side: compositing helpers (same behaviour as tools/overnight_blender_props.py)
# =====================================================================================================================
def r_copper(t):
    """Bare copper: brown tarnish in the hollows, verdigris where water sat, salmon-bright rubbed edges."""
    tint = t.pp("col", [1.0, 1.0, 1.0])
    nlo, nmid = t.fbm(3.0, 3, 261), t.fbm(22.0, 3, 262)
    b = t.tri("brass_old", 0.45)
    shade = (lum(b) / Tex.get("brass_old").lmean)[:, None]
    base = C(0.70, 0.34, 0.19) * shade * tint
    tarn = np.clip(t.cav * 1.1 + t.ao * 0.7 + ss(0.40, 0.80, nlo) * 0.6 + t.f("dirt"), 0, 1)
    alb = mix(base, base * C(0.40, 0.30, 0.27), tarn * 0.8)
    verd = ss(0.60, 0.86, t.cav * 0.9 + nmid * 0.5 + nlo * 0.35 + t.f("streak") * 0.4) * t.pp("verd", 1.0)
    alb = mix(alb, C(0.25, 0.50, 0.42) * (0.8 + 0.4 * nmid[:, None]), verd * 0.85)
    pol = t.conv * ss(0.3, 0.7, nmid + 0.2) * (1 - verd)
    alb = mix(alb, C(0.93, 0.55, 0.36), pol * 0.7)
    rough = mix(0.34 + tarn * 0.3, 0.85, verd)
    rough = mix(rough, 0.20, pol)
    metal = np.clip(1.0 - verd * 0.95 - tarn * 0.2, 0, 1)
    h = (lum(b) - 0.5) * 0.0003 + verd * 0.0003
    return K._common(t, alb, rough, metal, h, dust=0.6)


def r_plastic(t):
    """Bakelite / phenolic / hard rubber / ABS mouldings. params: col, rough."""
    colr = t.pp("col", [0.030, 0.028, 0.026])
    rb = t.pp("rough", 0.38)
    nlo, nmid, nhi = t.fbm(2.3, 3, 281), t.fbm(17.0, 3, 282), t.fbm(85.0, 2, 283)
    alb = colr * (0.82 + 0.36 * nlo[:, None])
    scuff = ss(0.45, 0.80, np.clip(t.conv * 1.1 + (nhi - 0.5) * 0.5 + (nmid - 0.5) * 0.5, 0, 1))
    alb = mix(alb, alb * 1.9 + 0.035, scuff * 0.6)
    grime = np.clip(t.ao * 0.8 + t.cav * 0.9 + t.f("dirt"), 0, 1)
    alb = mix(alb, alb * 0.55 + K.GRIME * 0.05, grime * 0.7)
    rough = rb + scuff * 0.30 + grime * 0.25 + (nmid - 0.5) * 0.10
    return K._common(t, alb, rough, np.zeros_like(nlo), (nhi - 0.5) * 0.00015, dust=0.6)


def r_fabric(t):
    """Dyed nylon / canvas / cotton gauze. params: col."""
    colr = t.pp("col", [0.80, 0.25, 0.05])
    nlo, nmid, nhi = t.fbm(3.0, 3, 291), t.fbm(26.0, 3, 292), t.fbm(140.0, 2, 293)
    alb = colr * (0.80 + 0.30 * nlo[:, None]) * (0.88 + 0.24 * nhi[:, None])
    worn = ss(0.4, 0.8, np.clip(t.conv * 1.2 + (nmid - 0.5) * 0.6, 0, 1))
    alb = mix(alb, alb * 1.35 + 0.04, worn * 0.5)
    grime = np.clip(t.ao * 0.9 + t.cav * 0.8 + ss(0.5, 0.8, nmid) * 0.3 + t.f("dirt"), 0, 1)
    alb = mix(alb, alb * C(0.45, 0.40, 0.34), grime * 0.7)
    return K._common(t, alb, np.full(len(nlo), 0.92, np.float32), np.zeros_like(nlo), (nhi - 0.5) * 0.0005, dust=0.5)


SCALED = ("IRON", "PAINT", "ENAMEL", "BRASS", "STEEL", "GALV", "RUBBER", "SOOT", "LAMP")


def _scaled(fn, s):
    """Run a kit recipe with its noise and tile sampling `s` times finer (small props need small wear)."""
    def run(t):
        t2 = t.sub(np.ones(len(t.part), bool))
        t2.P = t.P * s
        t2.ppm = t.ppm / s
        a, r, m, h = fn(t2)
        return a, r, m, h / s
    return run


def project(tx, M, w, h, parts=None, depth=0.02, facing=0.35):
    """Texels inside the decal frame M (origin at its centre, +X right, +Y up, +Z out). Returns u, v, mask."""
    Mi = np.array(M.inverted())
    L = tx.P @ Mi[:3, :3].T + Mi[:3, 3]
    nz = tx.N @ Mi[2, :3].astype(np.float32)
    u, v = L[:, 0] / w + 0.5, L[:, 1] / h + 0.5
    m = (u > 0) & (u < 1) & (v > 0) & (v < 1) & (np.abs(L[:, 2]) < depth) & (nz > facing)
    if parts is not None:
        m &= np.isin(tx.part, parts)
    return u, v, m


def stencil(tx, alb, rough, metal, img, M, w, h, color, parts=None, wear=0.55, seed=5, depth=0.02, floor=0.0):
    """Spray-stencilled / painted lettering (white = paint in the mask image), worn away with the paint under it."""
    u, v, m = project(tx, M, w, h, parts, depth)
    if not m.any():
        return
    a = lum(Tex.get(img).sample(u[m], v[m], 0, clamp=True))
    s = tx.prop.opts.get("detail", 1.0)
    n1 = K.fbm(tx.P[m] * (9.0 * s), 3, seed)
    n2 = K.fbm(tx.P[m] * (70.0 * s), 2, seed + 3)
    intact = (1 - ss(0.10, 0.30, metal[m])) * (1 - ss(0.03, 0.10, alb[m][:, 0] - alb[m][:, 1]))
    intact = floor + (1.0 - floor) * intact
    k = a * (1 - wear * ss(0.35, 0.75, n1)) * (0.72 + 0.28 * n2) * intact
    alb[m] = mix(alb[m], np.asarray(color, np.float32) * (0.85 + 0.25 * n2[:, None]), k)
    rough[m] = mix(rough[m], 0.72, k * 0.5)


def emboss(tx, alb, rough, hgt, img, M, w, h, height=0.004, parts=None, depth=0.03):
    """Cast-in raised lettering: relief for the normal map plus rubbed tops."""
    u, v, m = project(tx, M, w, h, parts, depth)
    if not m.any():
        return
    a = lum(Tex.get(img).sample(u[m], v[m], 0, clamp=True))
    hgt[m] += a * height
    alb[m] = mix(alb[m], alb[m] * 1.45 + 0.02, a * 0.45)
    rough[m] = mix(rough[m], rough[m] * 0.78, a)


def brighten(tx, alb, rough, metal, parts, col, r0=0.30, k=0.75):
    """Machined / plated finish the photo tiles cannot give: pull the listed parts toward a clean bright metal."""
    m = np.isin(tx.part, parts)
    if m.any():
        keep = 1 - np.clip(tx.cav[m] * 1.2 + tx.ao[m] * 0.5, 0, 1) * 0.7
        alb[m] = mix(alb[m], np.asarray(col, np.float32) * (0.9 + 0.2 * K.fbm(tx.P[m] * 900.0, 2, 77)[:, None]), k * keep)
        rough[m] = mix(rough[m], r0, k * keep)
        metal[m] = np.maximum(metal[m], 0.92 * k * keep)


# =====================================================================================================================
# Blender side: geometry helpers (game coordinates) - same as Wave 1C
# =====================================================================================================================
def frame(pos, zdir, up=(0, 1, 0)):
    """Matrix with local +Z along zdir and local +Y as close to `up` as it can be, located at pos."""
    z = Vector(zdir).normalized()
    u = Vector(up)
    if abs(z.dot(u.normalized())) > 0.98:
        u = Vector((0, 0, -1)) if z.y > 0 else Vector((0, 0, 1))
    x = u.cross(z).normalized()
    y = z.cross(x).normalized()
    return Matrix(((x.x, y.x, z.x, pos[0]), (x.y, y.y, z.y, pos[1]), (x.z, y.z, z.z, pos[2]), (0, 0, 0, 1)))


def hinge_node(P, name, pivot, axis, deg):
    """Register node `name` pivoting at `pivot`; returns the matrix that poses closed-pose geometry open."""
    Tp = T(*pivot)
    M = Tp @ R(axis, deg)
    P.node(name, M)
    return M @ Tp.inverted()


def nut(part, p, axis, r=0.012, h=0.010, spin=0.0, cheap=False):
    """Hex head / nut sitting on a surface (no underside)."""
    prof = [(r, 0.0), (r, h), (0.0, h)] if cheap else [(r, 0.0), (r, h * 0.82), (r * 0.80, h), (0.0, h)]
    part.lathe(prof, segs=6, m=orient(tuple(p), axis, spin))


def stud(part, p, axis, r=0.012, h=0.010, spin=0.0):
    """Nut with the threaded end of its stud standing proud."""
    part.lathe([(r, 0.0), (r, h), (r * 0.52, h), (r * 0.52, h * 1.7), (0.0, h * 1.7)], segs=6,
               m=orient(tuple(p), axis, spin))


def bolt_ring(part, c, axis, radius, n, r=0.012, h=0.010, phase=0.0, back=None, cheap=True, studs=False):
    """Nuts on a pitch circle around `axis` at c; back = distance to the far face, where the heads go."""
    m = orient(tuple(c), axis)
    a3 = Vector(axis).normalized()
    for k in range(n):
        a = phase + 2 * PI * k / n
        p = m @ V(radius * math.cos(a), 0, radius * math.sin(a))
        if studs:
            stud(part, p, axis, r, h, spin=a * 1.7)
        else:
            nut(part, p, axis, r, h, spin=a * 1.7, cheap=cheap)
        if back is not None:
            nut(part, p - a3 * back, tuple(-a3), r, h * 0.8, spin=a * 0.9, cheap=True)


def disc(part, c, axis, r0, r1, t, segs=20, ch=0.003):
    """Flange disc from radius r0 to r1, thickness t along `axis` starting at c. r0 = 0 gives a blind flange."""
    prof = [(r0, 0.0), (r1 - ch, 0.0), (r1, ch), (r1, t - ch), (r1 - ch, t), (r0, t)]
    part.lathe(prof, segs=segs, m=orient(tuple(c), axis))


def band(part, path, height, thick, up=(0, 1, 0), closed=False, caps=True):
    """Flat bar bent along `path`: `height` runs along `up`, `thick` across."""
    hh, tt = height / 2, thick / 2
    part.sweep(path, [(-hh, -tt), (hh, -tt), (hh, tt), (-hh, tt)], up=up, closed=closed, caps=caps)


def pipe(part, pts, r, segs=10, bend=0.08, n=5, caps=True, **kw):
    part.tube(round_path(pts, bend, n=n), r, segs=segs, caps=caps, **kw)


def gauge(P, pos, zdir, r, img, atlas=0, node=None, depth=0.030, uvscale=2.2, up=(0, 1, 0), case_col=None,
          case_surf=None):
    """Dial gauge looking along zdir: case, rolled bezel and a card dial behind its glass."""
    M = frame(pos, zdir, up)
    L = M @ R('X', 90)
    case = P.part(case_surf or BRASS, atlas=atlas, node=node, col=case_col or [0.95, 0.90, 0.80], sharp=50)
    case.lathe([(0.0, -depth), (r * 0.90, -depth), (r * 0.90, -0.006), (r * 1.07, -0.006), (r * 1.07, 0.004),
                (r * 0.99, 0.010), (r * 0.91, 0.011), (r * 0.87, 0.0016)], segs=20, m=L)
    dial = P.part(DECAL, atlas=atlas, node=node, img=img, kind="dial", w=r * 1.74, h=r * 1.74, uvscale=uvscale, sharp=60)
    dial.lathe([(r * 0.872, 0.0), (r * 0.872, 0.0016), (0.0, 0.0016)], segs=20, m=R('X', 90))
    dial.xf(M)
    return M


def plate(P, img, w, h, M, kind="enamel", atlas=0, node=None, rivets=True, uvscale=2.0, r=0.004, rim=None, pose=None,
          thick=0.0016):
    """Thin plate carrying an image in the frame M (+Z out), with four corner rivets. pose: extra posing matrix."""
    kw = dict(rim=rim) if rim is not None else {}
    if pose is not None:
        M = pose @ M
    d = P.part(DECAL, atlas=atlas, node=node, img=img, kind=kind, w=w, h=h, uvscale=uvscale, **kw)
    d.rrloft(w, h, r, [(0.0, 0.0), (0.0, thick), (0.0012, thick + 0.0008)], n=2, caps=(False, True), m=R('X', 90))
    d.xf(M)
    if rivets:
        rv = P.part(STEEL, atlas=atlas, node=node, rust=1.2, sharp=80)
        zn = tuple((M.to_3x3() @ V(0, 0, 1)).normalized())
        e = min(w, h) * 0.11
        for sx in (-1, 1):
            for sy in (-1, 1):
                rv.rivet(tuple(M @ V(sx * (w / 2 - e), sy * (h / 2 - e), thick + 0.0008)), zn, r=e * 0.42, segs=6,
                         sink=0.0005)
    return d


def coil(part, path, coil_r, wire_r, turns, per_turn=8, sides=4):
    """Coiled cord: a helix of `turns` wound round the polyline `path`."""
    P_ = [Vector(p) for p in path]
    seg = [(P_[i + 1] - P_[i]).length for i in range(len(P_) - 1)]
    total = sum(seg)
    n = int(turns * per_turn)
    nrm = None
    pts = []
    for k in range(n + 1):
        d = total * k / n
        i = 0
        while i < len(seg) - 1 and d > seg[i]:
            d -= seg[i]
            i += 1
        f = d / max(seg[i], 1e-9)
        j0, j1 = max(i - 1, 0), min(i + 2, len(P_) - 1)
        tan = ((P_[i + 1] - P_[i]).normalized() * (1 - abs(f - 0.5)) +
               (P_[j1] - P_[j0]).normalized() * abs(f - 0.5)).normalized()
        c = P_[i].lerp(P_[i + 1], f)
        if nrm is None:
            nrm = tan.orthogonal().normalized()
        nrm = (nrm - tan * nrm.dot(tan)).normalized()
        bin_ = tan.cross(nrm)
        ph = 2 * PI * k / per_turn
        grow = min(1.0, k / per_turn * 2, (n - k) / per_turn * 2)      # the coil tapers out at both plugs
        pts.append(c + (nrm * math.cos(ph) + bin_ * math.sin(ph)) * (coil_r * max(grow, 0.05)))
    part.tube(pts, wire_r, segs=sides, caps=True)


def quad(part, a, b, c, d):
    """One face a-b-c-d, counter-clockwise seen from its front."""
    bm = part.bm
    vs = [bm.verts.new(p) for p in (a, b, c, d)]
    bm.faces.new(vs)
    return vs


def gear_poly(teeth, r_tip, r_root, saw=False, w_tip=0.35):
    """Spur gear outline (CCW, x/y). saw=True gives a ratchet: long ramp, steep face."""
    pts = []
    step = 2 * PI / teeth
    for i in range(teeth):
        a = 2 * PI * i / teeth
        if saw:
            pts += [(r_root * math.cos(a), r_root * math.sin(a)),
                    (r_tip * math.cos(a + step * 0.80), r_tip * math.sin(a + step * 0.80)),
                    (r_root * math.cos(a + step * 0.86), r_root * math.sin(a + step * 0.86))]
        else:
            for f, rr in ((0.0, r_root), (0.5 - w_tip / 2 - 0.12, r_root), (0.5 - w_tip / 2, r_tip),
                          (0.5 + w_tip / 2, r_tip), (0.5 + w_tip / 2 + 0.12, r_root)):
                pts.append((rr * math.cos(a + step * f), rr * math.sin(a + step * f)))
    return pts


# ---- orientation guard: closed primitives are flipped if they come out inside-out, open ones are reported -----------
GUARD = {"flipped": 0, "open_warn": []}


def _install_guard():
    orig = K.Part._done

    def _done(self, verts, m, aux):
        out = orig(self, verts, m, aux)
        try:
            faces = set()
            for v in verts:
                faces.update(v.link_faces)
            if not faces:
                return out
            closed = all(len(e.link_faces) == 2 for f in faces for e in f.edges)
            if closed:
                vol = 0.0
                for f in faces:
                    vs = [x.co for x in f.verts]
                    for i in range(1, len(vs) - 1):
                        vol += vs[0].dot(vs[i].cross(vs[i + 1]))
                if vol < 0:
                    bmesh.ops.reverse_faces(self.bm, faces=list(faces))
                    GUARD["flipped"] += 1
            elif not self.params.get("inward"):
                cen = sum((v.co for v in verts), Vector()) / len(verts)
                self.bm.normal_update()
                s = tot = 0.0
                for f in faces:
                    a = f.calc_area()
                    d = f.calc_center_median() - cen
                    s += a * f.normal.dot(d)
                    tot += a * d.length
                if tot > 0 and s < -0.25 * tot:
                    fr = sys._getframe(1)
                    lines = []
                    while fr is not None and len(lines) < 2:
                        if os.path.abspath(fr.f_code.co_filename) == os.path.abspath(__file__):
                            lines.append(fr.f_lineno)
                        fr = fr.f_back
                    GUARD["open_warn"].append((self.prop.name, self.index, lines, round(s / tot, 2)))
        except Exception as ex:      # the guard must never break a build
            print("  guard error:", ex)
        return out
    K.Part._done = _done


def finish(P, out_dir, use_cache):
    s = float(P.opts.get("detail", 1.0))
    saved = dict(K.RECIPES)
    K.RECIPES.update({COPPER: r_copper, PLASTIC: r_plastic, FABRIC: r_fabric})
    if s != 1.0:
        for nm in SCALED:
            K.RECIPES[getattr(K, nm)] = _scaled(K.RECIPES[getattr(K, nm)], s)
        for sid in (COPPER, PLASTIC, FABRIC):
            K.RECIPES[sid] = _scaled(K.RECIPES[sid], s)
    try:
        P.finish(out_dir, TEX_DIR, CACHE_DIR, use_cache)
    finally:
        K.RECIPES.clear()
        K.RECIPES.update(saved)


if IN_BLENDER:
    class GlowProp(K.Prop):
        """A prop whose atlases named in opts['glow'] also carry an emission map, exported as the glTF emissiveTexture
        (Godot imports it as emission_texture with emission enabled). The post pass leaves the per-texel emission
        (sRGB, same texel order as the albedo) in self.glow_texels while that atlas is composited."""

        def _composite(self, a, bk, area):
            self.glow_texels, self._glow_img = None, None
            out = K.Prop._composite(self, a, bk, area)
            if self.atlases[a] in self.opts.get("glow", ()) and self.glow_texels is not None:
                cov = bk["data"][..., 3] > 0.5
                E = np.zeros((K.RES, K.RES, 3), np.float32)
                E[cov] = self.glow_texels
                E = K._dilate(E, cov, 12)
                self._glow_img = K._save_png(self.name.replace("prop_", "") + "_" + self.atlases[a] + "_emissive", E,
                                             True, TEX_DIR)
                self.info.setdefault("emissive", []).append(self.atlases[a])
            return out

        def _final_mat(self, an, ia, inn, io):
            mat = K.Prop._final_mat(self, an, ia, inn, io)
            if self._glow_img is not None:
                nt = mat.node_tree
                b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
                te = nt.nodes.new("ShaderNodeTexImage")
                te.image = self._glow_img
                nt.links.new(te.outputs[0], b.inputs["Emission Color"])
                b.inputs["Emission Strength"].default_value = 1.0
            return mat


# =====================================================================================================================
# Shrouds: burial linen cloth-simulated over the CURRENT posed patient (contract: scripts/campaign/campaign_shroud.gd)
# =====================================================================================================================
SH_POSE_DIR = os.path.join(WORK, "poses")
SH_FABRIC = r"C:\Users\trayn\.t3\scratch\deadcam_cc0_cache\campaign_r1_1\downloads\extract\Fabric001"   # ambientCG CC0
# low grid, identical in all three sheets (12288 verts, 24130 tris): at the shipped 64 x 84 the folds of the drape,
# resampled from the finer sims, came out as saw-toothed slits in a flashlight close-up
SH_NX, SH_NY = 96, 128
SH_SIM_KEY_GRID = [64, 84]   # the grid the cached sims were keyed with (no sim depends on SH_NX / SH_NY)
SH_PRE_RELAX = {"seated": 2, "floor": 0}   # Taubin rounds on the sim before resampling: heavy canvas, rounder folds
SH_V0 = 0.1875               # Blender UV v where the linen starts; below it the limb strip (Godot LIMB_V = 0.8125)
SH_U1 = 0.955                # linen spans u 0..SH_U1; the strip beyond it carries the cord texture
SH_SIZE = 1024
SH_STRIP = 192               # pixel rows of the limb strip (= SH_V0 * SH_SIZE)
SH_CELLW = SH_SIZE / 6.0
# Blender coordinates: x = game x, y = -game z, z = game y. Sheet rest rectangles (x0, x1, y0, y1) are the legacy ones
# (tuned so the feet and the slack hand show under the hem); sim = cloth grid resolution (columns, rows).
SH_SHEETS = {
    # pin: radius of the patch of linen that stays caught on the crown of the head; cinch: frames of the second pass
    # that draws the cord tight round the neck
    "seated": dict(rect=(-0.76, 0.90, -1.20, 0.262), z=None, wall=0.272, frames=120, pin=0.075, sim=(118, 104),
                   cinch=64, ring_f=1.0),
    "floor": dict(rect=(-0.595, 0.82, -2.52, -0.22), z=0.46, wall=None, frames=110, pin=0.0, sim=(98, 160)),
}
SH_HEAP = dict(W=1.40, L=1.65, sim=(96, 113), frames=50, relax=6)
# the shipped files' extents (game coordinates, measured with src/measure_legacy.py): the upgrade must keep them
SH_LEGACY_BBOX = {"floor": ((-0.5755, 0.0132, -0.1795), (0.7222, 0.4313, 2.3394)),
                  "seated": ((-0.5944, -0.0479, -0.1982), (0.4486, 1.0418, 1.0579)),
                  "heap": ((-0.4740, 0.0040, -0.3110), (0.4348, 0.1628, 0.3419))}
SH_HEAP_AT = {"seated": (0.05, -0.62), "floor": (0.62, -1.15)}   # == CampaignShroud.HEAP_AT (game x, z) in Blender xy
SH_PEEK = {"seated": [("Left", "foot"), ("Right", "foot"), ("Left", "hand")],
           # lying face down, the arms are under the sheet: only the bare feet show
           "floor": [("Left", "foot"), ("Right", "foot")]}
SH_CELL = {("seated", 0): 0, ("seated", 1): 1, ("seated", 2): 2, ("floor", 0): 3, ("floor", 1): 4}
SH_TAG_CELL = 5
SH_LOW_TRIS = {"foot": 1150, "hand": 1500}
SH_TINTS = [(0.46, 0.43, 0.37), (0.43, 0.43, 0.41), (0.49, 0.415, 0.33)]   # CampaignShroud.TINTS (preview only)
SH_IMG = "campaign_shroud_w2_linen"      # embedded image names: <SH_IMG>_albedo / _normal / _orm in all three GLBs
SH_VERSION = 3


def _np_vnoise(h, w, cell, seed):
    rng = np.random.default_rng(seed)
    gh, gw = int(h / cell) + 3, int(w / cell) + 3
    g = rng.random((gh, gw)).astype(np.float32)
    y = np.arange(h, dtype=np.float32) / cell
    x = np.arange(w, dtype=np.float32) / cell
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = y - yi, x - xi
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    a = g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx
    b = g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx
    return a * (1 - fy[:, None]) + b * fy[:, None]


def _np_fbm(h, w, cell, seed, octaves=4, gain=0.55):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += _np_vnoise(h, w, max(cell / (2 ** o), 1.5), seed + o * 17) * amp
        tot += amp
        amp *= gain
    return out / tot


def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def _mix3(a, b, t):
    return a + (np.asarray(b, np.float32) - a) * np.asarray(t, np.float32)[..., None]


def _load_rgb(path, size=None):
    """Image as float RGB, top row first (bpy loader: no Pillow inside Blender)."""
    img = bpy.data.images.load(path, check_existing=False)
    if size:
        img.scale(size[0], size[1])
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(h, w, 4)[::-1, :, :3].copy()


def _resample(img, w, h):
    """Bilinear resize of a float image (top row first)."""
    H0, W0 = img.shape[:2]
    ys = (np.arange(h) + 0.5) * H0 / h - 0.5
    xs = (np.arange(w) + 0.5) * W0 / w - 0.5
    y0 = np.clip(np.floor(ys).astype(int), 0, H0 - 1)
    x0 = np.clip(np.floor(xs).astype(int), 0, W0 - 1)
    y1, x1 = np.clip(y0 + 1, 0, H0 - 1), np.clip(x0 + 1, 0, W0 - 1)
    fy = np.clip(ys - y0, 0, 1)[:, None, None]
    fx = np.clip(xs - x0, 0, 1)[None, :, None]
    a = img[y0][:, x0] * (1 - fx) + img[y0][:, x1] * fx
    b = img[y1][:, x0] * (1 - fx) + img[y1][:, x1] * fx
    return a * (1 - fy) + b * fy


def _tile(img, w, h, ox=0, oy=0):
    """Wrap-tile a (seamless) image over w x h starting at pixel offset (ox, oy)."""
    H0, W0 = img.shape[:2]
    ys = (np.arange(h) + oy) % H0
    xs = (np.arange(w) + ox) % W0
    return img[ys][:, xs]


def _blur_aniso(a, rx, ry, iters=1):
    """Box blur with separate horizontal / vertical radii (weave-following capillary spread)."""
    out = a.copy()
    for _ in range(iters):
        if rx > 0:
            acc = out.copy()
            for d in range(1, rx + 1):
                acc += np.roll(out, d, 1) + np.roll(out, -d, 1)
            out = acc / (2 * rx + 1)
        if ry > 0:
            acc = out.copy()
            for d in range(1, ry + 1):
                acc += np.roll(out, d, 0) + np.roll(out, -d, 0)
            out = acc / (2 * ry + 1)
    return out


def sh_atlas():
    """The linen (rows 0..H-1 top first, columns 0..W-1), the cord strip and the base of the limb strip.
    Returns albedo (sRGB), height (metres-ish, for the normal), scan normal (tangent, 0..1), roughness, ao."""
    S, H = SH_SIZE, SH_SIZE - SH_STRIP
    W = int(round(SH_U1 * S))
    # ---- the scan: Fabric001 (washed, crinkled linen) at about true scale (the 724 x 1024 scan covers ~0.21 x 0.30 m;
    # the atlas holds ~1.55 m across W and ~1.8 m down H), tiled twice at different offsets and blended through a
    # slow mask so no repeat reads
    col = _load_rgb(os.path.join(SH_FABRIC, "Fabric001_1K-JPG_Color.jpg"))
    nrm = _load_rgb(os.path.join(SH_FABRIC, "Fabric001_1K-JPG_NormalGL.jpg"))
    rgh = _load_rgb(os.path.join(SH_FABRIC, "Fabric001_1K-JPG_Roughness.jpg"))
    tw, th = int(round(0.21 * W / 1.55)), int(round(0.30 * H / 1.80))
    tiles = [_resample(x, tw, th) for x in (col, nrm, rgh)]
    msk = _smooth(0.35, 0.65, _np_fbm(H, W, 150.0, 3))[..., None]
    lay = []
    for x in tiles:
        a = _tile(x, W, H, 0, 0)
        b = _tile(x, W, H, tw // 2 + 17, th // 3 + 5)
        lay.append(a * (1 - msk) + b * msk)
    col_t, nrm_t, rgh_t = lay
    lum_t = col_t.mean(axis=2)
    weave = lum_t - lum_t.mean()

    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    base = np.zeros((H, W, 3), np.float32)
    base[:] = np.array([0.585, 0.548, 0.462], np.float32)          # unbleached institutional linen
    base += (weave * 1.10)[..., None]
    # slubs: thick runs in single warp / weft threads (the weave itself is finer than a texel)
    slub_u = _smooth(0.78, 0.95, _np_vnoise(H, W, 1.0, 5) * 0.55 + _blur_aniso(_np_vnoise(H, W, 1.0, 6), 6, 0) * 0.45)
    slub_v = _smooth(0.78, 0.95, _np_vnoise(H, W, 1.0, 7) * 0.55 + _blur_aniso(_np_vnoise(H, W, 1.0, 8), 0, 6) * 0.45)
    thread_u = _np_vnoise(H, 1, 1.6, 9)[:, :1] - 0.5
    thread_v = _np_vnoise(1, W, 1.6, 11)[:1, :] - 0.5
    base *= (1.0 + 0.045 * (slub_u + slub_v) + 0.030 * thread_u + 0.030 * thread_v)[..., None]
    height = weave * 0.6 + (slub_u + slub_v) * 0.25 + (thread_u + thread_v) * 0.15

    # ---- age: uneven yellowing, a grey wash where it was boiled, mildew colonies
    yel = _smooth(0.40, 0.78, _np_fbm(H, W, 230.0, 21))
    base = _mix3(base, [0.500, 0.415, 0.270], yel * 0.40)
    base = _mix3(base, [0.430, 0.420, 0.390], _smooth(0.55, 0.80, _np_fbm(H, W, 170.0, 23)) * 0.30)
    colony = _smooth(0.60, 0.74, _np_fbm(H, W, 95.0, 83))
    speck = _smooth(0.66, 0.80, _np_vnoise(H, W, 2.2, 81)) * colony
    base = _mix3(base, [0.205, 0.215, 0.160], speck * 0.62)
    base = _mix3(base, [0.330, 0.330, 0.270], _blur_aniso(speck, 2, 2) * colony * 0.35)

    # ---- old body-fluid seepage: broad soaks dried in rings (several wet / dry cycles), feathered along the weave
    for seed, tint, edge, th_, amt in [(31, [0.430, 0.330, 0.185], [0.300, 0.215, 0.115], 0.63, 0.30),
                                       (47, [0.395, 0.315, 0.205], [0.270, 0.205, 0.135], 0.66, 0.26),
                                       (53, [0.360, 0.270, 0.170], [0.250, 0.175, 0.105], 0.70, 0.24)]:
        f = _np_fbm(H, W, 160.0, seed, 5) + (_np_fbm(H, W, 12.0, seed + 3) - 0.5) * 0.08
        f = _blur_aniso(f, 2, 0) * 0.5 + _blur_aniso(f, 0, 2) * 0.5
        inside = _smooth(th_ - 0.07, th_ + 0.05, f)
        broken = _smooth(0.40, 0.66, _np_fbm(H, W, 60.0, seed + 7))
        rings = np.zeros_like(f)
        for k, dk in enumerate((0.0, 0.022, 0.047)):
            rings = np.maximum(rings, np.exp(-((f - th_ - dk) / 0.0055) ** 2) * (1.0 - 0.3 * k))
        base = _mix3(base, tint, inside * (amt + 0.20 * _np_fbm(H, W, 34.0, seed + 11)))
        base = _mix3(base, edge, rings * broken * 0.42)
        height -= rings * broken * 0.12

    # ---- old dried blood: a few soaks with dark coffee-ring rims, wicked along warp and weft, and spatter
    rng = np.random.default_rng(7)
    warp = _np_fbm(H, W, 24.0, 91) - 0.5
    fine = _np_fbm(H, W, 6.0, 93) - 0.5
    for cx, cy, r, k in [(0.46, 0.22, 66, 1.0), (0.61, 0.46, 40, 0.85), (0.27, 0.60, 30, 0.75), (0.72, 0.76, 46, 0.9),
                         (0.38, 0.88, 20, 0.7), (0.83, 0.31, 18, 0.6)]:
        d = np.hypot(xx - cx * W, (yy - cy * H) * 1.12) / r + warp * 1.15 + fine * 0.30
        d = np.minimum(d, _blur_aniso(d, 3, 0) + 0.04)
        core = 1.0 - _smooth(0.20, 1.10, d)
        wick = (1.0 - _smooth(0.85, 1.35, _blur_aniso(d, 5, 1) * 0.5 + _blur_aniso(d, 1, 5) * 0.5)) * (1 - core)
        rim = np.exp(-((d - 0.97) / 0.045) ** 2) * _smooth(0.38, 0.62, fine + 0.5)
        base = _mix3(base, [0.235, 0.090, 0.055], np.clip(core * (0.70 + 0.45 * warp), 0, 1) * k)
        base = _mix3(base, [0.330, 0.200, 0.140], wick * 0.30 * k)
        base = _mix3(base, [0.150, 0.055, 0.035], rim * 0.55 * k)
        height += core * 0.05 * k
        for _ in range(int(18 * k)):
            a = rng.random() * 6.283
            q = r * (1.05 + rng.random() * 1.3)
            rr = 1.0 + rng.random() ** 3 * 5.0
            dd = np.hypot(xx - (cx * W + math.cos(a) * q), yy - (cy * H + math.sin(a) * q)) / rr
            base = _mix3(base, [0.200, 0.080, 0.048], (1.0 - _smooth(0.4, 1.2, dd)) * 0.66)

    # ---- rust: it lay on an iron gurney once (a short row of orange-brown bar marks)
    for i in range(5):
        cy = 0.36 + i * 0.045
        bar = np.exp(-((yy - cy * H) / 2.4) ** 2) * _smooth(0.10, 0.16, xx / W) * (1 - _smooth(0.30, 0.36, xx / W))
        bar *= _smooth(0.35, 0.65, _np_fbm(H, W, 9.0, 140 + i))
        base = _mix3(base, [0.420, 0.220, 0.090], np.clip(bar, 0, 1) * 0.55)

    # ---- handled, dirty hems; a darned and patched tear; a few moth holes
    edge_d = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy))
    grime = _smooth(0.42, 0.74, _np_fbm(H, W, 70.0, 61))
    hem = 1.0 - _smooth(5.0, 130.0, edge_d + (_np_fbm(H, W, 40.0, 63) - 0.5) * 110.0)
    base = _mix3(base, [0.250, 0.205, 0.150], np.clip(hem * (0.40 + 0.60 * grime), 0, 1) * 0.70)
    px, py, pw, ph = 0.69 * W, 0.57 * H, 64, 52                     # the patch, sewn on with a running stitch
    inpatch = (np.abs(xx - px) < pw / 2) & (np.abs(yy - py) < ph / 2)
    base[inpatch] = base[inpatch] * np.array([1.06, 1.05, 1.02], np.float32) + 0.012
    ring_d = np.maximum(np.abs(xx - px) - pw / 2, np.abs(yy - py) - ph / 2)
    seam = np.exp(-((ring_d + 3.0) / 1.0) ** 2) * (np.mod(xx + yy, 7.0) < 4.0)
    base = _mix3(base, [0.300, 0.270, 0.220], seam * 0.75)
    height += inpatch * 0.18 - seam * 0.35
    height -= np.exp(-(ring_d / 1.3) ** 2) * 0.25
    darn_d = np.hypot((xx - 0.22 * W) / 1.0, (yy - 0.30 * H) / 2.2)
    darn = (darn_d < 14) * (np.mod(xx, 3.0) < 1.6)
    base = _mix3(base, [0.640, 0.610, 0.540], darn * 0.55)
    height += darn * 0.25
    # moth holes: small round holes with ragged edges, clustered where the cloth was stored folded (value noise
    # thresholded this high reads as zig-zag "bolt" marks along its lattice)
    hole = np.zeros((H, W), np.float32)
    clus = _smooth(0.50, 0.72, _np_fbm(H, W, 70.0, 103))
    rag = _np_fbm(H, W, 2.5, 105) - 0.5
    rng_h = np.random.default_rng(101)
    placed = 0
    while placed < 34:
        hx_, hy_ = rng_h.random() * W, rng_h.random() * H
        if rng_h.random() > clus[int(hy_), int(hx_)] * 0.9 + 0.04:
            continue
        r_ = 1.3 + rng_h.random() ** 2 * 3.2
        x0_, x1_ = max(int(hx_ - r_ * 3), 0), min(int(hx_ + r_ * 3) + 1, W)
        y0_, y1_ = max(int(hy_ - r_ * 3), 0), min(int(hy_ + r_ * 3) + 1, H)
        d_ = np.hypot(xx[y0_:y1_, x0_:x1_] - hx_, (yy[y0_:y1_, x0_:x1_] - hy_) * 1.15) / r_
        d_ = d_ + rag[y0_:y1_, x0_:x1_] * 0.9
        hole[y0_:y1_, x0_:x1_] = np.maximum(hole[y0_:y1_, x0_:x1_], 1.0 - _smooth(0.70, 1.0, d_))
        placed += 1
    fray = np.clip(_blur_aniso(hole, 2, 2) * 2.0 - hole, 0, 1)
    base = _mix3(base, [0.700, 0.660, 0.580], fray * 0.45)
    base = _mix3(base, [0.045, 0.035, 0.025], hole)
    height -= hole * 0.6

    # ---- laundry ink stamp near the foot hem, half washed out
    stamp_p = os.path.join(DECAL_DIR, "w2_shroud_stamp.png")
    if os.path.isfile(stamp_p):
        st = _load_rgb(stamp_p).mean(axis=2)
        sh_, sw_ = st.shape
        x0, y0 = int(0.10 * W), int(0.80 * H)
        sub = st[: min(sh_, H - y0), : min(sw_, W - x0)]
        wash = (0.55 + 0.45 * _np_fbm(*sub.shape, 14.0, 171)) * (0.65 + 0.35 * _np_vnoise(*sub.shape, 2.0, 173))
        ink = np.clip(sub * wash, 0, 1)
        reg = base[y0:y0 + sub.shape[0], x0:x0 + sub.shape[1]]
        base[y0:y0 + sub.shape[0], x0:x0 + sub.shape[1]] = _mix3(reg, [0.190, 0.165, 0.245], ink * 0.78)

    # ---- the turned-and-stitched hem: a double run of stitches just inside each edge, and the fold line
    for off in (11.0, 17.0):
        for dist, along in [(xx, yy), (W - 1 - xx, yy), (yy, xx), (H - 1 - yy, xx)]:
            line = np.exp(-((dist - off) / 1.1) ** 2) * (np.mod(along, 11.0) < 7.0)
            base = _mix3(base, [0.300, 0.262, 0.200], line * 0.70)
            height -= line * 0.32
    fold = np.exp(-((edge_d - 23.0) / 2.2) ** 2)
    height += fold * 0.28 + _smooth(23.0, 0.0, edge_d) * 0.12        # the doubled hem stands a little proud
    base *= (1.0 - fold * 0.08)[..., None]

    albedo = np.zeros((S, S, 3), np.float32)
    albedo[:H, :W] = np.clip(base, 0, 1)
    rough = np.full((S, S), 0.66, np.float32)
    rgh_l = rgh_t.mean(axis=2)
    stain_dark = np.clip(1.0 - base.mean(axis=2) / 0.50, 0, 1)
    rough[:H, :W] = np.clip(0.90 + (rgh_l - rgh_l.mean()) * 0.40 - stain_dark * 0.10 - hole * 0.05, 0.72, 1.0)
    hgt = np.zeros((S, S), np.float32)
    hgt[:H, :W] = height
    nscan = np.zeros((S, S, 3), np.float32)
    nscan[:] = (0.5, 0.5, 1.0)
    nscan[:H, :W] = nrm_t

    # the two columns between the linen and the cord strip repeat the hem, so mip levels do not bleed a seam
    albedo[:H, W:W + 2] = albedo[:H, W - 1:W]
    rough[:H, W:W + 2] = rough[:H, W - 1:W]
    # ---- the cord strip (u from SH_CORD_U[0] to SH_CORD_U[1] once round the cord): three-ply hemp, grimy, frayed
    cx0 = W + 2
    cw = S - cx0
    cyy, cxx = np.mgrid[0:H, 0:cw].astype(np.float32)
    u_lo, u_hi = SH_CORD_U[0] * S - cx0, SH_CORD_U[1] * S - cx0
    a_ = (cxx - u_lo) / (u_hi - u_lo) * 2 * PI     # around the cord
    lay_ = np.cos(3.0 * a_ - cyy * 2 * PI / 9.0)   # three strands, 9 px per lay
    fib = _np_vnoise(H, cw, 1.0, 191) - 0.5
    ccol = np.array([0.430, 0.360, 0.255], np.float32) * (0.80 + 0.22 * lay_ + 0.18 * fib)[..., None]
    ccol = _mix3(ccol, [0.200, 0.165, 0.120], _smooth(0.45, 0.85, _np_fbm(H, cw, 30.0, 193)) * 0.55)
    ccol = _mix3(ccol, [0.300, 0.150, 0.090], _smooth(0.62, 0.80, _np_fbm(H, cw, 22.0, 195)) * 0.45)
    albedo[:H, cx0:] = np.clip(ccol, 0, 1)
    hgt[:H, cx0:] = lay_ * 0.55 + fib * 0.3
    rough[:H, cx0:] = 0.93
    # limb strip background (dilated skin tone; the bakes overwrite the islands)
    albedo[H:] = np.array([0.335, 0.285, 0.250], np.float32)
    ao = np.ones((S, S), np.float32)
    ao[:H, :W] = np.clip(1.0 - np.clip(-height, 0, 1) * 0.25 - hole * 0.3, 0.6, 1.0)
    return albedo, hgt, nscan, rough, ao


def sh_normal(hgt, nscan, strength=1.25, scan_k=1.0):
    """Tangent normal from the height field, combined with the scanned crease normal (OpenGL convention)."""
    gy, gx = np.gradient(hgt)
    n = nscan * 2.0 - 1.0
    n[..., 0] = n[..., 0] * scan_k - gx * strength
    n[..., 1] = n[..., 1] * scan_k + gy * strength
    n[..., 2] = np.maximum(n[..., 2], 0.2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def sh_to_image(name, rgb, srgb):
    h, w = rgb.shape[:2]
    old = bpy.data.images.get(name)
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.new(name, w, h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    a = np.ones((h, w, 4), np.float32)
    a[..., :3] = rgb[::-1]
    img.pixels.foreach_set(a.ravel())
    return img


def sh_from_image(img):
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1, :, :3].copy()


# ---------------------------------------------------------------- body
def sh_load_body(pose):
    verts, uvs, faces, face_surf, surf_names = [], [], [], [], []
    for line in open(os.path.join(SH_POSE_DIR, "patient_%s.obj" % pose)):
        p = line.split()
        if not p:
            continue
        if p[0] == "o":
            surf_names.append(p[1])
        elif p[0] == "v":
            x, y, z = map(float, p[1:4])
            verts.append((x, -z, y))
        elif p[0] == "vt":
            uvs.append((float(p[1]), float(p[2])))
        elif p[0] == "f":
            faces.append([int(s.split("/")[0]) - 1 for s in p[1:4]])
            face_surf.append(len(surf_names) - 1)
    bones = open(os.path.join(SH_POSE_DIR, "patient_%s_bones.txt" % pose)).read().split("\n")
    meta = json.load(open(os.path.join(SH_POSE_DIR, "meta.json")))[pose.upper()]
    return {"verts": verts, "uvs": uvs, "faces": faces, "face_surf": face_surf, "surfs": surf_names, "bones": bones,
            "meta": meta}


def sh_bpos(body, name):
    x, y, z = body["meta"]["bones"][name]
    return Vector((x, -z, y))


def sh_obj(name, verts, faces, uvs=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs is not None:
        layer = me.uv_layers.new(name="UVMap")
        k = 0
        for f in faces:
            for i in f:
                layer.data[k].uv = uvs[i]
                k += 1
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def sh_collider(ob, friction=12.0, outer=0.008, inner=0.02):
    ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = outer
    ob.collision.thickness_inner = inner
    ob.collision.cloth_friction = friction


def sh_colliders(pose, body):
    out = []
    shell = sh_obj("body_col", body["verts"], body["faces"])
    rm = shell.modifiers.new("Remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = 0.013
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(shell.evaluated_get(dg))
    bpy.data.objects.remove(shell)
    ob = bpy.data.objects.new("body_col", me)
    bpy.context.scene.collection.objects.link(ob)
    sh_collider(ob, 45.0)
    out.append(ob)
    floor = sh_obj("floor_col", [(-3, -4, 0), (3, -4, 0), (3, 2, 0), (-3, 2, 0)], [[0, 1, 2, 3]])
    sh_collider(floor, 55.0)
    out.append(floor)
    wall = SH_SHEETS[pose]["wall"]
    if wall is not None:
        w = sh_obj("wall_col", [(-3, wall, 0), (3, wall, 0), (3, wall, 3), (-3, wall, 3)], [[0, 1, 2, 3]])
        sh_collider(w, 25.0)
        out.append(w)
    return out


# ---------------------------------------------------------------- cloth
def sh_grid(nx, ny, fn):
    verts, faces = [], []
    for j in range(ny):
        for i in range(nx):
            verts.append(fn(i / (nx - 1), j / (ny - 1)))
    for j in range(ny - 1):
        for i in range(nx - 1):
            a = j * nx + i
            faces.append([a, a + 1, a + nx + 1, a + nx])
    return verts, faces


def sh_simulate(ob, frames, self_col=True, bending=0.55, compression=12.0, pin_group="", mass=0.15, air=1.8,
                shear=5.0, quality=10, rest_key=None):
    mod = ob.modifiers.new("Cloth", "CLOTH")
    s = mod.settings
    if rest_key is not None:
        s.rest_shape_key = rest_key
    s.quality = quality
    s.mass = mass
    s.air_damping = air
    s.tension_stiffness = 16.0
    s.compression_stiffness = compression
    s.shear_stiffness = shear
    s.bending_stiffness = bending
    s.tension_damping = 8.0
    s.compression_damping = 8.0
    s.shear_damping = 5.0
    s.bending_damping = 0.9
    if pin_group:
        s.vertex_group_mass = pin_group
        s.pin_stiffness = 1.0
    c = mod.collision_settings
    c.use_collision = True
    c.collision_quality = 5
    c.distance_min = 0.006
    c.friction = 8.0
    c.use_self_collision = self_col
    c.self_distance_min = 0.0045
    c.self_friction = 8.0
    mod.point_cache.frame_start = 1
    mod.point_cache.frame_end = frames
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, frames
    t0 = time.time()
    for f in range(1, frames + 1):
        scene.frame_set(f)
        if f % 20 == 0:
            print("    sim frame %d/%d  %.0fs" % (f, frames, time.time() - t0))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    co = np.array([tuple(v.co) for v in me.vertices], np.float64)
    bpy.data.meshes.remove(me)
    return co


def sh_cached(name, key, fn, resim):
    """Cloth sims take minutes: keep the result until its inputs change (--resim forces them)."""
    path = os.path.join(CACHE_DIR, "sim_w2_%s.npz" % name)
    key = json.dumps(key, sort_keys=True)
    if not resim and os.path.exists(path):
        z = np.load(path)
        if str(z["key"]) == key:
            print("  ", name, "sim from cache")
            return z["co"]
    t = time.time()
    co = fn()
    np.savez(path, key=key, co=co)
    print("  ", name, "sim done in %.0f s" % (time.time() - t))
    return co


def sh_grid_normals(A):
    """Per-vertex normals of a (rows, cols, 3) grid surface."""
    du = np.zeros_like(A)
    dv = np.zeros_like(A)
    du[:, 1:-1] = A[:, 2:] - A[:, :-2]
    du[:, 0] = A[:, 1] - A[:, 0]
    du[:, -1] = A[:, -1] - A[:, -2]
    dv[1:-1] = A[2:] - A[:-2]
    dv[0] = A[1] - A[0]
    dv[-1] = A[-1] - A[-2]
    n = np.cross(du, dv)
    ln = np.linalg.norm(n, axis=-1, keepdims=True)
    return np.where(ln > 1e-12, n / np.maximum(ln, 1e-12), np.array([0, 0, 1.0]))


def sh_sample(A, nx, ny):
    """Bilinear sample of a (rows, cols, k) grid at an nx x ny lattice over the same (u, v) square."""
    hy, hx = A.shape[:2]
    us = np.linspace(0, hx - 1, nx)
    vs = np.linspace(0, hy - 1, ny)
    i0 = np.clip(np.floor(us).astype(int), 0, hx - 2)
    j0 = np.clip(np.floor(vs).astype(int), 0, hy - 2)
    fu = (us - i0)[None, :, None]
    fv = (vs - j0)[:, None, None]
    a = A[j0][:, i0] * (1 - fu) + A[j0][:, i0 + 1] * fu
    b = A[j0 + 1][:, i0] * (1 - fu) + A[j0 + 1][:, i0 + 1] * fu
    return a * (1 - fv) + b * fv


def sh_low(co, hx, hy, smooth_n=2):
    """Low grid points + normals from a cloth result: normals are taken on the fine surface, blurred over a few cells
    so creases finer than the low mesh still shade, then sampled."""
    A = co.reshape(hy, hx, 3)
    N = sh_grid_normals(A)
    for _ in range(smooth_n):
        Nb = N.copy()
        Nb[1:-1, 1:-1] = (N[1:-1, 1:-1] * 4 + N[:-2, 1:-1] + N[2:, 1:-1] + N[1:-1, :-2] + N[1:-1, 2:]) / 8.0
        N = Nb / np.linalg.norm(Nb, axis=-1, keepdims=True)
    P = sh_sample(A, SH_NX, SH_NY).reshape(-1, 3)
    Nl = sh_sample(N, SH_NX, SH_NY).reshape(-1, 3)
    Nl /= np.maximum(np.linalg.norm(Nl, axis=1, keepdims=True), 1e-9)
    return P, Nl


def sh_quads(nx, ny):
    q = []
    for j in range(ny - 1):
        for i in range(nx - 1):
            a = j * nx + i
            q.append([a, a + 1, a + nx + 1, a + nx])
    return q


def sh_drape(pose, body):
    spec = SH_SHEETS[pose]
    x0, x1, y0, y1 = spec["rect"]
    hx, hy = spec["sim"]
    crown = max((Vector(v) for v, b in zip(body["verts"], body["bones"]) if "Head" in b), key=lambda v: v.z)
    height = spec["z"] if spec["z"] is not None else crown.z + 0.012
    pin_r = spec["pin"]

    def start(u, v):
        x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * v
        wob = noise.noise(Vector((u * 5.0, v * 5.0, 0.7))) * 0.018 + noise.noise(Vector((u * 13.0, v * 13.0, 3.1))) * 0.006
        if pin_r > 0.0:
            wob *= min(1.0, math.hypot(x - crown.x, y - crown.y) / 0.25)
        return (x, y, height + wob)

    verts, faces = sh_grid(hx, hy, start)
    sheet = sh_obj("sheet_sim", verts, faces)
    group = ""
    pins = []
    if pin_r > 0.0:
        vg = sheet.vertex_groups.new(name="pin")
        pins = [i for i, v in enumerate(verts) if math.hypot(v[0] - crown.x, v[1] - crown.y) < pin_r]
        vg.add(pins, 1.0, "REPLACE")
        group = "pin"
    cols = sh_colliders(pose, body)
    co = sh_simulate(sheet, spec["frames"], pin_group=group)
    bpy.data.objects.remove(sheet)
    if spec.get("cinch"):
        co = sh_cinch(co, faces, verts, pins, body, cols, spec["cinch"])
    for c in cols:
        bpy.data.objects.remove(c)
    co[:, 2] = np.maximum(co[:, 2], 0.004)
    return co


def sh_ring(body, n=48):
    """Where the cord goes round the neck: centre, axis, in-plane basis (e1 = the way the body faces) and, per angle,
    the radius it must stay outside (the head and neck there, plus the linen and a loose knot). The slumped patient's
    head hangs forward, so the loop sits at the skull base, square to the neck: from a standing player's eye the
    cord shows across the nape (measured: the rest of the body stays 15 cm clear of that plane's loop)."""
    neck, head = sh_bpos(body, "neck_bone"), sh_bpos(body, "head_bone")
    axis = (head - neck).normalized()
    c = neck.lerp(head, SH_SHEETS["seated"].get("ring_f", 1.0))
    fwd = Vector((0.0, -1.0, 0.0))
    e1 = (fwd - axis * fwd.dot(axis)).normalized()
    e2 = axis.cross(e1).normalized()
    Vb = np.array(body["verts"], np.float64)
    surf_v = np.zeros(len(Vb), bool)
    for k, f in enumerate(body["faces"]):
        if body["surfs"][body["face_surf"][k]].startswith(("Neck__", "Head__")):
            surf_v[f] = True
    own = np.array(["Head" in b or "Neck" in b for b in body["bones"][:len(Vb)]]) | surf_v
    ax = np.array(axis)
    d = Vb - np.array(c)
    h = d @ ax
    rad = d - np.outer(h, ax)
    dist = np.linalg.norm(rad, axis=1)
    m = (np.abs(h) < 0.014) & (dist < 0.16) & own
    ang = np.arctan2(rad[m] @ np.array(e2), rad[m] @ np.array(e1))
    bins = np.floor((ang + PI) / (2 * PI) * n).astype(int) % n
    r = np.full(n, -1.0)
    np.maximum.at(r, bins, dist[m])
    for _ in range(n):
        if (r > 0).all():
            break
        e = r <= 0
        r[e] = np.maximum(np.roll(r, 1), np.roll(r, -1))[e]
    r = np.maximum(r, np.maximum(np.roll(r, 1), np.roll(r, -1)))
    r = (np.roll(r, 1) + 2.0 * r + np.roll(r, -1)) / 4.0
    th = -PI + 2 * PI * (np.arange(n) + 0.5) / n
    return dict(c=c, axis=axis, e1=e1, e2=e2, r=r + 0.022, th=th, n=n)


def sh_ring_tube(pts, r, sides=8):
    """Closed tube round a closed polyline (collider for the cinch)."""
    n = len(pts)
    verts, faces = [], []
    for i in range(n):
        p = Vector(pts[i])
        t = (Vector(pts[(i + 1) % n]) - Vector(pts[i - 1])).normalized()
        a = t.orthogonal().normalized()
        b = t.cross(a)
        for s in range(sides):
            ang = 2 * PI * s / sides
            verts.append(tuple(p + (a * math.cos(ang) + b * math.sin(ang)) * r))
    for i in range(n):
        j = (i + 1) % n
        for s in range(sides):
            s2 = (s + 1) % sides
            faces.append([i * sides + s, i * sides + s2, j * sides + s2, j * sides + s])
    return verts, faces


def sh_cinch(co, faces, rest, pins, body, cols, frames):
    """A cord drawn tight round the neck over the settled linen: a loop collider shrinks from just outside the drape
    onto the neck, gathering the cloth into a tied-off head and slack shoulders. Rest lengths stay the flat sheet's."""
    ring = sh_ring(body)
    c, e1, e2, rr, th = ring["c"], ring["e1"], ring["e2"], ring["r"], ring["th"]
    tree = BVHTree.FromPolygons([tuple(p) for p in co], faces)
    r0 = np.zeros(len(th))
    for k, t in enumerate(th):
        d = e1 * math.cos(t) + e2 * math.sin(t)
        hit = tree.ray_cast(c, d, 0.6)
        r0[k] = (hit[3] + 0.025) if hit[0] is not None else rr[k] + 0.06
    r0 = np.maximum(r0, rr + 0.02)
    print("    cinch: drape radius at the neck %.3f..%.3f m, cord %.3f..%.3f m" % (
        r0.min() - 0.025, r0.max() - 0.025, rr.min(), rr.max()))

    def path(radii):
        return [c + (e1 * math.cos(t) + e2 * math.sin(t)) * float(q) for t, q in zip(th, radii)]
    v0, cf = sh_ring_tube(path(r0), 0.005)
    v1, _ = sh_ring_tube(path(rr), 0.005)
    loop = sh_obj("cinch_col", v0, cf)
    loop.shape_key_add(name="Basis", from_mix=False)
    kt = loop.shape_key_add(name="tight", from_mix=False)
    for i, p in enumerate(v1):
        kt.data[i].co = p
    kt.value = 0.0
    kt.keyframe_insert("value", frame=1)
    kt.value = 1.0
    kt.keyframe_insert("value", frame=int(frames * 0.6))
    sh_collider(loop, friction=30.0, outer=0.003, inner=0.004)
    sheet = sh_obj("sheet_cinch", [tuple(p) for p in co], faces)
    sheet.shape_key_add(name="Basis", from_mix=False)
    kr = sheet.shape_key_add(name="rest", from_mix=False)
    for i, p in enumerate(rest):
        kr.data[i].co = p
    kr.value = 0.0
    group = ""
    if pins:
        vg = sheet.vertex_groups.new(name="pin")
        vg.add(pins, 1.0, "REPLACE")
        group = "pin"
    out = sh_simulate(sheet, frames, pin_group=group, rest_key=kr)
    bpy.data.objects.remove(sheet)
    bpy.data.objects.remove(loop)
    return out


def sh_relax(A, rounds):
    """Taubin smoothing over a (rows, cols, 3) grid: irons out creases finer than the low mesh, keeps the volume."""
    A = A.copy()
    for it in range(rounds * 2):
        lam = 0.55 if it % 2 == 0 else -0.57
        acc = np.zeros_like(A)
        cnt = np.zeros(A.shape[:2] + (1,))
        acc[1:] += A[:-1]
        cnt[1:] += 1
        acc[:-1] += A[1:]
        cnt[:-1] += 1
        acc[:, 1:] += A[:, :-1]
        cnt[:, 1:] += 1
        acc[:, :-1] += A[:, 1:]
        cnt[:, :-1] += 1
        A = A + (acc / cnt - A) * lam
    return A


def sh_heap_sim():
    """The same sheet thrown aside: rucked into broad folds, a little bunched on itself, dropped and left to settle."""
    hx, hy = SH_HEAP["sim"]
    W, L = SH_HEAP["W"], SH_HEAP["L"]

    def flat(u, v):
        return Vector(((u - 0.5) * W, (v - 0.5) * L, 0.02))

    def rucked(u, v):
        # the legacy recipe (its heap footprint is what CampaignShroud.HEAP_AT was tuned to), with a finer ripple
        p = flat(u, v)
        a = noise.noise(Vector((u * 1.7, v * 1.9, 1.3)))
        b = noise.noise(Vector((u * 2.6, v * 2.2, 7.7)))
        c = noise.noise(Vector((u * 6.1, v * 5.3, 3.3)))
        x = p.x * 0.66 + 0.045 * math.sin(p.y * 6.5 + a * 2.0) + a * 0.08
        y = p.y * 0.55 + 0.040 * math.sin(p.x * 7.0 + b * 2.0) + b * 0.07
        z = 0.10 + 0.065 * math.sin(p.x * 10.5 + p.y * 3.0 + a * 3.0) + 0.030 * math.sin(p.y * 9.0 - p.x * 4.0)
        z += b * 0.04 + c * 0.014 + 0.07 * math.exp(-((p.x + 0.1) ** 2 + (p.y - 0.15) ** 2) / 0.09)
        return Vector((x, y, max(0.012, z)))

    verts, faces = sh_grid(hx, hy, flat)
    sheet = sh_obj("heap_sim", verts, faces)
    sheet.shape_key_add(name="Basis", from_mix=False)
    kc = sheet.shape_key_add(name="start", from_mix=False)
    for j in range(hy):
        for i in range(hx):
            kc.data[j * hx + i].co = rucked(i / (hx - 1), j / (hy - 1))
    kc.value = 1.0
    floor = sh_obj("floor_col", [(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [[0, 1, 2, 3]])
    sh_collider(floor, 40.0)
    co = sh_simulate(sheet, SH_HEAP["frames"], True, 4.0, 3.0, mass=0.12, air=2.2, shear=4.0)
    bpy.data.objects.remove(sheet)
    bpy.data.objects.remove(floor)
    A = sh_relax(co.reshape(hy, hx, 3), SH_HEAP["relax"])
    A[..., 2] = np.maximum(A[..., 2], 0.004)
    co = A.reshape(-1, 3)
    co[:, 0] -= co[:, 0].mean()
    co[:, 1] -= co[:, 1].mean()
    return co


def sh_lie_flat(P, N):
    """Crumpled cloth rests ON the floor: press the lowest layers down (the sim leaves them hovering on their own air)."""
    lo = P[:, 2].min()
    h = P[:, 2] - lo
    t = np.clip(h / 0.09, 0, 1)
    k = 0.25 + 0.75 * t * t * (3.0 - 2.0 * t)
    P2 = P.copy()
    P2[:, 2] = 0.004 + h * k
    N2 = N.copy()
    N2[:, 0] *= k
    N2[:, 1] *= k
    N2 /= np.linalg.norm(N2, axis=1, keepdims=True)
    return P2, N2


def sh_fix_pokethrough(P, N, body, rounds=4):
    """The real zombie lies under this sheet in game: push the low mesh out wherever the body would show through it
    (bilinear sampling of the fine sim can cut corners over noses, knees, the restraint yoke)."""
    quads = sh_quads(SH_NX, SH_NY)
    border = set()
    for j in range(SH_NY - 1):
        for i in range(SH_NX - 1):
            if i < 2 or j < 2 or i > SH_NX - 4 or j > SH_NY - 4:
                border.add(j * (SH_NX - 1) + i)
    bv = np.array(body["verts"], np.float64)[::2]
    moved_total = 0
    for rnd in range(rounds):
        tree = BVHTree.FromPolygons([tuple(p) for p in P], quads)
        push = np.zeros(len(P))
        hits = 0
        for p in bv:
            loc, nrm, fi, dist = tree.find_nearest(Vector(p), 0.05)
            if loc is None or fi in border:
                continue
            q = quads[fi]
            fn = Vector(tuple(N[q].mean(0))).normalized()
            d = (Vector(p) - loc).dot(fn)
            if d > -0.003:
                hits += 1
                for vi in q:
                    push[vi] = max(push[vi], d + 0.006)
        if hits == 0:
            break
        G = push.reshape(SH_NY, SH_NX)
        Gs = G.copy()
        Gs[1:-1, 1:-1] = np.maximum(G[1:-1, 1:-1], (G[:-2, 1:-1] + G[2:, 1:-1] + G[1:-1, :-2] + G[1:-1, 2:]) * 0.25)
        P = P + N * Gs.reshape(-1, 1)
        moved_total += int((Gs > 0).sum())
        print("    pokethrough round %d: %d body points out, %d sheet verts pushed (max %.1f mm)" % (
            rnd, hits, int((Gs > 0).sum()), Gs.max() * 1000))
    return P, moved_total


def sh_untangle(P, rounds=10, gap=0.0018):
    """Fold layers that cross each other render as black seams (the neck cinch drags a few through the cloth and the
    resampling onto the low grid adds more). Push every crossing pair of quads apart, each to the side of the other's
    plane where most of it already lies, until none are left. Returns the points, crossings before and after."""
    Q = np.array(sh_quads(SH_NX, SH_NY))
    Ql = Q.tolist()
    P = P.copy()
    first, n = None, 0
    for _ in range(rounds):
        tree = BVHTree.FromPolygons([tuple(p) for p in P], Ql)
        pairs = np.array([(a, b) for a, b in tree.overlap(tree) if a < b and not (set(Ql[a]) & set(Ql[b]))], int)
        n = len(pairs)
        first = n if first is None else first
        if n == 0:
            break
        V4 = P[Q]
        cen = V4.mean(1)
        nrm = np.cross(V4[:, 2] - V4[:, 0], V4[:, 3] - V4[:, 1])
        nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)
        acc = np.zeros_like(P)
        cnt = np.zeros(len(P))
        for a, b in ((pairs[:, 0], pairs[:, 1]), (pairs[:, 1], pairs[:, 0])):
            d = np.einsum("pkc,pc->pk", V4[a] - cen[b][:, None, :], nrm[b])
            side = np.where(d.mean(1) >= 0.0, 1.0, -1.0)
            need = np.maximum(0.0, gap - d * side[:, None])
            mv = (need * side[:, None] * 0.55)[..., None] * nrm[b][:, None, :]
            np.add.at(acc, Q[a].ravel(), mv.reshape(-1, 3))
            np.add.at(cnt, Q[a].ravel(), (need > 0).ravel().astype(np.float64))
        moved = cnt > 0
        P[moved] += acc[moved] / cnt[moved][:, None]
    return P, first, n


# ---------------------------------------------------------------- feet and hands
def sh_part_faces(body, side, kind):
    bones, verts = body["bones"], body["verts"]
    sel = set()
    kit = set()
    if kind == "foot":
        ankle = sh_bpos(body, ("l" if side == "Left" else "r") + "_foot_bone")
        for i, b in enumerate(bones):
            if ("%sFoot" % side) in b or ("%sToe" % side) in b:
                sel.add(i)
            elif ("%sLeg_" % side) in b and (Vector(verts[i]) - ankle).length < 0.52:
                sel.add(i)
        centre, reach = ankle, 0.0
    else:
        wrist = sh_bpos(body, ("l" if side == "Left" else "r") + "_hand_bone")
        for i, b in enumerate(bones):
            if ("%sHand" % side) in b:
                sel.add(i)
            elif ("%sForeArm" % side) in b and (Vector(verts[i]) - wrist).length < 0.40:
                sel.add(i)
            elif ("%sArm_" % side) in b and (Vector(verts[i]) - wrist).length < 0.46:
                sel.add(i)
        # the patient kit rides on bone attachments (no skin weights): the broken cuff, tendons and split nails
        kit = {k for k, n in enumerate(body["surfs"]) if n.startswith(("%sHand" % side, "%sForeArm__" % side))}
        centre, reach = wrist, 0.42
    out = []
    for k, f in enumerate(body["faces"]):
        if all(i in sel for i in f):
            out.append(k)
        elif body["face_surf"][k] in kit:
            c = sum((Vector(verts[i]) for i in f), Vector()) / 3.0
            if (c - centre).length < reach:
                out.append(k)
    return out


def sh_trim_to_hem(body, face_ids, P):
    """Keeps what shows from under the sheet plus a few centimetres of overlap, so no cut end is ever in view."""
    tree = BVHTree.FromPolygons([tuple(p) for p in P], sh_quads(SH_NX, SH_NY))

    def covered(c):
        if tree.ray_cast(c + Vector((0, 0, 0.004)), Vector((0, 0, 1)))[0] is not None:
            return True
        return tree.find_nearest(c, 0.022)[0] is not None

    cents = [sum((Vector(body["verts"][i]) for i in body["faces"][k]), Vector()) / 3.0 for k in face_ids]
    shown = [c for c in cents if not covered(c)]
    if not shown:
        return face_ids
    kd = kdtree.KDTree(len(shown))
    for n, c in enumerate(shown):
        kd.insert(c, n)
    kd.balance()
    return [k for k, c in zip(face_ids, cents) if kd.find(c)[2] < 0.13]


SH_SURF_KIND = {}     # surface name -> "skin" | "cloth" | "kit"


def sh_source_part(body, face_ids):
    """High-res source: the body faces with their own UVs, one material slot per surface kind."""
    used = sorted({i for k in face_ids for i in body["faces"][k]})
    rm = {v: n for n, v in enumerate(used)}
    faces = [[rm[i] for i in body["faces"][k]] for k in face_ids]
    ob = sh_obj("part_src", [body["verts"][i] for i in used], faces, [body["uvs"][i] for i in used])
    kinds = ["skin", "cloth", "kit"]
    for k_, fk in zip(ob.data.polygons, face_ids):
        nm = body["surfs"][body["face_surf"][fk]]
        k_.material_index = kinds.index(SH_SURF_KIND.get(nm, "skin"))
        k_.use_smooth = True
    return ob


def sh_low_part(src, target_tris):
    ob = bpy.data.objects.new("part_low", src.data.copy())
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0006)
    bm.to_mesh(ob.data)
    bm.free()
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    d = ob.modifiers.new("Decimate", "DECIMATE")
    d.ratio = min(1.0, target_tris / max(n, 1))
    d.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    ob = bpy.data.objects.new("part_low", me)
    bpy.context.scene.collection.objects.link(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    while ob.data.uv_layers:
        ob.data.uv_layers.remove(ob.data.uv_layers[0])
    ob.data.uv_layers.new(name="UVMap")
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def sh_place_in_cell(ob, cell):
    u0 = cell / 6.0
    layer = ob.data.uv_layers[0]
    for d in layer.data:
        d.uv = (u0 + 0.005 + d.uv.x * (1.0 / 6.0 - 0.010), 0.004 + d.uv.y * (SH_V0 - 0.010))


def sh_bake_material(kind, normal_bake, surf_tex):
    """Corpse limbs: the game's flesh / cloth / kit albedo, drained toward the waxy grey-ochre of a body that has
    lain in the cold, with grime in the creases; or, for the normal bake, the body's own normal maps."""
    mat = bpy.data.materials.new("src_%s_%s" % (kind, "n" if normal_bake else "a"))
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    alb_p, nrm_p, tint = surf_tex[kind]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(alb_p, check_existing=True)
    if normal_bake:
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        if nrm_p and os.path.isfile(nrm_p):
            ntex = nt.nodes.new("ShaderNodeTexImage")
            ntex.image = bpy.data.images.load(nrm_p, check_existing=True)
            ntex.image.colorspace_settings.name = "Non-Color"
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value = 0.55 if kind == "skin" else 0.8
            nt.links.new(ntex.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat
    tin = nt.nodes.new("ShaderNodeMix")
    tin.data_type = "RGBA"
    tin.blend_type = "MULTIPLY"
    tin.inputs[0].default_value = 1.0
    nt.links.new(tex.outputs["Color"], tin.inputs[6])
    tin.inputs[7].default_value = (tint[0], tint[1], tint[2], 1)
    hsv = nt.nodes.new("ShaderNodeHueSaturation")
    hsv.inputs["Saturation"].default_value = 0.50 if kind == "skin" else 0.85
    hsv.inputs["Value"].default_value = 1.30 if kind == "skin" else 1.0
    nt.links.new(tin.outputs[2], hsv.inputs["Color"])
    pale = nt.nodes.new("ShaderNodeMix")
    pale.data_type = "RGBA"
    pale.inputs[0].default_value = 0.30 if kind == "skin" else 0.10
    nt.links.new(hsv.outputs["Color"], pale.inputs[6])
    pale.inputs[7].default_value = (0.25, 0.20, 0.155, 1)
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 26.0
    nz.inputs["Detail"].default_value = 6.0
    nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeMapRange")
    ramp.inputs["From Min"].default_value = 0.50
    ramp.inputs["From Max"].default_value = 0.72
    nt.links.new(nz.outputs["Fac"], ramp.inputs["Value"])
    # grime that collects low down (soles, heels, between the toes)
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    low = nt.nodes.new("ShaderNodeMapRange")
    low.inputs["From Min"].default_value = 0.10
    low.inputs["From Max"].default_value = 0.0
    nt.links.new(sep.outputs["Z"], low.inputs["Value"])
    addm = nt.nodes.new("ShaderNodeMath")
    addm.operation = "ADD"
    addm.use_clamp = True
    nt.links.new(ramp.outputs["Result"], addm.inputs[0])
    lowk = nt.nodes.new("ShaderNodeMath")
    lowk.operation = "MULTIPLY"
    lowk.inputs[1].default_value = 0.55
    nt.links.new(low.outputs["Result"], lowk.inputs[0])
    nt.links.new(lowk.outputs[0], addm.inputs[1])
    dirt = nt.nodes.new("ShaderNodeMix")
    dirt.data_type = "RGBA"
    nt.links.new(addm.outputs[0], dirt.inputs[0])
    nt.links.new(pale.outputs[2], dirt.inputs[6])
    dirt.inputs[7].default_value = (0.075, 0.055, 0.038, 1)
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(dirt.outputs[2], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def sh_bake_part(src, low, albedo_img, normal_img, surf_tex):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    for img, kind in [(albedo_img, "EMIT"), (normal_img, "NORMAL")]:
        src.data.materials.clear()
        for k in ("skin", "cloth", "kit"):
            src.data.materials.append(sh_bake_material(k, kind == "NORMAL", surf_tex))
        mat = bpy.data.materials.new("bake_to")
        mat.use_nodes = True
        node = mat.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        mat.node_tree.nodes.active = node
        node.select = True
        low.data.materials.clear()
        low.data.materials.append(mat)
        bpy.ops.object.select_all(action="DESELECT")
        src.select_set(True)
        low.select_set(True)
        bpy.context.view_layer.objects.active = low
        scene.render.bake.use_selected_to_active = True
        scene.render.bake.cage_extrusion = 0.010
        scene.render.bake.max_ray_distance = 0.030
        scene.render.bake.margin = 4
        scene.render.bake.use_clear = False
        scene.render.bake.target = "IMAGE_TEXTURES"
        bpy.ops.object.bake(type=kind)


# ---------------------------------------------------------------- small pieces: the neck cord, the toe tag
SH_CORD_U = ((math.ceil(SH_U1 * SH_SIZE) + 4) / SH_SIZE, (SH_SIZE - 3) / SH_SIZE)
SH_CORD_V0, SH_CORD_VPM = SH_V0 + 0.012, 0.78          # cord v start, v per metre of cord (stays in the linen rows)
# pixel rectangles (col0, col1, row0, row1; row 0 = top) of the toe tag's pieces in strip cell 5
SH_TAG_PX = dict(card=(858, 958, 836, 1020), twine=(966, 1020, 836, 928), brass=(966, 1020, 936, 1020))


def sh_px_uv(rect, fu, fv):
    """(fu, fv) in 0..1 inside a pixel rectangle of the atlas (fv = 1 at its top row) -> Blender UV."""
    c0, c1, r0, r1 = rect
    return ((c0 + fu * (c1 - c0)) / SH_SIZE, 1.0 - (r1 - fv * (r1 - r0)) / SH_SIZE)


def sh_sheet_uv(k):
    qi, qj = k % SH_NX, k // SH_NX
    return (0.0015 + (SH_U1 - 0.003) * qi / (SH_NX - 1), SH_V0 + 0.0015 + (1.0 - SH_V0 - 0.003) * qj / (SH_NY - 1))


def sh_tube(path, radii, sides, closed=False, uv_fn=None, caps=True):
    """Tube along a polyline with parallel-transported frames (twist spread round a closed loop).
    uv_fn(around 0..1, metres along) -> uv. Returns a piece: verts, faces, per-vertex uvs and normals."""
    P_ = [Vector(p) for p in path]
    n = len(P_)
    if np.isscalar(radii):
        radii = [float(radii)] * n
    tans = []
    for i in range(n):
        t = (P_[(i + 1) % n] - P_[i - 1]) if closed else (P_[min(i + 1, n - 1)] - P_[max(i - 1, 0)])
        tans.append(t.normalized())
    a = tans[0].orthogonal().normalized()
    fr = []
    for i in range(n):
        a = (a - tans[i] * a.dot(tans[i])).normalized()
        fr.append((a.copy(), tans[i].cross(a).normalized()))
    if closed:
        last = (fr[-1][0] - tans[0] * fr[-1][0].dot(tans[0])).normalized()
        twist = math.atan2(tans[0].dot(last.cross(fr[0][0])), last.dot(fr[0][0]))
        for i in range(n):
            ang = twist * i / n
            x, y = fr[i]
            ca, sa = math.cos(ang), math.sin(ang)
            fr[i] = (x * ca + y * sa, y * ca - x * sa)
    rings = n + 1 if closed else n
    verts, norms, uvs = [], [], []
    acc = 0.0
    for k in range(rings):
        i = k % n
        if k > 0:
            acc += (P_[i] - P_[k - 1]).length
        x, y = fr[i]
        for s in range(sides + 1):
            ang = 2 * PI * s / sides
            d = x * math.cos(ang) + y * math.sin(ang)
            verts.append(P_[i] + d * radii[i])
            norms.append(d)
            uvs.append(uv_fn(s / sides, acc))
    W_ = sides + 1
    faces = [[k * W_ + s, k * W_ + s + 1, (k + 1) * W_ + s + 1, (k + 1) * W_ + s]
             for k in range(rings - 1) for s in range(sides)]
    if caps and not closed:
        for k, sgn in ((0, -1.0), (rings - 1, 1.0)):
            ci = len(verts)
            verts.append(P_[k] + tans[k] * sgn * radii[k] * 0.35)
            norms.append(tans[k] * sgn)
            uvs.append(uv_fn(0.5, acc if k else 0.0))
            for s in range(sides):
                a0 = k * W_ + s
                faces.append([a0, a0 + 1, ci] if sgn > 0 else [a0 + 1, a0, ci])
    return dict(verts=verts, faces=faces, uvs=uvs, normals=norms)


def sh_torus(c, axis, R_, r, n, sides, uv_fn):
    ax = Vector(axis).normalized()
    a = ax.orthogonal().normalized()
    b = ax.cross(a)
    pts = [Vector(c) + (a * math.cos(2 * PI * k / n) + b * math.sin(2 * PI * k / n)) * R_ for k in range(n)]
    return sh_tube(pts, r, sides, closed=True, uv_fn=uv_fn)


def sh_cord(P, body):
    """The cord drawn round the neck by the cinch pass, sitting on the final linen, an overhand knot under the chin
    and two frayed tails lying down the chest. In the linen rows of the atlas (u = the cord strip), so it stays with
    the sheet when it slides off."""
    ring = sh_ring(body, 64)
    c, e1, e2, rr, th = ring["c"], ring["e1"], ring["e2"], ring["r"], ring["th"]
    tree = BVHTree.FromPolygons([tuple(p) for p in P], sh_quads(SH_NX, SH_NY))
    RC = 0.0052
    rad = np.zeros(len(th))
    hits = 0
    for k, t in enumerate(th):
        d = e1 * math.cos(t) + e2 * math.sin(t)
        hit = tree.ray_cast(c, d, 0.5)
        if hit[0] is not None and hit[3] < rr[k] + 0.03:
            far, o = hit[3], Vector(hit[0])
            for _ in range(8):                  # gathered folds: the cord goes round the outermost layer
                h2 = tree.ray_cast(o + d * 0.0015, d, 0.045)
                if h2[0] is None:
                    break
                o = Vector(h2[0])
                far = (o - c).length
            rad[k] = far + RC * 0.85
            hits += 1
        else:
            rad[k] = rr[k]
    for _ in range(3):
        rad = np.maximum(rad, (np.roll(rad, 1) + 2.0 * rad + np.roll(rad, -1)) / 4.0)
    loop = [c + (e1 * math.cos(t) + e2 * math.sin(t)) * float(q) for t, q in zip(th, rad)]

    def uvf(v0, vpm=SH_CORD_VPM):
        return lambda s, L: (SH_CORD_U[0] + s * (SH_CORD_U[1] - SH_CORD_U[0]), v0 + L * vpm)
    # the loop round gathered folds can run past a metre: squeeze its v rate just enough to end inside the atlas
    L_loop = sum((loop[(i + 1) % len(loop)] - loop[i]).length for i in range(len(loop)))
    vpm_loop = min(SH_CORD_VPM, (0.9985 - SH_CORD_V0) / max(L_loop, 1e-6))
    pieces = [sh_tube(loop, RC, 6, closed=True, uv_fn=uvf(SH_CORD_V0, vpm_loop))]
    k0 = int(np.argmin(np.abs(th)))
    dk = (e1 * math.cos(th[k0]) + e2 * math.sin(th[k0])).normalized()
    tk = (loop[(k0 + 1) % len(loop)] - loop[k0 - 1]).normalized()
    kc = loop[k0] + dk * 0.0025
    pieces.append(sh_torus(kc, tk, 0.0080, 0.0060, 10, 6, uvf(SH_CORD_V0 + 0.50)))
    pieces.append(sh_torus(kc + dk * 0.0035, dk.cross(tk), 0.0068, 0.0052, 10, 6, uvf(SH_CORD_V0 + 0.56)))
    inside = sh_bpos(body, "spine2_bone")
    for sgn, steps in ((1.0, 15), (-1.0, 11)):
        dirv = (-ring["axis"] * 0.92 + e2 * (0.30 * sgn) + e1 * 0.06).normalized()
        pts = [kc + dk * 0.004]
        p = pts[0].copy()
        for _ in range(steps):
            q = p + dirv * 0.0115
            loc, nor, idx, dist = tree.find_nearest(q, 0.25)
            if loc is None:
                break
            if nor.dot(q - inside) < 0:
                nor = -nor
            p = loc + nor * (RC * 0.95)
            pts.append(p)
        m = len(pts)
        radii = [RC * (1.0 - 0.22 * (i / max(m - 1, 1)) ** 2) for i in range(m)]
        radii[-1] *= 1.12                         # the frayed end opens a little
        pieces.append(sh_tube(pts, radii, 6, uv_fn=uvf(SH_CORD_V0 + (0.08 if sgn > 0 else 0.30))))
    print("    cord: %d/%d angles on the linen, radius %.3f..%.3f m" % (hits, len(th), rad.min(), rad.max()))
    return pieces


def sh_toe_tag(body, P, side="Right"):
    """A manila mortuary tag on a twine loop round the big toe: the loop on the toe, the string down to the floor
    and the card lying beside the foot, kept inside the shipped file's footprint. Limb-strip UVs (cell 5), so the
    game drops it with the feet once the body moves."""
    s = side
    ankle = sh_bpos(body, ("l" if s == "Left" else "r") + "_foot_bone")
    hips = sh_bpos(body, "hips_bone")
    toes = [Vector(v) for v, b in zip(body["verts"], body["bones"]) if ("%sToe" % s) in b]
    cen = sum(toes, Vector()) / len(toes)
    fwd = (cen - ankle).normalized()
    med = Vector((hips.x - ankle.x, 0.0, 0.0))
    med = med - fwd * med.dot(fwd)
    med = med.normalized() if med.length > 1e-6 else Vector((1.0, 0.0, 0.0))
    tip = max(toes, key=lambda v: (v - ankle).dot(fwd) + 0.7 * (v - ankle).dot(med))
    p0 = tip - fwd * 0.017
    sl = [v for v in toes if abs((v - p0).dot(fwd)) < 0.0045 and ((v - p0) - fwd * (v - p0).dot(fwd)).length < 0.016]
    if len(sl) < 6:
        sl = [v for v in toes if (v - p0).length < 0.02]
    cc = sum(sl, Vector()) / len(sl)
    a2 = fwd.cross(med).normalized()
    rl = max(((v - cc) - fwd * (v - cc).dot(fwd)).length for v in sl) + 0.0017
    loop = [cc + (med * math.cos(2 * PI * k / 18) + a2 * math.sin(2 * PI * k / 18)) * rl for k in range(18)]
    loop = [Vector((q.x, q.y, max(q.z, 0.0013))) for q in loop]
    tw = SH_TAG_PX["twine"]
    pieces = [sh_tube(loop, 0.0012, 5, closed=True, uv_fn=lambda u, L: sh_px_uv(tw, u, min(L / 0.14, 1.0)))]

    # card direction: away from the body, swung toward whichever side keeps it off the feet and inside the old bbox
    lo, hi = SH_LEGACY_BBOX["floor"]
    bx = (lo[0] + 0.01, hi[0] - 0.01)
    by = (-hi[2] + 0.01, -lo[2] - 0.01)             # Blender y = -game z
    away = Vector((ankle.x - hips.x, ankle.y - hips.y, 0.0)).normalized()
    feet = [Vector(v) for v, b in zip(body["verts"], body["bones"]) if ("Foot" in b or "Toe" in b)]
    kd = kdtree.KDTree(len(feet))
    for i, v in enumerate(feet):
        kd.insert(v, i)
    kd.balance()
    best = None
    for deg in range(-150, 151, 10):
        ca, sa = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        ax_l = Vector((away.x * ca - away.y * sa, away.x * sa + away.y * ca, 0.0))
        start = min(loop, key=lambda q: (q - cc).dot(ax_l) * -1.0)
        E = Vector((start.x, start.y, 0.0)) + ax_l * 0.055
        ax_w = Vector((0.0, 0.0, 1.0)).cross(ax_l)
        corners = [E + ax_l * (-0.011 + dl) + ax_w * dw for dl in (0.0, 0.104) for dw in (-0.028, 0.028)]
        samples = corners + [E + ax_l * (0.045) + ax_w * dw for dw in (-0.028, 0.0, 0.028)]
        inside = all(bx[0] < q.x < bx[1] and by[0] < q.y < by[1] for q in corners)
        clear = min(kd.find(Vector((q.x, q.y, q.z + 0.004)))[2] for q in samples)
        score = (0 if inside else 1, 0 if clear > 0.02 else 1, abs(deg))
        if best is None or score < best[0]:
            best = (score, ax_l, E, start, ax_w)
    score, ax_l, E, start, ax_w = best
    print("    toe tag: loop r %.1f mm, card %s, clearance ok %s" % (rl * 1000, "inside bbox" if score[0] == 0 else
                                                                      "OUTSIDE bbox", score[1] == 0))

    # string: from the loop down to the floor and through the eyelet
    def sag(t):
        p = start.lerp(E, t)
        lat = ax_w * 0.010 * math.sin(t * PI)
        z = start.z * (1.0 - t) ** 2.6 + 0.0015 + 0.0006 * math.sin(t * 11.0)
        return Vector((p.x + lat.x, p.y + lat.y, z if t < 0.93 else 0.0030))
    spts = [sag(i / 13.0) for i in range(14)]
    pieces.append(sh_tube(spts, 0.0011, 5, uv_fn=lambda u, L: sh_px_uv(tw, u, min(L / 0.14, 1.0))))
    # the card: chamfered at the eyelet end, curling up a little at the far end
    cd = SH_TAG_PX["card"]
    Wc, Lc = 0.056, 0.104
    rows = [0.0, 0.008, 0.026, 0.046, 0.066, 0.086, 0.104]
    cols = [-0.5, -1.0 / 6.0, 1.0 / 6.0, 0.5]
    near = E - ax_l * 0.011
    cv, cuv = [], []
    for j, yl in enumerate(rows):
        for i, fx in enumerate(cols):
            x = fx * Wc
            if j == 0 and i in (0, 3):
                x = math.copysign(Wc / 2 - 0.008, fx)
            z = 0.0011 + 0.009 * (yl / Lc) ** 2.4 + 0.0012 * math.sin(yl * 40.0 + x * 30.0) ** 2
            cv.append(near + ax_l * yl + ax_w * x + Vector((0.0, 0.0, z)))
            cuv.append(sh_px_uv(cd, x / Wc + 0.5, 1.0 - yl / Lc))
    cf = [[j * 4 + i, (j + 1) * 4 + i, (j + 1) * 4 + i + 1, j * 4 + i + 1] for j in range(6) for i in range(3)]
    cn = []
    for j in range(7):
        for i in range(4):
            du = cv[j * 4 + min(i + 1, 3)] - cv[j * 4 + max(i - 1, 0)]
            dv = cv[min(j + 1, 6) * 4 + i] - cv[max(j - 1, 0) * 4 + i]
            n = dv.cross(du)
            cn.append(n.normalized() if n.z > 0 else -n.normalized())
    pieces.append(dict(verts=cv, faces=cf, uvs=cuv, normals=cn))
    br = SH_TAG_PX["brass"]
    pieces.append(sh_torus(E + Vector((0.0, 0.0, 0.0018)), (0.0, 0.0, 1.0), 0.0040, 0.0010, 12, 4,
                           lambda u, L: sh_px_uv(br, u, min(L / 0.03, 1.0))))
    return pieces


def sh_tag_patches(albedo, hgt, rough):
    """Paint the toe tag's card, twine and eyelet brass into strip cell 5."""
    c0, c1, r0, r1 = SH_TAG_PX["card"]
    p = os.path.join(DECAL_DIR, "w2_toe_tag.png")
    if os.path.isfile(p):
        card = _resample(_load_rgb(p), c1 - c0, r1 - r0)
    else:
        card = np.ones((r1 - r0, c1 - c0, 3), np.float32) * np.array([0.80, 0.70, 0.50], np.float32)
    albedo[r0:r1, c0:c1] = np.clip(card, 0, 1)
    rough[r0:r1, c0:c1] = 0.86
    hgt[r0:r1, c0:c1] = (1.0 - card.mean(axis=2)) * -0.15      # ink sits in the fibres
    c0, c1, r0, r1 = SH_TAG_PX["twine"]
    h, w = r1 - r0, c1 - c0
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    lay = np.cos(2.0 * (xx / w * 2 * PI) - yy * 2 * PI / 7.0)
    fib = _np_vnoise(h, w, 1.0, 211) - 0.5
    tw = np.array([0.560, 0.470, 0.330], np.float32) * (0.82 + 0.20 * lay + 0.20 * fib)[..., None]
    albedo[r0:r1, c0:c1] = np.clip(tw, 0, 1)
    rough[r0:r1, c0:c1] = 0.95
    hgt[r0:r1, c0:c1] = lay * 0.5 + fib * 0.3
    c0, c1, r0, r1 = SH_TAG_PX["brass"]
    h, w = r1 - r0, c1 - c0
    n = _np_fbm(h, w, 6.0, 213)
    albedo[r0:r1, c0:c1] = np.clip(np.array([0.42, 0.31, 0.15], np.float32) * (0.75 + 0.5 * n)[..., None], 0, 1)
    rough[r0:r1, c0:c1] = 0.45
    hgt[r0:r1, c0:c1] = 0.0


# ---------------------------------------------------------------- assembly, colours, blend shape, export
def sh_piece_from_object(ob):
    me = ob.data
    layer = me.uv_layers[0]
    faces, cuv = [], []
    for p in me.polygons:
        faces.append(list(p.vertices))
        cuv.append([tuple(layer.data[li].uv) for li in p.loop_indices])
    return dict(verts=[v.co.copy() for v in me.vertices], faces=faces, corner_uvs=cuv,
                normals=[Vector(n.vector) for n in me.vertex_normals])


def sh_assemble(name, P, N, pieces):
    """One mesh: the sheet grid first (the 'slid' heap and the game's per-vertex code rely on it), then the pieces.
    pieces: [(kind, piece)]. Returns the object, the sheet vertex count and [(kind, first, end)]."""
    verts = [Vector(tuple(p)) for p in P]
    norms = [Vector(tuple(n)) for n in N]
    faces, cuv = [], []
    for j in range(SH_NY - 1):
        for i in range(SH_NX - 1):
            a = j * SH_NX + i
            q = [a, a + 1, a + SH_NX + 1, a + SH_NX]
            faces.append(q)
            cuv.append([sh_sheet_uv(k) for k in q])
    n_sheet = len(verts)
    ranges = []
    for kind, pc in pieces:
        base = len(verts)
        verts.extend(Vector(tuple(v)) for v in pc["verts"])
        norms.extend(Vector(tuple(n)).normalized() for n in pc["normals"])
        for fi, f in enumerate(pc["faces"]):
            faces.append([base + i for i in f])
            cuv.append(pc["corner_uvs"][fi] if "corner_uvs" in pc else [pc["uvs"][i] for i in f])
        ranges.append((kind, base, len(verts)))
    # faces that repeat a corner (a zero-length tube segment, a decimated sliver) make the mesh invalid for the
    # glTF exporter: drop them here, before the UVs are laid per corner, so nothing shifts afterwards
    keep = [k for k, f in enumerate(faces) if len(set(f)) == len(f)]
    seen, keep2 = set(), []
    for k in keep:
        key = tuple(sorted(faces[k]))
        if key not in seen:
            seen.add(key)
            keep2.append(k)
    if len(keep2) != len(faces):
        print("  %s: dropped %d degenerate / duplicate faces" % (name, len(faces) - len(keep2)))
        faces = [faces[k] for k in keep2]
        cuv = [cuv[k] for k in keep2]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    layer = me.uv_layers.new(name="UVMap")
    flat = [uv for uvs in cuv for uv in uvs]
    layer.data.foreach_set("uv", np.array(flat, np.float32).ravel())
    if me.validate(verbose=True):
        print("  WARNING %s: mesh.validate() still changed something" % name)
    for p in me.polygons:
        p.use_smooth = True
    me.update()
    me.normals_split_custom_set_from_vertices([tuple(n) for n in norms])
    left = sh_fix_fold_normals(me, name)
    if len(left):
        # quads folded across a diagonal (the crossing folds): no single normal per corner suits both of their
        # triangles, so split just those - along the same diagonal the exporter would use - and give each triangle
        # its own normal. No vertex is added, so the piece ranges and the 'slid' shape key are unaffected.
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.triangulate(bm, faces=[bm.faces[int(i)] for i in left], quad_method="FIXED", ngon_method="BEAUTY")
        bm.to_mesh(me)
        bm.free()
        me.update()
        me.normals_split_custom_set_from_vertices([tuple(n) for n in norms])
        left = sh_fix_fold_normals(me, name + " (fold quads split)")
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob, n_sheet, ranges


def sh_fix_fold_normals(me, name, passes=3):
    """Tight cloth folds (and the neck cord where it bites into them): a few faces turn more than 90 degrees from
    the smooth vertex normals they share, so they shade - and export - inside out. Tested per exported triangle (the
    glTF exporter writes Blender's loop triangles), every corner of such a face gets that face's own normal: a crisp
    crease instead of a black facet. Returns the polygons still against after the last pass."""
    npoly, fixed = len(me.polygons), set()
    pn = np.empty(npoly * 3, np.float32)
    ls = np.empty(npoly, np.int32)
    lt = np.empty(npoly, np.int32)
    me.polygons.foreach_get("loop_start", ls)
    me.polygons.foreach_get("loop_total", lt)
    remaining = np.zeros(0, np.int64)
    for it in range(passes + 1):
        me.calc_loop_triangles()
        nt = len(me.loop_triangles)
        cn = np.empty(len(me.loops) * 3, np.float32)
        me.corner_normals.foreach_get("vector", cn)
        cn = cn.reshape(-1, 3)
        tl = np.empty(nt * 3, np.int32)
        me.loop_triangles.foreach_get("loops", tl)
        tn = np.empty(nt * 3, np.float32)
        me.loop_triangles.foreach_get("normal", tn)
        tp = np.empty(nt, np.int32)
        me.loop_triangles.foreach_get("polygon_index", tp)
        bad = np.unique(tp[((cn[tl.reshape(-1, 3)] * tn.reshape(-1, 1, 3)).sum(2) < 0.0).any(1)])
        if not len(bad) or it == passes:
            remaining = bad
            break
        me.polygons.foreach_get("normal", pn)
        P3 = pn.reshape(-1, 3)
        for f in bad:
            cn[ls[f]:ls[f] + lt[f]] = P3[f]
        me.normals_split_custom_set([tuple(v) for v in cn])
        fixed.update(int(f) for f in bad)
    if fixed or len(remaining):
        print("  %s: %d fold faces given their own face normal, %d still against" % (name, len(fixed), len(remaining)))
    return remaining


def sh_vertex_ao(ob, wall=None):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 128
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 0.30
    extra = [sh_obj("ao_floor", [(-4, -5, -0.002), (4, -5, -0.002), (4, 4, -0.002), (-4, 4, -0.002)], [[0, 1, 2, 3]])]
    if wall is not None:
        extra.append(sh_obj("ao_wall", [(-4, wall, 0), (4, wall, 0), (4, wall, 3), (-4, wall, 3)], [[0, 1, 2, 3]]))
    attr = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ob.data.color_attributes.active_color = attr
    mat = bpy.data.materials.new("ao")
    mat.use_nodes = True
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.target = "VERTEX_COLORS"
    bpy.ops.object.bake(type="AO")
    for e in extra:
        bpy.data.objects.remove(e)
    a = np.empty(len(ob.data.vertices) * 4, np.float32)
    attr.data.foreach_get("color", a)
    return a.reshape(-1, 4)[:, 0].copy(), attr


def _pnoise(co, scale, seed):
    return np.array([noise.noise(Vector((p[0] * scale, p[1] * scale, p[2] * scale + seed))) for p in co], np.float32)


# seepage soaks (world space, Blender coords): (centre bone, xy radius, max height above the floor, tint, strength)
SH_SEEP = {
    "seated": [("hips_bone", 0.34, 0.16, (0.56, 0.41, 0.27), 0.85), ("hips_bone", 0.42, 0.035, (0.40, 0.28, 0.19), 0.9),
               ("spine2_bone", 0.16, 0.75, (0.60, 0.44, 0.31), 0.45)],
    "floor": [("spine2_bone", 0.30, 0.09, (0.52, 0.38, 0.26), 0.85), ("hips_bone", 0.26, 0.07, (0.55, 0.40, 0.27), 0.75),
              ("head_bone", 0.17, 0.11, (0.46, 0.27, 0.19), 0.85)],
    "heap": [((0.12, -0.08, 0.0), 0.16, 0.20, (0.55, 0.40, 0.27), 0.7), ((-0.20, 0.10, 0.0), 0.11, 0.20,
                                                                         (0.48, 0.30, 0.21), 0.6)],
}


def sh_colors(ob, attr, ao, n_sheet, ranges, pose, body):
    """Vertex colours: softened AO, damp wicking up from the floor, old seepage soaks with a tide line where the body
    lay against the cloth; the bare limbs and the tag only take their AO."""
    me = ob.data
    nv = len(me.vertices)
    co = np.empty(nv * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    g = ao[:n_sheet].reshape(SH_NY, SH_NX)
    for _ in range(max(2, int(round(2.0 * SH_NX / 64.0)))):     # about the same blur in metres at any grid
        s = g.copy()
        cnt = np.ones_like(g)
        s[1:] += g[:-1]
        cnt[1:] += 1
        s[:-1] += g[1:]
        cnt[:-1] += 1
        s[:, 1:] += g[:, :-1]
        cnt[:, 1:] += 1
        s[:, :-1] += g[:, 1:]
        cnt[:, :-1] += 1
        g = s / cnt
    ao = ao.copy()
    ao[:n_sheet] = g.ravel()
    k = np.clip(0.30 + 0.70 * np.power(np.clip(ao, 0, 1), 0.85), 0, 1)
    col = np.repeat(k[:, None], 3, 1).astype(np.float32)
    lin = np.zeros(nv, bool)
    lin[:n_sheet] = True
    for kind, a, b in ranges:
        if kind == "cord":
            lin[a:b] = True
    C_ = co[lin]
    n1 = _pnoise(C_, 9.0, 0.3)
    n2 = _pnoise(C_, 4.0, 5.1)
    n3 = _pnoise(C_, 17.0, 9.7)
    damp_h = 0.08 if pose == "heap" else 0.20
    damp = np.clip(1.0 - C_[:, 2] / damp_h, 0, 1) * (0.55 + 0.45 * (n1 * 0.5 + 0.5))
    cl = col[lin]
    cl = cl + (cl * np.array([0.55, 0.45, 0.33], np.float32) - cl) * damp[:, None]
    for centre, rad, zmax, tint, amt in SH_SEEP[pose]:
        cxy = np.array(sh_bpos(body, centre) if isinstance(centre, str) else centre, np.float32)
        d = np.hypot(C_[:, 0] - cxy[0], C_[:, 1] - cxy[1])
        d = d + (n2 * 0.5) * rad * 0.55 + n3 * rad * 0.10
        raw = np.clip(1.0 - d / rad, 0, 1)
        soak = _smooth(0.0, 0.35, raw) * _smooth(zmax, zmax * 0.45, C_[:, 2]) * amt
        tide = np.exp(-((raw - 0.06) / 0.05) ** 2) * _smooth(zmax, zmax * 0.45, C_[:, 2]) * amt
        t3 = np.asarray(tint, np.float32)
        cl = cl * (1.0 + (t3 - 1.0) * soak[:, None]) * (1.0 - 0.22 * tide)[:, None]
    col[lin] = cl
    for kind, a, b in ranges:
        if kind in ("limb", "tag"):
            kk = np.clip(0.52 + 0.48 * ao[a:b], 0, 1)
            col[a:b] = kk[:, None]
    out = np.ones((nv, 4), np.float32)
    out[:, :3] = np.clip(col, 0, 1)
    attr.data.foreach_set("color", out.ravel())
    return out[:n_sheet, :3].mean(0)


def sh_slid(ob, n_sheet, ranges, heap_P, P, pose):
    """Blend shape 'slid': the same sheet thrown into the heap at CampaignShroud.HEAP_AT; the cord rides along on the
    linen it is tied round, the limbs and the tag shrink away under the floor (the game hides them anyway)."""
    ob.shape_key_add(name="Basis", from_mix=False)
    kb = ob.shape_key_add(name="slid", from_mix=False)
    off = np.array([SH_HEAP_AT[pose][0], SH_HEAP_AT[pose][1], 0.0])
    co = np.array([tuple(v.co) for v in ob.data.vertices])
    tgt = co.copy()
    tgt[:n_sheet] = heap_P[:n_sheet] + off
    kd = kdtree.KDTree(len(P))
    for i, p in enumerate(P):
        kd.insert(Vector(tuple(p)), i)
    kd.balance()
    for kind, a, b in ranges:
        for i in range(a, b):
            if kind == "cord":
                _, j, _ = kd.find(Vector(tuple(co[i])))
                q = heap_P[j] + off + (co[i] - P[j]) * 0.25
                q[2] = max(q[2], 0.003)
                tgt[i] = q
            else:
                tgt[i] = (off[0], off[1], -0.03)
    kb.data.foreach_set("co", tgt.astype(np.float32).ravel())
    kb.value = 0.0


def sh_material(ia, inn, io):
    mat = bpy.data.materials.new("BurialLinen")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    b = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(b.outputs[0], out.inputs[0])
    ta = nt.nodes.new("ShaderNodeTexImage")
    ta.image = ia
    to = nt.nodes.new("ShaderNodeTexImage")
    to.image = io
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = inn
    for t in (ta, to, tn):
        t.extension = "EXTEND"             # glTF CLAMP_TO_EDGE, as the shipped linen had
    nt.links.new(ta.outputs[0], b.inputs["Base Color"])
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(to.outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], b.inputs["Roughness"])
    nt.links.new(sep.outputs[2], b.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    grp = bpy.data.node_groups.get("glTF Material Output")
    if grp is None:
        grp = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        grp.interface.new_socket("Occlusion", in_out='INPUT', socket_type='NodeSocketFloat')
    g = nt.nodes.new("ShaderNodeGroup")
    g.node_tree = grp
    nt.links.new(sep.outputs[0], g.inputs["Occlusion"])
    mat.use_backface_culling = False       # glTF doubleSided: one layer of cloth, seen from both sides
    return mat


def sh_export(ob, path, mat):
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True,
                              export_materials="EXPORT", export_image_format="JPEG", export_jpeg_quality=90,
                              export_morph=True, export_morph_normal=True, export_morph_tangent=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False,
                              export_skins=False, export_cameras=False, export_lights=False, export_extras=False,
                              export_attributes=False)
    K.clean_glb(path)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("  EXPORTED %s tris=%d verts=%d %.2f MB" % (os.path.basename(path), tris, len(ob.data.vertices),
                                                     os.path.getsize(path) / 1048576.0))
    return tris


# ---------------------------------------------------------------- the stage
def sh_sim_key(name, body=None):
    spec = SH_HEAP if name == "heap" else SH_SHEETS[name]
    key = dict(v=SH_VERSION, spec={k: (list(v) if isinstance(v, tuple) else v) for k, v in spec.items()},
               grid=SH_SIM_KEY_GRID)
    if body is not None:
        key["bones"] = body["meta"]["bones"]
        key["nverts"] = len(body["verts"])
    return key


def sh_run_sim(name, resim):
    noise.seed_set(1307)
    if name == "heap":
        return sh_cached("heap", sh_sim_key("heap"), sh_heap_sim, resim)
    body = sh_load_body(name)
    return sh_cached(name, sh_sim_key(name, body), lambda: sh_drape(name, body), resim)


def sh_surface_textures(body):
    """Body surface -> skin / cloth / kit, and each kind's albedo, normal map and tint (from the pose export)."""
    SH_SURF_KIND.clear()
    tex = {}
    for s in body["meta"]["surfaces"]:
        m = s["material"]
        alb = (m.get("albedo_tex") or m.get("albedo") or "").replace("res://", "")
        if "flesh" in alb:
            kind, tint = "skin", m.get("skin_tint", [1, 1, 1])
        elif "cloth" in alb:
            kind, tint = "cloth", m.get("fabric_tint", [1, 1, 1])
        else:
            kind, tint = "kit", m.get("color", [1, 1, 1])
        SH_SURF_KIND[s["name"]] = kind
        if kind not in tex:
            nrm = (m.get("normal_tex") or "").replace("res://", "")
            if kind == "kit" and not nrm:
                nrm = alb.replace("_albedo", "_normal")
            tex[kind] = (os.path.join(REPO, alb), os.path.join(REPO, nrm) if nrm else "", tuple(tint[:3]))
    return tex


def stage_shrouds(argv):
    out_dir = _opt(argv, "--out", MODELS)
    resim = "--resim" in argv
    only = [a for a in ("seated", "floor", "heap") if a in argv] or ["seated", "floor", "heap"]
    for d in (out_dir, TEX_DIR, CACHE_DIR):
        os.makedirs(d, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--sim-only" in argv:
        for nm in only:
            t0 = time.time()
            co = sh_run_sim(nm, resim)
            print("SIM %s verts=%d %.0fs" % (nm, len(co), time.time() - t0))
        return
    t_all = time.time()
    info = dict(grid=[SH_NX, SH_NY], sheet_v0=SH_V0, heap_at_blender=SH_HEAP_AT, pieces={})
    # ---- the heap (shared by both poses and shipped on its own), fitted to the shipped heap's footprint
    hx, hy = SH_HEAP["sim"]
    heap_P, heap_N = sh_low(sh_run_sim("heap", resim), hx, hy, smooth_n=1)
    heap_P, heap_N = sh_lie_flat(heap_P, heap_N)
    heap_P, hx0, hx1 = sh_untangle(heap_P)
    print("  heap: crossing fold quads %d -> %d" % (hx0, hx1))
    lo, hi = SH_LEGACY_BBOX["heap"]
    want = np.array([hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]])          # Blender x, y, z extents
    have = heap_P.max(0) - heap_P.min(0)
    sc = np.clip(want / np.maximum(have, 1e-6), [0.75, 0.75, 0.75], [1.25, 1.25, 1.25])
    ctr = np.array([(lo[0] + hi[0]) / 2, -(lo[2] + hi[2]) / 2])
    mid = (heap_P.max(0) + heap_P.min(0)) / 2
    heap_P[:, 0] = (heap_P[:, 0] - mid[0]) * sc[0] + ctr[0]
    heap_P[:, 1] = (heap_P[:, 1] - mid[1]) * sc[1] + ctr[1]
    heap_P[:, 2] = 0.004 + (heap_P[:, 2] - heap_P[:, 2].min()) * sc[2]
    heap_N[:, :2] /= sc[None, :2]
    heap_N[:, 2] /= sc[2]
    heap_N /= np.linalg.norm(heap_N, axis=1, keepdims=True)
    info["heap_fit_scale"] = [round(float(v), 3) for v in sc]
    print("  heap fitted to the shipped footprint: scale %s" % info["heap_fit_scale"])

    # ---- atlas (linen, cord strip, toe tag cell); the limb bakes go into its strip
    albedo, hgt, nscan, rough, ao_t = sh_atlas()
    sh_tag_patches(albedo, hgt, rough)
    normal = sh_normal(hgt, nscan)
    albedo_img = sh_to_image("w2_bake_albedo", albedo, True)
    normal_img = sh_to_image("w2_bake_normal", normal, False)

    drapes = {}
    for pose in ("seated", "floor"):
        body = sh_load_body(pose)
        surf_tex = sh_surface_textures(body)
        spec = SH_SHEETS[pose]
        co = sh_run_sim(pose, resim)
        if SH_PRE_RELAX.get(pose):
            hx_, hy_ = spec["sim"]
            co = sh_relax(co.reshape(hy_, hx_, 3), SH_PRE_RELAX[pose]).reshape(-1, 3)
        P, N = sh_low(co, *spec["sim"])
        P[:, 2] = np.maximum(P[:, 2], 0.004)
        P, pushed = sh_fix_pokethrough(P, N, body)
        P, x0, x1 = sh_untangle(P)
        P, pushed2 = sh_fix_pokethrough(P, N, body, rounds=2)
        P, x2, x3 = sh_untangle(P, rounds=6)
        print("  %s: crossing fold quads %d -> %d -> %d" % (pose, x0, x1, x3))
        info.setdefault("crossings", {})[pose] = [x0, x3]
        pieces = []
        for k, (side, kind) in enumerate(SH_PEEK[pose]):
            ids = sh_trim_to_hem(body, sh_part_faces(body, side, kind), P)
            src = sh_source_part(body, ids)
            low = sh_low_part(src, SH_LOW_TRIS[kind])
            sh_place_in_cell(low, SH_CELL[(pose, k)])
            sh_bake_part(src, low, albedo_img, normal_img, surf_tex)
            bpy.data.objects.remove(src)
            pieces.append(("limb", sh_piece_from_object(low)))
            print("  %s %s %s: src faces %d -> low tris %d" % (pose, side, kind, len(ids),
                                                               sum(len(p.vertices) - 2 for p in low.data.polygons)))
            bpy.data.objects.remove(low)
        if pose == "seated":
            pieces += [("cord", pc) for pc in sh_cord(P, body)]
        else:
            pieces += [("tag", pc) for pc in sh_toe_tag(body, P)]
        drapes[pose] = (body, P, N, pieces, pushed)

    # ---- finish the atlas: limb tone, ORM, lossless copies for the pack stage
    A = sh_from_image(albedo_img)
    NM = sh_from_image(normal_img)
    H = SH_SIZE - SH_STRIP
    strip = A[H:, :int(5 * SH_CELLW)]
    bg = np.array([0.335, 0.285, 0.250], np.float32)
    baked = np.abs(strip - bg).max(axis=2) > 2.5 / 255.0
    if baked.any():
        lum_b = float((strip[baked] @ np.array([0.2126, 0.7152, 0.0722], np.float32)).mean())
        gain = float(np.clip(0.36 / max(lum_b, 1e-3), 0.85, 1.6))
        A[H:, :int(5 * SH_CELLW)] = np.clip(strip * gain, 0, 1)
        info["limb_luma_before_gain"] = round(lum_b, 3)
        info["limb_gain"] = round(gain, 3)
    # the linen keeps the shipped atlas's brightness (CampaignShroud.TINTS were tuned against it)
    lin = A[:H, :int(round(SH_U1 * SH_SIZE))]
    l_now = float((lin.reshape(-1, 3) @ np.array([0.2126, 0.7152, 0.0722], np.float32)).mean())
    A[:H, :int(round(SH_U1 * SH_SIZE))] = np.clip(lin * (0.405 / l_now), 0, 1)
    info["linen_luma"] = [round(l_now, 3), 0.405]
    ORM = np.zeros((SH_SIZE, SH_SIZE, 3), np.float32)
    ORM[..., 0] = ao_t
    ORM[..., 1] = rough
    ORM[H:, :int(5 * SH_CELLW), 1] = 0.62
    # (these arrays are top row first; the kit's PNG writer takes Blender's bottom-first pixel order)
    ia = K._save_png(SH_IMG + "_albedo", A[::-1], True, TEX_DIR)
    inn = K._save_png(SH_IMG + "_normal", NM[::-1], False, TEX_DIR)
    io = K._save_png(SH_IMG + "_orm", ORM[::-1], False, TEX_DIR)
    mat = sh_material(ia, inn, io)

    for pose, (body, P, N, pieces, pushed) in drapes.items():
        ob, n_sheet, ranges = sh_assemble("Shroud_" + pose, P, N, pieces)
        ao, attr = sh_vertex_ao(ob, SH_SHEETS[pose]["wall"])
        cmean = sh_colors(ob, attr, ao, n_sheet, ranges, pose, body)
        sh_slid(ob, n_sheet, ranges, heap_P, P, pose)
        tris = sh_export(ob, glb_path("shroud_" + pose, out_dir), mat)
        info["pieces"][pose] = dict(tris=tris, verts=len(ob.data.vertices), sheet_verts=n_sheet,
                                    ranges=[list(r) for r in ranges], pokethrough_pushed=pushed,
                                    sheet_color_mean=[round(float(v), 3) for v in cmean])
        bpy.data.objects.remove(ob)
    ob, n_sheet, ranges = sh_assemble("Shroud_heap", heap_P, heap_N, [])
    ao, attr = sh_vertex_ao(ob, None)
    cmean = sh_colors(ob, attr, ao, n_sheet, ranges, "heap", drapes["floor"][0])
    tris = sh_export(ob, glb_path("shroud_heap", out_dir), mat)
    info["pieces"]["heap"] = dict(tris=tris, verts=len(ob.data.vertices), sheet_verts=n_sheet,
                                  sheet_color_mean=[round(float(v), 3) for v in cmean])
    json.dump(info, open(os.path.join(WORK, "shroud_build.json"), "w"), indent=1)
    print("SHROUDS done in %.0f s" % (time.time() - t_all))


# =====================================================================================================================
# Notes per prop: manifest text, review cameras (Blender coordinates for the render stages: x, -game z, game y)
# =====================================================================================================================
NOTES.update({
    "shroud_floor": dict(
        title="Burial linen over a body lying face down (cloth-simulated, bare feet and a toe tag showing)",
        origin="the posed body's rig root on the floor: CampaignShroud.fit_to(zombie) places it, as before",
        pivot="(0, 0, 0); one mesh, blend shape 'slid' = the same sheet thrown into the heap at (0.62, 0, 1.15)",
        max_kb=2600, nodes={}, morphs=["slid"],
        view=dict(studio=(152, 30), beam=(168, 1.25, 1.10), aim=(0.12, 0.10, 0.05)),
        anchors={}, placement="Chapter placements of CampaignShroud FLOOR bodies (unchanged code path)",
        collider_hint=None),
    "shroud_seated": dict(
        title="Burial linen over a body slumped against a wall, a cord tied round the neck",
        origin="the posed body's rig root; the wall it leans on is at local z = -0.272",
        pivot="(0, 0, 0); one mesh, blend shape 'slid' = the same sheet thrown into the heap at (0.05, 0, 0.62)",
        max_kb=2600, nodes={}, morphs=["slid"],
        view=dict(studio=(28, 16), wall=True, wall_y=0.272, beam=(18, 1.05, 1.30), aim=(0.0, 0.70, 0.12)),
        anchors={}, placement="Chapter placements of CampaignShroud SEATED bodies (unchanged code path)",
        collider_hint=None),
    "shroud_heap": dict(
        title="The burial sheet thrown aside in a heap (what a risen body leaves behind)",
        origin="heap centre on the floor; the game offsets it by CampaignShroud.HEAP_AT per pose",
        pivot="(0, 0, 0); one mesh, no blend shapes", max_kb=2600, nodes={}, morphs=[],
        view=dict(studio=(35, 38), beam=(25, 0.95, 0.95)),
        anchors={}, placement="CampaignShroud._heap_mesh (restored / reset states)", collider_hint=None),
})


# =====================================================================================================================
# Hard-surface props: shared helpers
# =====================================================================================================================
def hull_circles(circles, n=96):
    """Counter-clockwise convex hull of circles [(cx, cy, r)] in the XY plane (a cast case round two shafts)."""
    pts = set()
    for cx, cy, r in circles:
        for k in range(n):
            a = 2 * PI * k / n
            pts.add((round(cx + r * math.cos(a), 6), round(cy + r * math.sin(a), 6)))
    pts = sorted(pts)

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 1e-12:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 1e-12:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def resample_closed(poly, step):
    """Evenly spaced points (about `step` apart) round a closed polygon."""
    P_ = [Vector((p[0], p[1], 0.0)) for p in poly]
    segs = [(P_[i], P_[(i + 1) % len(P_)]) for i in range(len(P_))]
    total = sum((b - a).length for a, b in segs)
    n = max(3, int(round(total / step)))
    out, d_next, acc = [], 0.0, 0.0
    for a, b in segs:
        L = (b - a).length
        while d_next <= acc + L and len(out) < n:
            out.append(a.lerp(b, (d_next - acc) / max(L, 1e-9)))
            d_next += total / n
        acc += L
    return [(p.x, p.y) for p in out]


def stick(part, a, b, sx, sz, bevel=0.0):
    """Box of cross-section sx x sz running from a to b in the XY plane (local Y along a -> b)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    ang = math.degrees(math.atan2(d.y, d.x)) - 90.0
    part.box(sx, d.length, sz, m=T(*((a + b) * 0.5)) @ R('Z', ang), bevel=bevel)


def rope_lay(alb, rough, hgt, m, s, phi, lay=0.060, strands=6):
    """Six-strand wire rope on texels m: s = distance along the rope, phi = angle round its axis."""
    f = strands * (phi / (2 * PI) - s / lay)
    f = f - np.floor(f)
    bump = np.sin(PI * f) ** 0.7
    w = 0.5 + 0.5 * np.cos(2 * PI * (4.0 * f + s / (lay * 0.22)))
    hgt[m] += ((bump - 0.6) * 0.0011 + (w - 0.5) * 0.00018).astype(np.float32)
    alb[m] = alb[m] * ((0.42 + 0.58 * bump) * (0.90 + 0.10 * w))[:, None] * 0.82
    rough[m] = np.clip(rough[m] * 0.80 + (1.0 - bump) * 0.28, 0.18, 0.95)


def teardrop(cy, cz, r, tip_y, n=14, fillet=0.0035):
    """Closed path in the game YZ plane (x = 0): an arc of radius r round (cy, cz) over the top and two straight sides
    down to a point at tip_y. Runs up the -z side and over toward +z, so (tangent x +X) points outward."""
    beta = math.asin(min(r / (cy - tip_y), 0.95))
    arc = []
    for k in range(n + 1):
        a = (PI + beta) + (-2.0 * beta - PI) * k / n
        arc.append(V(0.0, cy + r * math.sin(a), cz + r * math.cos(a)))
    tip = round_path([arc[-1], V(0.0, tip_y, cz), arc[0]], fillet, n=3)[1:-1]
    return tip + arc


def eye_splice(cy, cz, r_in, tip_y, off, ferrule_top, legs, n=14):
    """The rope's centre line round a thimble (see teardrop) from one leg in the ferrule to the other."""
    beta = math.asin(min(r_in / (cy - tip_y), 0.95))
    ro = r_in + off

    def pt(a, rad):
        return V(0.0, cy + rad * math.sin(a), cz + rad * math.cos(a))
    tip = V(0.0, tip_y, cz)
    out = []
    for side, a in ((-1, PI + beta), (1, -beta)):
        d = (tip - pt(a, r_in)).normalized()
        t0 = pt(a, ro)
        low = t0 + d * ((tip_y + 0.003 - t0.y) / d.y)
        out.append((V(0.0, ferrule_top, cz + side * legs), low, t0))
    pts = [out[0][0], out[0][1]]
    for k in range(n + 1):
        pts.append(pt((PI + beta) + (-2.0 * beta - PI) * k / n, ro))
    pts += [out[1][1], out[1][0]]
    rp = round_path(pts, 0.004, n=3)
    # Along the thimble arc every segment is shorter than two fillets, so round_path leaves the end of one fillet
    # 0.06 mm from the start of the next: sliver rings whose faces point along the rope (flipped against the smooth
    # corner normals, zero-area UVs). Drop points closer than 0.6 mm to the last kept one; keep both ends.
    keep = [rp[0]]
    for p in rp[1:-1]:
        if (p - keep[-1]).length > 0.0006:
            keep.append(p)
    if len(keep) > 1 and (rp[-1] - keep[-1]).length < 0.0006:
        keep[-1] = rp[-1]
    else:
        keep.append(rp[-1])
    return keep


# =====================================================================================================================
# 4. Geared wire-rope hand winch (in-place upgrade of prop_campaign_winch.glb)
# =====================================================================================================================
NOTES["winch"] = dict(
    title="Geared wire-rope gate winch on a wall frame (Chapter 1)",
    origin="floor on the wall plane (y = 0, z = 0) under the middle of the frame - same as the shipped GLB",
    pivot="Unchanged from the shipped prop_campaign_winch.glb: floor / wall-plane origin, +Z into the room, crank "
          "wheel node 'Crank' on the spindle at (0, 1.08, 0.615).",
    max_kb=2400,
    view=dict(wall=True, studio=(-55, 14), beam=(26, 1.10, 1.40), aim=(-0.03, 1.00, 0.40),
              detail=dict(hide=["Crank"], beam=(-78, 0.62, 1.02), aim=(-0.06, 0.86, 0.24), lens=35)),
    nodes={
        "Crank": "Spoked cast-iron crank wheel with its revolving wooden grip (the winch handle). Pivot on the spindle "
                 "axis (0, 1.08, 0.615); spin about local +Z. Same envelope as before (rim radius 0.3095, hub back at "
                 "local z -0.032, grip end at +0.192), so the hidden-until-found logic and the spare wheel on the "
                 "Turnkey's desk keep working unchanged.",
        "Drum": "Wire-rope drum (both flanges, a full layer plus a part layer of 9 mm six-strand rope) with its shaft "
                "and the ratchet wheel on the gearbox front. Pivot on the drum shaft axis; spin about local +Z at "
                "1/4 of the crank rate, opposite sense (geared 4:1). The rising rope leg stays in Body and meets the "
                "top layer tangentially, so turns of a few degrees (or whole turns) stay seamless.",
    },
    anchors={
        "crank_pivot": [0.0, WIN["axis_y"], WIN["wheel_z"]],
        "crank_axis": [0.0, 0.0, 1.0],
        "drum_pivot": [round(WIN["drum"][0], 4), WIN["drum"][1], WIN["chain"][2]],
        "drum_axis": [0.0, 0.0, 1.0],
        "chain_start": list(WIN["chain"]),
        "chain_link0_bar_y": round(WIN["link_y"], 4),
        "rope_leg_xz": [0.0, round(WIN["chain"][2] - 0.0048, 4)],
        "spindle_square_end": [0.0, WIN["axis_y"], 0.630],
        "fairlead_ring": [0.0, 1.430, WIN["chain"][2]],
    },
    placement=[
        "Ch1 Winch: position (-4.2, 0, -44.6), rotation.y = PI/2 - unchanged. Crank hidden until the handle is "
        "found, spare wheel cut from this GLB for the Turnkey's desk - both unchanged.",
        "The code-built chain (_chain from local (0, 1.25, 0.232) straight up) needs no change: its first link drops "
        "into the throat of the yellow crane hook on the rope's eye splice, and it rises through the fairlead ring "
        "on the top channel (inner radius 0.041 m; the links reach 0.031 m off the chain axis).",
        "The bare spindle (square drive end, 32 mm across flats, z 0.570-0.630) is what the player looks at before "
        "the handle is fitted; the wheel's solid hub covers it once the Crank node is shown.",
    ],
    collider_hint=dict(center=[0.0, 0.675, 0.325], size=[0.60, 1.35, 0.65],
                       note="Chapter 1's existing collider still encloses the body (only the top channel and the "
                            "fairlead, above head-butt height, reach y = 1.44). Nothing changes world collision."),
)


def build_winch():
    AY, WZ = WIN["axis_y"], WIN["wheel_z"]
    CX, CY, CZ = WIN["chain"]
    rr, DR, FR = WIN["rope_r"], WIN["drum_r"], WIN["flange_r"]
    DX, DY = WIN["drum"]
    rA, rB = WIN["rA"], WIN["rB"]
    BZ0, BZ1 = WIN["cheek_back"]
    FZ0, FZ1 = WIN["cheek_front"]
    CY0, CY1 = WIN["cheek_y"]
    G0, G1 = WIN["box_z"]
    R1, R2 = WIN["box_r"]
    UX = WIN["upright_x"]
    LY = WIN["link_y"]
    LZ = CZ - 0.0048                 # running leg of the rope; the splice tail is at CZ + 0.0048
    Z0, Z1 = WIN["drum_z"]
    pitch = 2.0 * rr
    FZ_, UP = (0, 0, 1), (0, 1, 0)
    P = K.Prop("prop_campaign_winch", ["frame", "gear"], edge_r=0.004, ao_dist=0.22, cav_dist=0.014, voxel=0.006,
               streak_len=0.20, dust=0.30, seed=97, normal_strength=3.0, max_mb=2.6, detail=1.7)
    GREEN = [0.105, 0.150, 0.115]
    rope_parts, bright = {}, []

    # ---- frame: two channel uprights on inboard foot plates with knee gussets, top channel, placard board
    fr = P.part(PAINT, col=GREEN, wear=1.6, rust=1.3, gloss=0.40, sharp=40)
    bolts = P.part(STEEL, col=[0.95, 0.95, 0.92], rust=1.3, sharp=50)
    H = 1.40 - 0.014
    for sx in (-1, 1):
        x0 = sx * UX
        fr.box(0.090, H, 0.007, m=T(x0, 0.014 + H / 2, 0.0565), bevel=0.0015)
        for fx in (-1, 1):
            fr.box(0.008, H, 0.053, m=T(x0 + fx * 0.041, 0.014 + H / 2, 0.0265), bevel=0.0015)
        fr.box(0.096, 0.010, 0.064, m=T(x0, 1.405, 0.032), bevel=0.002)
        fr.box(0.145, 0.014, 0.200, m=T(x0 - sx * 0.0275, 0.007, 0.100), bevel=0.003)
        fr.extrude([(0.060, 0.014), (0.185, 0.014), (0.060, 0.165)], 0.008, m=T(x0, 0, 0) @ R('Y', -90), bevel=0.001)
        for z in (0.035, 0.150):
            bolts.hexbolt((x0 - sx * 0.068, 0.014, z), UP, r=0.011, h=0.009, spin=x0 * 9 + z)
        for y in (0.20, 0.27, 1.25, 1.32):
            bolts.hexbolt((x0, y, 0.060), FZ_, r=0.0095, h=0.008, spin=y * 5 + sx)
    fr.box(0.440, 0.080, 0.007, m=T(0, 1.360, 0.0535), bevel=0.0015)
    for fy in (1.3235, 1.3965):
        fr.box(0.440, 0.007, 0.050, m=T(0, fy, 0.025), bevel=0.0015)
    fr.box(0.440, 0.240, 0.008, m=T(0, 0.420, 0.050), bevel=0.002)
    plate(P, "w2_placard_winch", 0.300, 0.2045, frame((0.0, 0.420, 0.054), FZ_), kind="enamel", uvscale=2.4, r=0.008)
    # chain fairlead: a post on the top channel, an arm out to a ring the chain rises through
    fl = P.part(STEEL, col=[0.85, 0.85, 0.82], rust=1.2, sharp=45)
    fr.box(0.050, 0.045, 0.040, m=T(0, 1.4225, 0.035), bevel=0.002)
    fr.box(0.050, 0.010, 0.131, m=T(0, 1.430, 0.055 + 0.0655), bevel=0.002)
    fr.extrude([(0.055, 1.425), (0.140, 1.425), (0.055, 1.402)], 0.008, m=R('Y', -90), bevel=0.001)
    fl.ring((0.0, 1.430, CZ), UP, 0.050, 0.009, segs=28, tsegs=6)

    # ---- winch unit: back cheek on the uprights, front cheek on four spacer ties, bolts
    ch = P.part(PAINT, col=GREEN, wear=1.4, rust=1.1, gloss=0.42, sharp=38)
    for z0, z1 in ((BZ0, BZ1), (FZ0, FZ1)):
        t_ = z1 - z0
        ch.rrloft(0.600, CY1 - CY0, 0.030, [(0.002, 0.0), (0.0, 0.002), (0.0, t_ - 0.002), (0.002, t_)], n=3,
                  m=T(0, (CY0 + CY1) / 2, z0) @ R('X', 90))
    tie = P.part(STEEL, col=[0.80, 0.80, 0.78], rust=1.3, sharp=45)
    for tx_, ty_ in ((-0.262, 0.640), (0.262, 0.640), (-0.262, 1.130), (0.262, 1.130)):
        tie.lathe([(0.0, 0.0), (0.016, 0.0), (0.016, FZ0 - BZ1), (0.0, FZ0 - BZ1)], segs=10,
                  m=orient((tx_, ty_, BZ1), FZ_))
        stud(bolts, (tx_, ty_, FZ1), FZ_, r=0.013, h=0.011, spin=tx_ * 7 + ty_)
    for sx in (-1, 1):
        for y in (0.760, 0.885, 1.010):
            bolts.hexbolt((sx * 0.262, y, BZ1), FZ_, r=0.011, h=0.009, spin=y * 3 + sx)
    tie.lathe([(0.0, 0.0), (0.042, 0.0), (0.040, 0.004), (0.0, 0.005)], segs=20, m=orient((DX, DY, BZ1), FZ_))

    # ---- drum node: flanged barrel, a full layer + a part layer of wire rope, shaft, ratchet wheel out front
    P.node("Drum", T(DX, DY, CZ))
    drm = P.part(IRON, atlas=1, node="Drum", col=[1.10, 1.08, 1.04], rust=1.0, sharp=40)
    drm.lathe([(0.0, Z0), (FR - 0.003, Z0), (FR, Z0 + 0.003), (FR, Z0 + 0.009), (FR - 0.004, Z0 + 0.012),
               (DR, Z0 + 0.012), (DR, Z1 - 0.012), (FR - 0.004, Z1 - 0.012), (FR, Z1 - 0.009), (FR, Z1 - 0.003),
               (FR - 0.003, Z1), (0.0, Z1)], segs=40, m=orient((DX, DY, 0.0), FZ_))
    for k in range(8):
        a = 2 * PI * (k + 0.5) / 8
        drm.rivet((DX + 0.078 * math.cos(a), DY + 0.078 * math.sin(a), Z1), FZ_, r=0.0055, segs=6, sink=0.0006)
    und = P.part(STEEL, atlas=1, node="Drum", col=[0.35, 0.35, 0.34], rust=0.4, sharp=60)
    und.lathe([(rA - 0.6 * rr, Z0 + 0.012), (rA - 0.6 * rr, Z1 - 0.012)], segs=40, m=orient((DX, DY, 0.0), FZ_))
    zA0, NA, per = Z0 + 0.012 + rr, 27.5, 20
    pathA = [V(DX + rA * math.cos(2 * PI * i / per), DY + rA * math.sin(2 * PI * i / per), zA0 + pitch * i / per)
             for i in range(int(NA * per) + 1)]
    ropeA = P.part(STEEL, atlas=1, node="Drum", col=[0.62, 0.62, 0.60], rust=0.5, sharp=70)
    ropeA.tube(pathA, rr, segs=6, caps=True)
    rope_parts[ropeA.index] = ("helix", rA, zA0)
    NB = (LZ - (zA0 + rr)) / pitch
    nb = int(NB * per)
    pathB = []
    for i in range(nb + 1):
        th = -2 * PI * NB * (1.0 - i / nb)
        pathB.append(V(DX + rB * math.cos(th), DY + rB * math.sin(th), LZ + pitch * th / (2 * PI)))
    ropeB = P.part(STEEL, atlas=1, node="Drum", col=[0.62, 0.62, 0.60], rust=0.5, sharp=70)
    ropeB.tube(pathB, rr, segs=6, caps=True)
    rope_parts[ropeB.index] = ("helix", rB, LZ)
    rt = P.part(STEEL, atlas=1, node="Drum", col=[0.95, 0.94, 0.90], rust=0.9, sharp=35)
    rt.lathe([(0.0, 0.0), (0.022, 0.0), (0.022, 0.540 - BZ0), (0.0, 0.540 - BZ0)], segs=14,
             m=orient((DX, DY, BZ0 + 0.004), FZ_))
    rt.extrude(gear_poly(20, 0.074, 0.062, saw=True), 0.016, m=T(DX, DY, 0.548), bevel=0.0006)
    rt.lathe([(0.0, 0.0), (0.034, 0.0), (0.034, 0.020), (0.030, 0.023), (0.0, 0.023)], segs=24,
             m=orient((DX, DY, 0.538), FZ_))
    nut(rt, (DX, DY, 0.561), FZ_, r=0.020, h=0.011, spin=0.4)

    # ---- rope: the running leg up to the ferrule, the eye splice round a thimble, the crane hook through link 0
    FER = (1.030, 1.070)
    TIP_Y, Y_TC, R_TI = 1.074, 1.108, 0.0075
    R_E, r_e = 0.016, 0.0055
    Y_E = Y_TC + R_TI - r_e + R_E
    leg = P.part(STEEL, atlas=1, col=[0.62, 0.62, 0.60], rust=0.5, sharp=70)
    leg.tube([V(0.0, DY, LZ), V(0.0, (DY + FER[0]) / 2, LZ), V(0.0, FER[0] + 0.004, LZ)], rr, segs=6)
    rope_parts[leg.index] = ("vert", 0.0, LZ)
    tail = P.part(STEEL, atlas=1, col=[0.62, 0.62, 0.60], rust=0.5, sharp=70)
    tail.tube([V(0.0, FER[0] + 0.004, CZ + 0.0048), V(0.0, FER[0] - 0.014, CZ + 0.0048)], rr, segs=6)
    rope_parts[tail.index] = ("vert", 0.0, CZ + 0.0048)
    loop = P.part(STEEL, atlas=1, col=[0.62, 0.62, 0.60], rust=0.5, sharp=70)
    loop.tube(eye_splice(Y_TC, CZ, R_TI, TIP_Y, 0.0013 + rr, FER[1] - 0.004, 0.0048), rr, segs=6)
    tape = P.part(PLASTIC, atlas=1, col=[0.022, 0.021, 0.020], rough=0.55, sharp=50)
    tape.lathe([(0.0, 0.0), (0.0052, 0.0), (0.0054, 0.003), (0.0054, 0.008), (0.0052, 0.011), (0.0, 0.011)], segs=10,
               m=orient((0.0, FER[0] - 0.019, CZ + 0.0048), UP))
    fe = P.part(STEEL, atlas=1, col=[1.25, 1.25, 1.22], rust=0.3, sharp=40)
    bright.append(fe.index)
    fe.rrloft(0.0150, 0.0245, 0.0065, [(0.0018, FER[0]), (0.0, FER[0] + 0.004), (0.0, FER[1] - 0.004),
                                        (0.0018, FER[1])], n=3, m=T(0, 0, CZ))
    thm = P.part(GALV, atlas=1, col=[1.0, 1.0, 1.0], sharp=60)
    thm.sweep(teardrop(Y_TC, CZ, R_TI, TIP_Y), [(-0.0060, 0.0), (0.0060, 0.0), (0.0060, 0.0055), (0.0048, 0.0055),
                                                (0.0048, 0.0013), (-0.0048, 0.0013), (-0.0048, 0.0055),
                                                (-0.0060, 0.0055)], closed=True, up=(1, 0, 0))
    hk = P.part(PAINT, atlas=1, col=[0.70, 0.48, 0.06], wear=1.8, rust=0.9, gloss=0.45, sharp=50)
    hk.ring((0.0, Y_E, CZ), FZ_, R_E, r_e, segs=18, tsegs=6)
    Rh = 0.0215
    hpath = [V(0.0, Y_E + 0.012, CZ), V(0.0, Y_E + 0.028, CZ), V(-0.008, Y_E + 0.046, CZ), V(-0.0185, Y_E + 0.066, CZ),
             V(-Rh, LY - 0.012, CZ)]
    hpath += [V(Rh * math.cos(PI * (1 - k / 12)), LY + Rh * math.sin(PI * (1 - k / 12)), CZ) for k in range(13)]
    hpath += [V(Rh * 0.99, LY - 0.016, CZ), V(Rh * 0.93, LY - 0.031, CZ)]
    sc = [0.85, 0.90, 1.0, 1.05, 1.05] + [1.04 - 0.06 * math.sin(PI * k / 12) for k in range(13)] + [0.80, 0.42]
    hk.tube(hpath, 0.010, segs=8, scales=sc, caps=True)
    latch = P.part(STEEL, atlas=1, col=[0.90, 0.90, 0.88], rust=0.7, sharp=50)
    stick(latch, (0.0085, Y_E + 0.034, CZ), (0.0150, LY - 0.032, CZ), 0.0016, 0.0075)
    latch.rivet((0.0, Y_E + 0.034, CZ + 0.0075), FZ_, r=0.0030, segs=6, sink=0.0004)

    # ---- cast-iron gear case on the front cheek (4:1 spur pair inside), cover, bosses, spindle, ratchet pawl
    gb = P.part(IRON, atlas=1, col=[1.05, 1.03, 1.00], rust=0.8, sharp=40)
    gb.extrude(hull_circles([(DX, DY, R1 + 0.022), (0.0, AY, R2 + 0.022)]), 0.012, m=T(0, 0, G0 + 0.006), bevel=0.002)
    gb.extrude(hull_circles([(DX, DY, R1), (0.0, AY, R2)]), G1 - 0.014 - G0, m=T(0, 0, (G0 + G1 - 0.014) / 2),
               bevel=0.006)
    for x, y in resample_closed(hull_circles([(DX, DY, R1 + 0.012), (0.0, AY, R2 + 0.012)]), 0.072):
        nut(bolts, (x, y, G0 + 0.012), FZ_, r=0.0085, h=0.007, spin=x * 40 + y, cheap=True)
    cov = P.part(IRON, atlas=1, col=[1.08, 1.05, 1.02], rust=0.7, sharp=40)
    cov.extrude(hull_circles([(DX, DY, R1 - 0.003), (0.0, AY, R2 - 0.003)]), 0.016, m=T(0, 0, G1 - 0.008),
                bevel=0.004)
    cb = P.part(STEEL, atlas=1, col=[0.95, 0.95, 0.92], rust=1.1, sharp=50)
    for x, y in resample_closed(hull_circles([(DX, DY, R1 - 0.018), (0.0, AY, R2 - 0.018)]), 0.060):
        if math.hypot(x, y - AY) < R2 + 0.012:
            continue
        cb.hexbolt((x, y, G1), FZ_, r=0.0072, h=0.006, spin=x * 30 + y * 7)
    cov.lathe([(0.0, 0.0), (0.052, 0.0), (0.052, 0.006), (0.044, 0.020), (0.040, 0.026), (0.0, 0.026)], segs=28,
              m=orient((DX, DY, G1), FZ_))
    cov.lathe([(0.0, 0.0), (0.042, 0.0), (0.042, 0.006), (0.036, 0.024), (0.032, 0.028), (0.0, 0.028)], segs=24,
              m=orient((0.0, AY, G1), FZ_))
    cov.lathe([(0.0, 0.0), (0.016, 0.0), (0.016, 0.010), (0.010, 0.016), (0.0, 0.016)], segs=10,
              m=orient((DX + R1 * math.cos(math.radians(112)), DY + R1 * math.sin(math.radians(112)), (G0 + G1) / 2),
                       (math.cos(math.radians(112)), math.sin(math.radians(112)), 0)))
    nut(cb, (DX + (R1 + 0.016) * math.cos(math.radians(112)), DY + (R1 + 0.016) * math.sin(math.radians(112)),
             (G0 + G1) / 2), (math.cos(math.radians(112)), math.sin(math.radians(112)), 0), r=0.010, h=0.010)
    nut(cb, (DX, DY - R1, (G0 + G1) / 2 - 0.010), (0, -1, 0), r=0.009, h=0.009, spin=0.3)
    sp = P.part(STEEL, atlas=1, col=[1.15, 1.15, 1.12], rust=0.5, sharp=40)
    bright.append(sp.index)
    sp.lathe([(0.0, 0.0), (0.020, 0.0), (0.020, 0.030), (0.017, 0.033), (0.0, 0.033)], segs=16,
             m=orient((0.0, AY, G1 + 0.026), FZ_))
    sp.box(0.032, 0.032, 0.060, m=T(0.0, AY, 0.600) @ R('Z', 22), bevel=0.002)
    nut(cb, (0.0, AY + 0.034, G1 + 0.012), UP, r=0.005, h=0.004)
    cb.lathe([(0.0, 0.0), (0.0026, 0.0), (0.0026, 0.006), (0.0036, 0.007), (0.0036, 0.0095), (0.0, 0.010)], segs=8,
             m=orient((0.0, AY + 0.038, G1 + 0.012), UP))
    # pawl on a stud, its beak against a tooth's steep face, a leaf spring holding it in
    a_t = math.radians(52.6)
    radial = V(math.cos(a_t), math.sin(a_t), 0.0)
    tang = V(-radial.y, radial.x, 0.0)
    tip = V(DX, DY, 0.0) + radial * 0.0655
    dv = (radial * 0.766 + tang * 0.643).normalized()
    PV = tip + dv * 0.072
    sd = V(-dv.y, dv.x, 0.0)
    pw = P.part(STEEL, atlas=1, col=[0.88, 0.87, 0.84], rust=0.8, sharp=40)
    outline = [tip + sd * 0.0035 - dv * 0.0015, tip - sd * 0.0050 + dv * 0.010, PV - sd * 0.0110,
               PV + dv * 0.024 - sd * 0.0065, PV + dv * 0.026 + sd * 0.0060, PV + sd * 0.0110,
               tip + sd * 0.0085 + dv * 0.014]
    pw.extrude([(p.x, p.y) for p in outline], 0.012, m=T(0, 0, 0.548), bevel=0.0008)
    pw.lathe([(0.0, 0.0), (0.0135, 0.0), (0.0135, 0.015), (0.0, 0.015)], segs=16, m=orient((PV.x, PV.y, 0.541), FZ_))
    cb.lathe([(0.0, 0.0), (0.0065, 0.0), (0.0065, 0.050), (0.0, 0.050)], segs=8, m=orient((PV.x, PV.y, G1), FZ_))
    nut(cb, (PV.x, PV.y, 0.556), FZ_, r=0.0095, h=0.007, spin=0.7)
    SP = PV + V(-0.046, 0.030, 0.0)
    cb.hexbolt((SP.x, SP.y, G1), FZ_, r=0.0070, h=0.040, spin=0.2, washer=True)
    tail_pt = PV + dv * 0.025 + sd * 0.0005
    stick(pw, (SP.x, SP.y, 0.548), (tail_pt.x, tail_pt.y + 0.0055, 0.548), 0.0012, 0.008)
    # brass maker's plate on the cover
    plate(P, "w2_plate_winch", 0.120, 0.055, frame((DX - 0.0774, DY - 0.1106, G1), FZ_), kind="brass", atlas=1,
          uvscale=2.6, r=0.004)

    # ======== the crank wheel (node "Crank"): solid hub over the square drive, five dished spokes, rim, wooden grip
    pivot = V(0.0, AY, WZ)
    P.node("Crank", T(*pivot))
    hb = P.part(IRON, node="Crank", col=[1.25, 1.20, 1.15], rust=0.8, sharp=38)
    hb.lathe([(0.0, -0.032), (0.056, -0.032), (0.062, -0.022), (0.062, 0.014), (0.050, 0.032), (0.030, 0.038),
              (0.0, 0.038)], segs=20, m=orient(tuple(pivot), FZ_))
    cap = P.part(STEEL, node="Crank", col=[0.85, 0.83, 0.80], rust=0.8, sharp=45)
    cap.hexbolt((0.0, AY, WZ + 0.036), FZ_, r=0.024, h=0.018, spin=0.38)
    cap.hexbolt((0.0, AY - 0.046, WZ + 0.004), (0, -1, 0), r=0.007, h=0.008, spin=0.2, washer=False)
    rim = P.part(IRON, node="Crank", col=[1.35, 1.28, 1.18], rust=1.05, sharp=60)
    rim.ring((0.0, AY, WZ + 0.012), FZ_, 0.288, 0.0215, segs=48, tsegs=8)
    sk = P.part(IRON, node="Crank", col=[1.20, 1.15, 1.08], rust=1.0, sharp=50)
    for k in range(5):
        a = 2 * PI * k / 5 + PI * 0.5 + PI / 5
        pts = []
        for j in range(7):
            u = j / 6.0
            r_ = 0.050 + (0.280 - 0.050) * u
            sw = a + 0.16 * math.sin(u * PI)
            pts.append(V(r_ * math.cos(sw), AY + r_ * math.sin(sw), WZ - 0.006 + 0.022 * u))
        sk.tube(pts, 0.0150, segs=7, scales=[1.30, 1.12, 1.0, 0.94, 0.92, 0.98, 1.10])
    post = P.part(STEEL, node="Crank", col=[0.90, 0.88, 0.84], rust=0.7, sharp=45)
    gp = (0.0, AY + 0.288, WZ + 0.024)
    post.lathe([(0.0, 0.0), (0.024, 0.0), (0.024, 0.012), (0.013, 0.018), (0.012, 0.155), (0.022, 0.157),
                (0.022, 0.164), (0.016, 0.168), (0.0, 0.168)], segs=10, m=orient(gp, FZ_))
    grip = P.part(WOOD, node="Crank", col=[0.55, 0.40, 0.26], sharp=55)
    grip.lathe([(0.012, 0.022), (0.019, 0.024), (0.030, 0.034), (0.026, 0.062), (0.0245, 0.095), (0.029, 0.132),
                (0.027, 0.146), (0.018, 0.150), (0.012, 0.152)], segs=12, m=orient(gp, FZ_))

    def hook(tx, a):
        n1 = tx.fbm(4.0, 3, 9101)
        tx.F["rust"] = (ss(0.35, 0.0, tx.P[:, 1]) * 0.30 + (n1 - 0.5) * 0.25 - 0.05).astype(np.float32)
        tx.F["dirt"] = (ss(0.40, 0.0, tx.P[:, 1]) * 0.50 + ss(0.5, 0.85, n1) * 0.15).astype(np.float32)
    P.hook = hook

    def post_fn(tx, a, alb, rough, metal, hgt):
        brighten(tx, alb, rough, metal, bright, [0.62, 0.62, 0.60], 0.32, 0.65)
        stencil(tx, alb, rough, metal, "w2_st_winch", frame((0.0, 1.360, 0.057), FZ_), 0.27, 0.060,
                [0.86, 0.84, 0.76], parts=[fr.index], wear=0.5, seed=9110, depth=0.004)
        stencil(tx, alb, rough, metal, "w2_st_wind",
                frame((DX + 0.135 * math.cos(math.radians(160)), DY + 0.135 * math.sin(math.radians(160)), G1), FZ_),
                0.060, 0.060, [0.86, 0.84, 0.76], parts=[cov.index], wear=0.45, seed=9111, depth=0.004)
        emboss(tx, alb, rough, hgt, "w2_cast_winch", frame((DX + 0.099, DY - 0.099, G1), FZ_), 0.070, 0.033,
               height=0.0018, parts=[cov.index], depth=0.004)
        for idx, spec in rope_parts.items():
            m = tx.part == idx
            if not m.any():
                continue
            Pm = tx.P[m]
            if spec[0] == "helix":
                r_l, z_0 = spec[1], spec[2]
                dx, dy = Pm[:, 0] - DX, Pm[:, 1] - DY
                th = np.arctan2(dy, dx)
                n_ = np.round((Pm[:, 2] - z_0) / pitch - th / (2 * PI))
                tht = th + 2 * PI * n_
                zc = z_0 + pitch * tht / (2 * PI)
                phi = np.arctan2(Pm[:, 2] - zc, np.hypot(dx, dy) - r_l)
                s_ = r_l * tht
            else:
                phi = np.arctan2(Pm[:, 2] - spec[2], Pm[:, 0] - spec[1])
                s_ = Pm[:, 1]
            rope_lay(alb, rough, hgt, m, s_, phi)
        return alb, rough, metal, hgt
    P.opts["post"] = post_fn
    return P


# =====================================================================================================================
# Close-up storytelling props: shared helpers
# =====================================================================================================================
BLOOD_OD = (1.5, 4.0, 4.6)          # optical density of a dried blood film per unit k (linear RGB)


def _bleed(alb, rough, metal, hgt, m, k):
    """Dried blood on texels m with intensity k. A thin film filters the surface under it (multiplied in linear light,
    so smears stay a translucent red-brown instead of a muddy pink-grey); thick deposits dry to a near-black satin
    maroon. Only the thick part stands proud, by a few hundredths of a millimetre: a raised smear edge lights up like
    a rod under a raking beam."""
    if not m.any():
        return
    k = np.clip(k, 0, 1).astype(np.float32)
    lin = np.power(np.clip(alb[m], 0.0, 1.0), 2.2)
    film = np.power(lin * np.exp(-k[:, None] * np.array(BLOOD_OD, np.float32)[None, :]), 1.0 / 2.2)
    thick = ss(0.70, 1.0, k)
    alb[m] = mix(film, np.tile(C(0.20, 0.036, 0.028), (len(k), 1)), thick * 0.85).astype(np.float32)
    rough[m] = mix(rough[m], mix(0.62, 0.36, thick), ss(0.0, 0.35, k))
    metal[m] = metal[m] * (1.0 - ss(0.0, 0.5, k))
    hgt[m] += (thick * 0.00003).astype(np.float32)


def _runs(x, y, lines, w=0.0018):
    """Drip runs on a vertical face, (x0, y_top, y_bottom) each: a narrow, slightly wavering run that darkens as it
    goes down and ends in an elongated bead where gravity pooled the blood at its front."""
    k = np.zeros(len(x), np.float32)
    for i, (x0, yt, yb) in enumerate(lines):
        t = np.clip((yt - y) / max(yt - yb, 1e-6), 0, 1)
        xc = x0 + 0.00045 * np.sin(y * 760.0 + 1.9 * i)
        ww = w * (1.0 - 0.25 * t)
        run = ss(ww, ww * 0.55, np.abs(x - xc)) * ss(yt + 0.002, yt - 0.002, y) * (y >= yb)
        yc = yb + w * 1.5
        xb = x0 + 0.00045 * math.sin(yc * 760.0 + 1.9 * i)
        bead = ss(1.0, 0.70, np.hypot((x - xb) / (w * 1.30), (y - yc) / (w * 1.9)))
        k = np.maximum(k, np.maximum(run * (0.55 + 0.35 * t), bead * 0.95))
    return k


def _flat(x, y, z, yaw=0.0):
    """Decal frame lying on a horizontal surface: local +Z up, text reading from the +Z side (local +Y = world -Z)."""
    return T(x, y, z) @ R('Y', yaw) @ frame((0, 0, 0), (0, 1, 0), up=(0, 0, -1))


def _seg_dist(px, py, a, b):
    """Distance from points (px, py) to the segment a-b, and the parameter t along it."""
    ax, ay = a
    dx, dy = b[0] - ax, b[1] - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1)
    return np.hypot(px - ax - t * dx, py - ay - t * dy), t


# =====================================================================================================================
# 5. Enamelled steel first-aid case, lid open on its hinge stops (new: prop_campaign_medkit.glb)
# =====================================================================================================================
MED.update(y0=0.006, rim=0.141, floor=0.018, wall=0.0045, lid_t=0.050)
MED["hinge"] = (0.0, MED["rim"], -MED["d"] / 2 - 0.003)


def _lid_open_yz(dy, dz):
    """World (y, z) of the lid point (dy, dz) from the hinge axis once the lid is open."""
    th = math.radians(-MED["lid_open_deg"])
    return (MED["hinge"][1] + dy * math.cos(th) - dz * math.sin(th),
            MED["hinge"][2] + dy * math.sin(th) + dz * math.cos(th))


NOTES["medkit"] = dict(
    title="Enamelled steel first-aid case, lid open on its hinge stops (Chapter 2 / Chapter 5 supply caches)",
    origin="floor contact under the middle of the case (y = 0 at the rubber feet), +Z = latch side (front)",
    pivot="Root at the base centre on the floor; the lid node 'Lid' pivots on the piano-hinge axis at the back top "
          "edge (0, 0.141, -0.128).",
    max_kb=2400,
    view=dict(lift=0.75, plinth=(1.0, 0.6), studio=(24, 32), beam=(-18, 0.62, 1.30), aim=(0.0, 0.10, 0.0),
              detail=dict(beam=(8, 0.12, 1.35), aim=(0.03, 0.03, 0.035), lens=40)),      # leaning over the open kit
    nodes={
        "Lid": "Enamelled lid with the instruction card inside, the two latch keepers and its hinge knuckles. Pivot on "
               "the hinge axis (0, 0.141, -0.128); rotate about local +X. The GLB is exported OPEN (-108 deg, resting "
               "on the two hinge-stop brackets); rotation 0 closes it flush on the rim (0.5 mm shadow gap).",
    },
    anchors={
        "lid_hinge": list(MED["hinge"]),
        "lid_axis": [1.0, 0.0, 0.0],
        "lid_open_deg": -MED["lid_open_deg"],
        "lid_closed_deg": 0.0,
        "rim_y": MED["rim"],
        "inner_floor_y": MED["floor"],
        "interact": [0.0, 0.17, 0.11],
        "red_cross_front": [0.0, 0.072, 0.125],
        "latches": [[-0.105, 0.124, 0.1275], [0.105, 0.124, 0.1275]],
    },
    placement=[
        "Swap-in for the medical_box placeholders: Ch2 cellblock infirmary (9.95, 0.79, -53.45), Ch5 armoury "
        "(4.7, 0.86, 56.2), Ch5 gatehouse (12.2, 0.80, -2.85). Footprint 0.44 x 0.26 m (the placeholder box is "
        "0.53 x 0.35), so it sits inside every existing shelf / desk spot.",
        "Animate 'Lid' rotation.x from 0 (closed) to -108 deg (open, as exported) on interact; keep the open pose for "
        "a looted cache.",
    ],
    collider_hint=dict(center=[0.0, 0.0955, -0.003], size=[0.44, 0.191, 0.262],
                       note="Closed-lid box; the open lid reaches y 0.37 behind the case (no collision needed)."),
)


def build_medkit():
    W, D = MED["w"], MED["d"]
    Y0, YR, YF, WL, LT = MED["y0"], MED["rim"], MED["floor"], MED["wall"], MED["lid_t"]
    H = YR - Y0
    IW, ID = W / 2 - WL, D / 2 - WL
    HY, HZ = MED["hinge"][1], MED["hinge"][2]
    FX_, FZ_, UP = (1, 0, 0), (0, 0, 1), (0, 1, 0)
    P = K.Prop("prop_campaign_medkit", ["case", "kit"], edge_r=0.0018, ao_dist=0.10, cav_dist=0.008, voxel=0.004,
               streak_len=0.05, dust=0.30, seed=113, normal_strength=2.6, max_mb=2.4, detail=3.0, streak=0.45)
    WHITE = [0.88, 0.86, 0.79]
    GAUZE = [0.87, 0.85, 0.79]
    bright, rolls, lid_parts = [], [], []

    # ---- base: pressed-steel tray with a rolled rim in white enamel, rubber feet, three enamelled dividers
    base = P.part(ENAMEL, col=WHITE, wear=1.3, rust=1.1, sharp=40)
    base.rrloft(W, D, 0.014, [(0.004, 0.0), (0.0, 0.004), (0.0, H - 0.006), (0.0010, H - 0.0015), (0.00225, H),
                               (0.0035, H - 0.0015), (WL, H - 0.006), (WL, YF - Y0)], n=4, m=T(0, Y0, 0))
    feet = P.part(RUBBER, col=[0.55, 0.55, 0.55], sharp=40)
    for fx in (-1, 1):
        for fz in (-1, 1):
            feet.lathe([(0.0, 0.0), (0.0095, 0.0), (0.0105, 0.0015), (0.0105, Y0 + 0.0006), (0.0, Y0 + 0.0006)],
                       segs=14, m=T(fx * 0.178, 0, fz * 0.098))
    dv = P.part(ENAMEL, col=WHITE, wear=1.0, rust=0.8, sharp=40)
    DH = 0.084
    for x in (-0.065, 0.075):
        dv.box(0.0022, DH, 2 * ID + 0.001, m=T(x, YF + DH / 2 - 0.0005, 0), bevel=0.0006)
    x0, x1 = 0.0755, IW + 0.0005
    dv.box(x1 - x0, DH, 0.0022, m=T((x0 + x1) / 2, YF + DH / 2 - 0.0005, 0), bevel=0.0006)

    # ---- piano hinge: ten knuckles (even ones on the body, odd ones on the lid), two leaves, riveted
    LJ = hinge_node(P, "Lid", MED["hinge"], 'X', -MED["lid_open_deg"])
    kn_b = P.part(STEEL, col=[0.85, 0.84, 0.80], rust=0.7, sharp=40)
    kn_l = P.part(STEEL, node="Lid", col=[0.85, 0.84, 0.80], rust=0.7, sharp=40)
    NK, GAP, HL = 10, 0.0004, 0.340
    kl = (HL - (NK - 1) * GAP) / NK
    for i in range(NK):
        (kn_l if i % 2 else kn_b).lathe([(0.0, 0.0), (0.0030, 0.0), (0.0030, kl), (0.0, kl)], segs=10,
                                        m=orient((-HL / 2 + i * (kl + GAP), HY, HZ), FX_))
    lf_b = P.part(STEEL, col=[0.80, 0.79, 0.75], rust=0.9, sharp=40)
    lf_l = P.part(STEEL, node="Lid", col=[0.80, 0.79, 0.75], rust=0.9, sharp=40)
    lf_b.box(HL, 0.011, 0.0010, m=T(0, HY - 0.0062, -D / 2 - 0.0005))
    lf_l.box(HL, 0.011, 0.0010, m=T(0, HY + 0.0062, -D / 2 - 0.0005))
    for i in range(5):
        x = -0.150 + 0.075 * i
        lf_b.rivet((x, HY - 0.0075, -D / 2 - 0.001), (0, 0, -1), r=0.0016, segs=6, sink=0.0003)
        lf_l.rivet((x, HY + 0.0075, -D / 2 - 0.001), (0, 0, -1), r=0.0016, segs=6, sink=0.0003)
    # hinge-stop brackets: the open lid's back face rests on their top edges
    stp = P.part(STEEL, col=[0.82, 0.81, 0.77], rust=1.0, sharp=40)
    c0, c1 = _lid_open_yz(0.012, 0.0032), _lid_open_yz(0.046, 0.0032)
    poly = [(-D / 2 + 0.0005, 0.096), (-D / 2 + 0.0005, 0.134), (c0[1], c0[0]), (c1[1], c1[0]),
            (c1[1], c1[0] - 0.006), (-D / 2 - 0.008, 0.096)]
    for sx in (-1, 1):
        stp.extrude(poly, 0.004, m=T(sx * 0.186, 0, 0) @ R('Y', -90), bevel=0.0005)
        stp.box(0.014, 0.036, 0.0012, m=T(sx * 0.186, 0.114, -D / 2 - 0.0006), bevel=0.0003)
        for y in (0.101, 0.127):
            stp.rivet((sx * 0.1908, y, -D / 2 - 0.0012), (0, 0, -1), r=0.0016, segs=6, sink=0.0003)

    # ---- draw latches on the front (released: lever hanging, bail wire loose), keepers on the lid
    lt = P.part(STEEL, col=[0.90, 0.89, 0.85], rust=0.8, sharp=40)
    kp = P.part(STEEL, node="Lid", col=[0.90, 0.89, 0.85], rust=0.8, sharp=40)
    for lx in (-0.105, 0.105):
        lt.box(0.024, 0.022, 0.0025, m=T(lx, YR - 0.017, D / 2 + 0.00125), bevel=0.0006)
        lt.box(0.016, 0.034, 0.0022, m=T(lx, YR - 0.037, D / 2 + 0.0058) @ R('X', -14), bevel=0.0006)
        lt.tube(round_path([(lx - 0.0095, YR - 0.020, D / 2 + 0.0035), (lx - 0.0095, YR - 0.057, D / 2 + 0.0125),
                            (lx + 0.0095, YR - 0.057, D / 2 + 0.0125), (lx + 0.0095, YR - 0.020, D / 2 + 0.0035)],
                           0.004, n=3), 0.0012, segs=6, up=FZ_, caps=True)
        for dx in (-0.0075, 0.0075):
            lt.rivet((lx + dx, YR - 0.010, D / 2 + 0.0025), FZ_, r=0.0016, segs=6, sink=0.0003)
        kp.box(0.020, 0.013, 0.0022, m=T(lx, YR + 0.0135, D / 2 + 0.0008), bevel=0.0005)
        kp.box(0.016, 0.0030, 0.0060, m=T(lx, YR + 0.0085, D / 2 + 0.0028), bevel=0.0006)
        kp.rivet((lx, YR + 0.0165, D / 2 + 0.0019), FZ_, r=0.0016, segs=6, sink=0.0003)

    # ---- carrying bail on the left end: two lugs, a wire bail through them, a black grip
    hd = P.part(STEEL, col=[0.88, 0.87, 0.83], rust=0.9, sharp=40)
    xa, xb = -W / 2 - 0.0040, -W / 2 - 0.0078
    for z in (-0.050, 0.050):
        hd.box(0.008, 0.014, 0.012, m=T(-W / 2 - 0.0035, 0.112, z), bevel=0.0012)
    hd.tube(round_path([(xa, 0.112, -0.0555), (xa, 0.112, -0.040), (xb, 0.072, -0.040), (xb, 0.072, 0.040),
                        (xa, 0.112, 0.040), (xa, 0.112, 0.0555)], 0.008, n=4), 0.0028, segs=8, up=FX_, caps=True)
    grp = P.part(PLASTIC, col=[0.030, 0.029, 0.028], rough=0.45, sharp=40)
    grp.lathe([(0.0, 0.0), (0.0060, 0.0), (0.0064, 0.004), (0.0064, 0.056), (0.0060, 0.060), (0.0, 0.060)], segs=12,
              m=orient((xb, 0.072, -0.030), FZ_))

    # ---- lid (built closed, posed open): enamel shell with the same rolled rim, instruction card inside
    lid = P.part(ENAMEL, node="Lid", col=WHITE, wear=1.3, rust=1.1, sharp=40)
    LR = LT - 0.0005
    lid.rrloft(W, D, 0.014, [(0.004, 0.0), (0.0, 0.004), (0.0, LR - 0.0045), (0.0010, LR - 0.0015), (0.00225, LR),
                              (0.0035, LR - 0.0015), (WL, LR - 0.0045), (WL, 0.004)], n=4,
               m=T(0, YR + LT, 0) @ R('X', 180))
    lid_parts += [lid, kp, kn_l, lf_l]
    for p_ in lid_parts:
        p_.xf(LJ)
    card = plate(P, "w2_card_medkit", 0.300, 0.192, frame((0.0, YR + LT - 0.004 + 0.0001, -0.004), (0, -1, 0), up=FZ_),
                 kind="paper", atlas=1, node="Lid", pose=LJ, rivets=False, uvscale=2.0, r=0.003)

    # ======== contents (atlas "kit"): gauze, a dressing pad, glass bottles, a plaster tin, packets, scissors
    def gauze_roll(c, r, h, axis):
        g = P.part(FABRIC, atlas=1, col=GAUZE, sharp=40)
        prof = [(0.0, 0.0), (r - 0.0025, 0.0), (r, 0.0025), (r, h - 0.0025), (r - 0.0025, h), (0.0, h)]
        if axis == 'y':
            g.lathe(prof, segs=28, m=T(c[0], YF - 0.0004, c[1]))
            rolls.append((g.index, 'y', c[0], c[1]))
        else:
            g.lathe(prof, segs=28, m=orient(c, FX_))
            rolls.append((g.index, 'x', c[1], c[2]))
        return g
    gauze_roll((-0.168, -0.078), 0.031, 0.068, 'y')
    gauze_roll((-0.102, -0.082), 0.030, 0.064, 'y')
    cC = (-0.165, YF + 0.024 - 0.0005, 0.040)
    gauze_roll((cC[0] - 0.025, cC[1], cC[2]), 0.024, 0.050, 'x')
    # its loose tail runs up the front wall and hangs over the rim (pinched when the lid shuts)
    tl = P.part(FABRIC, atlas=1, col=GAUZE, sharp=60)
    tail_zy = [(0.028, 0.0620), (0.040, 0.0662), (0.058, 0.0700), (0.080, 0.0790), (0.098, 0.0950), (0.1100, 0.1130),
               (0.1170, 0.1290), (0.1192, 0.1370), (0.1208, 0.1408), (0.1228, 0.1418), (0.1250, 0.1406),
               (0.1259, 0.1360), (0.1260, 0.1200), (0.1262, 0.1000), (0.1266, 0.0860), (0.1282, 0.0780),
               (0.1305, 0.0745), (0.1322, 0.0705)]
    # a soft, slightly cupped strip (centre bowed 1.6 mm off the walls, edges where the flat strip was) that narrows a
    # little toward its loose end, so it reads as cloth rather than a stiff label
    nw_, w_, t_ = 9, 0.046, 0.0010
    lo_ = [((-0.5 + k / (nw_ - 1)) * w_, 0.0016 * (1.0 - (2.0 * (-0.5 + k / (nw_ - 1))) ** 2) - t_ / 2)
           for k in range(nw_)]
    sec = lo_ + [(a_, b_ + t_) for a_, b_ in reversed(lo_)]
    tsc = [float(1.0 - 0.22 * ss(6.0, 16.0, float(i))) for i in range(len(tail_zy))]
    tv = tl.sweep([V(cC[0], y, z) for z, y in tail_zy], sec, up=FX_, caps=True, scales=tsc)
    # torn, not cut: pull the last three rings back up the strip by an amount that grows across its width (a slanted
    # end, 6 mm longer on the +X side) plus an uneven tear, a third / two thirds / all of it per ring so no segment folds
    ks_, nr_ = len(sec), len(tail_zy)
    fr_ = [0.0, 0.0024, 0.0004, 0.0030, 0.0010, 0.0026, 0.0002, 0.0018, 0.0008]
    for r_i, f_ in ((nr_ - 3, 1.0 / 3.0), (nr_ - 2, 2.0 / 3.0), (nr_ - 1, 1.0)):
        (z1_, y1_), (z0_, y0_) = tail_zy[r_i], tail_zy[r_i - 1]
        tg_ = V(0.0, y1_ - y0_, z1_ - z0_).normalized()
        for j in range(ks_):
            jj = j if j < nw_ else 2 * nw_ - 1 - j          # a top vertex shares its bottom twin's offset
            a_n = sec[j][0] / (w_ / 2)
            tv[r_i * ks_ + j].co -= tg_ * ((0.0060 * (0.5 - 0.5 * a_n) + fr_[jj]) * f_)
    pad = P.part(FABRIC, atlas=1, col=[0.80, 0.76, 0.66], sharp=40)
    pad.rrloft(0.056, 0.100, 0.008, [(0.004, 0.0), (0.0, 0.004), (0.0, 0.012), (0.004, 0.016)], n=3,
               m=T(-0.104, YF - 0.0005, 0.040))

    def bottle(c, yaw, col, fill, prof, label=None, l0=0.0, l1=0.0, lr=0.0, cap=None, cap_col=None, cap_rough=0.5):
        kw = dict(label=label, l0=l0, l1=l1, lr=lr) if label else {}
        b = P.part(BOTTLE, atlas=1, col=col, fill=fill, sharp=35, **kw)
        b.lathe(prof, segs=26)
        M = T(c[0], YF - 0.0003, c[1]) @ R('Y', yaw)
        b.xf(M)
        cp = None
        if cap is not None:
            cp = P.part(PLASTIC, atlas=1, col=cap_col, rough=cap_rough, sharp=40)
            cp.lathe(cap, segs=22)
            cp.xf(M)
        return b, cp
    bottle((-0.030, -0.060), 16, [0.30, 0.14, 0.045], 0.058,
           [(0.0, 0.0), (0.0225, 0.0), (0.024, 0.0015), (0.024, 0.068), (0.0215, 0.077), (0.0125, 0.0855),
            (0.0095, 0.0890), (0.0095, 0.0980), (0.0, 0.0980)], label="w2_lab_iodine", l0=0.020, l1=0.0483, lr=0.024,
           cap=[(0.0, 0.0950), (0.0112, 0.0950), (0.0116, 0.0965), (0.0116, 0.1125), (0.0101, 0.1140), (0.0, 0.1140)],
           cap_col=[0.035, 0.033, 0.030], cap_rough=0.42)
    bottle((0.036, -0.045), -12, [0.12, 0.24, 0.13], 0.040,
           [(0.0, 0.0), (0.0245, 0.0), (0.026, 0.0015), (0.026, 0.080), (0.0235, 0.090), (0.0135, 0.0995),
            (0.0105, 0.1035), (0.0105, 0.1125), (0.0116, 0.1135), (0.0116, 0.1160), (0.0082, 0.1160), (0.0082, 0.1100),
            (0.0, 0.1100)], label="w2_lab_spirit", l0=0.024, l1=0.0547, lr=0.026)
    bottle((0.030, -0.100), 0, [0.34, 0.18, 0.07], 0.028,
           [(0.0, 0.0), (0.0095, 0.0), (0.0105, 0.0012), (0.0105, 0.036), (0.0095, 0.039), (0.0060, 0.042),
            (0.0060, 0.045), (0.0, 0.045)],
           cap=[(0.0, 0.0430), (0.0072, 0.0430), (0.0078, 0.0440), (0.0078, 0.0530), (0.0068, 0.0540), (0.0, 0.0540)],
           cap_col=[0.36, 0.11, 0.08], cap_rough=0.70)
    tin, _ = bottle((0.140, -0.062), 24, [0.60, 0.12, 0.09], -1.0,
                    [(0.0, 0.0), (0.0305, 0.0), (0.0315, 0.0012), (0.0315, 0.0225), (0.0322, 0.0228), (0.0325, 0.0235),
                     (0.0325, 0.0295), (0.0315, 0.0305), (0.0, 0.0305)], label="w2_lab_tape", l0=0.0062, l1=0.0209,
                    lr=0.0315)
    # kraft dressing packets, the spirit bottle's cap dropped on top
    pk = P.part(PLASTIC, atlas=1, col=[0.40, 0.31, 0.20], rough=0.86, sharp=40)
    Mpk = T(0.006, YF - 0.0004, 0.058) @ R('Y', 5)
    pk.rrloft(0.100, 0.070, 0.006, [(0.003, 0.0), (0.0, 0.003), (0.0, 0.017), (0.003, 0.020)], n=2, m=Mpk)
    PK2_Y = YF - 0.0004 + 0.020 - 0.0004
    pk2 = P.part(PLASTIC, atlas=1, col=[0.45, 0.36, 0.23], rough=0.86, sharp=40)
    Mpk2 = T(0.008, PK2_Y, 0.058) @ R('Y', -2)
    pk2.rrloft(0.084, 0.056, 0.006, [(0.003, 0.0), (0.0, 0.003), (0.0, 0.011), (0.003, 0.014)], n=2, m=Mpk2)
    top2 = PK2_Y + 0.014
    cp2 = P.part(PLASTIC, atlas=1, col=[0.70, 0.68, 0.62], rough=0.50, sharp=40)
    cp2.lathe([(0.0, 0.0145), (0.0098, 0.0145), (0.0098, 0.0), (0.0128, 0.0), (0.0128, 0.0155), (0.0113, 0.0170),
               (0.0, 0.0170)], segs=20, m=orient((0.026, top2 + 0.0128 - 0.0004, 0.040), (0.94, 0, 0.34)))
    # bandage scissors lying open-handed in the front-right well (built flat in XY, laid down by scM)
    scM = T(0.140, YF - 0.0001, 0.060) @ R('Y', 42) @ R('X', -90)
    sc = []
    pA = [(-0.004, -0.0028), (0.012, -0.0050), (0.040, -0.0042), (0.052, -0.0024), (0.0575, 0.0002),
          (0.0560, 0.0030), (0.040, 0.0018), (0.012, 0.0030), (-0.004, 0.0046)]
    for sy, z0 in ((1, 0.001), (-1, 0.003)):
        bl = P.part(STEEL, atlas=1, col=[1.15, 1.15, 1.12], rust=0.25, sharp=35)
        bl.extrude([(x, sy * y) for x, y in pA], 0.002, m=T(0, 0, z0), bevel=0.0003)
        sh = P.part(STEEL, atlas=1, col=[1.05, 1.05, 1.02], rust=0.30, sharp=35)
        sh.tube([V(-0.002, 0.0, z0), V(-0.016, sy * 0.0042, (z0 + 0.002) / 2), V(-0.030, sy * 0.0088, 0.002),
                 V(-0.0385, sy * 0.0105, 0.002)], 0.0018, segs=8, caps=True)
        sh.ring((-0.047, sy * 0.0115, 0.002), (0, 0, 1), 0.0085, 0.0019, segs=20, tsegs=6)
        sc += [bl, sh]
    scr = P.part(STEEL, atlas=1, col=[0.95, 0.94, 0.90], rust=0.4, sharp=35)
    scr.lathe([(0.0, 0.0), (0.0026, 0.0), (0.0026, 0.0008), (0.0018, 0.0012), (0.0, 0.0012)], segs=12,
              m=orient((0.0, 0.0, 0.0038), (0, 0, 1)))
    sc.append(scr)
    for p_ in sc:
        p_.xf(scM)
    bright += [p_.index for p_ in sc]
    blades = [sc[0].index, sc[2].index]

    def hook(tx, a):
        tx.gnd = np.zeros_like(tx.gnd)          # a table-top prop: no floor splash dirt
        n1 = tx.fbm(6.0, 3, 1131)
        tx.F["rust"] = ((n1 - 0.5) * 0.25 - 0.10).astype(np.float32)
        tx.F["dirt"] = (ss(0.55, 0.85, n1) * 0.20).astype(np.float32)
        x, y, z = tx.P[:, 0], tx.P[:, 1], tx.P[:, 2]
        ring_ = ss(0.046, 0.026, np.hypot(x + 0.030, z + 0.060))        # iodine ring round the bottle's foot
        tx.F["stain"] = (ring_ * (y < YF + 0.003) * (0.6 + 0.4 * n1)).astype(np.float32)
    P.hook = hook

    rcross = (np.array(MED_CROSS_RGB, np.float32) / 255.0).tolist()
    LJi = np.array(LJ.inverted())
    scMi = np.array(scM.inverted())
    lid_idx = [p_.index for p_ in lid_parts] + [card.index]
    Mt = T(0.140, YF - 0.0003, -0.062) @ R('Y', 24)
    Mti = np.array(Mt.inverted())

    def swipe(x, y, a_, b_, w0, seed, bow=0.0):
        """A loaded fingertip dragged from a_ to b_ on a vertical face (w0 = half the finger's width): one finger-wide
        streak, rounded and heaviest where the tip landed (no separate pad: a round blob at the head reads as a comet),
        thinning along the drag, blood pushed to its edges, a few drag striations (none finer than the ~1.1 mm texel
        can carry), ragged edges and a broken, feathered tail-out."""
        ax, ay = a_
        ux, uy = b_[0] - ax, b_[1] - ay
        L_ = math.hypot(ux, uy)
        ux, uy = ux / L_, uy / L_
        s_ = (x - ax) * ux + (y - ay) * uy
        q_ = -(x - ax) * uy + (y - ay) * ux
        t_ = np.clip(s_ / L_, 0, 1)
        z0 = np.zeros_like(s_)
        qc = q_ - bow * np.sin(PI * t_)
        aq = np.abs(qc)
        en = K.fbm(np.stack([s_ * 70.0, q_ * 70.0, z0], 1), 3, seed)
        en2 = K.fbm(np.stack([s_ * 320.0, q_ * 320.0, z0], 1), 2, seed + 3)
        w_ = w0 * (1.0 - 0.15 * t_) * (0.88 + 0.24 * en)
        d_ = np.where(s_ < 0.0, np.hypot(s_ * 1.15, qc), aq)        # capsule: a rounded fingertip end at a_
        core = ss(w_, w_ * 0.80, d_ + (en2 - 0.5) * 0.0014)
        ridge = np.exp(-((aq - 0.78 * w_) / (0.24 * w_)) ** 2)
        stri = 0.5 + 0.5 * np.sin(2 * PI * qc / 0.0042 + 1.4 * K.fbm(np.stack([s_ * 50.0, q_ * 18.0, z0], 1), 2,
                                                                       seed + 1))
        load = 0.92 - 0.55 * t_ + 0.12 * ss(0.25, 0.0, t_)
        brk = ss(0.28, 0.60, K.fbm(np.stack([s_ * 110.0, q_ * 240.0, z0], 1), 2, seed + 2) + 0.70 - 0.62 * t_)
        fade = ss(L_ + 0.001, L_ - 0.006, s_)
        body = core * load * (0.62 + 0.20 * ridge + 0.18 * mix(1.0, stri, ss(0.10, 0.60, t_))) * brk * fade
        past = np.clip((s_ - L_) / 0.012, 0, 1)
        tail = (s_ > L_ - 0.002) * (1.0 - past) * ss(w0 * 0.8, w0 * 0.5, aq) * ss(0.72, 0.95, stri) * 0.30
        return np.maximum(body, tail)

    def blood(tx):
        """Someone with bloody hands opened this kit: swipes and drips down the front, prints on the rim and the lid
        edge, drops in the scissors well, a thumb on the card, a soaked gauze tail, smeared blade tips."""
        Pw, Nw = tx.P.copy(), tx.N.astype(np.float64)
        il = np.isin(tx.part, lid_idx)
        if il.any():                             # lid marks are placed with the lid shut, so they line up
            Pw[il] = tx.P[il] @ LJi[:3, :3].T + LJi[:3, 3]
            Nw[il] = Nw[il] @ LJi[:3, :3].T
        x, y, z = Pw[:, 0], Pw[:, 1], Pw[:, 2]
        k = np.zeros(len(x), np.float32)
        nb = K.fbm(Pw * 160.0, 3, 1142)
        front = (Nw[:, 2] > 0.5) & (z > D / 2 - 0.002)
        # three loaded fingertips (adult width, ~15 mm) pressed under the rim right of the latch and dragged down and
        # to the left; two of the pads held enough to run
        for i, (sx_, sy_, l_) in enumerate(((0.150, 0.127, 0.92), (0.168, 0.129, 1.0), (0.186, 0.126, 0.80))):
            k = np.maximum(k, swipe(x, y, (sx_, sy_), (sx_ - 0.022 * l_, sy_ - 0.040 * l_), 0.0074, 1150 + 3 * i,
                                    bow=0.0015 * (i - 1)) * front)
        k = np.maximum(k, _runs(x, y, [(0.1695, 0.121, 0.058), (0.1855, 0.119, 0.084)], w=0.0016) * front)
        # thumb on the rim, finger ends where the lid's front edge was gripped (soft blots with a dried rim)
        rho = np.sqrt((x - 0.140) ** 2 + (z - 0.1225) ** 2 + (y - (YR - 0.001)) ** 2)
        thumb = ss(0.012, 0.007, rho) * (0.70 + 0.30 * ss(0.004, 0.010, rho))
        k = np.maximum(k, thumb * ss(0.25, 0.55, nb + 0.25))
        for fx, fy in ((0.121, 0.153), (0.138, 0.156), (0.155, 0.154)):
            e = np.hypot((x - fx) / 0.0062, (y - fy) / 0.0085)
            pr = ss(1.0, 0.55, e + (nb - 0.5) * 0.5) * (0.72 + 0.28 * ss(0.3, 0.9, e))
            k = np.maximum(k, pr * il * front * 0.85)
        # drops in the front-right well (where the scissors were taken from and dropped back)
        floor = (Nw[:, 1] > 0.8) & (y < YF + 0.002)
        for dx, dz, r_ in ((0.181, 0.104, 0.0045), (0.170, 0.093, 0.0030), (0.192, 0.083, 0.0038), (0.160, 0.110, 0.0025)):
            dd = np.hypot(x - dx, z - dz)
            k = np.maximum(k, ss(r_, r_ * 0.75, dd) * (0.8 + 0.2 * ss(r_ * 0.6, r_, dd)) * floor)
        # thumb print on the instruction card
        mc = tx.part == card.index
        rc_ = np.hypot(x - 0.125, (z - 0.070) * 0.8)
        k = np.maximum(k, ss(0.009, 0.005, rc_ + (nb - 0.5) * 0.003) * (0.62 + 0.38 * ss(0.002, 0.008, rc_)) * mc * 0.7)
        # the gauze tail hanging over the front soaked from its end, wicked up the weave with a ragged tide line
        mt_ = (tx.part == tl.index) & (z > D / 2 - 0.0005)
        soak = ss(0.100 + (nb - 0.5) * 0.022, 0.086, y)
        k = np.maximum(k, soak * mt_ * 0.90)
        # blade tips
        mb = np.isin(tx.part, blades)
        if mb.any():
            Lb = tx.P[mb] @ scMi[:3, :3].T + scMi[:3, 3]
            k[mb] = np.maximum(k[mb], ss(0.018, 0.040, Lb[:, 0]) * (0.45 + 0.55 * nb[mb]) * 0.9)
        return k

    def post_fn(tx, a, alb, rough, metal, hgt):
        brighten(tx, alb, rough, metal, bright, [0.72, 0.72, 0.71], 0.22, 0.80)
        # red cross / FIRST AID in red enamel paint on the case and the lid top
        stencil(tx, alb, rough, metal, "w2_cross", frame((0.0, 0.072, D / 2), FZ_), 0.070, 0.070, rcross,
                parts=[base.index], wear=0.30, seed=1160, depth=0.004)
        stencil(tx, alb, rough, metal, "w2_st_firstaid", frame((W / 2, 0.082, 0.0), FX_), 0.200, 0.0333, rcross,
                parts=[base.index], wear=0.35, seed=1161, depth=0.004)
        stencil(tx, alb, rough, metal, "w2_cross", LJ @ _flat(0.0, YR + LT, -0.032), 0.090, 0.090, rcross,
                parts=[lid.index], wear=0.30, seed=1162, depth=0.004)
        stencil(tx, alb, rough, metal, "w2_st_firstaid", LJ @ _flat(0.0, YR + LT, 0.062), 0.240, 0.040, rcross,
                parts=[lid.index], wear=0.35, seed=1163, depth=0.004)
        # gauze: keep it clean bleached cotton (the generic fabric grime reads as dirty cardboard in a deep well),
        # then the wound spiral on the roll ends
        gz = np.isin(tx.part, [r_[0] for r_ in rolls] + [tl.index])
        if gz.any():
            nn_ = K.fbm(tx.P[gz] * 240.0, 2, 1180)
            clean = np.asarray(GAUZE, np.float32) * (0.88 + 0.14 * nn_[:, None])
            clean = clean * (1.0 - 0.22 * np.clip(tx.ao[gz] * 1.2 + tx.cav[gz], 0, 1))[:, None]
            alb[gz] = mix(alb[gz], clean, 0.70)
            rough[gz] = np.maximum(rough[gz], 0.90)
        for idx, ax_, c0_, c1_ in rolls:
            m = tx.part == idx
            if not m.any():
                continue
            Pm, Nm = tx.P[m], tx.N[m]
            if ax_ == 'y':
                end = np.abs(Nm[:, 1]) > 0.85
                du, dv_ = Pm[:, 0] - c0_, Pm[:, 2] - c1_
            else:
                end = np.abs(Nm[:, 0]) > 0.85
                du, dv_ = Pm[:, 1] - c0_, Pm[:, 2] - c1_
            f = np.hypot(du, dv_) / 0.0019 - np.arctan2(dv_, du) / (2 * PI)
            f = f - np.floor(f)
            line = np.exp(-((f - 0.5) / 0.16) ** 2) * end
            mm = np.where(m)[0]
            alb[mm] = alb[mm] * (1.0 - 0.30 * line)[:, None]
            hgt[mm] -= (line * 0.0002).astype(np.float32)
        # dressing packets: crimped end seals, the top one printed
        for prt, Mp, w_ in ((pk, Mpk, 0.100), (pk2, Mpk2, 0.084)):
            m = tx.part == prt.index
            if m.any():
                Mi = np.array(Mp.inverted())
                L = tx.P[m] @ Mi[:3, :3].T + Mi[:3, 3]
                seal = ss(w_ / 2 - 0.009, w_ / 2 - 0.006, np.abs(L[:, 0]))
                crimp = 0.5 + 0.5 * np.sin(2 * PI * L[:, 2] / 0.0016)
                mm = np.where(m)[0]
                hgt[mm] += (seal * crimp * 0.00022).astype(np.float32)
                alb[mm] = mix(alb[mm], alb[mm] * 1.12, seal * 0.6)
        M2 = _flat(0.008, top2, 0.058, -2)
        stencil(tx, alb, rough, metal, "w2_st_firstaid", M2 @ T(0, -0.008, 0), 0.066, 0.0110, [0.09, 0.075, 0.06],
                parts=[pk2.index], wear=0.20, seed=1170, depth=0.003, floor=1.0)
        stencil(tx, alb, rough, metal, "w2_cross", M2 @ T(0, 0.010, 0), 0.020, 0.020, rcross, parts=[pk2.index],
                wear=0.15, seed=1171, depth=0.003, floor=1.0)
        # the plaster tin is painted sheet steel (worn bright on its edges), only its label is paper
        m = tx.part == tin.index
        if m.any():
            L = tx.P[m] @ Mti[:3, :3].T + Mti[:3, 3]
            lab = (np.abs(np.arctan2(L[:, 0], L[:, 2])) < 1.05) & (L[:, 1] > 0.0062) & (L[:, 1] < 0.0209) & \
                  (np.hypot(L[:, 0], L[:, 2]) > 0.0315 * 0.8)
            nn_ = K.fbm(tx.P[m] * 300.0, 2, 1175)
            worn = ss(0.25, 0.65, tx.conv[m] + (nn_ - 0.5) * 0.4) * ~lab
            mm = np.where(m)[0]
            rough[mm] = np.where(lab, rough[mm], 0.40 + 0.14 * nn_)
            alb[mm] = mix(alb[mm], np.tile(C(0.55, 0.55, 0.53), (len(mm), 1)), worn * 0.8)
            metal[mm] = worn * 0.85
            rough[mm] = mix(rough[mm], 0.30, worn)
        k = blood(tx)
        mk = k > 0.003
        _bleed(alb, rough, metal, hgt, mk, k[mk])
        fab = (tx.surf == FABRIC) & mk
        rough[fab] = np.maximum(rough[fab], 0.74)
        return alb, rough, metal, hgt
    P.opts["post"] = post_fn
    return P


# =====================================================================================================================
# 6. VHF base-station radio with a backlit dial and a cradled handset (new: prop_campaign_radio.glb)
# =====================================================================================================================
RAD.update(feet=0.008, zb=-0.135, zf=0.125, fp_t=0.004, fp_w=0.376, ant=(0.166, -0.110), whip_len=0.412)
RAD["fp_h"] = RAD["fp_w"] * 540.0 / 1600.0          # the faceplate carries w2_face_radio (1600 x 540) edge to edge
RAD["yc"] = RAD["feet"] + RAD["h"] / 2
RAD["top"] = RAD["feet"] + RAD["h"]
RAD["zp"] = RAD["zf"] + RAD["fp_t"]


def _rad_uv(u, v):
    """Faceplate point of the face image (u right, v down from the top) -> game (x, y)."""
    return ((u - 0.5) * RAD["fp_w"], RAD["yc"] + (0.5 - v) * RAD["fp_h"])


RAD["dial"] = _rad_uv(0.295, 0.365) + (RAD["zp"],)
_wn = math.sqrt(0.10 ** 2 + 0.975 ** 2 + 0.21 ** 2)          # plain math: NOTES are read outside Blender too
RAD["whip_dir"] = (0.10 / _wn, 0.975 / _wn, -0.21 / _wn)
RAD["knuckle"] = (RAD["ant"][0], RAD["top"] + 0.015, RAD["ant"][1])
RAD["whip_tip"] = tuple(k + d * RAD["whip_len"] for k, d in zip(RAD["knuckle"], RAD["whip_dir"]))

NOTES["radio"] = dict(
    title="VHF base-station radio: backlit channel dial, cradled handset on a coiled cord, whip antenna (Chapter 5)",
    origin="desk contact under the middle of the cabinet (y = 0 at the rubber feet), +Z = front panel",
    pivot="Root at the cabinet's base centre; node 'DialGlow' sits on the dial window centre on the faceplate.",
    max_kb=2400,
    view=dict(lift=0.75, plinth=(1.0, 0.7), studio=(30, 24), beam=(-22, 0.72, 1.22), aim=(0.0, 0.09, 0.05),
              detail=dict(beam=(10, 0.46, 0.90), aim=(0.0, 0.088, 0.13), lens=36)),
    nodes={
        "DialGlow": "The backlit amber channel dial card, the red pointer parked on channel 9 (EVAC) and the red TX "
                    "lamp lens. Static. Its material carries an emission map (glTF emissiveTexture): drive the "
                    "emission energy from code (0 = set dead, 1 = lit, flicker on transmit).",
    },
    anchors={
        "dial_glow_pivot": [round(c, 4) for c in RAD["dial"]],
        "dial_window_size": [0.1955, 0.0444],
        "tx_lamp": [round(c, 4) for c in _rad_uv(0.685, 0.74)] + [round(RAD["zp"] + 0.005, 4)],
        "mic_jack": [round(c, 4) for c in _rad_uv(0.585, 0.50)] + [round(RAD["zp"], 4)],
        "channel_knob": [round(c, 4) for c in _rad_uv(0.86, 0.50)] + [round(RAD["zp"] + 0.021, 4)],
        "handset": [0.095, 0.190, 0.045],
        "speaker_louvres": [-0.110, round(RAD["top"] + 0.003, 4), -0.070],
        "whip_tip": [round(c, 4) for c in RAD["whip_tip"]],
        "interact": [0.0, 0.10, 0.20],
    },
    placement=[
        "Drop-in for chapter_05 _radio() (placeholder box 0.44 x 0.26 x 0.24): armoury desk (4.8, 0.86, 55.7) and "
        "gatehouse (12.85, 0.80, -3.1); fallbacks CO office (11.65, 0.78, 44.8) and the LZ (-0.17, 0.72, -44.0).",
        "Put the radio's AudioStreamPlayer3D at speaker_louvres; pulse DialGlow emission with the static bursts.",
    ],
    collider_hint=dict(center=[0.0, round(RAD["yc"], 4), -0.004], size=[0.40, round(RAD["top"], 4), 0.30],
                       note="Cabinet only; the handset rises to y 0.20 and the whip to y 0.56 (no collision needed)."),
)


def build_radio():
    W, H, ZB, ZF, ZP = RAD["w"], RAD["h"], RAD["zb"], RAD["zf"], RAD["zp"]
    YC, TOP, FW, FH = RAD["yc"], RAD["top"], RAD["fp_w"], RAD["fp_h"]
    DEP = ZF - ZB
    FX_, FZ_, UP = (1, 0, 0), (0, 0, 1), (0, 1, 0)
    P = GlowProp("prop_campaign_radio", ["chassis", "front", "dial"], edge_r=0.0018, ao_dist=0.10, cav_dist=0.008,
                 voxel=0.004, streak_len=0.05, dust=0.40, seed=127, normal_strength=2.6, max_mb=2.4, detail=3.0,
                 streak=0.4, glow=["dial"])
    GUN = [0.150, 0.158, 0.165]
    BLACK = [0.030, 0.029, 0.028]
    bright, knobs = [], []

    # ---- cabinet: wrinkle-painted wrap-round cover, feet, pressed louvres, finned heat sink, rear sockets
    cov = P.part(PAINT, col=GUN, wear=1.2, rust=0.5, gloss=0.46, sharp=40)
    cov.rrloft(W, H, 0.007, [(0.0015, 0.0), (0.0, 0.0015), (0.0, DEP - 0.0015), (0.0015, DEP)], n=3,
               m=T(0, YC, ZB) @ R('X', 90))
    feet = P.part(RUBBER, col=[0.50, 0.50, 0.50], sharp=40)
    for fx in (-1, 1):
        for fz in (-0.105, 0.095):
            feet.lathe([(0.0, 0.0), (0.011, 0.0), (0.012, 0.0015), (0.012, RAD["feet"] + 0.0006),
                        (0.0, RAD["feet"] + 0.0006)], segs=14, m=T(fx * 0.165, 0, fz))
    lv = P.part(PAINT, col=GUN, wear=1.4, rust=0.5, gloss=0.46, sharp=40)
    for i in range(9):
        lv.box(0.120, 0.0016, 0.0060, m=T(-0.110, TOP + 0.0012, -0.112 + 0.0105 * i) @ R('X', 18), bevel=0.0004)
    hs = P.part(PAINT, col=[0.028, 0.028, 0.030], wear=0.8, rust=0.6, gloss=0.55, sharp=40)
    hs.box(0.262, 0.104, 0.004, m=T(0, YC, ZB - 0.0019), bevel=0.0008)
    for k in range(14):
        hs.box(0.0028, 0.098, 0.017, m=T(-0.1235 + 0.019 * k, YC, ZB - 0.0120), bevel=0.0006)
    rear = P.part(PLASTIC, col=BLACK, rough=0.45, sharp=40)
    rear.box(0.026, 0.016, 0.008, m=T(-0.168, 0.050, ZB - 0.0035), bevel=0.0012)
    holes = P.part(SOOT, sharp=40)
    for hx in (-0.174, -0.162):
        disc(holes, (hx, 0.050, ZB - 0.0074), (0, 0, -1), 0.0, 0.0028, 0.0003, segs=12, ch=0.0001)
    gs = P.part(BRASS, col=[1.0, 0.95, 0.85], sharp=40)
    gs.lathe([(0.0, 0.0), (0.0040, 0.0), (0.0040, 0.0040), (0.0025, 0.0040), (0.0025, 0.0120), (0.0, 0.0120)], segs=12,
             m=orient((-0.168, 0.108, ZB + 0.0002), (0, 0, -1)))
    nut(gs, (-0.168, 0.108, ZB - 0.0036), (0, 0, -1), r=0.0045, h=0.0032, spin=0.3)
    gs.box(0.016, 0.004, 0.003, m=T(-0.168, 0.108, ZB - 0.0082) @ R('Z', 12), bevel=0.0008)
    scw = P.part(STEEL, col=[0.85, 0.85, 0.82], rust=0.6, sharp=45)
    for sx in (-1, 1):
        for z in (-0.095, 0.085):
            scw.rivet((sx * W / 2, YC, z), (sx, 0, 0), r=0.0045, h=0.0018, segs=10, sink=0.0003)
    plate(P, "w2_plate_radio", 0.084, 0.030, frame((W / 2, 0.090, -0.035), FX_), kind="enamel", rivets=True,
          uvscale=2.4, r=0.002)
    # call-sign card taped to the top
    CM = _flat(-0.108, TOP, 0.068, 6)
    plate(P, "w2_card_radio", 0.090, 0.060, CM, kind="paper", rivets=False, uvscale=2.4, r=0.002)
    tp = P.part(PLASTIC, col=[0.74, 0.66, 0.48], rough=0.80, sharp=60)
    xdir = tuple((CM.to_3x3() @ V(1, 0, 0)).normalized())
    for sx in (-1, 1):
        band(tp, [CM @ V(sx * 0.030, 0.021, 0.00275), CM @ V(sx * 0.030, 0.0295, 0.00275),
                  CM @ V(sx * 0.030, 0.0315, 0.00035), CM @ V(sx * 0.030, 0.040, 0.00035)], 0.013, 0.0007, up=xdir)
    # whip antenna: chrome base, ball knuckle, four-section telescopic whip (extended, leaning back)
    ant = P.part(STEEL, col=[1.10, 1.10, 1.08], rust=0.2, sharp=35)
    bright.append(ant.index)
    AX, AZ = RAD["ant"]
    ant.lathe([(0.0, 0.0), (0.0145, 0.0), (0.0145, 0.0035), (0.0110, 0.0060), (0.0068, 0.0075), (0.0068, 0.0110),
               (0.0, 0.0115)], segs=20, m=T(AX, TOP - 0.0003, AZ))
    kn = RAD["knuckle"]
    ant.lathe([(0.0085 * math.cos(math.radians(-90 + 180 * k / 8)), 0.0085 * math.sin(math.radians(-90 + 180 * k / 8)))
               for k in range(9)], segs=16, m=T(*kn))
    ant.lathe([(0.0, 0.0), (0.0042, 0.0), (0.0042, 0.110), (0.0052, 0.111), (0.0052, 0.118), (0.0034, 0.119),
               (0.0034, 0.212), (0.0042, 0.213), (0.0042, 0.219), (0.0026, 0.220), (0.0026, 0.311), (0.0033, 0.312),
               (0.0033, 0.318), (0.0019, 0.319), (0.0019, 0.404), (0.0031, 0.405), (0.0040, 0.408), (0.0031, 0.411),
               (0.0, 0.412)], segs=10, m=orient(kn, RAD["whip_dir"]))

    # ======== front panel (atlas "front"): brushed aluminium faceplate, corner screws, rack handles
    fp = P.part(STEEL, atlas=1, col=[1.0, 1.0, 1.0], rust=0.0, sharp=40)
    fp.box(FW, FH, 0.0042, m=T(0, YC, ZF + 0.0019), bevel=0.0009)
    fs = P.part(STEEL, atlas=1, col=[0.80, 0.80, 0.78], rust=0.5, sharp=45)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fs.rivet((sx * (FW / 2 - 0.007), YC + sy * (FH / 2 - 0.0065), ZP), FZ_, r=0.0032, h=0.0014, segs=10,
                     sink=0.0003)
    hd = P.part(STEEL, atlas=1, col=[1.10, 1.10, 1.08], rust=0.2, sharp=35)
    bright.append(hd.index)
    for hx in (-0.1925, 0.1925):
        for y in (0.032, 0.119):
            hd.lathe([(0.0, 0.0), (0.0058, 0.0), (0.0058, 0.006), (0.0045, 0.0085), (0.0, 0.0085)], segs=14,
                     m=orient((hx, y, ZF - 0.0002), FZ_))
        hd.tube(round_path([(hx, 0.032, ZF + 0.004), (hx, 0.032, ZF + 0.027), (hx, 0.119, ZF + 0.027),
                            (hx, 0.119, ZF + 0.004)], 0.011, n=5), 0.0042, segs=10, caps=True)

    # ======== dial window (node "DialGlow", atlas "dial"), pointer, TX lamp, toggle, mic jack, knobs
    xd, yd = _rad_uv(0.295, 0.365)
    DWW, DWH = 0.1955, 0.0444
    bz = P.part(PLASTIC, atlas=2, col=BLACK, rough=0.35, sharp=40)
    bz.rrloft(DWW + 0.008, DWH + 0.008, 0.003, [(0.0, -0.0002), (0.0, 0.0030), (0.0010, 0.0038), (0.0036, 0.0038),
                                                (0.0040, 0.0032), (0.0040, 0.0012)], n=2, caps=(False, False),
              m=T(xd, yd, ZP) @ R('X', 90))
    P.node("DialGlow", T(xd, yd, ZP))
    card = plate(P, "w2_dial_radio", DWW - 0.0004, DWH - 0.0004, frame((xd, yd, ZP), FZ_), kind="dial", atlas=2,
                 node="DialGlow", rivets=False, uvscale=1.0, r=0.0012)
    ptr = P.part(LAMP, atlas=2, node="DialGlow", col=[0.75, 0.06, 0.04], sharp=60)
    ptr.box(0.0011, DWH - 0.008, 0.0010, m=T(xd + 0.425 * (DWW - 0.0004), yd + 0.0015, ZP + 0.0028))
    xt_, yt_ = _rad_uv(0.685, 0.74)
    lb = P.part(STEEL, atlas=2, col=[1.10, 1.10, 1.08], rust=0.2, sharp=40)
    bright.append(lb.index)
    lb.lathe([(0.0, -0.0002), (0.0058, -0.0002), (0.0058, 0.0020), (0.0046, 0.0032), (0.0040, 0.0032), (0.0040, 0.0010),
              (0.0, 0.0010)], segs=16, m=orient((xt_, yt_, ZP), FZ_))
    led = P.part(LAMP, atlas=2, node="DialGlow", col=[0.80, 0.06, 0.04], sharp=60)
    led.lathe([(0.0, 0.0008), (0.0040, 0.0008), (0.0040, 0.0030), (0.0030, 0.0046), (0.0, 0.0052)], segs=16,
              m=orient((xt_, yt_, ZP), FZ_))
    xs_, ys_ = _rad_uv(0.585, 0.74)
    tg = P.part(STEEL, atlas=2, col=[1.05, 1.05, 1.02], rust=0.3, sharp=40)
    bright.append(tg.index)
    nut(tg, (xs_, ys_, ZP), FZ_, r=0.0065, h=0.0026, spin=0.2)
    tg.lathe([(0.0, 0.0), (0.0042, 0.0), (0.0042, 0.006), (0.0, 0.006)], segs=12, m=orient((xs_, ys_, ZP + 0.002), FZ_))
    tg.lathe([(0.0, 0.0), (0.0017, 0.0), (0.0024, 0.0150), (0.0021, 0.0165), (0.0, 0.0168)], segs=10,
             m=orient((xs_, ys_, ZP + 0.0072), (0, 0.42, 0.91)))
    xm, ym = _rad_uv(0.585, 0.50)
    jk = P.part(STEEL, atlas=2, col=[1.05, 1.05, 1.02], rust=0.3, sharp=40)
    bright.append(jk.index)
    jk.lathe([(0.0, -0.0002), (0.0092, -0.0002), (0.0092, 0.0020), (0.0078, 0.0026), (0.0078, 0.0070), (0.0070, 0.0074),
              (0.0, 0.0074)], segs=18, m=orient((xm, ym, ZP), FZ_))
    plug = P.part(PLASTIC, atlas=2, col=BLACK, rough=0.40, sharp=40)
    plug.lathe([(0.0, 0.0), (0.0074, 0.0), (0.0076, 0.0015), (0.0076, 0.0140), (0.0060, 0.0165), (0.0048, 0.0175),
                (0.0048, 0.0245), (0.0035, 0.0262), (0.0, 0.0264)], segs=16, m=orient((xm, ym, ZP + 0.007), FZ_))

    def knob(u, v, r, h, fluted, ang):
        x, y = _rad_uv(u, v)
        kb = P.part(PLASTIC, atlas=2, col=BLACK, rough=0.36, sharp=40)
        kb.lathe([(0.0, -0.0002), (r + 0.0025, -0.0002), (r + 0.0025, 0.0022), (r + 0.0010, 0.0034), (r, 0.0036),
                  (0.0, 0.0036)], segs=28, m=orient((x, y, ZP), FZ_))
        if fluted:
            kb.extrude(gear_poly(18, r, r - 0.0016, w_tip=0.50), h - 0.0056, m=T(x, y, ZP + 0.0036 + (h - 0.0056) / 2),
                       bevel=0.0003)
            kb.lathe([(0.0, h - 0.0022), (r - 0.0004, h - 0.0022), (r - 0.0004, h - 0.0012), (r - 0.0016, h),
                      (0.0, h)], segs=28, m=orient((x, y, ZP), FZ_))
        else:
            kb.lathe([(0.0, 0.0034), (r, 0.0034), (r, h - 0.002), (r - 0.0012, h), (0.0, h)], segs=28,
                     m=orient((x, y, ZP), FZ_))
        cp = P.part(STEEL, atlas=2, col=[1.10, 1.10, 1.08], rust=0.1, sharp=40)
        bright.append(cp.index)
        cp.lathe([(0.0, h - 0.0003), (0.62 * r, h - 0.0003), (0.62 * r, h + 0.0006), (0.58 * r, h + 0.0009),
                  (0.0, h + 0.0009)], segs=22, m=orient((x, y, ZP), FZ_))
        knobs.append((kb.index, x, y, r, math.radians(ang), h))
    knob(0.105, 0.70, 0.0105, 0.017, False, -40)
    knob(0.300, 0.70, 0.0105, 0.017, False, 25)
    knob(0.86, 0.50, 0.0185, 0.021, True, 118)

    # ======== handset in its cradle on the top, coiled cord from the MIC jack (atlas "dial")
    HZ = 0.045
    cr = P.part(PLASTIC, atlas=2, col=BLACK, rough=0.42, sharp=40)
    cr.rrloft(0.168, 0.052, 0.010, [(0.0, -0.0003), (0.0, 0.0080), (0.0025, 0.0105)], n=3, caps=(False, True),
              m=T(0.095, TOP, HZ))
    for x in (0.040, 0.150):
        cr.lathe([(0.0, 0.0), (0.0200, 0.0), (0.0200, 0.0060), (0.0170, 0.0125), (0.0, 0.0125)], segs=24,
                 m=T(x, TOP + 0.0100, HZ))
    pl_ = P.part(STEEL, atlas=2, col=[1.05, 1.05, 1.02], rust=0.3, sharp=40)
    bright.append(pl_.index)
    pl_.lathe([(0.0, 0.0), (0.005, 0.0), (0.005, 0.008), (0.0035, 0.0095), (0.0, 0.0095)], segs=12,
              m=T(0.095, TOP + 0.010, HZ))
    YH = TOP + 0.0221
    hs_ = P.part(PLASTIC, atlas=2, col=[0.026, 0.025, 0.024], rough=0.30, sharp=40)
    for x in (0.040, 0.150):
        hs_.lathe([(0.0, 0.0), (0.0240, 0.0), (0.0272, 0.004), (0.0275, 0.020), (0.0225, 0.030), (0.0, 0.030)], segs=28,
                  m=T(x, YH, HZ))
    hs_.tube([V(0.040, YH + 0.012, HZ), V(0.042, YH + 0.026, HZ), V(0.060, YH + 0.040, HZ), V(0.095, YH + 0.046, HZ),
              V(0.130, YH + 0.040, HZ), V(0.148, YH + 0.026, HZ), V(0.150, YH + 0.012, HZ)], 0.013, segs=14,
             scales=[1.25, 1.25, 1.0, 0.92, 1.0, 1.25, 1.25], caps=True)
    # the coil climbs away to the right of the plug before it goes over the top edge, so from a 3/4 view it never
    # hangs across the dial's channel-9 end (and its shadow never uncovers the bare amber backlight there)
    cord = P.part(RUBBER, atlas=2, col=[0.30, 0.30, 0.30], sharp=60)
    path = [V(xm, ym, ZP + 0.031), V(xm + 0.002, ym + 0.002, ZP + 0.037), V(xm + 0.010, ym + 0.014, ZP + 0.040),
            V(xm + 0.022, ym + 0.032, ZP + 0.036), V(xm + 0.030, ym + 0.050, ZP + 0.026),
            V(xm + 0.032, TOP + 0.010, ZP + 0.010), V(xm + 0.030, TOP + 0.018, ZP - 0.016),
            V(xm + 0.020, TOP + 0.024, ZP - 0.038), V(0.040, YH + 0.008, HZ + 0.0255)]
    coil(cord, path, 0.0050, 0.0016, turns=34, per_turn=10, sides=6)

    def hook(tx, a):
        tx.gnd = np.zeros_like(tx.gnd)          # desk-top prop
        n1 = tx.fbm(5.0, 3, 1271)
        tx.F["rust"] = ((n1 - 0.5) * 0.20 - 0.12).astype(np.float32)
        tx.F["dirt"] = (ss(0.55, 0.85, n1) * 0.25).astype(np.float32)
    P.hook = hook

    def post_fn(tx, a, alb, rough, metal, hgt):
        brighten(tx, alb, rough, metal, bright, [0.70, 0.70, 0.71], 0.24, 0.78)
        # wrinkle finish on the cover and the louvre lips
        m = np.isin(tx.part, [cov.index, lv.index])
        if m.any():
            wr = K.fbm(tx.P[m] * 1400.0, 3, 1272)
            hgt[m] += ((wr - 0.5) * 0.00012).astype(np.float32)
            rough[m] = np.clip(rough[m] + (wr - 0.5) * 0.16 + 0.06, 0.05, 1.0)
        # dark slots under the raised back edge of every louvre lip
        m = (tx.part == cov.index) & (tx.N[:, 1] > 0.9) & (np.abs(tx.P[:, 0] + 0.110) < 0.0595)
        if m.any():
            zz = tx.P[m, 2]
            slot = np.zeros(int(m.sum()), np.float32)
            for i in range(9):
                slot = np.maximum(slot, ss(0.0012, 0.0006, np.abs(zz - (-0.112 + 0.0105 * i - 0.0036))))
            mm = np.where(m)[0]
            alb[mm] = mix(alb[mm], np.tile(C(0.012, 0.012, 0.013), (len(mm), 1)), slot)
            rough[mm] = mix(rough[mm], 0.9, slot)
            hgt[mm] -= (slot * 0.0005).astype(np.float32)
        # brushed aluminium faceplate (front face), black printed legends from w2_face_radio
        m = tx.part == fp.index
        fp_wear = None
        if m.any():
            Pm = tx.P[m]
            x_, y_ = Pm[:, 0], Pm[:, 1]
            brush = K.fbm(Pm * np.array([35.0, 2400.0, 2400.0]), 2, 1273)
            gr = np.clip(tx.ao[m] * 0.8 + tx.cav[m] * 0.8 + ss(0.55, 0.85, K.fbm(Pm * 40.0, 3, 1274)) * 0.35, 0, 1)
            base_ = np.tile(C(0.60, 0.61, 0.62), (len(Pm), 1)) * (0.86 + 0.22 * brush[:, None])
            base_ = mix(base_, base_ * C(0.45, 0.42, 0.38), gr * 0.7)
            mm = np.where(m)[0]
            fr_ = tx.N[m, 2] > 0.5
            alb[mm] = np.where(fr_[:, None], base_, alb[mm])
            rough[mm] = np.where(fr_, 0.30 + 0.12 * brush + gr * 0.3, rough[mm])
            metal[mm] = np.where(fr_, 0.92 * (1 - gr * 0.4), metal[mm])
            # A flat rolled sheet: no worn-steel tile relief. What it does carry, at a scale the 1024 atlas resolves:
            # the brushing grooves (long along x; the slow third coordinate stops the 32-cell lattice repeating
            # down the plate), hairline scratches from years of wiping plus knocks round the knobs, white oxide
            # pits where the cellar damp sat along the bottom edge, and a few shallow dings.
            grain = K.fbm(np.stack([x_ * 9.0, y_ * 650.0, y_ * 23.0 + x_ * 1.7], 1), 2, 1276)
            y0f, y1f = YC - FH / 2, YC + FH / 2
            rng = np.random.default_rng(1278)
            gapn = K.fbm(Pm * 70.0, 2, 1281)
            scr = np.zeros(len(Pm), np.float32)
            knob_xy = [_rad_uv(0.105, 0.70), _rad_uv(0.300, 0.70), _rad_uv(0.86, 0.50)]
            for i in range(36):
                if i < 24:                                  # wiping marks, mostly along the grain
                    cx, cy = rng.uniform(-0.176, 0.176), rng.uniform(y0f + 0.005, y1f - 0.005)
                    ang, ln = rng.normal(0.0, 5.0), rng.uniform(0.018, 0.085)
                else:                                       # knocks round the knob skirts, any angle
                    kx, ky = knob_xy[i % 3]
                    a_ = rng.uniform(0.0, 2.0 * PI)
                    rr_ = rng.uniform(0.025, 0.040)
                    cx, cy = kx + rr_ * math.cos(a_), ky + rr_ * math.sin(a_)
                    ang, ln = rng.uniform(-70.0, 70.0), rng.uniform(0.006, 0.020)
                w = rng.uniform(0.00032, 0.00058)
                ux, uy = math.cos(math.radians(ang)), math.sin(math.radians(ang))
                bb = np.where((np.abs(x_ - cx) < ln * 0.5 * abs(ux) + 0.002) &
                              (np.abs(y_ - cy) < ln * 0.5 * abs(uy) + 0.002))[0]
                if not len(bb):
                    continue
                rx, ry = x_[bb] - cx, y_[bb] - cy
                s = rx * ux + ry * uy
                d = np.abs(ry * ux - rx * uy)
                taper = ss(ln * 0.5, ln * 0.5 - min(0.008, ln * 0.4), np.abs(s))
                gap = ss(0.34 + 0.03 * (i % 3), 0.48, gapn[bb])
                line = (ss(w, w * 0.35, d) * taper * gap * rng.uniform(0.55, 1.0)).astype(np.float32)
                scr[bb] = np.maximum(scr[bb], line)
            # the damp collects along the bottom edge and round the corner screws (dissimilar metals); elsewhere only
            # the odd small patch - a uniform sprinkle reads as noise under a torch
            screws = np.zeros(len(Pm), np.float32)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    dsc = np.hypot(x_ - sx * (FW / 2 - 0.007), y_ - (YC + sy * (FH / 2 - 0.0065)))
                    screws = np.maximum(screws, ss(0.015, 0.005, dsc).astype(np.float32))
            damp = np.clip(ss(y0f + 0.026, y0f + 0.002, y_) * 0.9 + screws * 0.8 +
                           ss(0.68, 0.86, K.fbm(Pm * 45.0, 3, 1283)) * 0.30, 0, 1)
            pit = ss(0.68, 0.76, K.fbm(Pm * 800.0, 2, 1282)) * damp
            ding = np.zeros(len(Pm), np.float32)
            for dx, dy, dr, dd in ((-0.171, 0.022, 0.0055, 0.00011), (0.058, 0.016, 0.0040, 0.00008),
                                   (0.176, 0.128, 0.0045, 0.00009), (-0.020, 0.131, 0.0035, 0.00007)):
                q = np.clip(1.0 - ((x_ - dx) ** 2 + (y_ - dy) ** 2) / (dr * dr), 0.0, 1.0)
                ding = np.maximum(ding, (q * q * dd / 0.00011).astype(np.float32))
            h_fp = (grain - 0.5) * 0.00012 - scr * 0.000035 - pit * 0.000030 - ding * 0.00011
            hgt[mm] = np.where(fr_, h_fp, hgt[mm] * 0.2).astype(np.float32)
            # pits: chalky white aluminium oxide, matte; the damp zones around them have lost their sheen
            pw = np.where(fr_, pit, 0.0).astype(np.float32)
            alb[mm] = mix(alb[mm], np.tile(C(0.64, 0.64, 0.62), (len(mm), 1)), pw * 0.65)
            rough[mm] = np.where(fr_, np.clip(rough[mm] + damp * 0.12, 0.0, 1.0), rough[mm])
            rough[mm] = mix(rough[mm], 0.86, pw)
            metal[mm] = mix(metal[mm], 0.30, pw)
            fp_wear = (mm[fr_], scr[fr_])
        mb = np.isin(tx.part, bright)          # chrome / turned aluminium: smooth, not pitted
        hgt[mb] *= 0.12
        u, v, mp = project(tx, frame((0.0, YC, ZP), FZ_), FW, FH, parts=[fp.index], depth=0.003)
        if mp.any():
            ink = lum(Tex.get("w2_face_radio").sample(u[mp], v[mp], 0, clamp=True))
            ink = ink * (1.0 - 0.35 * ss(0.55, 0.80, K.fbm(tx.P[mp] * 260.0, 2, 1275)))
            alb[mp] = mix(alb[mp], np.tile(C(0.030, 0.030, 0.034), (int(mp.sum()), 1)), ink)
            metal[mp] = metal[mp] * (1 - ink)
            rough[mp] = mix(rough[mp], 0.55, ink)
            hgt[mp] += (ink * 0.000016).astype(np.float32)          # screen-printed legends stand slightly proud
        if fp_wear is not None:
            # the scratches cut through the brushing and the printed legends to fresh, brighter metal
            iw, sw = fp_wear
            sel = sw > 0.02
            iw, sw = iw[sel], sw[sel]
            alb[iw] = mix(alb[iw], np.tile(C(0.76, 0.77, 0.78), (len(iw), 1)), sw * 0.85)
            rough[iw] = mix(rough[iw], 0.20, sw * 0.75)
            metal[iw] = mix(metal[iw], 0.95, sw)
        # white-filled pointer lines on the knob tops
        for idx, x, y, r, ang, h in knobs:
            m = (tx.part == idx) & (tx.N[:, 2] > 0.8) & (tx.P[:, 2] > ZP + h - 0.0012)
            if not m.any():
                continue
            dx, dy = tx.P[m, 0] - x, tx.P[m, 1] - y
            along = dx * math.cos(ang) + dy * math.sin(ang)
            across = -dx * math.sin(ang) + dy * math.cos(ang)
            line = ss(0.00075, 0.0004, np.abs(across)) * ss(0.55 * r, 0.62 * r, along) * ss(0.97 * r, 0.92 * r, along)
            mm = np.where(m)[0]
            alb[mm] = mix(alb[mm], np.tile(C(0.85, 0.84, 0.78), (len(mm), 1)), line)
            rough[mm] = mix(rough[mm], 0.60, line)
        # emission (dial atlas): the backlit amber dial card, the red pointer and the TX lens
        if P.atlases[a] == "dial":
            em = np.zeros((len(tx.part), 3), np.float32)
            m = (tx.part == card.index) & (tx.N[:, 2] > 0.5)
            em[m] = alb[m] * C(1.0, 0.64, 0.28) * 1.25
            m = np.isin(tx.part, [ptr.index, led.index])
            em[m] = C(0.95, 0.10, 0.05)
            P.glow_texels = np.clip(em, 0, 1)
        return alb, rough, metal, hgt
    P.opts["post"] = post_fn
    return P


# =====================================================================================================================
# 7. Air-cooled diesel generator in an olive-drab roll cage (new: prop_campaign_generator.glb)
# =====================================================================================================================
GEN.update(lx=0.39, lz=0.255, yb=0.0465, yt=0.6035, rc=0.060, axis_y=0.235, pulley=(-0.332, 0.235, 0.0),
           beacon=(0.30, 0.650, -0.13), stack=(-0.275, 0.650, -0.19), panel=(0.06, 0.36, 0.20, 0.44, 0.17, 0.235),
           tank=(-0.010, 0.350, 0.4575, 0.587))
_do = (0.0, math.cos(math.radians(35)), math.sin(math.radians(35)))      # recoil-rope outlet direction
GEN["grip"] = (-0.384, GEN["axis_y"] + _do[1] * 0.084, _do[2] * 0.084)

NOTES["generator"] = dict(
    title="Air-cooled single-cylinder diesel generator in an olive-drab roll cage (Chapter 4 generator room)",
    origin="floor under the middle of the frame (y = 0 at the skids), +Z = control-panel side",
    pivot="Root at the frame's floor centre; 'Pulley' on the crankshaft axis at the flywheel, 'Beacon' on the "
          "rotating amber beacon's base centre.",
    max_kb=2600,
    view=dict(studio=(-36, 20), beam=(26, 1.55, 1.30), aim=(0.05, 0.36, 0.08),
              detail=dict(beam=(14, 0.60, 0.50), aim=(0.21, 0.32, 0.24), lens=36)),
    nodes={
        "Pulley": "Cast flywheel with its fan vanes and the V-groove rope-start rim, behind the wire guard. Pivot "
                  "(-0.332, 0.235, 0); spin about local +X (25-30 rev/s running, 4-6 rev/s reads better on camera; "
                  "a quick back-spin when the recoil grip is pulled).",
        "Beacon": "Amber beacon dome. Pivot (0.30, 0.65, -0.13); spin about local +Y at ~1.5 rev/s while running. "
                  "Its emission map is bright on the +Z side at rest, so spinning it sweeps the light; set the "
                  "emission energy to 0 when the generator is off.",
    },
    anchors={
        "pulley_pivot": list(GEN["pulley"]), "pulley_axis": [1.0, 0.0, 0.0],
        "beacon_pivot": list(GEN["beacon"]), "beacon_axis": [0.0, 1.0, 0.0],
        "beacon_light": [0.30, 0.70, -0.13],
        "exhaust_mouth": [-0.275, 0.655, -0.19],
        "panel_face": [0.21, 0.32, 0.235],
        "stop_button": [0.305, 0.385, 0.256],
        "voltmeter": [0.125, 0.385, 0.246],
        "hour_meter": [0.215, 0.385, 0.246],
        "outlets": [[0.105, 0.29, 0.246], [0.180, 0.29, 0.246]],
        "breaker": [0.265, 0.29, 0.251],
        "pull_start_grip": [round(c, 4) for c in GEN["grip"]],
        "fuel_cap": [0.20, 0.6175, -0.06],
        "engine_audio": [-0.17, 0.35, 0.0],
    },
    placement=[
        "Ch4 c4_generator_room (x 10.0-24.6, z -18.1 to -1.7) next to cp_c4_gen (11.8, 0.05, -4.8), e.g. "
        "(13.0, 0.0, -6.2) with rotation.y = PI so the panel faces the door; keep the large diesel_generator_aaa "
        "sets at z -11.0 as the plant's main units. Also fits the Ch5 LZ as a portable set.",
        "Spin 'Pulley' and 'Beacon' and raise the beacon emission when the generator objective completes; put the "
        "engine loop at engine_audio and a puff of exhaust at exhaust_mouth.",
    ],
    collider_hint=dict(center=[0.0, 0.31, 0.0], size=[0.82, 0.62, 0.56],
                       note="The roll cage's envelope; the beacon and the exhaust stack rise to y 0.74 / 0.65."),
)


def build_generator():
    LX, LZ, YB, YT, RC, TR = GEN["lx"], GEN["lz"], GEN["yb"], GEN["yt"], GEN["rc"], GEN["tube_r"]
    AY = GEN["axis_y"]
    BX, BY, BZ = GEN["beacon"]
    TX0, TX1, TY0, TY1 = GEN["tank"]
    PF = GEN["panel"][5]
    FX_, FZ_, UP = (1, 0, 0), (0, 0, 1), (0, 1, 0)
    P = GlowProp("prop_campaign_generator", ["frame", "engine", "panel"], edge_r=0.004, ao_dist=0.25, cav_dist=0.014,
                 voxel=0.006, streak_len=0.15, dust=0.35, seed=131, normal_strength=3.0, max_mb=2.9, detail=1.8,
                 streak=0.6, glow=["panel"])
    OD = [0.205, 0.220, 0.135]
    OD2 = [0.180, 0.192, 0.118]
    BLACK = [0.035, 0.034, 0.032]
    bright, outlets = [], []

    # ---- roll cage: two bent-tube loops, cross rails, lifting eye; skids, base rails, rubber mounts
    cg = P.part(PAINT, col=OD, wear=1.6, rust=0.85, gloss=0.38, sharp=40)
    for z in (-LZ, LZ):
        pts = []
        for cx, cy, a0 in ((LX - RC, YT - RC, 0), (-LX + RC, YT - RC, 90), (-LX + RC, YB + RC, 180),
                           (LX - RC, YB + RC, 270)):
            pts += arc_pts((cx, cy, z), RC, a0, a0 + 90, 6, 'xy')
        cg.tube(pts, TR, segs=14, closed=True, up=FZ_)
    for x in (-0.33, 0.0, 0.30):
        cg.tube([V(x, YT, -LZ), V(x, YT, LZ)], TR, segs=14, caps=True)
    for x in (-0.33, 0.33):
        cg.tube([V(x, YB, -LZ), V(x, YB, LZ)], TR, segs=14, caps=True)
    bolts = P.part(STEEL, col=[0.90, 0.90, 0.86], rust=1.2, sharp=45)
    bolts.box(0.016, 0.010, 0.056, m=T(0, YT + TR + 0.002, 0), bevel=0.002)
    bolts.ring((0.0, YT + TR + 0.022, 0.0), FX_, 0.022, 0.0062, segs=24, tsegs=8)
    sk = P.part(PAINT, col=OD2, wear=1.5, rust=0.95, gloss=0.36, sharp=40)
    for z in (-LZ, LZ):
        sk.extrude([(-0.405, 0.012), (-0.375, 0.0), (0.375, 0.0), (0.405, 0.012), (0.405, 0.032), (-0.405, 0.032)],
                   0.050, m=T(0, 0, z), bevel=0.002)
    MZ = 0.138                                     # rubber mounts / base rails / engine and alternator feet
    for z in (-MZ, MZ):
        sk.box(0.720, 0.030, 0.040, m=T(0, 0.077, z), bevel=0.003)
    MY, FTY = 0.092, 0.1085
    mt = P.part(RUBBER, col=[0.45, 0.45, 0.45], sharp=40)
    for x in (-0.25, -0.08, 0.02, 0.22):
        for z in (-MZ, MZ):
            mt.lathe([(0.0, -0.0005), (0.019, -0.0005), (0.019, 0.004), (0.0165, 0.008), (0.019, 0.012),
                      (0.019, 0.0165), (0.0, 0.0165)], segs=16, m=T(x, MY, z))

    # ======== engine (atlas "engine"): crankcase, finned barrel and head, injection, exhaust, air cleaner
    cc = P.part(IRON, atlas=1, col=[0.95, 0.95, 0.92], rust=0.9, sharp=40)
    cc.rrloft(0.275, 0.24, 0.025, [(0.010, 0.0), (0.0, 0.010), (0.0, 0.210), (0.010, 0.220)], n=3,
              m=T(-0.1725, 0.115, 0))
    eb = P.part(STEEL, atlas=1, col=[0.85, 0.85, 0.82], rust=1.2, sharp=45)
    for x in (-0.25, -0.08):
        for z in (-0.130, 0.130):
            cc.box(0.050, 0.0125, 0.044, m=T(x, FTY + 0.006, z), bevel=0.002)
            nut(eb, (x, FTY + 0.0122, z + math.copysign(0.010, z)), UP, r=0.0080, h=0.007, spin=x * 9 + z)
    cc.lathe([(0.0, 0.0), (0.0605, 0.0), (0.0605, 0.010), (0.050, 0.020), (0.0, 0.020)], segs=28,
             m=orient((-0.306, AY, 0), (-1, 0, 0)))
    cc.lathe([(0.0, 0.0), (0.018, 0.0), (0.018, 0.024), (0.0, 0.024)], segs=14, m=orient((-0.306, AY, 0), (-1, 0, 0)))
    cc.rrloft(0.110, 0.080, 0.010, [(0.0, -0.0005), (0.0, 0.004), (0.0015, 0.0055)], n=2, caps=(False, True),
              m=T(-0.185, 0.215, 0.12) @ R('X', 90))
    for x in (-0.230, -0.185, -0.140):
        for y in (0.185, 0.245):
            eb.hexbolt((x, y, 0.1255), FZ_, r=0.0045, h=0.004, spin=x * 20 + y, washer=False)
    of = P.part(PLASTIC, atlas=1, col=[0.70, 0.52, 0.08], rough=0.45, sharp=40)
    of.lathe([(0.0, 0.0), (0.012, 0.0), (0.012, 0.010), (0.016, 0.012), (0.016, 0.022), (0.012, 0.025), (0.0, 0.026)],
             segs=16, m=T(-0.065, 0.334, 0.075))
    of.box(0.040, 0.008, 0.006, m=T(-0.065, 0.3555, 0.075), bevel=0.002)
    CXc = -0.175
    cyl = P.part(IRON, atlas=1, col=[0.90, 0.90, 0.88], rust=0.8, sharp=40)
    cyl.lathe([(0.0, 0.330), (0.052, 0.330), (0.052, 0.480), (0.0, 0.480)], segs=28, m=T(CXc, 0, 0))
    fins = P.part(IRON, atlas=1, col=[0.92, 0.92, 0.90], rust=0.7, sharp=40, uvscale=0.6)
    for k in range(13):
        fins.box(0.165, 0.0034, 0.165, m=T(CXc, 0.344 + 0.0105 * k, 0), bevel=0.001)
    cyl.box(0.170, 0.050, 0.170, m=T(CXc, 0.503, 0), bevel=0.006, segs=2)
    rk = P.part(PAINT, atlas=1, col=OD, wear=1.4, rust=1.0, gloss=0.40, sharp=40)
    rk.rrloft(0.140, 0.120, 0.020, [(0.0, -0.001), (0.0, 0.026), (0.006, 0.034), (0.016, 0.036)], n=3,
              caps=(False, True), m=T(CXc, 0.528, 0))
    for dx in (-0.035, 0.035):
        nut(eb, (CXc + dx, 0.5635, 0.0), UP, r=0.0075, h=0.006, spin=dx * 40)
    # decompression lever on the head
    dl = P.part(PAINT, atlas=1, col=[0.55, 0.06, 0.04], wear=1.6, rust=0.8, gloss=0.40, sharp=40)
    eb.lathe([(0.0, 0.0), (0.006, 0.0), (0.006, 0.010), (0.0, 0.010)], segs=10, m=T(CXc + 0.045, 0.5275, 0.066))
    dl.box(0.007, 0.005, 0.046, m=T(CXc + 0.045, 0.5400, 0.066 + 0.019) @ R('X', -8), bevel=0.0015)
    # injection pump on the crankcase front, a steel line up to the injector in the head
    cc.box(0.040, 0.060, 0.032, m=T(-0.105, 0.290, 0.134), bevel=0.003)
    inj = P.part(STEEL, atlas=1, col=[1.0, 1.0, 0.97], rust=0.6, sharp=40)
    inj.lathe([(0.0, 0.0), (0.007, 0.0), (0.007, 0.010), (0.0045, 0.012), (0.0, 0.012)], segs=12,
              m=T(-0.105, 0.3195, 0.134))
    inj.lathe([(0.0, 0.0), (0.008, 0.0), (0.008, 0.018), (0.006, 0.020), (0.006, 0.026), (0.0, 0.027)], segs=12,
              m=orient((-0.150, 0.500, 0.082), FZ_))
    pipe(inj, [(-0.105, 0.330, 0.134), (-0.105, 0.400, 0.131), (-0.125, 0.470, 0.121), (-0.150, 0.500, 0.106)],
         0.0028, segs=8, bend=0.02, n=4)
    # exhaust: port flange, bent pipe into a vertical muffler with a clamp, tail pipe and a rain flap
    ex = P.part(STEEL, atlas=1, col=[0.80, 0.78, 0.74], rust=1.8, sharp=40)
    disc(ex, (CXc, 0.505, -0.0852), (0, 0, -1), 0.0, 0.026, 0.008, segs=18, ch=0.0015)
    pipe(ex, [(CXc, 0.505, -0.090), (CXc, 0.505, -0.118), (-0.205, 0.505, -0.150), (-0.252, 0.505, -0.182)],
         0.0155, segs=14, bend=0.03, n=5)
    mf = P.part(STEEL, atlas=1, col=[0.78, 0.76, 0.72], rust=2.0, sharp=40)
    mf.lathe([(0.0, 0.280), (0.040, 0.280), (0.045, 0.286), (0.045, 0.545), (0.040, 0.551), (0.0185, 0.553),
              (0.0185, 0.650), (0.0150, 0.650), (0.0150, 0.628), (0.0, 0.628)], segs=24, m=T(-0.275, 0, -0.19))
    eb.lathe([(0.0445, 0.293), (0.0478, 0.293), (0.0478, 0.307), (0.0445, 0.307), (0.0445, 0.293)], segs=24,
             m=T(-0.275, 0, -0.19))
    eb.box(0.020, 0.012, 0.030, m=T(-0.275, 0.300, -0.1325), bevel=0.002)
    fl = P.part(STEEL, atlas=1, col=[0.80, 0.78, 0.74], rust=1.6, sharp=40)
    fl.lathe([(0.0, 0.0), (0.0205, 0.0), (0.0205, 0.0018), (0.0, 0.0018)], segs=18)
    fl.xf(T(-0.275, 0.6505, -0.2085) @ R('X', -25) @ T(0, 0, 0.0205))
    eb.box(0.010, 0.004, 0.004, m=T(-0.275, 0.6505, -0.2085), bevel=0.001)
    # oil-bath air cleaner on a strut, intake into the head
    ac = P.part(PAINT, atlas=1, col=BLACK, wear=1.3, rust=0.9, gloss=0.45, sharp=40)
    ac.lathe([(0.0, 0.400), (0.040, 0.400), (0.045, 0.405), (0.045, 0.505), (0.047, 0.508), (0.047, 0.512),
              (0.044, 0.515), (0.044, 0.520), (0.030, 0.528), (0.0, 0.530)], segs=24, m=T(-0.308, 0, 0.080))
    ac.box(0.012, 0.0675, 0.012, m=T(-0.290, 0.3675, 0.080), bevel=0.002)
    pipe(ac, [(-0.272, 0.500, 0.066), (-0.250, 0.500, 0.045)], 0.016, segs=14)
    eb.lathe([(0.0, 0.0), (0.003, 0.0), (0.003, 0.012), (0.0, 0.012)], segs=8, m=T(-0.308, 0.527, 0.080))
    eb.box(0.024, 0.006, 0.004, m=T(-0.308, 0.535, 0.080), bevel=0.0015)
    # fan cowl on standoffs, flywheel fan (node "Pulley"), wire guard, recoil starter with its pull grip
    cw = P.part(PAINT, atlas=1, col=OD, wear=1.5, rust=1.0, gloss=0.40, sharp=40)
    cw.lathe([(0.059, 0.0), (0.143, 0.0), (0.143, 0.042), (0.1405, 0.042), (0.1405, 0.003), (0.059, 0.003),
              (0.059, 0.0)], segs=40, m=orient((-0.323, AY, 0), (-1, 0, 0)))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        y_, z_ = AY + 0.100 * math.sin(a), 0.100 * math.cos(a)
        eb.lathe([(0.0, 0.0), (0.008, 0.0), (0.008, 0.0145), (0.0, 0.0145)], segs=10,
                 m=orient((-0.309, y_, z_), (-1, 0, 0)))
        eb.hexbolt((-0.326, y_, z_), (-1, 0, 0), r=0.0055, h=0.005, spin=a, washer=True)
    P.node("Pulley", T(*GEN["pulley"]))
    pm = orient(GEN["pulley"], (-1, 0, 0))
    fw = P.part(IRON, atlas=1, node="Pulley", col=[1.0, 0.98, 0.95], rust=0.8, sharp=40)
    fw.lathe([(0.0, -0.004), (0.030, -0.004), (0.030, 0.0), (0.100, 0.002), (0.118, 0.0), (0.126, 0.002),
              (0.126, 0.007), (0.1165, 0.011), (0.126, 0.015), (0.126, 0.020), (0.118, 0.022), (0.095, 0.020),
              (0.040, 0.024), (0.032, 0.034), (0.020, 0.036), (0.0, 0.036)], segs=40, m=pm)
    for k in range(10):
        fw.box(0.064, 0.012, 0.004, m=pm @ R('Y', 36 * k) @ T(0.078, 0.0255, 0) @ R('Y', 18), bevel=0.0008)
    gd = P.part(STEEL, atlas=1, col=[0.85, 0.85, 0.82], rust=1.3, sharp=50)
    GX = -0.3665
    for rg in (0.084, 0.113, 0.1415):
        gd.ring((GX, AY, 0.0), FX_, rg, 0.0022, segs=40, tsegs=6)
    for k in range(12):
        a = 2 * PI * k / 12 + PI / 12
        ca, sa = math.cos(a), math.sin(a)
        gd.tube([V(GX - 0.003, AY + 0.056 * sa, 0.056 * ca), V(GX, AY + 0.1415 * sa, 0.1415 * ca)], 0.0022, segs=6,
                caps=True)
    rs = P.part(PAINT, atlas=1, col=OD, wear=1.7, rust=1.0, gloss=0.40, sharp=40)
    rs.lathe([(0.0, 0.0), (0.062, 0.0), (0.064, 0.004), (0.064, 0.020), (0.058, 0.028), (0.040, 0.032), (0.0, 0.033)],
             segs=32, m=orient((GX, AY, 0.0), (-1, 0, 0)))
    do = Vector(_do)
    po = Vector((-0.384, AY, 0.0)) + do * 0.0615
    rs.lathe([(0.0, 0.0), (0.0075, 0.0), (0.0075, 0.010), (0.0055, 0.013), (0.0, 0.013)], segs=12,
             m=orient(tuple(po - do * 0.004), tuple(do)))
    rope = P.part(FABRIC, atlas=1, col=[0.75, 0.70, 0.55], sharp=60)
    rope.tube([po + do * 0.006, po + do * 0.0175], 0.0026, segs=8, caps=True)
    tg = P.part(PLASTIC, atlas=1, col=[0.025, 0.024, 0.022], rough=0.55, sharp=40)
    tg.lathe([(0.0, -0.045), (0.006, -0.045), (0.0085, -0.041), (0.0105, -0.030), (0.011, 0.0), (0.0105, 0.030),
              (0.0085, 0.041), (0.006, 0.045), (0.0, 0.045)], segs=14, m=orient(GEN["grip"], (0, -do.z, do.y)))

    # ---- alternator on the engine's adapter flange, cast cradle saddles, terminal box and conduit to the panel
    RA = 0.112
    alt = P.part(PAINT, atlas=1, col=OD, wear=1.4, rust=0.9, gloss=0.40, sharp=40)
    alt.lathe([(0.0, -0.028), (RA - 0.006, -0.028), (RA, -0.022), (RA, 0.255), (RA - 0.004, 0.259), (0.100, 0.262),
               (0.086, 0.296), (0.080, 0.300), (0.0, 0.300)], segs=40, m=orient((0.0, AY, 0.0), FX_))
    for k in range(7):
        alt.ring((0.010 + 0.040 * k, AY, 0.0), FX_, RA, 0.0035, segs=40, tsegs=6)
    ab = P.part(IRON, atlas=1, col=[0.95, 0.95, 0.92], rust=0.8, sharp=40)
    ab.lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.012), (0.035, 0.018), (0.0, 0.020)], segs=24,
             m=orient((0.298, AY, 0.0), FX_))
    for k in range(4):                       # tie-rod nuts seated on the end bell's cone
        a = math.radians(45 + 90 * k)
        rad = Vector((0.0, math.cos(a), math.sin(a)))
        ax_ = (Vector((0.3807, 0.0, 0.0)) + rad * 0.9247).normalized()
        nut(eb, tuple(Vector((0.279, AY, 0.0)) + rad * 0.093 - ax_ * 0.0005), tuple(ax_), r=0.0055, h=0.005, spin=a)
    disc(ab, (-0.040, AY, 0.0), FX_, 0.0, 0.126, 0.016, segs=40, ch=0.003)
    bolt_ring(eb, (-0.024, AY, 0.0), FX_, 0.117, 8, r=0.0055, h=0.005, phase=PI / 8)
    sad = [(-0.158, FTY - 0.0002), (0.158, FTY - 0.0002), (0.158, FTY + 0.012), (0.110, FTY + 0.016)]
    sad += [(0.995 * RA * math.cos(math.radians(a)), AY + 0.995 * RA * math.sin(math.radians(a)))
            for a in range(-20, -161, -10)]
    sad += [(-0.110, FTY + 0.016), (-0.158, FTY + 0.012)]
    for x in (0.02, 0.22):
        ab.extrude(sad, 0.036, m=T(x, 0, 0) @ R('Y', -90), bevel=0.002)
    tb = P.part(PAINT, atlas=1, col=OD, wear=1.4, rust=0.9, gloss=0.40, sharp=40)
    tb.box(0.060, 0.050, 0.047, m=T(0.235, 0.285, 0.1015), bevel=0.004)
    nut(eb, (0.245, 0.287, 0.1245), FZ_, r=0.011, h=0.006, spin=0.2)
    cd = P.part(RUBBER, atlas=1, col=[0.40, 0.40, 0.40], sharp=50)
    pipe(cd, [(0.245, 0.287, 0.126), (0.255, 0.287, 0.150), (0.285, 0.292, 0.178)], 0.0085, segs=12, bend=0.02)
    # fuel: brass petcock under the tank, glass sediment bowl in a wire bail, hose to the injection pump
    fu = P.part(BRASS, atlas=1, col=[1.0, 0.95, 0.85], sharp=40)
    PX = 0.330                                     # 4 mm clear of the right cradle bar (x 0.285..0.315)
    fu.lathe([(0.0, 0.0), (0.0085, 0.0), (0.0085, 0.010), (0.011, 0.012), (0.011, 0.020), (0.0085, 0.022), (0.0, 0.022)],
             segs=14, m=orient((PX, TY0 + 0.0005, 0.100), (0, -1, 0)))
    fu.box(0.022, 0.004, 0.006, m=T(PX + 0.014, TY0 - 0.012, 0.100), bevel=0.0012)
    bw = P.part(BOTTLE, atlas=1, col=[0.60, 0.48, 0.24], fill=0.019, sharp=35)
    bw.lathe([(0.0, 0.0), (0.012, 0.0), (0.016, 0.006), (0.017, 0.020), (0.016, 0.031), (0.0, 0.031)], segs=20)
    bw.xf(T(PX, 0.4055, 0.100))
    eb.tube(round_path([(PX - 0.0085, 0.444, 0.100), (PX - 0.0195, 0.436, 0.100), (PX - 0.0195, 0.4025, 0.100),
                        (PX + 0.0195, 0.4025, 0.100), (PX + 0.0195, 0.436, 0.100), (PX + 0.0085, 0.444, 0.100)], 0.003,
                       n=3), 0.0016, segs=6, caps=True)        # legs 0.9 mm clear of the bowl's widest point (r 0.017)
    eb.lathe([(0.0, 0.0), (0.0030, 0.0), (0.0030, 0.0075), (0.0, 0.0075)], segs=8, m=T(PX, 0.399, 0.100))
    eb.lathe([(0.0, 0.0), (0.0055, 0.0), (0.0055, 0.003), (0.0, 0.003)], segs=10, m=T(PX, 0.3965, 0.100))
    hose = P.part(RUBBER, atlas=1, col=[0.35, 0.35, 0.35], sharp=50)
    pipe(hose, [(PX, TY0 - 0.010, 0.106), (PX, TY0 - 0.014, 0.124), (0.292, 0.428, 0.140), (0.150, 0.396, 0.142),
                (-0.010, 0.360, 0.138), (-0.070, 0.322, 0.136), (-0.088, 0.300, 0.134)], 0.005, segs=10, bend=0.03)

    # ======== control panel (box on two bent brackets; instruments on atlas "panel")
    pn = P.part(PAINT, col=OD, wear=1.5, rust=1.0, gloss=0.40, sharp=40)
    pn.box(0.300, 0.240, 0.065, m=T(0.21, 0.32, 0.2025), bevel=0.004, segs=2)
    for bx in (0.09, 0.33):
        band(pn, round_path([(bx, 0.089, MZ), (bx, 0.100, 0.145), (bx, 0.172, 0.150), (bx, 0.1975, 0.168),
                             (bx, 0.1975, 0.215)], 0.008, n=3), 0.030, 0.005, up=FX_)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bolts.hexbolt((0.21 + sx * 0.138, 0.32 + sy * 0.108, PF), FZ_, r=0.0045, h=0.004, spin=sx + 2 * sy,
                          washer=False)
    gauge(P, (0.125, 0.385, PF), FZ_, 0.034, "w2_gauge_volt", atlas=2, case_surf=PAINT, case_col=BLACK, depth=0.030,
          uvscale=1.6)
    gauge(P, (0.215, 0.385, PF), FZ_, 0.028, "w2_gauge_hours", atlas=2, case_surf=PAINT, case_col=BLACK, depth=0.030,
          uvscale=1.6)
    sb = P.part(STEEL, atlas=2, col=[1.05, 1.05, 1.02], rust=0.3, sharp=40)
    bright.append(sb.index)
    sb.lathe([(0.0, -0.0003), (0.0165, -0.0003), (0.0165, 0.0035), (0.0120, 0.0060), (0.0, 0.0060)], segs=24,
             m=orient((0.305, 0.385, PF), FZ_))
    stp = P.part(PLASTIC, atlas=2, col=[0.55, 0.05, 0.035], rough=0.38, sharp=40)
    stp.lathe([(0.0, 0.005), (0.006, 0.005), (0.006, 0.010), (0.014, 0.011), (0.0145, 0.015), (0.012, 0.019),
               (0.0065, 0.021), (0.0, 0.0213)], segs=24, m=orient((0.305, 0.385, PF), FZ_))
    olf = P.part(STEEL, atlas=2, col=[0.85, 0.85, 0.82], rust=0.9, sharp=45)
    olb = P.part(PLASTIC, atlas=2, col=[0.030, 0.029, 0.027], rough=0.45, sharp=40)
    olc = P.part(PAINT, atlas=2, col=OD, wear=1.6, rust=0.9, gloss=0.40, sharp=40)
    for ox, oy in ((0.105, 0.290), (0.180, 0.290)):
        olf.box(0.054, 0.054, 0.002, m=T(ox, oy, PF + 0.0008), bevel=0.0006)
        for sx in (-1, 1):
            for sy in (-1, 1):
                olf.rivet((ox + sx * 0.021, oy + sy * 0.021, PF + 0.0018), FZ_, r=0.0022, segs=6, sink=0.0003)
        olb.lathe([(0.0, 0.0), (0.0225, 0.0), (0.0225, 0.008), (0.021, 0.0095), (0.0, 0.0095)], segs=28,
                  m=orient((ox, oy, PF + 0.0015), FZ_))
        olc.box(0.050, 0.050, 0.0035, m=T(ox, oy + 0.027, PF + 0.004) @ R('X', -112) @ T(0, -0.025, 0.00175),
                bevel=0.001)            # spring cover propped open on its stiff hinge
        olf.tube([V(ox - 0.026, oy + 0.027, PF + 0.0034), V(ox + 0.026, oy + 0.027, PF + 0.0034)], 0.0018, segs=8,
                 caps=True)
        outlets.append((ox, oy))
    br = P.part(PLASTIC, atlas=2, col=[0.035, 0.034, 0.032], rough=0.40, sharp=40)
    br.box(0.036, 0.052, 0.016, m=T(0.265, 0.290, PF + 0.0078), bevel=0.002)
    br.box(0.012, 0.020, 0.008, m=T(0.265, 0.300, PF + 0.019) @ R('X', -25), bevel=0.0015)
    plate(P, "w2_plate_gen", 0.100, 0.0467, frame((0.150, 0.229, PF), FZ_), kind="brass", atlas=2, uvscale=1.6, r=0.003)
    plate(P, "w2_warn_hv", 0.060, 0.039, frame((0.300, 0.230, PF), FZ_), kind="enamel", atlas=2, uvscale=1.6, r=0.003)

    # ======== rotating beacon on the top rail (dome = node "Beacon"), wire cage
    bm_ = P.part(STEEL, col=[0.85, 0.85, 0.82], rust=1.2, sharp=45)
    bm_.box(0.110, 0.006, 0.110, m=T(BX, YT + TR + 0.0025, BZ), bevel=0.0015)
    for z in (BZ - 0.048, BZ + 0.048):
        ub = [V(BX - 0.0205, YT + TR + 0.0055, z)] + arc_pts((BX, YT, z), 0.0205, 180, 360, 8, 'xy') + \
             [V(BX + 0.0205, YT + TR + 0.0055, z)]
        bm_.tube(ub, 0.0028, segs=8, caps=True)
        for sx in (-1, 1):
            nut(bm_, (BX + sx * 0.0205, YT + TR + 0.0053, z), UP, r=0.0048, h=0.0038, spin=z * 30 + sx)
    bb = P.part(PLASTIC, atlas=2, col=[0.030, 0.029, 0.027], rough=0.42, sharp=40)
    bb.lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.023), (0.041, 0.0275), (0.0, 0.0275)], segs=32,
             m=T(BX, YT + TR + 0.0048, BZ))
    P.node("Beacon", T(BX, BY, BZ))
    dome = P.part(LAMP, atlas=2, node="Beacon", col=[0.80, 0.44, 0.06], sharp=50)
    dome.lathe([(0.0, -0.0006), (0.0405, -0.0006), (0.0405, 0.006), (0.0385, 0.040), (0.036, 0.063), (0.029, 0.080),
                (0.017, 0.090), (0.0, 0.093)], segs=32, m=T(BX, BY, BZ))
    bc = P.part(STEEL, col=[0.85, 0.85, 0.82], rust=1.0, sharp=50)
    wire = [(0.0455, BY - 0.012), (0.046, BY + 0.050), (0.042, BY + 0.078), (0.030, BY + 0.097), (0.014, BY + 0.104)]
    for k in range(4):
        a = math.radians(45 + 90 * k)
        bc.tube([V(BX + r_ * math.cos(a), y_, BZ + r_ * math.sin(a)) for r_, y_ in wire], 0.0016, segs=6, caps=True)
    bc.ring((BX, BY + 0.104, BZ), UP, 0.014, 0.0016, segs=16, tsegs=6)

    # ======== stamped fuel tank on cradle bars hung from the cage, brass filler cap
    tk = P.part(PAINT, col=OD, wear=1.7, rust=1.0, gloss=0.40, sharp=40, uvscale=1.7)    # crisp stencils
    tk.rrloft(TX1 - TX0, 0.300, 0.030, [(0.010, 0.0), (0.0, 0.010), (0.0, 0.060), (-0.006, 0.0625), (-0.006, 0.0670),
                                        (0.0, 0.0695), (0.0, 0.1195), (0.010, 0.1295)], n=3, m=T((TX0 + TX1) / 2, TY0, 0))
    # cradle bars hung under the cage's top cross-rail junctions (x 0.0 / 0.30), so the front hangers stand clear of
    # the tank stencil from the studio, beam and close-up views alike
    for x in (0.0, 0.30):
        sk.box(0.030, 0.012, 0.500, m=T(x, TY0 - 0.0055, 0), bevel=0.002)
        for z in (-0.247, 0.247):
            sk.box(0.030, YT - TY0 + 0.0115, 0.006, m=T(x, (TY0 - 0.0115 + YT) / 2, z), bevel=0.0015)
    bolts.lathe([(0.0, 0.0), (0.0235, 0.0), (0.0235, 0.012), (0.0, 0.012)], segs=20, m=T(0.200, TY1 - 0.0005, -0.060))
    capp = P.part(BRASS, col=[1.0, 0.95, 0.85], sharp=40)
    capp.lathe([(0.0, 0.0), (0.0285, 0.0), (0.030, 0.002), (0.030, 0.014), (0.027, 0.017), (0.012, 0.0185),
                (0.0, 0.0185)], segs=36, m=T(0.200, TY1 + 0.011, -0.060))

    def hook(tx, a):
        x, y, z = tx.P[:, 0], tx.P[:, 1], tx.P[:, 2]
        n1 = tx.fbm(3.0, 3, 1311)
        # floor splash and rust only along the very bottom, and patchy (the kit's default band left the skids and
        # bottom rails solid rust)
        tx.gnd = (ss(0.14, 0.0, y) * (0.45 + 0.35 * n1)).astype(np.float32)
        tx.F["rust"] = (ss(0.18, 0.0, y) * 0.16 + (n1 - 0.5) * 0.25 - 0.10).astype(np.float32)
        oil = ss(0.45, 0.20, y) * ss(0.02, -0.06, x) * ss(0.22, 0.12, np.abs(z))      # oily grime round the engine
        tx.F["dirt"] = (ss(0.30, 0.0, y) * 0.45 + ss(0.5, 0.85, n1) * 0.15 + oil * 0.55).astype(np.float32)
        soot = ss(0.045, 0.012, np.hypot(x + 0.275, z + 0.19)) * ss(0.57, 0.65, y)
        dp = np.sqrt((x + 0.175) ** 2 + (y - 0.505) ** 2 + (z + 0.09) ** 2)
        tx.F["soot"] = np.maximum(soot, ss(0.040, 0.020, dp) * 0.6).astype(np.float32)
    P.hook = hook

    def post_fn(tx, a, alb, rough, metal, hgt):
        brighten(tx, alb, rough, metal, bright, [0.70, 0.70, 0.69], 0.26, 0.75)
        cream = [0.86, 0.84, 0.74]
        stencil(tx, alb, rough, metal, "w2_st_gen", frame((0.1616, 0.4925, 0.150), FZ_), 0.146, 0.0466, cream,
                parts=[tk.index], wear=0.5, seed=1320, depth=0.004)
        stencil(tx, alb, rough, metal, "w2_st_diesel", _flat(0.112, TY1, -0.060), 0.070, 0.035, cream,
                parts=[tk.index], wear=0.5, seed=1321, depth=0.004)
        # knurled brass filler cap
        m = tx.part == capp.index
        if m.any():
            th = np.arctan2(tx.P[m, 2] + 0.060, tx.P[m, 0] - 0.200)
            kn_ = (0.5 + 0.5 * np.cos(36 * th)) * (np.abs(tx.N[m, 1]) < 0.5)
            mm = np.where(m)[0]
            hgt[mm] += (kn_ * 0.0004).astype(np.float32)
            alb[mm] = alb[mm] * (0.75 + 0.25 * kn_)[:, None]
        # the fuel petcock hides in the deep, drip-streaked shadow under the tank, where the generic brass recipe turns
        # it solid verdigris (it read as mint plastic): tarnished brass, green kept only in its real crevices
        m = tx.part == fu.index
        if m.any():
            mm = np.where(m)[0]
            nn_ = K.fbm(tx.P[m] * 400.0, 2, 1330)
            keep = ss(0.60, 0.90, tx.cav[m]) * 0.6
            dull = C(0.55, 0.42, 0.20)[None, :] * (0.85 + 0.30 * nn_[:, None]) * \
                (1.0 - 0.30 * np.clip(tx.ao[m], 0, 1))[:, None]
            alb[mm] = mix(dull, alb[mm], keep)
            rough[mm] = mix(0.36 + 0.16 * nn_, rough[mm], keep)
            metal[mm] = mix(np.full(len(mm), 0.85, np.float32), metal[mm], keep)
        # heat-tinted exhaust: blued near the port, a straw band further out
        m = tx.part == ex.index
        if m.any():
            dp = np.sqrt((tx.P[m, 0] + 0.175) ** 2 + (tx.P[m, 1] - 0.505) ** 2 + (tx.P[m, 2] + 0.0852) ** 2)
            mm = np.where(m)[0]
            alb[mm] = mix(alb[mm], np.tile(C(0.20, 0.16, 0.26), (len(mm), 1)), ss(0.10, 0.02, dp) * 0.6)
            alb[mm] = mix(alb[mm], np.tile(C(0.55, 0.42, 0.22), (len(mm), 1)), ss(0.022, 0.0, np.abs(dp - 0.075)) * 0.35)
        # cooling slots round the alternator's end bell
        m = (tx.part == alt.index) & (tx.P[:, 0] > 0.266) & (tx.P[:, 0] < 0.292)
        if m.any():
            th = np.arctan2(tx.P[m, 2], tx.P[m, 1] - AY)
            slot = ss(0.80, 0.92, np.cos(18 * th)) * ss(0.266, 0.270, tx.P[m, 0]) * ss(0.292, 0.288, tx.P[m, 0])
            mm = np.where(m)[0]
            alb[mm] = mix(alb[mm], np.tile(C(0.01, 0.01, 0.01), (len(mm), 1)), slot)
            rough[mm] = mix(rough[mm], 0.95, slot)
            metal[mm] = metal[mm] * (1 - slot)
            hgt[mm] -= (slot * 0.0012).astype(np.float32)
        # twist-lock slots in the two outlet faces
        m = (tx.part == olb.index) & (tx.N[:, 2] > 0.9) & (tx.P[:, 2] > PF + 0.009)
        if m.any():
            slot = np.zeros(int(m.sum()), np.float32)
            for ox, oy in outlets:
                dx, dy = tx.P[m, 0] - ox, tx.P[m, 1] - oy
                rho, th = np.hypot(dx, dy), np.arctan2(dy, dx)
                for k in range(3):
                    dth = np.angle(np.exp(1j * (th - (PI / 2 + 2 * PI * k / 3))))
                    slot = np.maximum(slot, ss(0.0018, 0.0010, np.abs(rho - 0.0125)) * ss(0.30, 0.24, np.abs(dth)))
                slot = np.maximum(slot, ss(0.0022, 0.0014, rho))          # the round ground pin hole
            mm = np.where(m)[0]
            alb[mm] = mix(alb[mm], np.tile(C(0.004, 0.004, 0.004), (len(mm), 1)), slot)
            rough[mm] = mix(rough[mm], 0.95, slot)
            hgt[mm] -= (slot * 0.0015).astype(np.float32)
        # emission (panel atlas): the beacon dome, brightest on its +Z side so a spin sweeps the light
        if P.atlases[a] == "panel":
            em = np.zeros((len(tx.part), 3), np.float32)
            m = tx.part == dome.index
            if m.any():
                ang = np.abs(np.arctan2(tx.P[m, 0] - BX, tx.P[m, 2] - BZ))
                em[m] = C(1.0, 0.58, 0.10) * (0.18 + 0.82 * ss(0.75, 0.30, ang))[:, None]
            P.glow_texels = em
        return alb, rough, metal, hgt
    P.opts["post"] = post_fn
    return P


# @@BUILDERS@@
BUILDERS = {"winch": build_winch, "medkit": build_medkit, "radio": build_radio, "generator": build_generator}


# =====================================================================================================================
# Stage: build (Blender) - hard-surface props
# =====================================================================================================================
def stage_build(names, argv):
    out_dir = _opt(argv, "--out", MODELS)
    for d in (out_dir, TEX_DIR, CACHE_DIR):
        os.makedirs(d, exist_ok=True)
    if DECAL_DIR not in K.TEX_DIRS:
        K.TEX_DIRS.insert(0, DECAL_DIR)
    _install_guard()
    for name in names:
        if name not in BUILDERS:
            print("SKIP", name, "(no builder)")
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(1234)
        GUARD["flipped"], GUARD["open_warn"] = 0, []
        prop = BUILDERS[name]()
        finish(prop, out_dir, "--nocache" not in argv)
        for w in GUARD["open_warn"]:
            print("  !! open primitive faces its own centre: part %d, lines %s, score %s" % (w[1], w[2], w[3]))
        print("SUMMARY", prop.name, prop.info, "flipped=%d open_warn=%d" % (GUARD["flipped"], len(GUARD["open_warn"])))


# =====================================================================================================================
# Stage: verify (Blender) - re-import every GLB into an empty scene and render studio + flashlight views
# =====================================================================================================================
def _plain_mat(name, col, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    return m


def _slab(name, lo, hi, mat):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    size = Vector(hi) - Vector(lo)
    ctr = (Vector(hi) + Vector(lo)) * 0.5
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.translate(bm, vec=ctr, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _light(name, kind, loc, aim, **kw):
    L = bpy.data.lights.new(name, kind)
    for k, v in kw.items():
        setattr(L, k, v)
    ob = bpy.data.objects.new(name, L)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (Vector(aim) - Vector(loc)).normalized().to_track_quat('-Z', 'Y').to_euler()
    return ob


def _world(col, strength):
    sc = bpy.context.scene
    w = sc.world or bpy.data.worlds.new("world")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (col[0], col[1], col[2], 1.0)
    bg.inputs[1].default_value = strength


def _render(path, res, samples, transform, exposure=0.0):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.02
    sc.cycles.max_bounces = 6
    try:
        sc.cycles.use_denoising = samples > 8
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.render.film_transparent = False
    sc.view_settings.view_transform = transform
    sc.view_settings.look = 'None'
    sc.view_settings.exposure = exposure
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _cam_at(cam, loc, aim):
    cam.location = loc
    cam.rotation_euler = (Vector(aim) - Vector(loc)).normalized().to_track_quat('-Z', 'Y').to_euler()


def _game_linen(meshes, tint=SH_TINTS[0]):
    """What CampaignShroud.material() does in game: albedo map x tint x vertex colour, no metal, faint specular."""
    for o in meshes:
        for m in o.data.materials:
            if m is None or getattr(m, "_w2_done", False):
                continue
            nt = m.node_tree
            b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            if b is None:
                continue
            tex = None
            if b.inputs["Base Color"].is_linked:
                n0 = b.inputs["Base Color"].links[0].from_node
                tex = n0 if n0.type == 'TEX_IMAGE' else next((n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.image
                                                               and "albedo" in n.image.name), None)
            if tex is None:
                continue
            ca = nt.nodes.new("ShaderNodeVertexColor")
            if o.data.color_attributes:
                ca.layer_name = o.data.color_attributes[0].name
            m1 = nt.nodes.new("ShaderNodeMix")
            m1.data_type = 'RGBA'
            m1.blend_type = 'MULTIPLY'
            m1.inputs[0].default_value = 1.0
            nt.links.new(tex.outputs[0], m1.inputs[6])
            nt.links.new(ca.outputs[0], m1.inputs[7])
            m2 = nt.nodes.new("ShaderNodeMix")
            m2.data_type = 'RGBA'
            m2.blend_type = 'MULTIPLY'
            m2.inputs[0].default_value = 1.0
            nt.links.new(m1.outputs[2], m2.inputs[6])
            m2.inputs[7].default_value = (tint[0], tint[1], tint[2], 1.0)
            nt.links.new(m2.outputs[2], b.inputs["Base Color"])
            if b.inputs["Metallic"].is_linked:
                nt.links.remove(b.inputs["Metallic"].links[0])
            b.inputs["Metallic"].default_value = 0.0
            try:
                b.inputs["Specular IOR Level"].default_value = 0.08
            except Exception:
                pass
            m.use_backface_culling = False


def _fit_camera(lo, hi, d3, aspect, lens=50.0, fill=0.90):
    ctr, rad = (lo + hi) * 0.5, (hi - lo).length * 0.5
    tx_, ty_ = 18.0 / lens, 18.0 / aspect / lens
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]

    def fits(D):
        q = d3.to_track_quat('Z', 'Y').to_matrix()
        for p in corners:
            v = q.inverted() @ (p - (ctr + d3 * D))
            if v.z > -0.05 or abs(v.x / -v.z) > tx_ * fill or abs(v.y / -v.z) > ty_ * fill:
                return False
        return True
    a_, b_ = rad * 0.6, rad * 12.0
    for _ in range(28):
        mid = (a_ + b_) * 0.5
        if fits(mid):
            b_ = mid
        else:
            a_ = mid
    return ctr, b_


def _studio_dir(view):
    az, el = [math.radians(a) for a in view["studio"]]
    return Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))


def _import(path, lift=0.0):
    sc = bpy.context.scene
    before = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in sc.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.location.z += lift
        if o.type == 'MESH':
            # review renders only: Cycles' ray-traced shadow terminator draws black saw-teeth along the folds of
            # smooth-shaded low-poly cloth (a renderer artefact that Godot's shadow maps do not have)
            o.shadow_terminator_geometry_offset = 0.6
            o.shadow_terminator_shading_offset = 0.15
    bpy.context.view_layer.update()
    return new, [o for o in new if o.type == 'MESH']


def _bbox(meshes):
    pts = []
    for o in meshes:
        M = o.matrix_world
        for v in o.data.vertices:
            pts.append(M @ v.co)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi


def _backdrop(view, lift):
    grey = _plain_mat("backdrop", (0.36, 0.36, 0.37), 0.92)
    out = [_slab("floor", (-30, -30, -0.02), (30, 30, 0.0), grey)]
    if view.get("wall"):
        wy = float(view.get("wall_y", 0.0))
        out.append(_slab("wall", (-30, wy, 0.0), (30, wy + 0.3, 12.0), grey))
    if view.get("plinth"):
        pw, pd = view["plinth"]
        out.append(_slab("plinth", (-pw / 2, -pd / 2, 0.0), (pw / 2, pd / 2, lift), grey))
    return out


def _studio_lights(ctr):
    _world((0.80, 0.82, 0.86), 0.55)
    return [_light("key", 'SUN', ctr + Vector((-2.2, -3.0, 3.6)), ctr, energy=3.4, angle=0.35),
            _light("fill", 'SUN', ctr + Vector((3.4, -2.2, 1.2)), ctr, energy=1.0, angle=0.8),
            _light("rim", 'SUN', ctr + Vector((1.5, 3.0, 3.2)), ctr, energy=1.3, angle=0.5)]


def stage_verify(names, argv):
    folder = _opt(argv, "--models", MODELS)
    res = (int(_opt(argv, "--w", 1280)), int(_opt(argv, "--h", 960)))
    spp = int(_opt(argv, "--spp", 96))
    os.makedirs(RENDER_DIR, exist_ok=True)
    report = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            print("MISSING", path)
            continue
        view = NOTES[name]["view"]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = bpy.context.scene
        lift = float(view.get("lift", 0.0))
        objs, meshes = _import(path, lift)
        cloth = name in SHROUDS
        if cloth:
            _game_linen(meshes)
        lo, hi = _bbox(meshes)
        tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
        untex = [m.name for o in meshes for m in o.data.materials
                 if m is None or not any(n.type == 'TEX_IMAGE' and n.image for n in m.node_tree.nodes)]
        backdrop = _backdrop(view, lift)
        cam_d = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_d)
        sc.collection.objects.link(cam)
        sc.camera = cam
        aspect = res[0] / res[1]
        cam_d.lens, cam_d.sensor_width = 50.0, 36.0
        d3 = _studio_dir(view)
        ctr, dist = _fit_camera(lo, hi, d3, aspect)
        _cam_at(cam, ctr + d3 * dist, ctr)
        lights = _studio_lights(ctr)
        _render(os.path.join(RENDER_DIR, name + "_studio.png"), res, spp, 'Standard')

        # ---- inside-out check (green = front faces, red = back faces) from the studio side, its mirror and behind
        chk = bpy.data.materials.new("facing")
        chk.use_nodes = True
        nt = chk.node_tree
        nt.nodes.clear()
        o_ = nt.nodes.new("ShaderNodeOutputMaterial")
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        mixn = nt.nodes.new("ShaderNodeMixShader")
        for slot, col in ((1, (0.0, 1.0, 0.0, 1.0)), (2, (1.0, 0.0, 0.0, 1.0))):
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs[0].default_value = col
            nt.links.new(em.outputs[0], mixn.inputs[slot])
        nt.links.new(geo.outputs["Backfacing"], mixn.inputs[0])
        nt.links.new(mixn.outputs[0], o_.inputs[0])
        for b_ in backdrop:
            b_.hide_render = True
        for l_ in lights:
            l_.hide_render = True
        _world((0, 0, 0), 0.0)
        bpy.context.view_layer.material_override = chk
        back = front = 0
        sides = [d3, Vector((-d3.x, d3.y, d3.z))] + ([] if view.get("wall") else [Vector((-d3.x, -d3.y, d3.z))])
        for i, dd in enumerate(sides):
            _cam_at(cam, ctr + dd * dist, ctr)
            p_ = os.path.join(RENDER_DIR, "_facing_%s_%d.png" % (name, i))
            _render(p_, (480, 360), 4, 'Standard')
            im = bpy.data.images.load(p_, check_existing=False)
            a_ = np.empty(480 * 360 * 4, np.float32)
            im.pixels.foreach_get(a_)
            bpy.data.images.remove(im)
            a_ = a_.reshape(-1, 4)
            back += int(((a_[:, 0] > 0.5) & (a_[:, 1] < 0.4)).sum())
            front += int(((a_[:, 1] > 0.5) & (a_[:, 0] < 0.4)).sum())
        bpy.context.view_layer.material_override = None
        for b_ in backdrop:
            b_.hide_render = False
        for l_ in lights:
            bpy.data.objects.remove(l_, do_unlink=True)

        # ---- dark room, warm bodycam flashlight close-up
        dark = backdrop[0].data.materials[0]
        dark.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (0.11, 0.105, 0.10, 1.0)
        baz, bdist, beye = view["beam"]
        baz = math.radians(baz)
        aim = Vector(ctr)
        if view.get("aim"):
            ga = view["aim"]
            aim = Vector((ga[0], -ga[2], ga[1] + lift))
        eye = Vector((aim.x + math.sin(baz) * bdist, aim.y - math.cos(baz) * bdist, beye))
        cam_d.lens = 30.0
        _cam_at(cam, eye, aim)
        lamp = eye + Vector((0.10, 0.0, -0.20))
        d2 = (aim - lamp).length ** 2
        _world((0.010, 0.012, 0.016), 1.0)
        beam_l = _light("beam", 'SPOT', lamp, aim, energy=260.0 * d2, spot_size=math.radians(38), spot_blend=0.55,
                        shadow_soft_size=0.02, color=(1.0, 0.88, 0.70))
        spill_l = _light("spill", 'SPOT', lamp, aim, energy=38.0 * d2, spot_size=math.radians(78), spot_blend=0.8,
                         shadow_soft_size=0.02, color=(0.92, 0.95, 1.0))
        _render(os.path.join(RENDER_DIR, name + "_beam.png"), res, spp + 32, 'AgX')

        # ---- close-up under the same flashlight (the storytelling detail a player leans in to see)
        det = view.get("detail")
        if det:
            hidden = []
            for o in objs:
                if o.name.split(".")[0] in det.get("hide", ()):
                    for o2 in [o] + list(o.children_recursive):
                        o2.hide_render = True
                        hidden.append(o2)
            ga = det["aim"]
            aim2 = Vector((ga[0], -ga[2], ga[1] + lift))
            daz, ddist, deye = det["beam"]
            daz = math.radians(daz)
            eye2 = Vector((aim2.x + math.sin(daz) * ddist, aim2.y - math.cos(daz) * ddist, deye))
            cam_d.lens = float(det.get("lens", 35))
            _cam_at(cam, eye2, aim2)
            lamp2 = eye2 + Vector((0.05, 0.0, -0.08))
            d2b = (aim2 - lamp2).length ** 2
            for L_, e_ in ((beam_l, 260.0), (spill_l, 38.0)):
                L_.location = lamp2
                L_.rotation_euler = (aim2 - lamp2).normalized().to_track_quat('-Z', 'Y').to_euler()
                L_.data.energy = e_ * d2b
            _render(os.path.join(RENDER_DIR, name + "_detail.png"), res, spp + 32, 'AgX')
            for o2 in hidden:
                o2.hide_render = False

        gsize = [round(hi.x - lo.x, 4), round(hi.z - lo.z, 4), round(hi.y - lo.y, 4)]
        report[name] = dict(tris=tris, size_game=gsize, backfacing_px=back, frontfacing_px=front, untextured=untex,
                            double_sided_cloth=cloth, meshes=[o.name for o in meshes])
        print("VERIFY %s tris=%d size(x,y,z)=%s backfacing=%d/%d%s untextured=%s nodes=%s" % (
            name, tris, gsize, back, back + front, " (double-sided cloth)" if cloth else "", untex,
            [o.name for o in meshes]))
    rp = os.path.join(RENDER_DIR, "verify_report.json")
    old = json.load(open(rp)) if os.path.isfile(rp) else {}
    old.update(report)
    json.dump(old, open(rp, "w"), indent=1)


def stage_legacy(argv):
    """Before / after: each upgraded GLB and the shipped one it replaces, same camera, same light."""
    folder = _opt(argv, "--models", MODELS)
    res = (int(_opt(argv, "--w", 960)), int(_opt(argv, "--h", 720)))
    spp = int(_opt(argv, "--spp", 64))
    os.makedirs(RENDER_DIR, exist_ok=True)
    only = [a for a in argv if a in UPGRADED] or list(UPGRADED)
    for name in only:
        old_p = os.path.join(LEGACY_DIR, "prop_campaign_%s.glb" % name)
        new_p = glb_path(name, folder)
        if not (os.path.isfile(old_p) and os.path.isfile(new_p)):
            print("SKIP", name)
            continue
        view = NOTES[name]["view"]
        boxes = []
        for p in (old_p, new_p):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            _, meshes = _import(p)
            boxes.append(_bbox(meshes))
        lo = Vector([min(b[0][i] for b in boxes) for i in range(3)])
        hi = Vector([max(b[1][i] for b in boxes) for i in range(3)])
        d3 = _studio_dir(view)
        for tag, p in (("before", old_p), ("after", new_p)):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            sc = bpy.context.scene
            _, meshes = _import(p)
            if name in SHROUDS:
                _game_linen(meshes)
            _backdrop(view, 0.0)
            cam_d = bpy.data.cameras.new("cam")
            cam = bpy.data.objects.new("cam", cam_d)
            sc.collection.objects.link(cam)
            sc.camera = cam
            cam_d.lens, cam_d.sensor_width = 50.0, 36.0
            ctr, dist = _fit_camera(lo, hi, d3, res[0] / res[1])
            _cam_at(cam, ctr + d3 * dist, ctr)
            _studio_lights(ctr)
            _render(os.path.join(RENDER_DIR, "%s_%s.png" % (name, tag)), res, spp, 'Standard')
        print("LEGACY %s: old bbox %s..%s  new bbox %s..%s" % (name, [round(v, 3) for v in boxes[0][0]],
              [round(v, 3) for v in boxes[0][1]], [round(v, 3) for v in boxes[1][0]], [round(v, 3) for v in boxes[1][1]]))


# =====================================================================================================================
# Stage: inspect (Blender) - re-import each GLB into an empty scene and check what Godot will be handed
# =====================================================================================================================
def _img_of(sock, depth=0):
    if depth > 6 or not sock.is_linked:
        return None
    n = sock.links[0].from_node
    if n.type == 'TEX_IMAGE':
        return n.image
    for s_ in n.inputs:
        im = _img_of(s_, depth + 1)
        if im is not None:
            return im
    return None


def stage_inspect(names, argv):
    folder = _opt(argv, "--models", MODELS)
    report = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            report[name] = dict(ok=False, errors=["missing " + path])
            print("INSPECT %s MISSING" % name)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        sc = bpy.context.scene
        errs, warns = [], []
        size_b = os.path.getsize(path)
        mb = size_b / 1048576.0
        if not (0.2 <= mb <= 4.5):
            errs.append("file size %.2f MB outside 0.2-4.5 MB" % mb)
        elif not (0.5 <= mb <= 3.0):
            warns.append("file size %.2f MB outside the 0.5-3.0 MB target" % mb)
        meshes = [o for o in sc.objects if o.type == 'MESH']
        nodes, tris = {}, 0
        for o in meshes:
            me = o.data
            t = sum(len(p.vertices) - 2 for p in me.polygons)
            tris += t
            loc = o.matrix_world.translation
            q = o.matrix_world.to_quaternion()
            ax, ang = q.to_axis_angle()
            info = dict(tris=t, verts=len(me.vertices), polygons=len(me.polygons),
                        pivot_game=[round(loc.x, 4), round(loc.z, 4), round(-loc.y, 4)],
                        rotation_axis_game=[round(ax.x, 4), round(ax.z, 4), round(-ax.y, 4)],
                        rotation_deg=round(math.degrees(ang), 2), materials=[m.name if m else None for m in me.materials])
            if t == 0:
                errs.append("%s: no triangles" % o.name)
            if not me.uv_layers:
                errs.append("%s: no UV layer" % o.name)
            else:
                uv = np.empty(len(me.loops) * 2, np.float32)
                me.uv_layers.active.data.foreach_get("uv", uv)
                uv = uv.reshape(-1, 2)
                me.calc_loop_triangles()
                lt = np.empty(len(me.loop_triangles) * 3, np.int32)
                me.loop_triangles.foreach_get("loops", lt)
                tri_uv = uv[lt.reshape(-1, 3)]
                a2 = np.abs((tri_uv[:, 1, 0] - tri_uv[:, 0, 0]) * (tri_uv[:, 2, 1] - tri_uv[:, 0, 1]) -
                            (tri_uv[:, 2, 0] - tri_uv[:, 0, 0]) * (tri_uv[:, 1, 1] - tri_uv[:, 0, 1]))
                degen = int((a2 < 1e-12).sum())
                info.update(uv_min=[round(float(v), 4) for v in uv.min(0)], uv_max=[round(float(v), 4) for v in uv.max(0)],
                            uv_degenerate_tris=degen)
                if uv.min() < -0.001 or uv.max() > 1.001:
                    errs.append("%s: UVs outside 0..1 (%s .. %s)" % (o.name, info["uv_min"], info["uv_max"]))
                if degen > max(4, 0.002 * len(a2)):
                    warns.append("%s: %d zero-area UV triangles" % (o.name, degen))
                if name in SHROUDS:
                    lv = np.empty(len(me.loops), np.int32)
                    me.loops.foreach_get("vertex_index", lv)
                    limb = np.zeros(len(me.vertices), bool)
                    limb[lv[uv[:, 1] < SH_V0]] = True
                    info["limb_strip_verts"] = int(limb.sum())
                    if name != "shroud_heap" and not limb.any():
                        errs.append("%s: no limb-strip vertices (UV v > 0.8125 in Godot)" % o.name)
                    if name == "shroud_heap" and limb.any():
                        errs.append("%s: the heap must not carry limb-strip vertices" % o.name)
            try:
                me.calc_tangents()
                tg = np.empty(len(me.loops) * 3, np.float32)
                me.loops.foreach_get("tangent", tg)
                tg = tg.reshape(-1, 3)
                bad = int((~np.isfinite(tg).all(1)).sum() + (np.linalg.norm(tg, axis=1) < 0.5).sum())
                info["tangents_bad"] = bad
                if bad > max(4, 0.001 * len(tg)):
                    errs.append("%s: %d corners without a valid tangent" % (o.name, bad))
                me.free_tangents()
            except Exception as ex:
                errs.append("%s: calc_tangents failed (%s)" % (o.name, ex))
            try:
                cn = np.empty(len(me.loops) * 3, np.float32)
                me.corner_normals.foreach_get("vector", cn)
            except Exception:
                cn = np.empty(len(me.loops) * 3, np.float32)
                me.loops.foreach_get("normal", cn)
            cn = cn.reshape(-1, 3)
            pn = np.empty(len(me.polygons) * 3, np.float32)
            me.polygons.foreach_get("normal", pn)
            pn = pn.reshape(-1, 3)
            lc = np.empty(len(me.polygons), np.int32)
            me.polygons.foreach_get("loop_total", lc)
            face_of = np.repeat(np.arange(len(me.polygons)), lc)
            dots = (cn * pn[face_of]).sum(1)
            flipped = int((dots < -0.2).sum())
            info["normals_against_winding"] = flipped
            if flipped > max(8, 0.002 * len(dots)):
                errs.append("%s: %d corner normals point against their face" % (o.name, flipped))
            if me.shape_keys:
                info["shape_keys"] = [k.name for k in me.shape_keys.key_blocks]
            info["color_attributes"] = [c.name for c in me.color_attributes]
            nodes[o.name] = info
        if name in SHROUDS:
            if len(meshes) != 1:
                errs.append("a shroud must be exactly one mesh (CampaignShroud reads the first MeshInstance3D)")
            for o in meshes:
                if len(o.data.materials) != 1:
                    errs.append("%s: %d materials (one surface expected)" % (o.name, len(o.data.materials)))
                keys = [k.name for k in o.data.shape_keys.key_blocks] if o.data.shape_keys else []
                want = NOTES[name]["morphs"]
                if want and want[0] not in keys:
                    errs.append("%s: blend shape %s missing (has %s)" % (o.name, want[0], keys))
                if not want and len(keys) > 1:
                    errs.append("%s: unexpected blend shapes %s" % (o.name, keys))
                if not o.data.color_attributes:
                    errs.append("%s: no COLOR_0 (the game multiplies and stains vertex colours)" % o.name)
        else:
            for nn in ["Body"] + list(NOTES[name]["nodes"].keys()):
                if nn not in nodes:
                    errs.append("node %s missing" % nn)
        mats = {}
        for o in meshes:
            for m in o.data.materials:
                if m is None:
                    errs.append("%s: empty material slot" % o.name)
                    continue
                if m.name in mats:
                    continue
                b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
                if b is None:
                    errs.append("%s: no Principled BSDF" % m.name)
                    continue
                ent = {k: (_img_of(b.inputs[s_]).name if _img_of(b.inputs[s_]) else None)
                       for k, s_ in (("albedo", "Base Color"), ("roughness", "Roughness"), ("metallic", "Metallic"),
                                     ("normal", "Normal"), ("emission", "Emission Color"))}
                occ = [n.image.name for n in m.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image and
                       n.image.name.endswith("_orm")]
                ent["occlusion"] = occ[0] if occ else None
                ent["double_sided"] = not m.use_backface_culling
                for k in ("albedo", "roughness", "metallic", "normal"):
                    if ent[k] is None:
                        errs.append("%s: no %s map" % (m.name, k))
                mats[m.name] = ent
        imgs = {}
        for im in bpy.data.images:
            if im.size[0] == 0 or im.name in ("Render Result", "Viewer Node"):
                continue
            w, h = im.size
            px = np.empty(w * h * im.channels, np.float32)
            im.pixels.foreach_get(px)
            px = px.reshape(h, w, im.channels)[..., :3]
            mean = px.reshape(-1, 3).mean(0)
            std = float(px.reshape(-1, 3).std(0).mean())
            imgs[im.name] = dict(w=w, h=h, packed=im.packed_file is not None, mean=[round(float(v), 3) for v in mean],
                                 std=round(std, 4))
            if max(w, h) > 1024:
                errs.append("%s: %dx%d exceeds 1024" % (im.name, w, h))
            if im.packed_file is None:
                errs.append("%s: not embedded" % im.name)
            if std < 0.004:
                errs.append("%s: blank / flat image" % im.name)
            if im.name.endswith("_normal") and not (mean[2] > 0.80 and abs(mean[0] - 0.5) < 0.08 and
                                                    abs(mean[1] - 0.5) < 0.08):
                errs.append("%s: not a tangent-space normal map (mean %s)" % (im.name, imgs[im.name]["mean"]))
            if im.name.endswith("_albedo") and not (0.015 < float(mean.mean()) < 0.85):
                errs.append("%s: albedo mean %.3f looks black or white" % (im.name, float(mean.mean())))
        ok = not errs
        report[name] = dict(ok=ok, file=os.path.relpath(path, REPO).replace("\\", "/"), file_bytes=size_b,
                            file_mb=round(mb, 3), triangles=tris, nodes=nodes, materials=mats, images=imgs,
                            errors=errs, warnings=warns)
        print("INSPECT %s ok=%s %.2f MB tris=%d nodes=%s images=%d errors=%s warnings=%s" % (
            name, ok, mb, tris, list(nodes), len(imgs), errs, warns))
    rp = os.path.join(WORK, "integrity_report.json")
    old = json.load(open(rp)) if os.path.isfile(rp) else {}
    old.update(report)
    json.dump(old, open(rp, "w"), indent=1)


# =====================================================================================================================
# System Python: decals (Pillow). Masks are white-on-black (white = paint / raised); cards and plates are colour.
# =====================================================================================================================
MED_CROSS_RGB = (178, 30, 24)        # the first-aid cross (one constant: swap for ISO 7010 green if wanted)


def _font(file, size):
    from PIL import ImageFont
    return ImageFont.truetype(os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts", file), size)


def _save_decal(im, name, blur=1.0, shrink=2):
    from PIL import Image, ImageFilter
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    if shrink > 1:
        im = im.resize((im.width // shrink, im.height // shrink), Image.LANCZOS)
    im.save(os.path.join(DECAL_DIR, name + ".png"))


def _lines(d, lines, w, y0, y1, fill, font_file="arialbd.ttf", x=None):
    n = len(lines)
    for i, (s, px) in enumerate(lines):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        d.text((w / 2 if x is None else x, y), s, font=_font(font_file, px), fill=fill, anchor="mm" if x is None else "lm")


def stage_decals():
    from PIL import Image, ImageDraw
    os.makedirs(DECAL_DIR, exist_ok=True)
    ink = (34, 31, 28)
    red = (160, 28, 22)
    BRASS_FG, BRASS_BG = (200, 164, 96), (24, 22, 20)

    def mask(name, lines, size, font="STENCIL.TTF", blur=1.2):
        im = Image.new("RGB", size, (0, 0, 0))
        _lines(ImageDraw.Draw(im), lines, size[0], 10, size[1] - 10, (255, 255, 255), font)
        _save_decal(im, name, blur=blur)

    def brass_plate(name, lines, size, font="arialbd.ttf"):
        im = Image.new("RGB", size, BRASS_BG)
        d = ImageDraw.Draw(im)
        d.rectangle([12, 12, size[0] - 12, size[1] - 12], outline=BRASS_FG, width=9)
        _lines(d, lines, size[0], 34, size[1] - 34, BRASS_FG, font)
        _save_decal(im, name)

    # ---------------- shrouds: laundry stamp (mask, at its size in the atlas) and the mortuary toe tag
    im = Image.new("RGB", (360, 232), (0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([8, 8, 352, 224], outline=(255, 255, 255), width=12)
    _lines(d, [("WARD LINEN", 34), ("MORTUARY", 50), ("No. 6", 36)], 360, 40, 194, (255, 255, 255), "arialbd.ttf")
    _save_decal(im, "w2_shroud_stamp", blur=1.4, shrink=4)
    W_, H_ = 400, 736
    im = Image.new("RGB", (W_, H_), (214, 186, 128))
    d = ImageDraw.Draw(im)
    d.ellipse([W_ / 2 - 44, 30, W_ / 2 + 44, 118], fill=(176, 150, 96))
    d.ellipse([W_ / 2 - 20, 54, W_ / 2 + 20, 94], fill=(40, 32, 22))
    d.text((W_ / 2, 172), "MORGUE", font=_font("arialbd.ttf", 64), fill=ink, anchor="mm")
    d.line([24, 214, W_ - 24, 214], fill=ink, width=4)
    hand = (32, 38, 84)
    for i, (lab, val) in enumerate((("NAME", "UNKNOWN"), ("WARD", "B - 4"), ("No.", "0417"), ("DATE", "23 / XI"))):
        y = 286 + i * 112
        d.text((26, y - 30), lab, font=_font("arialbd.ttf", 30), fill=ink, anchor="lm")
        d.text((40, y + 18), val, font=_font("Inkfree.ttf", 64), fill=hand, anchor="lm")
        d.line([22, y + 54, W_ - 22, y + 54], fill=ink, width=3)
    _save_decal(im, "w2_toe_tag", blur=0.8)

    # ---------------- winch
    W_, H_ = 880, 600
    im = Image.new("RGB", (W_, H_), (236, 232, 220))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W_, 168], fill=red)
    d.rectangle([22, 22, W_ - 22, H_ - 22], outline=ink, width=8)
    d.text((W_ / 2, 96), "DANGER", font=_font("arialbd.ttf", 118), fill=(240, 236, 226), anchor="mm")
    _lines(d, [("EVACUATION  HOIST", 62), ("KEEP CLEAR OF ROPE", 46), ("DO NOT RELEASE PAWL", 46), ("UNDER LOAD", 46),
               ("S.W.L.  500 kg", 52)], W_, 186, H_ - 36, ink)
    _save_decal(im, "w2_placard_winch")
    brass_plate("w2_plate_winch", [("HAND  WINCH  No. 4", 66), ("RATIO  4 : 1      S.W.L.  500 kg", 42),
                                   ("ASYLUM  WORKS   1957", 44)], (720, 330))
    mask("w2_cast_winch", [("4 : 1", 230)], (640, 300), "arialbd.ttf", 1.6)
    mask("w2_st_winch", [("GATE  B", 150)], (900, 200))
    im = Image.new("RGB", (512, 512), (0, 0, 0))
    d = ImageDraw.Draw(im)
    d.arc([60, 60, 452, 452], 200, 340, fill=(255, 255, 255), width=46)
    d.polygon([(408, 118), (470, 232), (346, 214)], fill=(255, 255, 255))
    d.text((256, 330), "WIND", font=_font("STENCIL.TTF", 104), fill=(255, 255, 255), anchor="mm")
    _save_decal(im, "w2_st_wind", blur=1.4)

    # ---------------- medkit
    W_ = 600
    im = Image.new("RGB", (W_, W_), (0, 0, 0))
    d = ImageDraw.Draw(im)
    a, b = 0.36 * W_, 0.64 * W_
    d.rectangle([a, 0.10 * W_, b, 0.90 * W_], fill=(255, 255, 255))
    d.rectangle([0.10 * W_, a, 0.90 * W_, b], fill=(255, 255, 255))
    _save_decal(im, "w2_cross", blur=1.2)
    mask("w2_st_firstaid", [("FIRST  AID", 150)], (1200, 200), "arialbd.ttf", 1.2)
    W_, H_ = 1000, 640
    im = Image.new("RGB", (W_, H_), (226, 216, 186))
    d = ImageDraw.Draw(im)
    d.rectangle([16, 16, W_ - 16, H_ - 16], outline=ink, width=6)
    d.rectangle([40, 40, 140, 140], fill=MED_CROSS_RGB)
    d.rectangle([40, 76, 140, 104], fill=(226, 216, 186))
    d.rectangle([76, 40, 104, 140], fill=(226, 216, 186))
    d.text((170, 92), "FIRST AID  -  WARD B", font=_font("arialbd.ttf", 56), fill=ink, anchor="lm")
    d.line([40, 170, W_ - 40, 170], fill=ink, width=4)
    rows = [("GAUZE ROLLS", "6"), ("TINCT. IODINE", "1"), ("SURGICAL SPIRIT", "1"), ("BANDAGE SCISSORS", "1"),
            ("ADHESIVE PLASTER", "2"), ("TRIANGULAR BANDAGE", "2")]
    f_row = _font("courbd.ttf", 38)
    for i, (s_, n_) in enumerate(rows):
        y = 214 + i * 56
        d.text((60, y), s_, font=f_row, fill=ink, anchor="lm")
        d.text((W_ - 120, y), n_, font=f_row, fill=ink, anchor="lm")
        x0 = 60 + d.textlength(s_, font=f_row) + 22          # dot leaders tie each count to its line at any angle
        for xx in range(int(x0), W_ - 140, 20):
            d.ellipse([xx - 3, y + 7, xx + 3, y + 13], fill=ink)
    d.text((60, H_ - 56), "CHECKED", font=_font("arialbd.ttf", 34), fill=ink, anchor="lm")
    d.text((260, H_ - 62), "11/22  - ok", font=_font("Inkfree.ttf", 52), fill=(36, 42, 90), anchor="lm")
    _save_decal(im, "w2_card_medkit")
    for name, title, sub, col in (("w2_lab_iodine", "TINCTURE", "OF IODINE 2%", (196, 172, 116)),
                                  ("w2_lab_spirit", "SURGICAL", "SPIRIT", (214, 206, 186))):
        W_, H_ = 640, 360
        im = Image.new("RGB", (W_, H_), col)
        d = ImageDraw.Draw(im)
        d.rectangle([10, 10, W_ - 10, H_ - 10], outline=ink, width=6)
        d.text((W_ / 2, 92), title, font=_font("georgiab.ttf", 74), fill=ink, anchor="mm")
        d.text((W_ / 2, 170), sub, font=_font("georgiab.ttf", 50), fill=ink, anchor="mm")
        d.rectangle([40, 222, W_ - 40, 300], fill=red)
        d.text((W_ / 2, 262), "POISON - EXTERNAL USE", font=_font("arialbd.ttf", 36), fill=(236, 226, 200), anchor="mm")
        _save_decal(im, name)
    W_, H_ = 900, 200
    im = Image.new("RGB", (W_, H_), (196, 40, 32))
    d = ImageDraw.Draw(im)
    d.text((W_ / 2, H_ / 2), "ADHESIVE  PLASTER", font=_font("arialbd.ttf", 84), fill=(240, 232, 214), anchor="mm")
    _save_decal(im, "w2_lab_tape")

    # ---------------- radio
    W_, H_ = 1600, 360
    im = Image.new("RGB", (W_, H_), (242, 226, 182))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W_, H_], outline=(60, 50, 40), width=10)
    for k in range(0, 39):
        x = 80 + k * (W_ - 160) / 38
        big = k % 5 == 0
        d.line([x, 150, x, 150 - (70 if big else 38)], fill=(40, 34, 28), width=6 if big else 3)
        if big:
            d.text((x, 196), str(136 + k), font=_font("arialbd.ttf", 54), fill=(40, 34, 28), anchor="mm")
    d.line([60, 152, W_ - 60, 152], fill=(40, 34, 28), width=5)
    for k, ch in enumerate(("1", "2", "3", "4", "5", "6", "7", "8", "9")):
        x = 120 + k * (W_ - 240) / 8
        d.ellipse([x - 26, 246, x + 26, 298], outline=(150, 30, 22), width=5)
        d.text((x, 272), ch, font=_font("arialbd.ttf", 38), fill=(150, 30, 22), anchor="mm")
    d.text((W_ - 90, 62), "MHz", font=_font("arialbd.ttf", 44), fill=(40, 34, 28), anchor="mm")
    d.text((96, 62), "VHF", font=_font("arialbd.ttf", 44), fill=(40, 34, 28), anchor="mm")
    _save_decal(im, "w2_dial_radio", blur=0.7)
    W_, H_ = 1600, 540
    im = Image.new("RGB", (W_, H_), (0, 0, 0))
    d = ImageDraw.Draw(im)
    # bottom-row legends sit low enough that the 17 mm knobs never hide them from a standing eye height
    for u, v, s_, px in ((0.105, 0.905, "VOLUME", 44), (0.300, 0.905, "SQUELCH", 44), (0.86, 0.905, "CHANNEL", 44),
                         (0.585, 0.905, "PWR", 40), (0.685, 0.905, "TX", 40), (0.585, 0.64, "MIC", 40)):
        d.text((u * W_, v * H_), s_, font=_font("arialbd.ttf", px), fill=(255, 255, 255), anchor="mm")
    d.text((0.035 * W_, 0.10 * H_), "DISPATCH  DX - 40", font=_font("arialbd.ttf", 54), fill=(255, 255, 255), anchor="lm")
    d.text((0.965 * W_, 0.10 * H_), "VHF - FM", font=_font("arialbd.ttf", 54), fill=(255, 255, 255), anchor="rm")
    _save_decal(im, "w2_face_radio", blur=0.9)
    W_, H_ = 720, 480
    im = Image.new("RGB", (W_, H_), (222, 214, 186))
    d = ImageDraw.Draw(im)
    d.rectangle([12, 12, W_ - 12, H_ - 12], outline=ink, width=5)
    d.text((W_ / 2, 60), "CHANNELS", font=_font("arialbd.ttf", 52), fill=ink, anchor="mm")
    d.line([30, 100, W_ - 30, 100], fill=ink, width=4)
    for i, s_ in enumerate(("1   FIRE", "2   AMBULANCE", "3   WARD B", "4   PLANT")):
        d.text((50, 146 + i * 62), s_, font=_font("courbd.ttf", 44), fill=ink, anchor="lm")
    d.text((50, 410), "9   EVAC  !!", font=_font("Inkfree.ttf", 66), fill=(150, 26, 20), anchor="lm")
    _save_decal(im, "w2_card_radio")
    W_, H_ = 840, 300
    im = Image.new("RGB", (W_, H_), (20, 20, 21))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, W_ - 10, H_ - 10], outline=(214, 210, 196), width=6)
    _lines(d, [("TRANSCEIVER,  VHF - FM", 48), ("MODEL DX - 40", 70), ("136 - 174 MHz    25 W    13.8 V DC", 34)],
           W_, 28, H_ - 28, (214, 210, 196))
    _save_decal(im, "w2_plate_radio")

    # ---------------- generator
    mask("w2_st_gen", [("GENERATOR", 150), ("DIESEL  5 kW", 96)], (940, 300))
    mask("w2_st_diesel", [("DIESEL", 150), ("ONLY", 110)], (640, 320))
    W_, H_ = 900, 420
    im = Image.new("RGB", (W_, H_), (20, 20, 21))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, W_ - 10, H_ - 10], outline=(214, 210, 196), width=6)
    _lines(d, [("GENERATOR SET, DIESEL ENGINE DRIVEN", 40), ("5 kW   120 / 240 V AC   60 Hz", 50),
               ("1 PHASE    0.8 PF    3600 RPM", 40), ("SER. No.  FG - 2217", 46)], W_, 30, H_ - 30, (214, 210, 196))
    _save_decal(im, "w2_plate_gen")
    W_, H_ = 600, 600
    im = Image.new("RGB", (W_, H_), (236, 230, 210))
    d = ImageDraw.Draw(im)
    cx, cy, r_ = W_ / 2, W_ * 0.62, W_ * 0.42
    for k in range(0, 31):
        a = math.radians(155 - 130 * k / 30)
        big = k % 5 == 0
        r0 = r_ - (46 if big else 24)
        col = red if k >= 25 else ink
        d.line([cx + math.cos(a) * r0, cy - math.sin(a) * r0, cx + math.cos(a) * r_, cy - math.sin(a) * r_], fill=col,
               width=7 if big else 4)
        if k % 10 == 0:
            d.text((cx + math.cos(a) * (r_ - 92), cy - math.sin(a) * (r_ - 92)), str(k * 10), font=_font("arialbd.ttf", 46),
                   fill=col, anchor="mm")
    d.text((cx, cy + 56), "AC VOLTS", font=_font("arialbd.ttf", 50), fill=ink, anchor="mm")
    a = math.radians(155 - 130 * 0.04)
    d.line([cx, cy, cx + math.cos(a) * (r_ - 10), cy - math.sin(a) * (r_ - 10)], fill=(20, 18, 16), width=8)
    d.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], fill=(20, 18, 16))
    _save_decal(im, "w2_gauge_volt")
    W_, H_ = 600, 600
    im = Image.new("RGB", (W_, H_), (20, 20, 22))
    d = ImageDraw.Draw(im)
    d.text((W_ / 2, 150), "HOURS", font=_font("arialbd.ttf", 60), fill=(220, 216, 200), anchor="mm")
    for i, ch in enumerate("04173"):
        x0 = 60 + i * 98
        d.rectangle([x0, 250, x0 + 86, 380], fill=(230, 226, 212) if i < 4 else (180, 34, 26))
        d.text((x0 + 43, 316), ch, font=_font("arialbd.ttf", 96), fill=(20, 20, 22) if i < 4 else (240, 236, 222),
               anchor="mm")
    _save_decal(im, "w2_gauge_hours")
    W_, H_ = 800, 520
    im = Image.new("RGB", (W_, H_), (230, 190, 40))
    d = ImageDraw.Draw(im)
    d.rectangle([14, 14, W_ - 14, H_ - 14], outline=(20, 18, 16), width=12)
    d.polygon([(400, 50), (520, 260), (280, 260)], outline=(20, 18, 16), width=14)
    d.polygon([(410, 96), (360, 190), (404, 186), (378, 246), (452, 152), (408, 156)], fill=(20, 18, 16))
    _lines(d, [("DANGER", 92), ("HIGH VOLTAGE", 70)], W_, 290, H_ - 30, (20, 18, 16))
    _save_decal(im, "w2_warn_hv")
    print("decals ->", DECAL_DIR, len([f for f in os.listdir(DECAL_DIR) if f.startswith("w2_")]))


# =====================================================================================================================
# System Python: JPEG packing, survey, contact sheets, manifest
# =====================================================================================================================
def _glb_read(path):
    raw = open(path, "rb").read()
    jl = struct.unpack_from("<I", raw, 12)[0]
    js = json.loads(raw[20:20 + jl])
    b0 = 20 + jl + 8
    return js, raw[b0:b0 + struct.unpack_from("<I", raw, 20 + jl)[0]]


def _glb_write(path, js, blobs):
    out = bytearray()
    for i, bv in enumerate(js["bufferViews"]):
        while len(out) % 4:
            out += b"\0"
        bv["byteOffset"] = len(out)
        bv["byteLength"] = len(blobs[i])
        out += blobs[i]
    while len(out) % 4:
        out += b"\0"
    js["buffers"][0]["byteLength"] = len(out)
    jb = json.dumps(js, separators=(",", ":")).encode("utf-8")
    jb += b" " * ((4 - len(jb) % 4) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(jb) + 8 + len(out)))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A) + jb)
        f.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def stage_pack(names, argv):
    """Re-encode every embedded map from its lossless bake, stepping quality down to the budget. Normal and ORM maps
    keep full chroma (their channels are data); no metadata blocks (Godot's JPEG loader rejects Blender's)."""
    import io
    from PIL import Image
    folder = _opt(argv, "--models", MODELS)
    ladder = [(92, 93, 90), (90, 92, 88), (88, 90, 85), (86, 88, 82), (84, 86, 80), (82, 84, 78), (80, 82, 75),
              (76, 80, 72), (72, 76, 68)]
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            continue
        js, bin_ = _glb_read(path)
        blobs = [bin_[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in js["bufferViews"]]
        srcs = {}
        for img in js.get("images", []):
            png = os.path.join(TEX_DIR, img["name"] + ".png")
            if os.path.isfile(png) and "bufferView" in img:
                srcs[img["bufferView"]] = (img["name"], Image.open(png).convert("RGB"))
        budget = NOTES[name].get("max_kb", 2600) * 1024
        for qa, qn, qo in ladder:
            for bv, (nm, im) in srcs.items():
                buf = io.BytesIO()
                if nm.endswith(("_albedo", "_emissive")):
                    im.save(buf, "JPEG", quality=qa, optimize=True)
                else:
                    im.save(buf, "JPEG", quality=qn if nm.endswith("_normal") else qo, optimize=True, subsampling=0)
                blobs[bv] = buf.getvalue()
            if sum(len(b) for b in blobs) + 4096 <= budget:
                break
        for img in js.get("images", []):
            if img.get("bufferView") in srcs:
                img["mimeType"] = "image/jpeg"
        _glb_write(path, js, blobs)
        print("PACK %s %.2f MB (albedo q%d, normal q%d, orm q%d, %d maps)" % (
            name, os.path.getsize(path) / 1048576.0, qa, qn, qo, len(srcs)))


def _quat_apply(q, v):
    import numpy as np
    x, y, z, w = q
    u = np.array([x, y, z], np.float64)
    t = 2.0 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def _glb_survey(path):
    """Measure a GLB from its own JSON and buffers: per-node pivot, rotation, triangles, morphs and the exact bbox."""
    import io
    import numpy as np
    from PIL import Image
    js, bin_ = _glb_read(path)
    nodes, lo, hi, tris_all, verts_all = [], np.full(3, 1e9), np.full(3, -1e9), 0, 0
    for nd in js.get("nodes", []):
        if "mesh" not in nd:
            continue
        t = np.array(nd.get("translation", [0, 0, 0]), np.float64)
        q = nd.get("rotation", [0, 0, 0, 1])
        tris = verts = 0
        nlo, nhi = np.full(3, 1e9), np.full(3, -1e9)
        mesh = js["meshes"][nd["mesh"]]
        for prim in mesh["primitives"]:
            acc = js["accessors"][prim["attributes"]["POSITION"]]
            bv = js["bufferViews"][acc["bufferView"]]
            off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            pos = np.frombuffer(bin_, np.float32, acc["count"] * 3, off).reshape(-1, 3).astype(np.float64)
            w = _quat_apply(q, pos) + t
            nlo, nhi = np.minimum(nlo, w.min(0)), np.maximum(nhi, w.max(0))
            verts += acc["count"]
            tris += (js["accessors"][prim["indices"]]["count"] if "indices" in prim else acc["count"]) // 3
        lo, hi = np.minimum(lo, nlo), np.maximum(hi, nhi)
        tris_all += tris
        verts_all += verts
        s_ = math.sqrt(max(0.0, 1.0 - min(1.0, q[3] * q[3])))
        ang = 2.0 * math.degrees(math.acos(max(-1.0, min(1.0, q[3]))))
        axis = [round(q[i] / s_, 4) for i in range(3)] if s_ > 1e-6 else [0.0, 1.0, 0.0]
        prim0 = mesh["primitives"][0]
        nodes.append(dict(name=nd.get("name", "?"), pivot=[round(float(v), 4) for v in t],
                          rotation_quat_xyzw=[round(float(v), 5) for v in q], rotation_axis=axis,
                          rotation_deg=round(ang if ang <= 180.0 else ang - 360.0, 2), triangles=tris, vertices=verts,
                          surfaces=len(mesh["primitives"]), morph_targets=mesh.get("extras", {}).get("targetNames", []),
                          vertex_colors="COLOR_0" in prim0["attributes"],
                          bbox_min=[round(float(v), 4) for v in nlo], bbox_max=[round(float(v), 4) for v in nhi]))
    images = []
    for im in js.get("images", []):
        bv = js["bufferViews"][im["bufferView"]]
        blob = bin_[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        w, h = Image.open(io.BytesIO(blob)).size
        images.append(dict(name=im.get("name", "?"), mime=im.get("mimeType"), w=w, h=h, bytes=len(blob)))
    mats = []
    for m in js.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        mats.append(dict(name=m.get("name"), albedo="baseColorTexture" in pbr, orm="metallicRoughnessTexture" in pbr,
                         normal="normalTexture" in m, occlusion="occlusionTexture" in m,
                         emission="emissiveTexture" in m, double_sided=bool(m.get("doubleSided"))))
    return dict(nodes=nodes, triangles=tris_all, vertices=verts_all, bbox_min=[round(float(v), 4) for v in lo],
                bbox_max=[round(float(v), 4) for v in hi], size_xyz=[round(float(v), 4) for v in hi - lo],
                images=images, materials=mats)


def _legacy_bbox(name):
    lp = os.path.join(LEGACY_DIR, "legacy_measure.json")
    if not os.path.isfile(lp):
        return None
    ent = json.load(open(lp)).get("prop_campaign_%s.glb" % name)
    return None if ent is None else (ent["bbox_min_game"], ent["bbox_max_game"], ent["bytes"],
                                     sum(o.get("tris", 0) for o in ent["objects"]))


def stage_sheet(names, argv):
    """wave2_props_preview.jpg (studio 3/4 + warm torch close-up of every prop, then the before/after strip of the four
    upgrades), wave2_before_after.jpg (the strip alone) and wave2_props_manifest.json."""
    import datetime
    from PIL import Image, ImageDraw
    folder = _opt(argv, "--models", MODELS)
    rp = os.path.join(WORK, "integrity_report.json")
    integ = json.load(open(rp)) if os.path.isfile(rp) else {}
    vp = os.path.join(RENDER_DIR, "verify_report.json")
    ver = json.load(open(vp)) if os.path.isfile(vp) else {}
    sp = os.path.join(WORK, "shroud_build.json")
    shb = json.load(open(sp)) if os.path.isfile(sp) else {}
    man = dict(generated=datetime.datetime.now().isoformat(timespec="seconds"),
               generator="tools/overnight_blender_wave2.py (Blender 5.3 + env_props_kit; Cycles cloth for the shrouds)",
               convention="glTF / Godot: metres, +Y up, front faces +Z. Node pivots are the node origins; animate "
                          "rotation only. bbox / triangles / node pivots are measured from each GLB.",
               preview=PREVIEW, before_after=BEFORE_AFTER, props={})
    survey = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            continue
        sv = _glb_survey(path)
        survey[name] = sv
        nt = NOTES[name]
        nodes = []
        for n in sv["nodes"]:
            d_ = dict(n)
            d_["animated"] = n["name"] in nt["nodes"]
            if d_["animated"]:
                d_["notes"] = nt["nodes"][n["name"]]
            nodes.append(d_)
        ent = dict(title=nt["title"], path=os.path.relpath(path, REPO).replace("\\", "/"),
                   kind="in-place upgrade" if name in UPGRADED else "new",
                   file_bytes=os.path.getsize(path), file_mb=round(os.path.getsize(path) / 1048576.0, 3),
                   triangles=sv["triangles"], vertices=sv["vertices"], bbox_min=sv["bbox_min"], bbox_max=sv["bbox_max"],
                   size_xyz=sv["size_xyz"], origin=nt.get("origin", ""), pivot=nt["pivot"],
                   animated_nodes=list(nt["nodes"].keys()), blend_shapes=nt.get("morphs", []), nodes=nodes,
                   materials=sv["materials"], textures=sv["images"], anchors=nt["anchors"], placement=nt["placement"],
                   collider_hint=nt.get("collider_hint"),
                   renders=dict(studio=os.path.join(RENDER_DIR, name + "_studio.png"),
                                beam=os.path.join(RENDER_DIR, name + "_beam.png")))
        if os.path.isfile(os.path.join(RENDER_DIR, name + "_detail.png")):
            ent["renders"]["detail"] = os.path.join(RENDER_DIR, name + "_detail.png")
        lb = _legacy_bbox(name)
        if lb is not None:
            lmin, lmax, lbytes, ltris = lb
            lsz = [b - a for a, b in zip(lmin, lmax)]
            ent["legacy"] = dict(bbox_min=lmin, bbox_max=lmax, size_xyz=[round(v, 4) for v in lsz], file_bytes=lbytes,
                                 triangles=ltris,
                                 size_change_pct=[round(100.0 * (n_ - o_) / o_, 1) for n_, o_ in zip(sv["size_xyz"], lsz)],
                                 min_shift=[round(n_ - o_, 4) for n_, o_ in zip(sv["bbox_min"], lmin)],
                                 max_shift=[round(n_ - o_, 4) for n_, o_ in zip(sv["bbox_max"], lmax)])
            ent["renders"]["before"] = os.path.join(RENDER_DIR, name + "_before.png")
            ent["renders"]["after"] = os.path.join(RENDER_DIR, name + "_after.png")
        if name in SHROUDS and shb:
            key = name.replace("shroud_", "")
            ent["shroud_build"] = dict(grid=shb.get("grid"), pieces=shb.get("pieces", {}).get(key),
                                       heap_fit_scale=shb.get("heap_fit_scale"), limb_gain=shb.get("limb_gain"))
        if name in integ:
            ent["integrity"] = {k: integ[name][k] for k in ("ok", "errors", "warnings") if k in integ[name]}
        if name in ver:
            ent["render_check"] = {k: ver[name][k] for k in ("backfacing_px", "frontfacing_px", "untextured",
                                                             "double_sided_cloth") if k in ver[name]}
        man["props"][name] = ent
    json.dump(man, open(MANIFEST, "w"), indent=1)
    print("manifest:", MANIFEST)

    def label(sheet, d, x0, y0, w, text, size=19):
        ov = Image.new("RGBA", (w, 34), (0, 0, 0, 150))
        sheet.paste(ov, (x0, y0), ov)
        d.text((x0 + 14, y0 + 17), text, font=_font("arialbd.ttf", size), fill=(240, 236, 224), anchor="lm")

    cw, ch, head = 640, 480, 70
    rows = (len(names) + 1) // 2
    ups = [n for n in names if n in UPGRADED]
    strip_rows = (len(ups) + 1) // 2
    strip_head = 64
    dets = [n for n in names if NOTES[n]["view"].get("detail")
            and os.path.isfile(os.path.join(RENDER_DIR, n + "_detail.png"))]
    det_rows, det_head = (len(dets) + 3) // 4, 64
    det_h = det_head + det_rows * ch if dets else 0
    H_ = head + rows * ch + det_h + (strip_head + strip_rows * ch if ups else 0)
    sheet = Image.new("RGB", (4 * cw, H_), (24, 24, 26))
    d = ImageDraw.Draw(sheet)
    d.text((24, head / 2), "DEADCAM: BLACKOUT  -  Wave 2C campaign props   |   left: bright studio 3/4   right: warm "
           "bodycam torch in the dark   |   Blender 5.3 Cycles, re-imported GLBs (shrouds in their in-game tint)",
           font=_font("arialbd.ttf", 25), fill=(232, 228, 216), anchor="lm")
    for i, name in enumerate(names):
        r, c = divmod(i, 2)
        for j, kind in enumerate(("studio", "beam")):
            p_ = os.path.join(RENDER_DIR, "%s_%s.png" % (name, kind))
            x0, y0 = (2 * c + j) * cw, head + r * ch
            if os.path.isfile(p_):
                sheet.paste(Image.open(p_).convert("RGB").resize((cw, ch), Image.LANCZOS), (x0, y0))
        if name in survey:
            sv = survey[name]
            lab = "%s%s   %.2f MB   %s tris   %.2f x %.2f x %.2f m%s" % (
                "prop_campaign_%s.glb" % name, "  (upgrade)" if name in UPGRADED else "  (new)",
                os.path.getsize(glb_path(name, folder)) / 1048576.0, format(sv["triangles"], ","), sv["size_xyz"][0],
                sv["size_xyz"][1], sv["size_xyz"][2],
                ("   nodes: " + ", ".join(NOTES[name]["nodes"].keys())) if NOTES[name]["nodes"] else
                ("   blend shape: slid" if NOTES[name].get("morphs") else ""))
            label(sheet, d, 2 * c * cw, head + r * ch + ch - 34, 2 * cw, lab)
    if len(names) % 2:
        x0, y0 = 2 * cw, head + (rows - 1) * ch
        lines_ = ["Every prop: baked albedo + normal + ORM (<= 1024 px JPEG, embedded),",
                  "named child nodes on their pivots (wave2_props_manifest.json).",
                  "Upgrades keep the shipped origin, facing and footprint;",
                  "the shrouds keep CampaignShroud's one-surface + 'slid' contract.",
                  "Re-import integrity check: integrity_report.json."]
        for k, s_ in enumerate(lines_):
            d.text((x0 + 40, y0 + 140 + k * 40), s_, font=_font("arial.ttf", 24), fill=(200, 196, 186), anchor="lm")
    if dets:
        y_d = head + rows * ch
        d.text((24, y_d + det_head / 2), "DETAIL CLOSE-UPS   -   the same warm torch, leaning in (the winch with its "
               "crank wheel hidden to show the drum, rope and gear case)", font=_font("arialbd.ttf", 25),
               fill=(232, 228, 216), anchor="lm")
        for i, name in enumerate(dets):
            r, c = divmod(i, 4)
            x0, y0 = c * cw, y_d + det_head + r * ch
            sheet.paste(Image.open(os.path.join(RENDER_DIR, name + "_detail.png")).convert("RGB").resize(
                (cw, ch), Image.LANCZOS), (x0, y0))
            label(sheet, d, x0, y0 + ch - 34, cw, "%s  -  close-up" % name)
    if ups:
        y_s = head + rows * ch + det_h
        d.text((24, y_s + strip_head / 2), "BEFORE  vs  AFTER   -   shipped GLB (left of each pair) and its in-place "
               "upgrade (right), same camera and light", font=_font("arialbd.ttf", 25), fill=(232, 228, 216), anchor="lm")
        strip = Image.new("RGB", (4 * cw, strip_head + strip_rows * ch), (24, 24, 26))
        ds = ImageDraw.Draw(strip)
        ds.text((24, strip_head / 2), "BEFORE  vs  AFTER   -   shipped GLB (left of each pair) and its in-place upgrade "
                "(right), same camera and light", font=_font("arialbd.ttf", 25), fill=(232, 228, 216), anchor="lm")
        for i, name in enumerate(ups):
            r, c = divmod(i, 2)
            for j, tag in enumerate(("before", "after")):
                p_ = os.path.join(RENDER_DIR, "%s_%s.png" % (name, tag))
                x0 = (2 * c + j) * cw
                if os.path.isfile(p_):
                    im = Image.open(p_).convert("RGB").resize((cw, ch), Image.LANCZOS)
                    sheet.paste(im, (x0, y_s + strip_head + r * ch))
                    strip.paste(im, (x0, strip_head + r * ch))
                lb = _legacy_bbox(name)
                if tag == "before" and lb is not None:
                    txt = "BEFORE  %s   %.2f MB   %s tris" % (name, lb[2] / 1048576.0, format(lb[3], ","))
                elif name in survey:
                    txt = "AFTER  %s   %.2f MB   %s tris" % (name, os.path.getsize(glb_path(name, folder)) / 1048576.0,
                                                             format(survey[name]["triangles"], ","))
                else:
                    txt = tag
                label(sheet, d, x0, y_s + strip_head + r * ch + ch - 34, cw, txt)
                label(strip, ds, x0, strip_head + r * ch + ch - 34, cw, txt)
        strip.save(BEFORE_AFTER, "JPEG", quality=90, optimize=True)
        print("before/after:", BEFORE_AFTER, strip.size)
    sheet.save(PREVIEW, "JPEG", quality=90, optimize=True)
    print("preview:", PREVIEW, sheet.size)


def stage_all(names, argv):
    """decals -> shrouds + build -> pack -> verify -> legacy before/after -> inspect -> sheet + manifest."""
    py, me = sys.executable, os.path.abspath(__file__)
    out = _opt(argv, "--out", MODELS)
    extra = [a for a in ("--nocache", "--resim") if a in argv]
    blender = [BLENDER, "-b", "--factory-startup", "-P", me, "--"]
    hard = [n for n in names if n in HARD]
    cmds = [[py, me, "decals"]]
    if any(n in SHROUDS for n in names):
        cmds.append(blender + ["shrouds", "--out", out] + extra)
    if hard:
        cmds.append(blender + ["build"] + hard + ["--out", out] + extra)
    cmds += [[py, me, "pack"] + names + ["--models", out], blender + ["verify"] + names + ["--models", out],
             blender + ["legacy"] + [n for n in names if n in UPGRADED] + ["--models", out],
             blender + ["inspect"] + names + ["--models", out], [py, me, "sheet"] + names + ["--models", out]]
    for cmd in cmds:
        print(">>", " ".join(cmd[-6:]))
        subprocess.run(cmd, check=True)


# =====================================================================================================================
# Stages
# =====================================================================================================================
def _opt(argv, key, default=None):
    return argv[argv.index(key) + 1] if key in argv else default


def main():
    argv = (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if IN_BLENDER else sys.argv[1:]
    try:
        sys.stdout.reconfigure(line_buffering=True)
    except Exception:
        pass
    stage = argv[0] if argv else ("build" if IN_BLENDER else "all")
    names = [a for a in argv[1:] if a in PROPS] or list(PROPS)
    if IN_BLENDER:
        table = {"shrouds": lambda: stage_shrouds(argv), "build": lambda: stage_build(names, argv),
                 "verify": lambda: stage_verify(names, argv), "inspect": lambda: stage_inspect(names, argv),
                 "legacy": lambda: stage_legacy(argv)}
    else:
        table = {"decals": stage_decals, "pack": lambda: stage_pack(names, argv),
                 "sheet": lambda: stage_sheet(names, argv), "all": lambda: stage_all(names, argv)}
    if stage not in table:
        raise SystemExit("unknown stage: " + stage)
    table[stage]()


# @@TAIL@@
main()
