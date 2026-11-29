#!/usr/bin/env python3
"""Synthesize the dedicated throwable set: grenade bounces, M67 frag blast, Molotov shatter, shock grenade
discharge + its seamless arc loop, and the zombie electrocution sizzle.

Every sound is layered (transient, body, texture, tail) in the style of tools/gen_world_sfx.py.
Output: 44.1 kHz 16-bit PCM mono WAV in assets/audio/ (each well under 1 MB).

    python tools/gen_grenade_sfx.py

    grenade_bounce_metal.wav  cast-body thud + metallic clank + short damped concrete ring
    frag_explode.wav          supersonic crack -> 40-65 Hz concussion -> blast roar -> shrapnel zips + debris rain
    molotov_shatter.wav       glass bottle smash + liquid splash + gasoline WHOOSH ignition bloom
    shock_detonate.wav        capacitor SNAP-CRACK + ozone thunderclap + descending EMP thump + Tesla whip
    shock_arc_loop.wav        seamless 60 Hz transformer buzz + plasma crackle + arc whips (2.20 s loop)
    zombie_electrocute.wav    HV sizzle + current crackles + choked guttural shudder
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
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  {name}.wav {len(data) / SR:.2f}s  {path.stat().st_size // 1024} KB")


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
    """Sine whose pitch decays exponentially from f0 to f1 (drum-like body thump)."""
    f = f1 + (f0 - f1) * np.exp(-t * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def delayed(x, sec, total):
    out = np.zeros(total)
    s = int(sec * SR)
    if s < total:
        n = min(len(x), total - s)
        out[s:s + n] = x[:n]
    return out


def comp(x, drive=1.6):
    return np.tanh(x * drive) / np.tanh(drive)


def env_ar(t, a, k):
    """Fast attack (seconds) then exponential decay rate k."""
    return np.minimum(1.0, t / max(a, 1e-5)) * np.exp(-np.maximum(t - a, 0.0) * k)


def modal(t, f0, ratios, decay, phase_rng=None):
    """Inharmonic struck-metal body: a sum of damped partials."""
    out = np.zeros(len(t))
    for i, (r, g) in enumerate(ratios):
        ph = phase_rng.uniform(0, 6.28) if phase_rng is not None else 0.0
        out += g * np.sin(2 * np.pi * f0 * r * t + ph) * np.exp(-t * decay * (0.7 + 0.3 * r))
    return out


def scatter_clicks(rng, total, times, ln_lo, ln_hi, amp_fn=None, wrap=False):
    """Tiny noise grains (electrical snaps, gravel ticks) placed at `times` seconds."""
    out = np.zeros(total)
    for tm in times:
        s = int(tm * SR)
        ln = int(SR * rng.uniform(ln_lo, ln_hi))
        if ln < 4:
            continue
        g = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25)) * rng.uniform(0.35, 1.0)
        if amp_fn is not None:
            g *= amp_fn(tm)
        if wrap:
            idx = (s + np.arange(ln)) % total
            np.add.at(out, idx, g)
        elif s + ln < total:
            out[s:s + ln] += g
    return out


def arc_whip(rng, total, tm, dur, amp, wrap=False):
    """A plasma arc whip: buzzy rising-then-falling saw burst with noisy edges (Tesla coil zap)."""
    ln = int(SR * dur)
    tl = np.arange(ln) / SR
    f = 320 + 1700 * np.sin(np.pi * tl / dur) ** 1.5 + rng.uniform(-60, 60)
    ph = np.cumsum(f) / SR
    saw = 2.0 * (ph - np.floor(ph + 0.5))
    buzz = saw * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 120 * tl)))
    nz = rng.standard_normal(ln)
    body = 0.55 * buzz + 0.75 * nz * (0.5 + 0.5 * np.abs(saw))
    body *= np.sin(np.pi * tl / dur) ** 0.6 * amp
    s = int(tm * SR)
    out = np.zeros(total)
    if wrap:
        np.add.at(out, (s + np.arange(ln)) % total, body)
    elif s < total:
        n = min(ln, total - s)
        out[s:s + n] = body[:n]
    return out


def zips(rng, total, count, t0, t1, amp):
    """Shrapnel flying past: short Doppler-falling whistles with a hissy edge."""
    out = np.zeros(total)
    for _ in range(count):
        tm = rng.uniform(t0, t1)
        ln = int(SR * rng.uniform(0.05, 0.14))
        s = int(tm * SR)
        if s + ln >= total:
            continue
        tl = np.arange(ln) / SR
        f0 = rng.uniform(2600, 5200)
        f = f0 * (1.0 - 0.45 * tl / tl[-1])
        tone = np.sin(2 * np.pi * np.cumsum(f) / SR)
        hiss = hp(rng.standard_normal(ln), 3500) * 0.6
        e = np.sin(np.pi * tl / tl[-1]) ** 2
        out[s:s + ln] += (tone * 0.5 + hiss) * e * rng.uniform(0.25, 1.0) * amp * np.exp(-(tm - t0) * 2.5)
    return out


def gravel(rng, total, count, t0, t1, amp):
    """Falling plaster / gravel: pitched little knocks + gritty grains, sparser over time."""
    out = np.zeros(total)
    times = np.sort(t0 + rng.exponential((t1 - t0) * 0.4, count))
    times = times[times < t1]
    for tm in times:
        s = int(tm * SR)
        ln = int(SR * rng.uniform(0.012, 0.05))
        if s + ln >= total:
            continue
        tl = np.arange(ln) / SR
        f0 = rng.uniform(700, 2600)
        knock = np.sin(2 * np.pi * f0 * tl) * np.exp(-tl * rng.uniform(120, 260))
        grit = rng.standard_normal(ln) * np.exp(-tl * 300)
        out[s:s + ln] += (knock * 0.6 + grit * 0.5) * rng.uniform(0.2, 1.0)
    return bp(out, 400, 7000) * amp


def circular_filter(x, fn):
    """Apply a causal filter as if the signal were periodic (for seamless loops)."""
    n = len(x)
    y = fn(np.concatenate([x, x, x]))
    return y[n:2 * n]


# --------------------------------------------------------------------------------------------------------------

def grenade_bounce_metal(rng):
    t = tt(0.32)
    N = len(t)
    n = rng.standard_normal(N)
    # Heavy body thud: the dense filled grenade hitting concrete
    thud = sweep(t, 210, 78, 55) * np.exp(-t * 34) * 1.0
    thud += lp(n, 380) * np.exp(-t * 60) * 0.9
    # Contact slap / grit
    slap = bp(n, 1200, 6500) * np.exp(-t * 180) * 0.75
    # Metallic body clank: inharmonic cast-iron / aluminium shell partials
    clank = modal(t, 1180, ((1.0, 1.0), (1.59, 0.7), (2.41, 0.5), (3.37, 0.32), (4.62, 0.2)), 34, rng) * 0.42
    clank += modal(t, 2310, ((1.0, 0.6), (1.83, 0.35)), 46, rng) * 0.24
    # Short damped concrete ring after the impact
    ring = bp(n, 260, 900) * np.exp(-t * 24) * 0.25
    # Tiny secondary rattle (spoon/lever shake) 30 ms later
    rattle = delayed(modal(tt(0.08), 3100, ((1.0, 1.0), (1.7, 0.5)), 90, rng) * 0.18, 0.031, N)
    x = thud + slap + clank + ring + rattle
    return fade(comp(x, 1.3), 0.0005, 0.04)


def frag_explode(rng):
    t = tt(1.85)
    N = len(t)
    n = rng.standard_normal(N)
    # 1) Razor-sharp supersonic crack: N-wave + broadband snap in the first ~6 ms
    crack = hp(n, 1800) * np.exp(-t * 520) * 2.2
    crack += np.where(t < 0.004, np.sin(np.pi * t / 0.004), 0.0) * 1.6 - np.where((t >= 0.004) & (t < 0.009), np.sin(np.pi * (t - 0.004) / 0.005), 0.0) * 1.2
    # 2) Chest-thumping 40-65 Hz sub-bass concussion
    sub = sweep(t, 92, 42, 7.5) * env_ar(t, 0.006, 5.2) * 1.9
    sub += np.sin(2 * np.pi * 58 * t) * env_ar(t, 0.01, 8.5) * 0.7
    # 3) Pressurized blast roar: low-mid filtered noise burst, slowly darkening
    roar = lp(n, 1400) * env_ar(t, 0.012, 3.6) * 1.15
    roar += bp(n, 120, 520) * env_ar(t, 0.02, 2.4) * 1.0
    roar = comp(roar, 2.2)
    # Rumbling environmental reflection tail (room / forest slapback)
    tail = lp(rng.standard_normal(N), 260) * env_ar(t, 0.09, 1.9) * 0.8
    tail += delayed(lp(rng.standard_normal(N), 900) * np.exp(-t * 6) * 0.35, 0.085, N)
    # 4) Shrapnel zips + falling gravel / plaster debris
    shrap = zips(rng, N, 16, 0.02, 0.55, 0.55)
    debris = gravel(rng, N, 140, 0.32, 1.80, 0.75)
    x = crack + sub + roar + tail + shrap + debris
    x = comp(x, 1.8)
    return fade(x, 0.0003, 0.22)


def molotov_shatter(rng):
    t = tt(1.15)
    N = len(t)
    n = rng.standard_normal(N)
    # Sharp crisp glass bottle smash: thick bottle body pop + bright fracture burst + tinkling shards
    pop = sweep(t, 520, 160, 70) * np.exp(-t * 60) * 0.8
    burst = hp(n, 2600) * np.exp(-t * 55) * 1.3
    shards = np.zeros(N)
    for _ in range(46):
        tm = 0.004 + rng.exponential(0.12)
        ln = int(SR * rng.uniform(0.03, 0.11))
        s = int(tm * SR)
        if s + ln >= N:
            continue
        tl = np.arange(ln) / SR
        f0 = rng.uniform(2600, 7800)
        ping = sum(g * np.sin(2 * np.pi * f0 * r * tl + rng.uniform(0, 6.28)) * np.exp(-tl * (60 + r * 30))
                   for r, g in ((1.0, 1.0), (2.76, 0.5), (5.4, 0.25)))
        shards[s:s + ln] += ping * rng.uniform(0.2, 1.0) * np.exp(-tm * 3.0)
    # Liquid splash: low-passed noisy slosh with bubbly modulation
    slosh = bp(n, 250, 2200) * env_ar(t - 0.02, 0.02, 9.0) * (t > 0.02) * 0.75
    slosh *= 0.7 + 0.3 * np.sin(2 * np.pi * 23 * t + 2 * np.sin(2 * np.pi * 7 * t))
    # Booming gasoline WHOOSH ignition bloom: swelling low roar starting ~70 ms in
    tw = np.maximum(t - 0.07, 0.0)
    bloom_env = (1.0 - np.exp(-tw * 14.0)) * np.exp(-tw * 2.4) * (t > 0.07)
    whoosh = lp(rng.standard_normal(N), 900) * bloom_env * 1.4
    whoosh += sweep(tw, 120, 55, 4.0) * bloom_env * 0.9
    whoosh += bp(rng.standard_normal(N), 900, 3800) * bloom_env * np.exp(-tw * 3.0) * 0.35
    # Fire catching: a few crackles over the bloom
    crk = scatter_clicks(rng, N, rng.uniform(0.15, 1.05, 40), 0.0008, 0.003, lambda tm: np.exp(-(tm - 0.15) * 1.6))
    crk = bp(crk, 1500, 7000) * 0.5
    x = pop + burst + shards * 0.5 + slosh + comp(whoosh, 1.6) + crk
    return fade(comp(x, 1.4), 0.0004, 0.12)


def shock_detonate(rng):
    t = tt(1.10)
    N = len(t)
    n = rng.standard_normal(N)
    # High-voltage capacitor discharge SNAP-CRACK (very bright, very fast)
    snap = hp(n, 3000) * np.exp(-t * 340) * 2.4
    snap += hp(n, 600) * np.exp(-t * 120) * 0.9
    # Ozone thunderclap: a mid-band ripping boom right after the snap
    clap = bp(n, 180, 2400) * env_ar(t - 0.004, 0.006, 11.0) * (t > 0.004) * 1.25
    clap = comp(clap, 2.0)
    # Descending EMP sub-bass thump
    emp = sweep(t, 160, 34, 6.0) * env_ar(t, 0.008, 4.2) * 1.4
    # Initial Tesla whips: 3 arc zaps cascading
    whips = arc_whip(rng, N, 0.012, 0.20, 0.9) + arc_whip(rng, N, 0.10, 0.16, 0.6) + arc_whip(rng, N, 0.23, 0.22, 0.45)
    # Ringing electrical crackle density fading out
    clicks = scatter_clicks(rng, N, np.sort(rng.exponential(0.25, 160)), 0.0004, 0.002, lambda tm: np.exp(-tm * 3.2))
    clicks = hp(clicks, 1800) * 0.8
    # Hum tail settling into the canister's transformer buzz
    hum_env = np.minimum(1.0, t / 0.2) * np.exp(-t * 1.4)
    hum = (np.sin(2 * np.pi * 60 * t) + 0.6 * np.sin(2 * np.pi * 120 * t) + 0.35 * np.sign(np.sin(2 * np.pi * 180 * t))) * hum_env * 0.22
    x = snap + clap + emp + whips + clicks + hum
    return fade(comp(x, 1.6), 0.0003, 0.14)


def shock_arc_loop(rng):
    dur = 2.20  # 60 Hz * 2.20 s = 132 whole cycles: every harmonic wraps seamlessly
    t = tt(dur)
    N = len(t)
    # 60 Hz transformer buzz with odd/even harmonics, slightly clipped (magnetostriction growl)
    hum = (np.sin(2 * np.pi * 60 * t) * 0.7 + np.sin(2 * np.pi * 120 * t) * 0.9 + np.sin(2 * np.pi * 180 * t) * 0.45
           + np.sin(2 * np.pi * 240 * t) * 0.28 + np.sin(2 * np.pi * 360 * t) * 0.16)
    hum = np.tanh(hum * 1.6) * 0.34
    # Periodic loudness wobble (integer cycles over the loop)
    wob = 1.0 + 0.18 * np.sin(2 * np.pi * (5.0 / dur) * t) + 0.08 * np.sin(2 * np.pi * (13.0 / dur) * t)
    hum *= wob
    # Crisp rapid crackling (circularly placed grains)
    times = np.sort(rng.uniform(0.0, dur, 520))
    clicks = scatter_clicks(rng, N, times, 0.0003, 0.0018, wrap=True)
    clicks = circular_filter(clicks, lambda v: hp(v, 1600)) * 0.55
    # Burst clusters (arc "chatter")
    for c in rng.uniform(0.0, dur, 9):
        tc = c + np.sort(rng.uniform(0.0, 0.07, 26))
        clicks += circular_filter(scatter_clicks(rng, N, tc % dur, 0.0003, 0.0012, wrap=True), lambda v: hp(v, 2200)) * 0.55
    # Plasma arc whips
    whips = np.zeros(N)
    for _ in range(7):
        whips += arc_whip(rng, N, rng.uniform(0.0, dur), rng.uniform(0.08, 0.20), rng.uniform(0.25, 0.6), wrap=True)
    whips = circular_filter(whips, lambda v: hp(v, 180))
    # Hissing ionization bed
    bed = circular_filter(rng.standard_normal(N), lambda v: bp(v, 3000, 11000)) * 0.06 * wob
    x = hum + clicks + whips * 0.7 + bed
    x = np.tanh(x * 1.3)
    return x  # no fade: seamless loop


def zombie_electrocute(rng):
    t = tt(0.95)
    N = len(t)
    n = rng.standard_normal(N)
    env = np.minimum(1.0, t / 0.015) * (1.0 - smooth(t, 0.65, 0.95))
    # High-voltage sizzle: hissing noise gated by a 60 Hz-ish current chopper
    chop = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 61 * t + 1.6 * np.sin(2 * np.pi * 9 * t)))
    sizzle = bp(n, 2200, 10000) * chop * env * 0.55
    # Crisp rapid current crackles
    clicks = scatter_clicks(rng, N, np.sort(rng.uniform(0.0, 0.9, 260)), 0.0003, 0.0016, lambda tm: 1.0 - 0.6 * tm)
    clicks = hp(clicks, 1500) * 0.9
    zap = arc_whip(rng, N, 0.0, 0.18, 0.8) + arc_whip(rng, N, 0.42, 0.14, 0.45)
    # Subtle choked guttural shudder: a jittery low vocal-fold buzz through a throat formant
    f0 = 92 + 14 * np.sin(2 * np.pi * 17 * t) + rng.standard_normal(N).cumsum() * 0.002
    ph = np.cumsum(f0) / SR
    glot = np.maximum(0.0, np.sin(2 * np.pi * ph)) ** 3
    trem = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 13 * t))  # body seizing in the current
    voice = bp(glot, 180, 900) * 1.8 + bp(glot, 1100, 2400) * 0.5
    voice *= trem * np.minimum(1.0, np.maximum(t - 0.06, 0.0) / 0.1) * (1.0 - smooth(t, 0.55, 0.92)) * 0.55
    voice += bp(n, 300, 1400) * trem * env * 0.08  # breathy rasp
    x = sizzle + clicks + zap + voice
    return fade(comp(x, 1.5), 0.0005, 0.06)


def smooth(t, a, b):
    u = np.clip((t - a) / (b - a), 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    print("Generating grenade / shock SFX ->", OUT)
    save("grenade_bounce_metal", grenade_bounce_metal(np.random.default_rng(6701)), peak=0.88)
    save("frag_explode", frag_explode(np.random.default_rng(6702)), peak=0.95)
    save("molotov_shatter", molotov_shatter(np.random.default_rng(6703)), peak=0.92)
    save("shock_detonate", shock_detonate(np.random.default_rng(6704)), peak=0.93)
    save("shock_arc_loop", shock_arc_loop(np.random.default_rng(6705)), peak=0.80)
    save("zombie_electrocute", zombie_electrocute(np.random.default_rng(6706)), peak=0.88)


if __name__ == "__main__":
    main()
