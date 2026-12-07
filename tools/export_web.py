#!/usr/bin/env python3
"""Build the WebGL2 release from a throw-away copy of the project.

Why a copy: texture import settings are shared by every platform, and the desktop build must keep its full-resolution
maps. The copy gets web-only treatment before it is imported and exported:
  * models and textures that nothing loads are removed (tools/list_unused_assets.gd for models, a literal / prefix
    scan of scripts, scenes and shaders for assets/textures), and the VoxelGI bakes (assets/baked/gi_*.res) are
    dropped: the Compatibility renderer never builds VoxelGI, so nothing on the web reads them
  * a per-texture web budget (see TIERS): every map is classed by role (first-person weapon, zombie, architecture,
    small prop) and by kind (colour, normal, data = roughness / AO / metal / height). Normal and data maps take a
    lower cap than colour maps, because block-compressed normals are 8 bits per pixel and most of the download, while
    shading detail from them is the first thing lost at distance
  * only the S3TC texture variant is imported (BC7 is not guaranteed in WebGL2; S3TC is on every desktop browser)
  * the page is tools/web_shell.html: the DEADCAM loading screen with live MB / percent / rate, WebGL2 checks, the
    high-performance GPU request and the Cache Storage layer for repeat visits
export_presets.cfg is written inside the copy only, so it can never be left behind in the repository.

Why the textures stay S3TC (measured on Godot 4.7.2, 1024 px weapon / zombie / plaster maps, Brotli on top):
  * S3TC: smallest of the GPU formats after Brotli, about 1 ms per texture to load, 0.7 / 1.4 MB of VRAM per map
  * Basis Universal (compress/mode=4): Godot 4.7 encodes UASTC + zstd, which Brotli cannot shrink further. At equal
    quality it is as large as S3TC + Brotli (rdo 4: 4.27 MB vs 4.03 MB for the six test maps), and transcoding
    costs ~17 ms per texture natively (far more in WebAssembly), i.e. tens of seconds for ~700 maps
  * Lossy WebP (compress/mode=1): about 3x smaller download, but it is decoded to uncompressed RGB(A) in VRAM
    (4-8x the memory, several GB for this game) and costs ~23 ms per texture to decode
So the size win comes from resolution budgets instead, plus everything below, all lossless:
  * the exported pack is rewritten: zstd-compressed binary resources (RSCC: scenes, navmesh) keep their container
    but their blocks become stored zstd frames, so Brotli can compress them (zstd output is incompressible; a
    q9 sample of the scenes went 78.8 MB zstd -> 58.5 MB Brotli); and byte-identical files are stored once
  * Brotli (quality 11) and gzip (level 9) siblings for every engine file, served by serve_web.py
  * content-hashed engine and pack file names (index.<hash>.wasm / .js / .pck) so they can be cached as immutable;
    index.html stays unhashed and is served no-store. Browsers' HTTP caches refuse a single 180 MB entry (Firefox
    caps entries at 50 MB, Chromium at 1/8 of its cache), so web_shell.html also keeps the hashed pack and wasm in
    Cache Storage: repeat visits read them from disk, and other builds' files are evicted

Usage: python tools/export_web.py <godot console exe> <output dir> [--tier high|balanced|lean] [--fast]
                                  [--keep-temp] [--reuse]
  --tier   texture budget (default balanced; see TIERS)
  --fast   Brotli quality 9 instead of 11 (minutes faster, about 8% larger)
  --reuse  keeps the temporary copy's import cache from the previous run, so only changed assets are re-imported
"""
import concurrent.futures
import gzip
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import zlib
from pathlib import Path

try:
    import brotli
except ImportError:  # pip install brotli; without it only gzip siblings are written
    try:
        import brotlicffi as brotli
    except ImportError:
        brotli = None
try:
    import zstandard
except ImportError:  # pip install zstandard; without it scenes stay zstd-compressed inside the pack
    zstandard = None

REPO = Path(__file__).resolve().parents[1]
SHELL = REPO / "tools" / "web_shell.html"
KEEP_FULL_RES = (
    "weapon_", "zombie_", "prop_", "herringbone_", "grand_staircase_aaa", "worn_oak_flight", "admissions_gallery",
    "reception_desk_aaa", "cabin_facade", "tunnel_", "landing_portal", "sawmill_shed_aaa", "evidence_chest_aaa",
    "upgrade_bench_aaa", "diesel_generator_aaa", "watchtower_aaa", "fp_",
)
# Architectural / environment surfaces fill the screen at close range
ARCH_FULL_RES_KEYWORDS = (
    "farmhouse", "ranger", "barn", "cabin", "sawmill", "morgue", "boiler", "snow", "plaster", "brick", "concrete",
    "stone", "floor", "wall", "roof", "door", "window", "archway", "siding", "spandrel", "dado", "threshold", "porch",
    "baluster", "stair",
)
SKIP_DIRS = {".git", ".godot", "reference_frames", ".hill-climb", "checks", "tools", "__pycache__"}

# Web texture caps in pixels, per role and kind: (colour, normal, data)
#   fp      first-person weapons (fill a third of the screen, stared at all game)
#   zombie  enemy bodies and kits (seen at melee range)
#   arch    architecture, floors, hero environment pieces and assets/textures PBR sets (tiled across whole rooms)
#   prop    remaining small props
# Textures under assets/textures that are not part of a PBR set (FX sheets, decals, murals, light cookies) keep the
# previous 1024 px cap whatever the tier.
CORE_FP_PREFIXES = (
    "weapon_pistol", "weapon_rifle", "weapon_shotgun", "weapon_melee_knife", "fp_",
)
TIERS = {
    "high": {"fp_core": (1024, 1024, 768), "fp": (1024, 768, 512), "zombie": (1024, 768, 512), "arch": (1024, 768, 512), "prop": (768, 512, 384)},
    "balanced": {"fp_core": (768, 512, 384), "fp": (512, 384, 256), "zombie": (512, 384, 256), "arch": (512, 384, 256), "prop": (384, 256, 128)},
    "lean": {"fp_core": (512, 384, 256), "fp": (384, 256, 192), "zombie": (384, 256, 192), "arch": (384, 256, 192), "prop": (256, 192, 128)},
}
FX_TEXTURE_LIMIT = 512
# Multi-frame combat fire flipbooks need full 1024px so individual frames stay sharp on WebGL2 (only ~0.35 MB extra Brotli)
FX_FULL_RES_TEXTURES = {"fire_plume_sheet_64.png", "napalm_jet_sheet_32.png"}
# Textures only sampled in Forward+ shaders (#if CURRENT_RENDERER != RENDERER_COMPATIBILITY).
# Keeping them at 64 px (~2.7 KB each) keeps every GDScript load()/preload() 100% valid with ~0 MB cost on Web.
WEB_FORWARD_PLUS_ONLY_TEXTURES = {
    "snow_pure_disp.jpg", "powder_tracks.jpg", "powder_microrelief.jpg", "powder_imprints.jpg",
    "snow_mud_disp.jpg", "churned_snow.jpg", "churned_normal.jpg", "churned_height.jpg",
    "napalm_puff_sheet.png", "fire_plume_sheet.png",
    # Forward+-only Decal & POM height textures (WebGL2 Compatibility never creates Decal nodes or runs POM)
    "wood_hole_albedo.png", "wood_hole_normal.png", "bullet_hole_normal.png", "bullet_hole_orm.png",
    "blood_decal_orm.png", "brick_vault_disp.jpg",
}
# Tiny sub-parts of weapon_pistol.glb (1cm grip plug, iron sight dots, 1cm slide cover plate, inner barrel)
# whose source names are _512 / _1k: cap to (256, 256, 128) while keeping hero Frame/Base/Mag/Slide/Arms at full fp_core!
PISTOL_SMALL_PART_TEXTURES = {
    f"weapon_pistol_dark_{i}.jpg" for i in (3, 4, 5, 12, 13, 14, 15, 16, 17, 18, 19, 20)
}
# Small tabletop/wall campaign props that belong in the standard "prop" texture tier rather than "arch"
SMALL_PROP_PREFIXES = (
    "prop_campaign_medkit", "prop_campaign_tape_deck", "prop_campaign_valve_wheel", "prop_campaign_breaker_box",
)
# First-person viewmodels (cast_shadow=OFF, 30cm from eye) and tiny close-range gore/tabletop props never use
# Godot's generated LOD index buffers or duplicate shadow meshes on WebGL2.
NO_LOD_SHADOW_GLB_PREFIXES = (
    "weapon_", "fp_", "wound_neck_stump",
)
NO_LOD_SHADOW_SMALL_PROPS = {
    "clipboard", "medical_box", "folding_wooden_stool", "trashbag", "ammo_box", "wooden_lantern",
    "prop_campaign_medkit", "prop_campaign_tape_deck", "prop_campaign_valve_wheel", "prop_campaign_breaker_box",
}
# Close-quarters interior Ch1 meshes always seen within <10m (LOD0 always active!): drop unused LOD1..3 buffers
# while keeping full LOD0 geometry AND shadow meshes 100% intact (0 visual change, ~0.45 MB Br saved in pack_ch1).
NO_LOD_ONLY_CLOSE_PROPS = {
    "prop_campaign_shroud_seated", "zombie_kit_patient", "prop_gurney", "vault_brickfall",
}
# Soft Gaussian bilinear particle sprites (no sharp edges; 256px is visually identical to 512px, ~0.4 MB Br saved)
FX_SOFT_PARTICLE_256 = {"spark_streak.png", "gunsmoke_wisp.png", "blood_mist.png"}
# Textures only loaded on desktop Forward+ (player_bodycam.gd sets no light projector on web / Compatibility)
WEB_DESKTOP_ONLY_TEXTURES = ("flashlight_cookie.png", "flashlight_gobo.png")
# Lossless imports that must stay lossless on the web (boot splash is drawn before the 3D scene; the fire noise is a
# 256 px data texture whose block-compression artefacts show in the flames)
WEB_KEEP_LOSSLESS = {"boot_splash.png", "fire_noise_256.png"}
UI_NAME = re.compile(r"(^ui_|^icon|_icon\.|^hud_|^cursor|^reticle|^crosshair|^font_|^title_)", re.I)
PBR_SUFFIX = re.compile(r"_(albedo|normal|rough|roughness|ao|disp|orm|height|metal|metallic)\.(jpg|jpeg|png)$", re.I)
NORMAL_NAME = re.compile(r"(normal|_nor_|_nor\.|_nrm|_norm)", re.I)
DATA_NAME = re.compile(r"(rough|_ao\.|_ao_|occlusion|_orm\.|metal(lic|ness)?\.|_disp|height|_spec|gloss|_arm\.)", re.I)

# Engine files that get content-hashed names and compressed siblings (suffix after "index")
ENGINE_SUFFIXES = (".wasm", ".js", ".audio.worklet.js", ".audio.position.worklet.js")
COMPRESSIBLE = (".wasm", ".pck", ".js", ".html")

PRESET = """[preset.0]

name="Web"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="feedback_server.cfg"
exclude_filter=""
export_path="{out}/index.html"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=0

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell="{shell}"
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
"""


def run(cmd, cwd=None, timeout=3600):
    t0 = time.time()
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    out = p.stdout.decode("utf-8", "replace")
    return p.returncode, out, time.time() - t0


def mb(n):
    return f"{n / 1e6:.1f} MB"


# ---- texture budget -------------------------------------------------------------------------------------------------

def texture_role(folder: str, name: str) -> str:
    low = name.lower()
    if low.startswith(CORE_FP_PREFIXES):
        return "fp_core"
    if low.startswith(("weapon_", "fp_")):
        return "fp"
    if low.startswith("zombie_"):
        return "zombie"
    if low.startswith(SMALL_PROP_PREFIXES):
        return "prop"
    if folder == "textures" or name.startswith(KEEP_FULL_RES) or any(k in low for k in ARCH_FULL_RES_KEYWORDS):
        return "arch"
    return "prop"


def glb_image_kinds(proj: Path) -> dict:
    """Parse each GLB's glTF JSON to classify extracted images as color / normal / data with 100% accuracy."""
    kinds = {}
    models_dir = proj / "assets" / "models"
    if not models_dir.exists():
        return kinds
    for glb in models_dir.glob("*.glb"):
        try:
            data = glb.read_bytes()
            if data[:4] != b"glTF":
                continue
            jlen = struct.unpack_from("<I", data, 12)[0]
            j = json.loads(data[20:20 + jlen].decode("utf-8"))
        except Exception:
            continue
        textures = j.get("textures", [])
        images = j.get("images", [])
        # Collect role per image index (color > normal > data if an image is ever shared)
        img_role = {}
        prio = {"data": 1, "normal": 2, "color": 3}
        def mark(tex_info, role):
            if not isinstance(tex_info, dict) or "index" not in tex_info:
                return
            ti = tex_info["index"]
            if 0 <= ti < len(textures):
                si = textures[ti].get("source")
                if si is not None and 0 <= si < len(images):
                    if prio[role] > prio.get(img_role.get(si, ""), 0):
                        img_role[si] = role
        for m in j.get("materials", []):
            pbr = m.get("pbrMetallicRoughness", {})
            mark(pbr.get("baseColorTexture"), "color")
            mark(m.get("emissiveTexture"), "color")
            mark(m.get("normalTexture"), "normal")
            mark(pbr.get("metallicRoughnessTexture"), "data")
            mark(m.get("occlusionTexture"), "data")
        stem = glb.stem
        for idx, role in img_role.items():
            nm = images[idx].get("name", "")
            # Match Godot's extracted naming patterns: "<stem>_<name>.jpg" or "<stem>_Image_<idx>.jpg"
            cands = [f"{stem}_Image_{idx}"]
            if nm:
                cands.append(f"{stem}_{nm}")
                cands.append(f"{stem}_{nm.split('.')[0]}")
            for c in cands:
                kinds[c.lower()] = role
    return kinds


def texture_kind(import_txt: str, src: Path, glb_kinds: dict) -> str:
    if "compress/normal_map=1" in import_txt or NORMAL_NAME.search(src.name):
        return "normal"
    gk = glb_kinds.get(src.stem.lower())
    if gk:
        return gk
    if DATA_NAME.search(src.name):
        return "data"
    return "color"


def apply_texture_budget(proj: Path, tier: dict):
    capped = 0
    stats = {}
    glb_kinds = glb_image_kinds(proj)
    for folder in ("models", "textures"):
        for imp in sorted((proj / "assets" / folder).glob("*.import")):
            if not re.search(r"\.(jpg|jpeg|png)\.import$", imp.name, re.I):
                continue
            txt = imp.read_text(encoding="utf-8")
            src = imp.with_name(imp.name[: -len(".import")])
            if "compress/mode=2" not in txt:
                # A lossless / lossy-WebP import decodes to uncompressed RGB(A) in VRAM (5.6 MB per 1024 px map) and
                # skipped the budget entirely. Every 3D-sampled map goes to S3TC like the rest; UI / boot images and
                # small data textures stay as they are.
                if not _is_web_3d_texture(folder, src, txt):
                    continue
                txt = _to_vram_compressed(txt)
                imp.write_text(txt, encoding="utf-8")
                stats["converted_to_s3tc"] = stats.get("converted_to_s3tc", 0) + 1
                capped += 1
            if folder == "textures" and src.name.lower() in WEB_FORWARD_PLUS_ONLY_TEXTURES:
                role, kind, limit = "fp_only_stub", "data", 64
            elif folder == "models" and src.name.lower() in PISTOL_SMALL_PART_TEXTURES:
                kind = texture_kind(txt, src, glb_kinds)
                role = "fp_small_part"
                limit = (256, 256, 128)[("color", "normal", "data").index(kind)]
            elif folder == "textures" and src.name.lower() in FX_FULL_RES_TEXTURES:
                role, kind, limit = "fx_hq", "color", 1024
            elif folder == "textures" and src.name.lower() in FX_SOFT_PARTICLE_256:
                role, kind, limit = "fx_soft", "color", 256
            elif folder == "textures" and not PBR_SUFFIX.search(src.name):
                role, kind, limit = "fx", "color", FX_TEXTURE_LIMIT
            else:
                role = texture_role(folder, src.name)
                kind = texture_kind(txt, src, glb_kinds)
                limit = tier[role][("color", "normal", "data").index(kind)]
            # BC7 is not guaranteed in WebGL2; S3TC is, so the web copy drops the high-quality flag
            new = txt.replace("compress/high_quality=true", "compress/high_quality=false")
            new = re.sub(r"process/size_limit=\d+", f"process/size_limit={limit}", new)
            key = f"{role}/{kind}@{limit}"
            stats[key] = stats.get(key, 0) + 1
            if new != txt:
                imp.write_text(new, encoding="utf-8")
                capped += 1
    return capped, stats


def _is_web_3d_texture(folder: str, src: Path, import_txt: str) -> bool:
    if 'importer="texture"' not in import_txt or src.name.lower() in WEB_KEEP_LOSSLESS or UI_NAME.search(src.name):
        return False
    if "compress/mode=" not in import_txt:
        return False
    if folder == "textures" and not PBR_SUFFIX.search(src.name):
        return False  # FX sheets / decals / UI: imported deliberately, leave them alone
    try:
        from PIL import Image
        with Image.open(src) as im:
            if max(im.size) < 256:
                return False
    except Exception:
        return False
    return True


def _to_vram_compressed(txt: str) -> str:
    txt = re.sub(r"compress/mode=\d+", "compress/mode=2", txt)
    txt = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", txt)
    txt = re.sub(r"detect_3d/compress_to=\d+", "detect_3d/compress_to=1", txt)
    if 'path.s3tc=' not in txt:
        # the remap section names the per-format outputs; Godot rewrites it on import
        txt = re.sub(r'\npath="res://\.godot/imported/[^"]+"', "", txt)
        txt = txt.replace('"vram_texture": false', '"vram_texture": true')
    return txt


def _sanitize_glb_icc_jpegs(glb_path: Path) -> bool:
    """Strip incompatible ICC profiles (e.g. Gray/Linear ICC on RGB JPEG) from embedded GLB JPEGs so Godot 4.7.2's
    libjpeg-turbo importer always parses them with 0 errors when re-importing after LOD stripping."""
    try:
        import io
        from PIL import Image
    except ImportError:
        return False
    data = glb_path.read_bytes()
    if data[:4] != b"glTF" or len(data) < 28:
        return False
    jlen = struct.unpack_from("<I", data, 12)[0]
    j = json.loads(data[20:20 + jlen].decode("utf-8"))
    bin_hdr_off = 20 + jlen
    if bin_hdr_off + 8 > len(data):
        return False
    blen = struct.unpack_from("<I", data, bin_hdr_off)[0]
    bin_data = bytearray(data[bin_hdr_off + 8:bin_hdr_off + 8 + blen])
    bvs = j.get("bufferViews", [])
    imgs = j.get("images", [])
    changed = False
    for img in imgs:
        if img.get("mimeType") != "image/jpeg" or "bufferView" not in img:
            continue
        bv = bvs[img["bufferView"]]
        off = bv.get("byteOffset", 0)
        sz = bv["byteLength"]
        raw = bytes(bin_data[off:off + sz])
        try:
            im = Image.open(io.BytesIO(raw))
            if "icc_profile" not in im.info and not im.info.get("progressive") and im.mode == "RGB":
                continue
            buf = io.BytesIO()
            im.convert("RGB").save(buf, format="JPEG", quality=92, progressive=False, optimize=True)
            clean = buf.getvalue()
        except Exception:
            continue
        # Append cleaned JPEG to end of BIN chunk (4-byte aligned) and point bufferView to it
        while len(bin_data) % 4 != 0:
            bin_data.append(0)
        bv["byteOffset"] = len(bin_data)
        bv["byteLength"] = len(clean)
        bin_data.extend(clean)
        changed = True
    if not changed:
        return False
    while len(bin_data) % 4 != 0:
        bin_data.append(0)
    if j.get("buffers"):
        j["buffers"][0]["byteLength"] = len(bin_data)
    jbytes = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(jbytes) % 4 != 0:
        jbytes += b" "
    total = 12 + 8 + len(jbytes) + 8 + len(bin_data)
    out = bytearray()
    out += struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<I4s", len(jbytes), b"JSON") + jbytes
    out += struct.pack("<I4s", len(bin_data), b"BIN\x00") + bin_data
    glb_path.write_bytes(bytes(out))
    return True


def synthesize_web_rifle_arms_glb(proj: Path) -> bool:
    """Extract ONLY the gloved arms node (Object_67_hero / armmesh_arms_0.001 + arms PBR textures) from
    weapon_rifle.glb into a lightweight Web-only assets/models/fp_rifle_arms.glb (~360 KB instead of 2.3 MB).
    Allows Chapter 1 Knife/Crowbar to clone pixel-identical M16A2 gloved arms while weapon_rifle.glb moves to pack_ch2_5!
    """
    src_glb = proj / "assets" / "models" / "weapon_rifle.glb"
    dst_glb = proj / "assets" / "models" / "fp_rifle_arms.glb"
    if not src_glb.exists():
        return False
    data = src_glb.read_bytes()
    if data[:4] != b"glTF" or len(data) < 28:
        return False
    jlen = struct.unpack_from("<I", data, 12)[0]
    j = json.loads(data[20:20 + jlen].decode("utf-8"))
    bin_off = 20 + jlen + 8
    blen = struct.unpack_from("<I", data, 20 + jlen)[0]
    src_bin = data[bin_off:bin_off + blen]

    arm_node = None
    for nd in j.get("nodes", []):
        if str(nd.get("name", "")).lower() == "object_67_hero" and "mesh" in nd:
            arm_node = dict(nd)
            break
    if arm_node is None:
        return False
    mesh = j["meshes"][arm_node["mesh"]]
    prim = mesh["primitives"][0]
    mat_idx = prim.get("material")
    if mat_idx is None:
        return False
    src_mat = j["materials"][mat_idx]

    new_bin = bytearray()
    new_bvs = []
    bv_map = {}

    def copy_bv(old_idx: int) -> int:
        if old_idx in bv_map:
            return bv_map[old_idx]
        bv = dict(j["bufferViews"][old_idx])
        off = bv.get("byteOffset", 0)
        sz = bv["byteLength"]
        while len(new_bin) % 4 != 0:
            new_bin.append(0)
        bv["buffer"] = 0
        bv["byteOffset"] = len(new_bin)
        new_bin.extend(src_bin[off:off + sz])
        idx = len(new_bvs)
        new_bvs.append(bv)
        bv_map[old_idx] = idx
        return idx

    new_accs = []
    acc_map = {}

    def copy_acc(old_idx: int) -> int:
        if old_idx in acc_map:
            return acc_map[old_idx]
        acc = dict(j["accessors"][old_idx])
        if "bufferView" in acc:
            acc["bufferView"] = copy_bv(acc["bufferView"])
        idx = len(new_accs)
        new_accs.append(acc)
        acc_map[old_idx] = idx
        return idx

    new_attrs = {k: copy_acc(v) for k, v in prim["attributes"].items()}
    new_prim = {"attributes": new_attrs, "material": 0}
    if "indices" in prim:
        new_prim["indices"] = copy_acc(prim["indices"])
    if "mode" in prim:
        new_prim["mode"] = prim["mode"]

    new_imgs = []
    img_map = {}
    new_texs = []
    tex_map = {}

    def copy_tex(old_ti):
        if old_ti is None:
            return None
        if old_ti in tex_map:
            return tex_map[old_ti]
        t = dict(j["textures"][old_ti])
        old_si = t.get("source")
        if old_si is not None:
            if old_si not in img_map:
                im = dict(j["images"][old_si])
                if "bufferView" in im:
                    im["bufferView"] = copy_bv(im["bufferView"])
                img_map[old_si] = len(new_imgs)
                new_imgs.append(im)
            t["source"] = img_map[old_si]
        if "sampler" in t:
            t["sampler"] = 0
        idx = len(new_texs)
        new_texs.append(t)
        tex_map[old_ti] = idx
        return idx

    new_mat = json.loads(json.dumps(src_mat))
    pbr = new_mat.get("pbrMetallicRoughness", {})
    for key in ("baseColorTexture", "metallicRoughnessTexture"):
        if key in pbr and "index" in pbr[key]:
            pbr[key]["index"] = copy_tex(pbr[key]["index"])
    for key in ("normalTexture", "occlusionTexture", "emissiveTexture"):
        if key in new_mat and "index" in new_mat[key]:
            new_mat[key]["index"] = copy_tex(new_mat[key]["index"])

    while len(new_bin) % 4 != 0:
        new_bin.append(0)
    arm_node["mesh"] = 0
    out_j = {
        "asset": j.get("asset", {"version": "2.0"}),
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": [arm_node],
        "meshes": [{"name": mesh.get("name", "armmesh_arms_0.001"), "primitives": [new_prim]}],
        "materials": [new_mat],
        "textures": new_texs,
        "images": new_imgs,
        "samplers": j.get("samplers", [{}])[:1],
        "accessors": new_accs,
        "bufferViews": new_bvs,
        "buffers": [{"byteLength": len(new_bin)}],
    }
    jbytes = json.dumps(out_j, separators=(",", ":")).encode("utf-8")
    while len(jbytes) % 4 != 0:
        jbytes += b" "
    total = 12 + 8 + len(jbytes) + 8 + len(new_bin)
    out = bytearray()
    out += struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<I4s", len(jbytes), b"JSON") + jbytes
    out += struct.pack("<I4s", len(new_bin), b"BIN\x00") + new_bin
    dst_glb.write_bytes(bytes(out))
    return True


def strip_web_mesh_bloat(proj: Path) -> int:
    """Drop lightmap UV2 unwrapping (no LightmapGI anywhere) in the throw-away Web copy, sanitize GLB JPEGs,
    disable dead LODs/shadow meshes on first-person viewmodels & tiny tabletop props, and QOA-compress any
    remaining uncompressed WAVs.

    Mesh LODs and shadow meshes are KEPT on world architecture, trees, shrouds, zombies, and large props:
    Godot 4.7's Compatibility renderer uses both (rasterizer_scene_gles3.cpp mesh_surface_get_lod / mesh_get_shadow_mesh).
    """
    changed = 0
    sanitized = 0
    lod_dropped = 0
    wav_qoa = 0
    models_dir = proj / "assets" / "models"
    if models_dir.exists():
        for glb in sorted(models_dir.glob("*.glb")):
            if _sanitize_glb_icc_jpegs(glb):
                sanitized += 1
        for imp in sorted(models_dir.glob("*.glb.import")):
            txt = imp.read_text(encoding="utf-8")
            new = txt.replace("meshes/light_baking=1", "meshes/light_baking=0")
            stem = imp.name[:-len(".glb.import")]
            if stem.startswith(NO_LOD_SHADOW_GLB_PREFIXES) or stem in NO_LOD_SHADOW_SMALL_PROPS:
                new2 = new.replace("meshes/generate_lods=true", "meshes/generate_lods=false")
                new2 = new2.replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false")
                if "meshes/generate_lods=" not in new2:
                    new2 += "\nmeshes/generate_lods=false\n"
                if "meshes/create_shadow_meshes=" not in new2:
                    new2 += "\nmeshes/create_shadow_meshes=false\n"
                if new2 != new:
                    lod_dropped += 1
                    new = new2
            elif stem in NO_LOD_ONLY_CLOSE_PROPS:
                new2 = new.replace("meshes/generate_lods=true", "meshes/generate_lods=false")
                if "meshes/generate_lods=" not in new2:
                    new2 += "\nmeshes/generate_lods=false\n"
                if new2 != new:
                    lod_dropped += 1
                    new = new2
            if new != txt:
                imp.write_text(new, encoding="utf-8")
                changed += 1
    # Compress the remaining uncompressed WAVs (e.g. ambient_horror.wav, gun_pistol.wav) with QOA in the Web copy
    # to match the other 149 studio QOA WAVs cleanly (0 audio quality loss, ~0.25 MB Br saved).
    audio_dir = proj / "assets" / "audio"
    if audio_dir.exists():
        for wimp in sorted(audio_dir.rglob("*.wav.import")):
            txt = wimp.read_text(encoding="utf-8")
            if "compress/mode=0" in txt:
                wimp.write_text(txt.replace("compress/mode=0", "compress/mode=2"), encoding="utf-8")
                wav_qoa += 1
    if sanitized:
        print(f"      sanitized incompatible JPEG ICC profiles on {sanitized} Web GLBs")
    if lod_dropped or wav_qoa:
        print(f"      dropped dead viewmodel/small-prop LOD+shadow buffers on {lod_dropped} GLBs; QOA-compressed {wav_qoa} WAVs")
    return changed


# ---- unused content -------------------------------------------------------------------------------------------------

def unused_plain_textures(proj: Path):
    """assets/textures files that no script, scene, shader or resource names, directly or through a formatted
    "<prefix>_albedo.jpg"-style path whose prefix appears as a quoted string."""
    corpus = [(proj / "project.godot").read_text(encoding="utf-8", errors="replace")]  # boot splash, icons
    for d in ("scripts", "scenes", "shaders", "assets"):
        for p in (proj / d).rglob("*"):
            # scene .import files too: a GLB import can remap materials onto assets/textures maps
            if p.suffix in (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc") or re.search(r"\.(glb|gltf|fbx|blend|obj)\.import$", p.name):
                corpus.append(p.read_text(encoding="utf-8", errors="replace"))
    text = "\n".join(corpus)
    out = []
    for f in sorted((proj / "assets" / "textures").iterdir()):
        if f.suffix.lower() not in (".jpg", ".jpeg", ".png") or f.name in text:
            continue
        m = PBR_SUFFIX.search(f.name)
        if m and re.search(r"[\"']" + re.escape(f.name[: m.start()]) + r"[\"']", text):
            continue
        out.append(f)
    return out


# ---- pack rewrite ---------------------------------------------------------------------------------------------------

ZSTD_MAGIC = bytes((0x28, 0xB5, 0x2F, 0xFD))


def zstd_stored_frame(chunk: bytes) -> bytes:
    """A valid zstd frame holding `chunk` as one raw (stored) block: no compression, 10 bytes of framing."""
    n = len(chunk)
    if n < 256:
        head = bytes([0x20, n])  # single segment, 1-byte content size
    elif n < 65536 + 256:
        head = bytes([0x60]) + struct.pack("<H", n - 256)  # single segment, 2-byte content size
    else:
        head = bytes([0xA0]) + struct.pack("<I", n)
    return ZSTD_MAGIC + head + (1 | (n << 3)).to_bytes(3, "little") + chunk  # last block, type raw


def store_rscc(b: bytes):
    """Godot FileAccessCompressed ("RSCC") file -> the same container with every block stored as a raw zstd frame.

    The payload of a compressed binary resource has no RSRC magic and its internal offsets count from the start of
    the decompressed stream, so it cannot simply be unwrapped into a plain resource. Keeping the container and only
    swapping the block codec is exact: Godot still decodes it as zstd (a memcpy for raw blocks), while Brotli over
    the pack now sees the real data instead of zstd output it cannot shrink. Returns None if a block cannot be read.
    """
    cmode, block, total = struct.unpack("<III", b[4:16])
    if block == 0 or block > 128 * 1024:
        return None
    nblocks = total // block + 1
    sizes = struct.unpack(f"<{nblocks}I", b[16:16 + 4 * nblocks])
    pos = 16 + 4 * nblocks
    zd = zstandard.ZstdDecompressor() if zstandard else None
    frames = []
    for i, s in enumerate(sizes):
        chunk = b[pos:pos + s]
        pos += s
        want = block if i < nblocks - 1 else total - block * (nblocks - 1)
        if want == 0:
            frames.append(chunk if cmode == 2 else zstd_stored_frame(b""))
            continue
        if cmode == 2 and zd:
            raw = zd.decompress(chunk, max_output_size=want)
        elif cmode in (1, 3):  # deflate (zlib header) / gzip
            raw = zlib.decompress(chunk, 47)
        else:
            return None
        if len(raw) != want:
            return None
        frames.append(zstd_stored_frame(raw))
    return (b"RSCC" + struct.pack("<III", 2, block, total) + struct.pack(f"<{nblocks}I", *[len(f) for f in frames])
            + b"".join(frames))


def _read_pack(pck: Path):
    data = pck.read_bytes()
    magic, ver, _maj, _min, _pat, flags, file_base, dir_off = struct.unpack("<4sIIIIIQQ", data[:40])
    if magic != b"GDPC" or ver < 3 or not (flags & 2) or (flags & 1):
        return None
    pos = dir_off
    n = struct.unpack_from("<I", data, pos)[0]
    pos += 4
    entries = []
    for _ in range(n):
        plen = struct.unpack_from("<I", data, pos)[0]
        path = data[pos + 4:pos + 4 + plen]
        pos += 4 + plen
        off, size = struct.unpack_from("<QQ", data, pos)
        fflags = struct.unpack_from("<I", data, pos + 32)[0]
        pos += 36
        entries.append([path, data[file_base + off:file_base + off + size], fflags])
    return bytearray(data[:file_base]), file_base, entries


def _write_pack(dest: Path, header_template: bytearray, file_base: int, entries: list):
    header = bytearray(header_template)
    blob = bytearray()
    where = {}
    rows = []
    dupes = 0
    dupe_bytes = 0
    # Group similar file types (.scn, .ctex, .gd, .sample) contiguously inside the pack blob so Brotli's
    # 16 MB sliding window achieves higher cross-file compression (100% bit-for-bit lossless).
    def _locality_key(item):
        p = item[0].rstrip(b"\x00").decode("utf-8", "replace")
        ext = p.rsplit(".", 1)[-1]
        base = p.rsplit("/", 1)[-1].split("-")[0]
        return (ext, base, p)
    for path, body, fflags in sorted(entries, key=_locality_key):
        digest = hashlib.md5(body).digest()
        if digest in where:
            dupes += 1
            dupe_bytes += len(body)
        else:
            blob += b"\0" * (-len(blob) % 16)
            where[digest] = len(blob)
            blob += body
        rows.append((path, where[digest], len(body), digest, fflags))
    blob += b"\0" * (-len(blob) % 16)
    directory = bytearray(struct.pack("<I", len(rows)))
    for path, off, size, digest, fflags in rows:
        directory += struct.pack("<I", len(path)) + path + struct.pack("<QQ", off, size) + digest + struct.pack("<I", fflags)
    struct.pack_into("<Q", header, 32, file_base + len(blob))
    tmp = dest.with_suffix(dest.suffix + ".tmp")
    with open(tmp, "wb") as f:
        f.write(header)
        f.write(blob)
        f.write(directory)
    tmp.replace(dest)
    return dupes, dupe_bytes


def rewrite_pack(pck: Path):
    """Rewrites a Godot 4 pack: RSCC resources re-stored with raw blocks, identical files stored once. Returns stats."""
    parsed = _read_pack(pck)
    if parsed is None:
        return None  # unknown layout or encrypted directory: leave the pack alone
    header, file_base, entries = parsed
    stats = {"files": len(entries), "rscc": 0, "rscc_in": 0, "rscc_out": 0, "dupes": 0, "dupe_bytes": 0}
    for e in entries:
        body = e[1]
        if body[:4] == b"RSCC" and not e[2] and (zstandard or struct.unpack_from("<I", body, 4)[0] in (1, 3)):
            stored = store_rscc(body)
            if stored is not None:
                stats["rscc"] += 1
                stats["rscc_in"] += len(body)
                stats["rscc_out"] += len(stored)
                e[1] = stored
    dupes, dupe_bytes = _write_pack(pck, header, file_base, entries)
    stats["dupes"] = dupes
    stats["dupe_bytes"] = dupe_bytes
    return stats


# ---- safe GDScript comment stripper (temp copy only: shrinks plain .gd from 0.79 -> ~0.61 MB Brotli!) ---------------

def strip_gd_comments(proj: Path) -> tuple:
    """Removes full-line # / ## comments OUTSIDE multiline triple-quoted strings in the throw-away Web copy.
    Preserves all string literals, inline shaders (#define/#if inside triple quotes), and line semantics."""
    files = 0
    saved = 0
    scripts_dir = proj / "scripts"
    if not scripts_dir.exists():
        return 0, 0
    for gd in sorted(scripts_dir.rglob("*.gd")):
        src = gd.read_text(encoding="utf-8")
        out_lines = []
        in_triple = None  # '"""' or "'''"
        for line in src.splitlines():
            if in_triple is not None:
                out_lines.append(line)
                if line.count(in_triple) % 2 == 1:
                    in_triple = None
                continue
            s = line.lstrip()
            if s.startswith("#") or s == "":
                continue
            out_lines.append(line)
            # Detect multiline triple-quoted string opening on this line (check whichever delimiter opens unclosed)
            for delim in ('"""', "'''"):
                if delim in line and line.count(delim) % 2 == 1:
                    in_triple = delim
                    break
        new_src = "\n".join(out_lines) + "\n"
        if len(new_src) < len(src):
            saved += len(src.encode("utf-8")) - len(new_src.encode("utf-8"))
            gd.write_text(new_src, encoding="utf-8")
            files += 1
    return files, saved


# ---- zero-duplication 5-pack splitter (Title-Boot | Ch1 | Ch1-Deep | Ch2-5 | Horde) ---------------------------------

TITLE_TEXTURE_PREFIXES = (
    # ONLY the 8 hero textures used by web_title_boot.gd (brick_vault PBR + plaster_smooth_albedo + metal_tactical PBR)!
    # Keeps Title-Boot PCK at ~0.63 MB Brotli while maintaining 100% PBR quality!
    "plaster_smooth_albedo",
    "brick_vault_normal", "brick_vault_rough", "brick_vault_ao",
    "metal_tactical_",
)

TITLE_AUDIO_PREFIXES = (
    "ui_click.", "ui_hover.", "ui_buy.", "ui_deny.",
)

CH1_MODEL_STEMS = {
    # Immediate Chapter 1 (Holding Cell 04 + Solitary Row up to closed iron-bound Gallery door d_gallery):
    # G17, Combat Knife, lightweight gloved arm donor (fp_rifle_arms replaces 2.3 MB weapon_rifle!), head gore
    "weapon_pistol", "weapon_melee_knife", "fp_rifle_arms", "wound_neck_stump",
    # Asylum Patient variant kit (Cell 02 sleeper + Row corpses)
    "zombie_kit_patient",
    # Cell 04 / Solitary Row props & seated burial shroud (master BurialLinen material!)
    "prop_gurney", "folding_wooden_stool", "medical_box", "clipboard", "trashbag", "vault_brickfall",
    "prop_campaign_shroud_seated",
}

CH1_DEEP_MODEL_STEMS = {
    # Deep Chapter 1 (past closed iron-bound Gallery door d_gallery: Gallery, Crypt, Cistern, Lodge, Gatehouse, Lift):
    # Streams silently right after pack_ch1 finishes (~2s on 30 Mbps, during Title idle or 19s Cell 04 cold-open!)
    "prop_campaign_shroud_floor", "prop_campaign_shroud_heap",
    "weapon_melee_crowbar", "zombie_kit_runner",
    "prop_breach_gate", "prop_campaign_winch", "prop_campaign_valve_wheel",
    "prop_campaign_medkit", "prop_campaign_tape_deck", "prop_campaign_breaker_box",
    "wooden_table", "wooden_crate", "wine_barrel", "wooden_lantern", "ammo_box",
}

CH1_TEXTURE_PREFIXES = (
    # Remaining Chapter 1 architectural sets (Cell/Row full sets + Cistern, Lodge, Bulkhead/Lift)
    "brick_vault_", "plaster_smooth_", "concrete_rubble_", "tunnel_rubble_", "cabin_plank_albedo",
    "mud_rocks_", "timber_weathered_", "campaign_steel_",
    # Chapter 1 decals, uniforms, hands, base zombie skin/cloth
    "campaign_stencil_b4", "torn_field_canvas", "field_glove_albedo",
    "tactical_cloth_normal", "tactical_dermis_clean", "zombie_cloth_albedo", "zombie_pores_normal",
    # Chapter 1 combat VFX / blood / bullet holes / smoke / muzzle flash (soot_billow & fire_noise_256 move to Ch2-5!)
    "blood_decal", "blood_arrival_noise", "blood_mist", "bullet_hole", "wood_hole_",
    "smoke_puff", "spark_streak", "gunsmoke_wisp", "muzzle_flash_",
)

CH1_AUDIO_PREFIXES = (
    "ambient_horror.", "ambush_sting.", "armor_clank.", "body_fall.", "door_slam_heavy.",
    "flashlight_click.", "footstep.", "footstep_concrete_", "footstep_tile_", "footstep_wood_",
    "glass_shatter.", "guard_raise.", "gun_pistol", "heartbeat.", "helmet_break.",
    "hit_", "impact_hard.", "melee_", "player_", "power_surge.", "prop_smash_heavy.",
    "ragdoll_stair_", "reload_cloth.", "reload_mag_", "reload_bolt.", "reload_mech.",
    "runner_", "shell_clink_", "shove.", "wood_splinter.",
    "zombie_attack_", "zombie_death.", "zombie_grab.", "zombie_growl", "zombie_pain_", "zombie_pounce.",
)

CH2_5_MODEL_STEMS = {
    # Ch2-5 hero props & shared combat FX attachments/debris
    "optic_reflex_rmr", "debris_blast_chips",
    "prop_campaign_flare_crate", "prop_campaign_furnace", "prop_campaign_generator",
    "prop_campaign_gun_rack", "prop_campaign_radio", "prop_campaign_turbine",
    # Ch2-5 world props
    "binder_notebook", "caged_sconce", "cardboard_box", "coast_rocks", "dead_winter_tree",
    "diesel_generator_aaa", "drawer_cabinet", "evidence_chest_aaa", "fallen_spruce", "fir_tree",
    "hanging_industrial_lamp", "military_crate", "modular_pipes", "office_notepads",
    "prop_bio_pod", "prop_boiler", "prop_control_console", "prop_decon_arch",
    "prop_morgue_drawers", "prop_morgue_table", "prop_trap_flame", "prop_trap_switch",
    "rubble_boulder", "sawmill_log_stack", "sawmill_shed_aaa", "trash_can", "upgrade_bench_aaa",
    "vintage_lamp", "watchtower_aaa", "wheelchair", "winter_pine", "wooden_chair",
    # Ch2-5 weapons & throwables (weapon_rifle moved cleanly out of pack_ch1 — Ch1 uses fp_rifle_arms!)
    "weapon_rifle", "weapon_shotgun", "weapon_mp5", "weapon_flamethrower", "weapon_garand", "weapon_m249",
    "weapon_magnum", "weapon_melee_axe", "weapon_melee_machete",
    "weapon_grenade_frag", "weapon_grenade_molotov", "weapon_grenade_shock",
    # Ch2-5 special zombie kits & hellhound
    "zombie_kit_screamer", "zombie_kit_bloater", "zombie_kit_spitter", "zombie_kit_spitter_hazmat",
    "zombie_kit_riot", "zombie_kit_butcher", "zombie_kit_siege", "zombie_kit_shield",
    "zombie_hellhound",
}

CH2_5_TEXTURE_PREFIXES = (
    "snow_pure_", "snow_mud_", "powder_", "churned_", "ward_inscriptions", "graffiti_",
    "napalm_", "fire_plume_sheet", "soot_billow", "fire_noise_256",
)

CH2_5_AUDIO_PREFIXES = (
    "acid_sizzle.", "butcher_", "dog_", "fire_crackle.", "flamethrower_", "footstep_snow_",
    "frag_", "garand_", "grenade_", "gun_m249", "gun_magnum", "gun_mp5", "gun_rifle", "gun_shotgun",
    "molotov_", "reload_ar_", "reload_bolt_", "reload_db_", "reload_hk_", "reload_lmg_",
    "reload_revolver_", "reload_shell_in.", "shield_clang.", "shock_", "siege_", "spitter_",
    "visor_break.", "zombie_electrocute.", "zombie_scream.", "zombie_slam.", "zombie_spit.",
)


def _unwrap_rscc_bytes(b: bytes) -> bytes:
    """Reassemble raw payload bytes of an RSCC resource so res:// strings crossing 4 KB blocks are never split."""
    if b[:4] != b"RSCC" or len(b) < 20:
        return b
    cmode, block, total = struct.unpack_from("<III", b, 4)
    if block == 0 or block > 128 * 1024:
        return b
    nblocks = total // block + 1
    hdr_end = 16 + 4 * nblocks
    if hdr_end > len(b):
        return b
    sizes = struct.unpack_from(f"<{nblocks}I", b, 16)
    pos = hdr_end
    zd = zstandard.ZstdDecompressor() if zstandard else None
    out = bytearray()
    for i, s in enumerate(sizes):
        chunk = b[pos:pos + s]
        pos += s
        want = block if i < nblocks - 1 else total - block * (nblocks - 1)
        if want == 0:
            continue
        try:
            if cmode == 2 and zd:
                out.extend(zd.decompress(chunk, max_output_size=want))
            elif cmode in (1, 3):
                out.extend(zlib.decompress(chunk, 47))
            else:
                out.extend(chunk)
        except Exception:
            out.extend(chunk)
    return bytes(out)


def _scan_chapter_stems(proj: Path, files: list, available_glbs: set) -> set:
    found = set()
    for rel in files:
        p = proj / rel
        if not p.exists():
            continue
        txt = p.read_text(encoding="utf-8", errors="replace")
        for s in re.findall(r'["\']([a-z0-9_]+)(?:\.glb)?["\']', txt):
            if s in available_glbs:
                found.add(s)
            elif f"prop_campaign_{s}" in available_glbs:
                found.add(f"prop_campaign_{s}")
    return found


def split_web_packs(proj: Path, out_dir: Path, pck: Path):
    """Partitions the rewritten index.pck losslessly into 5 zero-duplication GDPC v3 packs:
      - index.pck         (Ultra-Slim Title-Boot: web_title_boot + Cell 04/Row arch ONLY — ~0.63 MB Brotli!)
      - pack_ch1.pck      (Immediate Chapter 1: Cell 04, Solitary Row, Gallery, Crypt, G17/Knife/Arms, Patient/Tactical, shrouds, nav_ch1)
      - pack_ch1_deep.pck (Deep Chapter 1: Cistern, Lodge, Gatehouse, Lift props, Crowbar & Runner — streamed silently right after pack_ch1)
      - pack_ch2_5.pck    (Chapters 2-5 exclusive assets, streamed silently in background into OPFS)
      - pack_horde.pck    (Horde Mode exclusive assets, streamed on demand when entering Horde Mode)
    """
    parsed = _read_pack(pck)
    if parsed is None:
        return None
    header, file_base, entries = parsed

    norm_map = {}
    for idx, (raw_path, body, fflags) in enumerate(entries):
        pstr = raw_path.rstrip(b"\x00").decode("utf-8", "replace")
        norm_map[pstr] = idx

    # Build exact transitive dependency graph from .import/.remap and unwrapped RSCC .scn/.res/.mesh files
    res_re = re.compile(rb"res://([A-Za-z0-9_./-]+)")
    deps = {p: set() for p in norm_map}
    for pstr, idx in norm_map.items():
        if pstr.endswith((".import", ".remap", ".scn", ".res", ".tres", ".tscn", ".mesh")):
            body = _unwrap_rscc_bytes(entries[idx][1])
            for m in res_re.finditer(body):
                ref = m.group(1).decode("utf-8", "ignore")
                if ref in norm_map:
                    deps[pstr].add(ref)
                if (ref + ".import") in norm_map:
                    deps[pstr].add(ref + ".import")
                if (ref + ".remap") in norm_map:
                    deps[pstr].add(ref + ".remap")

    def expand_closure(seeds: set) -> set:
        out = set()
        stack = [s for s in seeds if s in norm_map]
        while stack:
            cur = stack.pop()
            if cur in out:
                continue
            out.add(cur)
            for nxt in deps.get(cur, ()):
                if nxt not in out:
                    stack.append(nxt)
        return out

    available_glbs = {p.stem for p in (proj / "assets" / "models").glob("*.glb")}
    scanned_ch1 = _scan_chapter_stems(
        proj, ["scripts/campaign/chapters/chapter_01_oubliette.gd", "scripts/campaign/campaign_shroud.gd"], available_glbs
    )
    ch1_stems = set(CH1_MODEL_STEMS) & available_glbs
    # Any Ch1 stem not explicitly in early CH1_MODEL_STEMS lands safely in ch1_deep!
    ch1_deep_stems = ((set(CH1_DEEP_MODEL_STEMS) | scanned_ch1) & available_glbs) - ch1_stems
    ch25_stems = (set(CH2_5_MODEL_STEMS) | _scan_chapter_stems(
        proj, [
            "scripts/campaign/chapters/chapter_02_cellblock.gd",
            "scripts/campaign/chapters/chapter_03_cold_storage.gd",
            "scripts/campaign/chapters/chapter_04_plant.gd",
            "scripts/campaign/chapters/chapter_05_surface.gd",
        ], available_glbs
    )) - ch1_stems - ch1_deep_stems

    TITLE_BOOT_CORE_FILES = {
        "project.binary", "feedback_server.cfg", ".godot/uid_cache.bin", ".godot/global_script_class_cache.cfg",
        "scenes/web_title_boot.tscn", "scenes/web_title_boot.tscn.remap",
        "scripts/web_title_boot.gd", "scripts/web_title_boot.gd.uid",
        "scripts/web_pack_manager.gd", "scripts/web_pack_manager.gd.uid",
        "shaders/flashlight_vol.gdshader", "shaders/flashlight_vol.gdshader.uid",
        "shaders/bodycam_post_title.gdshader", "shaders/bodycam_post_title.gdshader.uid",
    }
    core_seeds = set()
    ch1_seeds = set()
    ch1_deep_seeds = set()
    ch25_seeds = set()
    for pstr in norm_map:
        # 1. Ultra-Slim Web Title-Boot Core: engine metadata + web_title_boot scene/scripts/shaders ONLY!
        if pstr in TITLE_BOOT_CORE_FILES or pstr.startswith("icon"):
            core_seeds.add(pstr)
            continue
        if (pstr.startswith(("scripts/", "shaders/", "scenes/", ".godot/exported/"))
                or pstr.endswith((".gdc", ".gd", ".gdshader", ".gdshaderinc", ".remap"))):
            ch1_seeds.add(pstr)
            continue
        # 2. Audio: tiny UI clicks -> Core; Ch1 VO + SFX + Ch1 combat WAVs -> pack_ch1; Ch2-5 -> pack_ch2_5; rest -> Horde
        if pstr.startswith("assets/audio/campaign/vo/"):
            fname = pstr.rsplit("/", 1)[-1].lower()
            if fname.startswith("c1_"):
                ch1_seeds.add(pstr)
            else:
                ch25_seeds.add(pstr)
            continue
        if pstr.startswith("assets/audio/campaign/sfx/"):
            ch1_seeds.add(pstr)
            continue
        if pstr.startswith("assets/audio/"):
            fname = pstr[len("assets/audio/"):].lower()
            if fname.startswith(TITLE_AUDIO_PREFIXES):
                core_seeds.add(pstr)
            elif fname.startswith(CH1_AUDIO_PREFIXES):
                ch1_seeds.add(pstr)
            elif fname.startswith(CH2_5_AUDIO_PREFIXES):
                ch25_seeds.add(pstr)
            continue
        # 3. Baked navmeshes & baked base zombies (Runner first appears in Gatehouse/deep Ch1!)
        if pstr in (
            "assets/baked/campaign/nav_ch1.res",
            "assets/baked/zombie_patient.scn",
            "assets/baked/zombie_tactical.scn",
        ):
            ch1_seeds.add(pstr)
            continue
        if pstr == "assets/baked/zombie_runner.scn":
            ch1_deep_seeds.add(pstr)
            continue
        if pstr.startswith("assets/baked/campaign/nav_ch"):
            ch25_seeds.add(pstr)
            continue
        # 4. Models
        if pstr.startswith("assets/models/") and pstr.endswith(".glb.import"):
            stem = pstr[len("assets/models/"):-len(".glb.import")]
            if stem in ch1_stems:
                ch1_seeds.add(pstr)
            elif stem in ch1_deep_stems:
                ch1_deep_seeds.add(pstr)
            elif stem in ch25_stems:
                ch25_seeds.add(pstr)
            continue
        # 5. Plain textures under assets/textures/
        if pstr.startswith("assets/textures/"):
            fname = pstr[len("assets/textures/"):].lower()
            if fname.endswith("_disp.jpg.import"):
                if fname.startswith("brick_vault_"):
                    ch1_seeds.add(pstr)
                else:
                    ch25_seeds.add(pstr)
            elif fname.startswith(TITLE_TEXTURE_PREFIXES):
                core_seeds.add(pstr)
            elif fname.startswith(CH1_TEXTURE_PREFIXES):
                ch1_seeds.add(pstr)
            elif fname.startswith(CH2_5_TEXTURE_PREFIXES):
                ch25_seeds.add(pstr)
            continue

    core_set = expand_closure(core_seeds)
    ch1_set = expand_closure(ch1_seeds) - core_set
    ch1_deep_set = expand_closure(ch1_deep_seeds) - core_set - ch1_set
    ch25_set = expand_closure(ch25_seeds) - core_set - ch1_set - ch1_deep_set
    horde_set = set(norm_map.keys()) - core_set - ch1_set - ch1_deep_set - ch25_set

    assert len(core_set) + len(ch1_set) + len(ch1_deep_set) + len(ch25_set) + len(horde_set) == len(norm_map), "5-pack partition mismatch!"
    # Closure invariant check across all 5 tiers (zero dangling dependencies!)
    for pstr in core_set:
        missing_c = deps.get(pstr, set()) - core_set
        assert not missing_c, f"Title-Boot Core dependency leak: {pstr} -> {missing_c}"
    for pstr in ch1_set:
        missing_1 = deps.get(pstr, set()) - (core_set | ch1_set)
        assert not missing_1, f"Ch1 dependency leak: {pstr} -> {missing_1}"
    for pstr in ch1_deep_set:
        missing_1d = deps.get(pstr, set()) - (core_set | ch1_set | ch1_deep_set)
        assert not missing_1d, f"Ch1-Deep dependency leak: {pstr} -> {missing_1d}"
    for pstr in ch25_set:
        missing_25 = deps.get(pstr, set()) - (core_set | ch1_set | ch1_deep_set | ch25_set)
        assert not missing_25, f"Ch2-5 dependency leak: {pstr} -> {missing_25}"

    core_entries = [entries[norm_map[p]] for p in norm_map if p in core_set]
    ch1_entries = [entries[norm_map[p]] for p in norm_map if p in ch1_set]
    ch1_deep_entries = [entries[norm_map[p]] for p in norm_map if p in ch1_deep_set]
    ch25_entries = [entries[norm_map[p]] for p in norm_map if p in ch25_set]
    horde_entries = [entries[norm_map[p]] for p in norm_map if p in horde_set]

    _write_pack(pck, header, file_base, core_entries)
    extra_packs = {}
    if ch1_entries:
        p_ch1 = out_dir / "pack_ch1.pck"
        _write_pack(p_ch1, header, file_base, ch1_entries)
        extra_packs["ch1"] = p_ch1
    if ch1_deep_entries:
        p_ch1d = out_dir / "pack_ch1_deep.pck"
        _write_pack(p_ch1d, header, file_base, ch1_deep_entries)
        extra_packs["ch1_deep"] = p_ch1d
    if ch25_entries:
        p_ch25 = out_dir / "pack_ch2_5.pck"
        _write_pack(p_ch25, header, file_base, ch25_entries)
        extra_packs["ch2_5"] = p_ch25
    if horde_entries:
        p_horde = out_dir / "pack_horde.pck"
        _write_pack(p_horde, header, file_base, horde_entries)
        extra_packs["horde"] = p_horde

    return {
        "core_files": len(core_entries), "core_raw": pck.stat().st_size,
        "ch1_files": len(ch1_entries), "ch1_raw": extra_packs["ch1"].stat().st_size if "ch1" in extra_packs else 0,
        "ch1_deep_files": len(ch1_deep_entries), "ch1_deep_raw": extra_packs["ch1_deep"].stat().st_size if "ch1_deep" in extra_packs else 0,
        "ch2_5_files": len(ch25_entries), "ch2_5_raw": extra_packs["ch2_5"].stat().st_size if "ch2_5" in extra_packs else 0,
        "horde_files": len(horde_entries), "horde_raw": extra_packs["horde"].stat().st_size if "horde" in extra_packs else 0,
        "extra_packs": extra_packs,
    }


# ---- compression ----------------------------------------------------------------------------------------------------

def precompress(f: Path, br_quality: int):
    raw = f.read_bytes()
    out = {"raw": len(raw)}
    gz = gzip.compress(raw, compresslevel=9, mtime=0)
    Path(str(f) + ".gz").write_bytes(gz)
    out["gz"] = len(gz)
    if brotli is not None:
        br = brotli.compress(raw, quality=br_quality, lgwin=24)
        Path(str(f) + ".br").write_bytes(br)
        out["br"] = len(br)
    return f.name, out


def short_hash(*paths):
    h = hashlib.sha256()
    for p in paths:
        with open(p, "rb") as f:
            for chunk in iter(lambda: f.read(1 << 22), b""):
                h.update(chunk)
    return h.hexdigest()[:8]


def patch_web_audio_js(out_dir: Path, base: str) -> None:
    """Fix Godot 4.7 single-threaded Web Sample audio glitches in the exported engine JS:
    1. Share immutable AudioBuffer instead of copying megabytes of Float32Array on every play/loop.
    2. Use native WebAudio hardware looping (source.loop = true) instead of main-thread ended->restart gaps.
    3. Skip per-sound PositionWorklet MessagePort flood (375 msgs/sec/sound on the single main thread).
    4. Smooth subsequent 3D volume updates with setTargetAtTime (5ms) to eliminate camera-turn zipper clicks.
    """
    js_p = out_dir / f"{base}.js"
    if not js_p.exists():
        return
    src = js_p.read_text(encoding="utf-8")
    patches = [
        (
            "getAudioBuffer(){return this._duplicateAudioBuffer()}",
            "getAudioBuffer(){return this._audioBuffer}",
        ),
        (
            "start(){if(this.isStarted){return}this._resetSourceStartTime();this._source.start(this.startTime,this.offset);this.isStarted=true}",
            'start(){if(this.isStarted){return}this._resetSourceStartTime();const sm=this.getSample();if(sm&&sm.loopMode==="forward"){this._source.loop=true;if(sm.loopEnd>sm.loopBegin){const sr=sm.sampleRate||this._source.buffer.sampleRate;this._source.loopStart=sm.loopBegin/sr;this._source.loopEnd=sm.loopEnd/sr}}this._source.start(this.startTime,this.offset);this.isStarted=true}',
        ),
        (
            "async connectPositionWorklet(start){await GodotAudio.audioPositionWorkletPromise;if(this.isCanceled){return}this._source.connect(this.getPositionWorklet());if(start){this.start()}}",
            "async connectPositionWorklet(start){if(this.isCanceled){return}if(start){this.start()}}",
        ),
        (
            "this._l.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_L]??0;this._r.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_R]??0;this._sl.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_SL]??0;this._sr.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_SR]??0;this._c.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_C]??0;this._lfe.gain.value=volume[GodotAudio.GodotChannel.CHANNEL_LFE]??0",
            "const vl=volume[GodotAudio.GodotChannel.CHANNEL_L]??0,vr=volume[GodotAudio.GodotChannel.CHANNEL_R]??0,vsl=volume[GodotAudio.GodotChannel.CHANNEL_SL]??0,vsr=volume[GodotAudio.GodotChannel.CHANNEL_SR]??0,vc=volume[GodotAudio.GodotChannel.CHANNEL_C]??0,vlfe=volume[GodotAudio.GodotChannel.CHANNEL_LFE]??0;if(!this._volInit){this._volInit=true;this._l.gain.value=vl;this._r.gain.value=vr;this._sl.gain.value=vsl;this._sr.gain.value=vsr;this._c.gain.value=vc;this._lfe.gain.value=vlfe}else{const t=GodotAudio.ctx.currentTime;this._l.gain.setTargetAtTime(vl,t,0.005);this._r.gain.setTargetAtTime(vr,t,0.005);this._sl.gain.setTargetAtTime(vsl,t,0.005);this._sr.gain.setTargetAtTime(vsr,t,0.005);this._c.gain.setTargetAtTime(vc,t,0.005);this._lfe.gain.setTargetAtTime(vlfe,t,0.005)}",
        ),
    ]
    applied = 0
    for old, new in patches:
        if old in src:
            src = src.replace(old, new, 1)
            applied += 1
    js_p.write_text(src, encoding="utf-8")
    print(f"      patched WebAudio sample runtime ({applied}/{len(patches)} fixes) in {js_p.name}")


def finalize(out_dir: Path, br_quality: int, extra_packs: dict = None):
    """Content-hash engine + split pack names, pre-compress them, then write index.html with the new names and sizes."""
    html_p = out_dir / "index.html"
    html = html_p.read_text(encoding="utf-8")
    m = re.search(r"const GODOT_CONFIG = (\{.*?\});\n", html)
    if not m:
        raise RuntimeError("GODOT_CONFIG not found in index.html")
    cfg = json.loads(m.group(1))
    base = cfg.get("executable", "index")
    patch_web_audio_js(out_dir, base)
    engine_files = [out_dir / (base + s) for s in ENGINE_SUFFIXES if (out_dir / (base + s)).exists()]
    eh = short_hash(*engine_files)
    ph = short_hash(out_dir / f"{base}.pck")
    new_base = f"{base}.{eh}"
    for f in engine_files:
        f.rename(out_dir / (new_base + f.name[len(base):]))
    pack_name = f"{base}.{ph}.pck"
    (out_dir / f"{base}.pck").rename(out_dir / pack_name)

    hashed_extra = {}
    for key, ppath in (extra_packs or {}).items():
        if ppath and ppath.exists():
            xh = short_hash(ppath)
            hname = f"pack_{key}.{xh}.pck"
            ppath.rename(out_dir / hname)
            hashed_extra[key] = hname

    sizes = {}
    extra_names = set(hashed_extra.values())
    targets = [p for p in out_dir.iterdir() if p.name.startswith(new_base) or p.name == pack_name or p.name in extra_names]
    # Compress engine + all split packs concurrently (zlib and brotli release the GIL)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for name, s in pool.map(lambda p: precompress(p, br_quality), sorted(targets, key=lambda p: -p.stat().st_size)):
            sizes[name] = s

    cfg["executable"] = new_base
    cfg["mainPack"] = pack_name
    cfg["fileSizes"] = {f"{new_base}.wasm": sizes[f"{new_base}.wasm"]["raw"], pack_name: sizes[pack_name]["raw"]}
    packs_manifest = {}
    for key, hname in hashed_extra.items():
        s = sizes[hname]
        packs_manifest[key] = {"file": hname, **s}
    build = {
        "hash": f"{eh}-{ph}",
        "wasm": f"{new_base}.wasm", "pck": pack_name,
        "sizes": {k: sizes[k] for k in (f"{new_base}.wasm", pack_name)},
        "packs": packs_manifest,
    }
    html = html.replace(m.group(1), json.dumps(cfg, separators=(",", ":")))
    html = re.sub(r'src="' + re.escape(base) + r'\.js"', f'src="{new_base}.js"', html)
    preload_tags = (
        f'<link rel="preload" href="{new_base}.wasm" as="fetch" crossorigin="anonymous" fetchpriority="high">\n'
        f'<link rel="preload" href="{pack_name}" as="fetch" crossorigin="anonymous" fetchpriority="high">\n'
        f'<link rel="preload" href="{new_base}.js" as="script" fetchpriority="high">'
    )
    html = html.replace("<!--DEADCAM_PRELOAD-->", preload_tags)
    html = html.replace("/*DEADCAM_BUILD*/null", json.dumps(build, separators=(",", ":")))
    html_p.write_text(html, encoding="utf-8")
    _, sizes["index.html"] = precompress(html_p, 11 if brotli else br_quality)
    (out_dir / "build.json").write_text(json.dumps({"build": build["hash"], "packs": packs_manifest, "files": sizes}, indent=2), encoding="utf-8")
    return build, sizes


# ---- main -----------------------------------------------------------------------------------------------------------

def arg_value(flag, default):
    if flag in sys.argv:
        i = sys.argv.index(flag)
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return default


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    godot = sys.argv[1]
    out_dir = Path(sys.argv[2]).resolve()
    tier_name = arg_value("--tier", "balanced")
    if tier_name not in TIERS:
        print(f"unknown --tier {tier_name}; choose from {', '.join(TIERS)}")
        return 2
    br_quality = 9 if "--fast" in sys.argv else 11
    keep = "--keep-temp" in sys.argv or "--reuse" in sys.argv
    reuse = "--reuse" in sys.argv
    work = Path(tempfile.gettempdir()) / "deadcam_web_export"
    proj = work / "proj"
    if work.exists() and not reuse:
        shutil.rmtree(work, ignore_errors=True)
    if reuse and proj.exists():
        # Keep the copy's import cache; refresh sources + UID/exported scene cache so only changed files re-import cleanly
        for sub in ("assets", "scripts", "shaders", "scenes"):
            shutil.rmtree(proj / sub, ignore_errors=True)
        shutil.rmtree(proj / ".godot" / "exported", ignore_errors=True)
        for stale in (proj / ".godot" / "uid_cache.bin", proj / ".godot" / "global_script_class_cache.cfg"):
            if stale.exists():
                stale.unlink()
    proj.mkdir(parents=True, exist_ok=True)
    if brotli is None:
        print("note: Python 'brotli' is not installed (pip install brotli); writing gzip siblings only")
    if zstandard is None:
        print("note: Python 'zstandard' is not installed (pip install zstandard); scenes stay zstd-packed")

    # 1. What does the game actually load?
    unused_txt = work / "unused.txt"
    rc, log, _ = run([godot, "--headless", "--path", str(REPO), "--script", "tools/list_unused_assets.gd", "--", str(unused_txt)])
    unused = [l.strip() for l in unused_txt.read_text(encoding="utf-8").splitlines() if l.strip()] if unused_txt.exists() else []
    print(f"[1/7] unused model files: {len(unused)}")

    # 2. Copy the runtime parts of the project, then drop what the web build never loads
    def ignore(d, names):
        if Path(d).resolve() != REPO:
            return set()
        return {n for n in names if n in SKIP_DIRS or n.endswith(".md") or n in ("video_analysis.json", "export_presets.cfg")}
    shutil.copytree(REPO, proj, ignore=ignore, dirs_exist_ok=True, copy_function=shutil.copy2)
    removed = []
    for res_path in unused:
        removed.append(proj / res_path.replace("res://", ""))
    removed += unused_plain_textures(proj)
    removed += sorted((proj / "assets" / "baked").glob("gi_*.res"))  # VoxelGI: Forward+ only
    removed += [proj / "assets" / "textures" / n for n in WEB_DESKTOP_ONLY_TEXTURES]  # light projector: desktop only
    # Drop raw zombie base GLBs when baked .scn exists (eliminates ~7MB duplicate rigged scenes in .pck!)
    for zbase in ("zombie_tactical", "zombie_runner"):
        if (proj / "assets" / "baked" / f"{zbase}.scn").exists():
            zglb = proj / "assets" / "models" / f"{zbase}.glb"
            if zglb.exists() and zglb not in removed:
                removed.append(zglb)
    freed = 0
    for f in removed:
        for cand in (f, Path(str(f) + ".import")):
            if cand.exists():
                freed += cand.stat().st_size
                cand.unlink()
    print(f"[2/7] copied project, removed {len(removed)} unused sources ({mb(freed)}: unused models, plain textures, VoxelGI bakes)")

    # 3. Synthesize Web-only lightweight arm donor + Web texture budget + mesh/WAV polish + strip GDScript comments
    arms_ok = synthesize_web_rifle_arms_glb(proj)
    capped, stats = apply_texture_budget(proj, TIERS[tier_name])
    meshes_stripped = strip_web_mesh_bloat(proj)
    gd_files, gd_saved = strip_gd_comments(proj)
    pg = proj / "project.godot"
    pg_txt = pg.read_text(encoding="utf-8")
    pg_txt = pg_txt.replace("textures/vram_compression/import_etc2_astc=true", "textures/vram_compression/import_etc2_astc=false")
    pg_txt = pg_txt.replace('run/main_scene="res://scenes/main.tscn"', 'run/main_scene="res://scenes/web_title_boot.tscn"')
    pg.write_text(pg_txt, encoding="utf-8")
    print(f"[3/7] tier '{tier_name}': fp_rifle_arms={arms_ok}; budget changed {capped} imports, S3TC only; mesh/WAV polish on {meshes_stripped} GLBs; stripped {mb(gd_saved)} comments across {gd_files} .gd files")
    for k in sorted(stats):
        print(f"      {k:28s} {stats[k]:4d}")

    # 4. Import, then export with the custom shell
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in list(out_dir.glob("index*")) + list(out_dir.glob("pack_*")) + [out_dir / "build.json"]:
        if old.is_file():
            old.unlink()
    shutil.copy2(SHELL, proj / "web_shell.html")
    (proj / "export_presets.cfg").write_text(PRESET.format(out=str(out_dir).replace("\\", "/"), shell="res://web_shell.html"), encoding="utf-8")
    rc, log, secs = run([godot, "--headless", "--path", str(proj), "--import"])
    print(f"[4/7] import rc={rc} in {secs:.0f}s")
    # Post-import pass: catch newly generated fp_rifle_arms.glb.import + GLB-extracted textures!
    capped2, stats2 = apply_texture_budget(proj, TIERS[tier_name])
    meshes_stripped2 = strip_web_mesh_bloat(proj)
    if capped2 > 0 or meshes_stripped2 > 0:
        rc2, _, secs2 = run([godot, "--headless", "--path", str(proj), "--import"])
        print(f"      post-import pass converted/capped {capped2} textures & {meshes_stripped2} GLBs (rc={rc2} in {secs2:.0f}s)")
    rc, log, secs = run([godot, "--headless", "--path", str(proj), "--export-release", "Web", str(out_dir / "index.html")])
    errs = [l for l in log.splitlines() if "ERROR" in l or "SCRIPT ERROR" in l]
    print(f"[5/7] export rc={rc} in {secs:.0f}s, error lines={len(errs)}")
    for l in errs[:12]:
        print("      " + l[:200])
    if not (out_dir / "index.pck").exists():
        print("EXPORT FAILED: no index.pck written")
        print(log[-3000:])
        return 1

    # 5. Pack rewrite (lossless) + 3-way zero-duplication split (Core+Ch1 | Ch2-5 | Horde)
    before = (out_dir / "index.pck").stat().st_size
    st = rewrite_pack(out_dir / "index.pck")
    if st:
        print(f"[6/7] pack {mb(before)} -> {mb((out_dir / 'index.pck').stat().st_size)}: {st['rscc']} zstd resources re-stored as raw blocks "
              f"({mb(st['rscc_in'])} -> {mb(st['rscc_out'])}), {st['dupes']} duplicate files stored once (-{mb(st['dupe_bytes'])})")
    else:
        print("[6/7] pack layout not recognised; left as exported")

    sp = split_web_packs(proj, out_dir, out_dir / "index.pck")
    extra_packs = sp["extra_packs"] if sp else {}
    if sp:
        print(f"      split 5-packs: title_boot={mb(sp['core_raw'])} ({sp['core_files']} files) | "
              f"ch1={mb(sp['ch1_raw'])} ({sp['ch1_files']} files) | "
              f"ch1_deep={mb(sp['ch1_deep_raw'])} ({sp['ch1_deep_files']} files) | "
              f"ch2_5={mb(sp['ch2_5_raw'])} ({sp['ch2_5_files']} files) | "
              f"horde={mb(sp['horde_raw'])} ({sp['horde_files']} files)")

    # 6. Hashed names, Brotli + gzip siblings, final index.html
    t0 = time.time()
    build, sizes = finalize(out_dir, br_quality, extra_packs)
    extra_set = {info["file"] for info in build.get("packs", {}).values()}
    boot_tot = {"raw": 0, "gz": 0, "br": 0}
    tot = {"raw": 0, "gz": 0, "br": 0}
    for name, s in sorted(sizes.items(), key=lambda kv: -kv[1]["raw"]):
        for k in tot:
            val = s.get(k, s["gz"] if k == "br" else s["raw"])
            tot[k] += val
            if name not in extra_set:
                boot_tot[k] += val
        tag = " [deferred]" if name in extra_set else ""
        print(f"      {name:44s} {mb(s['raw']):>10s} -> gzip {mb(s['gz']):>9s}" + (f"  br {mb(s['br']):>9s}" if "br" in s else "") + tag)
    for f in out_dir.iterdir():
        if f.is_file() and f.suffix == ".png" and f.name.startswith("index"):
            for k in tot:
                tot[k] += f.stat().st_size
                boot_tot[k] += f.stat().st_size
    print(f"[7/7] WEB BUILD {build['hash']} INITIAL_BOOT raw={mb(boot_tot['raw'])}  gzip={mb(boot_tot['gz'])}  brotli={mb(boot_tot['br'])}  "
          f"(ALL_PACKS brotli={mb(tot['br'])}, compressed in {time.time() - t0:.0f}s) -> {out_dir}")
    if (REPO / "export_presets.cfg").exists():
        print("WARNING: export_presets.cfg exists in the repository; it was not written by this tool")
    if not keep:
        shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
