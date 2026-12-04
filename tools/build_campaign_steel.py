"""Military painted steel for the lift and bulkhead, and the stencil sprayed on them.

    python tools/build_campaign_steel.py <PaintedMetal002 dir>

<dir>: ambientCG PaintedMetal002 1K JPG set, CC0 (https://ambientcg.com/view?id=PaintedMetal002), unpacked.
The scratched, chipped paint of the scan is repainted olive drab (the chips keep their bare steel), then rust runs
down it from seams and chips. All noise wraps, so the maps tile.
Outputs assets/textures/campaign_steel_{albedo,normal,orm}.jpg and campaign_stencil_b4.png.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, "assets", "textures")
SRC = sys.argv[1]
SIZE = 1024


def src(name, mode="RGB"):
    im = Image.open(os.path.join(SRC, "PaintedMetal002_1K-JPG_%s.jpg" % name)).convert(mode)
    return np.asarray(im.resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255.0


def periodic_noise(cells, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((cells, cells), np.float32)
    t = np.arange(SIZE, dtype=np.float32) * cells / SIZE
    i = t.astype(int) % cells
    j = (i + 1) % cells
    f = t - np.floor(t)
    f = f * f * (3 - 2 * f)
    row0 = g[i][:, i] * (1 - f) + g[i][:, j] * f
    row1 = g[j][:, i] * (1 - f) + g[j][:, j] * f
    return row0 * (1 - f[:, None]) + row1 * f[:, None]


def fbm(cells, seed, octaves=4):
    out, amp, total = 0.0, 1.0, 0.0
    for o in range(octaves):
        out = out + periodic_noise(cells * 2 ** o, seed + o * 13) * amp
        total += amp
        amp *= 0.55
    return out / total


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def build_steel():
    col = src("Color")
    nrm = src("NormalGL")
    rough = src("Roughness", "L")
    metal = src("Metalness", "L")
    mx, mn = col.max(axis=2), col.min(axis=2)
    paint = smooth(0.30, 0.55, (mx - mn) / np.maximum(mx, 1e-3))  # saturated = the scan's paint
    lum = col @ np.array([0.30, 0.59, 0.11], np.float32)
    shade = lum / max(float(lum[paint > 0.9].mean()), 1e-3)

    olive = np.array([0.205, 0.225, 0.158], np.float32)
    painted = olive[None, None, :] * np.clip(0.42 + 0.58 * shade, 0.62, 1.22)[..., None]
    bare = (lum[..., None] * np.array([0.95, 0.93, 0.90], np.float32)) * 0.52
    out = bare * (1 - paint[..., None]) + painted * paint[..., None]

    # sun-less fade and ground-in grime
    blotch = fbm(5, 11)
    out *= (0.86 + 0.28 * blotch)[..., None]
    grime = smooth(0.52, 0.86, fbm(9, 23))
    out = out * (1 - 0.40 * grime[..., None]) + np.array([0.075, 0.066, 0.048], np.float32) * (0.40 * grime[..., None])

    # rust: a few small blooms where the paint has broken, and thin brown runs below them (rows wrap)
    grain = periodic_noise(256, 61)
    patch = smooth(0.700, 0.790, fbm(11, 41) + (periodic_noise(96, 5) - 0.5) * 0.22 + (grain - 0.5) * 0.12)
    halo = smooth(0.640, 0.760, fbm(11, 41) + (periodic_noise(64, 15) - 0.5) * 0.18)
    run = np.zeros_like(patch)
    carry = np.zeros(SIZE, np.float32)
    wobble = periodic_noise(180, 77)
    for pass_i in range(2):
        for y in range(SIZE):
            carry = np.maximum(carry * (0.988 - 0.018 * wobble[y]), patch[y] * (wobble[y] > 0.52))
            if pass_i == 1:
                run[y] = carry
    streak = np.clip(run - patch, 0.0, 1.0) * smooth(0.45, 0.72, periodic_noise(256, 3))
    rust_hue = np.clip(fbm(24, 91) + (grain - 0.5) * 0.6, 0.0, 1.0)
    rust = (np.array([0.095, 0.058, 0.040], np.float32) * (1 - rust_hue[..., None])
            + np.array([0.255, 0.150, 0.082], np.float32) * rust_hue[..., None])
    k = np.clip(patch * 0.90 + streak * 0.34 + halo * (1 - patch) * 0.22, 0.0, 0.92)
    out = out * (1 - k[..., None]) + rust * k[..., None]

    # old paint is a dull dielectric; only the chips down to bare steel are metal, and rust is not
    rough_paint = 0.66 + (rough - float(rough[paint > 0.9].mean())) * 0.45
    rough_bare = 0.46 + (rough - float(rough[paint > 0.9].mean())) * 0.35
    rough_out = rough_bare * (1 - paint) + rough_paint * paint
    rough_out = np.clip(rough_out * (1 - k) + 0.90 * k + 0.08 * grime, 0.42, 1.0)
    metal_out = np.clip(metal * (1 - k) * (1 - paint) * (1 - 0.5 * grime), 0.0, 0.70)
    orm = np.stack([np.ones_like(rough_out), rough_out, metal_out], axis=2)

    for name, arr, q in [("albedo", out, 88), ("normal", nrm, 90), ("orm", orm, 85)]:
        path = os.path.join(OUT, "campaign_steel_%s.jpg" % name)
        Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, quality=q)
        print("wrote", os.path.basename(path), os.path.getsize(path) // 1024, "KB")


def build_stencil():
    font_path = os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts", "STENCIL.TTF")
    w, h = 512, 256
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.text((w / 2, 84), "B4", font=ImageFont.truetype(font_path, 156), fill=255, anchor="mm")
    d.rectangle((70, 166, w - 70, 174), fill=255)
    d.text((w / 2, 214), "SUB-0", font=ImageFont.truetype(font_path, 66), fill=255, anchor="mm")
    a = np.asarray(mask.filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255.0
    rng = np.random.default_rng(404)

    def noise(cell, seed):
        g = np.random.default_rng(seed).random((h // cell + 2, w // cell + 2), np.float32)
        return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((g.shape[1] * cell, g.shape[0] * cell),
                          Image.BICUBIC), np.float32)[:h, :w] / 255.0

    worn = smooth(0.30, 0.55, noise(22, 1) * 0.6 + noise(5, 2) * 0.4)
    speck = (rng.random((h, w)) > 0.06).astype(np.float32)
    alpha = a * (0.22 + 0.78 * worn) * (0.55 + 0.45 * speck)
    rgb = np.zeros((h, w, 3), np.float32) + np.array([0.80, 0.76, 0.60], np.float32)
    rgb *= (0.82 + 0.36 * noise(34, 3))[..., None]
    rgba = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])
    path = os.path.join(OUT, "campaign_stencil_b4.png")
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)
    print("wrote", os.path.basename(path), os.path.getsize(path) // 1024, "KB")


build_steel()
build_stencil()
