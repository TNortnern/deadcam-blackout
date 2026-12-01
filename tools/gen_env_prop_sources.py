#!/usr/bin/env python3
"""Texture SOURCES for tools/build_env_props.py (run with system Python, needs Pillow + numpy).

Writes everything to the scratch dir (never into the repo):
  <SCRATCH>/src/<name>.jpg        raw generated surface photos (gemini-api image, skipped if present)
  <SCRATCH>/src/tile/<name>.jpg   lighting-flattened, seamless 1024px versions the Blender build samples
  <SCRATCH>/src/decal/<name>.png  Pillow-drawn dials, number plates, labels

Usage:  python tools/gen_env_prop_sources.py [--no-generate]
The API key is read for the gemini-api subprocess only and is never printed.
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SCRATCH = r"C:\Users\trayn\.t3\scratch\deadcam_cc0_cache\polish\env_props"
SRC = os.path.join(SCRATCH, "src")
TILE = os.path.join(SRC, "tile")
DECAL = os.path.join(SRC, "decal")

SUFFIX = ("Flat orthographic top-down macro photograph filling the entire frame edge to edge, perfectly even "
          "diffuse overcast lighting, no shadows, no highlights, no perspective, no objects, no border, no text, "
          "uniform detail density everywhere, photorealistic PBR albedo texture scan.")

PROMPTS = {
    "rust_heavy": "Heavily corroded old steel plate completely covered in thick flaking rust, deep orange, red-brown and dark umber patches, pitted scaly oxide texture.",
    "rust_light": "Old mild steel sheet with a thin even layer of fine powdery surface rust, warm brown-orange with darker brown mottling and small pits.",
    "cast_iron": "Old sand-cast iron surface, very dark charcoal grey-black, fine grainy pitted casting texture with slight brown oxidation in the pits, matte.",
    "enamel_white": "Antique white vitreous porcelain enamel on steel, slightly yellowed off-white, extremely fine hairline crazing network, faint grey water stains, glossy coating but photographed without reflections.",
    "paint_cream": "Old institutional cream off-white oil paint on sheet steel, thick aged brushed coat, subtle yellowing, faint grime mottling and tiny hairline scratches, no bare metal, no chips.",
    "brass_old": "Old tarnished sheet brass, dull golden-brown patina with darker brown oxidation blotches and faint fine scratches, slight green-grey verdigris specks.",
    "steel_worn": "Old bare worn mild steel bar surface, mid grey gunmetal with dark mill scale patches, fine scratches and tiny brown rust freckles, matte.",
    "ticking_canvas": "Antique hospital mattress ticking fabric, heavy off-white cotton canvas with narrow evenly spaced vertical faded indigo-blue stripes, coarse visible weave, yellow-brown water stains and grime blotches.",
    "leather_strap": "Old dark brown harness leather, worn and dry with fine cracks and creases, slightly lighter scuffed areas, visible pores.",
    "coal_bed": "Bed of burnt coal and coke lumps with grey ash and clinker, dense tightly packed irregular black and dark grey chunks seen from directly above.",
    "soot_brick": "Old firebrick masonry wall in running bond blackened by soot and coal dust, dark grey-brown bricks, pale ash-grey mortar joints, bricks horizontal.",
    "lime_plaster_core": "Broken edge and back of old lime plaster, pale grey-cream crumbly sandy matrix with visible horsehair fibres and small aggregate grains, chalky.",
    "rubble_plaster": "Dense layer of small broken lime plaster chunks, chalky white-grey crumbs, plaster dust, splinters of old wood lath and grit, seen from directly above.",
    "galvanized": "Old galvanised zinc-coated steel sheet, dull grey with large faded crystalline spangle pattern, white oxide bloom and faint grey stains.",
    "oak_dark": "Old dark stained oak board furniture panel with straight horizontal grain, worn shellac varnish, deep brown, fine scratches and dull patches, grain running left to right.",
    "rubber_old": "Old perished dark grey-black rubber sheet, matte with fine cracking and pale dusty bloom.",
}


def _key():
    k = os.environ.get("GEMINI_API_KEY")
    if k:
        return k
    p = os.path.join(os.environ.get("LOCALAPPDATA", ""), "GeminiVideoFrames", "private", "api-key")
    with open(p, "r", encoding="utf-8") as f:
        return f.read().strip()


def generate():
    os.makedirs(SRC, exist_ok=True)
    env = None
    for name, prompt in PROMPTS.items():
        out = os.path.join(SRC, name + ".jpg")
        if os.path.isfile(out) and os.path.getsize(out) > 0:
            continue
        if env is None:
            env = dict(os.environ)
            env["GEMINI_API_KEY"] = _key()
        r = subprocess.run(["gemini-api", "image", prompt + " " + SUFFIX, "--aspect-ratio", "1:1",
                            "--image-size", "1K", "--out", out], env=env, capture_output=True, text=True)
        print(("generated " if r.returncode == 0 else "FAILED ") + name)


def _blur_wrap(a, r):
    """Gaussian blur with wrap-around borders."""
    h, w = a.shape[:2]
    p = int(r * 3)
    t = np.pad(a, ((p, p), (p, p), (0, 0)), mode="wrap")
    im = Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, np.float32)[p:p + h, p:p + w]


# sources whose large-scale pattern IS the material (stains, coursing, stripes) keep more of their low frequencies
KEEP_LOW = {"ticking_canvas": 0.5, "soot_brick": 0.6, "brass_old": 0.6, "leather_strap": 0.6, "rust_heavy": 0.75,
            "coal_bed": 0.8, "rubble_plaster": 0.8}


def make_tile(name):
    flatten = KEEP_LOW.get(name, 1.0)
    im = Image.open(os.path.join(SRC, name + ".jpg")).convert("RGB").resize((1024, 1024), Image.LANCZOS)
    a = np.asarray(im, np.float32)
    # 1. remove large-scale lighting / colour gradients (keeps the mean) so the cross-fade below leaves no patches
    low = _blur_wrap(a, 60)
    a = a - flatten * (low - a.mean((0, 1), keepdims=True))
    # 2. seamless: one axis at a time, cross-fade with a half-tile-shifted copy through a ragged band mask.
    #    (A single square mask would re-expose the shifted copy's own seam at the middle of every edge.)
    rng = np.random.RandomState(11)

    def tile_noise(cells):
        g = rng.rand(cells, cells).astype(np.float32)
        g = np.pad(g, 2, mode="wrap")
        big = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize(((cells + 4) * (1024 // cells),) * 2, Image.BICUBIC),
                         np.float32) / 255.0
        o = 2 * (1024 // cells)
        return big[o:o + 1024, o:o + 1024]

    out = a
    for axis in (1, 0):
        n = tile_noise(8) * 0.6 + tile_noise(32) * 0.4
        c = np.abs(np.arange(1024, dtype=np.float32) - 511.5) / 512.0          # 0 at the centre line, 1 at the border
        d = c[None, :] if axis == 1 else c[:, None]
        m = np.clip((0.62 - d + (n - 0.5) * 0.55) / 0.10, 0, 1)[..., None]
        m = m * m * (3 - 2 * m)
        out = out * m + np.roll(out, 512, axis) * (1 - m)
    os.makedirs(TILE, exist_ok=True)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(os.path.join(TILE, name + ".jpg"), quality=93)


def _font(size, bold=False, serif=True):
    cands = (["georgiab.ttf", "timesbd.ttf"] if bold else ["georgia.ttf", "times.ttf"]) if serif else \
            (["arialbd.ttf"] if bold else ["arial.ttf"])
    for c in cands:
        p = os.path.join(r"C:\Windows\Fonts", c)
        if os.path.isfile(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _ctext(d, xy, s, font, fill, anchor="mm"):
    d.text(xy, s, font=font, fill=fill, anchor=anchor)


def decal_dial(name, title, sub, lo, hi, step, minor, red_from, needle, unit):
    S = 1024
    im = Image.new("RGB", (S, S), (226, 219, 198))
    d = ImageDraw.Draw(im)
    c = S / 2
    d.ellipse([10, 10, S - 10, S - 10], outline=(30, 28, 26), width=10)
    a0, a1 = 225.0, -45.0  # degrees, counter-clockwise from +x; sweep 270
    def ang(v):
        return np.radians(a0 + (a1 - a0) * (v - lo) / (hi - lo))
    r_out = c - 60
    n_minor = int(round((hi - lo) / minor))
    for i in range(n_minor + 1):
        v = lo + i * minor
        major = abs((v - lo) / step - round((v - lo) / step)) < 1e-6
        a = ang(v)
        r_in = r_out - (62 if major else 30)
        col = (150, 24, 18) if v >= red_from else (24, 22, 20)
        d.line([c + np.cos(a) * r_in, c - np.sin(a) * r_in, c + np.cos(a) * r_out, c - np.sin(a) * r_out],
               fill=col, width=9 if major else 4)
        if major:
            _ctext(d, (c + np.cos(a) * (r_in - 58), c - np.sin(a) * (r_in - 58)), str(int(v)), _font(64, True), col)
    d.arc([c - r_out, c - r_out, c + r_out, c + r_out], -a0, -a1 + 0.0, fill=(24, 22, 20), width=5)
    _ctext(d, (c, c + 150), title, _font(58, True), (24, 22, 20))
    _ctext(d, (c, c + 220), unit, _font(40), (40, 36, 32))
    _ctext(d, (c, c - 170), sub, _font(30), (60, 54, 48))
    a = ang(needle)
    tip = (c + np.cos(a) * (r_out - 40), c - np.sin(a) * (r_out - 40))
    tail = (c - np.cos(a) * 90, c + np.sin(a) * 90)
    d.line([tail, tip], fill=(14, 13, 12), width=14)
    d.ellipse([c - 38, c - 38, c + 38, c + 38], fill=(60, 48, 28), outline=(20, 18, 16), width=4)
    os.makedirs(DECAL, exist_ok=True)
    im.filter(ImageFilter.GaussianBlur(1.2)).resize((512, 512), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def decal_number(n):
    W, H = 512, 384
    im = Image.new("RGB", (W, H), (16, 18, 22))
    d = ImageDraw.Draw(im)
    d.ellipse([6, 6, W - 6, H - 6], fill=(232, 228, 214))
    d.ellipse([26, 26, W - 26, H - 26], outline=(18, 20, 30), width=10)
    _ctext(d, (W / 2, H / 2 - 6), str(n), _font(250, True), (18, 20, 30))
    im.filter(ImageFilter.GaussianBlur(1.0)).resize((256, 192), Image.LANCZOS).save(os.path.join(DECAL, f"num_{n}.png"))


def decal_redcross():
    S = 768
    im = Image.new("RGB", (S, S), (233, 229, 216))
    d = ImageDraw.Draw(im)
    d.rectangle([22, 22, S - 22, S - 22], outline=(26, 26, 30), width=9)
    c, a, b = S / 2, 215, 78
    d.rectangle([c - b, c - a, c + b, c + a], fill=(158, 22, 20))
    d.rectangle([c - a, c - b, c + a, c + b], fill=(158, 22, 20))
    _ctext(d, (c, 92), "DISPENSARY", _font(62, True), (26, 26, 30))
    _ctext(d, (c, S - 92), "WARD  ISSUE", _font(52, True), (26, 26, 30))
    im.filter(ImageFilter.GaussianBlur(1.0)).resize((384, 384), Image.LANCZOS).save(os.path.join(DECAL, "redcross.png"))


def decal_plate(name, lines, size=(768, 512), fg=(196, 160, 92), bg=(26, 24, 22), oval=True):
    W, H = size
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)
    if oval:
        d.ellipse([14, 14, W - 14, H - 14], outline=fg, width=12)
    else:
        d.rectangle([14, 14, W - 14, H - 14], outline=fg, width=10)
    n = len(lines)
    for i, (s, px, bold) in enumerate(lines):
        y = H / 2 + (i - (n - 1) / 2) * (H * 0.62 / max(n, 1))
        _ctext(d, (W / 2, y), s, _font(px, bold), fg)
    im.filter(ImageFilter.GaussianBlur(1.1)).resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def decal_label(name, title, sub, poison=False):
    W, H = 384, 320
    paper = (214, 200, 164)
    ink = (120, 22, 18) if poison else (34, 30, 28)
    im = Image.new("RGB", (W, H), paper)
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, W - 10, H - 10], outline=ink, width=6)
    d.rectangle([22, 22, W - 22, H - 22], outline=ink, width=2)
    _ctext(d, (W / 2, 92), title, _font(54, True), ink)
    d.line([60, 140, W - 60, 140], fill=ink, width=3)
    _ctext(d, (W / 2, 186), sub, _font(34), ink)
    _ctext(d, (W / 2, 252), "POISON" if poison else "ASYLUM  DISPENSARY", _font(40 if poison else 22, True), ink)
    im.filter(ImageFilter.GaussianBlur(0.9)).resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def decal_hazard(name, head, lines, size=(768, 512), head_bg=(176, 22, 18), bolt=False):
    """Stencilled enamel hazard placard: red DANGER band over a cream field with black lettering."""
    W, H = size
    im = Image.new("RGB", (W, H), (226, 220, 200))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, W - 10, H - 10], outline=(22, 20, 18), width=10)
    band = int(H * 0.34)
    d.rectangle([24, 24, W - 24, band], fill=head_bg)
    # black-and-yellow chevron edge under the band
    y0, y1 = band + 8, band + 34
    k = 0
    for x in range(24, W - 24, 36):
        poly = [(x, y1), (x + 18, y0), (x + 36, y0), (x + 18, y1)]
        d.polygon(poly, fill=(232, 182, 32) if k % 2 == 0 else (20, 18, 16))
        k += 1
    _ctext(d, (W / 2, (24 + band) / 2 + 4), head, _font(int(band * 0.62), True, serif=False), (240, 236, 222))
    n = len(lines)
    top = y1 + 10
    for i, (s_, px) in enumerate(lines):
        y = top + (H - 24 - top) * (i + 0.5) / n
        _ctext(d, (W / 2, y), s_, _font(px, True, serif=False), (20, 18, 16))
    if bolt:
        cx, cy = 70, (top + H - 24) / 2
        d.polygon([(cx + 6, cy - 44), (cx - 22, cy + 6), (cx - 2, cy + 6), (cx - 10, cy + 46), (cx + 22, cy - 6), (cx + 2, cy - 6)],
                  fill=(20, 18, 16))
    im.filter(ImageFilter.GaussianBlur(1.0)).resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def _biohazard(d, cx, cy, r, col, bg):
    """International biohazard trefoil: three interlocking rings around a hub ring, with the inner gaps cut."""
    for k in range(3):
        a = np.radians(90 + 120 * k)
        ox, oy = cx + np.cos(a) * r * 0.50, cy - np.sin(a) * r * 0.50
        d.ellipse([ox - r * 0.58, oy - r * 0.58, ox + r * 0.58, oy + r * 0.58], fill=col)
    for k in range(3):
        a = np.radians(90 + 120 * k)
        ox, oy = cx + np.cos(a) * r * 0.66, cy - np.sin(a) * r * 0.66
        d.ellipse([ox - r * 0.40, oy - r * 0.40, ox + r * 0.40, oy + r * 0.40], fill=bg)
    d.ellipse([cx - r * 0.40, cy - r * 0.40, cx + r * 0.40, cy + r * 0.40], outline=col, width=max(2, int(r * 0.12)))
    d.ellipse([cx - r * 0.16, cy - r * 0.16, cx + r * 0.16, cy + r * 0.16], fill=bg)
    for k in range(3):
        a = np.radians(90 + 120 * k)
        x0, y0 = cx + np.cos(a) * r * 0.10, cy - np.sin(a) * r * 0.10
        x1, y1 = cx + np.cos(a) * r * 0.30, cy - np.sin(a) * r * 0.30
        d.line([x0, y0, x1, y1], fill=bg, width=max(2, int(r * 0.07)))


def decal_biohazard(name, head, lines, size=(768, 512)):
    """Orange BIOHAZARD placard: trefoil on the left, stencil lettering on a cream field."""
    W, H = size
    bg = (226, 220, 200)
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, W - 10, H - 10], outline=(22, 20, 18), width=10)
    band = int(H * 0.30)
    d.rectangle([24, 24, W - 24, band], fill=(214, 104, 14))
    _ctext(d, (W / 2, (24 + band) / 2 + 4), head, _font(int(band * 0.62), True, serif=False), (20, 18, 16))
    _biohazard(d, int(W * 0.19), int((band + H) / 2) - 4, int(H * 0.17), (20, 18, 16), bg)
    n = len(lines)
    top = band + 16
    for i, (s_, px) in enumerate(lines):
        y = top + (H - 30 - top) * (i + 0.5) / n
        _ctext(d, (W * 0.63, y), s_, _font(px, True, serif=False), (20, 18, 16))
    im.filter(ImageFilter.GaussianBlur(1.0)).resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def decal_stripes(name, size=(1536, 128)):
    """Black / safety-yellow 45 degree hazard banding for gantry fascias (12:1 strip)."""
    W, H = size
    im = Image.new("RGB", (W, H), (20, 18, 16))
    d = ImageDraw.Draw(im)
    pitch = H
    k = 0
    for x in range(-H, W + H, pitch):
        d.polygon([(x, H), (x + pitch // 2, H), (x + pitch // 2 + H, 0), (x + H, 0)], fill=(226, 172, 28))
        k += 1
    d.rectangle([0, 0, W - 1, H - 1], outline=(20, 18, 16), width=6)
    im.filter(ImageFilter.GaussianBlur(0.8)).save(os.path.join(DECAL, name + ".png"))


def decal_crt(name, title, rows, size=(800, 600)):
    """Green-phosphor CRT status screen: scanlines, ruled table, a vital-sign trace and a vignette."""
    W, H = size
    im = Image.new("RGB", (W, H), (6, 14, 9))
    d = ImageDraw.Draw(im)
    g, dim = (120, 255, 150), (44, 120, 64)
    _ctext(d, (W / 2, 46), title, _font(40, True, serif=False), g)
    d.line([30, 78, W - 30, 78], fill=dim, width=3)
    for i, (lab, val) in enumerate(rows):
        y = 112 + i * 44
        d.text((44, y), lab, font=_font(28, False, serif=False), fill=g, anchor="lm")
        d.text((W - 44, y), val, font=_font(28, True, serif=False), fill=(255, 196, 90) if "BREACH" in val else g, anchor="rm")
    yb = 112 + len(rows) * 44 + 24
    d.rectangle([40, yb, W - 40, H - 40], outline=dim, width=2)
    pts = []
    mid = (yb + H - 40) / 2
    for x in range(44, W - 44, 4):
        t = (x - 44) / 90.0
        ph = t - np.floor(t)
        y = mid - (np.exp(-((ph - 0.32) / 0.025) ** 2) * 70 - np.exp(-((ph - 0.40) / 0.03) ** 2) * 22 +
                   np.sin(t * 6.0) * 4)
        pts.append((x, y))
    d.line(pts, fill=g, width=4)
    a = np.asarray(im).astype(np.float32)
    a[1::3] *= 0.55                                            # scanlines
    yy, xx = np.mgrid[0:H, 0:W]
    vig = 1.0 - 0.55 * (((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2) ** 1.4
    a *= np.clip(vig, 0.25, 1.0)[..., None]
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.3))
    out.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(DECAL, name + ".png"))


def decals_biolab():
    """West Bio-Containment wing props: prop_bio_pod, prop_decon_arch, prop_control_console."""
    os.makedirs(DECAL, exist_ok=True)
    decal_biohazard("placard_bio", "BIOHAZARD", [("SPECIMEN", 62), ("CONTAINMENT", 50), ("DO NOT BREACH", 36)])
    decal_dial("dial_cryo", "PRESSURE", "CRYO-VESSEL  SERIES 4", 0, 300, 50, 10, 240, 205, "K PA")
    decal_stripes("hazard_stripes")
    decal_plate("plate_decon", [("DECONTAMINATION", 60, True), ("AIRLOCK  B-2", 46, True)], size=(896, 256),
                fg=(232, 228, 212), bg=(30, 62, 58), oval=False)
    decal_crt("crt_vitals", "CONTAINMENT STATUS", [("VESSEL 1   TEMP", "-41 C"), ("VESSEL 2   TEMP", "-39 C"),
                                                   ("VESSEL 3   SEAL", "BREACH"), ("VESSEL 4   O2", "0.0 %")])
    decal_crt("crt_decon", "DECON CYCLE  B-2", [("MIST PRESSURE", "180 KPA"), ("CYCLE", "ABORTED"),
                                                ("SEAL  WEST", "BREACH"), ("CHEMICAL", "PERACETIC")])


def decals():
    os.makedirs(DECAL, exist_ok=True)
    decals_biolab()
    decal_dial("dial_steam", "STEAM", "HARTWELL & SONS  ENGINEERS", 0, 200, 40, 10, 160, 6, "LBS PER SQ. INCH")
    decal_dial("dial_thermo", "COLD ROOM", "THERMOMETER", -10, 70, 10, 5, 50, 46, "DEG. FAHR.")
    for n in range(1, 7):
        decal_number(n)
    decal_redcross()
    decal_plate("plate_boiler", [("HARTWELL & SONS", 62, True), ("BOILER MAKERS", 44, False),
                                 ("No. 1147    1908", 50, True), ("W.P. 160 LBS", 40, False)])
    decal_plate("plate_cold", [("MORTUARY", 64, True), ("COLD CHAMBER", 50, True), ("PATENT No. 20391", 34, False)],
                size=(768, 384), oval=False)
    decal_plate("plate_dispense", [("DISPENSE", 70, True)], size=(640, 160), fg=(40, 30, 16), bg=(176, 138, 66), oval=False)
    # trap activators (tools/build_env_props.py: trap_switch, trap_tesla, trap_ripsaw)
    decal_dial("dial_amps", "AMPERES", "WESTON ELECTRICAL INSTR. CO.", 0, 50, 10, 2, 40, 4, "A.C.")
    decal_hazard("placard_trap", "DANGER", [("TRAP CONTROL", 64), ("440 VOLTS  -  KEEP CLEAR", 40)], bolt=True)
    decal_hazard("placard_hv", "DANGER", [("HIGH VOLTAGE", 70), ("11,000 V  -  KEEP OFF", 46)], size=(640, 512), bolt=True)
    decal_hazard("placard_saw", "DANGER", [("RIP SAW", 72), ("STAND CLEAR WHEN RUNNING", 38)], size=(768, 448),
                 head_bg=(196, 120, 16))
    decal_label("label_a", "TINCT. OPII", "Laudanum")
    decal_label("label_b", "ÆTHER", "Sulph. Rect.")
    decal_label("label_c", "ACID. CARBOL.", "Liq. 1 in 20", poison=True)
    decal_label("label_d", "CHLORAL", "Hydrat. gr. xx")
    # blank ruled mortuary card
    im = Image.new("RGB", (228, 128), (206, 196, 164))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 224, 124], outline=(60, 54, 48), width=1)
    _ctext(d, (114, 20), "NAME                    No.", _font(13, True), (50, 44, 40))
    for yy in (44, 68, 92, 112):
        d.line([14, yy, 214, yy], fill=(90, 84, 76), width=1)
    d.line([22, 60, 150, 52], fill=(40, 40, 70), width=2)
    d.line([22, 86, 110, 80], fill=(40, 40, 70), width=2)
    im.save(os.path.join(DECAL, "label_blank.png"))


def main():
    if "--biolab-decals" in sys.argv:      # only the Bio-Containment wing decals; leaves every tile untouched
        decals_biolab()
        print("biolab decals ready in", DECAL)
        return
    if "--no-generate" not in sys.argv:
        generate()
    for name in PROMPTS:
        if os.path.isfile(os.path.join(SRC, name + ".jpg")):
            make_tile(name)
        else:
            print("MISSING source photo:", name)
    decals()
    print("sources ready in", SRC)


if __name__ == "__main__":
    main()
