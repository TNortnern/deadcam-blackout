"""Campaign shrouds: real cloth-simulated burial linen over the actual posed bodies.

    godot --headless --path . --script tools/export_campaign_poses.gd -- <pose_dir>
    blender --background --factory-startup --python tools/build_campaign_props.py -- <pose_dir> <fabric_dir> <cache_dir>

pose_dir   : the CPU-skinned ASYLUM_PATIENT dormant poses (OBJ + dominant bone per vertex)
fabric_dir : ambientCG Fabric001 1K JPG set, CC0 (https://ambientcg.com/view?id=Fabric001), unpacked
cache_dir  : cloth sim results are kept here (they take minutes); --resim forces them
Outputs assets/models/prop_campaign_shroud_{seated,floor,heap}.glb plus the one linen atlas all three share
(prop_campaign_linen_{albedo,normal,orm}.jpg, referenced by URI so the texture exists once in memory).

All three sheets are the same 32x38 grid, so the covered meshes carry the heap as the blend shape "slid".
"""
import bpy
import bmesh
import json
import math
import os
import struct
import sys
import time
import numpy as np
from mathutils import Vector, noise, kdtree

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, "assets", "models")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
POSE_DIR, FABRIC_DIR, CACHE = ARGS[0], ARGS[1], ARGS[2]
os.makedirs(CACHE, exist_ok=True)

NX, NY = 32, 38          # low-poly grid (2294 tris), identical in all three sheets
SUB = 3                  # the simulation runs SUB times finer
SHEET_V0 = 0.1875        # UV v of the sheet region; below it: the strip with feet and hands
SIZE = 1024
STRIP_PX = int(round(SHEET_V0 * SIZE))
CELL_W = SIZE // 6

# Blender coords: x = game x, y = -game z, z = game y.
# Sheet rest rectangles: (x0, x1, y0, y1, drop height)
SHEETS = {
    # "pin": radius of the patch of linen that stays caught on the crown of the head
    "seated": {"rect": (-0.76, 0.90, -1.20, 0.262), "z": None, "wall": 0.272, "frames": 100, "pin": 0.075},
    "floor": {"rect": (-0.595, 0.82, -2.52, -0.22), "z": 0.46, "wall": None, "frames": 90, "pin": 0.0},
}
# Where each pose's sheet ends up when it slides off (offset of the heap's centre)
HEAP_AT = {"seated": (0.05, -0.62), "floor": (0.62, -1.15)}
PEEK = {"seated": [("Left", "foot"), ("Right", "foot"), ("Left", "hand")],
        # lying face down, the arms are under the sheet: only the bare feet show
        "floor": [("Left", "foot"), ("Right", "foot")]}
HEAP_VERSION = 2
CELL_ORDER = [("seated", 0), ("seated", 1), ("seated", 2), ("floor", 0), ("floor", 1), ("floor", 2)]


# ---------------------------------------------------------------- linen atlas
def load_img(path, size=None):
    img = bpy.data.images.load(path)
    if size:
        img.scale(size, size)
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(h, w, 4)[::-1, :, :3].copy()   # top row first


def vnoise(h, w, cell, seed):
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


def fbm(h, w, cell, seed, octaves=4):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += vnoise(h, w, max(cell / (2 ** o), 1.5), seed + o * 17) * amp
        tot += amp
        amp *= 0.55
    return out / tot


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (np.asarray(b, np.float32) - a) * t[..., None]


def linen_atlas():
    """Albedo / height-normal / ORM for the sheet region (rows 0..SIZE-STRIP) plus a plain strip below it."""
    H = SIZE - STRIP_PX
    col = load_img(os.path.join(FABRIC_DIR, "Fabric001_1K-JPG_Color.jpg"), 512)
    nrm = load_img(os.path.join(FABRIC_DIR, "Fabric001_1K-JPG_NormalGL.jpg"), 512)
    rgh = load_img(os.path.join(FABRIC_DIR, "Fabric001_1K-JPG_Roughness.jpg"), 512)
    col = np.tile(col, (2, 2, 1))[:H, :SIZE]
    nrm = np.tile(nrm, (2, 2, 1))[:H, :SIZE]
    rgh = np.tile(rgh, (2, 2, 1))[:H, :SIZE]

    lum = col.mean(axis=2)
    weave = (lum - lum.mean())
    # old unbleached linen, handled and stored damp
    base = np.zeros((H, SIZE, 3), np.float32)
    base[:] = np.array([0.560, 0.520, 0.432], np.float32)
    base += (weave * 1.35)[..., None]
    slub = vnoise(H, SIZE, 3.0, 5)
    streak_x = vnoise(H, 1, 2.2, 9)[:, :1]          # warp / weft thread thickness
    streak_y = vnoise(1, SIZE, 2.2, 11)[:1, :]
    base *= (0.955 + 0.045 * slub + 0.035 * (streak_x - 0.5) + 0.035 * (streak_y - 0.5))[..., None]

    # yellowing and body-fluid tide marks: soft washes, with a broken tide line only along part of each edge
    yel = smooth(0.40, 0.80, fbm(H, SIZE, 210.0, 21))
    base = mix(base, [0.470, 0.385, 0.240], yel * 0.42)
    for seed, tint, edge, th in [(31, [0.400, 0.305, 0.175], [0.270, 0.200, 0.110], 0.62),
                                 (47, [0.360, 0.290, 0.195], [0.250, 0.195, 0.130], 0.67)]:
        f = fbm(H, SIZE, 150.0, seed, 5) + (fbm(H, SIZE, 14.0, seed + 3) - 0.5) * 0.10
        inside = smooth(th - 0.075, th + 0.05, f)
        broken = smooth(0.42, 0.68, fbm(H, SIZE, 64.0, seed + 7))
        ring = np.exp(-((f - th) / 0.0065) ** 2) * broken
        base = mix(base, tint, inside * (0.26 + 0.20 * fbm(H, SIZE, 38.0, seed + 11)))
        base = mix(base, edge, ring * 0.34)

    # ground-in dirt, heaviest along the hems
    yy, xx = np.mgrid[0:H, 0:SIZE].astype(np.float32)
    edge_d = np.minimum(np.minimum(xx, SIZE - 1 - xx), np.minimum(yy, H - 1 - yy))
    grime = smooth(0.40, 0.72, fbm(H, SIZE, 70.0, 61))
    hem = 1.0 - smooth(6.0, 150.0, edge_d + (fbm(H, SIZE, 40.0, 63) - 0.5) * 120.0)
    base = mix(base, [0.225, 0.185, 0.130], np.clip(hem * (0.45 + 0.55 * grime), 0, 1) * 0.80)
    base = mix(base, [0.250, 0.230, 0.185], smooth(0.55, 0.80, fbm(H, SIZE, 120.0, 71)) * 0.42)

    # mildew speckle clusters
    speck = smooth(0.74, 0.82, vnoise(H, SIZE, 4.0, 81)) * smooth(0.56, 0.72, fbm(H, SIZE, 90.0, 83))
    base = mix(base, [0.170, 0.165, 0.125], speck * 0.55)

    # old dried blood: a few irregular soaks with satellite drops
    rng = np.random.default_rng(7)
    warp = (fbm(H, SIZE, 26.0, 91) - 0.5)
    fine = (fbm(H, SIZE, 7.0, 93) - 0.5)
    for cx, cy, r in [(0.47, 0.20, 74), (0.60, 0.43, 46), (0.28, 0.58, 36), (0.71, 0.74, 52), (0.40, 0.86, 24)]:
        d = np.hypot(xx - cx * SIZE, (yy - cy * H) * 1.15) / r + warp * 1.25 + fine * 0.35
        core = 1.0 - smooth(0.25, 1.20, d)
        rim = np.exp(-((d - 0.96) / 0.055) ** 2) * smooth(0.40, 0.65, fine + 0.5)
        base = mix(base, [0.215, 0.085, 0.050], core * (0.62 + 0.55 * warp + 0.25))
        base = mix(base, [0.160, 0.065, 0.040], rim * 0.48)
        for _ in range(26):
            a = rng.random() * 6.283
            q = r * (1.05 + rng.random() * 1.1)
            rr = 1.2 + rng.random() ** 3 * 6.0
            dd = np.hypot(xx - (cx * SIZE + math.cos(a) * q), yy - (cy * H + math.sin(a) * q)) / rr
            base = mix(base, [0.195, 0.078, 0.046], (1.0 - smooth(0.4, 1.2, dd)) * 0.68)

    # turned-and-stitched hem: a double run of dashes just inside each edge
    height = (lum - lum.mean()) * 1.6 + weave * 0.0
    for off in (13.0, 19.0):
        for dist, along in [(xx, yy), (SIZE - 1 - xx, yy), (yy, xx), (H - 1 - yy, xx)]:
            line = np.exp(-((dist - off) / 1.3) ** 2) * (np.mod(along, 13.0) < 8.5)
            base = mix(base, [0.250, 0.215, 0.160], line * 0.72)
            height -= line * 0.35
    fold = np.exp(-((edge_d - 26.0) / 2.5) ** 2)
    height += fold * 0.25
    base *= (1.0 - fold * 0.10)[..., None]

    # a few moth holes / abrasions
    hole = smooth(0.86, 0.90, vnoise(H, SIZE, 9.0, 101)) * smooth(0.60, 0.72, fbm(H, SIZE, 60.0, 103))
    base = mix(base, [0.060, 0.045, 0.030], hole)
    height -= hole * 0.5

    albedo = np.zeros((SIZE, SIZE, 3), np.float32)
    albedo[:H] = np.clip(base, 0, 1)
    albedo[H:] = np.array([0.34, 0.27, 0.24], np.float32)

    # normal: the scanned creases plus the stitched relief
    n = nrm * 2.0 - 1.0
    gy, gx = np.gradient(height)
    n[..., 0] = n[..., 0] * 1.15 - gx * 1.4
    n[..., 1] = n[..., 1] * 1.15 + gy * 1.4
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    normal = np.zeros((SIZE, SIZE, 3), np.float32)
    normal[:] = (0.5, 0.5, 1.0)
    normal[:H] = n * 0.5 + 0.5

    rough = np.clip(0.93 + (rgh.mean(axis=2) - rgh.mean()) * 0.5 - hole * 0.05, 0.80, 1.0)
    orm = np.zeros((SIZE, SIZE, 3), np.float32)
    orm[..., 0] = 1.0
    orm[:H, :, 1] = rough
    orm[H:, :, 1] = 0.66
    return albedo, normal, orm


def to_bpy_image(name, rgb, srgb):
    h, w = rgb.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    a = np.ones((h, w, 4), np.float32)
    a[..., :3] = rgb[::-1]
    img.pixels.foreach_set(a.ravel())
    return img


def from_bpy_image(img):
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1, :, :3].copy()


def save_jpg(rgb, path, srgb, quality):
    img = to_bpy_image("_save", rgb, srgb)
    img.filepath_raw = path
    img.file_format = "JPEG"
    img.save(quality=quality)
    bpy.data.images.remove(img)
    strip_jpeg(path)   # plain baseline JPEG, no metadata Godot's loader could reject


def strip_jpeg(path):
    d = open(path, "rb").read()
    out = bytearray(d[:2])
    i = 2
    while i + 4 <= len(d) and d[i] == 0xFF:
        marker = d[i + 1]
        if marker == 0xDA:
            break
        seg = struct.unpack(">H", d[i + 2:i + 4])[0]
        if not (0xE1 <= marker <= 0xEF or marker == 0xFE):
            out += d[i:i + 2 + seg]
        i += 2 + seg
    out += d[i:]
    open(path, "wb").write(bytes(out))


# ---------------------------------------------------------------- body import
def load_body(pose):
    verts, uvs, faces, face_surf, surf_names = [], [], [], [], []
    for line in open(os.path.join(POSE_DIR, "patient_%s.obj" % pose)):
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
    bones = open(os.path.join(POSE_DIR, "patient_%s_bones.txt" % pose)).read().split("\n")
    meta = json.load(open(os.path.join(POSE_DIR, "meta.json")))[pose.upper()]
    return {"verts": verts, "uvs": uvs, "faces": faces, "face_surf": face_surf, "surfs": surf_names, "bones": bones,
            "meta": meta}


def bpos(body, name):
    x, y, z = body["meta"]["bones"][name]
    return Vector((x, -z, y))


def new_obj(name, verts, faces, uvs=None, coll=True):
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


def make_collider(ob, friction=12.0):
    ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = 0.008
    ob.collision.thickness_inner = 0.02
    ob.collision.cloth_friction = friction


def colliders(pose, body):
    out = []
    shell = new_obj("body_col", body["verts"], body["faces"])
    rm = shell.modifiers.new("Remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = 0.016
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(shell.evaluated_get(dg))
    bpy.data.objects.remove(shell)
    ob = bpy.data.objects.new("body_col", me)
    bpy.context.scene.collection.objects.link(ob)
    make_collider(ob, 45.0)
    out.append(ob)
    floor = new_obj("floor_col", [(-3, -4, 0), (3, -4, 0), (3, 2, 0), (-3, 2, 0)], [[0, 1, 2, 3]])
    make_collider(floor, 55.0)
    out.append(floor)
    wall = SHEETS[pose]["wall"] if pose in SHEETS else None
    if wall is not None:
        w = new_obj("wall_col", [(-3, wall, 0), (3, wall, 0), (3, wall, 3), (-3, wall, 3)], [[0, 1, 2, 3]])
        make_collider(w, 25.0)
        out.append(w)
    return out


# ---------------------------------------------------------------- cloth
def grid(nx, ny, fn):
    verts, faces = [], []
    for j in range(ny):
        for i in range(nx):
            verts.append(fn(i / (nx - 1), j / (ny - 1)))
    for j in range(ny - 1):
        for i in range(nx - 1):
            a = j * nx + i
            faces.append([a, a + 1, a + nx + 1, a + nx])
    return verts, faces


def simulate(ob, frames, self_col=True, bending=0.35, compression=12.0, rest_key=None, pin_group=""):
    mod = ob.modifiers.new("Cloth", "CLOTH")
    s = mod.settings
    s.quality = 9
    s.mass = 0.12
    s.air_damping = 2.2
    s.tension_stiffness = 18.0
    s.compression_stiffness = compression
    s.shear_stiffness = 4.0
    s.bending_stiffness = bending
    s.tension_damping = 8.0
    s.compression_damping = 8.0
    s.bending_damping = 0.8
    if rest_key is not None:
        s.rest_shape_key = rest_key
    if pin_group:
        s.vertex_group_mass = pin_group
        s.pin_stiffness = 1.0
    c = mod.collision_settings
    c.use_collision = True
    c.collision_quality = 4
    c.distance_min = 0.007
    c.friction = 8.0
    c.use_self_collision = self_col
    c.self_distance_min = 0.005
    c.self_friction = 8.0
    mod.point_cache.frame_start = 1
    mod.point_cache.frame_end = frames
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, frames
    for f in range(1, frames + 1):
        scene.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    co = [v.co.copy() for v in me.vertices]
    no = [Vector(n.vector) for n in me.vertex_normals]
    bpy.data.meshes.remove(me)
    return co, no


def subsample(co, no):
    """The low grid takes every SUB-th simulated point; its normal is the average of the fine ones around it."""
    hx = (NX - 1) * SUB + 1
    hy = (NY - 1) * SUB + 1
    pts, nrm = [], []
    for j in range(NY):
        for i in range(NX):
            ci, cj = i * SUB, j * SUB
            pts.append(co[cj * hx + ci].copy())
            acc = Vector((0, 0, 0))
            for dj in range(-1, 2):
                for di in range(-1, 2):
                    a, b = ci + di, cj + dj
                    if 0 <= a < hx and 0 <= b < hy:
                        acc += no[b * hx + a] * (2.0 if (di == 0 and dj == 0) else 1.0)
            nrm.append(acc.normalized())
    return pts, nrm


def cached(name, key, fn):
    """Cloth sims take minutes: keep the result until its inputs change (--resim forces them)."""
    path = os.path.join(CACHE, "sim_%s.json" % name)
    key = json.dumps(key, sort_keys=True)
    if "--resim" not in ARGS and os.path.exists(path):
        d = json.load(open(path))
        if d["key"] == key:
            print(name, "sim from cache")
            return [Vector(p) for p in d["pts"]], [Vector(n) for n in d["nrm"]]
    t = time.time()
    pts, nrm = fn()
    json.dump({"key": key, "pts": [tuple(p) for p in pts], "nrm": [tuple(n) for n in nrm]}, open(path, "w"))
    print(name, "sim done in %.0f s" % (time.time() - t))
    return pts, nrm


def drape(pose, body):
    spec = SHEETS[pose]
    x0, x1, y0, y1 = spec["rect"]
    hx = (NX - 1) * SUB + 1
    hy = (NY - 1) * SUB + 1

    crown = max((Vector(v) for v, b in zip(body["verts"], body["bones"]) if "Head" in b), key=lambda v: v.z)
    height = spec["z"] if spec["z"] is not None else crown.z + 0.012
    pin_r = spec["pin"]

    def start(u, v):
        x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * v
        wob = noise.noise(Vector((u * 5.0, v * 5.0, 0.7))) * 0.018 + noise.noise(Vector((u * 13.0, v * 13.0, 3.1))) * 0.006
        if pin_r > 0.0:
            wob *= min(1.0, math.hypot(x - crown.x, y - crown.y) / 0.25)
        return (x, y, height + wob)

    verts, faces = grid(hx, hy, start)
    sheet = new_obj("sheet_sim", verts, faces)
    group = ""
    if pin_r > 0.0:
        vg = sheet.vertex_groups.new(name="pin")
        vg.add([i for i, v in enumerate(verts) if math.hypot(v[0] - crown.x, v[1] - crown.y) < pin_r], 1.0, "REPLACE")
        group = "pin"
    cols = colliders(pose, body)
    co, no = simulate(sheet, spec["frames"], pin_group=group)
    bpy.data.objects.remove(sheet)
    for c in cols:
        bpy.data.objects.remove(c)
    co = [Vector((p.x, p.y, max(p.z, 0.004))) for p in co]
    return subsample(co, no)


def grid_normals(co, hx, hy):
    out = []
    for j in range(hy):
        for i in range(hx):
            du = co[j * hx + min(i + 1, hx - 1)] - co[j * hx + max(i - 1, 0)]
            dv = co[min(j + 1, hy - 1) * hx + i] - co[max(j - 1, 0) * hx + i]
            n = du.cross(dv)
            out.append(n.normalized() if n.length_squared > 1e-14 else Vector((0, 0, 1)))
    return out


def relax(co, hx, hy, rounds):
    """Taubin smoothing over the grid: irons out creases finer than the low mesh can carry, keeps the volume."""
    for it in range(rounds * 2):
        lam = 0.55 if it % 2 == 0 else -0.57
        nxt = []
        for j in range(hy):
            for i in range(hx):
                k = j * hx + i
                acc, n = Vector((0, 0, 0)), 0
                for a, b in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                    if 0 <= a < hx and 0 <= b < hy:
                        acc += co[b * hx + a]
                        n += 1
                nxt.append(co[k] + (acc / n - co[k]) * lam)
        co = nxt
    return co


def heap_sim():
    """The same sheet thrown aside: rucked into broad folds, then dropped and left to settle."""
    hx = (NX - 1) * SUB + 1
    hy = (NY - 1) * SUB + 1
    W, L = 1.40, 1.65

    def flat(u, v):
        return Vector(((u - 0.5) * W, (v - 0.5) * L, 0.02))

    def rucked(u, v):
        p = flat(u, v)
        a = noise.noise(Vector((u * 1.7, v * 1.9, 1.3)))
        b = noise.noise(Vector((u * 2.6, v * 2.2, 7.7)))
        x = p.x * 0.66 + 0.045 * math.sin(p.y * 6.5 + a * 2.0) + a * 0.08
        y = p.y * 0.55 + 0.040 * math.sin(p.x * 7.0 + b * 2.0) + b * 0.07
        z = 0.10 + 0.065 * math.sin(p.x * 10.5 + p.y * 3.0 + a * 3.0) + 0.030 * math.sin(p.y * 9.0 - p.x * 4.0) + b * 0.04
        z += 0.07 * math.exp(-((p.x + 0.1) ** 2 + (p.y - 0.15) ** 2) / 0.09)
        return Vector((x, y, max(0.012, z)))

    verts, faces = grid(hx, hy, flat)
    sheet = new_obj("heap_sim", verts, faces)
    sheet.shape_key_add(name="Basis", from_mix=False)
    kc = sheet.shape_key_add(name="start", from_mix=False)
    for j in range(hy):
        for i in range(hx):
            kc.data[j * hx + i].co = rucked(i / (hx - 1), j / (hy - 1))
    kc.value = 1.0
    floor = new_obj("floor_col", [(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [[0, 1, 2, 3]])
    make_collider(floor, 40.0)
    co, _no = simulate(sheet, 45, True, 4.0, 3.0, None)
    bpy.data.objects.remove(sheet)
    bpy.data.objects.remove(floor)
    co = relax(co, hx, hy, 14)
    co = [Vector((p.x, p.y, max(p.z, 0.004))) for p in co]
    pts, nrm = subsample(co, grid_normals(co, hx, hy))
    cx = sum(p.x for p in pts) / len(pts)
    cy = sum(p.y for p in pts) / len(pts)
    pts = [Vector((p.x - cx, p.y - cy, p.z)) for p in pts]
    return pts, nrm


def lie_flat(pts, nrm):
    """Crumpled cloth rests ON the floor: press the lower layers down (the sim leaves them hovering on their own air)."""
    lo = min(p.z for p in pts)
    out_p, out_n = [], []
    for p, n in zip(pts, nrm):
        h = p.z - lo
        t = min(1.0, h / 0.09)
        k = 0.22 + 0.78 * t * t * (3.0 - 2.0 * t)
        out_p.append(Vector((p.x, p.y, 0.004 + h * k)))
        out_n.append(Vector((n.x * k, n.y * k, n.z)).normalized())
    return out_p, out_n


# ---------------------------------------------------------------- feet and hands
def part_faces(body, side, kind):
    bones = body["bones"]
    sel = set()
    if kind == "foot":
        ankle = bpos(body, ("l" if side == "Left" else "r") + "_foot_bone")
        for i, b in enumerate(bones):
            if ("%sFoot" % side) in b or ("%sToe" % side) in b:
                sel.add(i)
            elif ("%sLeg_" % side) in b and (Vector(body["verts"][i]) - ankle).length < 0.52:
                sel.add(i)
    else:
        wrist = bpos(body, ("l" if side == "Left" else "r") + "_hand_bone")
        for i, b in enumerate(bones):
            if ("%sHand" % side) in b:
                sel.add(i)
            elif ("%sForeArm" % side) in b and (Vector(body["verts"][i]) - wrist).length < 0.40:
                sel.add(i)
            # a little of the upper arm, so the limb carries on under the linen instead of stopping at the elbow
            elif ("%sArm_" % side) in b and (Vector(body["verts"][i]) - wrist).length < 0.46:
                sel.add(i)
    return [k for k, f in enumerate(body["faces"]) if all(i in sel for i in f)]


def trim_to_hem(body, face_ids, pts):
    """Keeps what shows from under the sheet plus a few centimetres of overlap, so no cut end is ever in view."""
    from mathutils.bvhtree import BVHTree
    quads = []
    for j in range(NY - 1):
        for i in range(NX - 1):
            a = j * NX + i
            quads.append([a, a + 1, a + NX + 1, a + NX])
    tree = BVHTree.FromPolygons([tuple(p) for p in pts], quads)

    def covered(c):
        if tree.ray_cast(c + Vector((0, 0, 0.004)), Vector((0, 0, 1)))[0] is not None:
            return True
        near = tree.find_nearest(c, 0.022)
        return near[0] is not None

    cents = [sum((Vector(body["verts"][i]) for i in body["faces"][k]), Vector()) / 3.0 for k in face_ids]
    shown = [c for c in cents if not covered(c)]
    if not shown:
        return face_ids
    kd = kdtree.KDTree(len(shown))
    for n, c in enumerate(shown):
        kd.insert(c, n)
    kd.balance()
    return [k for k, c in zip(face_ids, cents) if kd.find(c)[2] < 0.13]


def source_part(body, face_ids):
    used = sorted({i for k in face_ids for i in body["faces"][k]})
    rm = {v: n for n, v in enumerate(used)}
    faces = [[rm[i] for i in body["faces"][k]] for k in face_ids]
    ob = new_obj("part_src", [body["verts"][i] for i in used], faces, [body["uvs"][i] for i in used])
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0006)
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def low_part(src, target_tris):
    ob = bpy.data.objects.new("part_low", src.data.copy())
    bpy.context.scene.collection.objects.link(ob)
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
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.03)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def place_in_cell(ob, cell):
    u0 = cell / 6.0
    layer = ob.data.uv_layers[0]
    for d in layer.data:
        d.uv = (u0 + 0.004 + d.uv.x * (1.0 / 6.0 - 0.008), 0.004 + d.uv.y * (SHEET_V0 - 0.008))


def skin_material(normal_bake):
    mat = bpy.data.materials.new("skin_src")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(REPO, "assets/models/zombie_runner_zh_leo_flesh_v9.jpg"), check_existing=True)
    if normal_bake:
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        ntex = nt.nodes.new("ShaderNodeTexImage")
        ntex.image = bpy.data.images.load(os.path.join(REPO, "assets/models/zombie_runner_zh_rotting_head_v9_normal.jpg"),
                                          check_existing=True)
        ntex.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.6
        nt.links.new(ntex.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    else:
        # corpse pallor: the flesh map drained towards grey-ochre, with grime in the creases and dirt from the floor
        hsv = nt.nodes.new("ShaderNodeHueSaturation")
        hsv.inputs["Saturation"].default_value = 0.55
        hsv.inputs["Value"].default_value = 1.45
        nt.links.new(tex.outputs["Color"], hsv.inputs["Color"])
        pale = nt.nodes.new("ShaderNodeMix")
        pale.data_type = "RGBA"
        pale.inputs[0].default_value = 0.34
        nt.links.new(hsv.outputs["Color"], pale.inputs[6])
        pale.inputs[7].default_value = (0.22, 0.17, 0.125, 1)
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = 24.0
        nz.inputs["Detail"].default_value = 6.0
        nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeMapRange")
        ramp.inputs["From Min"].default_value = 0.46
        ramp.inputs["From Max"].default_value = 0.68
        nt.links.new(nz.outputs["Fac"], ramp.inputs["Value"])
        dirt = nt.nodes.new("ShaderNodeMix")
        dirt.data_type = "RGBA"
        nt.links.new(ramp.outputs["Result"], dirt.inputs[0])
        nt.links.new(pale.outputs[2], dirt.inputs[6])
        dirt.inputs[7].default_value = (0.060, 0.040, 0.026, 1)
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(dirt.outputs[2], em.inputs["Color"])
        nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def bake_part(src, low, albedo_img, normal_img):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 8
    for img, kind in [(albedo_img, "EMIT"), (normal_img, "NORMAL")]:
        src.data.materials.clear()
        src.data.materials.append(skin_material(kind == "NORMAL"))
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
        scene.render.bake.cage_extrusion = 0.012
        scene.render.bake.max_ray_distance = 0.035
        scene.render.bake.margin = 5
        scene.render.bake.use_clear = False
        scene.render.bake.target = "IMAGE_TEXTURES"
        bpy.ops.object.bake(type=kind)


# ---------------------------------------------------------------- vertex AO
def bake_ao(ob, pose, body, pts_floor=True):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 96
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 0.35
    extra = []
    if pts_floor:
        f = new_obj("ao_floor", [(-3, -4, -0.004), (3, -4, -0.004), (3, 3, -0.004), (-3, 3, -0.004)], [[0, 1, 2, 3]])
        extra.append(f)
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


def finish_colors(ob, n_sheet):
    """AO softened, plus damp and floor grime up from the hem (sheet vertices only)."""
    attr = ob.data.color_attributes["Col"]
    me = ob.data
    ao = np.array([attr.data[i].color[0] for i in range(len(me.vertices))], np.float32)
    # one smoothing pass over the grid takes the bake noise out
    g = ao[:n_sheet].reshape(NY, NX)
    s = g.copy()
    s[1:] += g[:-1]
    s[:-1] += g[1:]
    s[:, 1:] += g[:, :-1]
    s[:, :-1] += g[:, 1:]
    cnt = np.ones_like(g)
    cnt[1:] += 1
    cnt[:-1] += 1
    cnt[:, 1:] += 1
    cnt[:, :-1] += 1
    ao[:n_sheet] = (s / cnt).ravel()
    for i, v in enumerate(me.vertices):
        k = float(np.clip(0.28 + 0.72 * ao[i] ** 0.85, 0.0, 1.0))
        col = Vector((k, k, k))
        if i < n_sheet:
            t = max(0.0, 1.0 - v.co.z / 0.20) * (0.55 + 0.45 * noise.noise(Vector((v.co.x * 9.0, v.co.y * 9.0, 0.3))))
            t = min(max(t, 0.0), 1.0)
            col = col.lerp(Vector((k * 0.55, k * 0.45, k * 0.33)), t)
        attr.data[i].color = (col.x, col.y, col.z, 1.0)


# ---------------------------------------------------------------- assembly / export
def assemble(name, pts, nrm, parts):
    """One mesh: the sheet grid first, then the peeking parts. parts = [low_object, ...]."""
    verts = [p.copy() for p in pts]
    normals = [n.copy() for n in nrm]
    uvs = []
    faces = []
    for j in range(NY - 1):
        for i in range(NX - 1):
            a = j * NX + i
            quad = [a, a + 1, a + NX + 1, a + NX]
            faces.append(quad)
            for q in quad:
                qi, qj = q % NX, q // NX
                uvs.append((qi / (NX - 1), SHEET_V0 + 0.0015 + (1.0 - SHEET_V0 - 0.003) * qj / (NY - 1)))
    n_sheet = len(verts)
    for low in parts:
        base = len(verts)
        me = low.data
        layer = me.uv_layers[0]
        verts.extend([v.co.copy() for v in me.vertices])
        normals.extend([Vector(n.vector) for n in me.vertex_normals])
        for p in me.polygons:
            faces.append([base + i for i in p.vertices])
            for li in p.loop_indices:
                uvs.append((layer.data[li].uv.x, layer.data[li].uv.y))
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    layer = me.uv_layers.new(name="UVMap")
    for i, uv in enumerate(uvs):
        layer.data[i].uv = uv
    for p in me.polygons:
        p.use_smooth = True
    me.update()
    me.normals_split_custom_set_from_vertices([tuple(n) for n in normals])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob, n_sheet


def export(ob, path):
    mat = bpy.data.materials.new("BurialLinen")
    mat.use_nodes = True
    mat.use_backface_culling = False
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_normals=True, export_tangents=True, export_texcoords=True,
                              export_image_format="NONE", export_morph=True, export_morph_normal=True,
                              export_morph_tangent=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_animations=False, export_extras=False)
    link_textures(path)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("EXPORTED", os.path.basename(path), "tris", tris, "bytes", os.path.getsize(path))


def link_textures(path):
    """Points the GLB's material at the shared atlas by URI instead of embedding a copy in each file."""
    d = open(path, "rb").read()
    jlen = struct.unpack("<I", d[12:16])[0]
    js = json.loads(d[20:20 + jlen].decode("utf-8"))
    rest = d[20 + jlen:]
    js["images"] = [{"uri": "prop_campaign_linen_%s.jpg" % n, "name": "linen_%s" % n} for n in ("albedo", "normal", "orm")]
    js["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]
    js["textures"] = [{"source": i, "sampler": 0} for i in range(3)]
    m = js["materials"][0]
    m["name"] = "BurialLinen"
    m["doubleSided"] = True
    m["pbrMetallicRoughness"] = {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 2},
                                 "metallicFactor": 1.0, "roughnessFactor": 1.0}
    m["normalTexture"] = {"index": 1, "scale": 1.0}
    m["occlusionTexture"] = {"index": 2}
    m.pop("extensions", None)
    out = json.dumps(js, separators=(",", ":")).encode("utf-8")
    out += b" " * ((4 - len(out) % 4) % 4)
    total = 12 + 8 + len(out) + len(rest)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(out), 0x4E4F534A))
        f.write(out)
        f.write(rest)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    noise.seed_set(1307)
    albedo, normal, orm = linen_atlas()
    albedo_img = to_bpy_image("atlas_albedo", albedo, True)
    normal_img = to_bpy_image("atlas_normal", normal, False)

    heap_pts, heap_nrm = lie_flat(*cached("heap", [NX, NY, SUB, HEAP_VERSION], heap_sim))
    drapes = {}
    for pose in ("seated", "floor"):
        body = load_body(pose)
        key = [NX, NY, SUB, SHEETS[pose], body["meta"]["bones"]]
        pts, nrm = cached(pose, key, lambda p=pose, b=body: drape(p, b))
        lows = []
        for k, (side, kind) in enumerate(PEEK[pose]):
            ids = trim_to_hem(body, part_faces(body, side, kind), pts)
            src = source_part(body, ids)
            # (two limbs only: the floor drape can afford finer feet)
            low = low_part(src, (230 if len(PEEK[pose]) > 2 else 340) if kind == "foot" else 244)
            place_in_cell(low, CELL_ORDER.index((pose, k)))
            bake_part(src, low, albedo_img, normal_img)
            bpy.data.objects.remove(src)
            lows.append(low)
            print("  part", side, kind, "src faces", len(ids), "low tris", sum(len(p.vertices) - 2 for p in low.data.polygons))
        drapes[pose] = (pts, nrm, lows)

    albedo_out = from_bpy_image(albedo_img)
    normal_out = from_bpy_image(normal_img)
    save_jpg(albedo_out, os.path.join(OUT, "prop_campaign_linen_albedo.jpg"), True, 88)
    save_jpg(normal_out, os.path.join(OUT, "prop_campaign_linen_normal.jpg"), False, 90)
    save_jpg(orm, os.path.join(OUT, "prop_campaign_linen_orm.jpg"), False, 84)

    for pose, (pts, nrm, lows) in drapes.items():
        ob, n_sheet = assemble("Shroud_" + pose, pts, nrm, lows)
        for low in lows:
            bpy.data.objects.remove(low)
        bake_ao(ob, pose, None)
        finish_colors(ob, n_sheet)
        # blend shape "slid": the same sheet as a heap beside the body; the peeking parts shrink away under the floor
        ob.shape_key_add(name="Basis", from_mix=False)
        kb = ob.shape_key_add(name="slid", from_mix=False)
        ox, oy = HEAP_AT[pose]
        for i in range(len(ob.data.vertices)):
            kb.data[i].co = (heap_pts[i] + Vector((ox, oy, 0.0))) if i < n_sheet else Vector((ox, oy, -0.03))
        kb.value = 0.0
        export(ob, os.path.join(OUT, "prop_campaign_shroud_%s.glb" % pose))
        bpy.data.objects.remove(ob)

    ob, n_sheet = assemble("Shroud_heap", heap_pts, heap_nrm, [])
    bake_ao(ob, "heap", None)
    finish_colors(ob, n_sheet)
    export(ob, os.path.join(OUT, "prop_campaign_shroud_heap.glb"))
    with open(os.path.join(CACHE, "shroud_build.json"), "w") as f:
        json.dump({"heap_at_blender": HEAP_AT, "grid": [NX, NY], "sheet_v0": SHEET_V0}, f)


main()
