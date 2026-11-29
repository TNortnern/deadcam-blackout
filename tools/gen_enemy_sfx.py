#!/usr/bin/env python3
"""Synthesize the special-enemy telegraph / attack set (same layered style as tools/gen_world_sfx.py).
Output: 44.1 kHz 16-bit mono WAV in assets/audio/.

    python tools/gen_enemy_sfx.py

    spitter_charge.wav  1.15 s wet guttural throat gurgle rising into a sharp pressurised hiss (the spit telegraph)
    butcher_roar.wav    deep chest roar with a cleaver dragged across iron (overhead chop telegraph)
    butcher_cleave.wav  heavy whoosh + bone-splitting chop + ringing steel
    siege_stomp.wav     seismic double-fist pound: sub thump, concrete crunch, armour clank, rumble tail
    siege_vent.wav      ruptured pressure tank: valve shriek, roaring steam jet, flame rumble, sputter
"""
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 44100
RNG = np.random.default_rng(20261129)


def save(name, data, peak=0.94):
    data = np.asarray(data, dtype=np.float64)
    data = data - np.mean(data)
    m = np.max(np.abs(data)) or 1.0
    pcm = (np.clip(data / m * peak, -0.985, 0.985) * 32767.0).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  {name}.wav {len(data) / SR:.2f}s  {(OUT / f'{name}.wav').stat().st_size // 1024} KB")


def tt(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def lp(x, hz, order=3):
    b, a = butter(order, min(hz / (SR / 2), 0.99), "low")
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return lfilter(b, a, x)


def fade(x, a=0.0015, r=0.03):
    n = len(x)
    env = np.ones(n)
    na, nr = int(a * SR), int(r * SR)
    if na:
        env[:na] = np.linspace(0, 1, na)
    if nr:
        env[-nr:] *= np.linspace(1, 0, nr)
    return x * env


def noise(n):
    return RNG.standard_normal(n)


def smooth_noise(n, hz):
    return lp(noise(n), hz, 2) * np.sqrt(SR / max(hz, 1.0)) * 0.05


def osc_saw(freq):
    ph = np.cumsum(freq) / SR
    return 2.0 * (ph - np.floor(ph + 0.5))


def formant(x, centres, q=6.0):
    """Parallel band-pass formants.  A centre given as an array glides: it is rendered as a crossfade
    between filters at its start and end frequencies."""
    out = np.zeros_like(x)
    for f, g in centres:
        if np.ndim(f) == 0:
            out += g * bp(x, f * (1 - 0.5 / q), f * (1 + 0.5 / q), 2)
        else:
            f0, f1 = float(f[0]), float(f[-1])
            k = np.linspace(0.0, 1.0, len(x))
            a = bp(x, f0 * (1 - 0.5 / q), f0 * (1 + 0.5 / q), 2)
            b = bp(x, f1 * (1 - 0.5 / q), f1 * (1 + 0.5 / q), 2)
            out += g * (a * (1.0 - k) + b * k)
    return out


def metal_ring(n, partials, decay, jitter=0.0):
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, g in partials:
        f2 = f * (1.0 + jitter * RNG.uniform(-1, 1))
        out += g * np.sin(2 * np.pi * f2 * t + RNG.uniform(0, 6.28)) * np.exp(-t / (decay * (900.0 / f2) ** 0.35))
    return out


def place(dst, src, at):
    i = int(at * SR)
    j = min(len(dst), i + len(src))
    dst[i:j] += src[: j - i]
    return dst


# ----------------------------------------------------------------------------------------------- spitter
def spitter_charge():
    dur = 1.15
    t = tt(dur)
    n = len(t)
    rise = np.clip(t / 0.88, 0, 1)
    # guttural throat: buzzing saw whose pitch climbs as the sac swells, through a wet pharynx formant
    f0 = 78 + 70 * rise ** 1.6 + 6 * smooth_noise(n, 9)
    throat = osc_saw(f0) * (0.55 + 0.45 * smooth_noise(n, 14) ** 2)
    throat = formant(throat, [(420 + 160 * rise, 1.0), (980 + 300 * rise, 0.7), (2300, 0.25)], q=4.0)
    throat *= (0.35 + 0.65 * np.clip(t / 0.25, 0, 1)) * (1.0 - 0.55 * np.clip((t - 0.80) / 0.2, 0, 1))
    # wet gurgle: dense resonant bubble pops (decaying chirped sines) on a sloshing noise bed
    gurgle = np.zeros(n)
    k = 0.0
    while k < 0.98:
        k += RNG.uniform(0.010, 0.032) * (1.2 - 0.5 * min(k / 0.9, 1.0))
        ln = int(RNG.uniform(0.012, 0.035) * SR)
        tb = np.arange(ln) / SR
        f = RNG.uniform(260, 900) * (1 + 1.8 * tb / max(tb[-1], 1e-3))
        pop = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tb / RNG.uniform(0.005, 0.012))
        place(gurgle, pop * RNG.uniform(0.4, 1.0), k)
    slosh = bp(noise(n), 180, 1300) * (0.4 + 0.6 * np.abs(smooth_noise(n, 11)))
    wet = (gurgle * 0.9 + slosh * 0.35) * (1.0 - 0.7 * np.clip((t - 0.85) / 0.15, 0, 1))
    # pressurised hiss: builds from 0.55 s, peaks sharp at release (0.88-1.0), then a short spit burst
    hiss_env = np.clip((t - 0.50) / 0.42, 0, 1) ** 2.2
    hiss_env *= 1.0 - np.clip((t - 1.02) / 0.12, 0, 1)
    hiss = hp(noise(n), 3200, 3) * hiss_env
    hiss += bp(noise(n), 5200, 9500, 2) * hiss_env * 0.8
    burst = np.zeros(n)
    bl = int(0.09 * SR)
    tb = np.arange(bl) / SR
    burst[int(0.90 * SR):int(0.90 * SR) + bl] = bp(noise(bl), 900, 6000) * np.exp(-tb / 0.028)
    out = throat * 0.85 + wet * 0.85 + hiss * 0.55 + burst * 0.9
    return fade(lp(out, 12500), 0.004, 0.04)


# ----------------------------------------------------------------------------------------------- butcher
def butcher_roar():
    dur = 1.35
    t = tt(dur)
    n = len(t)
    env = np.clip(t / 0.12, 0, 1) * (1.0 - np.clip((t - 0.95) / 0.40, 0, 1)) ** 1.5
    f0 = 52 + 14 * np.sin(np.pi * np.clip(t / 1.1, 0, 1)) + 4 * smooth_noise(n, 7)
    voice = osc_saw(f0) + 0.5 * osc_saw(f0 * 1.503) + 0.3 * osc_saw(f0 * 0.5)
    voice = np.tanh(voice * 2.2)
    voice = formant(voice, [(330, 1.0), (760, 0.85), (1500, 0.45), (2900, 0.2)], q=3.5)
    rasp = bp(noise(n), 300, 2600) * (0.5 + 0.5 * np.abs(smooth_noise(n, 40)))
    roar = (voice * 0.9 + rasp * 0.45) * env
    # cleaver blade dragged across an iron edge: inharmonic ringing excited by grinding noise
    scrape_env = np.clip((t - 0.15) / 0.1, 0, 1) * (1.0 - np.clip((t - 0.75) / 0.25, 0, 1))
    grind = bp(noise(n), 2400, 7800) * scrape_env * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t))
    ring = metal_ring(n, [(1180, 1.0), (2740, 0.6), (3960, 0.45), (5810, 0.25)], 0.5, jitter=0.01)
    ring *= scrape_env * 0.6 + 0.15
    sub = np.sin(2 * np.pi * 41 * t) * env * 0.5
    return fade(roar + grind * 0.35 + ring * 0.25 + sub, 0.006, 0.06)


def butcher_cleave():
    dur = 0.95
    t = tt(dur)
    n = len(t)
    # whoosh: band-passed noise sweeping down as the heavy blade comes over
    w_env = np.exp(-((t - 0.16) / 0.09) ** 2)
    sweep = np.zeros(n)
    for lo_, hi_, g in ((300, 1200, 1.0), (900, 3200, 0.6)):
        sweep += g * bp(noise(n), lo_, hi_)
    whoosh = sweep * w_env
    # impact at 0.24 s: transient crack, meaty chop, bone split, sub thump
    imp = np.zeros(n)
    il = int(0.6 * SR)
    ti = np.arange(il) / SR
    crack = hp(noise(il), 1800) * np.exp(-ti / 0.008)
    chop = bp(noise(il), 140, 900) * np.exp(-ti / 0.06)
    bone = bp(noise(il), 1100, 3800) * np.exp(-ti / 0.025) * (1 + 0.6 * np.sin(2 * np.pi * 61 * ti))
    thump = np.sin(2 * np.pi * (70 * np.exp(-ti / 0.12) + 38) * ti) * np.exp(-ti / 0.16)
    steel = metal_ring(il, [(1640, 1.0), (3310, 0.5), (4870, 0.35), (7020, 0.15)], 0.45, jitter=0.01) * np.exp(-ti / 0.32)
    place(imp, crack * 1.0 + chop * 1.1 + bone * 0.7 + thump * 1.3 + steel * 0.35, 0.24)
    return fade(whoosh * 0.55 + imp, 0.003, 0.05)


# ----------------------------------------------------------------------------------------------- siege brute
def siege_stomp():
    dur = 1.7
    t = tt(dur)
    n = len(t)
    out = np.zeros(n)
    il = int(1.6 * SR)
    ti = np.arange(il) / SR
    sub = np.sin(2 * np.pi * (52 * np.exp(-ti / 0.18) + 28) * ti) * np.exp(-ti / 0.38)
    crunch = bp(noise(il), 200, 2600) * np.exp(-ti / 0.07)
    debris = np.zeros(il)
    k = 0.03
    while k < 0.9:
        k += RNG.uniform(0.008, 0.04) * (1 + k * 2)
        dl = int(0.02 * SR)
        td = np.arange(dl) / SR
        place(debris, bp(noise(dl), 1500, 6000) * np.exp(-td / 0.006) * RNG.uniform(0.2, 0.8) * np.exp(-k / 0.4), k)
    clank = metal_ring(il, [(410, 1.0), (1030, 0.8), (1870, 0.5), (2960, 0.3)], 0.30, jitter=0.02) * np.exp(-ti / 0.25)
    rumble = lp(noise(il), 140, 3) * np.exp(-ti / 0.55) * 3.0
    hit = sub * 1.6 + crunch * 0.9 + debris * 0.7 + clank * 0.35 + rumble * 0.6
    place(out, hit, 0.02)
    out = np.tanh(out * 1.4)
    return fade(out, 0.002, 0.10)


def siege_vent():
    dur = 2.05
    t = tt(dur)
    n = len(t)
    # valve shriek on rupture, sliding up as the pressure lets go
    sh_env = np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.55)
    f = 1850 + 900 * np.clip(t / 0.4, 0, 1) + 60 * smooth_noise(n, 30)
    shriek = np.sin(2 * np.pi * np.cumsum(f) / SR) * sh_env
    shriek += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.01) / SR) * sh_env
    # roaring steam jet: broadband hiss with pressure surges, fading as the tank empties
    jet_env = np.clip(t / 0.06, 0, 1) * (0.75 + 0.25 * np.abs(smooth_noise(n, 6))) * (1.0 - 0.6 * np.clip((t - 1.2) / 0.8, 0, 1))
    jet = (hp(noise(n), 1500, 2) * 0.9 + bp(noise(n), 400, 3000) * 0.6) * jet_env
    # flame roar underneath: low turbulent rumble that flutters
    flame = lp(noise(n), 260, 3) * 3.0 * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t + smooth_noise(n, 5) * 3)) * np.clip(t / 0.25, 0, 1)
    flame *= 1.0 - 0.5 * np.clip((t - 1.4) / 0.6, 0, 1)
    # sputter / clank at the end (the internal blast follows in-game)
    sput = np.zeros(n)
    k = 1.25
    while k < 1.95:
        k += RNG.uniform(0.03, 0.09)
        dl = int(0.04 * SR)
        td = np.arange(dl) / SR
        place(sput, bp(noise(dl), 500, 4000) * np.exp(-td / 0.012) * RNG.uniform(0.4, 1.0), k)
    rupture = np.zeros(n)
    rl = int(0.25 * SR)
    tr = np.arange(rl) / SR
    rupture[:rl] = (hp(noise(rl), 600) * np.exp(-tr / 0.03) + metal_ring(rl, [(730, 1.0), (1690, 0.7), (2810, 0.4)], 0.2) * np.exp(-tr / 0.12) * 0.6)
    out = shriek * 0.45 + jet * 0.9 + flame * 0.8 + sput * 0.5 + rupture * 1.2
    return fade(lp(out, 15000), 0.002, 0.12)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    print("Synthesizing enemy telegraph / attack SFX ->", OUT)
    save("spitter_charge", spitter_charge())
    save("butcher_roar", butcher_roar())
    save("butcher_cleave", butcher_cleave())
    save("siege_stomp", siege_stomp())
    save("siege_vent", siege_vent())


if __name__ == "__main__":
    main()
