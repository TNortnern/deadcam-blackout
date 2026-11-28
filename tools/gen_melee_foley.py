#!/usr/bin/env python3
"""Synthesize the layered melee Foley set: anatomical reactions, parry, counter, kick, throw and exertion.

Every sound is built from several short layers (transient, body, texture, tail) so the game can stack a weapon impact
with an anatomical reaction on a second player and get a dense, multi-layered hit. Output: 44.1 kHz 16-bit mono WAV.

    python tools/gen_melee_foley.py
"""
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 44100


def save(name, data, peak=0.93):
    data = np.asarray(data, dtype=np.float64)
    data = data - np.mean(data)
    m = np.max(np.abs(data)) or 1.0
    pcm = (np.clip(data / m * peak, -0.985, 0.985) * 32767.0).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  {name}.wav {len(data) / SR:.2f}s")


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


def sweep(t, f0, f1, k):
    """Sine whose pitch decays exponentially from f0 to f1 (a drum-like body thump)."""
    f = f1 + (f0 - f1) * np.exp(-t * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def delayed(x, sec, total):
    out = np.zeros(total)
    s = int(sec * SR)
    if s < total:
        n = min(len(x), total - s)
        out[s:s + n] = x[:n]
    return out


def crackle(rng, t, rate, decay, lo, hi, amp=1.0):
    """Granular fracture texture: a burst of tiny filtered clicks whose density decays over time."""
    n = len(t)
    out = np.zeros(n)
    count = int(rate * t[-1]) + 1
    times = np.sort(rng.exponential(1.0 / decay, count))
    times = times[times < t[-1] * 0.9]
    for tm in times:
        s = int(tm * SR)
        ln = int(SR * rng.uniform(0.0006, 0.0024))
        if s + ln >= n:
            continue
        g = rng.standard_normal(ln) * np.hanning(ln) * rng.uniform(0.4, 1.0) * np.exp(-tm * decay * 0.5)
        out[s:s + ln] += g
    return bp(out, lo, hi) * amp


def wet(rng, t, lo, hi, k, amp=1.0):
    """Squelch: band-limited noise with a slowly wobbling resonance (fluid and tissue)."""
    n = rng.standard_normal(len(t))
    wob = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(16, 28) * t + rng.uniform(0, 6))
    body = bp(n, lo, hi) * (0.55 + 0.45 * wob)
    return body * np.exp(-t * k) * amp


def comp(x, drive=1.6):
    return np.tanh(x * drive) / np.tanh(drive)


def main():
    rng = np.random.default_rng(4077)
    OUT.mkdir(parents=True, exist_ok=True)

    # --- Bone crack: a sharp dry snap, a splintering fibrous crackle, then a wet low thud underneath ---
    t = tt(0.52)
    N = len(t)
    n = rng.standard_normal(N)
    snap = hp(n, 1600) * np.exp(-t * 260) * 1.25
    snap2 = delayed(hp(rng.standard_normal(N), 2200) * np.exp(-t * 320) * 0.8, 0.011, N)
    fibre = crackle(rng, t, 900, 22, 900, 6500, 0.75)
    knock = bp(n, 500, 1700) * np.exp(-t * 55) * 0.55
    sub = sweep(t, 140, 46, 24) * np.exp(-t * 11) * 0.95
    squish = wet(rng, t, 220, 900, 18, 0.35)
    save("melee_bone_crack", fade(comp(snap + snap2 + fibre + knock + sub + squish, 1.8)))

    # --- Flesh tear: a fast wet slice (bright shear) that opens into a meat squelch and drips away ---
    t = tt(0.62)
    N = len(t)
    n = rng.standard_normal(N)
    shear_env = np.exp(-((t - 0.03) ** 2) / (2 * 0.018 ** 2))
    shear = bp(n, 2400, 9000) * shear_env * 0.9
    rip = crackle(rng, t, 650, 9, 600, 3800, 0.55)
    squelch = wet(rng, t, 260, 1300, 7.5, 1.0)
    gloop = sweep(t, 320, 110, 14) * np.exp(-t * 12) * 0.4
    drip = delayed(wet(rng, tt(0.2), 700, 2400, 30, 0.25), 0.34, N)
    thud = sweep(t, 110, 52, 20) * np.exp(-t * 16) * 0.55
    save("melee_flesh_tear", fade(comp(shear + rip + squelch + gloop + drip + thud, 1.5), r=0.06))

    # --- Skull crush: a hard cranial crack, crumbling bone, heavy wet collapse and a sub-bass slam ---
    t = tt(0.78)
    N = len(t)
    n = rng.standard_normal(N)
    crack = hp(n, 1300) * np.exp(-t * 190) * 1.2
    crumble = crackle(rng, t, 1400, 11, 700, 5200, 0.85)
    collapse = wet(rng, t, 160, 800, 6.5, 1.05)
    slam = sweep(t, 96, 34, 9) * np.exp(-t * 6.0) * 1.35
    boom = lp(n, 140) * np.exp(-t * 8.0) * 2.2
    pop = delayed(sweep(tt(0.1), 900, 260, 60) * np.exp(-tt(0.1) * 45) * 0.35, 0.018, N)
    save("melee_skull_crush", fade(comp(crack + crumble + collapse + slam + boom + pop, 1.9), r=0.08))

    # --- Parry clang: a sharp shock transient over a resonant inharmonic steel ring with a slight beat ---
    t = tt(1.10)
    N = len(t)
    n = rng.standard_normal(N)
    shock = hp(n, 3000) * np.exp(-t * 300) * 1.1
    partials = [(812, 5.0, 0.55), (818, 5.2, 0.35), (1641, 7.5, 0.45), (2687, 10.0, 0.32),
                (3977, 14.0, 0.22), (5410, 19.0, 0.14), (1213, 6.2, 0.25)]
    ring = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * d) * a for f, d, a in partials)
    scrape = bp(n, 4200, 11000) * np.exp(-t * 26) * 0.18
    thump = sweep(t, 210, 90, 40) * np.exp(-t * 30) * 0.45
    save("melee_parry_clang", fade(comp(shock + ring + scrape + thump, 1.25), r=0.12))

    # --- Counter boom: a low-end drop under a bone-shattering crack, with a cinematic tail ---
    t = tt(1.05)
    N = len(t)
    n = rng.standard_normal(N)
    drop = sweep(t, 165, 28, 5.0) * np.exp(-t * 3.8) * 1.4
    sub = lp(n, 90) * np.exp(-t * 4.5) * 2.6
    crack = delayed(hp(rng.standard_normal(N), 1500) * np.exp(-t * 170) * 1.3, 0.012, N)
    shatter = delayed(crackle(rng, t, 1300, 13, 800, 6000, 0.8), 0.012, N)
    meat = delayed(wet(rng, t, 200, 900, 9, 0.6), 0.02, N)
    air = lp(hp(n, 300), 2400) * np.exp(-t * 3.5) * 0.12
    save("melee_counter_boom", fade(comp(drop + sub + crack + shatter + meat + air, 1.7), r=0.18))

    # --- Kick thud: boot leather slap, ribcage thump with a hollow chest resonance and a cloth puff ---
    t = tt(0.46)
    N = len(t)
    n = rng.standard_normal(N)
    slap = bp(n, 900, 4200) * np.exp(-t * 150) * 0.8
    chest = sweep(t, 118, 58, 22) * np.exp(-t * 13) * 1.25
    hollow = np.sin(2 * np.pi * 182 * t) * np.exp(-t * 26) * 0.35
    rib = crackle(rng, t, 220, 30, 1000, 4200, 0.25)
    cloth = bp(n, 300, 2000) * np.exp(-((t - 0.02) ** 2) / (2 * 0.02 ** 2)) * 0.35
    save("melee_kick_thud", fade(comp(slap + chest + hollow + rib + cloth, 1.6)))

    # --- Throw whoosh: a weighted object tumbling end over end, each rotation a doppler-shaped swish ---
    t = tt(0.95)
    N = len(t)
    n = rng.standard_normal(N)
    rot_hz = 7.5
    phase = np.mod(t * rot_hz, 1.0)
    pulses = np.exp(-((phase - 0.5) ** 2) / (2 * 0.12 ** 2))
    whole = np.sin(np.pi * np.clip(t / t[-1], 0, 1)) ** 0.7
    cutoff_mod = 0.5 + 0.5 * pulses
    low = lp(n, 900) * pulses * 0.9
    high = bp(n, 1200, 4200) * pulses ** 2 * 0.45
    hum = np.sin(2 * np.pi * np.cumsum(140 + 60 * cutoff_mod) / SR) * pulses * 0.12
    launch = bp(n, 500, 3000) * np.exp(-t * 18) * 0.5
    save("melee_throw_whoosh", fade((low + high + hum) * whole + launch, a=0.003, r=0.12), peak=0.86)

    # --- Exertion: a short breathy grunt (voiced glottal buzz through two formants plus breath noise) ---
    t = tt(0.42)
    N = len(t)
    n = rng.standard_normal(N)
    f0 = 112 + 18 * np.exp(-t * 9) - 14 * t
    ph = 2 * np.pi * np.cumsum(f0) / SR
    buzz = sum(np.sin(k * ph) / k for k in range(1, 18))
    env = np.clip(t / 0.03, 0, 1) * np.exp(-t * 6.5)
    voiced = (bp(buzz, 480, 820, 2) * 1.0 + bp(buzz, 1050, 1500, 2) * 0.55) * env
    breath = bp(n, 700, 3600) * np.clip(t / 0.02, 0, 1) * np.exp(-t * 5.0) * 0.45
    save("melee_exert", fade(comp(voiced * 1.4 + breath, 1.3), r=0.08), peak=0.78)


if __name__ == "__main__":
    main()
