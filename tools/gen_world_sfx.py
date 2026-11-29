#!/usr/bin/env python3
"""Synthesize the world / atmosphere Foley set: destructible props, generator surge, boss sting and evac chopper.

Every sound is layered (transient, body, texture, tail) in the same style as tools/gen_melee_foley.py.
Output: 44.1 kHz 16-bit mono WAV in assets/audio/.

    python tools/gen_world_sfx.py

    glass_shatter.wav   crystalline burst + bulb pop + tinkling shard rain
    wood_splinter.wav   dry timber crack + fibrous splintering + tumbling planks
    power_surge.wav     industrial breaker CLUNK + relay chatter + rising transformer hum
    boss_horn.wav       deep brass / sub-bass horror sting (Warden Juggernaut arrival)
    evac_chopper.wav    seamless loop of a distant twin-blade rotor thump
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
    print(f"  {name}.wav {len(data) / SR:.2f}s  {(OUT / f'{name}.wav').stat().st_size // 1024} KB")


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


def comp(x, drive=1.6):
    return np.tanh(x * drive) / np.tanh(drive)


def tinkle(rng, total, count, t0, t1, f_lo, f_hi, decay_lo, decay_hi, amp=1.0):
    """Shard rain: many tiny inharmonic glass pings scattered in time, each a few damped high partials."""
    out = np.zeros(total)
    times = np.sort(t0 + rng.exponential((t1 - t0) * 0.35, count))
    times = times[times < t1]
    for tm in times:
        s = int(tm * SR)
        ln = int(SR * rng.uniform(0.03, 0.12))
        if s + ln >= total:
            continue
        tl = np.arange(ln) / SR
        f0 = rng.uniform(f_lo, f_hi)
        k = rng.uniform(decay_lo, decay_hi)
        ping = np.zeros(ln)
        for ratio, g in ((1.0, 1.0), (2.76, 0.55), (5.40, 0.32), (8.93, 0.18)):
            ping += g * np.sin(2 * np.pi * f0 * ratio * tl + rng.uniform(0, 6.28)) * np.exp(-tl * k * (0.8 + ratio * 0.25))
        ping *= rng.uniform(0.25, 1.0) * np.exp(-(tm - t0) * 2.2)
        out[s:s + ln] += ping
    return out * amp


def crackle(rng, t, rate, decay, lo, hi, amp=1.0):
    """Granular fracture texture: a burst of tiny filtered clicks whose density decays over time."""
    n = len(t)
    out = np.zeros(n)
    count = int(rate * t[-1]) + 1
    times = np.sort(rng.exponential(1.0 / decay, count))
    times = times[times < t[-1] * 0.9]
    for tm in times:
        s = int(tm * SR)
        ln = int(SR * rng.uniform(0.0006, 0.0028))
        if s + ln >= n:
            continue
        g = rng.standard_normal(ln) * np.hanning(ln) * rng.uniform(0.4, 1.0) * np.exp(-tm * decay * 0.5)
        out[s:s + ln] += g
    return bp(out, lo, hi) * amp


def knock(rng, total, tm, f0, amp, k=38.0):
    """A hollow wooden board landing on a floor: pitched body + filtered noise slap."""
    ln = int(SR * 0.22)
    tl = np.arange(ln) / SR
    body = sweep(tl, f0 * 1.6, f0, 30.0) * np.exp(-tl * k)
    slap = bp(rng.standard_normal(ln), 600, 3200) * np.exp(-tl * 90.0) * 0.6
    return delayed((body + slap) * amp, tm, total)


def glass_shatter(rng):
    t = tt(1.45)
    N = len(t)
    n = rng.standard_normal(N)
    # Bulb pop: a tight low-mid "thup" from the vacuum/inner pressure releasing
    pop = sweep(t, 420, 120, 60) * np.exp(-t * 55) * 0.85
    pop_click = hp(n, 3000) * np.exp(-t * 900) * 1.2
    # Primary fracture: a wide bright noise burst with a fast crystalline resonance
    burst = hp(n, 2400) * np.exp(-t * 34) * 1.05
    ring = bp(rng.standard_normal(N), 3800, 9500) * np.exp(-t * 14) * 0.55
    # Shard rain: two populations (big pieces lower and earlier, small grains higher and later)
    big = tinkle(rng, N, 70, 0.02, 0.55, 2200, 4800, 22, 48, 0.55)
    small = tinkle(rng, N, 150, 0.06, 1.20, 4200, 9800, 30, 70, 0.42)
    grit = crackle(rng, t, 2600, 6.5, 3000, 12000, 0.35)
    mix = pop + pop_click + burst + ring + big + small + grit
    save("glass_shatter", fade(comp(mix, 1.5), 0.0006, 0.12))


def wood_splinter(rng):
    t = tt(1.6)
    N = len(t)
    n = rng.standard_normal(N)
    # Dry crack: two snapping transients a few ms apart plus the low "thock" of the board giving way
    crack = hp(n, 1300) * np.exp(-t * 160) * 1.3
    crack2 = delayed(hp(rng.standard_normal(N), 1800) * np.exp(-t * 210) * 0.95, 0.014, N)
    thock = sweep(t, 260, 85, 26) * np.exp(-t * 16) * 0.95
    # Fibres tearing: dense granular crackle in the 700 Hz - 6 kHz band
    fibre = crackle(rng, t, 1400, 9.0, 700, 6200, 0.85)
    groan = bp(rng.standard_normal(N), 180, 650) * np.exp(-t * 7.5) * 0.30
    # Tumbling planks: hollow knocks bouncing on the floor with shrinking gaps
    tumble = np.zeros(N)
    tm = 0.18
    for i in range(9):
        tumble += knock(rng, N, tm, rng.uniform(140, 320), rng.uniform(0.35, 0.8) * (0.86 ** i))
        tm += rng.uniform(0.05, 0.16) * (0.93 ** i)
    mix = crack + crack2 + thock + fibre + groan + tumble * 0.75
    save("wood_splinter", fade(comp(mix, 1.6), 0.0006, 0.15))


def power_surge(rng):
    dur = 3.4
    t = tt(dur)
    N = len(t)
    # Breaker CLUNK: heavy steel bar slamming home - metallic transient + low thud + short resonant ring
    clunk_t = 0.05
    n = rng.standard_normal(N)
    tc = np.clip(t - clunk_t, 0, None)
    gate = (t >= clunk_t).astype(float)
    clunk = (hp(n, 1800) * np.exp(-tc * 120) * 1.1 + sweep(tc, 150, 48, 18) * np.exp(-tc * 9) * 1.3) * gate
    ring = np.zeros(N)
    for f, g in ((612.0, 0.30), (1377.0, 0.18), (2240.0, 0.10)):
        ring += np.sin(2 * np.pi * f * tc) * np.exp(-tc * 9.0) * g
    ring *= gate
    # Relay chatter: a burst of small contactor clicks right after the clunk
    chatter = np.zeros(N)
    for _ in range(14):
        s = clunk_t + 0.08 + rng.uniform(0.0, 0.45)
        ln = int(SR * 0.006)
        idx = int(s * SR)
        if idx + ln < N:
            chatter[idx:idx + ln] += hp(rng.standard_normal(ln), 2500) * np.hanning(ln) * rng.uniform(0.2, 0.6)
    # Electrical arc crackle as the bus energises
    arc = crackle(rng, t, 3200, 4.0, 2000, 11000, 0.30) * np.exp(-np.clip(t - 0.1, 0, None) * 1.8)
    # Transformer hum: 50 Hz family rising in level and pitch-settling, with magnetostrictive 100/150/300 Hz
    rise = np.clip((t - 0.15) / 1.6, 0, 1) ** 1.4
    settle = 1.0 + 0.06 * np.exp(-np.clip(t - 0.15, 0, None) * 1.2)
    phase = 2 * np.pi * np.cumsum(50.0 * settle) / SR
    hum = (0.55 * np.sin(phase * 2) + 0.35 * np.sin(phase * 3) + 0.22 * np.sin(phase * 6) + 0.10 * np.sin(phase * 8))
    hum = comp(hum * 1.4, 1.3) * rise * 0.7
    buzz = bp(rng.standard_normal(N), 95, 420) * rise * 0.12
    tail = np.ones(N)
    tail[-int(SR * 0.9):] = np.linspace(1, 0, int(SR * 0.9)) ** 1.5
    mix = clunk + ring + chatter + arc + (hum + buzz) * tail
    save("power_surge", fade(comp(mix, 1.3), 0.0005, 0.05))


def boss_horn(rng):
    dur = 5.2
    t = tt(dur)
    N = len(t)
    # Massive brass cluster: detuned sawtooth-rich voices a semitone apart, slow attack, swelling brightness
    env = np.clip(t / 0.55, 0, 1) ** 1.6 * np.exp(-np.clip(t - 2.2, 0, None) * 0.9)
    voices = np.zeros(N)
    for f, g in ((43.65, 1.0), (46.25, 0.75), (65.41, 0.6), (87.31, 0.45), (92.5, 0.32)):
        for det in (-0.35, 0.0, 0.4):
            ff = f * (1.0 + det * 0.004) * (1.0 - 0.012 * np.exp(-t * 3.0))
            ph = 2 * np.pi * np.cumsum(ff) / SR
            saw = np.zeros(N)
            for k in range(1, 14):
                saw += np.sin(ph * k) / k
            voices += saw * g / 3.0
    bright = 300 + 2600 * np.clip(t / 1.2, 0, 1) ** 1.2 * np.exp(-np.clip(t - 1.5, 0, None) * 0.6)
    # Time-varying low-pass approximation: blend two fixed filters by the brightness curve
    dark = lp(voices, 320, 2)
    open_ = lp(voices, 2400, 2)
    w = np.clip((bright - 300) / 2600, 0, 1)
    brass = (dark * (1 - w) + open_ * w) * env
    brass = comp(brass * 1.8, 1.4)
    # Sub-bass drop and impact boom under the attack
    sub = sweep(t, 70, 27, 1.4) * np.clip(t / 0.08, 0, 1) * np.exp(-t * 0.75) * 1.25
    boom = sweep(t, 110, 32, 9.0) * np.exp(-t * 3.5) * 0.9
    # Metallic scrape/screech layer for horror: bandpassed noise with slow wobble
    wob = 0.6 + 0.4 * np.sin(2 * np.pi * 0.9 * t)
    screech = bp(rng.standard_normal(N), 900, 2600) * wob * env * 0.12
    # Distant reverb-like tail: feedback comb on the whole mix
    mix = brass * 0.9 + sub + boom + screech
    out = mix.copy()
    for d, g in ((0.071, 0.42), (0.113, 0.33), (0.167, 0.26), (0.239, 0.2)):
        out += delayed(lp(mix, 1800, 2) * g, d, N)
    save("boss_horn", fade(comp(out, 1.25), 0.002, 0.6))


def evac_chopper(rng):
    # Seamless loop: everything periodic in the loop length, noise is circularly windowed.
    blade_rate = 5.0           # two-blade main rotor ~ 300 rpm -> 10 thumps/s; distant reads as ~5 Hz "whup"
    loop_s = 4.0               # 20 whole blade periods
    t = tt(loop_s)
    N = len(t)
    thump = np.zeros(N)
    period = 1.0 / blade_rate
    for i in range(int(loop_s * blade_rate)):
        tm = i * period
        ln = int(SR * 0.16)
        tl = np.arange(ln) / SR
        # Blade-vortex slap: low pitched body + broadband air slap, slightly varied per blade
        g = 0.9 if i % 2 == 0 else 0.78
        body = sweep(tl, 120, 55, 22) * np.exp(-tl * 26) * g
        slap = bp(rng.standard_normal(ln), 180, 900) * np.exp(-tl * 40) * 0.55 * g
        seg = body + slap
        s = int(tm * SR)
        end = s + ln
        if end <= N:
            thump[s:end] += seg
        else:
            k = N - s
            thump[s:] += seg[:k]
            thump[:end - N] += seg[k:]
    # Turbine whine + tail rotor buzz (integer cycles per loop so it wraps cleanly)
    whine = 0.05 * np.sin(2 * np.pi * 1350.0 * t) * (1.0 + 0.2 * np.sin(2 * np.pi * t / loop_s))
    tail_rotor = np.zeros(N)
    for k in range(1, 12, 2):  # band-limited square: odd harmonics of a 26 Hz tail rotor buzz
        tail_rotor += np.sin(2 * np.pi * 26.0 * k * t) / k
    tail_rotor *= 0.035
    # Wind/air wash: circular noise (filter a 3x tiled buffer and keep the middle so the ends match)
    raw = rng.standard_normal(N)
    tiled = np.concatenate([raw, raw, raw])
    wash = bp(tiled, 90, 1400, 2)[N:2 * N] * 0.22
    # Distance: roll off highs, gentle slow amplitude swirl (one full cycle per loop)
    swirl = 0.85 + 0.15 * np.sin(2 * np.pi * t / loop_s)
    mix = (thump + whine + tail_rotor + wash) * swirl
    tiled_mix = np.concatenate([mix, mix, mix])
    mix = lp(tiled_mix, 2600, 2)[N:2 * N]
    mix = comp(mix * 1.2, 1.2)
    # No fades: the loop must be continuous at the seam.
    save("evac_chopper", mix, peak=0.85)


def main():
    rng = np.random.default_rng(5150)
    OUT.mkdir(parents=True, exist_ok=True)
    glass_shatter(rng)
    wood_splinter(rng)
    power_surge(rng)
    boss_horn(rng)
    evac_chopper(rng)


if __name__ == "__main__":
    main()
