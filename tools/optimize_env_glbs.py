"""AAA environment GLB mesh optimization (Blender headless).

Decimates over-tessellated raw photogrammetry environment scans (boulders, tree trunks/foliage cards,
rubble piles, fallen logs, furniture, plaster falls) down to clean AAA game-ready budgets while
preserving UVs, material names, object names, silhouettes, and 1K PBR normal/albedo/roughness maps.
Never touches weapons, zombies, or hero rigged/destructible assemblies.

Usage:
  blender --background --python tools/optimize_env_glbs.py
"""
import io
import json
import os
import shutil
import struct
import sys
import bpy
import bmesh

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS_DIR = os.path.join(REPO, "assets", "models")
BACKUP_DIR = r"C:\Users\trayn\.t3\scratch\deadcam_cc0_cache\orig_env_glbs"


def normalize_glb_images_to_jpeg(glb_path, orig_glb_path):
    """Ensure every embedded image matches the original GLB's exact image mimeType/bytes or valid JPEG."""
    with open(orig_glb_path, "rb") as f:
        odata = f.read()
    ojlen = struct.unpack_from("<I", odata, 12)[0]
    oj = json.loads(odata[20:20 + ojlen].decode("utf-8"))
    obin_off = 20 + ojlen + 8
    obin = odata[obin_off:]
    # Map image name -> (mimeType, exact original raw bytes) from the untouched original GLB!
    orig_imgs = {}
    for im in oj.get("images", []):
        nm = im.get("name", "")
        bv_i = im.get("bufferView")
        if nm and bv_i is not None:
            bv = oj["bufferViews"][bv_i]
            bo = bv.get("byteOffset", 0)
            bl = bv["byteLength"]
            orig_imgs[nm] = (im.get("mimeType", "image/jpeg"), obin[bo:bo + bl])

    with open(glb_path, "rb") as f:
        data = f.read()
    jlen = struct.unpack_from("<I", data, 12)[0]
    j = json.loads(data[20:20 + jlen].decode("utf-8"))
    bin_off = 20 + jlen + 8
    raw_bin = bytearray(data[bin_off:])
    bvs = j.get("bufferViews", [])
    replaced = 0
    for im in j.get("images", []):
        nm = im.get("name", "")
        bv_i = im.get("bufferView")
        if bv_i is None:
            continue
        # Match by exact name or stripped suffix (.001)
        cand = orig_imgs.get(nm) or orig_imgs.get(nm.split(".")[0])
        if cand is None:
            # Try substring match against original image names
            for onm, val in orig_imgs.items():
                if onm in nm or nm in onm:
                    cand = val
                    break
        if cand is not None:
            mime, raw_bytes = cand
            while len(raw_bin) % 4 != 0:
                raw_bin.append(0)
            new_off = len(raw_bin)
            raw_bin.extend(raw_bytes)
            bvs[bv_i]["byteOffset"] = new_off
            bvs[bv_i]["byteLength"] = len(raw_bytes)
            im["mimeType"] = mime
            replaced += 1
    if replaced == 0:
        return
    # Compact bufferViews into a clean tightly-packed BIN chunk (drops orphaned old image bytes!)
    new_bin = bytearray()
    for bv in bvs:
        bo = bv.get("byteOffset", 0)
        bl = bv["byteLength"]
        while len(new_bin) % 4 != 0:
            new_bin.append(0)
        bv["byteOffset"] = len(new_bin)
        new_bin.extend(raw_bin[bo:bo + bl])
    while len(new_bin) % 4 != 0:
        new_bin.append(0)
    j["buffers"][0]["byteLength"] = len(new_bin)
    jbytes = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(jbytes) % 4 != 0:
        jbytes += b" "
    total_len = 12 + 8 + len(jbytes) + 8 + len(new_bin)
    out = (
        struct.pack("<4sII", b"glTF", 2, total_len)
        + struct.pack("<I4s", len(jbytes), b"JSON") + jbytes
        + struct.pack("<I4s", len(new_bin), b"BIN\x00") + bytes(new_bin)
    )
    with open(glb_path, "wb") as f:
        f.write(out)

# (filename, target_tris, weld_doubles, is_foliage_tree)
TARGETS = [
    # High-instance outdoor scatter & rocks (biggest triangle multipliers!)
    ("rubble_boulder.glb", 2800, True, False),
    ("pine_roots.glb", 14000, True, False),
    ("coast_rocks.glb", 9000, True, False),
    ("spruce_snag.glb", 4800, True, False),
    ("bark_debris.glb", 3600, True, False),
    ("fallen_log.glb", 2600, True, False),
    ("dead_quiver_branch_01.glb", 3200, True, False),
    ("dry_windfall.glb", 3600, True, False),
    ("fallen_stone_bank.glb", 3400, True, False),
    ("dead_winter_tree.glb", 3600, True, False),
    # High-instance indoor rubble / plaster / masonry scans
    ("plaster_fall.glb", 2600, True, False),
    ("splinter_heap.glb", 2800, True, False),
    ("quarry_fall.glb", 3600, True, False),
    ("broken_lime_plaster.glb", 3400, True, False),
    ("stripped_plaster.glb", 3400, True, False),
    ("split_siding.glb", 5000, False, False),
    ("landing_portal.glb", 7500, False, False),
    ("herringbone_blocks.glb", 9000, False, False),
    # Repeated interior props (preserve hard edges: weld_doubles=False)
    ("wooden_chair.glb", 3400, False, False),
    ("drawer_cabinet.glb", 6500, False, False),
    ("wine_barrel.glb", 2800, False, False),
    ("wooden_crate.glb", 2200, False, False),
    ("wooden_lantern.glb", 2600, False, False),
    # Forest conifer trees (UV-delimited decimation preserves every needle card silhouette!)
    ("winter_pine.glb", 22000, False, True),
    ("young_fir.glb", 13000, False, True),
    ("fir_tree.glb", 13000, False, True),
]


def count_scene_tris():
    tot = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH" and obj.data:
            obj.data.calc_loop_triangles()
            tot += len(obj.data.loop_triangles)
    return tot


def optimize_one(filename, target_tris, weld_doubles, is_foliage_tree):
    src = os.path.join(MODELS_DIR, filename)
    if not os.path.exists(src):
        print(f"SKIP missing: {filename}")
        return

    os.makedirs(BACKUP_DIR, exist_ok=True)
    bak = os.path.join(BACKUP_DIR, filename)
    if not os.path.exists(bak):
        shutil.copy2(src, bak)
    # Always start from the clean un-decimated backup so re-runs are idempotent!
    work_src = bak

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=work_src)

    before_tris = count_scene_tris()
    if before_tris <= target_tris * 1.15:
        print(f"SKIP already lean: {filename:28s} {before_tris:7d} <= {target_tris}")
        return

    ratio = max(0.06, min(0.95, float(target_tris) / float(before_tris)))
    mesh_objs = [o for o in bpy.data.objects if o.type == "MESH" and o.data]

    for obj in mesh_objs:
        if obj.data.users > 1:
            obj.data = obj.data.copy()
        me = obj.data
        me.calc_loop_triangles()
        o_tris = len(me.loop_triangles)
        if o_tris < 300:
            continue

        if weld_doubles:
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
            bm.to_mesh(me)
            bm.free()
            me.update()

        mod = obj.modifiers.new(name="AAA_Decimate", type="DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
        if is_foliage_tree:
            # Preserve every UV island & material boundary so alpha-cutout twig cards never tear!
            mod.delimit = {"UV", "MATERIAL"}
        else:
            mod.delimit = {"MATERIAL"}

        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)

    after_tris = count_scene_tris()

    tmp_out = src + ".opt_tmp.glb"
    bpy.ops.export_scene.gltf(
        filepath=tmp_out,
        export_format="GLB",
        export_image_format="AUTO",
        export_apply=True,
        export_normals=True,
        export_tangents=False,
        export_materials="EXPORT",
        export_yup=True,
    )
    normalize_glb_images_to_jpeg(tmp_out, work_src)

    before_mb = os.path.getsize(work_src) / 1e6
    after_mb = os.path.getsize(tmp_out) / 1e6
    if after_mb >= 9.5:
        print(f"WARN {filename} too large ({after_mb:.2f} MB), keeping original")
        os.remove(tmp_out)
        return
    os.replace(tmp_out, src)
    print(f"OPT  {filename:28s} {before_tris:7d} -> {after_tris:6d} tris ({before_tris/max(after_tris,1):4.1f}x) | {before_mb:5.2f} -> {after_mb:5.2f} MB")


def main():
    for fn, tgt, weld, is_tree in TARGETS:
        optimize_one(fn, tgt, weld, is_tree)


if __name__ == "__main__":
    main()
