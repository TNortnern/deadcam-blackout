#!/usr/bin/env python3
"""Render the DEADCAM: BLACKOUT boot splash (assets/textures/boot_splash.png) with Pillow.

The engine shows this image while the main scene loads, on desktop and in the web canvas once the HTML loading screen
(tools/web_shell.html) fades out, so both share one look: a dark bodycam viewfinder with corner brackets, a REC tally,
the camera ID stamp and the title.

project.godot draws it with boot_splash/stretch_mode=1 (keep aspect) over boot_splash/bg_color #07090C. The image fades
to exactly that colour at its border, so letterboxing on non-16:9 windows is invisible.

It is drawn at 2x and downsampled for clean anti-aliasing, then palette-quantised without dithering to stay compact
(target < 150 KB). The matching .import uses the "keep" importer: the engine reads boot splash PNGs raw, so an imported
VRAM copy would only add dead weight to every export.

Usage: python tools/gen_boot_splash.py [output.png]
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = Path(__file__).resolve().parents[1]
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / "assets" / "textures" / "boot_splash.png"
W, H = 1280, 720
S = 2  # supersampling factor

BG = (7, 9, 12)            # #07090C, must match boot_splash/bg_color
INK = (232, 228, 218)      # warm white
DIM = (138, 142, 148)
AMBER = (255, 181, 71)
RED = (255, 52, 52)

TITLE_FONTS = [
    ("C:/Windows/Fonts/bahnschrift.ttf", {"wght": 700, "wdth": 75}),
    ("/System/Library/Fonts/Supplemental/DIN Condensed Bold.ttf", None),
    ("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf", None),
]
LABEL_FONTS = [
    ("C:/Windows/Fonts/bahnschrift.ttf", {"wght": 600, "wdth": 85}),
    ("/System/Library/Fonts/Supplemental/DIN Alternate Bold.ttf", None),
    ("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf", None),
]
MONO_FONTS = [
    ("C:/Windows/Fonts/consolab.ttf", None),
    ("/System/Library/Fonts/Menlo.ttc", None),
    ("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", None),
]


def font(candidates, size):
    for path, axes in candidates:
        if not Path(path).exists():
            continue
        f = ImageFont.truetype(path, size * S)
        if axes:
            try:
                names = [a["name"].lower() if isinstance(a["name"], str) else a["name"].decode().lower() for a in f.get_variation_axes()]
                f.set_variation_by_axes([axes.get("wght" if "weight" in n else "wdth", 0) for n in names])
            except (OSError, AttributeError, KeyError):
                pass
        return f
    return ImageFont.load_default(size * S)


def spaced(draw, xy, text, fnt, fill, tracking, anchor="l"):
    """Draws letter-spaced text; anchor l / m / r on the x axis, y is the cap top."""
    widths = [draw.textlength(c, font=fnt) for c in text]
    total = sum(widths) + tracking * S * (len(text) - 1)
    x, y = xy
    x = x * S - (total / 2 if anchor == "m" else total if anchor == "r" else 0)
    for c, w in zip(text, widths):
        draw.text((x, y * S), c, font=fnt, fill=fill, anchor="ls")
        x += w + tracking * S
    return total / S


def main():
    w, h = W * S, H * S
    img = Image.new("RGB", (w, h), BG)

    # Faint centre lift fading exactly to BG at the border (seamless letterboxing)
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse((w * 0.16, h * 0.08, w * 0.84, h * 0.92), fill=255)
    glow = glow.filter(ImageFilter.GaussianBlur(h * 0.22))
    img = Image.composite(Image.new("RGB", (w, h), (17, 21, 27)), img, glow)

    d = ImageDraw.Draw(img)
    # CMOS scanlines, strongest in the middle where the lift is
    line = Image.new("RGB", (w, h), (0, 0, 0))
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    for y in range(0, h, 3 * S):
        md.rectangle((0, y, w, y + S - 1), fill=60)
    mask = Image.composite(mask, Image.new("L", (w, h), 0), glow)
    img = Image.composite(line, img, mask)
    d = ImageDraw.Draw(img)

    def rect(x0, y0, x1, y1, fill):
        """Axis-aligned box in 1x coordinates, corners in any order."""
        d.rectangle([min(x0, x1) * S, min(y0, y1) * S, max(x0, x1) * S - 1, max(y0, y1) * S - 1], fill=fill)

    # Viewfinder brackets: an arm along x and one along y from each corner, plus an amber tick inside
    m, L, t = 54, 70, 3
    for (bx0, by0, sx, sy) in ((m, m, 1, 1), (W - m, m, -1, 1), (m, H - m, 1, -1), (W - m, H - m, -1, -1)):
        rect(bx0, by0, bx0 + sx * L, by0 + sy * t, INK)
        rect(bx0, by0, bx0 + sx * t, by0 + sy * L, INK)
        rect(bx0 + sx * 12, by0 + sy * 12, bx0 + sx * 26, by0 + sy * 14, AMBER)
    # Centre crosshair ticks
    cx, cy = W // 2, H // 2
    for dy in (-1, 1):
        rect(cx - 1, cy + dy * 190 - 9, cx + 1, cy + dy * 190 + 9, DIM)

    lab = font(LABEL_FONTS, 22)
    mono = font(MONO_FONTS, 17)
    mono_s = font(MONO_FONTS, 15)

    # REC tally (top-left)
    rx, ry = m + 30, m + 44
    d.ellipse([(rx) * S, (ry - 15) * S, (rx + 15) * S, (ry) * S], fill=RED)
    spaced(d, (rx + 26, ry), "REC", lab, INK, 3)
    spaced(d, (rx, ry + 28), "T+00:00:00:00", mono_s, DIM, 1)
    # Camera stamp (top-right)
    spaced(d, (W - m - 30, ry), "BODYCAM-04 // CH-01", lab, INK, 2, anchor="r")
    spaced(d, (W - m - 30, ry + 28), "1080P30  EIS ON  IR AUTO", mono_s, DIM, 1, anchor="r")
    # Exposure readout (bottom)
    by = H - m - 30
    spaced(d, (m + 30, by), "ISO 6400   F/2.0   1/30", mono_s, DIM, 1)
    # battery glyph + label (bottom-right)
    bx = W - m - 30
    d.rectangle([(bx - 34) * S, (by - 13) * S, (bx - 4) * S, (by + 1) * S], outline=DIM, width=2 * S)
    d.rectangle([(bx - 3) * S, (by - 9) * S, (bx) * S, (by - 3) * S], fill=DIM)
    d.rectangle([(bx - 31) * S, (by - 10) * S, (bx - 16) * S, (by - 2) * S], fill=AMBER)
    spaced(d, (bx - 44, by), "SIGNAL  WEAK", mono_s, DIM, 1, anchor="r")

    # Title block
    big = font(TITLE_FONTS, 104)
    ty = cy + 22
    tracking = 6
    full = spaced(ImageDraw.Draw(Image.new("RGB", (1, 1))), (0, 0), "DEADCAM : BLACKOUT", big, INK, tracking)
    x0 = cx - full / 2
    wdead = spaced(d, (x0, ty), "DEADCAM", big, INK, tracking)
    wcol = spaced(d, (x0 + wdead + tracking, ty), " : ", big, AMBER, tracking)
    spaced(d, (x0 + wdead + wcol + 2 * tracking, ty), "BLACKOUT", big, INK, tracking)
    # amber rule + subtitle
    rect(cx - 150, ty + 26, cx + 150, ty + 28, AMBER)
    spaced(d, (cx, ty + 58), "RECOVERED BODYCAM FOOTAGE  //  INITIALIZING FEED", mono, DIM, 3, anchor="m")

    img = img.resize((W, H), Image.LANCZOS)
    # Palette from the greys plus every accent ramp (median cut alone drops the small red / amber areas)
    pal_src = Image.new("RGB", (W, H + 192))
    pal_src.paste(img, (0, 0))
    ramp = ImageDraw.Draw(pal_src)
    for i, col in enumerate((RED, AMBER, INK)):
        for k in range(64):
            a = k / 63
            ramp.rectangle([k * 20, H + i * 64, k * 20 + 19, H + i * 64 + 63], fill=tuple(round(BG[j] + (col[j] - BG[j]) * a) for j in range(3)))
    pal = pal_src.quantize(colors=160, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = img.quantize(palette=pal, dither=Image.Dither.NONE)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    q.save(OUT, optimize=True)
    imp = OUT.with_name(OUT.name + ".import")
    if OUT.parent == REPO / "assets" / "textures" and not imp.exists():
        imp.write_text('[remap]\n\nimporter="keep"\n', encoding="utf-8")
    print(f"wrote {OUT} {W}x{H} {OUT.stat().st_size / 1024:.1f} KB")


if __name__ == "__main__":
    main()
