"""Generate the tactical weapon-light LED gobo used as the Forward+ flashlight projector.

Output: assets/textures/flashlight_gobo.png (512x512 RGB, lossless PNG).

Beam model (radius r normalised so r = 1 at the inscribed circle):
  * Gaussian hot-spot core (no hard disc edge).
  * Broad smooth mid-spill from the TIR/reflector.
  * Faint concentric reflector ring at ~0.58 r (bright crest + darker trough on its
    outside, like the facet seam of a real smooth reflector).
  * Warm core -> neutral -> slightly cool spill edge (LED phosphor angular CCT shift).
  * Low-frequency organic lens-dust / micro-scratch modulation (deterministic seed).
  * Smooth fade to pure #000000 well inside the square, so the projector never
    shows a square border; every pixel with r >= 0.96 is exactly 0.

Usage: python tools/gen_flashlight_gobo.py
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

S = 512
SEED = 1847
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "flashlight_gobo.png"


def _smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _blurred_noise(rng: np.random.Generator, sigma: float) -> np.ndarray:
    """Zero-mean, unit-ish amplitude smooth noise field."""
    n = rng.random((S, S)).astype(np.float32)
    im = Image.fromarray((n * 255.0).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(sigma))
    a = np.asarray(im, dtype=np.float32) / 255.0
    a -= a.mean()
    peak = np.abs(a).max()
    return a / peak if peak > 1e-6 else a


def build() -> np.ndarray:
    rng = np.random.default_rng(SEED)
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (x + 0.5 - S * 0.5) / (S * 0.5)
    ny = (y + 0.5 - S * 0.5) / (S * 0.5)
    r = np.sqrt(nx * nx + ny * ny)
    ang = np.arctan2(ny, nx)

    # --- radial intensity profile -------------------------------------------------
    core = np.exp(-0.5 * (r / 0.155) ** 2)                       # hot-spot
    inner = 0.42 * np.exp(-0.5 * (r / 0.30) ** 2)                # core shoulder
    spill = 0.55 * np.exp(-0.5 * (r / 0.50) ** 2)                # reflector spill
    ring = 0.11 * np.exp(-0.5 * ((r - 0.58) / 0.022) ** 2)      # reflector seam crest
    trough = -0.035 * np.exp(-0.5 * ((r - 0.625) / 0.03) ** 2)   # thin shadow just outside
    outer_ring = 0.022 * np.exp(-0.5 * ((r - 0.80) / 0.05) ** 2)  # faint outer corona
    val = core + inner + spill + ring + trough + outer_ring

    # Mild angular reflector-facet ripple, strongest in the spill, absent at the core
    facet = 1.0 + 0.018 * np.sin(ang * 14.0 + 0.6) * _smoothstep(0.25, 0.6, r)
    val *= facet

    # --- organic lens imperfections ------------------------------------------------
    dust_lo = _blurred_noise(rng, 22.0)        # broad smudge
    dust_mid = _blurred_noise(rng, 6.0)        # finer dust haze
    val *= 1.0 + 0.045 * dust_lo + 0.022 * dust_mid
    # a few soft dust specks (slightly darker blobs) scattered over the lens
    speck = np.zeros((S, S), dtype=np.float32)
    for _ in range(26):
        cx, cy = rng.uniform(-0.75, 0.75, size=2)
        rad = rng.uniform(0.008, 0.024)
        depth = rng.uniform(0.04, 0.11)
        d2 = (nx - cx) ** 2 + (ny - cy) ** 2
        speck += depth * np.exp(-d2 / (2.0 * rad * rad))
    val *= 1.0 - np.clip(speck, 0.0, 0.25)
    # two faint curved micro-scratches across the lens
    for _ in range(2):
        cx, cy = rng.uniform(-1.4, 1.4, size=2)
        rr = rng.uniform(0.9, 1.6)
        d = np.abs(np.sqrt((nx - cx) ** 2 + (ny - cy) ** 2) - rr)
        val *= 1.0 - 0.05 * np.exp(-0.5 * (d / 0.004) ** 2) * _smoothstep(0.1, 0.4, r)

    # --- clean circular fade to pure black (no square border) ---------------------
    edge = 1.0 - _smoothstep(0.70, 0.95, r)
    val = np.clip(val * edge, 0.0, None)
    val /= val.max()
    val = np.clip(val, 0.0, 1.0)

    # --- chromatic tint: warm core -> neutral -> faintly cool spill ---------------
    warm = np.array([1.00, 0.965, 0.90], dtype=np.float32)
    neutral = np.array([1.00, 1.00, 1.00], dtype=np.float32)
    cool = np.array([0.88, 0.95, 1.00], dtype=np.float32)
    w_cool = _smoothstep(0.55, 0.88, r)[..., None]
    w_warm = (1.0 - _smoothstep(0.05, 0.35, r))[..., None]
    tint = neutral * (1.0 - w_cool) + cool * w_cool
    tint = tint * (1.0 - w_warm) + warm * w_warm
    rgb = val[..., None] * tint

    out = np.clip(rgb * 255.0 + 0.5, 0.0, 255.0).astype(np.uint8)
    out[r >= 0.96] = 0
    return out


def main() -> None:
    img = build()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, mode="RGB").save(OUT, optimize=True)
    border = np.concatenate([img[0], img[-1], img[:, 0], img[:, -1]])
    print(f"saved {OUT.name}: {img.shape[1]}x{img.shape[0]} max={img.max()} "
          f"center={img[S // 2, S // 2].tolist()} border_max={int(border.max())} "
          f"bytes={OUT.stat().st_size}")


if __name__ == "__main__":
    main()
