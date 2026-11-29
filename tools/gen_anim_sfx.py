#!/usr/bin/env python3
"""Synthesize the first-person animation Foley used by the authored grenade throw and the melee guard raise.

Each sound is several short layers (transient, metallic body, texture, tail) so it reads clearly over gunfire.
Output: 44.1 kHz 16-bit mono WAV in assets/audio/.

    python tools/gen_anim_sfx.py

    grenade_pin.wav     split-ring pull: pop at 20 ms (on the yank), spoon snap at 120 ms
    grenade_throw.wav   overhand arm-whip whoosh, peak 70 ms in (start it on the wind-up)
    molotov_ignite.wav  lid clack, wheel flick at 60 ms, rag catching with a roaring puff at 85 ms
    shock_arm.wav       capacitor charge-up chirp, armed beep pair and a low mains hum
    guard_raise.wav     weighted defensive brace: short whoosh, grip squeeze, gear rattle
"""
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 44100


def save(name, data, peak=0.92):
    data = np.asarray(data, dtype=np.float64)
    data = data - np.mean(data)
    m = np.max(np.abs(data)) or 1.0
    pcm = (np.clip(data / m * peak, -0.985, 0.985) * 32767.0).astype(np.int16)
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  {name}.wav {len(data) / SR:.2f}s {len(pcm) * 2 / 1024:.0f} KB")


def tt(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def lp(x, hz, order=3):
    b, a = butter(order, min(hz / (SR * 0.5), 0.99), btype="low")
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR * 0.5), btype="high")
    return lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR * 0.5), min(hi / (SR * 0.5), 0.99)], btype="band")
    return lfilter(b, a, x)


def fade(x, a=0.0015, r=0.03):
    n = len(x)
    env = np.ones(n)
    na, nr = int(SR * a), int(SR * r)
    if na > 0:
        env[:na] = np.linspace(0, 1, na)
    if nr > 0:
        env[-nr:] = np.linspace(1, 0, nr)
    return x * env


def delayed(x, sec, total):
    out = np.zeros(total)
    s = int(sec * SR)
    if s < total:
        n = min(len(x), total - s)
        out[s:s + n] = x[:n]
    return out


def metal_ring(t, freqs, decays, amps, rng, detune=0.004):
    """Inharmonic struck-metal partials (a small steel part ringing)."""
    out = np.zeros(len(t))
    for f, d, a in zip(freqs, decays, amps):
        f2 = f * (1.0 + rng.uniform(-detune, detune))
        out += a * np.sin(2 * np.pi * f2 * t + rng.uniform(0, 2 * np.pi)) * np.exp(-t * d)
    return out


def click(rng, dur, lo, hi, decay):
    t = tt(dur)
    return bp(rng.standard_normal(len(t)), lo, hi) * np.exp(-t * decay)


def whoosh(rng, dur, peak_at, lo0, hi0, lo1, hi1, width=0.35):
    """Band-limited air rush whose band sweeps upward toward the peak of the swing, then decays."""
    t = tt(dur)
    n = len(t)
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    seg = 512
    for s in range(0, n, seg):
        e = min(n, s + seg)
        u = min(1.0, (s / SR) / max(peak_at, 1e-3))
        lo = lo0 + (lo1 - lo0) * u
        hi = hi0 + (hi1 - hi0) * u
        out[s:e] = bp(noise[max(0, s - 2048):e], lo, hi)[-(e - s):]
    env = np.exp(-((t - peak_at) / (width * dur)) ** 2)
    return out * env


def grenade_pin(rng):
    dur = 0.62
    t = tt(dur)
    n = len(t)
    # Split ring dragging through the pin hole: a short gritty metallic scrape
    scrape_t = tt(0.11)
    scrape = bp(rng.standard_normal(len(scrape_t)), 2400, 7800) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 95 * scrape_t)))
    scrape *= np.minimum(1.0, scrape_t / 0.01) * np.exp(-scrape_t * 9.0)
    # Pin pops free: bright click + ringing steel ring
    pop = click(rng, 0.03, 3000, 12000, 160.0)
    ring_t = tt(0.48)
    ring = metal_ring(ring_t, [2860, 4410, 6230, 8170, 9800], [9, 13, 18, 24, 30], [1.0, 0.7, 0.45, 0.3, 0.18], rng)
    # Spoon (safety lever) springs off: a heavier sheet-metal snap with a quick wobble
    spoon_t = tt(0.30)
    spoon = metal_ring(spoon_t, [1180, 1930, 3120, 4700], [22, 28, 36, 48], [1.0, 0.65, 0.4, 0.22], rng)
    spoon *= 1.0 + 0.4 * np.sin(2 * np.pi * 34 * spoon_t)
    snap = click(rng, 0.025, 1500, 9000, 220.0)
    # Grip squeeze / glove thump at the pull
    thump_t = tt(0.08)
    thump = lp(rng.standard_normal(len(thump_t)), 380) * np.exp(-thump_t * 55.0)
    out = np.zeros(n)
    out += delayed(scrape[: int(0.03 * SR)] * 0.55, 0.0, n)
    out += delayed(thump * 0.9, 0.0, n)
    out += delayed(pop * 1.1, 0.020, n)
    out += delayed(ring * 0.42, 0.022, n)
    out += delayed(snap * 0.62, 0.12, n)
    out += delayed(spoon * 0.40, 0.122, n)
    return fade(out, 0.001, 0.08)


def grenade_throw(rng):
    dur = 0.45
    t = tt(dur)
    n = len(t)
    air = whoosh(rng, dur, 0.07, 260, 900, 900, 3600, width=0.16)
    body = whoosh(rng, dur, 0.075, 90, 260, 160, 520, width=0.13)
    # Jacket cloth rustle on the wind-up, and a breathy exhale-like low push
    cloth_t = tt(0.12)
    cloth = bp(rng.standard_normal(len(cloth_t)), 1800, 6000) * np.abs(np.sin(2 * np.pi * 21 * cloth_t)) * np.exp(-cloth_t * 14.0)
    out = air * 0.9 + body * 0.75
    out += delayed(cloth * 0.22, 0.0, n)
    # Subtle tick of the grenade leaving the glove at release
    out += delayed(click(rng, 0.02, 900, 4200, 240.0) * 0.25, 0.072, n)
    return fade(out * (0.6 + 0.4 * np.minimum(1.0, t / 0.03)), 0.002, 0.10)


def molotov_ignite(rng):
    dur = 1.05
    t = tt(dur)
    n = len(t)
    # Lid flick: crisp hinged brass clack with a short ring
    lid_t = tt(0.16)
    lid = metal_ring(lid_t, [2150, 3380, 5240], [30, 42, 55], [1.0, 0.6, 0.35], rng) + click(rng, 0.16, 2500, 11000, 140.0) * 0.8
    # Wheel strike: fast ratcheting grains + flint spark crackle
    wheel_t = tt(0.07)
    wheel = bp(rng.standard_normal(len(wheel_t)), 3000, 10000) * np.abs(np.sin(2 * np.pi * 180 * wheel_t)) * np.exp(-wheel_t * 25.0)
    sparks = np.zeros(int(0.10 * SR))
    for _ in range(14):
        p = rng.integers(0, len(sparks) - 200)
        sparks[p:p + 180] += click(rng, 180 / SR, 5000, 15000, 900.0) * rng.uniform(0.3, 1.0)
    # Rag catches: a soft "whump" pressure puff, then a roaring broadband flame that settles to a flutter
    puff_t = tt(0.35)
    puff = lp(rng.standard_normal(len(puff_t)), 420) * np.minimum(1.0, puff_t / 0.018) * np.exp(-puff_t * 9.0)
    roar_t = tt(0.82)
    roar_noise = rng.standard_normal(len(roar_t))
    roar = bp(roar_noise, 140, 2600) * 0.8 + bp(roar_noise, 2600, 6500) * 0.18
    flutter = 1.0 + 0.35 * np.sin(2 * np.pi * 11.0 * roar_t + rng.uniform(0, 6.28)) + 0.2 * np.sin(2 * np.pi * 17.0 * roar_t)
    roar *= np.minimum(1.0, roar_t / 0.05) * (0.35 + 0.65 * np.exp(-roar_t * 3.2)) * flutter
    crack = np.zeros(len(roar_t))
    for _ in range(26):
        p = rng.integers(0, len(crack) - 300)
        crack[p:p + 260] += click(rng, 260 / SR, 1800, 9000, 500.0) * rng.uniform(0.2, 0.9)
    out = np.zeros(n)
    out += delayed(lid * 0.28, 0.0, n)
    out += delayed(wheel * 0.75, 0.06, n)
    out += delayed(sparks * 0.5, 0.068, n)
    out += delayed(puff * 1.3, 0.085, n)
    out += delayed(roar * 0.62, 0.095, n)
    out += delayed(crack * 0.28, 0.13, n)
    return fade(out, 0.001, 0.18)


def shock_arm(rng):
    dur = 0.95
    t = tt(dur)
    n = len(t)
    # Collar twist: a ratcheting detent click pair
    det = click(rng, 0.03, 1800, 8000, 200.0)
    # Capacitor charge chirp: rising whine with a slight FM buzz
    ch_t = tt(0.36)
    f = 900 + 5200 * (ch_t / 0.36) ** 1.6
    ph = 2 * np.pi * np.cumsum(f) / SR
    chirp = np.sin(ph + 0.6 * np.sin(2 * np.pi * 120 * ch_t)) * np.minimum(1.0, ch_t / 0.02)
    chirp *= 0.5 + 0.5 * (ch_t / 0.36)
    chirp = hp(chirp, 600)
    # Armed: two short square-ish beeps and an arc crackle
    bp_t = tt(0.055)
    beep = np.sign(np.sin(2 * np.pi * 3150 * bp_t)) * 0.5 + np.sin(2 * np.pi * 3150 * bp_t) * 0.5
    beep = lp(beep, 9000) * fade(np.ones(len(bp_t)), 0.002, 0.01)
    arc_t = tt(0.16)
    arc = np.zeros(len(arc_t))
    for _ in range(40):
        p = rng.integers(0, len(arc) - 120)
        arc[p:p + 100] += click(rng, 100 / SR, 3500, 15000, 1500.0) * rng.uniform(0.2, 1.0)
    # Low transformer hum that fades out
    hum_t = tt(0.62)
    hum = (np.sin(2 * np.pi * 120 * hum_t) + 0.5 * np.sin(2 * np.pi * 240 * hum_t) + 0.25 * np.sin(2 * np.pi * 360 * hum_t))
    hum *= np.minimum(1.0, hum_t / 0.04) * np.exp(-hum_t * 3.4)
    out = np.zeros(n)
    out += delayed(det * 0.9, 0.0, n)
    out += delayed(det * 0.7, 0.045, n)
    out += delayed(chirp * 0.42, 0.05, n)
    out += delayed(beep * 0.38, 0.43, n)
    out += delayed(beep * 0.38, 0.52, n)
    out += delayed(arc * 0.55, 0.41, n)
    out += delayed(hum * 0.30, 0.40, n)
    return fade(out, 0.001, 0.12)


def guard_raise(rng):
    dur = 0.40
    t = tt(dur)
    n = len(t)
    # Short weighted whoosh as the weapon snaps up across the body
    air = whoosh(rng, dur, 0.07, 180, 700, 500, 2600, width=0.20)
    low = whoosh(rng, dur, 0.075, 70, 200, 110, 360, width=0.16)
    # Glove squeezing the grip (leather creak) and a gear/sling rattle as it stops
    creak_t = tt(0.10)
    creak = bp(rng.standard_normal(len(creak_t)), 600, 2400) * np.abs(np.sin(2 * np.pi * 60 * creak_t)) ** 3 * np.exp(-creak_t * 22.0)
    rattle = np.zeros(int(0.14 * SR))
    for _ in range(7):
        p = rng.integers(0, len(rattle) - 500)
        rattle[p:p + 440] += click(rng, 440 / SR, 1400, 7000, 260.0) * rng.uniform(0.3, 1.0)
    stop_t = tt(0.10)
    stop = lp(rng.standard_normal(len(stop_t)), 300) * np.exp(-stop_t * 48.0)
    out = air * 0.8 + low * 0.9
    out += delayed(creak * 0.35, 0.10, n)
    out += delayed(stop * 0.8, 0.105, n)
    out += delayed(rattle * 0.30, 0.11, n)
    return fade(out, 0.0015, 0.08)


def main():
    rng = np.random.default_rng(20261129)
    print("Generating animation Foley ->", OUT)
    save("grenade_pin", grenade_pin(rng))
    save("grenade_throw", grenade_throw(rng))
    save("molotov_ignite", molotov_ignite(rng))
    save("shock_arm", shock_arm(rng))
    save("guard_raise", guard_raise(rng))


if __name__ == "__main__":
    main()
