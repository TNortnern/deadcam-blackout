#!/usr/bin/env python3
"""Generate the CoD/Battlefield-grade ElevenLabs SFX set straight into assets/audio/.

The ElevenLabs skill helper (elevenlabs_sfx.py) supplies the API key and the request. The key comes from
ELEVENLABS_API_KEY or %LOCALAPPDATA%\\ElevenLabs\\private\\api-key and is never printed. The raw take is decoded and
processed here, not by the helper: the API returns interleaved stereo, which the helper writes as half-speed,
octave-low mono (see decode_take).

    python tools/gen_elevenlabs_audio.py                 # generate everything (raw API audio is cached)
    python tools/gen_elevenlabs_audio.py --only gun_ak74 gun_ak74_b
    python tools/gen_elevenlabs_audio.py --fresh gun_rifle   # ignore the cache, pull new takes
    python tools/gen_elevenlabs_audio.py --verify-only   # just check + print the summary table

Processing (process_take): down-mix, align one-shots on the attack of their loudest event (2 ms pre-roll), cut a
trailing second event at its dip, clamp to max_ms, de-click fade-in, squared fade-out, peak-normalize.
A take is rejected and the next one tried (up to --attempts; the output file is only replaced by a passing take) if:
  * it is near-silent, hard-clipped (> 3 % of kept samples at full scale) or, for one-shots, never decays 30 dB
  * the WAV is not 44.1 kHz / 16-bit / mono PCM, is >= 1 MB, or has RMS < 0.01
  * combat SFX (gun / impact): loudest sample later than 18 ms (steps 30 ms, snow crunch 60 ms)
  * one-shots (gun / impact / step): a second event as loud as the first, or too short once it is cut off
    (ElevenLabs likes to answer "gunshot" with a burst; that would double-fire every trigger)
  * first-100 ms RMS outside the PUNCH window (square-wave saturated, or a limp tick with no body)
mystery_box_hum is made seamlessly loopable with an equal-power crossfade of the take's tail into its head.

Raw API takes are cached in %TEMP%/deadcam_elevenlabs_cache so re-running only re-processes (no credits spent).
Set ELEVENLABS_SFX_SCRIPT to point at a different copy of the helper.
"""
import argparse
import hashlib
import importlib.util
import math
import os
import pathlib
import struct
import sys
import tempfile
import time
import wave
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
SR = 44100
HELPER_DEFAULT = (
    pathlib.Path.home() / ".t3" / "userdata" / "providers" / "antigravity"
    / "ac0a3dfd6dddb20962cecff6ee5fe65e19d3923be20e52c5ab52ff877f7e4c32" / "config" / "skills" / "elevenlabs"
    / "scripts" / "elevenlabs_sfx.py"
)
CACHE = pathlib.Path(tempfile.gettempdir()) / "deadcam_elevenlabs_cache"

DRY = "single isolated event, dry close-mic studio foley, no music, no crowd, no voices, no echo, no reverb tail"
GUN_DRY = "one single gunshot only, not automatic, no burst, no echo, dry close bodycam mic, no music"

# kind: gun | impact | step | vocal | fx | loop
#   gun/impact -> peak within 18 ms, single event;  step -> peak within 30 ms (snow crunch: 60 ms), single event.
# pick: the take chosen in a listening pass (every gate-passing take was rated against its intended sound with
# `gemini-api analyze`); it is tried first. It reproduces that exact audio only while the raw-take cache exists --
# on a cold cache take <pick> is simply a fresh take that still has to pass every gate.
# max_ms clamps the length (tail fades over fade_ms). Guns keep roughly the old lengths so the automatics
# (6-voice polyphony in player_bodycam.gd) do not smear into each other.
SPECS = [
    # ---- 1. Gunshots -------------------------------------------------------------------------------------------
    dict(name="gun_pistol", kind="gun", pick=0, duration=1.0, max_ms=560, fade_ms=160, peak=0.93,
         prompt="A single 9mm Glock pistol gunshot with an instant sharp crack attack, punchy compact low thump "
                "and a short metallic slide clack, modern military shooter game sound. " + GUN_DRY),
    dict(name="gun_pistol_b", kind="gun", pick=4, duration=1.0, max_ms=560, fade_ms=160, peak=0.93,
         prompt="A single 9mm handgun gunshot with an instant sharp crack attack, punchy low thump and a hard "
                "slide snap, Call of Duty style pistol. " + GUN_DRY),
    dict(name="gun_rifle", kind="gun", pick=7, duration=1.0, max_ms=660, fade_ms=200, peak=0.93,
         prompt="5.56mm M16A2 assault rifle firing one round: crisp supersonic rifle crack, heavy punchy low-end "
                "body, metallic bolt carrier snap, Call of Duty style tactical gunshot. " + GUN_DRY),
    dict(name="gun_rifle_b", kind="gun", pick=7, duration=1.0, max_ms=660, fade_ms=200, peak=0.93,
         prompt="Single M16 5.56 rifle shot, aggressive sharp crack with deep punch and a bright metallic bolt "
                "clack, Battlefield style close gunshot. " + GUN_DRY),
    dict(name="gun_shotgun", kind="gun", pick=4, duration=1.2, max_ms=860, fade_ms=260, peak=0.94,
         prompt="One single 12 gauge Remington 870 pump shotgun blast, huge thunderous boom with a hard crack and "
                "heavy sub thump, Call of Duty style shotgun. " + GUN_DRY),
    dict(name="gun_shotgun_b", kind="gun", pick=6, duration=1.2, max_ms=840, fade_ms=260, peak=0.94,
         prompt="Single 12 gauge pump shotgun blast, huge punchy boom with heavy sub thump and hard crack, "
                "military shooter game shotgun. " + GUN_DRY),
    dict(name="gun_ak74", kind="gun", pick=2, duration=1.0, max_ms=440, fade_ms=150, peak=0.93,
         prompt="5.45mm AK-74M rifle firing one round: raw heavy stamped-steel metallic bark, sharp supersonic crack, "
                "aggressive mechanical bolt clack. " + GUN_DRY),
    dict(name="gun_ak74_b", kind="gun", pick=9, duration=1.0, max_ms=440, fade_ms=150, peak=0.93,
         prompt="Single Kalashnikov AK-74 rifle shot, harsh gritty steel bark with a snappy crack and rattling "
                "carrier clack, tactical gunshot foley. " + GUN_DRY),
    dict(name="gun_mp5_sd", kind="gun", pick=3, duration=0.8, max_ms=280, fade_ms=100, peak=0.92,
         prompt="Single 9mm MP5 SMG gunshot: loud sharp punchy muzzle crack, tight low thump and a crisp roller "
                "bolt snap, military shooter submachine gun. " + GUN_DRY),
    dict(name="gun_mp5_sd_b", kind="gun", pick=1, duration=0.8, max_ms=280, fade_ms=100, peak=0.92,
         prompt="Single 9mm MP5 submachine gun gunshot: loud sharp punchy crack with a crisp metallic roller bolt "
                "snap, compact military shooter SMG. " + GUN_DRY),
    dict(name="gun_magnum", kind="gun", pick=9, duration=1.2, max_ms=720, fade_ms=240, peak=0.95,
         prompt=".44 Magnum revolver firing one shot: massive booming hand-cannon crack, ferocious shockwave punch, "
                "deep heavy low end. " + GUN_DRY),
    dict(name="gun_magnum_b", kind="gun", pick=0, duration=1.2, max_ms=720, fade_ms=240, peak=0.95,
         prompt="Single heavy .44 Magnum revolver blast, explosive sharp crack and huge chest-thumping boom, "
                "cinematic hand cannon gunshot. " + GUN_DRY),
    dict(name="gun_hunting", kind="gun", pick=4, duration=1.4, max_ms=820, fade_ms=280, peak=0.95,
         prompt=".30-06 bolt-action sniper rifle firing one round: deafening high-velocity supersonic whip-crack, "
                "heavy chest boom. " + GUN_DRY),
    dict(name="gun_hunting_b", kind="gun", pick=6, duration=1.4, max_ms=820, fade_ms=280, peak=0.95,
         prompt="Single powerful bolt-action hunting rifle shot, violent supersonic crack with a deep booming body, "
                "sniper rifle gunshot foley. " + GUN_DRY),
    dict(name="gun_benelli", kind="gun", pick=4, duration=1.2, max_ms=600, fade_ms=200, peak=0.94,
         prompt="A single 12 gauge Benelli M4 combat shotgun gunshot with an instant sharp attack, heavy punchy "
                "boom and tight low end, military shooter game shotgun. " + GUN_DRY),
    dict(name="gun_benelli_b", kind="gun", pick=3, duration=1.2, max_ms=600, fade_ms=200, peak=0.94,
         prompt="One semi-automatic tactical shotgun shot, instant hard crack and deep punchy boom, close quarters "
                "combat shotgun gunshot. " + GUN_DRY),
    dict(name="gun_m249", kind="gun", pick=7, duration=0.8, max_ms=360, fade_ms=120, peak=0.93,
         prompt="5.56mm M249 SAW light machine gun firing one single round: aggressive metallic belt-fed bark, "
                "sharp open-bolt clack, muzzle punch. " + GUN_DRY),
    dict(name="gun_m249_b", kind="gun", pick=3, duration=0.8, max_ms=360, fade_ms=120, peak=0.93,
         prompt="One single shot from an M249 machine gun, heavy punchy crack with a rattling metallic open-bolt "
                "slam, military gunshot foley. " + GUN_DRY),

    # ---- 2. Screamer -------------------------------------------------------------------------------------------
    dict(name="zombie_scream", kind="vocal", pick=0, duration=1.8, max_ms=1600, fade_ms=260, peak=0.92, lead_db=-36,
         prompt="Blood-curdling feral female infected zombie banshee shriek, raw vocal-cord tearing horror scream "
                "escalating into an ear-piercing demonic wail, gritty horror film creature vocal, one scream, "
                "no music, no words, dry"),

    # ---- 3. Armor / helmet / shield / flesh impacts ------------------------------------------------------------
    dict(name="armor_clank", kind="impact", pick=1, duration=0.6, max_ms=340, fade_ms=140, peak=0.9,
         prompt="Single bullet striking a steel ballistic armor plate on a kevlar vest: hard metallic ping "
                "ricochet with a dull kevlar thud, crisp single transient. " + DRY),
    dict(name="helmet_break", kind="impact", pick=1, duration=0.9, max_ms=700, fade_ms=220, peak=0.9,
         prompt="Bullet shattering a tactical composite combat helmet: sharp cracking pop, helmet knocked off "
                "and clattering metallic on the floor. " + DRY),
    dict(name="shield_clang", kind="impact", pick=0, duration=0.8, max_ms=560, fade_ms=200, peak=0.9,
         prompt="High-velocity bullet slamming into a thick steel ballistic riot shield: resonant heavy metallic "
                "THWANG impact with a short ricochet zip. " + DRY),
    dict(name="hit_flesh_a", kind="impact", pick=1, duration=0.5, max_ms=260, fade_ms=110, peak=0.9,
         prompt="Single bullet impact into flesh and bone: visceral wet meaty thwack with a dull heavy body punch, "
                "video game hit impact. " + DRY),
    dict(name="hit_flesh_b", kind="impact", pick=3, duration=0.5, max_ms=260, fade_ms=110, peak=0.9,
         prompt="Single bullet impact slamming into a body: heavy wet meaty thump with a dull bone thud, punchy "
                "visceral video game hit sound. " + DRY),
    dict(name="hit_headshot_a", kind="impact", pick=6, duration=0.5, max_ms=280, fade_ms=110, peak=0.9,
         prompt="Single bullet headshot impact: crisp wet skull crack crunch with a dull pop, satisfying "
                "video game headshot. " + DRY),
    dict(name="hit_headshot_b", kind="impact", pick=5, duration=0.5, max_ms=280, fade_ms=110, peak=0.9,
         prompt="Single brutal bullet headshot impact: sharp skull bone crack crunch with a wet meaty pop, "
                "visceral video game headshot hit sound. " + DRY),

    # ---- 4. Surface footsteps (peak matched to the old footstep.wav, ~0.72) ------------------------------------
    dict(name="footstep_snow_a", kind="step", pick=1, duration=0.5, max_ms=340, fade_ms=120, peak=0.74, peak_limit=60,
         prompt="Single heavy tactical boot step crunching deep into packed cold winter snow, crisp squeaky snow "
                "crunch. " + DRY),
    dict(name="footstep_snow_b", kind="step", pick=0, duration=0.5, max_ms=340, fade_ms=120, peak=0.74, peak_limit=60,
         prompt="One boot footstep pressing into dry frozen snow, crunchy compacting snow squeak. " + DRY),
    dict(name="footstep_wood_a", kind="step", pick=5, duration=0.5, max_ms=300, fade_ms=110, peak=0.74,
         prompt="Footstep: a single heavy military boot stepping on an old wooden floorboard, solid heel thud with a "
                "subtle dry wood creak. " + DRY),
    dict(name="footstep_wood_b", kind="step", pick=5, duration=0.5, max_ms=300, fade_ms=110, peak=0.74,
         prompt="Footstep: one heavy boot step on a creaky aged wooden plank floor, hollow wooden knock and slight "
                "creak. " + DRY),
    dict(name="footstep_tile_a", kind="step", pick=0, duration=0.5, max_ms=260, fade_ms=100, peak=0.74,
         prompt="Footstep: a single hard-soled boot heel striking a polished stone tile floor in an empty shopping "
                "mall, crisp clicky heel tap. " + DRY),
    dict(name="footstep_tile_b", kind="step", pick=1, duration=0.5, max_ms=260, fade_ms=100, peak=0.74,
         prompt="One boot footstep on a hard glossy stone tile floor, sharp heel click and sole tap. " + DRY),
    dict(name="footstep_concrete_a", kind="step", pick=2, duration=0.5, max_ms=280, fade_ms=100, peak=0.74,
         prompt="Footstep: a single heavy combat boot step on rough gritty concrete, solid heel thud with sandy "
                "grit scuff. " + DRY),
    dict(name="footstep_concrete_b", kind="step", pick=3, duration=0.5, max_ms=280, fade_ms=100, peak=0.74,
         prompt="Footstep: one heavy boot step on a dusty concrete floor, firm sole impact with a little grit "
                "crunch. " + DRY),

    # ---- 5. Enemies / bosses / props / traps -------------------------------------------------------------------
    dict(name="dog_bark", kind="fx", pick=0, duration=1.0, max_ms=900, fade_ms=200, peak=0.92,
         prompt="Ferocious rabid zombie dog lunging with one aggressive snarling bark, terrifying horror hound "
                "attack, dry close recording, no music"),
    dict(name="dog_snarl", kind="fx", pick=5, duration=1.8, max_ms=1700, fade_ms=260, peak=0.9,
         prompt="Large rabid dog growling viciously, deep wet guttural snarl and snapping jaws, aggressive canine "
                "growl, close recording, no music, no human voice"),
    dict(name="boss_stalker_roar", kind="vocal", pick=3, duration=2.8, max_ms=2700, fade_ms=500, peak=0.93, lead_db=-36,
         prompt="Massive monstrous apex predator creature roar, deep chest bellow rising into a guttural screech, "
                "intimidating horror boss monster vocal only, raw creature sound effect, no music, no brass, no horns, "
                "no stinger, no instruments"),
    dict(name="prop_smash_heavy", kind="fx", pick=0, duration=1.6, max_ms=1500, fade_ms=360, peak=0.92,
         prompt="Heavy wooden table smashed apart with splintering wood crash and a glass store display case "
                "shattering violently, one violent destruction impact. " + DRY),
    dict(name="saw_trap_rev", kind="fx", pick=0, duration=2.2, max_ms=2100, fade_ms=320, peak=0.9,
         prompt="Industrial circular saw blade spinning up fast, shrieking metallic whine rising in pitch, "
                "grinding sparks, dry, no music"),
    dict(name="mystery_box_hum", kind="loop", pick=4, duration=4.0, loop_s=3.0, xfade_s=0.6, peak=0.85,
         prompt="Low steady electrical power hum with a soft eerie magical shimmer, glowing supernatural energy "
                "beacon, continuous sustained ambient drone, sound effect, no music, no melody, no chimes, no beat"),
]

LIMITS = {"gun": 18.0, "impact": 18.0, "step": 30.0}
# First-100 ms RMS window (dBFS, after peak normalization). Keeps _a/_b pairs within a few dB of each other and
# rejects takes that are either saturated into a square wave (too hot) or a limp tick with no body (too quiet).
PUNCH = {"gun": (-16.0, -5.0), "step": (-24.0, -12.0), "hit": (-18.0, -4.0)}
# A one-shot cut short because the take contained a second event must keep this share of max_ms.
MIN_KEEP = {"gun": 0.6, "impact": 0.5, "step": 0.4}
SINGLE_EVENT = {"gun", "impact", "step"}
MAX_BYTES = 1_000_000


def load_helper():
    path = pathlib.Path(os.environ.get("ELEVENLABS_SFX_SCRIPT", str(HELPER_DEFAULT)))
    if not path.is_file():
        raise SystemExit(f"ElevenLabs helper not found: {path}")
    spec = importlib.util.spec_from_file_location("elevenlabs_sfx", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def cache_path(spec, take):
    key = f"{spec['prompt']}|{spec['duration']}|{spec.get('influence', 0.65)}|{take}"
    return CACHE / f"{spec['name']}_{take}_{hashlib.sha1(key.encode()).hexdigest()[:12]}.pcm"


def fetch_take(helper, api_key, spec, take, fresh):
    p = cache_path(spec, take)
    if p.is_file() and not fresh:
        return p.read_bytes()
    prompt = spec["prompt"]
    for tries in range(4):
        try:
            pcm = helper.fetch_sfx_pcm(api_key, prompt, spec["duration"], spec.get("influence", 0.65),
                                       "eleven_text_to_sound_v2")
            break
        except Exception as e:  # rate limit / transient network: back off and retry
            msg = str(e)
            if tries == 3 or not any(c in msg for c in ("429", "500", "502", "503", "timed out", "concurrent")):
                raise
            time.sleep(4 * (tries + 1))
    CACHE.mkdir(parents=True, exist_ok=True)
    p.write_bytes(pcm)
    return pcm


def read_wav(path):
    with wave.open(str(path), "rb") as wf:
        fmt = (wf.getframerate(), wf.getsampwidth(), wf.getnchannels(), wf.getcomptype())
        raw = wf.readframes(wf.getnframes())
    n = len(raw) // 2
    return fmt, [s / 32768.0 for s in struct.unpack(f"<{n}h", raw[: n * 2])]


def analyse(path):
    fmt, x = read_wav(path)
    peak_i = max(range(len(x)), key=lambda i: abs(x[i])) if x else 0
    rms = math.sqrt(sum(v * v for v in x) / max(1, len(x)))
    # 5 ms RMS envelope; a "second event" is a window >= 70 % of the loudest one that comes >= 110 ms after it,
    # separated from it by a dip below 25 %.
    w = int(SR * 0.005)
    env = [math.sqrt(sum(v * v for v in x[i:i + w]) / w) for i in range(0, max(0, len(x) - w), w)]
    second = False
    if env:
        top = max(env)
        k = env.index(top)
        dipped = False
        for j in range(k + 1, len(env)):
            if env[j] < 0.25 * top:
                dipped = True
            elif dipped and env[j] >= 0.7 * top and (j - k) * 5 >= 110:
                second = True
                break
    return {
        "fmt": fmt,
        "seconds": len(x) / SR,
        "bytes": path.stat().st_size,
        "peak": max((abs(v) for v in x), default=0.0),
        "peak_ms": peak_i * 1000.0 / SR,
        "rms": rms,
        "second_event": second,
        "flat": flat_fraction(x),
        "punch": 20 * math.log10(math.sqrt(sum(v * v for v in x[:SR // 10]) / max(1, min(len(x), SR // 10))) + 1e-9),
    }


def flat_fraction(x):
    """Share of samples pinned at either rail (within 0.2 % of the positive max or negative min)."""
    if not x:
        return 0.0
    hi, lo = max(x), min(x)
    n = sum(1 for v in x if (hi > 0.3 and v >= 0.998 * hi) or (lo < -0.3 and v <= 0.998 * lo))
    return n / len(x)


def problems(spec, a):
    out = []
    if a["fmt"] != (SR, 2, 1, "NONE"):
        out.append(f"format {a['fmt']}")
    if a["bytes"] >= MAX_BYTES:
        out.append(f"{a['bytes']} B >= 1 MB")
    if a["rms"] < 0.01:
        out.append(f"rms {a['rms']:.4f} too low")
    lim = spec.get("peak_limit", LIMITS.get(spec["kind"]))
    if lim is not None and a["peak_ms"] > lim:
        out.append(f"peak at {a['peak_ms']:.1f} ms > {lim:.0f} ms")
    if a["flat"] > 0.03:
        out.append(f"flat-topped {a['flat'] * 100:.1f}%")
    keep = MIN_KEEP.get(spec["kind"])
    if keep and spec.get("max_ms") and a["seconds"] * 1000 < keep * spec["max_ms"] - 1:
        out.append(f"only {a['seconds'] * 1000:.0f} ms (needs {keep * spec['max_ms']:.0f} ms)")
    pk = PUNCH.get("hit" if spec["name"].startswith("hit_") else spec["kind"])
    if pk and not pk[0] <= a["punch"] <= pk[1]:
        out.append(f"punch {a['punch']:.1f} dB outside [{pk[0]:g}, {pk[1]:g}]")
    if spec["kind"] in SINGLE_EVENT and a["second_event"]:
        out.append("second loud event (burst/flam)")
    return out


def write_loop(pcm, spec, out_path):
    """Equal-power crossfade of the take's tail into its head -> seamless loop of loop_s seconds."""
    x = decode_take(pcm, spec)
    skip = int(SR * 0.25)  # skip the generator's own fade-in
    L, C = int(SR * spec["loop_s"]), int(SR * spec["xfade_s"])
    if len(x) < skip + L + C:
        skip = max(0, len(x) - L - C)
    a, t = x[skip:skip + L], x[skip + L:skip + L + C]
    if len(a) < L or len(t) < C:
        raise RuntimeError("take too short for loop")
    mean = sum(a) / L
    y = list(a)
    for i in range(C):
        u = i / C
        y[i] = a[i] * math.sin(0.5 * math.pi * u) + t[i] * math.cos(0.5 * math.pi * u)
    y = [v - mean for v in y]
    g = spec["peak"] / (max(abs(v) for v in y) or 1e-6)
    out = [max(-32767, min(32767, int(round(v * g * 32767)))) for v in y]
    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(struct.pack(f"<{len(out)}h", *out))


def decode_take(pcm, spec):
    """Raw pcm_44100 -> mono floats.

    eleven_text_to_sound_v2 answers output_format=pcm_44100 with *interleaved stereo* 16-bit PCM (exactly twice the
    requested duration's samples; L/R correlation ~0.99). The skill helper writes that as mono, which plays at half
    speed an octave low -- so the raw take is decoded and down-mixed here instead of using its processing.
    """
    n = len(pcm) // 2
    s = struct.unpack(f"<{n}h", pcm[: n * 2])
    want = max(0.5, min(22.0, float(spec["duration"]))) * SR
    if n % 2 == 0 and abs(n / want - 2.0) < 0.25:
        return [(s[i] + s[i + 1]) / 65536.0 for i in range(0, n, 2)]
    return [v / 32768.0 for v in s]


def rms_env(x, w):
    return [math.sqrt(sum(v * v for v in x[i:i + w]) / w) for i in range(0, max(0, len(x) - w + 1), w)]


def process_take(pcm, spec, out_path):
    """Trim / align / cut / fade / normalize one raw take. Returns a reason string if the take is unusable."""
    raw = decode_take(pcm, spec)
    if not raw:
        return "empty take"
    raw_peak = max(abs(v) for v in raw)
    if raw_peak < 0.01:
        return f"near-silent take (raw peak {20 * math.log10(raw_peak + 1e-9):.0f} dBFS)"
    mean = sum(raw) / len(raw)
    x = [v - mean for v in raw]
    kind = spec["kind"]
    ms = SR // 1000
    pre = 2 * ms
    if kind in SINGLE_EVENT:
        # One-shots must decay: a take that never falls 30 dB below its peak is a sustained wash, not a hit.
        env = rms_env(x, 20 * ms)[:-1] or [1.0]
        k = env.index(max(env))
        ratio = 20 * math.log10((env[k] + 1e-9) / (min(env[k:]) + 1e-9))
        if ratio < 30:
            return f"no decay (falls only {ratio:.0f} dB)"

    if kind in LIMITS:
        # Align on the attack of the loudest event: walk back from the peak until the 1 ms envelope drops 24 dB.
        env = rms_env(x, ms)
        k = env.index(max(env))
        floor = env[k] * 10 ** (-24 / 20)
        j = k
        while j > 0 and env[j - 1] >= floor:
            j -= 1
        start = max(0, j * ms - pre)
    else:
        th = raw_peak * 10 ** (spec.get("lead_db", -30.0) / 20)
        start = next((i for i, v in enumerate(x) if abs(v) >= th), 0)
        start = max(0, start - pre)
    y = x[start:]
    clipped = [abs(v) >= 0.998 for v in raw[start:]]

    if kind in SINGLE_EVENT:
        # A second event as loud as the first (burst / double step): cut at the quietest point before it.
        env = rms_env(y, 5 * ms)
        if env:
            top = max(env)
            k = env.index(top)
            dip_at, dipped = None, False
            for j in range(k + 1, len(env)):
                if env[j] < 0.25 * top:
                    dipped = True
                    if dip_at is None or env[j] < env[dip_at]:
                        dip_at = j
                elif dipped and env[j] >= 0.7 * top and (j - k) * 5 >= 110:
                    cut = (dip_at + 1) * 5 * ms
                    keep = MIN_KEEP[kind] * spec.get("max_ms", 400)
                    if cut < keep * ms:
                        return f"second event at {cut // ms} ms (needs {keep:.0f} ms)"
                    y = y[:cut]
                    break

    max_ms = spec.get("max_ms")
    if max_ms:
        y = y[: int(max_ms * ms)]
    else:  # drop the silent tail (-42 dB) + 30 ms
        th = raw_peak * 10 ** (-42 / 20)
        end = next((i for i in range(len(y) - 1, 0, -1) if abs(y[i]) >= th), len(y))
        y = y[: max(40 * ms, end + 30 * ms)]
    fin = max(1, int(SR * 0.0015))
    for i in range(min(fin, len(y))):
        y[i] *= i / fin
    fout = min(len(y), int(spec.get("fade_ms", 24) * ms))
    for i in range(fout):
        u = i / fout
        y[len(y) - 1 - i] *= u * u
    out_flat = sum(clipped[: len(y)]) / max(1, len(y))
    if out_flat > 0.03:
        return f"hard-clipped take ({out_flat * 100:.1f}% of samples at full scale)"
    g = spec.get("peak", 0.89) / (max(abs(v) for v in y) or 1e-6)
    out = [max(-32767, min(32767, int(round(v * g * 32767)))) for v in y]
    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(struct.pack(f"<{len(out)}h", *out))
    return None


def build(helper, api_key, spec, attempts, fresh):
    out_path = OUT / f"{spec['name']}.wav"
    tmp = out_path.with_suffix(".tmp.wav")
    last = (None, ["no take"])
    order = [spec["pick"]] if "pick" in spec else []
    order += [t for t in range(attempts) if t not in order]
    for take in order:
        pcm = fetch_take(helper, api_key, spec, take, fresh)
        if spec["kind"] == "loop":
            write_loop(pcm, spec, tmp)
            why = None
        else:
            why = process_take(pcm, spec, tmp)
        if why:
            last = (take, [why])
            continue
        a = analyse(tmp)
        probs = problems(spec, a)
        if not probs:
            os.replace(tmp, out_path)
            return take, []
        last = (take, probs)
    if tmp.exists():
        tmp.unlink()
    return last


def summary(rows):
    print()
    hdr = f"{'file':<24}{'kind':<8}{'dur s':>7}{'KB':>7}{'peak':>7}{'peak_ms':>9}{'rms':>8}{'punch':>7}{'take':>6}  status"
    print(hdr)
    print("-" * len(hdr))
    bad = 0
    for spec, take, a, probs in rows:
        if a is None:
            print(f"{spec['name'] + '.wav':<24}{spec['kind']:<8}{'MISSING':>7}")
            bad += 1
            continue
        tt = "-" if take is None else str(take)
        st = "OK" if not probs else "FAIL: " + "; ".join(probs)
        bad += bool(probs)
        print(f"{spec['name'] + '.wav':<24}{spec['kind']:<8}{a['seconds']:>7.3f}{a['bytes'] / 1024:>7.1f}"
              f"{a['peak']:>7.3f}{a['peak_ms']:>9.1f}{a['rms']:>8.4f}{a['punch']:>7.1f}{tt:>6}  {st}")
    print(f"\n{len(rows) - bad}/{len(rows)} OK")
    # _a/_b alternation pairs: files are peak-normalized, so report the first-100 ms loudness gap (informational;
    # anything > 6 dB is worth a per-file volume trim in code).
    punch = {spec["name"]: a["punch"] for spec, _, a, _ in rows if a is not None}
    pairs = []
    for n in punch:
        b = n[:-2] + "_b" if n.endswith("_a") else n + "_b"
        if b in punch and b != n:
            pairs.append((n, b, punch[n] - punch[b]))
    if pairs:
        print("\npair balance (first-100 ms RMS, a minus b):")
        for n, b, d in pairs:
            print(f"  {n:<20} vs {b:<22} {d:+5.1f} dB{'   <- > 6 dB' if abs(d) > 6 else ''}")
    return bad


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", help="spec names to (re)build")
    ap.add_argument("--fresh", nargs="*", help="spec names whose cached takes are ignored (new API takes)")
    ap.add_argument("--attempts", type=int, default=3, help="API takes per spec before giving up")
    ap.add_argument("--jobs", type=int, default=3, help="parallel API requests")
    ap.add_argument("--verify-only", action="store_true")
    args = ap.parse_args()

    names = {s["name"] for s in SPECS}
    for n in (args.only or []) + (args.fresh or []):
        if n not in names:
            raise SystemExit(f"unknown spec: {n}")
    todo = [s for s in SPECS if not args.only or s["name"] in args.only]
    fresh = set(args.fresh or [])
    OUT.mkdir(parents=True, exist_ok=True)

    results = {}
    if not args.verify_only:
        helper = load_helper()
        api_key = helper.load_api_key()  # never printed

        def job(spec):
            try:
                take, probs = build(helper, api_key, spec, args.attempts, spec["name"] in fresh)
            except Exception as e:
                take, probs = None, [f"error: {e}"]
            print(f"  {spec['name']}.wav  take {take}  {'OK' if not probs else probs}", flush=True)
            return spec["name"], (take, probs)

        with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
            results = dict(pool.map(job, todo))

    rows = []
    for spec in todo:
        p = OUT / f"{spec['name']}.wav"
        take, gen_probs = results.get(spec["name"], (None, []))
        if not p.is_file():
            rows.append((spec, take, None, ["missing"]))
            continue
        a = analyse(p)
        stale = ["NOT REGENERATED (" + "; ".join(gen_probs) + ")"] if gen_probs else []
        rows.append((spec, take, a, stale + problems(spec, a)))
    sys.exit(1 if summary(rows) else 0)


if __name__ == "__main__":
    main()
