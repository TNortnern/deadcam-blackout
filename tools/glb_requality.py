#!/usr/bin/env python3
"""Re-encode the JPEG textures embedded in a GLB at a chosen quality (Blender 5.3's glTF exporter ignores
export_jpeg_quality, so the env_props_kit size budget loop cannot shrink a file).

    python tools/glb_requality.py <file.glb> [--q 84] [--normal-q 80] [--max-kb 150] [--orm-half]

Images whose name contains "normal" use --normal-q. With --max-kb both qualities step down by 2 until the file fits
(floor 60). --orm-half halves the occlusion / roughness / metallic map (it carries no fine detail on small props).
Rewrites the file in place; mesh data is untouched. Requires Pillow.
"""
import io
import json
import struct
import sys

from PIL import Image


def _read(path):
    raw = open(path, "rb").read()
    magic, ver, _ = struct.unpack_from("<III", raw, 0)
    assert magic == 0x46546C67, "not a GLB"
    off = 12
    js, bin_ = None, b""
    while off < len(raw):
        ln, typ = struct.unpack_from("<II", raw, off)
        data = raw[off + 8:off + 8 + ln]
        if typ == 0x4E4F534A:
            js = json.loads(data.decode("utf-8"))
        elif typ == 0x004E4942:
            bin_ = data
        off += 8 + ln
    return js, bin_


def _write(path, js, bin_):
    jb = json.dumps(js, separators=(",", ":")).encode("utf-8")
    jb += b" " * ((4 - len(jb) % 4) % 4)
    bb = bin_ + b"\0" * ((4 - len(bin_) % 4) % 4)
    total = 12 + 8 + len(jb) + 8 + len(bb)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A))
        f.write(jb)
        f.write(struct.pack("<II", len(bb), 0x004E4942))
        f.write(bb)


def requality(path, q, nq, orm_half=False):
    js, bin_ = _read(path)
    views = js["bufferViews"]
    blobs = []
    for i, v in enumerate(views):
        blobs.append(bin_[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])
    for img in js.get("images", []):
        if img.get("mimeType") != "image/jpeg" or "bufferView" not in img:
            continue
        bv = img["bufferView"]
        im = Image.open(io.BytesIO(blobs[bv]))
        im.load()
        out = io.BytesIO()
        name = img.get("name", "").lower()
        qq = nq if "normal" in name else q
        if orm_half and "_orm" in name:
            im = im.resize((max(1, im.width // 2), max(1, im.height // 2)), Image.LANCZOS)
        im.convert("RGB").save(out, "JPEG", quality=qq, optimize=True)
        blobs[bv] = out.getvalue()
    nb = bytearray()
    for i, v in enumerate(views):
        while len(nb) % 4:
            nb += b"\0"
        v["byteOffset"] = len(nb)
        v["byteLength"] = len(blobs[i])
        nb += blobs[i]
    js["buffers"][0]["byteLength"] = len(nb)
    _write(path, js, bytes(nb))


def main():
    a = sys.argv[1:]
    path = a[0]
    q = int(a[a.index("--q") + 1]) if "--q" in a else 84
    nq = int(a[a.index("--normal-q") + 1]) if "--normal-q" in a else 80
    max_kb = float(a[a.index("--max-kb") + 1]) if "--max-kb" in a else 0.0
    orm_half = "--orm-half" in a
    orig = open(path, "rb").read()
    while True:
        open(path, "wb").write(orig)
        requality(path, q, nq, orm_half)
        kb = len(open(path, "rb").read()) / 1024.0
        if max_kb <= 0.0 or kb <= max_kb or min(q, nq) <= 60:
            break
        q, nq = q - 2, nq - 2
    print("%s %.1f KB (q%d, normal q%d)" % (path, kb, q, nq))


if __name__ == "__main__":
    main()
