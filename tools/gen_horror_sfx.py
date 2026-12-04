#!/usr/bin/env python3
"""Horror SFX set: ElevenLabs eleven_text_to_sound_v2 -> mastered 22050 Hz mono 16-bit WAV -> Gemini listening audit.

    python tools/gen_horror_sfx.py gen    [--only NAME ...] [--takes N]   # fetch + master takes into the cache
    python tools/gen_horror_sfx.py judge  [--only NAME ...]               # Gemini scores every cached take
    python tools/gen_horror_sfx.py confirm[--only NAME ...]               # extra listens: single verdicts are noisy
    python tools/gen_horror_sfx.py install[--only NAME ...]               # best-tallied take -> assets/audio/...
    python tools/gen_horror_sfx.py audit  [--only NAME ...]               # second, independent Gemini pass on the
                                                                          # installed files (blind + brief)
    python tools/gen_horror_sfx.py identify [--only NAME ...]             # blind: what is each file heard as?
    python tools/gen_horror_sfx.py report                                 # sizes, levels, verdicts

Keys come from %LOCALAPPDATA%\\ElevenLabs\\private\\api-key and %LOCALAPPDATA%\\GeminiVideoFrames\\private\\api-key
(or ELEVENLABS_API_KEY / GEMINI_API_KEY). They are never printed; the Gemini key only enters the child process
environment. Raw takes and verdicts are cached outside the repository.
"""
import argparse
import hashlib
import json
import math
import os
import pathlib
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
import wave
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg
import numpy as np
from scipy import ndimage, signal

REPO = pathlib.Path(__file__).resolve().parents[1]
CACHE = pathlib.Path(os.environ.get("DEADCAM_SFX_CACHE",
                                    pathlib.Path.home() / ".t3" / "scratch" / "deadcam_cc0_cache" / "horror_sfx"))
SR = 22050
PEAK_DB = -1.5
INFLUENCE = 0.45
MAX_BYTES = 200_000
AUDIO = "assets/audio/"
SFX = "assets/audio/campaign/sfx/"

# ---- specs -----------------------------------------------------------------------------------------------------------
# group: zombie | runner | scare | tunnel      (decides the audit question and the pass thresholds)
# rms: target active RMS in dBFS (look-ahead limited); None keeps the take's own dynamics
# lp / hp: zero-phase low / high pass in Hz.  max_s: hard length cap.  fo: fade-out ms.
# pick: take chosen by the listening passes (None = best passing score in the cache)

SPECS: list[dict] = []


def spec(name, folder, group, dur, max_s, prompt, brief, rms=None, lp=None, hp=35.0, fo=120, fi=4, lead_db=-34.0,
         pick=None, influence=INFLUENCE):
    SPECS.append(dict(name=name, out=folder + name + ".wav", group=group, dur=dur, max_s=max_s, prompt=prompt,
                      brief=brief, rms=rms, lp=lp, hp=hp, fo=fo, fi=fi, lead_db=lead_db, pick=pick,
                      influence=influence))


# ---- basic infected --------------------------------------------------------------------------------------------------
spec("zombie_growl_a", AUDIO, "zombie", 2.5, 2.4,
     "Close-up low guttural growl of a diseased predatory man, wet phlegm rattle deep in the throat, slow hungry "
     "snarling exhale, raw realistic human vocal, horror game creature, dry, no music",
     "Idle/stalking growl of an infected human heard in a dark tunnel. Terrifying, wet, guttural, predatory, realistic.",
     rms=-13.0, fo=200)
spec("zombie_growl_b", AUDIO, "zombie", 2.5, 2.4,
     "A sick man's wet gurgling moan turning into a low hungry snarl, saliva and torn vocal cords, ragged chest "
     "rattle, unsettling realistic human throat, close microphone, no music",
     "Second stalking growl of an infected human. Terrifying, wet, guttural, predatory, realistic.",
     rms=-13.0, fo=200)
spec("zombie_attack_snarl_a", AUDIO, "zombie", 1.5, 1.3,
     "Sudden vicious attack snarl of a rabid infected man lunging to bite, explosive wet guttural bark-growl, teeth "
     "snapping, raw and violent, very close, no music",
     "Melee attack snarl the instant an infected human strikes. Sudden, vicious, wet, predatory, realistic.",
     rms=-11.5, fo=140)
spec("zombie_attack_snarl_b", AUDIO, "zombie", 1.5, 1.3,
     "Savage choking throat snarl bursting into an aggressive hissing growl, feral man trying to bite, wet saliva "
     "spray, raw human voice, very close, no music",
     "Second melee attack snarl. Sudden, vicious, wet, predatory, realistic.",
     rms=-11.5, fo=140)
spec("zombie_grab", AUDIO, "zombie", 1.5, 1.4,
     "An attacker violently grabs you: rough clothing seized and yanked, wet guttural snarl right against the ear, "
     "frantic struggling, teeth clacking, terrifying close-up, no music",
     "An infected human seizes the player (grab attack). Violent struggle plus wet guttural predatory snarl, very close.",
     rms=-12.0, fo=140)
spec("zombie_pounce", AUDIO, "runner", 1.5, 1.2,
     "Feral rabid man leaping to tackle: sudden explosive hoarse screeching snarl with a rush of clothing and air, "
     "savage throat-tearing aggression, close, no music",
     "Pounce / leap attack. Feral, rabid, bone-chilling, sudden and aggressive.",
     rms=-11.0, fo=140)
spec("zombie_pain_a", AUDIO, "zombie", 1.5, 0.85,
     "Short guttural grunt of pain from a sick feral man taking a heavy blow, wet choked animalistic bark from deep "
     "in the chest, low pitched, realistic, dry",
     "Very short hurt reaction of an infected human being shot or hit. Guttural, wet, low, realistic, not comical.",
     rms=-12.0, fo=120)
spec("zombie_pain_b", AUDIO, "zombie", 1.5, 0.85,
     "Short wet raspy hiss and choked snarl of an infected man flinching from a hit, low hoarse throat, blood in "
     "the mouth, realistic, dry",
     "Second very short hurt reaction. Guttural, wet, low, realistic, not comical.",
     rms=-12.0, fo=120)
spec("zombie_death", AUDIO, "zombie", 2.5, 2.0,
     "Dying infected man's gurgling death rattle, wet choking groan sinking lower into a final bubbling wheeze, "
     "low pitched, realistic human throat, dry, no music",
     "Death of an infected human. Gurgling, wet, sinking death rattle, disturbing and realistic.",
     rms=-13.0, fo=260)
spec("zombie_scream", AUDIO, "runner", 2.8, 2.6,
     "Blood-curdling scream of an infected woman, raw vocal cords tearing, long horrified human shriek with a wet "
     "rasping edge ringing off concrete walls, no music, no words",
     "The Screamer infected alerting the horde. Blood-curdling, feral, human, horrifying; not a cartoon witch.",
     rms=-11.0, fo=350, lead_db=-36.0)
# ---- runner ----------------------------------------------------------------------------------------------------------
spec("runner_shriek_a", AUDIO, "runner", 2.2, 2.1,
     "Feral blood-curdling shriek of a rabid sprinting man who has just spotted prey, raw torn throat screech "
     "breaking into a furious snarl, short concrete tunnel echo, no music, no words",
     "A sprinting Runner spots and charges the player. Blood-curdling feral shriek in a dark tunnel.",
     rms=-10.5, fo=250, lead_db=-36.0)
spec("runner_shriek_b", AUDIO, "runner", 2.0, 1.9,
     "Harsh raspy screech of a rabid madman lunging forward, hoarse shredded vocal cords, wet gargling aggression, "
     "short dark tunnel echo, distinct and savage, no music, no words",
     "Second, distinctly raspier feral screech / lunge of a Runner. Rabid, savage, horrifying.",
     rms=-10.5, fo=220, lead_db=-36.0)
spec("runner_pant", AUDIO, "runner", 2.5, 2.4,
     "Rapid frantic wet hyperventilating breaths of a rabid man sprinting, fast ragged gasping with saliva and a "
     "growl caught in the throat, very close, no footsteps, no music",
     "Sprint breathing of an approaching Runner. Rapid, wet, rabid, aggressive, frightening.",
     rms=-14.0, fo=90, fi=15)
# ---- scares ----------------------------------------------------------------------------------------------------------
spec("ambush_sting", AUDIO, "scare", 2.5, 2.5,
     "Dark visceral horror impact: one deep low sub bass thud followed by a short rusty metal scrape across "
     "concrete, subtle and ominous sound design, no violins, no orchestra, no melody",
     "Subtle ambush sting: dark low-end horror hit plus a metallic scrape. No cheesy violins or orchestra.",
     rms=-15.0, hp=28.0, fo=400)
spec("door_slam_heavy", AUDIO, "tunnel", 3.0, 3.2,
     "Massive heavy iron prison cell door slamming shut inside a concrete tunnel, violent metal crash with a deep "
     "low boom, latch clank, long dark echo",
     "A terrifying heavy iron prison door slams shut in a concrete tunnel.",
     rms=-15.0, hp=28.0, fo=500)
# ---- campaign tunnel ambience / foley (kind == file name) ------------------------------------------------------------
spec("drip", SFX, "tunnel", 2.0, 1.8,
     "One single heavy drop of water falling into a shallow puddle deep underground, dull low soft plop, damp "
     "muffled distant echo in a stone cavern, quiet and dark",
     "A single subtle subterranean water drop with damp echo. MUST be low-mid and dull: absolutely no high-pitched "
     "ping, chirp, beep, sine tone or video-game blip.",
     lp=2600.0, hp=70.0, fo=350, lead_db=-30.0)
spec("creak", SFX, "tunnel", 3.0, 3.0,
     "Slow heavy groan of old timber and cold iron under strain in a dark concrete vault, deep low structural "
     "creak, distant echo, no music",
     "Structural groan of old wood / cold iron in a dark concrete vault. Low, heavy, uneasy, realistic.",
     fo=350)
spec("breath", SFX, "tunnel", 2.0, 2.0,
     "One tense shaky human exhale in total darkness, quiet trembling breath with a faint wet rasp, close and soft, "
     "no voice, no music",
     "A tense shaky human exhale / wet rasping breath in pitch darkness. Realistic and unnerving.",
     lp=7000.0, fo=250)
spec("groan", SFX, "tunnel", 3.0, 2.6,
     "Rusty cast iron latch bar being forced open, heavy steel grinding and groaning low, ending in a dull clunk, "
     "stone room",
     "A rusted cast-iron latch / heavy steel bar groaning open. Heavy, low, metallic, realistic.",
     fo=250)
spec("chain", SFX, "tunnel", 2.5, 2.4,
     "Heavy rusted iron winch chain clanking and dragging slowly in a stone chamber, thick heavy links, dull low "
     "metallic knocks, echo",
     "Heavy rusted iron winch chain clanking in a stone chamber. Weighty, not jingly keys or coins.",
     lp=8000.0, fo=300)
spec("door", SFX, "tunnel", 3.0, 2.8,
     "Heavy iron prison gate being dragged open, low grinding scrape of steel on stone, rusty hinges moaning, ending "
     "with a dull clank",
     "A heavy iron prison gate dragging open. Grinding, rusty, weighty, realistic.",
     fo=250)
spec("slam", SFX, "tunnel", 2.5, 2.5,
     "Heavy iron vault door slamming shut, single massive impact with a deep low concrete boom, reverberating "
     "underground",
     "Heavy iron vault door slamming shut with a low concrete boom.",
     rms=-15.0, hp=28.0, fo=500)
spec("pipe_bang", SFX, "tunnel", 3.0, 3.0,
     "A single distant dull metallic bang on a large hollow pipe echoing down a long dark concrete tunnel, low "
     "hollow clang, long fading echo, unsettling",
     "Unsettling distant metallic pipe bang echoing down a dark tunnel. Distant, hollow, not bright or bell-like.",
     lp=5000.0, fo=500)
spec("stalker_scrape", SFX, "tunnel", 3.0, 3.0,
     "Slow creepy scraping of fingernails and a metal edge dragged across wet concrete in the dark, gritty "
     "intermittent scratches, close and quiet, no music",
     "Creepy slow fingernails / metal scraping wet concrete in the dark. Gritty, unsettling, not a squeal.",
     lp=7500.0, fo=300)

# ---- prompt variants (variant 0 is the spec prompt) --------------------------------------------------------------------
ALTS = {
    "zombie_growl_a": [
        "Real field recording of a man with fluid in his lungs growling low and menacingly, wet gargling throat, long "
        "slow breath out, natural unprocessed, damp tunnel",
        "Low wet animalistic growl from deep inside a human throat, thick saliva gurgle and rattling phlegm, close, "
        "natural recording, no effects",
        "Predatory low snarling growl with wet mouth sounds and a heavy rasping inhale, a rabid animal and a sick man "
        "at once, natural recording",
    ],
    "zombie_growl_b": [
        "Wet gurgling groan through a throat full of fluid, slow and low, clicking saliva and a raspy inhale, very "
        "sick person, natural unprocessed recording",
        "Rasping wheezing breath turning into a low guttural growl, phlegm rattle, a starving feral man in a damp "
        "cellar, natural room echo",
        "Angry wild boar and sick man growling together, low wet snorting rumble in a stone cellar, natural",
    ],
    "zombie_attack_snarl_a": [
        "Rabid dog-like vicious snarl from a human attacker, sudden wet biting growl with jaws snapping shut, real "
        "raw recording",
        "Sudden aggressive wet growl and gnashing teeth of a feral man attacking at point blank range, animalistic, "
        "unprocessed",
        "Fierce short animal attack snarl, wet slobbering jaws snapping, deep throat, close and violent",
    ],
    "zombie_attack_snarl_b": [
        "Short explosive wet roar-bark of an enraged feral man biting, spit and teeth, deep and savage, natural "
        "recording in a concrete room",
        "Vicious wolverine-like snarling attack from a deep human throat, wet, ferocious, one burst",
        "Aggressive gargling snarl and snapping bite, choking wet rage, very close, real recording",
    ],
    "zombie_grab": [
        "Violent scuffle: hands slapping and gripping heavy jacket fabric, wet vicious snarling and snapping teeth "
        "right at the ear, realistic foley, close",
        "Sudden grab and struggle, thick cloth rustling and yanked hard, a rabid man's wet growl and gnashing teeth "
        "inches away",
        "Rabid animal mauling: heavy fabric thrashed and torn while something snarls and bites wetly, close",
    ],
    "zombie_pounce": [
        "Savage lunging attack: sudden loud rabid snarling shriek, scuffing feet and body rush, concrete corridor",
        "Wild feral animal-like man screech-growl exploding as he leaps, wet and savage, echo in a tunnel",
        "Enraged big cat and man snarl bursting out in a sudden lunge, violent, wet, natural recording",
    ],
    "zombie_pain_a": [
        "Short wet guttural grunt of a sick man punched hard in the chest, choked gargling bark, real recording",
        "Quick sharp pained animal snarl from a human throat, wet and hoarse, one short burst, natural",
        "One brief deep choking grunt and gurgle, a body struck hard, low pitched, natural recording",
    ],
    "zombie_pain_b": [
        "Short raspy gurgling yelp-growl of a wounded feral man, wet throat, one quick burst, natural recording",
        "Brief hoarse snarl of a wounded wild animal, low wet and angry, single burst",
        "A man's sharp wet choke and pained growl as he is hit, close, unprocessed, concrete room",
    ],
    "zombie_death": [
        "Real death rattle: slow wet gurgling last breaths of a dying man, fluid bubbling in the throat, fading "
        "exhale, quiet damp room, natural unprocessed",
        "A man choking on fluid and collapsing, low wet gargle fading into a long rattling wheeze, natural, no effects",
        "Last agonized breath: weak low groan dissolving into wet bubbling and a thin rasping exhale, close",
    ],
    "zombie_scream": [
        "Real woman screaming in raw hysterical rage, hoarse voice cracking and tearing, long, echoing in a large "
        "concrete stairwell, field recording",
        "Deranged feral woman shrieking, ragged broken voice with wet gargle, aggressive and unhinged, concrete tunnel "
        "echo, natural",
        "Red fox scream mixed with a hoarse human shriek, piercing and animalistic, long tunnel reverb",
    ],
    "runner_shriek_a": [
        "Man screaming in feral rage while charging down a concrete tunnel, hoarse ragged animalistic, getting louder, "
        "natural echo, real recording",
        "Terrifying rabid creature shriek, wet raspy throat, aggressive rising screech then snarl, long concrete "
        "tunnel reverb",
        "Enraged hoarse screech like a wild animal and a man at once, savage and violent, echoing underground",
    ],
    "runner_shriek_b": [
        "Hoarse gargling raspy screech of a rabid man lunging, shredded voice, wet short bursts of snarling, tunnel "
        "echo",
        "Dry rasping hiss-scream escalating into a savage bark, feral and aggressive, echoing corridor",
        "Furious raccoon-like screeching snarl from a human throat, rattling and wet, underground echo",
    ],
    "runner_pant": [
        "Frantic very fast wet breathing of a rabid animal-like man, slobbering gasps and low growls between breaths, "
        "close, unprocessed",
        "Rapid ragged panting with snarling and saliva, an enraged feral man running hard, wheezing throat, natural",
        "Aggressive rabid dog and man hyperventilating, fast wet snorting breaths with growls, close",
    ],
    "ambush_sting": [
        "Deep sub bass boom impact with a harsh grinding rusty metal scrape, dark horror sound design hit, short",
        "Heavy low thud, then a steel blade scraping hard along concrete, ominous impact with dark tail",
        "Low booming hit and screeching rusty iron dragged on stone, horror jump moment, no instruments",
    ],
    "door_slam_heavy": [],
    "drip": [
        "Water droplet splatting on a wet concrete floor, dull flat slap, small muffled splash, dark cave echo, no "
        "ringing",
        "Fat drop of water falling onto wet mud and stone in a sewer, soft low thwap, distant reverberant, muffled",
        "Single drip falling into water at the bottom of a deep well, low hollow plunk, long dark echo",
        "Field recording inside a wet cave: one heavy water drop hits a flat wet rock, soft deep pat, natural echo",
    ],
    "creak": [
        "Large old wooden beam creaking slowly under heavy weight, deep low wood stress groan, long, quiet stone vault "
        "with echo, real recording",
        "Slow deep ship-hull groan of straining timber and iron, low pitched stress creak, underground, reverberant",
        "Heavy old oak door frame slowly creaking and cracking under pressure, deep, close, natural recording",
    ],
    "breath": [
        "Close shaky nervous exhale of a frightened man hiding in silence, trembling breath through the mouth, real "
        "recording",
        "Slow wet raspy wheezing breath heard from the dark, one rattling inhale and exhale, faint room echo",
        "A sick person breathing slowly with a wet throat rattle, quiet, eerie, natural recording",
    ],
    "groan": [
        "Heavy thick steel bar latch slowly grinding open on a massive iron door, deep metal on metal groan, low "
        "rumble, loud heavy clunk, stone echo",
        "Huge rusty iron bolt dragged back, low heavy grinding and a deep clank, resonant stone chamber",
        "Massive rusted iron lever moving under strain, deep metallic groaning and a heavy thunk, dungeon",
    ],
    "chain": [
        "Very heavy anchor chain being dragged over a stone floor, deep slow thunking links, low weighty metal, big "
        "stone chamber reverb",
        "Massive thick iron winch chain turning slowly, heavy deep clunks and rattles, low frequency, cavernous",
        "Ship anchor chain paying out slowly, enormous heavy iron links clunking, deep and reverberant",
    ],
    "door": [
        "Huge heavy iron gate slowly dragging across a stone floor, deep grinding rumble of metal, ending in a heavy "
        "low clunk, cavernous reverb",
        "Massive steel prison sliding door rolling open on a rusty track, heavy low rumble and grinding, deep clank at "
        "the end",
        "Very heavy metal door scraping open on concrete, low growling grind, rusty weight, dungeon echo",
    ],
    "slam": ["Massive steel vault door slamming shut, huge deep boom, long concrete reverb"],
    "pipe_bang": [
        "Distant hollow thud on a big metal pipe far down a tunnel, muffled low gong-like clunk, very long dark reverb",
        "A large iron drain pipe struck once, heard from far away through concrete, dull resonant knock, long echo",
        "Far off in a sewer something heavy hits a steel pipe once, deep hollow clang, muffled and echoing",
    ],
    "stalker_scrape": [
        "Fingernails slowly scratching on rough wet concrete, close gritty scratching, slow deliberate strokes, quiet",
        "A rusty metal tool dragged slowly across a gritty stone floor, one long rough scraping stroke, quiet dark room",
        "Slow scratching on a damp stone wall, nails and grit, intermittent, eerie silence, natural recording",
    ],
}

# Creature-design wording (layers, wetness, room). Single "realistic human" prompts were consistently heard as an
# actor in a booth; these are appended so the earlier variants keep their cache keys.
_GROWL = [
    "Ravenous ghoul growling and snarling with wet gnashing, deep resonant throat, echoing dungeon, horror movie "
    "creature",
    "Wet raspy hissing breath with a clicking gurgling throat, an infected predator waiting in the dark, close, horror "
    "game",
    "Slavering infected beast breathing heavily with a threatening snarl, spit and phlegm, stone corridor echo",
    "Low menacing zombie snarl with wet teeth and ragged breath, survival horror game enemy, high quality",
    "Feral undead moan rising into a hungry wet growl, echo in a dark concrete hallway",
]
_SNARL = [
    "Ferocious monster attack: explosive deep roar-snarl with wet snapping jaws, layered beast and man, big dark "
    "reverb",
    "Zombie attack snarl, sudden aggressive wet biting hiss-roar, survival horror enemy strike, high quality",
    "Rabid creature lunges and snaps: raspy screeching snarl with wet gnashing teeth, echo",
    "Savage undead bite attack, loud guttural snarl with a wet chomp, survival horror",
]
_SHRIEK = [
    "Terrifying inhuman screech layered with animal shrieks and a deep guttural roar, huge tunnel echo, cinematic "
    "horror creature design",
    "Inhuman feral creature shriek, raspy wet tearing screech with gurgling snarl, long dark tunnel echo, horror game",
    "Horrifying mutant charge screech, high raspy cry cracking into savage snarls, reverberant sewer",
    "Demonic ghoul shriek, tearing raspy scream with a low growling undertone, long cavern reverb",
]
ALTS["zombie_growl_a"] += _GROWL
ALTS["zombie_growl_b"] += _GROWL
ALTS["zombie_attack_snarl_a"] += _SNARL
ALTS["zombie_attack_snarl_b"] += _SNARL
ALTS["runner_shriek_a"] += _SHRIEK
ALTS["runner_shriek_b"] += _SHRIEK
ALTS["zombie_scream"] += [
    "Terrifying inhuman female screech layered with a deep guttural roar and animal shriek, huge echo, cinematic "
    "horror creature design",
    "Possessed woman creature wailing shriek, tearing and gargling, layered voices, long reverb",
    _SHRIEK[1], _SHRIEK[2],
]
ALTS["zombie_pounce"] += [
    "Feral creature pounce attack: sudden raspy screech and snarl with a whoosh and body impact, echoing tunnel, "
    "horror game",
    "Inhuman leaping screech-roar, layered animal and man, wet, sudden, cave echo",
    _SNARL[2], _SHRIEK[0],
]
_PAIN = [
    "Creature hurt yelp, wet guttural grunt-snarl, short, horror game enemy damage sound",
    "Short infected monster pain screech with a wet gurgle, survival horror",
    "Zombie hit reaction, brief wet choking grunt and hiss, horror game",
    "Wounded ghoul short rasping snarl of pain, wet, dungeon echo",
]
ALTS["zombie_pain_a"] += _PAIN
ALTS["zombie_pain_b"] += _PAIN
ALTS["zombie_death"] += [
    "Monster death: long gurgling dying groan with wet bubbling and a final rattling exhale, cave echo, horror game "
    "creature",
    "Infected creature collapsing and dying, choking wet roar sinking into a gurgle",
    "Zombie death sound, throaty wet moan fading into a death rattle, survival horror game",
    "Dying ghoul, wet strangled screech falling to a bubbling sigh, echoing crypt",
]
ALTS["zombie_grab"] += [
    "Zombie grabs a victim: violent cloth struggle with aggressive wet snarling and chomping, horror game",
    "Creature seizing prey, heavy fabric impact, vicious gurgling snarls, close and frantic",
    _SNARL[0], _SNARL[3],
]
ALTS["runner_pant"] += [
    "Rabid creature panting rapidly while running, wet snarling breaths, horror game",
    "Frantic monster hyperventilating, fast raspy wet inhales and growling exhales, echo",
    "Infected sprinter gasping and snarling in quick rhythm, slobbering, survival horror",
    "Werewolf rapid heavy panting with wet growls, close, stone corridor",
]

ALTS["creak"] += [
    "One long slow creak of a huge old wooden beam bending, continuous deep groaning wood, cave reverb",
    "Slow sustained groaning of a heavy wooden ship hull under pressure, deep and eerie, long",
    "Old rusty heavy iron structure slowly groaning under weight, long continuous low metal stress moan, large "
    "concrete hall reverb",
    "Heavy dungeon door hinge creaking very slowly, one long deep groan, stone echo",
]
ALTS["stalker_scrape"] += [
    "One single very long slow scrape of a fingernail across rough concrete, quiet, eerie, close",
    "A metal blade tip dragged very slowly along a stone floor, one continuous gritty scrape, dark room reverb",
    "Slow dragging scrape of an iron hook on concrete, long and deliberate with pauses, echoing corridor",
    "Something slowly clawing the other side of a stone wall, long slow scratches, muffled and creepy",
]
ALTS["zombie_grab"] += [
    "Zombie bite attack grabbing its victim: loud aggressive growling and wet chewing snarls with clothes rustling, "
    "violent, horror game",
    "Monster seizes and mauls: thrashing fabric, deep snarling roar and snapping teeth, intense, cinematic horror",
]
ALTS["stalker_scrape"] += [
    "Slowly dragging a metal shovel across a concrete floor, one long continuous gritty scrape, echoing basement",
    "Someone slowly drags a heavy iron pipe along a wet stone floor in a tunnel, long grinding scrape, pauses",
    "A knife blade scraping slowly along a rough brick wall, two long deliberate strokes, quiet room echo",
    "Heavy stone slab slowly sliding and scraping over a stone floor, low gritty drag, cave",
    "Footsteps stop, then a steel hook is dragged slowly and gratingly along the concrete, horror game",
]
ALTS["stalker_scrape"] += [
    "Slow single scrape of a rock across rough concrete floor, then another, quiet cave echo",
]
# Short vocals kept failing as "too brief / distorted / pitch-processed". Wording taken from the takes that passed
# every listen (layers + long tunnel echo), requested longer; per variant, so earlier takes keep their cache keys.
VARIANT_DUR: dict[str, dict[int, float]] = {}


def _more(name, dur, *prompts):
    for text in prompts:
        VARIANT_DUR.setdefault(name, {})[len(ALTS[name]) + 1] = dur
        ALTS[name].append(text)


_D = ", huge tunnel echo, cinematic horror creature design"
for _n in ("zombie_growl_a",):
    _more(_n, 3.5, "Terrifying inhuman creature growl layered with a wet gurgling throat and deep animal rumble" + _D,
          "Possessed ghoul snarling and gurgling slowly, layered voices, long cavern reverb")
for _n in ("zombie_attack_snarl_a", "zombie_attack_snarl_b"):
    _more(_n, 2.2, "Terrifying inhuman attack snarl layered with a savage animal roar and wet jaw snap" + _D,
          "Demonic ghoul attack screech with a deep snarling undertone, long cavern reverb",
          "Enraged creature lunges to bite: layered roar, hiss and wet gurgle, reverberant sewer, horror creature design")
_more("zombie_grab", 2.2,
      "Terrifying creature seizes its prey: layered inhuman snarls and wet gnashing with a heavy struggle impact" + _D,
      "Demonic ghoul grabs and mauls with deep snarling and tearing screeches, long cavern reverb")
_more("zombie_pounce", 2.2,
      "Terrifying inhuman creature leaps with a rising screech into a savage roar" + _D,
      "Demonic ghoul lunge shriek, tearing raspy scream with a deep growling undertone, long cavern reverb")
for _n in ("zombie_pain_a", "zombie_pain_b"):
    _more(_n, 1.8, "Inhuman creature cries out in pain, layered wet snarl and yelp" + _D,
          "Demonic ghoul wounded cry with a low gurgling undertone, long cavern reverb")
_more("zombie_death", 3.5,
      "Terrifying inhuman creature death cry: a dying shriek sinking into a wet gurgling groan" + _D,
      "Demonic ghoul dying wail with a low gurgling undertone fading away, long cavern reverb")
_more("stalker_scrape", 4.0,
      "Long claws slowly scraping a stone tunnel wall, layered grit and thin metal" + ", huge tunnel echo, cinematic "
      "horror sound design",
      "Slow eerie metallic scraping approaching in a flooded stone tunnel, long cavern reverb, horror sound design")
# Sibling winners borrowed for the clips still failing, plus a second round of wording.
_more("zombie_attack_snarl_a", 2.2, "Vicious wolverine-like snarling attack from a deep human throat, wet, ferocious, "
      "one burst, long tunnel echo", "Terrifying inhuman creature leaps with a rising screech into a savage roar" + _D,
      "Demonic ghoul lunge snarl, tearing raspy roar with a deep growling undertone, long cavern reverb")
_more("zombie_pain_a", 1.8, "Short wet raspy hiss and choked snarl of an infected man flinching from a hit, low hoarse "
      "throat, blood in the mouth, long tunnel echo", "Wounded creature screeching snarl, wet and furious, layered, long "
      "cavern reverb, horror creature design", "Terrifying inhuman creature recoils with a raspy shriek and deep growl" + _D)
_more("zombie_death", 3.5, "Terrifying inhuman screech layered with animal shrieks and a deep guttural roar, dying away "
      "into a gurgle" + _D, "Possessed ghoul final wail, multiple layered voices fading into wet rattling breath, long "
      "cavern reverb", "Monster slain: deep anguished roar that breaks into choking gurgles and silence, big cave reverb")
_more("zombie_grab", 2.2, "Terrifying inhuman screech layered with animal shrieks and a deep guttural roar as a creature "
      "attacks, wet jaw snaps" + _D, "Possessed ghoul attacking at close range, frenzied layered snarls and screeches, "
      "long cavern reverb")
# pain_b's winning wording at its original length, for pain_a
_more("zombie_pain_a", 1.5, "Short wet raspy hiss and choked snarl of an infected man flinching from a hit, low hoarse "
      "throat, blood in the mouth, realistic, dry")
_more("zombie_pain_a", 1.5, "Vicious wolverine-like snarling yelp from a deep human throat, wet, hurt and furious, one burst")
_more("chain", 3.0, "Thick heavy iron chain slowly hauled over a stone ledge, dull weighty clunks, dark cellar reverb, field recording")
# Treatment for those clips: more room, a longer tail, and much less limiting.
REV_OVERRIDE = {
    "zombie_growl_a": (1.3, -10.0, 3600), "zombie_attack_snarl_a": (1.3, -10.0, 3800),
    "zombie_attack_snarl_b": (1.3, -10.0, 3800), "zombie_grab": (1.0, -11.0, 3600), "zombie_pounce": (1.4, -9.0, 3800),
    "zombie_pain_a": (1.1, -10.0, 3600), "zombie_pain_b": (1.1, -10.0, 3600), "zombie_death": (1.4, -10.0, 3600),
}
CAP_OVERRIDE = {"zombie_growl_a": 3.8, "zombie_attack_snarl_a": 2.4, "zombie_attack_snarl_b": 2.4, "zombie_grab": 2.4,
                "zombie_pounce": 2.5, "zombie_pain_a": 1.7, "zombie_pain_b": 1.7, "zombie_death": 3.8}
RMS_OVERRIDE = {"zombie_growl_a": -15.0, "zombie_attack_snarl_a": -14.0, "zombie_attack_snarl_b": -14.0,
                "zombie_grab": -14.0, "zombie_pounce": -14.0, "zombie_pain_a": -14.0, "zombie_pain_b": -14.0,
                "zombie_death": -15.0}
# Longer requests for the two sustained sounds so they are not cut short.
BY = {_s["name"]: _s for _s in SPECS}
BY["creak"]["dur"] = 4.0
BY["stalker_scrape"]["dur"] = 4.0
for _n in ("drip", "creak", "chain"):
    BY[_n]["pick"] = "m0"
BY["stalker_scrape"]["pick"] = "m0"  # NOT PASSING the audit (about 100 candidates tried); closest to the brief

# Foley beds and composite takes ("m0", "m1" ...): a creature take that already passed, over struggle foley.
LAYER_PROMPTS = {
    "struggle": "Violent physical struggle, heavy jacket fabric grabbed and yanked, buckles rattling, body bumps, "
                "foley",
}
MIXES = {
    # each entry: [(source, take, gain dB, offset s), ...]; a source is a spec name or "layer:<name>"
    "zombie_grab": [
        [("zombie_attack_snarl_b", (5, 0), 0.0, 0.06), ("layer:struggle", 0, -5.0, 0.0)],
        [("zombie_attack_snarl_b", (2, 1), 0.0, 0.06), ("layer:struggle", 1, -5.0, 0.0)],
        [("zombie_growl_b", (3, 1), 0.0, 0.05), ("layer:struggle", 0, -4.0, 0.0)],
        [("zombie_attack_snarl_a", (1, 0), 0.0, 0.05), ("layer:struggle", 1, -4.0, 0.0)],
    ],
}

# A slow scrape never came out of the model (every take was a brisk rhythmic scrub), so it is built: grains of a real
# friction take are stretched into separate slow drags with stick-slip unevenness.  strokes: (start s, length s, gain)
def _drag(source, take, strokes, lp, seed=11):
    return {"drag": (source, take), "strokes": strokes, "lp": lp, "seed": seed}


_THREE = [(0.0, 0.9, 0.7), (1.15, 1.2, 1.0), (2.6, 0.8, 0.55)]
_UNEVEN = [(0.0, 1.25, 0.8), (1.75, 1.45, 1.0)]
MIXES["stalker_scrape"] = [
    _drag("stalker_scrape", (1, 1), _THREE, 4500),
    _drag("stalker_scrape", (1, 1), _UNEVEN, 4500, seed=23),
    _drag("stalker_scrape", (1, 1), [(0.0, 1.0, 0.65), (1.4, 1.5, 1.0), (3.15, 0.55, 0.4)], 5200, seed=37),
]

# grab composites from vocals that hold up on their own, over quieter struggle foley (appended: m4...)
MIXES["zombie_grab"] += [
    [("zombie_attack_snarl_a", (11, 0), 0.0, 0.04), ("layer:struggle", 0, -9.0, 0.0)],
    [("zombie_attack_snarl_a", (11, 2), 0.0, 0.04), ("layer:struggle", 1, -9.0, 0.0)],
    [("zombie_attack_snarl_b", (2, 1), 0.0, 0.04), ("layer:struggle", 0, -10.0, 0.0)],
    [("zombie_pounce", (9, 1), 0.0, 0.03), ("layer:struggle", 1, -10.0, 0.0)],
    [("zombie_growl_a", (4, 0), 0.0, 0.04), ("layer:struggle", 0, -9.0, 0.0)],
]
# zombie_pain_a: short single vocals never held up over repeat listens; this is the onset of a verified snarl take that
# no other clip uses.
MIXES["zombie_pain_a"] = [
    {"cut": ("zombie_attack_snarl_a", (11, 2)), "seconds": 1.15, "master": {"fo": 260, "lead_db": -26.0, "max_s": 1.6}},
]

# Tape-slowed / re-filtered takes. Each of these passed five of five listens where no straight take held up.
# drip: a real drop-in-a-well take at 70 % speed (nothing above 900 Hz: the ping is gone).
# creak: an unused latch-groan take at 80 % speed.  chain: a heavy-chain take with the clink rolled off.
MIXES["drip"] = [{"slow": ("drip", (3, 0)), "ratio": (10, 7), "master": {"lp": 2200.0, "max_s": 2.2}}]
MIXES["creak"] = [{"slow": ("groan", (2, 1)), "ratio": (5, 4), "master": {"lp": 5000.0}}]
MIXES["chain"] = [{"slow": ("chain", (len(ALTS["chain"]), 3)), "ratio": (1, 1), "master": {"lp": 3000.0}}]

# (reverb time s, wet level dB under the dry, damping low-pass Hz): the underground room the dry takes lack.
# Baked into the file because web sample playback skips bus effects.
ROOM_VOICE = (0.8, -12.0, 3600)
ROOM_FERAL = (1.4, -9.0, 3800)
ROOM_TUNNEL = (1.5, -9.0, 3000)
REV = {
    "zombie_growl_a": ROOM_VOICE, "zombie_growl_b": ROOM_VOICE, "zombie_attack_snarl_a": ROOM_VOICE,
    "zombie_attack_snarl_b": ROOM_VOICE, "zombie_grab": (0.5, -15.0, 3600), "zombie_pounce": ROOM_VOICE,
    "zombie_pain_a": (0.6, -13.0, 3600), "zombie_pain_b": (0.6, -13.0, 3600), "zombie_death": ROOM_VOICE,
    "zombie_scream": ROOM_FERAL, "runner_shriek_a": ROOM_FERAL, "runner_shriek_b": ROOM_FERAL,
    "runner_pant": (0.5, -15.0, 3600), "ambush_sting": (1.6, -10.0, 2600), "door_slam_heavy": (1.8, -12.0, 3000),
    "drip": (1.6, -6.0, 1800), "creak": ROOM_TUNNEL, "breath": (0.9, -12.0, 3200), "groan": ROOM_TUNNEL,
    "chain": ROOM_TUNNEL, "door": ROOM_TUNNEL, "slam": (1.8, -11.0, 2800), "pipe_bang": (2.2, -4.0, 2200),
    "stalker_scrape": (1.2, -10.0, 3200),
}
# total length caps in seconds including the room tail (4.4 s is still under 200 KB)
CAP = {
    "zombie_growl_a": 3.0, "zombie_growl_b": 3.0, "zombie_attack_snarl_a": 1.8, "zombie_attack_snarl_b": 1.8,
    "zombie_grab": 1.7, "zombie_pounce": 1.7, "zombie_pain_a": 1.2, "zombie_pain_b": 1.2, "zombie_death": 2.8,
    "zombie_scream": 3.2, "runner_shriek_a": 2.8, "runner_shriek_b": 2.6, "runner_pant": 2.7, "ambush_sting": 3.2,
    "door_slam_heavy": 3.8, "drip": 2.2, "creak": 4.0, "breath": 2.4, "groan": 3.4, "chain": 3.2, "door": 3.6,
    "slam": 3.4, "pipe_bang": 3.8, "stalker_scrape": 4.0,
}
# Second round: the yes/no brief question alone let a "pant" that is heard as a scream through, so these were
# re-made and picked on blind source identification as well.  Appended after MIXES so earlier indices stay put.
_more("runner_pant", 2.5,
      "Very fast heavy panting of a man sprinting, rapid in and out gasps with a wet snarl in the throat, rabid and "
      "aggressive, close, breathing only, no screaming",
      "Rapid ragged breathing through clenched teeth with spit and a low growl on every exhale, feral predator "
      "running, no screaming, no words",
      "Rabid animal panting fast and hard, wet slobbering breaths with deep growling undertone, ominous tunnel echo, "
      "breaths only",
      "Aggressive hyperventilating creature, quick rhythmic wet rasping gasps, guttural menacing horror, no scream")
_more("creak", 4.0,
      "Wooden floorboard creaking slowly and loudly, long drawn out wood creak, deep, close recording",
      "Old wooden ship creaking, slow deep timber creaks and wood fibres cracking, dark hollow room",
      "A thick wooden beam under a heavy load, slow wood stress creaking, several long creaks, stone cellar",
      "Heavy old tree trunk creaking and splintering slowly under strain, deep woody creaks, echo")
_more("chain", 3.0,
      "Heavy iron chain links clanking slowly one by one onto a stone floor, deep weighty metal, dungeon reverb",
      "Large thick rusty chain rattling slowly, heavy clunking links, low pitched, stone chamber")
MIXES["chain"] += [{"slow": ("chain", t), "ratio": r, "master": {"lp": 3800.0}}
                   for t, r in (((2, 0), (4, 3)), ((2, 1), (4, 3)), ((3, 0), (10, 7)), ((4, 3), (4, 3)))]
MIXES["runner_pant"] = [[("runner_pant", t, 0.0, 0.0), (bed, take, g, 0.0)]
                        for t, bed, take, g in (((6, 1), "zombie_growl_a", (4, 0), -10.0),
                                                ((3, 1), "zombie_attack_snarl_a", (11, 0), -9.0),
                                                ((1, 1), "zombie_growl_b", (3, 1), -9.0))]

# Breathing takes read as breathing but dry and human on their own: a quiet growl bed and a longer tunnel tail.
MIXES["runner_pant"] += [{"layers": [("runner_pant", t, 0.0, 0.0), (bed, take, g, 0.0)],
                          "master": {"rev": rev, "lp": lp, "max_s": 2.7}}
                         for t, bed, take, g, rev, lp in (
                             ((6, 1), "zombie_growl_a", (4, 0), -15.0, (1.1, -9.0, 3400), 6500.0),
                             ((3, 1), "zombie_growl_a", (4, 0), -16.0, (1.2, -8.0, 3200), 5500.0),
                             ((10, 1), "zombie_growl_b", (3, 1), -14.0, (1.1, -9.0, 3400), 6000.0),
                             ((10, 0), "zombie_attack_snarl_a", (11, 0), -16.0, (1.2, -9.0, 3400), 6000.0),
                             ((1, 1), "zombie_growl_a", (4, 0), -13.0, (1.3, -8.0, 3200), 5000.0),
                             ((0, 1), "zombie_growl_b", (3, 1), -14.0, (1.2, -8.0, 3200), 5000.0))]
# creak: other latch / door groans tape-slowed, since no straight take is heard as a creaking structure
MIXES["creak"] += [{"slow": (n, t), "ratio": r, "master": {"lp": lp}}
                   for n, t, r, lp in (("creak", (8, 0), (4, 3), 4500.0), ("creak", (10, 1), (4, 3), 4500.0),
                                       ("creak", (5, 0), (1, 1), 5000.0), ("creak", (9, 0), (5, 4), 4500.0),
                                       ("door", (3, 0), (4, 3), 4000.0), ("creak", (11, 0), (1, 1), 6000.0))]
MIXES["chain"] += [{"slow": ("chain", t), "ratio": r, "master": {"lp": lp}}
                   for t, r, lp in (((5, 0), (3, 2), 4000.0), ((5, 1), (3, 2), 4000.0), ((2, 0), (5, 3), 5000.0),
                                    ((3, 0), (4, 3), 5500.0), ((6, 0), (1, 1), 4500.0), ((1, 0), (4, 3), 4500.0))]

# Half speed is what takes the keys-and-coins brightness off the takes that are plainly heard as chain.
MIXES["chain"] += [{"slow": ("chain", t), "ratio": r, "master": {"lp": lp}}
                   for t, r, lp in (((2, 0), (2, 1), 4000.0), ((2, 1), (2, 1), 4000.0), ((3, 0), (9, 5), 4500.0),
                                    ((1, 0), (5, 3), 4500.0), ((4, 3), (9, 5), 4500.0))]
MIXES["runner_pant"] += [{"slow": ("runner_pant", t), "ratio": (1, 1), "master": {"rev": (1.2, -7.0, 3600), "lp": 7000.0}}
                         for t in ((6, 1), (10, 0), (10, 1), (3, 1))]

# "No slam, no impact": the creak also plays when a door is eased open quietly.
_more("creak", 4.0,
      "Old heavy wooden door creaking open very slowly, one long deep creak, no slam, no impact, dark stone room echo",
      "Slow deep wooden creak of an old floor beam bending under weight, one long creak, no impacts, no bangs, cellar",
      "Rusty heavy iron hinge groaning very slowly, long low pitched creak, no slam, no impact, concrete vault echo",
      "Long slow creaking of old timber, woody stick slip creaks, deep and quiet, no bangs, large dark room")

# Short plain wordings: the long scene descriptions came back as slams and groaning monsters.
_more("creak", 3.0, "Creaking wooden door", "Wood creaking slowly", "Creaky old floorboard", "Old wooden ship creaking")

# The one take heard as a creaking door, slowed to take the comic edge off.
MIXES["creak"] += [{"slow": ("creak", (16, 2)), "ratio": r, "master": {"lp": lp}}
                   for r, lp in (((5, 4), 5000.0), ((3, 2), 4000.0), ((5, 3), 3500.0), ((2, 1), 4000.0))]

# The slowed latch groan again with its attack faded away, so there is no impact to hear as a slam.
MIXES["creak"] += [{"slow": (n, t), "ratio": r, "master": {"lp": lp, "fi": fi}}
                   for n, t, r, lp, fi in (("groan", (2, 1), (5, 4), 5000.0, 700), ("groan", (2, 1), (5, 4), 2500.0, 1200),
                                           ("creak", (16, 2), (5, 4), 3000.0, 350), ("creak", (5, 0), (1, 1), 5000.0, 600),
                                           ("door", (3, 0), (5, 4), 3500.0, 900))]

# The brief's yes/no question passed a "pant" that is heard blind as a scream and a "pipe bang" heard as a synth hit, so
# these are picked on the identify command too.  runner_pant is heard as breathing but mostly fails the "feral" question.
# creak (still m0) passes the question yet is heard as a heavy door; MIXES["creak"][13] is heard as a creaking door but
# fails the question as comic.
for _n, _p in (("runner_pant", "v6t1"), ("pipe_bang", "v2t1"), ("slam", "v0t1"), ("chain", "v1t0")):
    BY[_n]["pick"] = _p

for _s in SPECS:
    _s["prompts"] = [_s["prompt"]] + ALTS.get(_s["name"], [])
    _s["rev"] = REV.get(_s["name"])
    _s["rev"] = REV_OVERRIDE.get(_s["name"], _s["rev"])
    _s["max_s"] = CAP_OVERRIDE.get(_s["name"], CAP[_s["name"]])
    _s["rms"] = RMS_OVERRIDE.get(_s["name"], _s["rms"])

BY_NAME = {s["name"]: s for s in SPECS}
# zombie_growl.wav is the loader's third-choice fallback and has always been the same recording as growl_a.
COPIES = {AUDIO + "zombie_growl.wav": "zombie_growl_a"}


# ---- keys ------------------------------------------------------------------------------------------------------------

def read_key(env_name, *parts):
    v = os.environ.get(env_name, "").strip()
    if v:
        return v
    p = pathlib.Path(os.environ["LOCALAPPDATA"]).joinpath(*parts)
    return p.read_text(encoding="utf-8-sig").strip()


# ---- ElevenLabs ------------------------------------------------------------------------------------------------------

def dur_of(s, v):
    return VARIANT_DUR.get(s["name"], {}).get(v, s["dur"])


def raw_path(s, take):
    """take = (prompt variant, attempt), or ("m", n) for a composite."""
    v, t = take
    if v == "m":
        h = hashlib.sha1(repr(MIXES[s["name"]][t]).encode()).hexdigest()[:10]
        return CACHE / "raw" / f"{s['name']}__m{t}__{h}.wav"
    h = hashlib.sha1(f"{s['prompts'][v]}|{dur_of(s, v)}|{s['influence']}|{t}".encode()).hexdigest()[:10]
    tag = f"t{t}" if v == 0 else f"v{v}t{t}"
    return CACHE / "raw" / f"{s['name']}__{tag}__{h}.mp3"


def take_path(s, take):
    return CACHE / "takes" / (raw_path(s, take).stem + ".wav")


def layer_path(name, take, key):
    s = dict(name="layer_" + name, prompts=[LAYER_PROMPTS[name]], dur=3.0, influence=INFLUENCE)
    p = CACHE / "layers" / f"{name}__t{take}.mp3"
    if not p.is_file():
        tmp = fetch(s, (0, take), key)
        p.parent.mkdir(parents=True, exist_ok=True)
        tmp.replace(p)
    return p


def stretch(x, seconds, seed, grain=0.09, hop=0.018):
    """Granular time stretch (for noise-like friction only: grains are re-spaced, nothing is pitched)."""
    rng = np.random.default_rng(seed)
    n, h, total = int(grain * SR), int(hop * SR), int(seconds * SR)
    y, norm, w = np.zeros(total + n), np.zeros(total + n), np.hanning(n)
    for o in range(0, total, h):
        pos = int(o / total * max(1, len(x) - n)) + int(rng.integers(-int(0.012 * SR), int(0.012 * SR)))
        seg = x[int(np.clip(pos, 0, max(0, len(x) - n))):][:n]
        y[o:o + len(seg)] += seg * w[:len(seg)]
        norm[o:o + n] += w
    return y[:total] / np.maximum(norm[:total], 0.5)


def build_drag(s, take, key, recipe):
    x = decode(fetch(BY_NAME[recipe["drag"][0]], recipe["drag"][1], key))
    x = x - x.mean()
    e = env_rms(x)
    x = x[int(np.argmax(e >= e.max() * 0.06)): len(e) - int(np.argmax(e[::-1] >= e.max() * 0.06))]
    x /= np.abs(x).max() + 1e-9
    y = np.zeros(int(max(at + d for at, d, _ in recipe["strokes"]) * SR) + 1)
    for k, (at, d, gain) in enumerate(recipe["strokes"]):
        g = stretch(x, d, recipe["seed"] + k)
        t = np.linspace(0.0, 1.0, len(g))
        env = np.minimum(1.0, t / 0.18) * np.minimum(1.0, (1.0 - t) / 0.3)
        env *= 0.75 + 0.25 * np.sin(2 * math.pi * (2.3 * t * d + k))
        i = int(at * SR)
        y[i:i + len(g)] += g * env * gain
    y = signal.sosfiltfilt(signal.butter(4, recipe["lp"], "lowpass", fs=SR, output="sos"), y)
    y = signal.sosfiltfilt(signal.butter(2, 120, "highpass", fs=SR, output="sos"), y)
    out = raw_path(s, take)
    write_wav(out, y * 0.84 / (np.abs(y).max() + 1e-12))
    return out


def build_cut(s, take, key, recipe):
    x = decode(fetch(BY_NAME[recipe["cut"][0]], recipe["cut"][1], key))
    onset = int(np.argmax(np.abs(x) > 0.1 * np.abs(x).max()))
    x = x[: onset + int((recipe["seconds"] + 0.15) * SR)]
    out = raw_path(s, take)
    write_wav(out, x * 0.84 / (np.abs(x).max() + 1e-12))
    return out


def take_spec(s, take):
    """The spec a take is mastered with (a composite may override a few settings)."""
    recipe = MIXES[s["name"]][take[1]] if take[0] == "m" else {}
    return dict(s, **recipe.get("master", {})) if isinstance(recipe, dict) else s


def build_mix(s, take, key):
    recipe = MIXES[s["name"]][take[1]]
    if isinstance(recipe, dict) and "cut" in recipe:
        return build_cut(s, take, key, recipe)
    if isinstance(recipe, dict) and "slow" in recipe:
        x = decode(fetch(BY_NAME[recipe["slow"][0]], recipe["slow"][1], key))
        up, down = recipe["ratio"]
        if up != down:
            x = signal.resample_poly(x, up, down)
        out = raw_path(s, take)
        write_wav(out, x * 0.84 / (np.abs(x).max() + 1e-12))
        return out
    if isinstance(recipe, dict) and "layers" in recipe:
        recipe = recipe["layers"]
    elif isinstance(recipe, dict):
        return build_drag(s, take, key, recipe)
    parts, total = [], 0
    for source, src_take, gain_db, offset in recipe:
        if source.startswith("layer:"):
            path = layer_path(source[6:], src_take, key)
        else:
            path = fetch(BY_NAME[source], src_take, key)
        x = decode(path)
        x = x - x.mean()
        e = env_rms(x)
        x = x[int(np.argmax(e >= e.max() * 0.05)):] / (np.abs(x).max() + 1e-12)
        at = int(offset * SR)
        parts.append((x * 10 ** (gain_db / 20), at))
        total = max(total, at + len(x))
    y = np.zeros(total)
    for x, at in parts:
        y[at:at + len(x)] += x
    y *= 0.84 / (np.abs(y).max() + 1e-12)
    out = raw_path(s, take)
    write_wav(out, y)
    return out


def fetch(s, take, key):
    p = raw_path(s, take)
    if p.is_file():
        return p
    if take[0] == "m":
        return build_mix(s, take, key)
    body = json.dumps({"text": s["prompts"][take[0]], "duration_seconds": dur_of(s, take[0]),
                       "prompt_influence": s["influence"], "model_id": "eleven_text_to_sound_v2"}).encode()
    for attempt in range(6):
        req = urllib.request.Request("https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
                                     data=body, method="POST",
                                     headers={"xi-api-key": key, "Content-Type": "application/json",
                                              "Accept": "audio/mpeg"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                data = r.read()
            break
        except urllib.error.HTTPError as e:
            detail = e.read()[:300].decode("utf-8", "replace")
            if e.code in (429, 500, 502, 503) and attempt < 5:
                time.sleep(4 * (attempt + 1))
                continue
            raise RuntimeError(f"ElevenLabs HTTP {e.code} for {s['name']}: {detail}") from None
        except (urllib.error.URLError, TimeoutError):
            if attempt == 5:
                raise
            time.sleep(4 * (attempt + 1))
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(data)
    return p


# ---- mastering -------------------------------------------------------------------------------------------------------

def decode(path):
    p = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR),
                        "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(p.stdout, dtype=np.float32).astype(np.float64)


def env_rms(x, ms=5.0):
    w = max(1, int(SR * ms / 1000))
    return np.sqrt(np.maximum(ndimage.uniform_filter1d(x * x, w, mode="constant"), 0.0) + 1e-20)


def active_rms_db(x):
    e = env_rms(x, 20)
    m = e > e.max() * 10 ** (-30 / 20)
    return 20 * math.log10(math.sqrt(float(np.mean(x[m] ** 2))) + 1e-12)


def limit(x, ceil, look_ms=4.0, release_ms=80.0):
    """Look-ahead peak limiter: the gain is always <= what each sample needs, so nothing clips or saturates."""
    need = np.minimum(1.0, ceil / (np.abs(x) + 1e-12))
    n = max(1, int(SR * look_ms / 1000))
    g = ndimage.minimum_filter1d(need, 2 * n + 1)
    a = math.exp(-1.0 / (release_ms / 1000 * SR))
    out = np.empty_like(g)
    prev = 1.0
    for i, v in enumerate(g):
        prev = v if v < prev else a * prev + (1 - a) * v
        out[i] = prev
    return x * ndimage.uniform_filter1d(out, n)


def room(x, rt, wet_db, damp_hz):
    """Concrete-room tail: early slap reflections plus a damped, exponentially decaying noise response (seeded)."""
    rng = np.random.default_rng(5)
    n = int(rt * SR)
    h = rng.standard_normal(n) * np.exp(-6.9 * np.arange(n) / SR / rt)
    h = signal.sosfilt(signal.butter(2, damp_hz, "lowpass", fs=SR, output="sos"), h)
    for ms, a in ((7, 3.0), (13, -2.2), (22, 1.8), (31, -1.3), (47, 1.0)):
        h[int(ms / 1000 * SR)] += a
    h = np.concatenate([np.zeros(int(0.012 * SR)), h])
    h /= np.sqrt((h * h).sum())
    wet = signal.fftconvolve(x, h)
    y = wet * 10 ** (wet_db / 20) * math.sqrt(float((x * x).sum()) / (float((wet * wet).sum()) + 1e-12))
    y[: len(x)] += x
    return y


def master(x, s):
    x = x - x.mean()
    x = signal.sosfiltfilt(signal.butter(2, s["hp"], "highpass", fs=SR, output="sos"), x)
    if s["lp"]:
        x = signal.sosfiltfilt(signal.butter(4, s["lp"], "lowpass", fs=SR, output="sos"), x)
    e = env_rms(x)
    top = e.max()
    start = int(np.argmax(e >= top * 10 ** (s["lead_db"] / 20)))
    end = len(e) - int(np.argmax(e[::-1] >= top * 10 ** (-52 / 20)))
    start = max(0, start - int(0.008 * SR))
    end = min(len(x), end + int(0.08 * SR))
    x = x[start:end][: int(s["max_s"] * SR)].copy()
    x[-int(0.04 * SR):] *= np.linspace(1.0, 0.0, int(0.04 * SR))
    x /= np.abs(x).max() + 1e-12
    if s["rms"] is not None:
        # raise the body of the sound toward the target, at most 6 dB into the limiter
        best = x
        for boost in np.arange(0.0, 6.5, 0.5):
            y = limit(x * 10 ** (boost / 20), 1.0)
            best = y
            if active_rms_db(y) + PEAK_DB >= s["rms"]:
                break
        x = best
    if s["rev"]:
        x = room(x, *s["rev"])
        e = env_rms(x, 20)
        end = len(e) - int(np.argmax(e[::-1] >= e.max() * 10 ** (-50 / 20)))
        x = x[: min(end, int(s["max_s"] * SR))]
    fi = max(1, int(SR * s["fi"] / 1000))
    fo = min(len(x), max(1, int(SR * s["fo"] / 1000)))
    x[:fi] *= 0.5 - 0.5 * np.cos(np.linspace(0, math.pi, fi))
    x[-fo:] *= 0.5 + 0.5 * np.cos(np.linspace(0, math.pi, fo))
    x *= 10 ** (PEAK_DB / 20) / (np.abs(x).max() + 1e-12)
    return x


def write_wav(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.round(x * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def read_wav(path):
    with wave.open(str(path), "rb") as w:
        fmt = (w.getframerate(), w.getnchannels(), w.getsampwidth())
        x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
    return fmt, x


def metrics(path):
    fmt, x = read_wav(path)
    sp = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    tot = sp.sum() + 1e-12
    # dominant frequency of the loudest 90 ms, and the share of loud frames whose strongest partial is above 900 Hz
    # (a ping or chirp shows up there; a dull drop with some splash grit does not)
    f, _, z = signal.stft(x, fs=SR, nperseg=2048, noverlap=1536)
    mag = np.abs(z)
    power = (mag ** 2).sum(0)
    loud = power > power.max() * 10 ** (-24 / 10)
    dom = f[np.argmax(mag, axis=0)]
    k = int(np.argmax(power))
    return {
        "format": fmt,
        "seconds": round(len(x) / SR, 2),
        "bytes": path.stat().st_size,
        "peak_db": round(20 * math.log10(np.abs(x).max() + 1e-12), 2),
        "rms_db": round(20 * math.log10(math.sqrt(float(np.mean(x * x))) + 1e-12), 1),
        "centroid_hz": int((sp * fr).sum() / tot),
        "over_900_pct": round(float(sp[fr > 900].sum() / tot * 100), 1),
        "over_2k_pct": round(float(sp[fr > 2000].sum() / tot * 100), 1),
        "dominant_hz": int(dom[k]),
        "high_dominant_frames_pct": round(float((dom[loud] > 900).mean() * 100), 1),
        "edge": round(float(max(abs(x[0]), abs(x[-1]))), 4),
    }


def gate_problems(s, m):
    out = []
    if m["format"] != (SR, 1, 2):
        out.append(f"format {m['format']}")
    if m["bytes"] >= MAX_BYTES:
        out.append(f"{m['bytes']} bytes")
    if m["peak_db"] > PEAK_DB + 0.05:
        out.append(f"peak {m['peak_db']}")
    if m["edge"] > 0.01:
        out.append("hard edge")
    if m["seconds"] < 0.4:
        out.append("too short")
    if s["name"] == "drip":
        if m["dominant_hz"] > 800:
            out.append(f"drip dominant {m['dominant_hz']} Hz")
        if m["over_2k_pct"] > 6:
            out.append(f"drip {m['over_2k_pct']}% over 2 kHz")
        if m["high_dominant_frames_pct"] > 5:
            out.append(f"drip {m['high_dominant_frames_pct']}% of loud frames peak above 900 Hz")
        if m["over_900_pct"] > 15:
            out.append(f"drip {m['over_900_pct']}% energy above 900 Hz")
    return out


# ---- Gemini ----------------------------------------------------------------------------------------------------------

SYSTEM = ("You are a ruthless audio director for a photorealistic found-footage survival-horror game set in a "
          "subterranean prison. You judge sound files strictly by ear. Describe only what is actually audible, never "
          "what the brief hopes for, and fail anything weak, cartoonish, synthetic or tonally wrong.")


def gemini(question, wav, key, system=None):
    env = dict(os.environ, GEMINI_API_KEY=key)
    for attempt in range(4):
        p = subprocess.run(["gemini-api", "analyze", "-i", str(wav), *(["--system", system] if system else []),
                            question], env=env,
                           capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
        if p.returncode == 0 and p.stdout.strip():
            return p.stdout.strip()
        if attempt == 3 or p.returncode == 3:
            raise RuntimeError(f"gemini-api exit {p.returncode}: {p.stderr.strip()[-400:]}")
        time.sleep(6 * (attempt + 1))


def parse_json(text):
    m = re.search(r"\{.*\}", text, re.S)
    if not m:
        raise ValueError("no JSON in reply: " + text[:200])
    return json.loads(m.group(0))


GROUP_QUESTION = {
    "zombie": "Does it sound genuinely terrifying, wet, guttural, predatory, and realistic (NOT cartoonish/"
              "monster-movie cheesy or robotic)?",
    "runner": "Does it sound truly feral, rabid, bone-chilling, aggressive, and horrifying in a dark tunnel?",
    "scare": "Is it a subtle, dark, visceral low-end horror hit with a metallic scrape (NOT cheesy violins)?",
    "tunnel": "Is it a dark, realistic subterranean sound with ZERO weird high-pitched sine-wave, chirp or beep "
              "artifacts?",
}
QUESTION = {
    "drip": "Is it subtle, dark, realistic subterranean water with ZERO weird high-pitched sine-wave/chirp/beep "
            "artifacts?",
    "creak": "Is it a realistic, uneasy, heavy structural groan (old wood or cold iron) in a dark concrete vault, "
             "with no synthetic or high-pitched artifacts?",
    "breath": "Is it a realistic, tense, unnerving human breath in pitch darkness, with no synthetic artifacts?",
    "groan": "Is it a realistic heavy rusted iron latch or steel bar groaning open, with no synthetic artifacts?",
    "chain": "Is it a realistic heavy rusted iron chain clanking in a stone chamber (not keys or coins)?",
    "door": "Is it a realistic heavy iron prison gate dragging open, with no synthetic artifacts?",
    "slam": "Is it a realistic heavy iron vault door slamming shut with a low concrete boom?",
    "door_slam_heavy": "Is it a terrifying, realistic heavy iron prison door slamming shut in a concrete tunnel?",
    "pipe_bang": "Is it an unsettling, realistic distant metallic pipe bang echoing down a dark tunnel, with no "
                 "high-pitched artifacts?",
    "stalker_scrape": "Is it a creepy, realistic slow scrape of fingernails or metal on wet concrete in the dark?",
}
MAY_BE_HIGH = ("zombie_scream", "runner_shriek_a", "runner_shriek_b", "zombie_pounce")


def ask_question(s):
    return ("This is a sound effect for a survival-horror video game. " + QUESTION.get(s["name"], GROUP_QUESTION[s["group"]])
            + ' First describe what you hear. Then reply with ONLY JSON: {"heard": str, "answer": "YES" or "NO", '
              '"score": 1-10, "high_pitched_tone_beep_or_chirp": bool, "problems": str}')


SCHEMA = ('Reply with ONLY one JSON object (no markdown) with the keys: "heard" (literal description of what is '
          'audible), "high_pitched_tone_beep_or_chirp" (bool), "synthetic_cartoon_or_robotic" (bool), '
          '"cheesy_movie_trope" (bool), "music" (bool), "intelligible_words" (bool), "artifacts" (clicks, abrupt '
          'cut-off, glitches, or "none"), "realism" (1-10), "menace" (1-10), "fit" (1-10 match to the brief), '
          '"verdict" ("PASS" or "FAIL"), "reason" (one or two sentences), "better_prompt" (a text-to-sound prompt '
          'that would fix the weaknesses).')


def judge_question(s):
    return (f"Intended in-game use: {s['brief']}\nKey question: {GROUP_QUESTION[s['group']]}\n"
            f"The clip is deliberately short. First listen, then judge honestly.\n{SCHEMA}")


def strict_question(s):
    return (f"Intended in-game use: {s['brief']}\nKey question: {GROUP_QUESTION[s['group']]}\n"
            f"The clip is deliberately short. First listen, then judge honestly.\n{SCHEMA}")


def passes(s, v):
    if str(v.get("answer", "")).upper() != "YES" or v.get("score", 0) < 7:
        return False
    # a scream is allowed to be high; nothing else may carry a tone, beep or chirp
    return not v.get("high_pitched_tone_beep_or_chirp") or s["name"] in MAY_BE_HIGH


def score(v):
    return v.get("score", 0) + (0.5 if str(v.get("answer", "")).upper() == "YES" else 0.0)


def verdict_path(wav, tag):
    digest = hashlib.sha1(wav.read_bytes()).hexdigest()[:10]
    name = wav.stem.split("__")[0]
    s = BY_NAME.get(name)
    if s is not None:
        q = strict_question(s) if tag == "strict" else ask_question(s)
        digest += "_" + hashlib.sha1(q.encode()).hexdigest()[:6]
    return CACHE / "verdicts" / f"{name}__{digest}__{tag}.json"


def judged(s, wav, tag, key):
    """tag "judge" / "audit": two independent neutral listens.  tag "strict": the harsh audio-director rubric."""
    p = verdict_path(wav, tag)
    if p.is_file():
        return json.loads(p.read_text(encoding="utf-8"))
    for attempt in range(3):
        try:
            question, system = (strict_question(s), SYSTEM) if tag == "strict" else (ask_question(s), None)
            v = parse_json(gemini(question, wav, key, system))
            break
        except ValueError:
            if attempt == 2:
                raise
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(v, indent=1), encoding="utf-8")
    return v


def takes_of(s):
    out = []
    for v in range(len(s["prompts"])):
        for t in range(12):
            if raw_path(s, (v, t)).is_file() and take_path(s, (v, t)).is_file():
                out.append(((v, t), take_path(s, (v, t))))
    for n in range(len(MIXES.get(s["name"], []))):
        if raw_path(s, ("m", n)).is_file() and take_path(s, ("m", n)).is_file():
            out.append((("m", n), take_path(s, ("m", n))))
    return out


def label(take):
    return f"m{take[1]}" if take[0] == "m" else f"v{take[0]}t{take[1]}"


# ---- commands --------------------------------------------------------------------------------------------------------

def cmd_gen(specs, args):
    key = read_key("ELEVENLABS_API_KEY", "ElevenLabs", "private", "api-key")

    def one(job):
        s, take = job
        try:
            raw = fetch(s, take, key)
            out = take_path(s, take)
            write_wav(out, master(decode(raw), take_spec(s, take)))
            m = metrics(out)
            bad = gate_problems(s, m)
            print(f"{s['name']:22s} {label(take)} {m['seconds']:4.2f}s rms {m['rms_db']:6.1f} centroid {m['centroid_hz']:5d} "
                  f"dom {m['dominant_hz']:5d} >2k {m['over_2k_pct']:5.1f}%  {'GATE: ' + '; '.join(bad) if bad else ''}",
                  flush=True)
        except Exception as e:
            print(f"{s['name']} {label(take)} FAILED: {e}", flush=True)

    jobs = [(s, (v, t)) for s in specs for v in range(len(s["prompts"]))
            if args.variants is None or v in args.variants for t in range(args.takes)]
    jobs += [(s, ("m", n)) for s in specs for n in range(len(MIXES.get(s["name"], [])))]
    print(f"{len(jobs)} takes requested", flush=True)
    with ThreadPoolExecutor(args.workers) as ex:
        list(ex.map(one, jobs))


def cmd_judge(specs, args):
    key = read_key("GEMINI_API_KEY", "GeminiVideoFrames", "private", "api-key")

    def one(job):
        s, take, wav = job
        try:
            v = judged(s, wav, "judge", key)
            print(f"{s['name']:22s} {label(take)} {'PASS' if passes(s, v) else 'fail'} {v.get('answer')} "
                  f"{v.get('score')} | {v.get('problems', '')}", flush=True)
        except Exception as e:
            print(f"{s['name']} {label(take)} judge FAILED: {e}", flush=True)

    jobs = [(s, t, w) for s in specs for t, w in takes_of(s)]
    with ThreadPoolExecutor(args.workers) as ex:
        list(ex.map(one, jobs))


LISTENS = ("judge", "c1", "c2", "audit")


def listens(s, wav):
    """Every cached neutral verdict on this exact file (single verdicts are noisy, so picks go by the tally)."""
    out = []
    for tag in LISTENS:
        p = verdict_path(wav, tag)
        if p.is_file():
            out.append(json.loads(p.read_text(encoding="utf-8")))
    return out


def tally(s, wav):
    vs = listens(s, wav)
    return sum(passes(s, v) for v in vs), len(vs), sum(score(v) for v in vs) / max(1, len(vs))


def best_take(s):
    ranked = []
    for take, wav in takes_of(s):
        n_pass, n, mean = tally(s, wav)
        if n == 0 or gate_problems(s, metrics(wav)):
            continue
        order = (-99 if take[0] == "m" else -take[0], -take[1])
        # confirmed takes (3+ listens) first, by pass ratio, then how often they passed, then the mean score
        ranked.append(((n >= 3 and n_pass * 3 >= n * 2, n_pass / n if n >= 3 else 0.0, n_pass, mean), order, take, wav))
    if not ranked:
        return None
    if s["pick"] is not None:
        for r in ranked:
            if label(r[2]) == s["pick"]:
                return r
    return max(ranked)


def cmd_confirm(specs, args):
    """Two more independent listens on every take that passed its first one."""
    key = read_key("GEMINI_API_KEY", "GeminiVideoFrames", "private", "api-key")
    jobs = []
    for s in specs:
        for take, wav in takes_of(s):
            p = verdict_path(wav, "judge")
            if p.is_file() and passes(s, json.loads(p.read_text(encoding="utf-8"))) and not gate_problems(s, metrics(wav)):
                jobs += [(s, wav, "c1"), (s, wav, "c2")]

    def one(job):
        s, wav, tag = job
        try:
            judged(s, wav, tag, key)
        except Exception as e:
            print(f"{s['name']} {wav.stem} {tag} FAILED: {e}", flush=True)

    with ThreadPoolExecutor(args.workers) as ex:
        list(ex.map(one, jobs))
    for s in specs:
        r = best_take(s)
        if r is None:
            print(f"{s['name']:22s} no take")
            continue
        n_pass, n, mean = tally(s, r[3])
        print(f"{s['name']:22s} best {label(r[2]):6s} passes {n_pass}/{n} mean {mean:.1f}", flush=True)


def cmd_install(specs, args):
    for s in specs:
        r = best_take(s)
        if r is None:
            print(f"{s['name']:22s} NO usable take")
            continue
        _, _, take, wav = r
        n_pass, n, mean = tally(s, wav)
        dest = REPO / s["out"]
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(wav, dest)
        for rel, src in COPIES.items():
            if src == s["name"]:
                shutil.copyfile(wav, REPO / rel)
        print(f"{s['name']:22s} <- take {label(take)} (passes {n_pass}/{n} listens, mean {mean:.1f})")


def cmd_audit(specs, args):
    """Independent second listen on the installed file: a blind description (no brief) and a fresh briefed verdict."""
    key = read_key("GEMINI_API_KEY", "GeminiVideoFrames", "private", "api-key")

    def one(s):
        wav = REPO / s["out"]
        try:
            blind_p = verdict_path(wav, "blind")
            if blind_p.is_file():
                blind = json.loads(blind_p.read_text(encoding="utf-8"))["blind"]
            else:
                blind = gemini("What is this sound? Describe the source, mood and any high-pitched tones, beeps or "
                               "synthetic quality you hear. Two sentences.", wav, key)
                blind_p.parent.mkdir(parents=True, exist_ok=True)
                blind_p.write_text(json.dumps({"blind": blind}), encoding="utf-8")
            v = judged(s, wav, "audit", key)
            strict = judged(s, wav, "strict", key)
            print(f"{s['name']:22s} {'PASS' if passes(s, v) else 'FAIL'} {v.get('answer')} {v.get('score')}/10 | strict "
                  f"rubric {strict.get('verdict')} R{strict.get('realism')} M{strict.get('menace')} F{strict.get('fit')}"
                  f"\n    blind: {' '.join(blind.split())}\n    heard: {v.get('heard', '')}\n    problems: "
                  f"{v.get('problems', '')}\n    strict: {strict.get('reason', '')}", flush=True)
        except Exception as e:
            print(f"{s['name']} audit FAILED: {e}", flush=True)

    with ThreadPoolExecutor(args.workers) as ex:
        list(ex.map(one, specs))


def cmd_report(specs, args):
    total = 0
    paths = [REPO / s["out"] for s in specs] + [REPO / rel for rel, src in COPIES.items() if BY_NAME[src] in specs]
    for p in paths:
        if not p.is_file():
            print(f"{p.name:26s} MISSING")
            continue
        m = metrics(p)
        s = BY_NAME.get(p.stem) or BY_NAME[COPIES[p.relative_to(REPO).as_posix()]]
        total += m["bytes"]
        wav = REPO / s["out"]
        n_pass, n, mean = tally(s, wav)
        sp = verdict_path(wav, "strict")
        strict = json.loads(sp.read_text(encoding="utf-8")).get("verdict", "-") if sp.is_file() else "-"
        print(f"{p.name:26s} {m['seconds']:4.2f}s {m['bytes'] / 1024:6.1f}KB peak {m['peak_db']:5.2f} rms "
              f"{m['rms_db']:6.1f} cen {m['centroid_hz']:5d} dom {m['dominant_hz']:5d} >2k {m['over_2k_pct']:4.1f}% "
              f"listens {n_pass}/{n} mean {mean:3.1f} strict {strict} {'; '.join(gate_problems(s, m))}")
    print(f"{len(paths)} files, {total / 1048576:.2f} MB")


BLIND_QUESTION = (
    "This is a sound effect from a game. What physical thing most likely made it? Judge only by ear. Reply with ONLY "
    'JSON: {"source":"max 8 words","category":"one of water_drop, breathing_or_panting, voice_scream_or_roar, '
    'metal_impact, metal_scrape, creaking_structure, chain, door, boom_or_synth_hit, other",'
    '"beep_or_pure_high_tone":true or false}')


def cmd_identify(specs, args):
    """Five blind listens per installed file: what is it heard as, when the model is not told what it should be?"""
    key = read_key("GEMINI_API_KEY", "GeminiVideoFrames", "private", "api-key")

    def one(job):
        wav, i = job
        digest = hashlib.sha1(wav.read_bytes()).hexdigest()[:10]
        cache = CACHE / "verdicts" / f"id__{digest}__{i}.json"
        if cache.is_file():
            return json.loads(cache.read_text(encoding="utf-8"))
        v = parse_json(gemini(BLIND_QUESTION + " " * (i + 2), wav, key))
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_text(json.dumps(v), encoding="utf-8")
        return v

    with ThreadPoolExecutor(args.workers) as ex:
        for s in specs:
            vs = list(ex.map(one, [(REPO / s["out"], i) for i in range(5)]))
            cats = [str(v.get("category")) for v in vs]
            heard = ", ".join(f"{c} {cats.count(c)}/5" for c in sorted(set(cats), key=cats.count, reverse=True))
            beeps = sum(bool(v.get("beep_or_pure_high_tone")) for v in vs)
            print(f"{s['name']:22s} {heard} | beep {beeps}/5 | {vs[0].get('source')}", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["gen", "judge", "confirm", "install", "audit", "identify", "report"])
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--takes", type=int, default=2)
    ap.add_argument("--variants", nargs="*", type=int)
    ap.add_argument("--workers", type=int, default=4)
    args = ap.parse_args()
    if args.only:
        unknown = [n for n in args.only if n not in BY_NAME]
        if unknown:
            raise SystemExit(f"unknown names: {unknown}")
    specs = [BY_NAME[n] for n in args.only] if args.only else SPECS
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    commands = {"gen": cmd_gen, "judge": cmd_judge, "confirm": cmd_confirm, "install": cmd_install,
                "audit": cmd_audit, "identify": cmd_identify, "report": cmd_report}
    commands[args.cmd](specs, args)


if __name__ == "__main__":
    main()
