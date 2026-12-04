"""prop_campaign_winch: a bolted, riveted cast-iron hand winch with a ratchet, a wound chain drum and a spoked crank
handle that is a separate node ("Crank", pivot on the spindle axis) so the game can seat it once it is found.

    blender --background --factory-startup --python tools/build_campaign_winch.py -- [--out <dir>] [--nocache]

Game coordinates: +Y up, front +Z (away from the wall); the origin is on the floor against the wall.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_props_kit as K  # noqa: E402
from env_props_kit import IRON, PAINT, STEEL, WOOD, T, R, V, orient, ss, PI  # noqa: E402

SCRATCH = r"C:\Users\trayn\.t3\scratch\deadcam_cc0_cache\campaign_r1_1"
AXIS_Y = 1.08          # spindle height
WHEEL_Z = 0.615        # plane of the crank wheel


def gear_poly(teeth, r_tip, r_root):
    pts = []
    for i in range(teeth):
        a = 2 * PI * i / teeth
        step = 2 * PI / teeth
        # saw tooth: long ramp, steep face (the pawl holds against the face)
        pts.append((r_root * math.cos(a), r_root * math.sin(a)))
        pts.append((r_tip * math.cos(a + step * 0.80), r_tip * math.sin(a + step * 0.80)))
        pts.append((r_root * math.cos(a + step * 0.86), r_root * math.sin(a + step * 0.86)))
    return pts


def build_winch():
    P = K.Prop("prop_campaign_winch", ["winch"], edge_r=0.006, ao_dist=0.35, cav_dist=0.022, voxel=0.008,
               streak_len=0.22, dust=0.35, seed=31, normal_strength=3.2, jpeg_q=82, max_mb=0.95, min_q=52)
    GUN = [0.215, 0.225, 0.215]
    ARCS = 5
    # ---- floor sole plate and wall back plate, anchored
    base = P.part(IRON, col=[1.0, 1.0, 1.0], rust=1.25, sharp=45)
    base.box(0.62, 0.032, 0.50, m=T(0, 0.016, 0.27), bevel=0.008)
    back = P.part(PAINT, col=GUN, wear=1.5, rust=1.5, gloss=0.40, sharp=40)
    back.box(0.60, 1.18, 0.026, m=T(0, 0.88, 0.013), bevel=0.006)
    back.box(0.54, 0.05, 0.030, m=T(0, 0.40, 0.037))
    back.box(0.54, 0.05, 0.030, m=T(0, 1.40, 0.037))
    riv = P.part(STEEL, col=[0.72, 0.70, 0.66], rust=1.5, sharp=50)
    for x in (-0.265, 0.0, 0.265):
        for y in (0.325, 1.435):
            riv.rivet((x, y, 0.026), (0, 0, 1), r=0.0135, segs=ARCS)
    for y in (0.62, 0.88, 1.14):
        for x in (-0.268, 0.268):
            riv.rivet((x, y, 0.026), (0, 0, 1), r=0.0135, segs=ARCS)
    bolts = P.part(STEEL, rust=1.4, sharp=50)
    for x in (-0.255, 0.255):
        for z in (0.07, 0.47):
            bolts.hexbolt((x, 0.032, z), (0, 1, 0), r=0.020, h=0.018, spin=x * 7 + z, washer=False)
    # ---- two cast side frames (A shaped, rounded crown over the bearing) with raised rims
    cheek = [(-0.250, 0.032), (-0.168, 0.032), (-0.095, 0.40), (0.095, 0.40), (0.168, 0.032), (0.250, 0.032),
             (0.150, 1.10), (0.108, 1.215), (0.040, 1.262), (-0.040, 1.262), (-0.108, 1.215), (-0.150, 1.10)]
    for z in (0.150, 0.405):
        fr = P.part(PAINT, col=GUN, wear=1.7, rust=1.35, gloss=0.38, sharp=36)
        fr.extrude(cheek, 0.030, m=T(0, 0, z), bevel=0.0045 if z > 0.3 else 0.0)
        if z > 0.3:
            rim = P.part(PAINT, col=GUN, wear=2.0, rust=1.2, gloss=0.36, sharp=40)
            outline = [(x * 0.985, y, z + 0.019) for x, y in [cheek[5], cheek[6], cheek[7], cheek[8], cheek[9], cheek[10],
                                                              cheek[11], cheek[0]]]
            rim.strap(outline, 0.012, 0.022, up=(0, 0, 1), caps=True)
        boss = P.part(IRON, col=[1.1, 1.1, 1.1], rust=0.9, sharp=40)
        boss.lathe([(0.084, 0.0), (0.084, 0.014), (0.066, 0.026), (0.048, 0.028), (0.048, 0.0)], segs=12,
                   m=orient((0, AXIS_Y, z + 0.014), (0, 0, 1)))
        for a in ((45, 135, 225, 315) if z > 0.3 else ()):
            riv2 = P.part(STEEL, rust=1.3, sharp=50)
            riv2.rivet((0.066 * math.cos(math.radians(a)), AXIS_Y + 0.066 * math.sin(math.radians(a)), z + 0.028),
                       (0, 0, 1), r=0.0085, segs=5)
    ties = P.part(STEEL, col=[0.62, 0.60, 0.56], rust=1.5, sharp=50)
    for x, y in ((-0.130, 0.50), (0.130, 0.50), (0.0, 0.34)):
        ties.lathe([(0.017, 0.0), (0.017, 0.40), (0.012, 0.412), (0.0, 0.412)], segs=5, m=orient((x, y, 0.03), (0, 0, 1)))
    # ---- chain drum between the frames, two flanges, three and a half turns of chain wound on it
    drum = P.part(IRON, col=[0.95, 0.95, 0.95], rust=1.3, sharp=38)
    drum.lathe([(0.048, 0.0), (0.150, 0.0), (0.150, 0.016), (0.100, 0.020), (0.100, 0.200), (0.150, 0.204),
                (0.150, 0.220), (0.048, 0.220)], segs=14, m=orient((0, AXIS_Y, 0.168), (0, 0, 1)))
    chain = P.part(STEEL, col=[0.55, 0.52, 0.47], rust=1.25, sharp=55)
    turns, per = 3.8, 11
    n = int(turns * per)
    path, scales = [], []
    for i in range(n + 1):
        a = PI * 0.5 + 2 * PI * i / per
        z = 0.200 + 0.158 * i / n
        rr = 0.117 + 0.003 * math.sin(i * 2.1)
        path.append((rr * math.cos(a), AXIS_Y + rr * math.sin(a), z))
        scales.append(1.0 if i % 2 == 0 else 0.62)       # alternate links seen flat and on edge
    chain.tube(path, 0.021, segs=4, scales=scales, caps=True)
    chain.tube([(-0.002, AXIS_Y + 0.118, 0.232), (-0.002, AXIS_Y + 0.175, 0.232)], 0.016, segs=4)
    # ---- spindle with its square drive end (bare until the handle is fitted)
    sp = P.part(STEEL, col=[0.92, 0.90, 0.86], rust=0.7, sharp=40)
    sp.lathe([(0.030, 0.0), (0.030, 0.52), (0.040, 0.522), (0.040, 0.540), (0.026, 0.542), (0.0, 0.542)], segs=10,
             m=orient((0, AXIS_Y, 0.030), (0, 0, 1)))
    sp.box(0.036, 0.036, 0.090, m=T(0, AXIS_Y, 0.615) @ R('Z', 22))
    # ---- ratchet wheel outboard of the front frame, with its pawl on a stud
    gear = P.part(IRON, col=[1.15, 1.12, 1.08], rust=0.95, sharp=32)
    gear.extrude(gear_poly(18, 0.190, 0.158), 0.034, m=T(0, AXIS_Y, 0.468), bevel=0.0)
    hub = P.part(IRON, col=[0.9, 0.9, 0.9], rust=1.0, sharp=40)
    hub.lathe([(0.072, 0.0), (0.072, 0.008), (0.056, 0.016), (0.032, 0.017)], segs=12, m=orient((0, AXIS_Y, 0.485), (0, 0, 1)))
    for k in range(5):
        a = 2 * PI * k / 5 + 0.3
        hb = P.part(STEEL, rust=1.1, sharp=50)
        hb.rivet((0.108 * math.cos(a), AXIS_Y + 0.108 * math.sin(a), 0.485), (0, 0, 1), r=0.012, segs=6)
    pa = math.radians(52)
    tip = (0.166 * math.cos(pa), AXIS_Y + 0.166 * math.sin(pa))
    piv = (0.196, AXIS_Y + 0.215)
    pawl = P.part(STEEL, col=[0.70, 0.68, 0.64], rust=0.9, sharp=36)
    d = Vector((tip[0] - piv[0], tip[1] - piv[1], 0)).normalized()
    s = Vector((-d.y, d.x, 0))
    outline = [Vector((piv[0], piv[1], 0)) + s * 0.024, Vector((piv[0], piv[1], 0)) - d * 0.028,
               Vector((piv[0], piv[1], 0)) - s * 0.024, Vector((tip[0], tip[1], 0)) - s * 0.012 - d * 0.014,
               Vector((tip[0], tip[1], 0)) + s * 0.004 + d * 0.006, Vector((tip[0], tip[1], 0)) + s * 0.030 - d * 0.030]
    pawl.extrude([(p.x, p.y) for p in outline], 0.022, m=T(0, 0, 0.468))
    stud = P.part(STEEL, rust=1.2, sharp=50)
    stud.lathe([(0.015, 0.0), (0.015, 0.075), (0.0, 0.078)], segs=8, m=orient((piv[0], piv[1], 0.412), (0, 0, 1)))
    stud.hexbolt((piv[0], piv[1], 0.482), (0, 0, 1), r=0.014, h=0.012, washer=False)
    brk = P.part(PAINT, col=GUN, wear=1.6, rust=1.4, gloss=0.38, sharp=40)
    brk.extrude([(0.095, AXIS_Y + 0.07), (0.225, AXIS_Y + 0.185), (0.225, AXIS_Y + 0.250), (0.165, AXIS_Y + 0.250),
                 (0.065, AXIS_Y + 0.135)], 0.024, m=T(0, 0, 0.408))
    # ---- a stamped brass-bright load plate on the sole of the frame
    plate = P.part(STEEL, col=[1.25, 1.05, 0.62], rust=0.6, sharp=50)
    plate.box(0.15, 0.062, 0.006, m=T(0, 0.50, 0.425))

    # ======== the removable crank: hub with square socket, five dished spokes, rim and a turned wooden grip
    pivot = V(0, AXIS_Y, WHEEL_Z)
    P.node("Crank", T(*pivot))
    hb = P.part(IRON, node="Crank", col=[1.25, 1.2, 1.15], rust=0.8, sharp=38)
    hb.lathe([(0.027, -0.032), (0.058, -0.032), (0.064, -0.020), (0.064, 0.016), (0.052, 0.034), (0.030, 0.040),
              (0.027, 0.040), (0.027, -0.032)], segs=12, m=orient(tuple(pivot), (0, 0, 1)))
    cap = P.part(STEEL, node="Crank", col=[0.85, 0.83, 0.80], rust=0.8, sharp=45)
    cap.hexbolt((0.0, AXIS_Y, WHEEL_Z + 0.036), (0, 0, 1), r=0.026, h=0.020, spin=0.38)
    rim = P.part(IRON, node="Crank", col=[1.35, 1.28, 1.18], rust=1.05, sharp=60)
    rim.ring((0.0, AXIS_Y, WHEEL_Z + 0.012), (0, 0, 1), 0.288, 0.0215, segs=24, tsegs=6)
    sk = P.part(IRON, node="Crank", col=[1.2, 1.15, 1.08], rust=1.0, sharp=50)
    for k in range(5):
        a = 2 * PI * k / 5 + PI * 0.5 + PI / 5
        pts = []
        for j in range(4):
            u = j / 3.0
            rr = 0.052 + (0.282 - 0.052) * u
            sw = a + 0.16 * math.sin(u * PI)
            pts.append((rr * math.cos(sw), AXIS_Y + rr * math.sin(sw), WHEEL_Z - 0.006 + 0.022 * u))
        sk.tube(pts, 0.0158, segs=5, scales=[1.28, 1.0, 0.92, 1.05])
    post = P.part(STEEL, node="Crank", col=[0.9, 0.88, 0.84], rust=0.7, sharp=45)
    gp = (0.0, AXIS_Y + 0.288, WHEEL_Z + 0.024)
    post.lathe([(0.024, 0.0), (0.024, 0.012), (0.013, 0.018), (0.012, 0.155), (0.022, 0.157), (0.022, 0.166), (0.0, 0.168)],
               segs=7, m=orient(gp, (0, 0, 1)))
    grip = P.part(WOOD, node="Crank", col=[0.55, 0.40, 0.26], sharp=55)
    grip.lathe([(0.019, 0.024), (0.030, 0.034), (0.026, 0.062), (0.0245, 0.095), (0.029, 0.132), (0.027, 0.146),
                (0.018, 0.150)], segs=9, m=orient(gp, (0, 0, 1)))

    def hook(tx, a):
        Pp = tx.P
        n1 = tx.fbm(3.0, 3, 3101)
        tx.F["rust"] = (ss(0.30, 0.02, Pp[:, 1]) * 0.28 + (n1 - 0.5) * 0.30).astype("float32")
        tx.F["dirt"] = (ss(0.36, 0.02, Pp[:, 1]) * 0.55 + ss(0.5, 0.85, n1) * 0.2).astype("float32")
    P.hook = hook
    return P


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.join(K.REPO, "assets", "models")
    if "--out" in argv:
        out_dir = argv[argv.index("--out") + 1]
    tex_dir = os.path.join(SCRATCH, "winch_tex")
    cache_dir = os.path.join(SCRATCH, "build_cache")
    for d in (out_dir, tex_dir, cache_dir):
        os.makedirs(d, exist_ok=True)
    try:
        sys.stdout.reconfigure(line_buffering=True)
    except Exception:
        pass
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import random
    random.seed(1234)
    prop = build_winch()
    prop.finish(out_dir, tex_dir, cache_dir, "--nocache" not in argv)
    print("SUMMARY", prop.name, prop.info)


main()
