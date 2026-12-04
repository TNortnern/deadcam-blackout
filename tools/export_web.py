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
}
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
script_export_mode=2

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
            elif folder == "textures" and src.name.lower() in FX_FULL_RES_TEXTURES:
                role, kind, limit = "fx_hq", "color", 1024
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


def strip_web_mesh_bloat(proj: Path) -> int:
    """Drop lightmap UV2 unwrapping (no LightmapGI anywhere) in the throw-away Web copy, and sanitize GLB JPEGs.

    Mesh LODs and shadow meshes are KEPT: Godot 4.7's Compatibility renderer uses both
    (rasterizer_scene_gles3.cpp mesh_surface_get_lod / mesh_get_shadow_mesh). Stripping them put 1.9-3.0 M
    triangles per frame on screen in the lobby and drew distant pines at their full 22k triangles.
    """
    changed = 0
    sanitized = 0
    models_dir = proj / "assets" / "models"
    if not models_dir.exists():
        return 0
    for glb in sorted(models_dir.glob("*.glb")):
        if _sanitize_glb_icc_jpegs(glb):
            sanitized += 1
    for imp in sorted(models_dir.glob("*.glb.import")):
        txt = imp.read_text(encoding="utf-8")
        new = txt.replace("meshes/light_baking=1", "meshes/light_baking=0")
        if new != txt:
            imp.write_text(new, encoding="utf-8")
            changed += 1
    if sanitized:
        print(f"      sanitized incompatible JPEG ICC profiles on {sanitized} Web GLBs")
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


def rewrite_pack(pck: Path):
    """Rewrites a Godot 4 pack: RSCC resources re-stored with raw blocks, identical files stored once. Returns stats."""
    data = pck.read_bytes()
    magic, ver, _maj, _min, _pat, flags, file_base, dir_off = struct.unpack("<4sIIIIIQQ", data[:40])
    if magic != b"GDPC" or ver < 3 or not (flags & 2) or (flags & 1):
        return None  # unknown layout or encrypted directory: leave the pack alone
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
    stats = {"files": n, "rscc": 0, "rscc_in": 0, "rscc_out": 0, "dupes": 0, "dupe_bytes": 0}
    for e in entries:
        body = e[1]
        if body[:4] == b"RSCC" and not e[2] and (zstandard or struct.unpack_from("<I", body, 4)[0] in (1, 3)):
            stored = store_rscc(body)
            if stored is not None:
                stats["rscc"] += 1
                stats["rscc_in"] += len(body)
                stats["rscc_out"] += len(stored)
                e[1] = stored
    header = bytearray(data[:file_base])
    blob = bytearray()
    where = {}
    rows = []
    # Group identical content next to each other (also helps the compressor) while keeping first-seen order
    for path, body, fflags in entries:
        digest = hashlib.md5(body).digest()
        if digest in where:
            stats["dupes"] += 1
            stats["dupe_bytes"] += len(body)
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
    tmp = pck.with_suffix(".tmp")
    with open(tmp, "wb") as f:
        f.write(header)
        f.write(blob)
        f.write(directory)
    tmp.replace(pck)
    return stats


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


def finalize(out_dir: Path, br_quality: int):
    """Content-hash engine + pack names, pre-compress them, then write index.html with the new names and sizes."""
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

    sizes = {}
    targets = [p for p in out_dir.iterdir() if p.name.startswith(new_base) or p.name == pack_name]
    # The pack dominates; compress everything concurrently (zlib and brotli release the GIL)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for name, s in pool.map(lambda p: precompress(p, br_quality), sorted(targets, key=lambda p: -p.stat().st_size)):
            sizes[name] = s

    cfg["executable"] = new_base
    cfg["mainPack"] = pack_name
    cfg["fileSizes"] = {f"{new_base}.wasm": sizes[f"{new_base}.wasm"]["raw"], pack_name: sizes[pack_name]["raw"]}
    build = {
        "hash": f"{eh}-{ph}",
        "wasm": f"{new_base}.wasm", "pck": pack_name,
        "sizes": {k: sizes[k] for k in (f"{new_base}.wasm", pack_name)},
    }
    html = html.replace(m.group(1), json.dumps(cfg, separators=(",", ":")))
    html = re.sub(r'src="' + re.escape(base) + r'\.js"', f'src="{new_base}.js"', html)
    html = html.replace("/*DEADCAM_BUILD*/null", json.dumps(build, separators=(",", ":")))
    html_p.write_text(html, encoding="utf-8")
    _, sizes["index.html"] = precompress(html_p, 11 if brotli else br_quality)
    (out_dir / "build.json").write_text(json.dumps({"build": build["hash"], "files": sizes}, indent=2), encoding="utf-8")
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
        # Keep the copy's import cache; refresh sources so only changed files re-import
        for sub in ("assets", "scripts", "shaders", "scenes"):
            shutil.rmtree(proj / sub, ignore_errors=True)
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

    # 3. Web-only texture budget + strip dead WebGL2 LOD/shadow-mesh buffers
    capped, stats = apply_texture_budget(proj, TIERS[tier_name])
    meshes_stripped = strip_web_mesh_bloat(proj)
    pg = proj / "project.godot"
    pg.write_text(pg.read_text(encoding="utf-8").replace("textures/vram_compression/import_etc2_astc=true", "textures/vram_compression/import_etc2_astc=false"), encoding="utf-8")
    print(f"[3/7] tier '{tier_name}': budget changed {capped} imports, S3TC only; lightmap UV2 off on {meshes_stripped} GLBs (LODs + shadow meshes kept)")
    for k in sorted(stats):
        print(f"      {k:28s} {stats[k]:4d}")

    # 4. Import, then export with the custom shell
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in list(out_dir.glob("index*")) + [out_dir / "build.json"]:
        if old.is_file():
            old.unlink()
    shutil.copy2(SHELL, proj / "web_shell.html")
    (proj / "export_presets.cfg").write_text(PRESET.format(out=str(out_dir).replace("\\", "/"), shell="res://web_shell.html"), encoding="utf-8")
    rc, log, secs = run([godot, "--headless", "--path", str(proj), "--import"])
    print(f"[4/7] import rc={rc} in {secs:.0f}s")
    rc, log, secs = run([godot, "--headless", "--path", str(proj), "--export-release", "Web", str(out_dir / "index.html")])
    errs = [l for l in log.splitlines() if "ERROR" in l or "SCRIPT ERROR" in l]
    print(f"[5/7] export rc={rc} in {secs:.0f}s, error lines={len(errs)}")
    for l in errs[:12]:
        print("      " + l[:200])
    if not (out_dir / "index.pck").exists():
        print("EXPORT FAILED: no index.pck written")
        print(log[-3000:])
        return 1

    # 5. Pack rewrite (lossless)
    before = (out_dir / "index.pck").stat().st_size
    st = rewrite_pack(out_dir / "index.pck")
    if st:
        print(f"[6/7] pack {mb(before)} -> {mb((out_dir / 'index.pck').stat().st_size)}: {st['rscc']} zstd resources re-stored as raw blocks "
              f"({mb(st['rscc_in'])} -> {mb(st['rscc_out'])}), {st['dupes']} duplicate files stored once (-{mb(st['dupe_bytes'])})")
    else:
        print("[6/7] pack layout not recognised; left as exported")

    # 6. Hashed names, Brotli + gzip siblings, final index.html
    t0 = time.time()
    build, sizes = finalize(out_dir, br_quality)
    tot = {"raw": 0, "gz": 0, "br": 0}
    for name, s in sorted(sizes.items(), key=lambda kv: -kv[1]["raw"]):
        for k in tot:
            tot[k] += s.get(k, s["gz"] if k == "br" else s["raw"])
        print(f"      {name:44s} {mb(s['raw']):>10s} -> gzip {mb(s['gz']):>9s}" + (f"  br {mb(s['br']):>9s}" if "br" in s else ""))
    for f in out_dir.iterdir():
        if f.is_file() and f.suffix == ".png" and f.name.startswith("index"):
            for k in tot:
                tot[k] += f.stat().st_size
    print(f"[7/7] WEB BUILD {build['hash']} raw={mb(tot['raw'])}  gzip={mb(tot['gz'])}  brotli={mb(tot['br'])}  "
          f"(compressed in {time.time() - t0:.0f}s) -> {out_dir}")
    if (REPO / "export_presets.cfg").exists():
        print("WARNING: export_presets.cfg exists in the repository; it was not written by this tool")
    if not keep:
        shutil.rmtree(work, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
