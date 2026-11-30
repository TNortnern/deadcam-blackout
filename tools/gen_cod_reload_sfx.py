#!/usr/bin/env python3
"""Synthesize the weapon-specific reload Foley used by the MW-grade reload choreography (scripts/player_bodycam.gd).

Every sound is built from layered physical parts (contact transient, mechanism body, metal modes, spring/rattle
texture, room tail) in the style of tools/gen_grenade_sfx.py. Output: 44.1 kHz 16-bit PCM mono WAV in assets/audio/
(each well under 1 MB). Deterministic (fixed seed), so re-running reproduces the committed files.

    python tools/gen_cod_reload_sfx.py

    reload_cloth.wav           tactical vest pouch: nylon rustle + velcro rip + mag grab
    reload_hk_slap.wav         hollow gloved palm slap + MP5 roller-delayed bolt slam home
    reload_ak_bolt.wav         stamped-steel AK carrier ripped back (spring drag) + harsh CLACK-CLACK return
    reload_ar_catch.wav        palm tap on the aluminium bolt-catch paddle + buffer-spring zip + bolt slam
    reload_lmg_cover_open.wav  M249 latch snap + spring-loaded top cover flipping open against its stop
    reload_lmg_cover_slam.wav  heavy top cover smashed down + resonant receiver thud
    reload_lmg_belt.wav        brass-linked belt rattle + pat onto the steel feed tray
    reload_revolver_open.wav   cylinder-latch click + crane swing-out + brass rattle in the chambers
    reload_revolver_snap.wav   weighty wrist-flick cylinder snap shut + lock click + ratchet spin
    reload_db_open.wav         break-action lever click + hinge drop + hollow twin-hull extraction pop
    reload_db_shut.wav         heavy steel-on-steel double-barrel breech snap shut
    reload_bolt_open.wav       Mauser/Springfield 90-degree bolt lift (cam click) + rearward steel slide
    reload_bolt_close.wav      bolt thrown forward + 90-degree lock-down clack
    reload_rpg_lock.wav        hollow tube rocket slide + quarter-turn locating-lug clunk
"""
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 44100
RNG = np.random.default_rng(1911)


class Sig(np.ndarray):
    """1-D signal whose +, - and * zero-pad the shorter operand, so layers of different lengths mix directly."""

    def __array_ufunc__(self, ufunc, method, *inputs, **kw):
        args = [np.asarray(i) if isinstance(i, Sig) else i for i in inputs]
        if "out" in kw:
            kw["out"] = tuple(np.asarray(o) if isinstance(o, Sig) else o for o in kw["out"])
        if method == "__call__" and ufunc in (np.add, np.subtract, np.multiply) and len(args) == 2 and "out" not in kw:
            a, b = args
            if isinstance(a, np.ndarray) and isinstance(b, np.ndarray) and a.ndim == 1 and b.ndim == 1 and len(a) != len(b):
                m = max(len(a), len(b))
                a = np.pad(a, (0, m - len(a)))
                b = np.pad(b, (0, m - len(b)))
                args = [a, b]
        r = getattr(ufunc, method)(*args, **kw)
        return r.view(Sig) if isinstance(r, np.ndarray) and r.ndim == 1 else r


def save(name, data, peak=0.92):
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


def n(dur):
    return int(SR * dur)


def tt(dur):
    return (np.arange(n(dur)) / SR).view(Sig)


def noise(dur):
    return RNG.standard_normal(n(dur)).view(Sig)


def lp(x, hz, order=3):
    b, a = butter(order, min(hz / (SR * 0.5), 0.99), btype="low")
    return np.asarray(lfilter(b, a, np.asarray(x))).view(Sig)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR * 0.5), btype="high")
    return np.asarray(lfilter(b, a, np.asarray(x))).view(Sig)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR * 0.5), min(hi / (SR * 0.5), 0.99)], btype="band")
    return np.asarray(lfilter(b, a, np.asarray(x))).view(Sig)


def env_exp(dur, k, attack=0.0008):
    t = tt(dur)
    e = np.exp(-t * k)
    na = max(1, n(attack))
    e[:na] *= np.linspace(0.0, 1.0, na)
    return e


def place(total, x, at, gain=1.0):
    """Mix x into a buffer of `total` seconds starting at `at` seconds."""
    out = np.zeros(n(total))
    s = n(at)
    if s >= len(out):
        return out
    e = min(len(out), s + len(x))
    out[s:e] += x[: e - s] * gain
    return out


def modes(dur, freqs, decays, amps, detune=0.0):
    """Struck-metal body: sum of exponentially decaying inharmonic partials."""
    t = tt(dur)
    y = np.zeros_like(t)
    for f, d, a in zip(freqs, decays, amps):
        f2 = f * (1.0 + detune * RNG.uniform(-1, 1))
        y = y + a * np.sin(2 * np.pi * f2 * t + RNG.uniform(0, 6.28)) * np.exp(-t * d)
    return y


def click(dur=0.012, hz=4500, k=520.0, lo=1500):
    """Hard steel contact: band-limited noise burst with a very fast decay."""
    return hp(lp(noise(dur), hz * 2.2), lo) * env_exp(dur, k, 0.0002)


def thud(dur, f0, f1, k, body_k):
    """Low body thump with a pitch drop (hand/stock/chassis mass)."""
    t = tt(dur)
    f = f1 + (f0 - f1) * np.exp(-t * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * body_k)


def slide(dur, lo, hi, grit=0.6):
    """Steel-on-steel friction slide: filtered noise with a scraping AM grain."""
    t = tt(dur)
    x = bp(noise(dur), lo, hi)
    grain = 1.0 + grit * np.sin(2 * np.pi * (180 + 90 * t / max(dur, 1e-3)) * t) * RNG.uniform(0.6, 1.0)
    shape = np.sin(np.clip(t / dur, 0, 1) * np.pi) ** 0.6
    return x * grain * shape


def spring(dur, f0, f1):
    """Coil spring zing: descending resonant chirp with buzz."""
    t = tt(dur)
    f = f0 + (f1 - f0) * (t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + 0.35 * np.sign(np.sin(ph * 2.01))) * np.exp(-t * 9.0) * 0.5


def room(x, mix=0.16, ms=(11, 23, 37, 53), damp=3200):
    """Tiny early-reflection room so dry Foley sits in the space."""
    y = x.copy()
    for i, d in enumerate(ms):
        s = int(SR * d / 1000)
        if s < len(x):
            y[s:] += lp(x[:-s], damp) * mix * (0.72 ** i)
    return y


def cloth(dur, k=18.0):
    t = tt(dur)
    x = bp(noise(dur), 700, 6000) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 23 * t)))
    return x * np.exp(-t * k) * np.sin(np.clip(t / 0.02, 0, 1) * np.pi * 0.5)


# --------------------------------------------------------------------------------------------------------------------
def reload_cloth():
    T = 0.62
    y = place(T, cloth(0.40, 7.0), 0.0, 0.55)
    # velcro flap rip: dense crackle train
    rip = np.zeros(n(0.11))
    for i in range(46):
        s = int(RNG.uniform(0, len(rip) - 200))
        rip[s:s + 160] += hp(noise(160 / SR), 2500) * np.exp(-np.arange(160) / 25.0) * RNG.uniform(0.3, 1.0)
    y = y + place(T, rip * np.linspace(1.0, 0.4, len(rip)), 0.05, 0.85)
    # polymer mag scraping out of the pouch + grab knock
    y = y + place(T, slide(0.16, 900, 4200, 0.3), 0.18, 0.35)
    y = y + place(T, thud(0.08, 320, 140, 40, 55) + 0.3 * click(0.01, 3000, 700, 900), 0.33, 0.55)
    return room(y, 0.10)


def reload_hk_slap():
    T = 0.62
    # hollow gloved palm slap (cupped hand on steel): broadband snap + air pocket "pok"
    slap = hp(noise(0.03), 600) * env_exp(0.03, 210, 0.0003) + 0.8 * thud(0.06, 520, 230, 60, 70)
    y = place(T, slap, 0.0, 1.0)
    # handle knocked out of the notch: short steel tick
    y = y + place(T, click(0.010, 5200, 600), 0.012, 0.6)
    # roller-delayed bolt flies forward: quick slide then heavy slam with receiver ring
    y = y + place(T, slide(0.032, 1400, 7000, 0.4), 0.020, 0.5)
    slam = click(0.016, 3800, 380, 700) * 1.3 + 0.9 * thud(0.10, 260, 95, 45, 32)
    slam = slam + modes(0.36, [1180, 1730, 2390, 3420, 4980], [16, 22, 30, 42, 60], [0.30, 0.24, 0.16, 0.10, 0.07], 0.01)
    y = y + place(T, slam, 0.054, 1.0)
    return room(y, 0.18)


def reload_ak_bolt():
    T = 0.66
    # handle grabbed, carrier ripped back against the recoil spring: gritty stamped-steel drag rising in pitch
    t = tt(0.13)
    drag = slide(0.13, 700, 5200, 0.9) * (0.6 + 0.6 * t / 0.13)
    y = place(T, click(0.010, 3600, 600, 900) * 0.7, 0.0)
    y = y + place(T, drag, 0.008, 0.75)
    y = y + place(T, spring(0.13, 900, 1500) * 0.25, 0.010)
    # carrier hits the rear trunnion: CLACK #1
    c1 = click(0.018, 3200, 300, 500) * 1.2 + thud(0.08, 300, 120, 50, 40) * 0.6
    c1 = c1 + modes(0.22, [890, 1460, 2210, 3170], [22, 30, 40, 55], [0.30, 0.22, 0.15, 0.09], 0.02)
    y = y + place(T, c1, 0.135, 1.0)
    # released: slams forward and locks: CLACK #2 (heavier, rattly stamped receiver)
    y = y + place(T, slide(0.035, 1000, 6000, 0.7), 0.23, 0.5)
    c2 = click(0.020, 3000, 260, 450) * 1.4 + thud(0.12, 240, 85, 40, 28) * 0.9
    c2 = c2 + modes(0.38, [760, 1290, 1980, 2870, 4100], [14, 20, 28, 40, 52], [0.32, 0.26, 0.18, 0.12, 0.07], 0.02)
    rattle = np.zeros(n(0.12))
    for i in range(7):
        s = int(i * 0.016 * SR + RNG.uniform(0, 80))
        cl = click(0.006, 4200, 900, 1500) * (0.6 ** i)
        rattle[s:s + len(cl)] += cl[: len(rattle) - s]
    y = y + place(T, c2, 0.262, 1.1)
    y = y + place(T, rattle, 0.275, 0.35)
    return room(y, 0.18)


def reload_ar_catch():
    T = 0.55
    # palm heel taps the aluminium paddle: dull flesh-on-alloy tick
    tap = thud(0.04, 600, 300, 70, 90) * 0.7 + click(0.008, 4800, 800, 1800) * 0.5
    y = place(T, tap, 0.0)
    # catch releases: buffer spring zip as the carrier races forward
    y = y + place(T, spring(0.05, 2600, 1500) * 0.5 + slide(0.05, 2000, 8000, 0.3) * 0.5, 0.012)
    # bolt slams into battery: crisp aluminium-receiver ring (brighter and lighter than the AK)
    slam = click(0.014, 5200, 420, 900) * 1.3 + thud(0.09, 330, 120, 55, 40) * 0.6
    slam = slam + modes(0.30, [1520, 2310, 3260, 4580, 6120], [20, 28, 38, 50, 66], [0.28, 0.22, 0.15, 0.10, 0.06], 0.01)
    y = y + place(T, slam, 0.060, 1.0)
    return room(y, 0.15)


def reload_lmg_cover_open():
    T = 0.62
    # latch pressed and snapped
    y = place(T, click(0.014, 3600, 420, 700) * 1.1 + thud(0.05, 380, 180, 60, 70) * 0.4, 0.0)
    # spring-loaded cover flips up through its arc
    y = y + place(T, slide(0.07, 600, 3200, 0.4) * 0.5 + spring(0.09, 700, 1100) * 0.35, 0.012)
    # hits its open stop and bounces: heavy hinge clank + small rebound tick
    stop = click(0.018, 2800, 330, 500) + thud(0.10, 240, 110, 45, 36) * 0.8
    stop = stop + modes(0.34, [620, 1040, 1630, 2480], [14, 20, 30, 44], [0.32, 0.25, 0.16, 0.10], 0.02)
    y = y + place(T, stop, 0.085, 1.0)
    y = y + place(T, click(0.008, 3400, 700, 900) * 0.35, 0.148)
    return room(y, 0.2)


def reload_lmg_cover_slam():
    T = 0.85
    # heavy steel cover smashed down onto the receiver: big transient + resonant chassis thud + rattling optic mount
    hit = click(0.024, 2600, 220, 300) * 1.4 + thud(0.22, 160, 58, 22, 14) * 1.3
    hit = hit + modes(0.70, [410, 690, 1080, 1610, 2390, 3500], [7, 10, 15, 22, 32, 44], [0.36, 0.30, 0.22, 0.16, 0.10, 0.06], 0.02)
    y = place(T, hit, 0.0)
    rattle = np.zeros(n(0.16))
    for i in range(9):
        s = int(i * 0.017 * SR + RNG.uniform(0, 100))
        cl = click(0.006, 3800, 800, 1200) * (0.68 ** i)
        rattle[s:s + len(cl)] += cl[: len(rattle) - s]
    y = y + place(T, rattle, 0.02, 0.45)
    # latch catches a beat after the slam
    y = y + place(T, click(0.010, 4400, 600, 1200) * 0.6, 0.045)
    return room(y, 0.26, (13, 29, 47, 71), 2600)


def reload_lmg_belt():
    T = 0.62
    y = np.zeros(n(T))
    # dozens of brass links/cartridges jingling as the belt is lifted and swept across
    for i in range(70):
        at = RNG.uniform(0.0, 0.34) ** 1.3 * 1.2
        f = RNG.uniform(2600, 6800)
        ping = modes(0.08, [f, f * 1.47, f * 2.13], [70, 90, 120], [0.5, 0.3, 0.2]) * RNG.uniform(0.15, 0.6)
        y = y + place(T, ping + click(0.004, 6000, 1400, 2500) * 0.4, at)
    # belt laid and patted flat onto the steel tray: two dull pats with a tray clank
    for at, g in ((0.40, 1.0), (0.50, 0.8)):
        pat = thud(0.06, 360, 170, 60, 70) * 0.8 + cloth(0.05, 60) * 0.3 + click(0.008, 3000, 700, 800) * 0.5
        y = y + place(T, pat, at, g)
    y = y + place(T, modes(0.18, [980, 1620, 2450], [26, 36, 52], [0.25, 0.18, 0.1]), 0.40, 0.6)
    return room(y, 0.14)


def reload_revolver_open():
    T = 0.58
    # thumb-latch click
    y = place(T, click(0.008, 5200, 800, 2000) * 0.7, 0.0)
    # crane swings out on its yoke and hits the stop
    y = y + place(T, slide(0.05, 1200, 5200, 0.2) * 0.4, 0.02)
    stop = click(0.012, 4200, 500, 900) + thud(0.06, 420, 200, 60, 60) * 0.45
    stop = stop + modes(0.22, [1850, 2720, 3990], [24, 34, 46], [0.24, 0.18, 0.1])
    y = y + place(T, stop, 0.07, 1.0)
    # loose brass shivering in the open chambers
    for i in range(14):
        f = RNG.uniform(3800, 7600)
        y = y + place(T, modes(0.06, [f, f * 1.52], [90, 120], [0.5, 0.3]) * RNG.uniform(0.1, 0.35), 0.08 + RNG.uniform(0, 0.22))
    return room(y, 0.14)


def reload_revolver_snap():
    T = 0.58
    # flicked shut: cylinder ratchet spin + crane slamming home + latch locking
    t = tt(0.06)
    ratchet = np.zeros(n(0.06))
    for i in range(6):
        s = int(i * 0.009 * SR)
        cl = click(0.004, 6200, 1200, 2600) * (0.8 ** i)
        ratchet[s:s + len(cl)] += cl[: len(ratchet) - s]
    y = place(T, ratchet * 0.5, 0.0)
    slam = click(0.016, 4200, 380, 800) * 1.3 + thud(0.10, 340, 130, 50, 40) * 0.7
    slam = slam + modes(0.34, [1640, 2480, 3560, 5020], [18, 26, 36, 50], [0.30, 0.22, 0.14, 0.08], 0.01)
    y = y + place(T, slam, 0.035, 1.0)
    y = y + place(T, click(0.008, 5600, 800, 2200) * 0.55, 0.060)
    return room(y, 0.16)


def reload_db_open():
    T = 0.66
    # top lever thumbed across
    y = place(T, click(0.012, 3800, 500, 900) * 0.8 + slide(0.04, 900, 3600, 0.3) * 0.3, 0.0)
    # barrels drop on the hinge pin to their stop
    drop = click(0.016, 2800, 330, 500) + thud(0.12, 220, 95, 40, 30) * 0.8
    drop = drop + modes(0.30, [540, 910, 1460, 2210], [14, 20, 30, 44], [0.3, 0.24, 0.15, 0.09], 0.02)
    y = y + place(T, drop, 0.05, 1.0)
    # extractors kick both hulls out: two hollow plastic/brass pops
    for at in (0.075, 0.088):
        pop = bp(noise(0.03), 500, 2600) * env_exp(0.03, 150) + thud(0.05, 700, 360, 60, 80) * 0.5
        y = y + place(T, pop, at, 0.7)
    return room(y, 0.18)


def reload_db_shut():
    T = 0.62
    # barrels whipped up: short whoosh, then a heavy steel-on-steel lock-up + top lever snapping back
    y = place(T, bp(noise(0.06), 300, 1600) * np.sin(np.linspace(0, np.pi, n(0.06))) * 0.25, 0.0)
    lock = click(0.020, 3000, 300, 500) * 1.3 + thud(0.14, 260, 90, 36, 28) * 1.0
    lock = lock + modes(0.44, [480, 820, 1290, 1980, 2900], [10, 15, 22, 32, 46], [0.34, 0.27, 0.18, 0.12, 0.07], 0.02)
    y = y + place(T, lock, 0.055, 1.0)
    y = y + place(T, click(0.010, 4200, 600, 1200) * 0.6, 0.075)
    return room(y, 0.2)


def reload_bolt_open():
    T = 0.50
    # handle lifted 90 degrees: cocking cam click + firing-pin spring compressing
    y = place(T, click(0.012, 4000, 500, 900) * 0.9 + spring(0.04, 1800, 1300) * 0.2, 0.0)
    y = y + place(T, thud(0.05, 420, 220, 60, 70) * 0.35, 0.0)
    # bolt drawn rearward: long steel slide ending on the bolt stop
    y = y + place(T, slide(0.11, 900, 5600, 0.5) * 0.65, 0.05)
    stop = click(0.014, 3600, 400, 700) + modes(0.22, [1320, 2080, 3050], [22, 32, 46], [0.25, 0.18, 0.1])
    y = y + place(T, stop, 0.16, 0.9)
    return room(y, 0.15)


def reload_bolt_close():
    T = 0.52
    # bolt thrown forward: quick slide, round chambers, then the 90-degree lock-down clack
    y = place(T, slide(0.07, 1100, 6200, 0.5) * 0.6, 0.0)
    y = y + place(T, click(0.012, 3600, 450, 800) * 0.8 + thud(0.06, 360, 170, 55, 55) * 0.4, 0.07)
    lock = click(0.018, 3200, 330, 600) * 1.3 + thud(0.10, 290, 110, 48, 38) * 0.7
    lock = lock + modes(0.30, [1020, 1640, 2480, 3600], [18, 26, 36, 50], [0.30, 0.22, 0.14, 0.08], 0.02)
    y = y + place(T, lock, 0.115, 1.0)
    return room(y, 0.16)


def reload_rpg_lock():
    T = 0.85
    # warhead body slid down the bore: hollow tube resonance excited by friction
    t = tt(0.20)
    sl = slide(0.20, 300, 2400, 0.5) * 0.5
    tube = modes(0.20, [310, 620, 935, 1240], [8, 10, 14, 18], [0.3, 0.2, 0.12, 0.08]) * bp(noise(0.20), 200, 1500) * 2.0
    y = place(T, sl + tube * 0.3, 0.0)
    # seats against the stop: dull heavy thump with tube boom
    seat = thud(0.20, 180, 70, 26, 18) * 1.1 + click(0.018, 2200, 300, 300) * 0.8
    seat = seat + modes(0.50, [240, 470, 720, 1050], [7, 9, 13, 18], [0.32, 0.24, 0.16, 0.10])
    y = y + place(T, seat, 0.19, 1.0)
    # quarter-turn: locating lug drops into its notch with a metallic clunk
    y = y + place(T, slide(0.05, 1000, 3800, 0.6) * 0.3, 0.30)
    clunk = click(0.016, 3000, 380, 600) * 1.2 + thud(0.10, 320, 120, 50, 40) * 0.6
    clunk = clunk + modes(0.32, [880, 1440, 2160], [18, 26, 38], [0.28, 0.2, 0.12])
    y = y + place(T, clunk, 0.355, 1.0)
    return room(y, 0.24, (13, 29, 47, 71), 2400)


SOUNDS = {
    "reload_cloth": reload_cloth,
    "reload_hk_slap": reload_hk_slap,
    "reload_ak_bolt": reload_ak_bolt,
    "reload_ar_catch": reload_ar_catch,
    "reload_lmg_cover_open": reload_lmg_cover_open,
    "reload_lmg_cover_slam": reload_lmg_cover_slam,
    "reload_lmg_belt": reload_lmg_belt,
    "reload_revolver_open": reload_revolver_open,
    "reload_revolver_snap": reload_revolver_snap,
    "reload_db_open": reload_db_open,
    "reload_db_shut": reload_db_shut,
    "reload_bolt_open": reload_bolt_open,
    "reload_bolt_close": reload_bolt_close,
    "reload_rpg_lock": reload_rpg_lock,
}


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    print("Generating weapon reload Foley -> %s" % OUT)
    for name, fn in SOUNDS.items():
        y = fn()
        fade_n = n(0.02)
        y[-fade_n:] *= np.linspace(1.0, 0.0, fade_n)
        save(name, y)
