#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - M2-2 pattern flamethrower gun viewmodel (Blender 5.3 headless).

    blender -b -P tools/build_flamethrower.py -- [--out DIR] [--nocache] [--samples N]

Builds assets/models/weapon_flamethrower.glb with the photoreal prop pipeline in tools/env_props_kit.py (Cycles data
bakes + numpy wear compositing -> 1024px albedo / normal / ORM per atlas). Two atlases: "steel" (receiver, perforated
heat-shield shroud, barrel, nozzle diffuser, carry handle, bands) and "fit" (brass gauge + regulator + unions, braided
fuel hose, walnut grip, rubber foregrip sleeve, dial face).

Coordinates are the weapon rig's own (metres, +Y up, muzzle toward -Z), identical to the previous model so the
cloned first-person arms seat unchanged:
  * muzzle (WEAPONS[16].muzzle)       (0, 0.028, -0.68)  - nozzle bore axis y = 0.028
  * right hand (pistol grip)          fingers wrap at about (0.01, -0.12, -0.02)
  * left hand (front valve grip)      cups a ~0.03 m cylinder at about (0.03, -0.064, -0.35)
  * pilot flame (_ensure_flamer_pilot) sits just ahead of the muzzle at (0, 0.040, -0.705), on the igniter prong
Texture sources: tools/gen_env_prop_sources.py (tiles) plus the dial_fuel decal in the same scratch decal folder.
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
from env_props_kit import (IRON, BRASS, STEEL, WOOD, RUBBER, DECAL, T, R, V, orient, round_path, ss, PI)

AX_Y = 0.028          # nozzle / barrel axis height
Z_MUZ = -0.68         # muzzle face
SH_R = 0.034          # heat-shield outer radius
SH_Z0, SH_Z1 = -0.262, -0.598   # shroud rear / front


def along_z(z0, y=AX_Y, x=0.0):
    """Lathe frame: local +Y (profile h) runs toward the muzzle (-Z), starting at z0."""
    return T(x, y, z0) @ R('X', -90)


def basis_to(z_dir, up=(0, 1, 0), pos=(0, 0, 0)):
    """Matrix taking local +Z to z_dir (local +Y kept as close to `up` as possible)."""
    z = Vector(z_dir).normalized()
    x = Vector(up).cross(z)
    if x.length < 1e-6:
        x = Vector((1, 0, 0))
    x.normalize()
    y = z.cross(x).normalized()
    return Matrix(((x.x, y.x, z.x, pos[0]), (x.y, y.y, z.y, pos[1]), (x.z, y.z, z.z, pos[2]), (0, 0, 0, 1)))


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


def perforated_shroud(part):
    """Steel heat-shield jacket with real punched circular cooling vents (exact boolean)."""
    L = SH_Z1 - SH_Z0
    zc = (SH_Z0 + SH_Z1) * 0.5
    tb = bmesh.new()
    bmesh.ops.create_cone(tb, cap_ends=True, segments=72, radius1=SH_R, radius2=SH_R, depth=abs(L),
                          matrix=T(0, AX_Y, zc))
    outer = obj_from_bm("sh_outer", tb)
    tb = bmesh.new()
    bmesh.ops.create_cone(tb, cap_ends=True, segments=72, radius1=SH_R - 0.0028, radius2=SH_R - 0.0028,
                          depth=abs(L) + 0.02, matrix=T(0, AX_Y, zc))
    inner = obj_from_bm("sh_inner", tb)
    tb = bmesh.new()
    rows = 10
    cols = 9
    for c in range(cols):
        z = SH_Z0 - 0.038 - c * ((abs(L) - 0.076) / (cols - 1))
        if abs(z - (-0.330)) < 0.018 or abs(z - (-0.530)) < 0.018:
            continue  # leave solid steel under the carry-handle clamp bands
        for r in range(rows):
            a = 2 * PI * (r + 0.5 * (c % 2)) / rows
            if math.sin(a) < -0.55:
                continue  # underside where the valve grip straps sit stays solid
            d = Vector((math.cos(a), math.sin(a), 0.0))
            m = Matrix.Translation(Vector((0, AX_Y, z)) + d * SH_R) @ basis_to(d)
            bmesh.ops.create_cone(tb, cap_ends=True, segments=14, radius1=0.0062, radius2=0.0062, depth=0.016, matrix=m)
    holes = obj_from_bm("sh_holes", tb)
    for cutter in (inner, holes):
        mod = outer.modifiers.new("cut", 'BOOLEAN')
        mod.operation = 'DIFFERENCE'
        mod.solver = 'EXACT'
        mod.object = cutter
        bpy.context.view_layer.objects.active = outer
        bpy.ops.object.modifier_apply(modifier=mod.name)
    res = bm_from_object(outer)
    for ob in (outer, inner, holes):
        bpy.data.objects.remove(ob, do_unlink=True)
    part._absorb(res)


def hose_frames(path, up=(0, 1, 0)):
    """Parallel-transport frames along a polyline (centre, tangent, U, W) - shared by the sweep and the braid texture."""
    P = [Vector(p) for p in path]
    n = len(P)
    tans = []
    for i in range(n):
        t = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
        tans.append(t.normalized())
    U = []
    u = Vector(up)
    for i in range(n):
        u = u - tans[i] * u.dot(tans[i])
        u.normalize()
        U.append(u.copy())
    W = [tans[i].cross(U[i]).normalized() for i in range(n)]
    s = [0.0]
    for i in range(1, n):
        s.append(s[-1] + (P[i] - P[i - 1]).length)
    return P, tans, U, W, s


def resample(pts, step):
    out = [Vector(pts[0])]
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = Vector(a), Vector(b)
        n = max(1, int(math.ceil((b - a).length / step)))
        for k in range(1, n + 1):
            out.append(a.lerp(b, k / n))
    return out


def build():
    P = K.Prop("weapon_flamethrower", ["steel", "fit"], edge_r=0.0028, ao_dist=0.09, cav_dist=0.010, voxel=0.004,
               streak_len=0.05, dust=0.10, seed=31, normal_strength=2.2, max_mb=3.4, min_q=62, uv_margin=0.003,
               samples=24, wood_size=0.65)
    GUN = [0.84, 0.85, 0.90]     # weathered gunmetal tint for the worn steel source
    BLUED = [0.74, 0.76, 0.82]
    rng = random.Random(31)

    # ------------------------------------------------------------------ receiver (rear body)
    rc = P.part(STEEL, atlas=0, col=GUN, rust=0.19, sharp=40)
    rc.lathe([(0.0, 0.0), (0.016, 0.0), (0.024, 0.002), (0.0295, 0.007), (0.031, 0.013), (0.031, 0.040),
              (0.0325, 0.042), (0.0325, 0.050), (0.031, 0.052), (0.031, 0.300), (0.0335, 0.302), (0.0335, 0.322),
              (0.0362, 0.324), (0.0362, 0.338), (0.0, 0.338)], segs=40, m=along_z(0.078))
    # flat trigger-housing frame under the receiver + rear tang
    rc.box(0.024, 0.016, 0.150, m=T(0, -0.006, -0.005), bevel=0.003, segs=2)
    rc.box(0.020, 0.010, 0.040, m=T(0, -0.002, 0.060), bevel=0.0025, segs=2)
    # right-side ignition cocking slot + lever (the slot itself is a sooty recessed channel)
    slot = P.part(IRON, atlas=0, col=[0.30, 0.30, 0.32], rust=0.14, sharp=50)
    slot.box(0.006, 0.012, 0.085, m=T(0.0285, AX_Y + 0.002, -0.150), bevel=0.0015)
    lev = P.part(STEEL, atlas=0, col=BLUED, rust=0.14, sharp=45)
    lev.box(0.010, 0.009, 0.012, m=T(0.0345, AX_Y + 0.002, -0.172), bevel=0.002)
    lev.box(0.020, 0.006, 0.010, m=T(0.0440, AX_Y + 0.002, -0.172) @ R('Z', -8), bevel=0.0018)
    lev.lathe([(0.0, -0.004), (0.0052, -0.004), (0.0058, 0.0), (0.0052, 0.004), (0.0, 0.004)], segs=10,
              m=orient((0.0560, AX_Y + 0.0005, -0.172), (1, 0, 0)))
    # screws along both flanks
    sc = P.part(STEEL, atlas=0, col=[0.42, 0.42, 0.44], rust=0.28, sharp=50)
    for z in (0.040, -0.060, -0.225):
        for sx in (-1, 1):
            sc.hexbolt((sx * 0.0305, AX_Y - 0.012, z), (sx, -0.35, 0), r=0.0032, h=0.0022, washer=False,
                       spin=rng.uniform(0, 1))

    # ------------------------------------------------------------------ perforated heat-shield shroud + inner barrel
    sh = P.part(STEEL, atlas=0, col=BLUED, rust=0.23, sharp=35)
    perforated_shroud(sh)
    collar = P.part(STEEL, atlas=0, col=GUN, rust=0.21, sharp=40)
    collar.lathe([(0.0300, 0.0), (0.0372, 0.0), (0.0380, 0.004), (0.0380, 0.016), (0.0372, 0.020), (0.0300, 0.020)],
                 segs=40, m=along_z(SH_Z0 + 0.006))
    br = P.part(STEEL, atlas=0, col=[0.22, 0.21, 0.21], rust=0.32, sharp=40)
    br.lathe([(0.0148, 0.0), (0.0148, 0.360), (0.0, 0.360)], segs=20, m=along_z(-0.250))

    # ------------------------------------------------------------------ nozzle diffuser (front collar, cone, bore)
    nz = P.part(STEEL, atlas=0, col=GUN, rust=0.24, sharp=35)
    h0 = SH_Z1 + 0.004
    prof = [(0.0300, 0.0), (0.0378, 0.0), (0.0386, 0.004), (0.0386, 0.020), (0.0372, 0.024), (0.0300, 0.030),
            (0.0262, 0.046), (0.0262, 0.062), (0.0290, 0.064), (0.0300, 0.068), (0.0300, 0.078), (0.0284, h0 - Z_MUZ),
            (0.0150, h0 - Z_MUZ), (0.0126, h0 - Z_MUZ - 0.004), (0.0120, 0.040), (0.0, 0.040)]
    nz.lathe(prof, segs=40, m=along_z(h0))
    # diffuser vent slots around the cone (dark recessed blocks)
    for k in range(8):
        a = 2 * PI * k / 8 + PI / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        c = Vector((0, AX_Y, h0 - 0.054)) + d * 0.0262
        nz.box(0.007, 0.0035, 0.012, m=Matrix.Translation(c) @ basis_to((0, 0, 1), up=tuple(d)), bevel=0.0012)
    # igniter housing on the top of the front collar + the prong the pilot flame sits on
    ig = P.part(STEEL, atlas=0, col=[0.40, 0.38, 0.36], rust=0.17, sharp=45)
    ig.lathe([(0.0, 0.0), (0.0068, 0.0), (0.0068, 0.026), (0.0052, 0.030), (0.0, 0.030)], segs=14,
             m=along_z(h0 + 0.010, y=AX_Y + 0.040))
    ig.box(0.010, 0.010, 0.020, m=T(0, AX_Y + 0.034, h0 - 0.004), bevel=0.002)
    prong = [V(0, AX_Y + 0.040, h0 - 0.030), V(0, AX_Y + 0.036, -0.662), V(0, AX_Y + 0.017, -0.697)]
    ig.tube(round_path(prong, 0.008, 4), 0.0022, segs=8)
    ig.lathe([(0.0, -0.002), (0.0034, -0.002), (0.0034, 0.004), (0.0, 0.005)], segs=8,
             m=orient((0, AX_Y + 0.0155, -0.6985), (0, -0.45, -1)))

    # ------------------------------------------------------------------ top carry / heat handle with clamp bands
    hd = P.part(STEEL, atlas=0, col=GUN, rust=0.28, sharp=35)
    for z in (-0.330, -0.530):
        hd.lathe([(0.0336, 0.0), (0.0372, 0.0), (0.0376, 0.002), (0.0376, 0.012), (0.0372, 0.014), (0.0336, 0.014)],
                 segs=40, m=along_z(z + 0.007))
        hd.box(0.014, 0.016, 0.014, m=T(0, AX_Y + 0.040, z), bevel=0.003)
        hd.hexbolt((0.0072, AX_Y + 0.040, z), (1, 0, 0), r=0.0036, h=0.0024, washer=False)
    hpath = round_path([V(0, AX_Y + 0.044, -0.330), V(0, AX_Y + 0.080, -0.352), V(0, AX_Y + 0.084, -0.508),
                        V(0, AX_Y + 0.044, -0.530)], 0.022, 6)
    hd.tube(hpath, 0.0062, segs=12)
    grip_t = P.part(RUBBER, atlas=1, col=[0.30, 0.27, 0.24], sharp=50)
    grip_t.tube([V(0, AX_Y + 0.0835, -0.372), V(0, AX_Y + 0.0855, -0.488)], 0.0088, segs=14)

    # ------------------------------------------------------------------ pistol grip, trigger + guard (right hand)
    # moulded brown bakelite grip panels with cut diamond checkering (see post)
    pg = P.part(RUBBER, atlas=1, col=[0.42, 0.27, 0.18], sharp=40)
    gprof = [(0.004, 0.000), (0.0, 0.010), (0.0, 0.110), (0.003, 0.122), (0.006, 0.126)]
    pg.rrloft(0.029, 0.042, 0.011, [(i, -y) for (i, y) in gprof][::-1], n=4)
    pg.xf(T(0, -0.010, -0.018) @ R('X', -14))
    # grip checkering is part of the wood recipe; a steel grip cap at the base
    gc = P.part(STEEL, atlas=0, col=GUN, rust=0.28, sharp=45)
    gc.box(0.031, 0.006, 0.044, m=T(0, -0.010, -0.018) @ R('X', -14) @ T(0, -0.127, 0), bevel=0.002)
    tg = P.part(STEEL, atlas=0, col=BLUED, rust=0.17, sharp=45)
    tpoly = [(0.0, 0.0), (0.004, 0.0), (0.006, -0.012), (0.004, -0.026), (-0.002, -0.034), (-0.004, -0.032),
             (0.0, -0.022), (0.001, -0.010)]
    tg.extrude(tpoly, 0.006, m=T(0, -0.012, -0.056) @ R('Y', 90), bevel=0.0008)
    guard = round_path([V(0, -0.012, -0.028), V(0, -0.058, -0.031), V(0, -0.060, -0.090), V(0, -0.012, -0.093)],
                       0.012, 5)
    tg.strap(guard, 0.010, 0.0032, up=(0, 0, 1))

    # ------------------------------------------------------------------ front fuel-valve body / foregrip (left hand)
    VY = -0.050
    vb = P.part(STEEL, atlas=0, col=GUN, rust=0.24, sharp=40)
    vb.lathe([(0.0, 0.0), (0.016, 0.0), (0.022, 0.004), (0.024, 0.012), (0.024, 0.222), (0.019, 0.230),
              (0.0, 0.232)], segs=32, m=along_z(-0.232, y=VY))
    sleeve = P.part(RUBBER, atlas=1, col=[0.24, 0.22, 0.20], sharp=40)
    sprof = [(0.0240, 0.0), (0.0284, 0.004)]
    for k in range(13):
        h = 0.010 + k * 0.0115
        sprof += [(0.0292, h), (0.0280, h + 0.0058)]
    sprof += [(0.0292, 0.160), (0.0284, 0.166), (0.0240, 0.170)]
    sleeve.lathe(sprof, segs=36, m=along_z(-0.262, y=VY))
    # straps tying the valve body up to the shroud
    st = P.part(STEEL, atlas=0, col=GUN, rust=0.28, sharp=40)
    for z in (-0.248, -0.448):
        st.box(0.010, AX_Y - VY - 0.020, 0.010, m=T(0, (AX_Y - SH_R + VY + 0.018) * 0.5, z), bevel=0.002)
        st.lathe([(0.0225, -0.006), (0.0262, -0.006), (0.0262, 0.006), (0.0225, 0.006)], segs=28,
                 m=along_z(z, y=VY))
    # brass needle valve + lever on the right of the valve body
    bv = P.part(BRASS, atlas=1, col=[1.0, 0.92, 0.80], sharp=45)
    bv.lathe([(0.0, 0.0), (0.0075, 0.0), (0.0075, 0.010), (0.0095, 0.012), (0.0095, 0.018), (0.0060, 0.020),
              (0.0060, 0.030), (0.0, 0.031)], segs=16, m=orient((0.022, VY, -0.244), (1, 0, 0)))
    bv.box(0.006, 0.040, 0.008, m=T(0.054, VY - 0.014, -0.244) @ R('Z', 18), bevel=0.0018)
    bv.lathe([(0.0, -0.006), (0.006, -0.006), (0.007, 0.0), (0.006, 0.006), (0.0, 0.006)], segs=12,
             m=orient((0.060, VY - 0.034, -0.244), (1, 0, 0)))
    # rigid feed tube: rear union -> along the left flank -> valve body rear
    ft = P.part(STEEL, atlas=0, col=[0.55, 0.53, 0.50], rust=0.21, sharp=35)
    fpath = round_path([V(-0.020, -0.004, 0.070), V(-0.028, -0.006, 0.020), V(-0.030, -0.014, -0.160),
                        V(-0.014, VY + 0.004, -0.222), V(-0.008, VY + 0.002, -0.236)], 0.024, 6)
    ft.tube(fpath, 0.0058, segs=12)

    # ------------------------------------------------------------------ brass pressure gauge + regulator (left/top)
    # on the left flank, low enough that the ADS chest-cam view down the stream stays clear
    G = Vector((-0.060, 0.040, -0.040))
    nG = Vector((-0.78, 0.36, 0.52)).normalized()
    base = Vector((-0.027, 0.038, -0.040))     # on the receiver's left flank
    reg = P.part(BRASS, atlas=1, col=[1.0, 0.94, 0.82], sharp=45)
    # regulator body: cast block on the receiver, hex nut collar, stem up to the gauge case
    reg.box(0.022, 0.016, 0.040, m=Matrix.Translation(base) @ basis_to((0, 0, 1), up=(-0.95, 0.30, 0)), bevel=0.003, segs=2)
    stem_dir = (G - nG * 0.014 - base).normalized()
    reg.lathe([(0.0, 0.0), (0.0082, 0.0), (0.0082, 0.008), (0.0068, 0.010), (0.0068, 0.024), (0.0, 0.024)], segs=14,
              m=orient(tuple(base + stem_dir * 0.004), tuple(stem_dir)))
    reg.lathe([(0.0115, 0.0), (0.0115, 0.009), (0.0, 0.009)], segs=6,
              m=orient(tuple(base + stem_dir * 0.010), tuple(stem_dir), spin=0.3))       # hex nut collar
    # T-handle regulator valve on the side of the block
    reg.lathe([(0.0, 0.0), (0.0042, 0.0), (0.0042, 0.016), (0.0, 0.016)], segs=10,
              m=orient(tuple(base + Vector((-0.010, -0.004, 0.010))), (-0.4, -0.2, 0.9)))
    tv = base + Vector((-0.010, -0.004, 0.010)) + Vector((-0.4, -0.2, 0.9)).normalized() * 0.017
    reg.box(0.030, 0.0052, 0.0052, m=Matrix.Translation(tv) @ basis_to((-0.4, -0.2, 0.9), up=(0, 1, 0)), bevel=0.0015)
    # gauge case (lathe about nG): back dome, cylindrical case, rolled bezel lip
    case = P.part(BRASS, atlas=1, col=[1.0, 0.92, 0.78], sharp=40)
    case.lathe([(0.0, -0.016), (0.018, -0.016), (0.026, -0.012), (0.0296, -0.006), (0.0296, 0.002), (0.0318, 0.003),
                (0.0322, 0.006), (0.0300, 0.0072), (0.0282, 0.0066), (0.0282, 0.0050)], segs=40,
               m=Matrix.Translation(G) @ basis_to(nG, up=(0, 1, 0)) @ R('X', 90))
    dial = P.part(DECAL, atlas=1, img="dial_fuel", kind="dial", w=0.0566, h=0.0566, uvscale=2.6, sharp=60)
    dial.lathe([(0.0283, 0.0), (0.0283, 0.0012), (0.0, 0.0012)], segs=40, m=R('X', 90))
    dial.xf(Matrix.Translation(G + nG * 0.0040) @ basis_to(nG, up=(0, 1, 0)))

    # ------------------------------------------------------------------ rear brass union + braided steel fuel hose
    un = P.part(BRASS, atlas=1, col=[0.95, 0.86, 0.72], sharp=45)
    U0 = Vector((-0.020, -0.004, 0.070))
    un.lathe([(0.0, 0.0), (0.0100, 0.0), (0.0100, 0.012), (0.0125, 0.013), (0.0125, 0.024), (0.0100, 0.025),
              (0.0100, 0.030), (0.0, 0.030)], segs=6, m=orient(tuple(U0), (0, 0, 1), spin=0.2))
    un.lathe([(0.0, 0.0), (0.0158, 0.0), (0.0164, 0.004), (0.0164, 0.026), (0.0150, 0.030), (0.0, 0.030)], segs=20,
             m=orient(tuple(U0 + V(0, 0, 0.028)), (0, 0, 1)))
    hose_path = [U0 + V(0, 0, 0.056), V(-0.026, -0.006, 0.120), V(-0.060, -0.030, 0.190), V(-0.120, -0.080, 0.250),
                 V(-0.190, -0.150, 0.285), V(-0.250, -0.215, 0.300)]
    hose_pts = resample(round_path(hose_path, 0.06, 8), 0.006)
    HP, HT, HU, HW, HS = hose_frames(hose_pts, up=(0, 1, 0))
    hose = P.part(STEEL, atlas=1, col=[0.80, 0.80, 0.80], rust=0.12, sharp=30)
    sec = [(0.0150 * math.cos(2 * PI * j / 18), 0.0150 * math.sin(2 * PI * j / 18)) for j in range(18)]
    hose.sweep(HP, sec, ups=HU, caps=True)
    # crimped ferrule where the hose ends (the free end is behind the camera in first person)
    fe = P.part(BRASS, atlas=1, col=[0.92, 0.84, 0.70], sharp=45)
    fe.lathe([(0.0, 0.0), (0.0172, 0.0), (0.0172, 0.024), (0.0160, 0.026), (0.0, 0.026)], segs=18,
             m=orient(tuple(HP[-1] - HT[-1] * 0.024), tuple(HT[-1])))

    # ------------------------------------------------------------------ wear hooks
    hose_idx = hose.index
    grip_idx = pg.index
    shroud_parts = {sh.index, nz.index, collar.index, br.index, ig.index}

    def hook(tx, a):
        tx.gnd[:] = 0.0            # a hand-held weapon has no floor contact grime
        Pp = tx.P
        n1 = tx.fbm(9.0, 3, 3101)
        # carbon soot: heavy round the nozzle face and diffuser, licking back along the shroud's top
        z = Pp[:, 2]
        # (front face + diffuser lip fully blackened, feathering back over the collar in patches)
        rr = np.hypot(Pp[:, 0], Pp[:, 1] - AX_Y)
        soot = ss(-0.655, -0.682, z) * (0.75 + 0.4 * n1) + ss(-0.60, -0.66, z) * ss(0.40, 0.75, n1) * 0.55
        soot = soot + ss(-0.52, -0.62, z) * ss(0.03, 0.07, Pp[:, 1]) * 0.30 * n1
        soot = soot * np.where(rr < 0.045, 1.0, 0.0) + ss(0.016, 0.010, rr) * ss(-0.62, -0.66, z)
        tx.F["soot"] = np.clip(soot, 0, 1).astype(np.float32)
        tx.F["dirt"] = (ss(0.45, 0.85, n1) * 0.25).astype(np.float32)

    def post(tx, a, alb, rough, metal, hgt):
        # Gunmetal: the tiling worn-steel photo is pitted at prop scale (dark speckle at weapon scale), so pull the
        # steel toward a smooth parkerized grey that keeps the photo's variation softly, with polished bright edges
        sm = (tx.surf == STEEL) & (tx.part != hose_idx)
        if sm.any():
            sub = tx.sub(sm)
            n_lo = sub.fbm(18.0, 3, 3121)
            n_hi = sub.fbm(140.0, 2, 3122)
            tint = sub.pp("col", [1.0, 1.0, 1.0])
            base = np.array([0.205, 0.205, 0.215], np.float32) * tint * (0.86 + 0.24 * n_lo[:, None] + 0.06 * n_hi[:, None])
            keep = alb[sm]
            mixed = keep * 0.30 + base * 0.70
            edge = np.clip(sub.conv * 1.4, 0, 1) * ss(0.35, 0.65, n_lo + 0.15)
            mixed = mixed + edge[:, None] * np.array([0.20, 0.20, 0.21], np.float32)
            alb[sm] = mixed
            rough[sm] = np.clip(rough[sm] * 0.45 + (0.40 + 0.10 * n_lo - 0.14 * edge) * 0.55, 0.2, 1)
            metal[sm] = np.clip(metal[sm] * 0.4 + 0.55, 0, 1)
        # heat-tint on the shroud and nozzle: straw -> bronze -> blue temper colours toward the hot front
        hp = np.isin(tx.part, list(shroud_parts))
        if hp.any():
            z = tx.P[hp, 2]
            k = ss(-0.40, -0.62, z) * (0.6 + 0.4 * tx.fbm(14.0, 2, 3111)[hp])
            temper = np.stack([0.95 - 0.55 * k, 0.86 - 0.50 * k, 0.70 - 0.05 * k], 1).astype(np.float32)
            alb[hp] = alb[hp] * (1.0 - 0.45 * k[:, None]) + alb[hp] * temper * (0.45 * k[:, None])
            rough[hp] = np.clip(rough[hp] + 0.10 * k, 0, 1)
        # brass: keep the tarnish but only a trace of verdigris (a field-maintained weapon, not a sunken boiler)
        bm_ = tx.surf == BRASS
        if bm_.any():
            ab = alb[bm_]
            teal = ss(0.0, 0.08, ab[:, 1] - ab[:, 0] + 0.02)
            tarn = ab.mean(1, keepdims=True) * np.array([1.25, 0.98, 0.62], np.float32)
            alb[bm_] = ab * (1.0 - 0.85 * teal[:, None]) + tarn * (0.85 * teal[:, None])
            metal[bm_] = np.maximum(metal[bm_], 0.85 * teal + metal[bm_] * (1.0 - teal))
        # bakelite grip: diamond checkering on the side panels, glossy where hands polished it
        gm = tx.part == grip_idx
        if gm.any():
            Pg = tx.P[gm]
            k = 2 * PI / 0.0042
            chk = np.abs(np.sin(k * (Pg[:, 1] + Pg[:, 2]) * 0.7071)) * np.abs(np.sin(k * (Pg[:, 1] - Pg[:, 2]) * 0.7071))
            side = ss(0.5, 0.8, np.abs(tx.N[gm, 0]))
            ridge = ss(0.15, 0.55, chk) * side
            hgt[gm] = hgt[gm] + ridge * 0.0005
            alb[gm] = alb[gm] * (0.80 + 0.30 * ridge[:, None])
            rough[gm] = np.clip(0.42 + 0.25 * (1.0 - ridge) * side, 0, 1)
        # braided stainless hose: 16-carrier over/under weave from the sweep's own frames
        m = tx.part == hose_idx
        if m.any():
            Pm = tx.P[m]
            C = np.array([tuple(p) for p in HP], np.float64)
            Ut = np.array([tuple(u) for u in HU], np.float64)
            Wt = np.array([tuple(w) for w in HW], np.float64)
            S = np.array(HS, np.float64)
            best = np.full(len(Pm), 1e9)
            bi = np.zeros(len(Pm), np.int64)
            for i0 in range(0, len(C), 32):
                d2 = ((Pm[:, None, :] - C[None, i0:i0 + 32, :]) ** 2).sum(-1)
                j = d2.argmin(1)
                v = d2[np.arange(len(Pm)), j]
                upd = v < best
                best[upd] = v[upd]
                bi[upd] = j[upd] + i0
            d = Pm - C[bi]
            th = np.arctan2((d * Wt[bi]).sum(1), (d * Ut[bi]).sum(1))
            s = S[bi]
            pitch = 0.0105
            ph1 = (s / pitch + th * 8.0 / (2 * PI)) % 1.0
            ph2 = (s / pitch - th * 8.0 / (2 * PI)) % 1.0
            band1 = ss(0.0, 0.18, ph1) * ss(1.0, 0.82, ph1)
            band2 = ss(0.0, 0.18, ph2) * ss(1.0, 0.82, ph2)
            over = (np.floor(s / pitch * 2.0 + th * 8.0 / PI) % 2) > 0.5
            h = np.where(over, np.maximum(band1, band2 * 0.6), np.maximum(band2, band1 * 0.6))
            wire = 0.5 + 0.5 * np.cos(ph1 * 2 * PI * 3.0) * np.cos(ph2 * 2 * PI * 3.0)
            stainless = np.array([0.56, 0.56, 0.55], np.float32) * (0.85 + 0.25 * tx.fbm(60.0, 2, 3131)[m][:, None])
            alb[m] = stainless * (0.30 + 0.80 * h[:, None]) * (0.88 + 0.14 * wire[:, None])
            rough[m] = np.clip(0.34 + 0.32 * (1.0 - h), 0, 1)
            metal[m] = 0.55 + 0.40 * h
            hgt[m] = hgt[m] + h * 0.0009 + wire * 0.00012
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
    random.seed(1234)
    prop = build()
    if samples:
        prop.opts["samples"] = samples
    prop.finish(out_dir, tex_dir, cache_dir, use_cache)
    print("SUMMARY", prop.name, prop.info)
    print("=== FLAMETHROWER BUILT ===")


if __name__ == "__main__":
    main()
