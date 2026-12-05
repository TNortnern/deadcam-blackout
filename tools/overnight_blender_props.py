#!/usr/bin/env python3
"""DEADCAM: BLACKOUT - campaign hero props (Blender 5.3 headless + system Python with Pillow).

One file, six stages. `all` runs them in order:

    python  tools/overnight_blender_props.py all [prop ...] [--out DIR] [--nocache]
    python  tools/overnight_blender_props.py decals                 # Pillow: dials, plates, stencil masks -> scratch
    blender -b --factory-startup -P tools/overnight_blender_props.py -- build   [prop ...] [--out DIR] [--nocache]
    python  tools/overnight_blender_props.py pack   [prop ...]      # Pillow: re-embed the baked maps as budgeted JPEGs
    blender -b --factory-startup -P tools/overnight_blender_props.py -- verify  [prop ...] [--models DIR]
    blender -b --factory-startup -P tools/overnight_blender_props.py -- inspect [prop ...] [--models DIR]
    python  tools/overnight_blender_props.py sheet  [prop ...]      # Pillow: contact sheet + props_manifest.json

verify renders a bright studio 3/4 view, a backface (inside-out) check and a warm bodycam-torch close-up of each GLB;
inspect re-imports each GLB into an empty scene and checks triangles, image sizes and embedding, the albedo / normal /
ORM maps of every material, UV range and collapsed UVs, MikkTSpace tangents, normals against the winding, the named
nodes and the file size (integrity_report.json in the scratch folder).

Props (assets/models/prop_campaign_<name>.glb): turbine, furnace, tape_deck, valve_wheel, gun_rack, flare_crate,
breaker_box. Geometry, the Cycles data bakes and the wear compositing use tools/env_props_kit.py, the same pipeline as
tools/build_env_props.py and tools/build_campaign_winch.py, so the maps match the shipped props.

Conventions: metres, +Y up, front toward +Z. Floor props have their origin on the floor; props that stand against a
wall have it on the wall plane (z = 0); the breaker cabinet has it at the centre of its back plate. Named child nodes
are separate meshes with their origin on the stated pivot (see NOTES below and props_manifest.json).
"""
import json
import math
import os
import random
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
WORK = r"C:\Users\trayn\.t3\scratch\deadcam_overnight\wave1c_blender_props"
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
MODELS = os.path.join(REPO, "assets", "models")
DECAL_DIR = os.path.join(WORK, "src", "decal")
TEX_DIR = os.path.join(WORK, "tex")
CACHE_DIR = os.path.join(WORK, "cache")
RENDER_DIR = os.path.join(WORK, "renders")
PREVIEW = os.path.join(WORK, "hero_props_preview.jpg")
MANIFEST = os.path.join(WORK, "props_manifest.json")
PROPS = ["turbine", "furnace", "tape_deck", "valve_wheel", "gun_rack", "flare_crate", "breaker_box"]
PI = math.pi

try:
    import bpy
    import bmesh
    import numpy as np
    from mathutils import Vector, Matrix
    sys.path.insert(0, HERE)
    import env_props_kit as K
    from env_props_kit import (IRON, PAINT, ENAMEL, BRASS, STEEL, BRICK, WOOD, GLASS, CANVAS, LEATHER, RUBBER, COAL,
                               DECAL, GALV, SOOT, LAMP, T, R, V, orient, round_path, arc_pts, ss, mix, C, lum, Tex)
    IN_BLENDER = True
except ImportError:
    IN_BLENDER = False

# surface ids added by this file (the kit owns 1..19)
COPPER, PLASTIC, FABRIC = 20, 21, 22


def glb_path(name, folder=None):
    return os.path.join(folder or MODELS, "prop_campaign_%s.glb" % name)


# =====================================================================================================================
# Shared dimensions: the builders and the manifest read the same numbers
# =====================================================================================================================
VALVE = dict(hub_y=1.25, pipe_z=0.165, wheel_z=0.430, wheel_r=0.25, pipe_r=0.095, top_y=1.640)
BRK = dict(w=0.62, h=0.86, d=0.19, axis_y=0.10, axis_z=0.055, door_open_deg=158.0, lever_on_deg=-70.0)
DECK = dict(w=0.36, d=0.27, deck_y=0.096, reel_l=(-0.085, 0.096, -0.045), reel_r=(0.085, 0.096, -0.045),
            vu=(-0.118, 0.0965, 0.094), pilot=(0.094, 0.102, 0.084), lid_open_deg=104.0)
RACK = dict(w=1.32, d=0.46, h=1.30, slots=[-0.5, -0.3, -0.1, 0.1, 0.3, 0.5], rest_y=0.94, rest_z=0.235, notch_w=0.044,
            butt_y=0.110, butt_z=0.290, bar_open_deg=-165.0)
CRATE = dict(w=0.89, d=0.44, h=0.345, strobe=(-0.330, 0.316, -0.135), flare_tip=(0.345, 0.612, 0.045),
             lid_open_deg=102.0)
# Incinerator: sized to the Ch4 west-wall slot (5.0 x 2.8 x 0.7 m iron mouth, flue drum at local (0, 3.3, 0.35)).
#   mouth = (x0, x1, y0, y1) of the hearth opening on the face plane z = face_z; grate = sight-grate window of each door
#   (|x| from, |x| to, y from, y to); hinges = heights of the door hinge pins at (+-hinge_x, hinge_z).
FUR = dict(face_z=0.70, brick_h=2.60, body_h=2.80, mouth=(-1.05, 1.05, 0.60, 1.85), back_z=0.06, flue=(0.0, 0.35),
           flue_r=0.32, flue_top=3.80, hinge_x=1.095, hinge_z=0.80, hinges=(0.88, 1.52), grate=(0.20, 0.86, 1.08, 1.60),
           door_open_deg=170.0, ember=(0.0, 0.67, 0.36))
# Turbine: horizontal Francis unit. Shaft along X at axis_y; spiral casing centred at casing_x (r0 = stay ring radius,
# r_in = inlet section radius); flywheel at fly_x; alternator end shields at gen_x; skid = (x0, x1, beam z, height);
# the draft tube leaves the casing along -X for draft_dx, then bends down (radius draft_rb) into the floor.
TURB = dict(axis_y=1.20, casing_x=-1.40, r0=0.42, r_in=0.20, fly_x=-0.50, fly_r=0.74, coupling_x=-0.19,
            bearing_x=(-1.02, -0.80), gen_x=(0.12, 1.92), gen_r=0.70, skid=(-1.86, 2.30, 0.70, 0.30), inlet_top=2.47,
            draft_dx=0.30, draft_rb=0.50)

# Static notes for the manifest and the review cameras. bbox / nodes / triangles are measured from the GLB itself.
#   view: wall (draw a wall at z = 0), lift (review height of the origin), studio (azimuth, elevation in degrees),
#         beam (azimuth, distance in metres, eye height)
NOTES = {
    "valve_wheel": dict(
        origin="floor + wall plane (y = 0, z = 0); x = 0 on the pipe axis",
        title="Riser gate valve with red hand wheel",
        pivot="Floor, on the wall plane: x = 0 is the pipe axis, z = 0 is the wall face, +Z points into the room.",
        max_kb=900,
        view=dict(wall=True, lift=0.0, studio=(34, 10), beam=(-26, 2.1, 1.56)),
        nodes={"Wheel": "Hand wheel with its hub nut. Pivot on the stem axis; spin about local +Z."},
        anchors={
            "wheel_hub": [0.0, VALVE["hub_y"], VALVE["wheel_z"]],
            "stem_axis": [0.0, 0.0, 1.0],
            "pipe_axis_xz": [0.0, VALVE["pipe_z"]],
            "top_blind_flange_y": VALVE["top_y"],
        },
        placement=[
            "Ch4 Valve A: position (-11.0, 0.0, 7.70), yaw PI (front faces -Z). The wheel hub lands on the "
            "interactable height (y = 1.25), 0.43 m off the wall.",
            "The valve stands on its own 190 mm pipe 0.165 m off the wall (the flanges need the clearance). To join "
            "the existing riser, move the PIPES row [-11.0, 1.25, 7.62 -> 3.6] to z = 7.535 and start it at "
            "y = 1.60 (radius 0.09 fits inside the top flange); the 3.6 m horizontal run can follow to z = 7.535.",
            "Any other wall: the top ends in a bolted blind flange, so it also reads complete with no riser above.",
        ],
        collider_hint=dict(center=[0.0, 0.82, 0.25], size=[0.56, 1.64, 0.50],
                           note="No collider exists for the current wheel. Adding one changes world collision."),
    ),
    "breaker_box": dict(
        origin="wall plane (z = 0) at the centre of the cabinet back plate",
        title="Three-phase fused safety switch",
        pivot="Centre of the cabinet's back plate, on the wall plane (z = 0). The cabinet is 0.62 x 0.86 x 0.19 m "
              "about that point; +Z points into the room.",
        max_kb=1000,
        view=dict(wall=True, lift=1.35, studio=(16, 5), beam=(-10, 1.75, 1.56)),
        nodes={
            "Lever": "Throw handle, shaft, the three copper blades and their tie bar. Pivot on the shaft axis. "
                     "Authored OFF; rotation_degrees.x = %g seats the blades in the jaws (ON)." % BRK["lever_on_deg"],
            "Door": "Hinged door with the HV placard, data plate and the circuit card inside. Pivot on the hinge "
                    "line. Authored open (rotation_degrees.y = -%g); rotation zero is shut." % BRK["door_open_deg"],
            "PilotLamp": "Red lens of the roof pilot lamp, origin at its base. Give it an emissive override.",
        },
        anchors={
            "lever_axis_point": [0.0, BRK["axis_y"], BRK["axis_z"]],
            "lever_axis_dir": [1.0, 0.0, 0.0],
            "lever_grip_off": [0.334, round(BRK["axis_y"] + 0.265 * math.cos(math.radians(105)), 3),
                               round(BRK["axis_z"] + 0.265 * math.sin(math.radians(105)), 3)],
            "lever_grip_on": [0.334, round(BRK["axis_y"] + 0.265 * math.cos(math.radians(35)), 3),
                              round(BRK["axis_z"] + 0.265 * math.sin(math.radians(35)), 3)],
            "door_hinge": [-BRK["w"] / 2 - 0.004, 0.0, BRK["d"] + 0.006],
            "riser_conduit_top": [0.0, BRK["h"] / 2 + 0.170, 0.060],
            "pilot_lamp": [-0.215, BRK["h"] / 2 + 0.016, 0.100],
        },
        placement=[
            "Ch3 Breaker A: position (-19.8, 1.35, -12.0), yaw 0. Breaker B: position (21.0, 1.35, -11.0), yaw -PI/2.",
            "Ch4 Prime B: position (24.29, 1.35, -10.0), yaw -PI/2.",
            "The riser hub sits 0.06 m off the wall on the cabinet centre line, exactly where the existing 35 mm "
            "conduit rod comes down, so that rod can stay: it disappears into the coupling.",
            "The open door needs 0.60 m of free wall on the hinge (-X) side and stands 0.43 m proud at its free "
            "edge. Where that is tight, set Door.rotation_degrees.y to -100 or 0.",
        ],
        collider_hint=dict(note="None needed: nothing reaches below y = -0.53 from the origin (0.82 m off the floor)."),
    ),
    "tape_deck": dict(
        origin="underside of the case (y = 0) at the centre of its footprint",
        title="CID field evidence recorder (reel-to-reel playback unit)",
        pivot="Centre of the case's footprint, on the surface it stands on. Front (latches, stencil) faces +Z.",
        max_kb=1000,
        view=dict(lift=0.75, plinth=(1.1, 0.6), studio=(24, 30), beam=(-16, 0.95, 1.42)),
        nodes={
            "ReelL": "Supply reel (full). Pivot on its spindle; spin about local +Y.",
            "ReelR": "Take-up reel. Pivot on its spindle; spin about local +Y.",
            "Glow": "VU meter card and the red pilot jewel in one mesh, pivot at the meter. For the backlight, "
                    "override its material with emission enabled and the albedo map as the emission texture: the "
                    "card glows warm and the jewel red.",
            "Lid": "Open lid with the instruction card, the hand mic in its clips, both stays and the coiled mic "
                   "cord. Pivot on the rear hinge line. Hide this node for a lidless deck (the cord goes with it).",
        },
        anchors={
            "reel_l_spindle": list(DECK["reel_l"]),
            "reel_r_spindle": list(DECK["reel_r"]),
            "vu_meter_face": list(DECK["vu"]),
            "pilot_jewel": list(DECK["pilot"]),
            "lid_hinge": [0.0, 0.104, -DECK["d"] / 2],
            "case_top_rim_y": 0.104,
        },
        placement=[
            "Every lore terminal: stand it on the table top with the item's `pos` as the look-at point. The base "
            "is 0.36 x 0.27 m and the open lid tops out 0.37 m above the table, leaning 0.07 m behind the base.",
            "Ch4 c4_i_log_incinerator (table top y = 0.55): position (-10.6, 0.55, 11.75). It replaces the Deck / "
            "Reels / pilot primitives; the pilot box at (0.135, -0.035, 0.085) is covered by the Glow node.",
            "Ch2 c2_i_tape (y = 0.82) and Ch1 clips: the same, with a yaw of a few degrees so it does not sit square.",
            "Ch3 / Ch4 console tapes (item y = 1.12, on prop_control_console): check the lid against the console "
            "hood before using it there; hide Lid if it touches.",
        ],
        collider_hint=dict(note="None: it sits on furniture that already has one."),
    ),
    "gun_rack": dict(
        origin="floor + wall plane (y = 0, z = 0); x = 0 at the middle of the rack",
        title="Armoury small-arms rack, six slots",
        pivot="Floor, on the wall plane: x = 0 is the middle of the rack, z = 0 is the wall face, +Z into the room.",
        max_kb=900,
        view=dict(wall=True, lift=0.0, studio=(30, 14), beam=(-24, 2.5, 1.56)),
        nodes={
            "LockBar": "Locking bar across the barrel notches, hinged along its top edge. Authored shut; "
                       "rotation_degrees.x = %g swings it up and clear." % RACK["bar_open_deg"],
            "Padlock": "Brass padlock on the staple at the right end. Hide it when the rack is unlocked.",
        },
        anchors={
            "slot_x": RACK["slots"],
            "butt_rest": [[x, RACK["butt_y"], RACK["butt_z"]] for x in RACK["slots"]],
            "barrel_notch": [[x, RACK["rest_y"], RACK["rest_z"] - 0.010] for x in RACK["slots"]],
            "lean_from_vertical_deg": round(math.degrees(math.atan2(RACK["butt_z"] - RACK["rest_z"] + 0.010,
                                                                 RACK["rest_y"] - RACK["butt_y"])), 2),
            "notch_width": RACK["notch_w"],
            "lock_bar_hinge": [0.0, RACK["rest_y"] + 0.013, 0.268],
            "padlock": [0.628, RACK["rest_y"], 0.286],
        },
        placement=[
            "Stand a long gun butt-down on butt_rest[i] with its barrel in barrel_notch[i]: muzzle up, leaning "
            "back toward the wall by lean_from_vertical_deg. The notch is 44 mm wide and rubber lined.",
            "Ch2 booth M870 (currently a wall rack at x = 17.75, z -48.68..-47.32): position (17.75, 0.0, -48.0), "
            "yaw -PI/2. The rack is 1.32 m wide, 0.46 m deep and 1.30 m tall; keep LockBar shut and Padlock shown "
            "until c2_booth_keys.",
            "Ch5 armoury and gatehouse long guns, Ch4 incinerator crew racks: same, against any wall with 1.4 m free.",
        ],
        collider_hint=dict(center=[0.0, 0.65, 0.23], size=[1.32, 1.30, 0.46],
                           note="New furniture: it needs a collider, and that changes world collision."),
    ),
    "flare_crate": dict(
        origin="underside of the chest (y = 0) at the centre of its footprint",
        title="LZ marking kit: flare chest with strobe beacon and radio handset",
        pivot="Centre of the chest's footprint, on the surface it stands on. Front (latches, stencil) faces +Z.",
        max_kb=1100,
        view=dict(lift=0.72, plinth=(1.2, 0.72), studio=(28, 26), beam=(-18, 1.9, 1.56)),
        nodes={
            "SignalFlare": "The flare stood in the socket, ready to strike. Pivot at its tip: attach the flame, "
                           "smoke and light here. Hide the node once it has burned out.",
            "StrobeLens": "Red fresnel lens of the beacon, origin at its base. Give it the pulsing emissive override.",
            "Lid": "Open lid with its gasket, the contents card and both stays. Pivot on the rear hinge line. "
                   "Authored open (rotation_degrees.x = -%g)." % CRATE["lid_open_deg"],
        },
        anchors={
            "signal_flare_tip": list(CRATE["flare_tip"]),
            "strobe_lens_base": list(CRATE["strobe"]),
            "strobe_lens_centre": [CRATE["strobe"][0], round(CRATE["strobe"][1] + 0.033, 3), CRATE["strobe"][2]],
            "handset": [-0.325, 0.345, -0.032],
            "lid_hinge": [0.0, CRATE["h"] + 0.004, -CRATE["d"] / 2 - 0.004],
        },
        placement=[
            "Ch5 LZ beacon (crate stack top at y = 0.72): position (0.0, 0.72, -43.95). The signal flare tip lands "
            "at world (0.345, 1.332, -43.905); move the smoke origin there from FLARE_AT + (0.27, 1.08, 0).",
            "It replaces the four rod flares and their glow boxes; the chest's own radio module and handset stand in "
            "for _radio(), or keep _radio() and shift it clear of the 0.89 m chest.",
            "The open lid tops out 0.78 m above the base and leans 0.19 m behind it.",
        ],
        collider_hint=dict(note="None: it stands on the crate stack, which already has its solid."),
    ),
    "furnace": dict(
        origin="floor + wall plane (y = 0, z = 0); x = 0 at the centre of the furnace mouth",
        title="Refuse destructor (incinerator) front: brick setting, riveted firebox doors, ember bed, flue",
        pivot="Floor, on the wall plane: x = 0 is the centre of the furnace mouth, z = 0 is the wall face, +Z into the "
              "room. The brick setting is 5.10 m wide and stands 0.70 m proud of the wall; the flue rises to y = 3.80.",
        max_kb=3300,
        view=dict(wall=True, lift=0.0, studio=(26, 9), beam=(-16, 2.3, 1.50), aim=(0.15, 1.12, 0.78)),
        nodes={
            "EmberCore": "Coal and clinker bed in the hearth. Its material carries an emission map (glowing seams "
                         "between the lumps, cold ash at the lip): flicker it with emission_energy_multiplier. Pivot at "
                         "the centre of the bed surface.",
            "DoorL": "Left firebox door: riveted cast iron with a barred sight grate, draught slide and drop handle. "
                     "Pivot on its hinge pins (vertical axis). Authored shut; rotation_degrees.y = -%g folds it back."
                     % FUR["door_open_deg"],
            "DoorR": "Right firebox door. Authored folded back against the setting (rotation_degrees.y = +%g); "
                     "rotation 0 shuts it." % FUR["door_open_deg"],
        },
        anchors={
            "mouth_rect_x0_x1_y0_y1": list(FUR["mouth"]),
            "mouth_face_z": FUR["face_z"],
            "hearth_depth_z": [FUR["back_z"], FUR["face_z"]],
            "ember_core": list(FUR["ember"]),
            "door_l_hinge": [-FUR["hinge_x"], 0.0, FUR["hinge_z"]],
            "door_r_hinge": [FUR["hinge_x"], 0.0, FUR["hinge_z"]],
            "door_hinge_axis": [0.0, 1.0, 0.0],
            "fire_light": [0.0, 1.15, 1.10],
            "fire_cards_box_min": [-0.95, 0.64, 0.14],
            "fire_cards_box_max": [0.95, 1.80, 0.62],
            "flue_top": [FUR["flue"][0], FUR["flue_top"], FUR["flue"][1]],
            "pyrometer": [1.95, 2.13, FUR["face_z"] + 0.034],
            "steam_gauge": [-1.80, 2.50, FUR["face_z"] + 0.18],
            "ash_chute_lip": [0.0, 0.10, FUR["face_z"] + 0.30],
        },
        placement=[
            "Ch4 incinerator (west wall): position (-19.0, 0.0, 19.0), yaw +PI/2 (front faces +X). This is the "
            "footprint of the current iron mouth: the existing collider (centre (-18.65, 1.4, 19.0), size "
            "(0.7, 2.8, 5.0)) fits the brick setting, and the flue lands on the old drum at (-18.65, 3.3, 19.0).",
            "It replaces the slabs, bars, coal box and both _drum() calls of the furnace. Keep _fire_light at "
            "(-17.9, 1.2, 19.0) (local fire_light). The mouth is 2.10 m wide: keep fire cards inside fire_cards_box "
            "(e.g. three 0.62 m cards at local x = -0.62, 0, 0.62, base y = 0.64) so they do not cut the brickwork.",
            "Through the shut left door the fire shows behind the sight grate; the right door stands open. To have "
            "both shut, set DoorR.rotation_degrees.y = 0; both open: DoorL = -%g." % FUR["door_open_deg"],
        ],
        collider_hint=dict(center=[0.0, 1.40, 0.35], size=[5.10, 2.80, 0.70],
                           note="Same box as the current incinerator collider. The open right door stands 0.30 m "
                                "proud of the face: no collider needed."),
    ),
    "turbine": dict(
        origin="floor (y = 0) at the centre of the skid footprint; shaft along X",
        title="Hydro-electric turbine generator set (horizontal Francis unit, flywheel, finned alternator)",
        pivot="Floor, centre of the skid footprint. The shaft runs along X at y = %.2f, z = 0; +Z faces the walkway "
              "(gauges, nameplate, valve wheel)." % TURB["axis_y"],
        max_kb=3300,
        view=dict(lift=0.0, studio=(-32, 12), beam=(-24, 2.9, 1.56), aim=(-0.7, 1.25, 0.1)),
        nodes={
            "Rotor": "Flywheel, shaft and the bolted flange coupling. Pivot on the shaft axis at the flywheel; spin "
                     "about local +X (rotation.x += speed * delta). The rim carries a white index mark so the spin "
                     "reads; 1 to 3 rev/s looks right in game.",
        },
        anchors={
            "shaft_axis_point": [0.0, TURB["axis_y"], 0.0],
            "shaft_axis_dir": [1.0, 0.0, 0.0],
            "rotor_centre": [TURB["fly_x"], TURB["axis_y"], 0.0],
            "flywheel_radius": TURB["fly_r"],
            "inlet_flange_top": [TURB["casing_x"], TURB["inlet_top"], -round(TURB["r0"] + 0.80 * TURB["r_in"], 3)],
            "valve_handwheel": [TURB["casing_x"], 2.09, -round(TURB["r0"] + 0.80 * TURB["r_in"], 3) + 0.50],
            "draft_tube_floor": [round(TURB["casing_x"] - TURB["draft_dx"] - TURB["draft_rb"], 3), 0.0, 0.0],
            "nameplate": [round((TURB["gen_x"][0] + TURB["gen_x"][1]) / 2, 3), TURB["axis_y"],
                          round(TURB["gen_r"] + 0.026, 3)],
            "hum_source": [round((TURB["gen_x"][0] + TURB["gen_x"][1]) / 2, 3), TURB["axis_y"], 0.0],
        },
        placement=[
            "Ch4 turbine floor: one unit per drum train, axis along world X. Train A (z = -29.0): position "
            "(-5.6, 0.0, -28.42), yaw 0 puts inlet_flange_top under the supply drop at (-7.0, 2.5, -29.0). Train B "
            "(z = -38.2): position (-0.6, 0.0, -37.62), yaw 0 lands it under the drop at (-2.0, 2.5, -38.2).",
            "Shorten each drop to end on the flange face at y = 2.47 (its 0.16 m pipe covers the 0.15 m bore and "
            "lands inside the stud circle). The skid front edge (local z = +0.775) then sits on the walkway hazard "
            "strips at z = -27.45 / -36.65 within a few cm.",
            "It replaces _turbine()'s drums; keep _hazard_strip and the TURBINE_TUBES lights. Spin Rotor when the "
            "turbine restarts (toast_breaker_on).",
        ],
        collider_hint=dict(fit="bbox",
                           note="Box = the measured bounds (filled in by the sheet stage). New furniture: a collider "
                                "changes world collision, so re-bake the navmesh after placing it."),
    ),
}


# =====================================================================================================================
# Blender side: recipes and compositing helpers
# =====================================================================================================================
def r_copper(t):
    """Bare copper: brown tarnish in the hollows, verdigris where water sat, salmon-bright rubbed edges."""
    tint = t.pp("col", [1.0, 1.0, 1.0])
    nlo, nmid = t.fbm(3.0, 3, 261), t.fbm(22.0, 3, 262)
    b = t.tri("brass_old", 0.45)
    shade = (lum(b) / Tex.get("brass_old").lmean)[:, None]
    base = C(0.70, 0.34, 0.19) * shade * tint
    tarn = np.clip(t.cav * 1.1 + t.ao * 0.7 + ss(0.40, 0.80, nlo) * 0.6 + t.f("dirt"), 0, 1)
    alb = mix(base, base * C(0.40, 0.30, 0.27), tarn * 0.8)
    verd = ss(0.60, 0.86, t.cav * 0.9 + nmid * 0.5 + nlo * 0.35 + t.f("streak") * 0.4) * t.pp("verd", 1.0)
    alb = mix(alb, C(0.25, 0.50, 0.42) * (0.8 + 0.4 * nmid[:, None]), verd * 0.85)
    pol = t.conv * ss(0.3, 0.7, nmid + 0.2) * (1 - verd)
    alb = mix(alb, C(0.93, 0.55, 0.36), pol * 0.7)
    rough = mix(0.34 + tarn * 0.3, 0.85, verd)
    rough = mix(rough, 0.20, pol)
    metal = np.clip(1.0 - verd * 0.95 - tarn * 0.2, 0, 1)
    h = (lum(b) - 0.5) * 0.0003 + verd * 0.0003
    return K._common(t, alb, rough, metal, h, dust=0.6)


def r_plastic(t):
    """Bakelite / phenolic / hard rubber mouldings. params: col, rough."""
    colr = t.pp("col", [0.030, 0.028, 0.026])
    rb = t.pp("rough", 0.38)
    nlo, nmid, nhi = t.fbm(2.3, 3, 281), t.fbm(17.0, 3, 282), t.fbm(85.0, 2, 283)
    alb = colr * (0.82 + 0.36 * nlo[:, None])
    scuff = ss(0.45, 0.80, np.clip(t.conv * 1.1 + (nhi - 0.5) * 0.5 + (nmid - 0.5) * 0.5, 0, 1))
    alb = mix(alb, alb * 1.9 + 0.035, scuff * 0.6)
    grime = np.clip(t.ao * 0.8 + t.cav * 0.9 + t.f("dirt"), 0, 1)
    alb = mix(alb, alb * 0.55 + K.GRIME * 0.05, grime * 0.7)
    rough = rb + scuff * 0.30 + grime * 0.25 + (nmid - 0.5) * 0.10
    return K._common(t, alb, rough, np.zeros_like(nlo), (nhi - 0.5) * 0.00015, dust=0.6)


def r_fabric(t):
    """Dyed nylon / canvas. params: col."""
    colr = t.pp("col", [0.80, 0.25, 0.05])
    nlo, nmid, nhi = t.fbm(3.0, 3, 291), t.fbm(26.0, 3, 292), t.fbm(140.0, 2, 293)
    alb = colr * (0.80 + 0.30 * nlo[:, None]) * (0.88 + 0.24 * nhi[:, None])
    worn = ss(0.4, 0.8, np.clip(t.conv * 1.2 + (nmid - 0.5) * 0.6, 0, 1))
    alb = mix(alb, alb * 1.35 + 0.04, worn * 0.5)
    grime = np.clip(t.ao * 0.9 + t.cav * 0.8 + ss(0.5, 0.8, nmid) * 0.3 + t.f("dirt"), 0, 1)
    alb = mix(alb, alb * C(0.45, 0.40, 0.34), grime * 0.7)
    return K._common(t, alb, np.full(len(nlo), 0.92, np.float32), np.zeros_like(nlo), (nhi - 0.5) * 0.0005, dust=0.5)


SCALED = ("IRON", "PAINT", "ENAMEL", "BRASS", "STEEL", "GALV", "RUBBER", "SOOT", "LAMP")


def _scaled(fn, s):
    """Run a kit recipe with its noise and tile sampling `s` times finer (small props need small wear)."""
    def run(t):
        t2 = t.sub(np.ones(len(t.part), bool))
        t2.P = t.P * s
        t2.ppm = t.ppm / s
        a, r, m, h = fn(t2)
        return a, r, m, h / s
    return run


def project(tx, M, w, h, parts=None, depth=0.02, facing=0.35):
    """Texels inside the decal frame M (origin at its centre, +X right, +Y up, +Z out). Returns u, v, mask."""
    Mi = np.array(M.inverted())
    L = tx.P @ Mi[:3, :3].T + Mi[:3, 3]
    nz = tx.N @ Mi[2, :3].astype(np.float32)
    u, v = L[:, 0] / w + 0.5, L[:, 1] / h + 0.5
    m = (u > 0) & (u < 1) & (v > 0) & (v < 1) & (np.abs(L[:, 2]) < depth) & (nz > facing)
    if parts is not None:
        m &= np.isin(tx.part, parts)
    return u, v, m


def stencil(tx, alb, rough, metal, img, M, w, h, color, parts=None, wear=0.55, seed=5, depth=0.02, floor=0.0):
    """Spray-stencilled lettering (white = paint in the mask image), worn away with the paint under it. `floor` keeps
    that much of the lettering where rust has crept over it (stained rather than erased)."""
    u, v, m = project(tx, M, w, h, parts, depth)
    if not m.any():
        return
    a = lum(Tex.get(img).sample(u[m], v[m], 0, clamp=True))
    s = tx.prop.opts.get("detail", 1.0)
    n1 = K.fbm(tx.P[m] * (9.0 * s), 3, seed)
    n2 = K.fbm(tx.P[m] * (70.0 * s), 2, seed + 3)
    intact = (1 - ss(0.10, 0.30, metal[m])) * (1 - ss(0.03, 0.10, alb[m][:, 0] - alb[m][:, 1]))
    intact = floor + (1.0 - floor) * intact
    k = a * (1 - wear * ss(0.35, 0.75, n1)) * (0.72 + 0.28 * n2) * intact
    alb[m] = mix(alb[m], np.asarray(color, np.float32) * (0.85 + 0.25 * n2[:, None]), k)
    rough[m] = mix(rough[m], 0.72, k * 0.5)


def emboss(tx, alb, rough, hgt, img, M, w, h, height=0.004, parts=None, depth=0.03):
    """Cast-in raised lettering: relief for the normal map plus rubbed tops."""
    u, v, m = project(tx, M, w, h, parts, depth)
    if not m.any():
        return
    a = lum(Tex.get(img).sample(u[m], v[m], 0, clamp=True))
    hgt[m] += a * height
    alb[m] = mix(alb[m], alb[m] * 1.45 + 0.02, a * 0.45)
    rough[m] = mix(rough[m], rough[m] * 0.78, a)


# =====================================================================================================================
# Blender side: geometry helpers (game coordinates)
# =====================================================================================================================
def frame(pos, zdir, up=(0, 1, 0)):
    """Matrix with local +Z along zdir and local +Y as close to `up` as it can be, located at pos."""
    z = Vector(zdir).normalized()
    u = Vector(up)
    if abs(z.dot(u.normalized())) > 0.98:
        u = Vector((0, 0, -1)) if z.y > 0 else Vector((0, 0, 1))
    x = u.cross(z).normalized()
    y = z.cross(x).normalized()
    return Matrix(((x.x, y.x, z.x, pos[0]), (x.y, y.y, z.y, pos[1]), (x.z, y.z, z.z, pos[2]), (0, 0, 0, 1)))


def hinge_node(P, name, pivot, axis, deg):
    """Register node `name` pivoting at `pivot`; returns the matrix that poses closed-pose geometry open."""
    Tp = T(*pivot)
    M = Tp @ R(axis, deg)
    P.node(name, M)
    return M @ Tp.inverted()


def nut(part, p, axis, r=0.012, h=0.010, spin=0.0, cheap=False):
    """Hex head / nut sitting on a surface (no underside)."""
    prof = [(r, 0.0), (r, h), (0.0, h)] if cheap else [(r, 0.0), (r, h * 0.82), (r * 0.80, h), (0.0, h)]
    part.lathe(prof, segs=6, m=orient(tuple(p), axis, spin))


def stud(part, p, axis, r=0.012, h=0.010, spin=0.0):
    """Nut with the threaded end of its stud standing proud."""
    part.lathe([(r, 0.0), (r, h), (r * 0.52, h), (r * 0.52, h * 1.7), (0.0, h * 1.7)], segs=6,
               m=orient(tuple(p), axis, spin))


def bolt_ring(part, c, axis, radius, n, r=0.012, h=0.010, phase=0.0, back=None, cheap=True, studs=False):
    """Nuts on a pitch circle around `axis` at c; back = distance to the far face, where the heads go."""
    m = orient(tuple(c), axis)
    a3 = Vector(axis).normalized()
    for k in range(n):
        a = phase + 2 * PI * k / n
        p = m @ V(radius * math.cos(a), 0, radius * math.sin(a))
        if studs:
            stud(part, p, axis, r, h, spin=a * 1.7)
        else:
            nut(part, p, axis, r, h, spin=a * 1.7, cheap=cheap)
        if back is not None:
            nut(part, p - a3 * back, tuple(-a3), r, h * 0.8, spin=a * 0.9, cheap=True)


def disc(part, c, axis, r0, r1, t, segs=20, ch=0.003):
    """Flange disc from radius r0 to r1, thickness t along `axis` starting at c. r0 = 0 gives a blind flange."""
    prof = [(r0, 0.0), (r1 - ch, 0.0), (r1, ch), (r1, t - ch), (r1 - ch, t), (r0, t)]
    part.lathe(prof, segs=segs, m=orient(tuple(c), axis))


def flange_pair(part, bolts, c, axis, r_pipe, r_out, t=0.022, gap=0.006, n=8, bolt_r=0.013, segs=20, blind=False):
    """Two bolted flanges with a gasket gap, starting at c and running along `axis`. Returns the far face offset."""
    a3 = Vector(axis).normalized()
    c = Vector(c)
    disc(part, c, axis, r_pipe, r_out, t, segs)
    disc(part, c + a3 * (t + gap), axis, 0.0 if blind else r_pipe, r_out, t, segs)
    bolt_ring(bolts, c + a3 * (2 * t + gap), axis, (r_pipe + r_out) * 0.5 + 0.004, n, bolt_r, bolt_r * 0.85,
              phase=0.3, back=2 * t + gap)
    return 2 * t + gap


def band(part, path, height, thick, up=(0, 1, 0), closed=False, caps=True):
    """Flat bar bent along `path`: `height` runs along `up`, `thick` across."""
    hh, tt = height / 2, thick / 2
    part.sweep(path, [(-hh, -tt), (hh, -tt), (hh, tt), (-hh, tt)], up=up, closed=closed, caps=caps)


def pipe(part, pts, r, segs=10, bend=0.08, n=5, caps=True):
    part.tube(round_path(pts, bend, n=n), r, segs=segs, caps=caps)


def handwheel(rim, c, axis, radius, r=0.018, spokes=5, hub_r=0.05, hub_h=0.034, dish=0.016, segs=28, tsegs=7):
    """Cast hand wheel in the plane normal to `axis`: dished spokes, hub at c, rim `dish` further out."""
    m = orient(tuple(c), axis)
    rim.ring(tuple(m @ V(0, dish, 0)), axis, radius, r, segs=segs, tsegs=tsegs)
    rim.lathe([(hub_r * 0.42, 0.0), (hub_r, 0.0), (hub_r * 1.10, hub_h * 0.22), (hub_r * 1.10, hub_h * 0.70),
               (hub_r * 0.84, hub_h), (hub_r * 0.42, hub_h)], segs=14, m=m)
    for k in range(spokes):
        a = 2 * PI * k / spokes + 0.3
        pts = []
        for j in range(7):
            u = j / 6.0
            rr = hub_r * 0.9 + (radius - r * 0.5 - hub_r * 0.9) * u
            sw = a + 0.24 * math.sin(u * PI)
            pts.append(m @ V(rr * math.cos(sw), hub_h * 0.5 + (dish - hub_h * 0.5) * u, rr * math.sin(sw)))
        rim.tube(pts, r * 0.80, segs=6, scales=[1.40, 1.16, 1.02, 0.96, 0.98, 1.08, 1.26])


def gauge(P, pos, zdir, r, img, atlas=0, node=None, depth=0.030, uvscale=2.2, up=(0, 1, 0)):
    """Brass-cased dial gauge looking along zdir: case, rolled bezel and a card dial behind its glass."""
    M = frame(pos, zdir, up)
    L = M @ R('X', 90)
    case = P.part(BRASS, atlas=atlas, node=node, col=[0.95, 0.90, 0.80], sharp=50)
    case.lathe([(0.0, -depth), (r * 0.90, -depth), (r * 0.90, -0.006), (r * 1.07, -0.006), (r * 1.07, 0.004),
                (r * 0.99, 0.010), (r * 0.91, 0.011), (r * 0.87, 0.0016)], segs=20, m=L)
    dial = P.part(DECAL, atlas=atlas, node=node, img=img, kind="dial", w=r * 1.74, h=r * 1.74, uvscale=uvscale, sharp=60)
    dial.lathe([(r * 0.872, 0.0), (r * 0.872, 0.0016), (0.0, 0.0016)], segs=20, m=R('X', 90))
    dial.xf(M)
    return M


def plate(P, img, w, h, M, kind="enamel", atlas=0, node=None, rivets=True, uvscale=2.0, r=0.004, rim=None, pose=None):
    """Thin plate carrying an image in the frame M (+Z out), with four corner rivets. pose: extra posing matrix."""
    kw = dict(rim=rim) if rim is not None else {}
    if pose is not None:
        M = pose @ M
    d = P.part(DECAL, atlas=atlas, node=node, img=img, kind=kind, w=w, h=h, uvscale=uvscale, **kw)
    d.rrloft(w, h, r, [(0.0, 0.0), (0.0, 0.0016), (0.0012, 0.0024)], n=2, caps=(False, True), m=R('X', 90))
    d.xf(M)
    if rivets:
        rv = P.part(STEEL, atlas=atlas, node=node, rust=1.2, sharp=80)
        zn = tuple((M.to_3x3() @ V(0, 0, 1)).normalized())
        e = min(w, h) * 0.11
        for sx in (-1, 1):
            for sy in (-1, 1):
                rv.rivet(tuple(M @ V(sx * (w / 2 - e), sy * (h / 2 - e), 0.0024)), zn, r=e * 0.42, segs=6, sink=0.0005)
    return d


def coil(part, path, coil_r, wire_r, turns, per_turn=8, sides=4):
    """Coiled cord: a helix of `turns` wound round the polyline `path`."""
    P_ = [Vector(p) for p in path]
    seg = [(P_[i + 1] - P_[i]).length for i in range(len(P_) - 1)]
    total = sum(seg)
    n = int(turns * per_turn)
    nrm = None
    pts = []
    for k in range(n + 1):
        d = total * k / n
        i = 0
        while i < len(seg) - 1 and d > seg[i]:
            d -= seg[i]
            i += 1
        f = d / max(seg[i], 1e-9)
        j0, j1 = max(i - 1, 0), min(i + 2, len(P_) - 1)
        tan = ((P_[i + 1] - P_[i]).normalized() * (1 - abs(f - 0.5)) +
               (P_[j1] - P_[j0]).normalized() * abs(f - 0.5)).normalized()
        c = P_[i].lerp(P_[i + 1], f)
        if nrm is None:
            nrm = tan.orthogonal().normalized()
        nrm = (nrm - tan * nrm.dot(tan)).normalized()
        bin_ = tan.cross(nrm)
        ph = 2 * PI * k / per_turn
        grow = min(1.0, k / per_turn * 2, (n - k) / per_turn * 2)      # the coil tapers out at both plugs
        pts.append(c + (nrm * math.cos(ph) + bin_ * math.sin(ph)) * (coil_r * max(grow, 0.05)))
    part.tube(pts, wire_r, segs=sides, caps=True)


def loft(part, loops, caps=(False, False)):
    """Skin a stack of equal-length point loops (each ordered +X toward +Z, stacked upward): faces point outward."""
    bm = part.bm
    rings = [[bm.verts.new(p) for p in lp] for lp in loops]
    n = len(rings[0])
    for i in range(len(rings) - 1):
        A, B = rings[i], rings[i + 1]
        for j in range(n):
            j2 = (j + 1) % n
            bm.faces.new([A[j], B[j], B[j2], A[j2]])
    if caps[0]:
        bm.faces.new(rings[0])
    if caps[1]:
        bm.faces.new(list(reversed(rings[-1])))
    return part._done([v for r_ in rings for v in r_], None, 0.0)


def quad(part, a, b, c, d):
    """One face a-b-c-d, counter-clockwise seen from its front."""
    bm = part.bm
    vs = [bm.verts.new(p) for p in (a, b, c, d)]
    bm.faces.new(vs)
    return vs


# ---- orientation guard: closed primitives are flipped if they come out inside-out, open ones are reported -----------
GUARD = {"flipped": 0, "open_warn": []}


def _install_guard():
    orig = K.Part._done

    def _done(self, verts, m, aux):
        out = orig(self, verts, m, aux)
        try:
            faces = set()
            for v in verts:
                faces.update(v.link_faces)
            if not faces:
                return out
            closed = all(len(e.link_faces) == 2 for f in faces for e in f.edges)
            if closed:
                vol = 0.0
                for f in faces:
                    vs = [x.co for x in f.verts]
                    for i in range(1, len(vs) - 1):
                        vol += vs[0].dot(vs[i].cross(vs[i + 1]))
                if vol < 0:
                    bmesh.ops.reverse_faces(self.bm, faces=list(faces))
                    GUARD["flipped"] += 1
            elif not self.params.get("inward"):
                cen = sum((v.co for v in verts), Vector()) / len(verts)
                self.bm.normal_update()
                s = tot = 0.0
                for f in faces:
                    a = f.calc_area()
                    d = f.calc_center_median() - cen
                    s += a * f.normal.dot(d)
                    tot += a * d.length
                if tot > 0 and s < -0.25 * tot:
                    fr = sys._getframe(1)
                    lines = []
                    while fr is not None and len(lines) < 2:
                        if os.path.abspath(fr.f_code.co_filename) == os.path.abspath(__file__):
                            lines.append(fr.f_lineno)
                        fr = fr.f_back
                    GUARD["open_warn"].append((self.prop.name, self.index, lines, round(s / tot, 2)))
        except Exception as ex:      # the guard must never break a build
            print("  guard error:", ex)
        return out
    K.Part._done = _done


def fix_mirror_seam(path):
    """Mirrored half-shells meet on z = 0 with normals tilted half a facet each way; lay them back in the plane."""
    raw = open(path, "rb").read()
    jl = struct.unpack_from("<I", raw, 12)[0]
    js = json.loads(raw[20:20 + jl])
    b0 = 20 + jl + 8
    buf = bytearray(raw[b0:])
    fixed = 0
    for node in js.get("nodes", []):
        if "mesh" not in node or "rotation" in node:
            continue
        tz = node.get("translation", [0, 0, 0])[2]
        for prim in js["meshes"][node["mesh"]]["primitives"]:
            arrs = []
            for key in ("POSITION", "NORMAL"):
                acc = js["accessors"][prim["attributes"][key]]
                bv = js["bufferViews"][acc["bufferView"]]
                off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
                stride = bv.get("byteStride", 12)
                assert stride == 12
                arrs.append((off, acc["count"]))
            pos = np.frombuffer(buf, np.float32, arrs[0][1] * 3, arrs[0][0]).reshape(-1, 3)
            nrm = np.frombuffer(buf, np.float32, arrs[1][1] * 3, arrs[1][0]).reshape(-1, 3).copy()
            sel = (np.abs(pos[:, 2] + tz) < 2e-5) & (np.hypot(nrm[:, 0], nrm[:, 1]) > 0.7) & (np.abs(nrm[:, 2]) > 1e-4)
            if sel.any():
                nrm[sel, 2] = 0.0
                nrm[sel] /= np.linalg.norm(nrm[sel], axis=1, keepdims=True)
                buf[arrs[1][0]:arrs[1][0] + arrs[1][1] * 12] = nrm.astype(np.float32).tobytes()
                fixed += int(sel.sum())
    with open(path, "wb") as f:
        f.write(raw[:b0])
        f.write(bytes(buf))
    return fixed


def finish(P, out_dir, use_cache):
    s = float(P.opts.get("detail", 1.0))
    saved = dict(K.RECIPES)
    K.RECIPES.update({COPPER: r_copper, PLASTIC: r_plastic, FABRIC: r_fabric})
    if s != 1.0:
        for nm in SCALED:
            K.RECIPES[getattr(K, nm)] = _scaled(K.RECIPES[getattr(K, nm)], s)
        for sid in (COPPER, PLASTIC, FABRIC):
            K.RECIPES[sid] = _scaled(K.RECIPES[sid], s)
    try:
        P.finish(out_dir, TEX_DIR, CACHE_DIR, use_cache)
    finally:
        K.RECIPES.clear()
        K.RECIPES.update(saved)
    if P.opts.get("seam_fix"):
        P.info["seam_normals_fixed"] = fix_mirror_seam(os.path.join(out_dir, P.name + ".glb"))


if IN_BLENDER:
    class GlowProp(K.Prop):
        """A prop whose atlases named in opts['glow'] also carry an emission map, exported as the glTF emissiveTexture
        (Godot imports it as emission_texture with emission enabled). The prop's post pass leaves the per-texel
        emission (sRGB, same texel order as the albedo) in self.glow_texels while that atlas is composited."""

        def _composite(self, a, bk, area):
            self.glow_texels, self._glow_img = None, None
            out = K.Prop._composite(self, a, bk, area)
            if self.atlases[a] in self.opts.get("glow", ()) and self.glow_texels is not None:
                cov = bk["data"][..., 3] > 0.5
                E = np.zeros((K.RES, K.RES, 3), np.float32)
                E[cov] = self.glow_texels
                E = K._dilate(E, cov, 12)
                self._glow_img = K._save_png(self.name.replace("prop_", "") + "_" + self.atlases[a] + "_emissive", E,
                                             True, TEX_DIR)
                self.info.setdefault("emissive", []).append(self.atlases[a])
            return out

        def _final_mat(self, an, ia, inn, io):
            mat = K.Prop._final_mat(self, an, ia, inn, io)
            if self._glow_img is not None:
                nt = mat.node_tree
                b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
                te = nt.nodes.new("ShaderNodeTexImage")
                te.image = self._glow_img
                nt.links.new(te.outputs[0], b.inputs["Emission Color"])
                b.inputs["Emission Strength"].default_value = 1.0
            return mat


# =====================================================================================================================
# 4. Riser gate valve with its red hand wheel
# =====================================================================================================================
def build_valve_wheel():
    HY, ZP, ZW, RP, WR = VALVE["hub_y"], VALVE["pipe_z"], VALVE["wheel_z"], VALVE["pipe_r"], VALVE["wheel_r"]
    FR = 0.160
    P = K.Prop("prop_campaign_valve_wheel", ["valve"], edge_r=0.006, ao_dist=0.30, cav_dist=0.022, voxel=0.008,
               streak_len=0.22, dust=0.30, seed=41, normal_strength=3.2, max_mb=2.4, detail=1.5)
    RED = [0.52, 0.055, 0.040]
    GRN = [0.105, 0.130, 0.112]
    ax = T(0, 0, ZP)
    UP = (0, 1, 0)
    bolts = P.part(STEEL, rust=1.5, sharp=50)

    # ---- floor flange, anchored, and the lower leg of the riser with a screwed coupling half way up
    ff = P.part(IRON, col=[0.9, 0.9, 0.9], rust=1.25, sharp=40)
    ff.lathe([(0.155, 0.0), (0.155, 0.018), (0.149, 0.024), (0.126, 0.024), (0.112, 0.058), (RP + 0.005, 0.074),
              (RP, 0.090)], segs=24, m=ax)
    bolt_ring(bolts, (0, 0.024, ZP), UP, 0.138, 6, r=0.012, h=0.011, phase=0.5, cheap=False)
    leg = P.part(IRON, col=[1.0, 1.0, 1.0], rust=1.35, sharp=40)
    leg.lathe([(RP, 0.085), (RP, 1.046)], segs=18, m=ax)
    leg.lathe([(RP, 0.500), (RP + 0.013, 0.506), (RP + 0.013, 0.586), (RP, 0.592)], segs=18, m=ax)
    leg.lathe([(RP, 1.454), (RP, 1.592)], segs=18, m=ax)

    # ---- flange pairs under and over the valve, and the blind pair that closes the top
    fl = P.part(PAINT, col=GRN, wear=1.7, rust=1.5, gloss=0.36, sharp=40)
    flange_pair(fl, bolts, (0, 1.045, ZP), UP, RP, FR)
    flange_pair(fl, bolts, (0, 1.405, ZP), UP, RP, FR)
    top = P.part(IRON, col=[0.95, 0.95, 0.95], rust=1.2, sharp=40)
    flange_pair(top, bolts, (0, 1.590, ZP), UP, RP, FR, blind=True)

    # ---- cast body: bulb on the pipe axis, gate chest toward the room, body and bonnet flanges
    body = P.part(PAINT, col=GRN, wear=1.5, rust=1.4, gloss=0.34, sharp=38)
    body.lathe([(0.110, 1.095), (0.104, 1.115), (0.128, 1.185), (0.136, 1.250), (0.128, 1.315), (0.104, 1.385),
                (0.110, 1.405)], segs=18, m=ax)
    out = T(0, HY, ZP) @ R('X', 90)                      # local +Y -> world +Z
    body.rrloft(0.250, 0.150, 0.045, [(0.0, 0.085), (0.0, 0.128)], n=3, m=out, caps=(False, False))
    body.rrloft(0.330, 0.215, 0.035, [(0.004, 0.127), (0.0, 0.131), (0.0, 0.139), (0.004, 0.143)], n=3, m=out)
    bon = P.part(PAINT, col=GRN, wear=1.6, rust=1.3, gloss=0.34, sharp=38)
    bon.rrloft(0.330, 0.215, 0.035, [(0.004, 0.147), (0.0, 0.151), (0.0, 0.159), (0.004, 0.163)], n=3, m=out)
    zo = orient((0, HY, ZP), (0, 0, 1))                  # lathe axis -> world +Z
    bon.lathe([(0.076, 0.163), (0.072, 0.175), (0.056, 0.186), (0.046, 0.188), (0.046, 0.200), (0.052, 0.201),
               (0.052, 0.207), (0.020, 0.207)], segs=16, m=zo)
    for (bx, by) in ((-0.135, 0.078), (0.135, 0.078), (-0.135, -0.078), (0.135, -0.078), (0.0, 0.092), (0.0, -0.092)):
        stud(bolts, (bx, HY + by, ZP + 0.163), (0, 0, 1), r=0.0125, h=0.011, spin=bx * 9 + by)
        nut(bolts, (bx, HY + by, ZP + 0.127), (0, 0, -1), r=0.0125, h=0.009, spin=by * 7, cheap=True)
    # square-headed drain plug in a boss low on the side of the bulb
    nb = Vector((-1.0, -0.15, 0.30)).normalized()
    pb = Vector((0.0, 1.195, ZP)) + nb * 0.116
    body.lathe([(0.030, 0.0), (0.030, 0.014), (0.022, 0.020), (0.0, 0.020)], segs=10, m=orient(tuple(pb), tuple(nb)))
    bolts.lathe([(0.012, 0.0), (0.012, 0.014), (0.0, 0.014)], segs=4, m=orient(tuple(pb + nb * 0.020), tuple(nb), 0.4))

    # ---- bronze packing gland on two studs, the threaded stem and the yoke that carries the wheel
    gl = P.part(BRASS, col=[0.95, 0.86, 0.70], sharp=45)
    oval = [(0.066 * math.cos(2 * PI * k / 16), 0.030 * math.sin(2 * PI * k / 16)) for k in range(16)]
    gl.extrude(oval, 0.010, m=T(0, HY, ZP + 0.218), bevel=0.002)
    gl.lathe([(0.030, 0.207), (0.030, 0.213), (0.022, 0.213)], segs=14, m=zo)
    for sx in (-1, 1):
        stud(bolts, (sx * 0.048, HY, ZP + 0.223), (0, 0, 1), r=0.009, h=0.008, spin=sx)
    stem = P.part(STEEL, col=[1.05, 1.03, 1.0], rust=0.55, sharp=35)
    thr = [(0.0125, 0.207)]
    z = 0.224
    while z < 0.262:
        thr += [(0.0118, z), (0.0138, z + 0.003)]
        z += 0.006
    stem.lathe(thr + [(0.0125, 0.268)], segs=8, m=zo)
    yoke = P.part(PAINT, col=GRN, wear=1.7, rust=1.3, gloss=0.34, sharp=40)
    zf = ZP + 0.163
    for sx in (-1, 1):
        arm = [(sx * 0.094, zf - 0.002), (sx * 0.134, zf - 0.002), (sx * 0.134, zf + 0.010), (sx * 0.062, ZP + 0.262),
               (sx * 0.034, ZP + 0.262), (sx * 0.034, ZP + 0.236), (sx * 0.050, ZP + 0.230)]
        yoke.extrude(arm, 0.040, m=T(0, HY, 0) @ R('X', 90), bevel=0.004)
    bush = P.part(BRASS, col=[0.90, 0.80, 0.62], sharp=45)
    bush.lathe([(0.016, 0.228), (0.044, 0.228), (0.048, 0.233), (0.048, 0.258), (0.040, 0.264), (0.016, 0.264)],
               segs=16, m=zo)

    # ---- the wheel: its own node on the stem axis
    P.node("Wheel", T(0, HY, ZW))
    wh = P.part(PAINT, node="Wheel", col=RED, wear=2.0, rust=1.35, gloss=0.44, sharp=55)
    handwheel(wh, (0, HY, ZW - 0.004), (0, 0, 1), WR, r=0.0185, spokes=5, hub_r=0.050, hub_h=0.034, dish=0.022,
              segs=32, tsegs=8)
    wn = P.part(STEEL, node="Wheel", col=[0.9, 0.9, 0.9], rust=1.1, sharp=50)
    wn.hexbolt((0, HY, ZW + 0.030), (0, 0, 1), r=0.024, h=0.014, spin=0.3)
    tip = [(0.0125, 0.0)]
    z = 0.003
    while z < 0.016:
        tip += [(0.0118, z), (0.0138, z + 0.003)]
        z += 0.006
    wn.lathe(tip + [(0.0115, 0.022), (0.0, 0.024)], segs=8, m=orient((0, HY, ZW + 0.043), (0, 0, 1)))

    # ---- two strap brackets holding the riser off the wall
    br = P.part(STEEL, col=[0.80, 0.80, 0.78], rust=1.6, sharp=45)
    rs = RP + 0.004
    for by in (0.70, 1.523):
        path = [V(-rs, by, 0.004), V(-rs, by, ZP)]
        path += [V(rs * math.cos(math.radians(a)), by, ZP + rs * math.sin(math.radians(a))) for a in range(160, 19, -20)]
        path += [V(rs, by, ZP), V(rs, by, 0.004)]
        band(br, path, 0.046, 0.006)
        for sx in (-1, 1):
            br.box(0.078, 0.060, 0.006, m=T(sx * (rs + 0.036), by, 0.003), bevel=0.0015)
            nut(bolts, (sx * (rs + 0.044), by, 0.006), (0, 0, 1), r=0.011, h=0.009, spin=sx * 0.7)

    # ---- stamped brass valve tag wired to the yoke
    tag = P.part(DECAL, img="w1c_tag_valve", kind="brass", w=0.066, h=0.066, uvscale=2.4, sharp=60)
    tag.lathe([(0.0, 0.0), (0.033, 0.0), (0.033, 0.0018), (0.0, 0.0018)], segs=18, m=R('X', 90))
    tc = V(-0.150, HY - 0.152, ZP + 0.178)
    tag.xf(T(*tc) @ R('Z', 14) @ R('X', -9))
    wire = P.part(STEEL, col=[0.8, 0.8, 0.8], rust=1.3, sharp=60)
    hole = tc + V(-0.013, 0.025, 0.004)
    wire.tube([hole, V(-0.126, HY - 0.030, ZP + 0.186), V(-0.126, HY + 0.026, ZP + 0.190),
               V(-0.070, HY + 0.026, ZP + 0.192), V(-0.070, HY - 0.030, ZP + 0.188), V(-0.120, HY - 0.036, ZP + 0.184),
               hole + V(0.004, 0.004, 0.002)], 0.0013, segs=4)

    def hook(tx, a):
        Pp = tx.P
        n1 = tx.fbm(3.0, 3, 4101)
        d = np.linalg.norm(Pp - np.array([0.0, HY, ZP + 0.21]), axis=1)
        weep = ss(0.0, -0.30, Pp[:, 1] - HY) * ss(0.09, 0.02, np.abs(Pp[:, 0])) * ss(ZP + 0.05, ZP + 0.20, Pp[:, 2])
        tx.F["lime"] = (ss(0.085, 0.028, d) * (0.3 + 0.7 * n1) * 0.75 + weep * n1 * 0.45).astype(np.float32)
        tx.F["rust"] = (ss(0.30, 0.02, Pp[:, 1]) * 0.30 + (n1 - 0.5) * 0.28).astype(np.float32)
        tx.F["dirt"] = (ss(0.35, 0.02, Pp[:, 1]) * 0.5 + ss(0.5, 0.85, n1) * 0.2).astype(np.float32)
    P.hook = hook
    return P


# =====================================================================================================================
# 7. Three-phase fused safety switch: open door, porcelain fuse blocks, copper bus, throw lever
# =====================================================================================================================
def build_breaker_box():
    W, H, D = BRK["w"], BRK["h"], BRK["d"]
    AY, AZ = BRK["axis_y"], BRK["axis_z"]
    P = K.Prop("prop_campaign_breaker_box", ["breaker"], edge_r=0.005, ao_dist=0.25, cav_dist=0.018, voxel=0.008,
               streak_len=0.18, dust=0.35, seed=57, normal_strength=3.0, max_mb=2.4, detail=1.6, streak=0.6)
    GREY = [0.150, 0.165, 0.150]
    ZB = 0.019                                            # face of the slate back board
    PX = (-0.14, 0.0, 0.14)                               # the three poles
    FT, FB = -0.030, -0.200                               # fuse clip heights
    FZ = (0, 0, 1)
    bolts = P.part(STEEL, rust=1.6, sharp=50)

    # ---- sheet-steel enclosure: outer skin, rolled front lip, inner skin and back, with four lagged ears
    enc = P.part(PAINT, col=GREY, wear=1.9, rust=1.9, gloss=0.32, sharp=38)
    enc.rrloft(W, H, 0.014, [(0.004, 0.0), (0.0, 0.004), (0.0, D - 0.003), (0.002, D), (0.014, D), (0.014, D - 0.003),
                             (0.003, D - 0.003), (0.003, 0.003)], n=3, m=R('X', 90), caps=(False, True))
    for sx in (-1, 1):
        for sy in (-1, 1):
            enc.box(0.070, 0.056, 0.005, m=T(sx * 0.21, sy * (H / 2 + 0.020), 0.0025), bevel=0.0015)
            nut(bolts, (sx * 0.21, sy * (H / 2 + 0.027), 0.005), FZ, r=0.010, h=0.008, spin=sx + sy * 0.4)
    slate = P.part(PLASTIC, col=[0.085, 0.090, 0.095], rough=0.62, sharp=45)
    slate.box(0.54, 0.77, 0.016, m=T(0, 0, 0.011), bevel=0.002)
    for sx in (-1, 1):
        for sy in (-1, 1):
            nut(bolts, (sx * 0.252, sy * 0.366, ZB), FZ, r=0.006, h=0.004, spin=sx * sy, cheap=True)

    # ---- copper: break jaws over the hinge jaws, line and load bus, lugs, the fuse clips
    cu = P.part(COPPER, sharp=45, verd=0.7)
    por = P.part(ENAMEL, col=[0.86, 0.85, 0.80], wear=1.3, rust=0.5, sharp=45)
    fus = P.part(PLASTIC, col=[0.270, 0.085, 0.060], rough=0.60, sharp=50)
    fer = P.part(BRASS, col=[0.95, 0.90, 0.80], sharp=50)
    for px in PX:
        for jy, jh in ((AY + 0.150, 0.040), (AY, 0.046)):
            for s in (-1, 1):
                cu.box(0.004, 0.030, jh, m=T(px + s * 0.0055, jy, ZB + jh / 2), bevel=0.001)
            cu.box(0.032, 0.036, 0.006, m=T(px, jy, ZB + 0.003), bevel=0.001)
        cu.box(0.016, 0.066, 0.004, m=T(px, AY + 0.200, ZB + 0.002))
        cu.box(0.016, 0.086, 0.004, m=T(px, AY - 0.060, ZB + 0.002))
        cu.box(0.016, 0.056, 0.004, m=T(px, FB - 0.046, ZB + 0.002))
        for ly in (AY + 0.246, FB - 0.086):
            cu.box(0.028, 0.030, 0.020, m=T(px, ly, ZB + 0.010), bevel=0.002)
            nut(bolts, (px, ly, ZB + 0.020), FZ, r=0.0075, h=0.006, spin=px * 11 + ly)
        # porcelain fuse block: base, two raised pads, spring clips, the cartridge with brass ferrules
        por.box(0.092, 0.252, 0.022, m=T(px, (FT + FB) / 2, ZB + 0.011), bevel=0.004, segs=2)
        zf = ZB + 0.060
        for fy in (FT, FB):
            por.box(0.092, 0.042, 0.016, m=T(px, fy, ZB + 0.030), bevel=0.004)
            cu.box(0.052, 0.030, 0.004, m=T(px, fy, ZB + 0.040))
            for s in (-1, 1):
                cu.box(0.004, 0.026, 0.036, m=T(px + s * 0.0200, fy, ZB + 0.058), bevel=0.001)
        fus.lathe([(0.0165, FB + 0.020), (0.0165, FT - 0.020)], segs=14, m=T(px, 0, zf))
        for y0, y1 in ((FB - 0.013, FB + 0.021), (FT - 0.021, FT + 0.013)):
            fer.lathe([(0.0, y0), (0.0180, y0), (0.0185, y0 + 0.002), (0.0185, y1 - 0.002), (0.0180, y1), (0.0, y1)],
                      segs=14, m=T(px, 0, zf))
    # fibre phase barriers and a ground bar
    fib = P.part(PLASTIC, col=[0.20, 0.115, 0.065], rough=0.74, sharp=50)
    for bx in (-0.07, 0.07):
        fib.box(0.004, 0.262, 0.074, m=T(bx, (FT + FB) / 2, ZB + 0.037), bevel=0.0012)
    cu.box(0.105, 0.016, 0.006, m=T(-0.195, -0.345, ZB + 0.003), bevel=0.001)
    for k in range(3):
        nut(bolts, (-0.230 + 0.035 * k, -0.345, ZB + 0.006), FZ, r=0.005, h=0.004, spin=k, cheap=True)
    # cloth-covered feeders: line side up to the riser hub, load side down to the bottom conduit
    cab = P.part(RUBBER, col=[0.52, 0.50, 0.47], sharp=40)
    for px in PX:
        pipe(cab, [V(px, AY + 0.258, ZB + 0.012), V(px * 0.75, 0.385, 0.036), V(px * 0.22, H / 2 - 0.004, 0.058)],
             0.0085, segs=7, bend=0.035, n=4)
        pipe(cab, [V(px, FB - 0.098, ZB + 0.012), V(px * 0.6 - 0.05, -0.375, 0.040), V(-0.12 + px * 0.1, -H / 2 + 0.004, 0.066)],
             0.0085, segs=7, bend=0.035, n=4)

    # ---- the throw: one shaft carries the three blades inside and the handle outside (node "Lever", rest = OFF)
    piv = V(0.0, AY, AZ)
    P.node("Lever", T(*piv))
    OFFB = T(*piv) @ R('X', 70.0) @ T(*(-piv))           # blades stand straight up in the jaws when ON
    OFFH = T(*piv) @ R('X', 105.0) @ T(*(-piv))          # the handle leads the blades by 35 degrees
    sh = P.part(STEEL, node="Lever", col=[0.9, 0.9, 0.9], rust=0.9, sharp=40)
    sh.lathe([(0.0, -0.215), (0.0075, -0.215), (0.0075, 0.372)], segs=8, m=orient(tuple(piv), (1, 0, 0)))
    bl = P.part(COPPER, node="Lever", sharp=45, verd=0.4)
    cb = P.part(PLASTIC, node="Lever", col=[0.030, 0.028, 0.026], rough=0.45, sharp=45)
    for px in PX:
        bl.box(0.0055, 0.162, 0.020, m=OFFB @ T(px, AY + 0.069, AZ), bevel=0.0012)
        nut(sh, tuple(OFFB @ V(px, AY + 0.118, AZ + 0.026)), tuple(OFFB.to_3x3() @ V(0, 0, 1)), r=0.005, h=0.004, cheap=True)
    cb.box(0.336, 0.022, 0.016, m=OFFB @ T(0, AY + 0.118, AZ + 0.018), bevel=0.003)
    hub = P.part(PAINT, node="Lever", col=[0.50, 0.060, 0.045], wear=1.9, rust=1.4, gloss=0.42, sharp=40)
    hub.lathe([(0.012, 0.0), (0.034, 0.0), (0.038, 0.004), (0.038, 0.020), (0.030, 0.026), (0.012, 0.026)], segs=16,
              m=orient((W / 2 + 0.010, AY, AZ), (1, 0, 0)))
    hub.box(0.010, 0.220, 0.030, m=OFFH @ T(W / 2 + 0.024, AY + 0.120, AZ), bevel=0.003)
    nut(sh, (W / 2 + 0.036, AY, AZ), (1, 0, 0), r=0.012, h=0.009, spin=0.2)
    grip = P.part(PLASTIC, node="Lever", col=[0.035, 0.032, 0.030], rough=0.5, sharp=50)
    gprof = [(0.0, -0.008), (0.015, -0.008)]
    for k in range(6):
        y0 = 0.002 + k * 0.015
        gprof += [(0.0168, y0), (0.0152, y0 + 0.0075)]
    gprof += [(0.0168, 0.094), (0.011, 0.100), (0.0, 0.101)]
    grip.lathe(gprof, segs=12, m=OFFH @ T(W / 2 + 0.024, AY + 0.214, AZ))
    # fixed parts of the mechanism: shaft bearings on the slate, the cast quadrant with its stops on the side
    for bx in (-0.205, 0.235):
        bolts.box(0.018, 0.034, AZ - ZB + 0.012, m=T(bx, AY, ZB + (AZ - ZB + 0.012) / 2), bevel=0.002)
    quad_ = P.part(IRON, col=[0.85, 0.85, 0.85], rust=1.3, sharp=40)
    sector = [(0.0, -0.030)] + [(-0.098 * math.sin(math.radians(a)), 0.098 * math.cos(math.radians(a)))
                                for a in range(12, 129, 9)]
    quad_.extrude(sector, 0.008, m=T(W / 2 + 0.004, AY, AZ) @ R('Y', 90), bevel=0.0015)
    for a in (20.0, 120.0):
        quad_.lathe([(0.0065, 0.0), (0.0065, 0.030), (0.005, 0.033), (0.0, 0.033)], segs=8,
                    m=orient((W / 2 + 0.008, AY + 0.084 * math.cos(math.radians(a)), AZ + 0.084 * math.sin(math.radians(a))),
                             (1, 0, 0)))

    # ---- door (node "Door"): closed-pose geometry, posed open on its hinge line
    hinge = V(-W / 2 - 0.004, 0.0, D + 0.006)
    AJ = hinge_node(P, "Door", hinge, 'Y', -BRK["door_open_deg"])
    DW, DH = W + 0.010, H + 0.010
    dr = P.part(PAINT, node="Door", col=GREY, wear=1.8, rust=1.8, gloss=0.32, sharp=38)
    dr.rrloft(DW, DH, 0.014, [(0.004, 0.0), (0.0, 0.004), (0.0, 0.019), (0.002, 0.020), (0.011, 0.020), (0.011, 0.018),
                              (0.0035, 0.018), (0.0035, 0.0035)], n=3, m=T(0.001, 0, D + 0.022) @ R('X', -90))
    dr.box(0.47, 0.70, 0.005, m=T(0.001, 0, D + 0.0235), bevel=0.0035, segs=2)
    for hy in (-0.30, 0.0, 0.30):
        dr.box(0.046, 0.062, 0.003, m=T(-W / 2 + 0.024, hy, D + 0.0235), bevel=0.001)
    dh = P.part(STEEL, node="Door", col=[0.9, 0.9, 0.9], rust=1.3, sharp=45)
    for hy in (-0.30, 0.0, 0.30):
        for dy in (-0.018, 0.018):
            dh.rivet((-W / 2 + 0.028, hy + dy, D + 0.025), FZ, r=0.005, segs=6, sink=0.0005)
    dh.lathe([(0.020, 0.0), (0.020, 0.005), (0.014, 0.010), (0.0, 0.011)], segs=12, m=orient((0.268, 0.0, D + 0.022), FZ))
    dh.box(0.014, 0.080, 0.012, m=T(0.268, -0.012, D + 0.038) @ R('Z', 24), bevel=0.003)
    dh.box(0.040, 0.034, 0.004, m=T(DW / 2 + 0.010, -0.115, D + 0.012), bevel=0.001)
    plate(P, "placard_hv", 0.215, 0.143, T(0.001, 0.170, D + 0.026), node="Door", pose=AJ)
    plate(P, "w1c_plate_switch", 0.130, 0.078, T(0.001, -0.205, D + 0.026), kind="brass", node="Door", pose=AJ)
    plate(P, "w1c_card_circuit", 0.200, 0.262, T(0.030, 0.040, D + 0.0185) @ R('Y', 180), kind="paper", node="Door",
          pose=AJ, rivets=False, uvscale=2.4, r=0.002)
    for cx_, cw_, cy_, ch_ in ((0.030 - 0.104, 0.008, 0.040, 0.270), (0.030 + 0.104, 0.008, 0.040, 0.270),
                               (0.030, 0.216, 0.040 - 0.135, 0.008)):
        dh.box(cw_, ch_, 0.004, m=T(cx_, cy_, D + 0.0165), bevel=0.001)
    dr.xf(AJ)
    dh.xf(AJ)
    hb = P.part(STEEL, col=[0.85, 0.85, 0.85], rust=1.4, sharp=45)
    for hy in (-0.30, 0.0, 0.30):
        hb.lathe([(0.0, -0.040), (0.0072, -0.040), (0.0072, 0.040), (0.0040, 0.044), (0.0, 0.045)], segs=8,
                 m=T(hinge.x, hy, hinge.z))
        hb.box(0.004, 0.062, 0.030, m=T(-W / 2 - 0.002, hy, D - 0.012), bevel=0.001)

    # ---- conduit: the riser hub on top (the level's conduit carries on from the coupling), two runs into the wall
    cd = P.part(GALV, col=[0.85, 0.85, 0.83], rust=1.7, sharp=40)
    nut(cd, (0.0, H / 2, 0.060), (0, 1, 0), r=0.054, h=0.012, spin=0.3)
    cd.lathe([(0.0375, 0.012), (0.0375, 0.126), (0.0450, 0.129), (0.0450, 0.166), (0.0400, 0.170), (0.0, 0.170)],
             segs=14, m=T(0.0, H / 2, 0.060))
    nut(cd, (0.190, H / 2, 0.075), (0, 1, 0), r=0.027, h=0.008, spin=0.1)
    pipe(cd, [V(0.190, H / 2, 0.075), V(0.190, H / 2 + 0.085, 0.075), V(0.190, H / 2 + 0.085, 0.0)], 0.017, segs=8,
         bend=0.045)
    nut(cd, (-0.120, -H / 2, 0.070), (0, -1, 0), r=0.031, h=0.008, spin=0.5)
    pipe(cd, [V(-0.120, -H / 2, 0.070), V(-0.120, -H / 2 - 0.078, 0.070), V(-0.120, -H / 2 - 0.078, 0.0)], 0.021,
         segs=8, bend=0.048)
    for cx_, cy_, cr_ in ((0.190, H / 2 + 0.085, 0.017), (-0.120, -H / 2 - 0.078, 0.021)):
        cd.lathe([(cr_ + 0.014, 0.0), (cr_ + 0.014, 0.004), (cr_ + 0.004, 0.008), (cr_, 0.008)], segs=10,
                 m=orient((cx_, cy_, 0.0), FZ))

    # ---- pilot lamp on the roof (node "PilotLamp", origin at the base of the lens)
    lb = P.part(IRON, col=[0.75, 0.75, 0.75], rust=1.0, sharp=42)
    lx, lz = -0.215, 0.100
    lb.lathe([(0.031, 0.0), (0.031, 0.006), (0.025, 0.012), (0.021, 0.018), (0.0195, 0.018)], segs=14, m=T(lx, H / 2, lz))
    P.node("PilotLamp", T(lx, H / 2 + 0.016, lz))
    lens = P.part(LAMP, node="PilotLamp", col=[0.55, 0.05, 0.04], sharp=60, uvscale=1.6)
    lens.lathe([(0.0190, 0.0), (0.0186, 0.012), (0.0150, 0.024), (0.0080, 0.031), (0.0, 0.033)], segs=12,
               m=T(lx, H / 2 + 0.016, lz))
    for k in range(2):
        a = k * PI / 2 + PI / 4
        pts = [V(lx + 0.027 * math.cos(a) * math.cos(math.radians(t)), H / 2 + 0.010 + 0.046 * math.sin(math.radians(t)),
                 lz + 0.027 * math.sin(a) * math.cos(math.radians(t))) for t in range(0, 181, 30)]
        bolts.tube(pts, 0.0018, segs=4)

    def hook(tx, a):
        Pp = tx.P
        tx.gnd[:] = 0.0
        n1, n2 = tx.fbm(3.0, 3, 5701), tx.fbm(1.1, 3, 5702)
        low = ss(-0.10, -0.43, Pp[:, 1])
        tx.F["rust"] = (low * 0.30 + (n1 - 0.5) * 0.35 + ss(0.5, 0.8, n2) * 0.25).astype(np.float32)
        tx.F["dirt"] = (low * 0.35 + ss(0.5, 0.85, n1) * 0.2).astype(np.float32)
        d = np.linalg.norm(Pp - np.array([PX[2], FT, ZB + 0.06]), axis=1)
        inside = (Pp[:, 2] < D - 0.004) & (np.abs(Pp[:, 0]) < W / 2 - 0.004) & (np.abs(Pp[:, 1]) < H / 2 - 0.004)
        tx.F["soot"] = (ss(0.14, 0.02, d + (n1 - 0.5) * 0.05) * 0.85 * inside).astype(np.float32)   # one fuse let go
        # the inside face of the door spent its life shut against the gasket: far fewer drip streaks, less rust
        L, LN = tx.local()
        inner = (tx.part == dr.index) & (LN[:, 2] < -0.5)
        tx.F["streak"] = (tx.F["streak"] * np.where(inner, 0.30, 1.0)).astype(np.float32)
        tx.F["rust"] = (tx.F["rust"] - inner * 0.18).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        for word, ang in (("w1c_on", 56.0), ("w1c_off", 84.0)):
            ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
            M = frame((W / 2 + 0.008, AY + 0.062 * ca, AZ + 0.062 * sa), (1, 0, 0), up=(0, ca, sa))
            emboss(tx, alb, rough, hgt, word, M, 0.040, 0.020, height=0.0016, parts=[quad_.index], depth=0.004)
        # paper rating band round each cartridge
        m = tx.part == fus.index
        if m.any():
            yy = tx.P[m][:, 1]
            mid = (FT + FB) / 2
            bandm = ss(0.046, 0.042, np.abs(yy - mid))
            edge = ss(0.004, 0.0, np.abs(np.abs(yy - mid) - 0.036))
            n = K.fbm(tx.P[m] * 60.0, 2, 5710)
            paper = C(0.74, 0.68, 0.54) * (0.8 + 0.3 * n[:, None])
            col = mix(paper, C(0.10, 0.09, 0.08), edge * 0.8)
            keep = 1 - np.clip(tx.F["soot"][m], 0, 1)
            alb[m] = mix(alb[m], col, bandm * keep)
            rough[m] = mix(rough[m], 0.85, bandm)
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


# =====================================================================================================================
# 3. CID field tape / bodycam playback unit
# =====================================================================================================================
def brighten(tx, alb, rough, metal, parts, col, r0=0.30, k=0.75):
    """Machined / plated finish the photo tiles cannot give: pull the listed parts toward a clean bright metal."""
    m = np.isin(tx.part, parts)
    if m.any():
        keep = 1 - np.clip(tx.cav[m] * 1.2 + tx.ao[m] * 0.5, 0, 1) * 0.7
        alb[m] = mix(alb[m], np.asarray(col, np.float32) * (0.9 + 0.2 * K.fbm(tx.P[m] * 900.0, 2, 77)[:, None]), k * keep)
        rough[m] = mix(rough[m], r0, k * keep)
        metal[m] = np.maximum(metal[m], 0.92 * k * keep)


def build_tape_deck():
    W, Dp, DY = DECK["w"], DECK["d"], DECK["deck_y"]
    P = K.Prop("prop_campaign_tape_deck", ["deck"], edge_r=0.002, ao_dist=0.09, cav_dist=0.008, voxel=0.004,
               streak_len=0.05, dust=0.45, seed=73, normal_strength=2.6, max_mb=2.4, detail=3.2, streak=0.5)
    OD = [0.205, 0.220, 0.135]
    FZ, UP = (0, 0, 1), (0, 1, 0)
    FLAT = lambda x, y, z: frame((x, y, z), UP, up=(0, 0, -1))      # plate lying on the deck, reading from the front
    bright, steel = [], P.part(STEEL, col=[1.1, 1.1, 1.1], rust=0.5, sharp=50)
    bright.append(steel.index)

    # ---- lower case: olive steel shell, aluminium rim band, rubber feet, the dark wrinkle-finish deck plate
    case = P.part(PAINT, col=OD, wear=1.7, rust=0.8, gloss=0.40, sharp=38)
    case.rrloft(W, Dp, 0.018, [(0.004, 0.006), (0.0, 0.010), (0.0, 0.100), (0.0015, 0.103), (0.0045, 0.103),
                               (0.0045, 0.094)], n=3, caps=(True, False))
    trim = P.part(STEEL, col=[1.25, 1.25, 1.22], rust=0.35, sharp=40)
    # the band's edges tuck into the shell (bottom behind the wall, top over the lip) so no open edge can be seen
    trim.rrloft(W + 0.003, Dp + 0.003, 0.0195, [(0.0030, 0.0890), (0.0, 0.0905), (0.0, 0.1025), (0.0015, 0.104),
                                                (0.0035, 0.104), (0.0040, 0.1025)], n=3, caps=(False, False))
    for k in range(7):
        x = -0.15 + 0.05 * k
        for sz in (-1, 1):
            trim.rivet((x, 0.0965, sz * (Dp / 2 + 0.0015)), (0, 0, sz), r=0.0022, segs=5, sink=0.0003)
    feet = P.part(RUBBER, col=[0.5, 0.5, 0.5], sharp=45)
    for sx in (-1, 1):
        for sz in (-1, 1):
            feet.lathe([(0.0, 0.0), (0.011, 0.0), (0.012, 0.002), (0.012, 0.0065), (0.0, 0.0065)], segs=10,
                       m=T(sx * 0.145, 0, sz * 0.100))
    deck = P.part(PAINT, col=[0.080, 0.085, 0.080], wear=1.1, rust=0.5, gloss=0.52, sharp=40)
    deck.box(W - 0.009, 0.004, Dp - 0.009, m=T(0, DY - 0.002, 0), bevel=0.001)
    for sx in (-0.165, 0.0, 0.165):
        for sz in (-0.122, 0.122):
            nut(steel, (sx, DY, sz), UP, r=0.0028, h=0.0012, spin=sx * 40 + sz, cheap=True)

    # ---- reels (nodes ReelL / ReelR, pivot on the spindle): aluminium flanges, the tape pack, three-finger spindle
    tapes = []

    def reel(node, c, rp, spin):
        P.node(node, T(*c))
        m = T(c[0], DY, c[2]) @ R('Y', spin)
        a, b = 0.0040, 0.0125
        al = P.part(STEEL, node=node, col=[1.30, 1.30, 1.30], rust=0.15, sharp=40)
        bright.append(al.index)
        al.lathe([(0.0, 0.0025), (0.0635, 0.0025), (0.0635, a), (0.0, a)], segs=28, m=m)
        tp = P.part(PLASTIC, node=node, col=[0.150, 0.080, 0.048], rough=0.34, sharp=50)
        tapes.append((tp.index, c[0], c[2]))
        tp.lathe([(0.0215, a), (rp, a), (rp, b), (0.0215, b)], segs=28, m=m)
        al.lathe([(0.0, b), (0.0235, b), (0.0235, b + 0.0016), (0.0, b + 0.0016)], segs=18, m=m)
        al.lathe([(0.0560, b), (0.0635, b), (0.0635, b + 0.0016), (0.0560, b + 0.0016), (0.0560, b)], segs=28, m=m)
        for k in range(3):
            al.extrude([(0.020, -0.0105), (0.0585, -0.0060), (0.0585, 0.0060), (0.020, 0.0105)], 0.0016,
                       m=m @ R('Y', k * 120.0 + 15.0) @ T(0, b + 0.0008, 0) @ R('X', -90))
            al.box(0.0030, 0.0060, 0.0070, m=m @ R('Y', k * 120.0 + 75.0) @ T(0.0105, b + 0.0046, 0))
        al.lathe([(0.0085, b + 0.0016), (0.0085, b + 0.0075), (0.0060, b + 0.0095), (0.0, b + 0.0095)], segs=10, m=m)
    reel("ReelL", DECK["reel_l"], 0.052, 10.0)
    reel("ReelR", DECK["reel_r"], 0.031, 47.0)

    # ---- tape path: off the supply pack, round a guide, across the three heads, capstan and pinch roller, home
    ty = DY + 0.0085
    line = [(-0.1368, -0.045), (-0.1345, -0.010), (-0.1262, 0.024), (-0.1215, 0.0345), (-0.112, 0.0385), (0.0, 0.0385),
            (0.112, 0.0385), (0.1215, 0.0345), (0.1255, 0.024), (0.1210, -0.010), (0.1162, -0.045)]
    pts = [V(x, ty, z) for x, z in line]
    ups = []
    for i in range(len(pts)):
        t_ = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ups.append(V(-t_.z, 0, t_.x))
    tape = P.part(PLASTIC, col=[0.150, 0.080, 0.048], rough=0.30, sharp=60)
    tape.sweep(pts, [(-0.0003, -0.0032), (0.0003, -0.0032), (0.0003, 0.0032), (-0.0003, 0.0032)], ups=ups)
    for gx in (-0.118, 0.118):
        steel.lathe([(0.0062, 0.0), (0.0062, 0.0130), (0.0080, 0.0135), (0.0080, 0.0150), (0.0, 0.0150)], segs=10,
                    m=T(gx, DY, 0.030))
    head = P.part(PLASTIC, col=[0.032, 0.032, 0.034], rough=0.55, sharp=45)
    head.box(0.088, 0.017, 0.021, m=T(0, DY + 0.0085, 0.0265), bevel=0.003, segs=2)
    for hx in (-0.027, 0.0, 0.027):
        steel.box(0.012, 0.0085, 0.003, m=T(hx, ty, 0.0368), bevel=0.0008)
        nut(steel, (hx, DY + 0.017, 0.024), UP, r=0.0022, h=0.001, spin=hx * 90, cheap=True)
    steel.lathe([(0.0030, 0.0), (0.0030, 0.0160), (0.0, 0.0165)], segs=8, m=T(0.070, DY, 0.0352))
    pinch = P.part(RUBBER, col=[0.42, 0.42, 0.42], sharp=45)
    pinch.lathe([(0.0030, 0.0025), (0.0105, 0.0025), (0.0105, 0.0145), (0.0030, 0.0145)], segs=14, m=T(0.070, DY, 0.0494))
    steel.box(0.030, 0.0025, 0.007, m=T(0.081, DY + 0.0160, 0.0537) @ R('Y', -22), bevel=0.0008)
    steel.lathe([(0.0040, 0.0), (0.0040, 0.0185), (0.0, 0.0190)], segs=8, m=T(0.0935, DY, 0.0585))

    # ---- control strip: VU meter, function selector, three toggles, volume, pilot jewel, jacks, counter, legends
    vx, vy, vz = DECK["vu"]
    bez = P.part(PLASTIC, col=[0.030, 0.030, 0.032], rough=0.42, sharp=45)
    bez.rrloft(0.066, 0.046, 0.006, [(0.0, 0.0), (0.0, 0.0060), (0.0010, 0.0070), (0.0050, 0.0070), (0.0060, 0.0062),
                                     (0.0060, 0.0025)], n=3, caps=(False, False), m=T(vx, DY, vz))
    P.node("Glow", T(vx, vy, vz))
    plate(P, "w1c_vu", 0.0545, 0.0345, FLAT(vx, DY + 0.0003, vz), kind="dial", node="Glow", rivets=False, uvscale=3.0,
          r=0.002)
    knob = P.part(PLASTIC, col=[0.028, 0.027, 0.026], rough=0.40, sharp=50)
    kx, kz = -0.052, 0.096
    knob.lathe([(0.0170, 0.0), (0.0170, 0.0030), (0.0135, 0.0050), (0.0130, 0.0165), (0.0110, 0.0185), (0.0, 0.0185)],
               segs=18, m=T(kx, DY, kz))
    knob.box(0.0040, 0.0030, 0.0300, m=T(kx, DY + 0.0195, kz) @ R('Y', 38), bevel=0.001)
    knob.lathe([(0.0110, 0.0), (0.0110, 0.0030), (0.0085, 0.0045), (0.0080, 0.0140), (0.0065, 0.0155), (0.0, 0.0155)],
               segs=16, m=T(0.066, DY, kz))
    steel.box(0.0012, 0.0010, 0.0075, m=T(0.066, DY + 0.0158, kz - 0.0035) @ R('Y', 0), bevel=0.0)
    for i, tx_ in enumerate((-0.012, 0.012, 0.036)):
        nut(steel, (tx_, DY, kz), UP, r=0.0058, h=0.0030, spin=i * 0.5)
        lean = (-18.0, 16.0, -18.0)[i]
        steel.lathe([(0.0020, 0.0), (0.0030, 0.0130), (0.0026, 0.0150), (0.0, 0.0155)], segs=8,
                    m=T(tx_, DY + 0.0028, kz) @ R('X', lean))
    steel.lathe([(0.0080, 0.0), (0.0080, 0.0030), (0.0060, 0.0042), (0.0056, 0.0042)], segs=12, m=T(0.094, DY, 0.084))
    lens = P.part(LAMP, node="Glow", col=[0.60, 0.05, 0.04], sharp=60, uvscale=2.0)
    lens.lathe([(0.0056, 0.0030), (0.0052, 0.0058), (0.0032, 0.0074), (0.0, 0.0078)], segs=10, m=T(0.094, DY, 0.084))
    hole = P.part(SOOT, sharp=60)
    for jx in (0.118, 0.142):
        nut(steel, (jx, DY, 0.100), UP, r=0.0066, h=0.0030, spin=jx * 30)
        hole.lathe([(0.0040, 0.0032), (0.0, 0.0032)], segs=8, m=T(jx, DY, 0.100))
    cnt = P.part(PLASTIC, col=[0.030, 0.030, 0.032], rough=0.42, sharp=45)
    cnt.rrloft(0.038, 0.018, 0.003, [(0.0, 0.0), (0.0, 0.0040), (0.0030, 0.0040), (0.0030, 0.0012)], n=2,
               caps=(False, False), m=T(0.130, DY, 0.066))
    plate(P, "w1c_counter", 0.0320, 0.0120, FLAT(0.130, DY + 0.0002, 0.066), kind="dial", rivets=False, uvscale=3.0,
          r=0.001)
    plate(P, "w1c_legend_deck", 0.235, 0.0132, FLAT(0.0425, DY, 0.1215), kind="paper", rivets=False, uvscale=3.0,
          r=0.001)
    plate(P, "w1c_plate_deck", 0.070, 0.0225, FLAT(0.0, DY, -0.1115), uvscale=3.0, r=0.0015)

    # ---- outside: two draw latches hanging open, a bail handle on the left end, the evidence tag
    lat = P.part(STEEL, col=[1.05, 1.05, 1.02], rust=0.7, sharp=45)
    for lx in (-0.10, 0.10):
        lat.box(0.022, 0.022, 0.003, m=T(lx, 0.074, Dp / 2 + 0.0015), bevel=0.0008)
        lat.box(0.016, 0.034, 0.0025, m=T(lx, 0.054, Dp / 2 + 0.0062) @ R('X', -14), bevel=0.0008)
        # fixed up axis: a carried frame collapses on the U's two square bends and twists the bottom run inside out
        lat.tube([V(lx - 0.007, 0.071, Dp / 2 + 0.004), V(lx - 0.007, 0.034, Dp / 2 + 0.0125),
                  V(lx + 0.007, 0.034, Dp / 2 + 0.0125), V(lx + 0.007, 0.071, Dp / 2 + 0.004)], 0.0012, segs=4, up=FZ)
        for dy in (-0.006, 0.006):
            lat.rivet((lx, 0.074 + dy, Dp / 2 + 0.003), FZ, r=0.0022, segs=5, sink=0.0003)
    for hz in (-0.045, 0.045):
        lat.box(0.004, 0.018, 0.016, m=T(-W / 2 - 0.002, 0.064, hz), bevel=0.001)
    lat.tube([V(-W / 2 - 0.004, 0.064, -0.045), V(-W / 2 - 0.011, 0.032, -0.045), V(-W / 2 - 0.011, 0.032, 0.045),
              V(-W / 2 - 0.004, 0.064, 0.045)], 0.0030, segs=6)
    grip = P.part(PLASTIC, col=[0.030, 0.029, 0.028], rough=0.5, sharp=50)
    grip.lathe([(0.0, 0.0), (0.0066, 0.0), (0.0066, 0.060), (0.0, 0.060)], segs=10, m=orient((-W / 2 - 0.011, 0.032, -0.030), FZ))
    TG = frame((0.150, 0.046, Dp / 2 + 0.0025), FZ) @ R('Z', -8)
    plate(P, "w1c_tag_evidence", 0.044, 0.080, TG, kind="paper", rivets=False, uvscale=2.6, r=0.003, rim=[0.70, 0.60, 0.40])
    twine = P.part(FABRIC, col=[0.50, 0.42, 0.28], sharp=60)
    twine.tube([TG @ V(0.0, 0.034, 0.002), V(0.128, 0.084, Dp / 2 + 0.004), V(0.109, 0.079, Dp / 2 + 0.004)], 0.0009, segs=4)

    # ---- lid (node "Lid"): shell, rim band, instruction card, the hand mic in its clips, stays, the coiled cord
    LJ = hinge_node(P, "Lid", (0.0, 0.104, -Dp / 2), 'X', -DECK["lid_open_deg"])
    lid = P.part(PAINT, node="Lid", col=OD, wear=1.7, rust=0.8, gloss=0.40, sharp=38)
    lid.rrloft(W, Dp, 0.018, [(0.004, 0.0), (0.0, 0.004), (0.0, 0.042), (0.0015, 0.045), (0.0045, 0.045), (0.0045, 0.004)],
               n=3, m=T(0, 0.150, 0) @ R('X', 180))
    ltrim = P.part(STEEL, node="Lid", col=[1.25, 1.25, 1.22], rust=0.35, sharp=40)
    ltrim.rrloft(W + 0.003, Dp + 0.003, 0.0195, [(0.0040, 0.1055), (0.0035, 0.104), (0.0015, 0.104), (0.0, 0.1055),
                                                 (0.0, 0.1175), (0.0030, 0.1185)], n=3, caps=(False, False))
    for lx in (-0.10, 0.10):
        ltrim.box(0.016, 0.010, 0.0045, m=T(lx, 0.112, Dp / 2 + 0.0035), bevel=0.001)
    mic = P.part(PLASTIC, node="Lid", col=[0.030, 0.030, 0.031], rough=0.46, sharp=45)
    mic.rrloft(0.086, 0.040, 0.010, [(0.004, 0.0), (0.0, 0.004), (0.0, 0.020), (0.004, 0.024)], n=3,
               m=T(0.085, 0.1205, -0.080))
    mic.box(0.040, 0.007, 0.006, m=T(0.090, 0.1325, -0.0585), bevel=0.0015)
    mgr = P.part(STEEL, node="Lid", col=[1.0, 1.0, 1.0], rust=0.5, sharp=50)
    mgr.lathe([(0.0125, 0.0), (0.0125, 0.0016), (0.0, 0.0016)], segs=14, m=T(0.062, 0.1205, -0.080) @ R('X', 180))
    for cx_ in (0.060, 0.112):
        mgr.box(0.008, 0.0025, 0.046, m=T(cx_, 0.1190, -0.080), bevel=0.0006)
        for sz in (-1, 1):
            mgr.box(0.008, 0.028, 0.0025, m=T(cx_, 0.1325, -0.080 + sz * 0.0225), bevel=0.0006)
    lid.xf(LJ)
    ltrim.xf(LJ)
    mic.xf(LJ)
    mgr.xf(LJ)
    plate(P, "w1c_card_deck", 0.200, 0.120, frame((-0.060, 0.146, 0.012), (0, -1, 0), up=FZ), kind="paper", node="Lid",
          pose=LJ, rivets=False, uvscale=2.2, r=0.002)
    stay = P.part(STEEL, node="Lid", col=[1.05, 1.05, 1.05], rust=0.6, sharp=50)
    for sx in (-1, 1):
        stay.tube([V(sx * 0.1735, 0.098, -0.060), LJ @ V(sx * 0.1735, 0.128, -0.040)], 0.0022, segs=5)
    plug = P.part(PLASTIC, node="Lid", col=[0.030, 0.030, 0.031], rough=0.46, sharp=45)
    plug.lathe([(0.0046, 0.0030), (0.0046, 0.0200), (0.0030, 0.0240), (0.0, 0.0240)], segs=8, m=T(0.118, DY, 0.100))
    mic_end = LJ @ V(0.128, 0.1325, -0.080)
    cord = P.part(RUBBER, node="Lid", col=[0.34, 0.34, 0.34], sharp=40)
    coil(cord, [V(0.118, DY + 0.024, 0.100), V(0.124, DY + 0.050, 0.094), V(0.156, 0.150, 0.058), V(0.171, 0.168, -0.040),
                V(0.168, 0.176, -0.118), mic_end + V(0.020, 0.004, 0.022), mic_end], 0.0042, 0.0015, turns=30)

    def hook(tx, a):
        tx.gnd[:] = 0.0
        n1 = tx.fbm(9.0, 3, 7301)
        tx.F["rust"] = ((n1 - 0.5) * 0.25 - 0.12).astype(np.float32)
        tx.F["dirt"] = (ss(0.5, 0.85, n1) * 0.25).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        brighten(tx, alb, rough, metal, bright, [0.66, 0.67, 0.68], 0.30, 0.72)
        stencil(tx, alb, rough, metal, "w1c_st_cid", frame((0.0, 0.049, Dp / 2), FZ), 0.150, 0.058, [0.80, 0.74, 0.42],
                parts=[case.index], wear=0.5, seed=7310, depth=0.006)
        for idx, cx, cz in tapes + [(tape.index, None, None)]:
            m = tx.part == idx
            if m.any() and cx is not None:                  # wound tape: fine concentric lays on the pack
                rr = np.hypot(tx.P[m][:, 0] - cx, tx.P[m][:, 2] - cz)
                q = np.stack([rr * 2600.0, np.zeros_like(rr), np.zeros_like(rr)], 1)
                lay = K.vnoise(q, 7320)
                alb[m] = alb[m] * (0.72 + 0.56 * lay[:, None])
                rough[m] = np.clip(0.30 + 0.25 * lay, 0.2, 0.7)
        m = tx.part == deck.index                           # wrinkle enamel on the deck plate
        if m.any():
            wr = K.fbm(tx.P[m] * 1500.0, 2, 7330)
            hgt[m] += (wr - 0.5) * 0.00010
            rough[m] = np.clip(rough[m] + (wr - 0.5) * 0.18, 0.2, 0.95)
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


# =====================================================================================================================
# 5. Armoury small-arms rack
# =====================================================================================================================
def build_gun_rack():
    W, D, H = RACK["w"], RACK["d"], RACK["h"]
    SX, RY, RZ, NW = RACK["slots"], RACK["rest_y"], RACK["rest_z"], RACK["notch_w"] / 2
    TY = RACK["butt_y"] - 0.013
    Z1 = 0.262                                            # front edge of the barrel rest
    P = K.Prop("prop_campaign_gun_rack", ["rack"], edge_r=0.006, ao_dist=0.35, cav_dist=0.025, voxel=0.010,
               streak_len=0.25, dust=0.40, seed=83, normal_strength=3.0, max_mb=2.4, detail=1.3)
    OD = [0.150, 0.165, 0.110]
    FZ, UP = (0, 0, 1), (0, 1, 0)
    bolts = P.part(STEEL, rust=1.5, sharp=50)

    # ---- end frames: plate cheeks on angle uprights, foot pads lagged to the floor
    fr = P.part(PAINT, col=OD, wear=1.9, rust=1.5, gloss=0.34, sharp=40)
    cheek = [(0.0, 0.0), (-D, 0.0), (-D, 0.36), (-0.30, 0.42), (-0.17, H), (0.0, H)]
    for sx in (-1, 1):
        fr.extrude(cheek, 0.008, m=T(sx * (W / 2 - 0.004), 0, 0) @ R('Y', 90), bevel=0.002)
        fr.box(0.040, H, 0.040, m=T(sx * (W / 2 - 0.028), H / 2, 0.020), bevel=0.003)
        fr.box(0.040, 0.42, 0.040, m=T(sx * (W / 2 - 0.028), 0.21, D - 0.020), bevel=0.003)
        for fz in (0.060, D - 0.060):
            fr.box(0.110, 0.008, 0.110, m=T(sx * (W / 2 - 0.075), 0.004, fz), bevel=0.002)
            nut(bolts, (sx * (W / 2 - 0.100), 0.008, fz), UP, r=0.011, h=0.009, spin=sx + fz)
        nut(bolts, (sx * (W / 2 - 0.028), H - 0.10, 0.040), FZ, r=0.010, h=0.008, spin=sx * 0.6)
        nut(bolts, (sx * (W / 2 - 0.028), 0.55, 0.040), FZ, r=0.010, h=0.008, spin=sx * 0.2)
    fr.box(W, 0.010, 0.19, m=T(0, H - 0.005, 0.095), bevel=0.003)
    fr.box(0.040, TY - 0.03, 0.040, m=T(0, (TY - 0.03) / 2, D - 0.020), bevel=0.003)

    # ---- sheet back with three rails
    back = P.part(PAINT, col=OD, wear=1.6, rust=1.5, gloss=0.34, sharp=40)
    back.box(W - 0.016, 1.07, 0.004, m=T(0, 0.752, 0.012))
    rail = P.part(PAINT, col=OD, wear=1.8, rust=1.4, gloss=0.34, sharp=40)
    for ry in (0.235, 0.62, H - 0.036):
        rail.box(W - 0.016, 0.045, 0.028, m=T(0, ry, 0.028), bevel=0.003)

    # ---- barrel rest: one plate, six notches open to the front, a gusset between slots, rubber in every notch
    poly = [(-W / 2 + 0.008, 0.026), (W / 2 - 0.008, 0.026), (W / 2 - 0.008, Z1)]
    for x in reversed(SX):
        poly += [(x + NW + 0.012, Z1), (x + NW, Z1 - 0.014)]
        poly += [(x + NW * math.cos(math.radians(a)), RZ - NW * math.sin(math.radians(a))) for a in range(0, 181, 30)]
        poly += [(x - NW, Z1 - 0.014), (x - NW - 0.012, Z1)]
    poly += [(-W / 2 + 0.008, Z1)]
    rest = P.part(PAINT, col=OD, wear=2.2, rust=1.3, gloss=0.34, sharp=40)
    rest.extrude(poly, 0.010, m=T(0, RY, 0) @ R('X', 90), bevel=0.0015)
    for gx in (-0.62, -0.40, -0.20, 0.0, 0.20, 0.40, 0.62):
        rest.extrude([(-0.014, 0.0), (-0.014, -0.13), (-0.215, 0.0)], 0.006, m=T(gx, RY - 0.005, 0) @ R('Y', 90))
    rub = P.part(RUBBER, col=[0.40, 0.40, 0.40], sharp=45)
    for x in SX:
        path = [V(x + NW, RY, Z1 - 0.004)]
        path += [V(x + NW * math.cos(math.radians(a)), RY, RZ - NW * math.sin(math.radians(a))) for a in range(0, 181, 30)]
        path += [V(x - NW, RY, Z1 - 0.004)]
        band(rub, path, 0.028, 0.005, up=UP)

    # ---- butt tray: pan on two rails, a divider between slots, ribbed rubber mat
    tray = P.part(PAINT, col=OD, wear=2.1, rust=1.6, gloss=0.34, sharp=40)
    tray.box(W - 0.016, 0.006, 0.345, m=T(0, TY - 0.003, 0.272))
    for tz in (0.103, 0.443):
        tray.box(W - 0.016, 0.062, 0.006, m=T(0, TY + 0.025, tz), bevel=0.0015)
        tray.box(W - 0.016, 0.036, 0.030, m=T(0, TY - 0.024, tz - 0.012 if tz > 0.3 else tz + 0.012), bevel=0.003)
    for dx in (-0.40, -0.20, 0.0, 0.20, 0.40):
        tray.box(0.005, 0.046, 0.334, m=T(dx, TY + 0.023, 0.273), bevel=0.001)
    mat = P.part(RUBBER, col=[0.36, 0.36, 0.36], sharp=45)
    mat.box(W - 0.026, 0.012, 0.328, m=T(0, TY + 0.007, 0.273), bevel=0.002)

    # ---- locking bar (node "LockBar"): flips up on four knuckles; hasp tab, staple and padlock at the right end
    hinge = V(0.0, RY + 0.013, Z1 + 0.006)
    P.node("LockBar", T(*hinge))
    bar = P.part(STEEL, node="LockBar", col=[0.78, 0.78, 0.80], rust=1.15, sharp=45)
    bar.box(W - 0.070, 0.052, 0.007, m=T(0.0, hinge.y - 0.032, hinge.z), bevel=0.002)
    bar.box(0.060, 0.034, 0.007, m=T(0.612, hinge.y - 0.018, hinge.z), bevel=0.002)
    for kx in (-0.60, -0.20, 0.20, 0.585):
        bar.lathe([(0.0, -0.030), (0.0085, -0.030), (0.0085, 0.030), (0.0, 0.030)], segs=8, m=orient((kx, hinge.y, hinge.z), (1, 0, 0)))
        rest.box(0.070, 0.004, 0.030, m=T(kx, RY + 0.007, Z1 - 0.016), bevel=0.001)
        for dx in (-0.022, 0.022):
            bolts.rivet((kx + dx, RY + 0.009, Z1 - 0.018), UP, r=0.0045, segs=6, sink=0.0005)
    stp = P.part(STEEL, col=[0.85, 0.85, 0.85], rust=1.2, sharp=50)
    stp.tube([V(0.628, RY + 0.0075, Z1 - 0.018), V(0.628, RY + 0.0075, Z1 + 0.036), V(0.628, RY - 0.0075, Z1 + 0.036),
              V(0.628, RY - 0.0075, Z1 - 0.018)], 0.0032, segs=6)
    pz = Z1 + 0.024
    P.node("Padlock", T(0.628, RY, pz))
    lock = P.part(BRASS, node="Padlock", col=[0.95, 0.88, 0.72], sharp=45)
    lock.box(0.044, 0.036, 0.018, m=T(0.628, RY - 0.056, pz), bevel=0.004, segs=2)
    shk = P.part(STEEL, node="Padlock", col=[1.1, 1.1, 1.1], rust=0.6, sharp=50)
    shk.tube([V(0.615, RY - 0.040, pz)] + [V(0.628 - 0.013 * math.cos(math.radians(a)), RY - 0.012 + 0.012 * math.sin(math.radians(a)), pz)
                                         for a in range(0, 181, 30)] + [V(0.641, RY - 0.040, pz)], 0.0035, segs=6)
    shk.lathe([(0.0045, 0.0), (0.0045, 0.0012), (0.0, 0.0012)], segs=8, m=orient((0.628, RY - 0.062, pz + 0.009), FZ))

    # ---- enamel slot numbers and the arms-room card
    for i, x in enumerate(SX):
        plate(P, "num_%d" % (i + 1), 0.060, 0.045, frame((x, 1.130, 0.0142), FZ), rivets=False, uvscale=1.8, r=0.020)
    plate(P, "w1c_card_rack", 0.105, 0.150, frame((-0.595, 0.800, 0.0142), FZ), kind="paper", rivets=False, uvscale=2.2,
          r=0.002)

    def hook(tx, a):
        Pp = tx.P
        n1 = tx.fbm(3.0, 3, 8301)
        tx.F["rust"] = (ss(0.30, 0.02, Pp[:, 1]) * 0.30 + (n1 - 0.5) * 0.30).astype(np.float32)
        tx.F["dirt"] = (ss(0.40, 0.02, Pp[:, 1]) * 0.5 + ss(0.5, 0.85, n1) * 0.2).astype(np.float32)
        dx = np.min(np.abs(Pp[:, 0:1] - np.array(SX)[None, :]), axis=1)
        rubbed = ss(0.060, 0.020, dx) * (ss(0.09, 0.02, np.abs(Pp[:, 1] - RY)) + ss(0.10, 0.03, np.abs(Pp[:, 1] - TY - 0.03)))
        tx.F["chip"] = (rubbed * 0.22 * (0.5 + n1)).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        Pp = tx.P
        stencil(tx, alb, rough, metal, "w1c_st_rack", frame((0.0, 1.208, 0.014), FZ), 0.66, 0.062, [0.80, 0.74, 0.42],
                parts=[back.index], wear=0.45, seed=8310, depth=0.006, floor=0.6)
        dx = np.min(np.abs(Pp[:, 0:1] - np.array(SX)[None, :]), axis=1)
        m = tx.part == back.index                           # muzzles and front sights have rubbed the sheet bright
        if m.any():
            n = K.fbm(Pp[m] * np.array([90.0, 5.0, 90.0]), 3, 8320)
            sc = ss(0.026, 0.006, dx[m] + (n - 0.5) * 0.02) * ss(0.86, 0.96, Pp[m][:, 1]) * ss(1.09, 1.02, Pp[m][:, 1])
            sc = sc * ss(0.35, 0.65, n)
            alb[m] = mix(alb[m], C(0.36, 0.36, 0.35), sc * 0.8)
            rough[m] = mix(rough[m], 0.40, sc * 0.8)
            metal[m] = np.maximum(metal[m], sc * 0.7)
        m = tx.part == mat.index                            # ribbed mat, pale where butt plates have polished it
        if m.any():
            rib = ss(0.25, 0.45, np.abs(((Pp[m][:, 2] / 0.011) % 1.0) - 0.5) * 2.0)
            top = ss(0.5, 0.9, tx.N[m][:, 1])
            hgt[m] += rib * top * 0.0014
            alb[m] = alb[m] * (0.80 + 0.28 * (rib * top)[:, None])
            wear_ = ss(0.070, 0.025, dx[m]) * ss(0.12, 0.04, np.abs(Pp[m][:, 2] - RACK["butt_z"])) * top
            alb[m] = mix(alb[m], C(0.30, 0.29, 0.27), wear_ * 0.55)
            rough[m] = mix(rough[m], 0.62, wear_ * 0.6)
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


# =====================================================================================================================
# 6. LZ marking kit: open case, bundled road flares, strobe beacon, radio handset
# =====================================================================================================================
def road_flare(P, M, L, node=None, r=0.0175, label="w1c_flare_label"):
    """One fusee: local +Y from the base to the striker cap, label centred on local +Z."""
    body = P.part(K.BOTTLE, node=node, col=[0.50, 0.050, 0.040], label=label, l0=L * 0.24, l1=L * 0.62, lr=r, fill=-1.0,
                  sharp=50, flare=1)
    body.lathe([(0.0, 0.0), (r * 0.80, 0.0), (r, 0.004), (r, L - 0.050), (r * 0.6, L - 0.050)], segs=10)
    body.xf(M)
    cap = P.part(PLASTIC, node=node, col=[0.62, 0.52, 0.20], rough=0.50, sharp=50)
    cap.lathe([(r * 1.10, L - 0.052), (r * 1.10, L - 0.006), (r * 0.92, L), (0.0, L)], segs=10)
    cap.xf(M)
    return body


def build_flare_crate():
    W, D, H = CRATE["w"], CRATE["d"], CRATE["h"]
    BED = 0.200
    P = K.Prop("prop_campaign_flare_crate", ["crate"], edge_r=0.005, ao_dist=0.22, cav_dist=0.018, voxel=0.008,
               streak_len=0.14, dust=0.40, seed=91, normal_strength=3.0, max_mb=2.4, detail=1.8, streak=0.6)
    OD = [0.185, 0.200, 0.125]
    FZ, UP = (0, 0, 1), (0, 1, 0)
    steel = P.part(STEEL, col=[1.0, 1.0, 1.0], rust=0.9, sharp=50)

    # ---- body: pressed ribs, rolled rim, inner wall down to the tray bed, skids
    body = P.part(PAINT, col=OD, wear=1.8, rust=1.1, gloss=0.38, sharp=38)
    body.rrloft(W, D, 0.030, [(0.008, 0.012), (0.0, 0.020), (0.0, 0.086), (-0.005, 0.091), (-0.005, 0.113), (0.0, 0.118),
                              (0.0, 0.216), (-0.005, 0.221), (-0.005, 0.243), (0.0, 0.248), (0.0, 0.328),
                              (-0.004, 0.331), (-0.004, H), (0.011, H), (0.011, BED)], n=3, caps=(True, False))
    for sx in (-0.28, 0.28):
        body.box(0.060, 0.014, D - 0.060, m=T(sx, 0.007, 0), bevel=0.003)
    bed = P.part(PAINT, col=[0.165, 0.180, 0.120], wear=1.3, rust=0.9, gloss=0.30, sharp=40)
    bed.box(W - 0.020, 0.010, D - 0.020, m=T(0, BED - 0.005, 0))
    for dx in (-0.205, 0.300):
        bed.box(0.008, 0.070, D - 0.024, m=T(dx, BED + 0.035, 0), bevel=0.0015)

    # ---- hardware: two draw latches hanging open, a bail handle on each end, pressure-relief plug
    for lx in (-0.26, 0.26):
        steel.box(0.036, 0.030, 0.004, m=T(lx, 0.292, D / 2 + 0.002), bevel=0.001)
        steel.box(0.028, 0.062, 0.003, m=T(lx, 0.255, D / 2 + 0.012) @ R('X', -16), bevel=0.001)
        steel.tube([V(lx - 0.012, 0.286, D / 2 + 0.005), V(lx - 0.012, 0.222, D / 2 + 0.024), V(lx + 0.012, 0.222, D / 2 + 0.024),
                    V(lx + 0.012, 0.286, D / 2 + 0.005)], 0.0022, segs=5)
        for dy in (-0.008, 0.008):
            steel.rivet((lx, 0.292 + dy, D / 2 + 0.004), FZ, r=0.0032, segs=5, sink=0.0004)
    for sx in (-1, 1):
        for hz in (-0.080, 0.080):
            steel.box(0.005, 0.030, 0.026, m=T(sx * (W / 2 + 0.0025), 0.190, hz), bevel=0.001)
        steel.tube([V(sx * (W / 2 + 0.006), 0.190, -0.080), V(sx * (W / 2 + 0.020), 0.138, -0.080),
                    V(sx * (W / 2 + 0.020), 0.138, 0.080), V(sx * (W / 2 + 0.006), 0.190, 0.080)], 0.0045, segs=6)
    steel.lathe([(0.016, 0.0), (0.016, 0.004), (0.010, 0.007), (0.010, 0.012), (0.0, 0.012)], segs=10,
                m=orient((0.395, 0.286, D / 2), FZ))

    # ---- beacon / radio module: strobe under a wire guard, handset on its cradle, switch, whip base
    MX, MZ, MT = -0.325, -0.090, 0.300
    mod = P.part(PAINT, col=[0.120, 0.135, 0.125], wear=1.6, rust=0.9, gloss=0.36, sharp=40)
    mod.rrloft(0.200, 0.200, 0.014, [(0.0, BED), (0.0, MT - 0.004), (0.004, MT)], n=3, m=T(MX, 0, MZ), caps=(False, True))
    sx_, sy_, sz_ = CRATE["strobe"]
    mod.lathe([(0.050, MT), (0.050, MT + 0.008), (0.042, MT + 0.014), (0.036, MT + 0.016)], segs=16, m=T(sx_, 0, sz_))
    P.node("StrobeLens", T(sx_, sy_, sz_))
    lens = P.part(LAMP, node="StrobeLens", col=[0.62, 0.070, 0.035], sharp=60, uvscale=1.5)
    prof = [(0.036, sy_)]
    for k in range(4):
        yy = sy_ + 0.004 + k * 0.011
        prof += [(0.0350 - k * 0.0022, yy), (0.0372 - k * 0.0024, yy + 0.0055)]
    lens.lathe(prof + [(0.024, sy_ + 0.056), (0.012, sy_ + 0.064), (0.0, sy_ + 0.066)], segs=14, m=T(sx_, 0, sz_))
    for k in range(4):
        a = k * PI / 2 + PI / 4
        steel.tube([V(sx_ + 0.046 * math.cos(a), MT + 0.006, sz_ + 0.046 * math.sin(a))] +
                   [V(sx_ + 0.046 * math.cos(a) * math.cos(math.radians(t)), MT + 0.050 + 0.040 * math.sin(math.radians(t)),
                      sz_ + 0.046 * math.sin(a) * math.cos(math.radians(t))) for t in (0, 30, 60, 90)], 0.0024, segs=5, caps=False)
    steel.ring((sx_, MT + 0.050, sz_), UP, 0.046, 0.0024, segs=16, tsegs=5)
    nut(steel, (MX + 0.070, MT, MZ - 0.060), UP, r=0.0075, h=0.004, spin=0.4)
    steel.lathe([(0.0026, 0.0), (0.0038, 0.016), (0.0032, 0.019), (0.0, 0.0195)], segs=8, m=T(MX + 0.070, MT + 0.003, MZ - 0.060) @ R('Z', 20))
    blk = P.part(PLASTIC, col=[0.030, 0.030, 0.031], rough=0.50, sharp=45)
    blk.lathe([(0.0, MT), (0.012, MT), (0.012, MT + 0.014), (0.0075, MT + 0.020), (0.0065, MT + 0.150), (0.0, MT + 0.152)],
              segs=10, m=T(MX - 0.075, 0, MZ - 0.070))
    # handset: two cups on an arched grip with its press bar, lying across the front of the module
    HZ_ = MZ + 0.058
    for hx in (MX - 0.078, MX + 0.078):
        blk.lathe([(0.0, MT + 0.003), (0.027, MT + 0.003), (0.030, MT + 0.008), (0.030, MT + 0.030), (0.022, MT + 0.040),
                   (0.0, MT + 0.040)], segs=14, m=T(hx, 0, HZ_))
        steel.box(0.030, 0.006, 0.070, m=T(hx, MT + 0.003, HZ_), bevel=0.0015)
    blk.tube([V(MX - 0.078, MT + 0.034, HZ_), V(MX - 0.050, MT + 0.052, HZ_), V(MX, MT + 0.058, HZ_),
              V(MX + 0.050, MT + 0.052, HZ_), V(MX + 0.078, MT + 0.034, HZ_)], 0.0135, segs=8,
             scales=[1.25, 1.0, 0.95, 1.0, 1.25])
    blk.box(0.052, 0.006, 0.012, m=T(MX, MT + 0.073, HZ_), bevel=0.002)
    blk.lathe([(0.0, 0.0), (0.0075, 0.0), (0.0075, 0.020), (0.0, 0.020)], segs=8, m=orient((MX + 0.090, MT - 0.040, MZ + 0.100), FZ))
    cord = P.part(RUBBER, col=[0.34, 0.34, 0.34], sharp=40)
    coil(cord, [V(MX + 0.106, MT + 0.020, HZ_), V(MX + 0.118, MT + 0.004, HZ_ + 0.030), V(MX + 0.100, BED + 0.012, 0.130),
                V(MX + 0.020, BED + 0.010, 0.185), V(MX - 0.060, BED + 0.010, 0.165), V(MX - 0.050, BED + 0.012, 0.085),
                V(MX + 0.060, BED + 0.020, 0.060), V(MX + 0.090, MT - 0.040, MZ + 0.122)], 0.0052, 0.0019, turns=34)

    # ---- flares: seven strapped in a bundle, one loose, one stood in the socket ready to strike (node "SignalFlare")
    r = 0.0175
    flares = []
    for i, (fz, fy, roll) in enumerate(((-0.054, 0, 12), (-0.018, 0, -30), (0.018, 0, 48), (0.054, 0, 4),
                                        (-0.036, 1, -14), (0.0, 1, 30), (0.036, 1, -52))):
        yy = BED + 0.004 + r + fy * r * 1.74
        M = T(-0.180 + 0.004 * ((i * 7) % 3), yy, fz - 0.060) @ R('Z', -90) @ R('Y', -90 + roll)
        flares.append(road_flare(P, M, 0.36))
    strap = P.part(FABRIC, col=[0.42, 0.36, 0.22], sharp=50)
    for bx in (-0.110, 0.110):
        loop = [V(bx, BED + 0.002, -0.060 - 0.074), V(bx, BED + 0.002, -0.060 + 0.074), V(bx, BED + 0.030, -0.060 + 0.076),
                V(bx, BED + 0.056, -0.060 + 0.056), V(bx, BED + 0.070, -0.060 + 0.020), V(bx, BED + 0.070, -0.060 - 0.020),
                V(bx, BED + 0.056, -0.060 - 0.056), V(bx, BED + 0.030, -0.060 - 0.076)]
        band(strap, loop, 0.022, 0.0016, up=(1, 0, 0), closed=True)
    flares.append(road_flare(P, T(-0.150, BED + r, 0.120) @ R('Y', -9) @ R('Z', -90) @ R('Y', -60), 0.36))
    tx_, ty_, tz_ = CRATE["flare_tip"]
    sock = P.part(STEEL, col=[0.85, 0.85, 0.85], rust=1.2, sharp=45)
    for ox, oz in ((0.0, 0.0), (0.048, 0.088)):
        sock.lathe([(0.030, BED), (0.030, BED + 0.004), (0.0225, BED + 0.008), (0.0225, BED + 0.105), (0.0195, BED + 0.105),
                    (0.0195, BED + 0.012)], segs=12, m=T(tx_ + ox, 0, tz_ + oz))
    P.node("SignalFlare", T(tx_, ty_, tz_))
    flares.append(road_flare(P, T(tx_, ty_ - 0.40, tz_) @ R('Y', 20), 0.40, node="SignalFlare"))
    tin = P.part(PAINT, col=[0.50, 0.43, 0.10], wear=1.9, rust=1.3, gloss=0.40, sharp=40)
    tin.rrloft(0.092, 0.150, 0.008, [(0.0, BED), (0.0, BED + 0.050), (-0.0015, BED + 0.052), (-0.0015, BED + 0.064),
                                     (0.004, BED + 0.066)], n=2, m=T(0.372, 0, -0.130) @ R('Y', 6), caps=(False, True))

    # ---- lid (node "Lid"): open on its rear hinge, gasket, contents card, two folding stays
    hinge = V(0.0, H + 0.004, -D / 2 - 0.004)
    LJ = hinge_node(P, "Lid", hinge, 'X', -CRATE["lid_open_deg"])
    lid = P.part(PAINT, node="Lid", col=OD, wear=1.8, rust=1.1, gloss=0.38, sharp=38)
    lid.rrloft(W, D, 0.030, [(0.010, 0.0), (0.0, 0.010), (0.0, 0.030), (-0.005, 0.035), (-0.005, 0.057), (0.0, 0.062),
                             (0.0, 0.080), (-0.004, 0.083), (-0.004, 0.088), (0.011, 0.088), (0.011, 0.010)], n=3,
               m=T(0, H + 0.092, 0) @ R('X', 180))
    gask = P.part(RUBBER, node="Lid", col=[0.34, 0.34, 0.34], sharp=45)
    gask.rrloft(W - 0.004, D - 0.004, 0.028, [(0.010, H + 0.0045), (0.010, H + 0.0015), (0.0, H + 0.0015), (0.0, H + 0.0045)],
                n=3, caps=(False, False))
    lid.xf(LJ)
    gask.xf(LJ)
    plate(P, "w1c_card_flare", 0.340, 0.230, frame((0.0, H + 0.082, 0.010), (0, -1, 0), up=FZ), kind="paper", node="Lid",
          pose=LJ, rivets=False, uvscale=1.8, r=0.003)
    stay = P.part(STEEL, node="Lid", col=[1.0, 1.0, 1.0], rust=0.8, sharp=50)
    for sx in (-1, 1):
        a, b = V(sx * 0.430, H - 0.012, -0.100), LJ @ V(sx * 0.430, H + 0.050, -0.060)
        stay.box(0.014, (b - a).length, 0.003, m=frame(tuple((a + b) / 2), (sx, 0, 0), up=tuple(b - a)), bevel=0.0008)
    hb = P.part(STEEL, col=[0.9, 0.9, 0.9], rust=1.1, sharp=45)
    for hx in (-0.28, 0.28):
        hb.lathe([(0.0, -0.045), (0.0075, -0.045), (0.0075, 0.045), (0.0, 0.045)], segs=8, m=orient((hx, hinge.y, hinge.z), (1, 0, 0)))
        hb.box(0.080, 0.034, 0.004, m=T(hx, H - 0.022, -D / 2 - 0.002), bevel=0.001)

    def hook(tx, a):
        tx.gnd[:] = ss(0.10, 0.0, tx.P[:, 1]).astype(np.float32) * 0.6
        n1 = tx.fbm(6.0, 3, 9101)
        tx.F["rust"] = ((n1 - 0.5) * 0.28 - 0.06).astype(np.float32)
        tx.F["dirt"] = (ss(0.5, 0.85, n1) * 0.25).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        stencil(tx, alb, rough, metal, "w1c_st_flare", frame((0.0, 0.168, D / 2), FZ), 0.400, 0.086, [0.82, 0.74, 0.30],
                parts=[body.index], wear=0.5, seed=9110, depth=0.010)
        m = np.isin(tx.part, [f.index for f in flares])     # waxed paper, not glass
        if m.any():
            n = K.fbm(tx.P[m] * 260.0, 2, 9120)
            rough[m] = np.clip(0.50 + 0.16 * n + 0.2 * tx.cav[m], 0.3, 0.95)
            alb[m] = alb[m] * (0.86 + 0.22 * n[:, None])
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


# =====================================================================================================================
# 2. Refuse destructor (incinerator): brick setting, cast-iron front, riveted firebox doors with sight grates, the
#    ember bed, ash-pit doors and ash chute, steam-jet manifold, riveted flue with its damper
# =====================================================================================================================
SQ_HEAD = [(0.026, 0.0), (0.026, 0.020), (0.0, 0.020)]


def face(part, p0, u, v):
    """Flat quad from p0 spanned by u then v; it faces u x v."""
    p0, u, v = Vector(p0), Vector(u), Vector(v)
    return quad(part, p0, p0 + u, p0 + u + v, p0 + v)


def globe_valve(body, wheel, stem, c, axis, out, r=0.024, wheel_r=0.055):
    """Small globe valve on a pipe running along `axis` at c; bonnet, stem and hand wheel point along `out`."""
    body.lathe([(r, -0.050), (r * 1.45, -0.040), (r * 1.95, -0.012), (r * 1.95, 0.012), (r * 1.45, 0.040), (r, 0.050)],
               segs=12, m=orient(tuple(c), axis))
    o = Vector(out).normalized()
    body.lathe([(0.0, 0.0), (r * 1.15, 0.0), (r * 1.15, 0.040), (r * 1.45, 0.046), (r * 1.45, 0.062), (r * 0.9, 0.066),
                (r * 0.9, 0.080), (0.0, 0.082)], segs=6, m=orient(tuple(c), tuple(o)))
    stem.lathe([(0.0055, 0.080), (0.0055, 0.118), (0.0, 0.120)], segs=6, m=orient(tuple(c), tuple(o)))
    handwheel(wheel, tuple(Vector(c) + o * 0.104), tuple(o), wheel_r, r=0.0065, spokes=4, hub_r=0.012, hub_h=0.012,
              dish=0.004, segs=18, tsegs=5)


def build_furnace():
    ZF, HT, BH = FUR["face_z"], FUR["brick_h"], FUR["body_h"]
    X0, X1, Y0, Y1 = FUR["mouth"]
    FX, FLZ = FUR["flue"]
    FR = FUR["flue_r"]
    HX, HZ = FUR["hinge_x"], FUR["hinge_z"]
    zb = FUR["back_z"]
    dz = ZF - zb
    AF, AM, AB, AE = range(4)                    # atlases: cast front + doors, frame + flue, brick, ember bed
    P = GlowProp("prop_campaign_furnace", ["front", "frame", "brick", "ember"], edge_r=0.010, ao_dist=0.7,
                 cav_dist=0.045, voxel=0.02, streak_len=0.45, dust=0.40, dust_col=(0.50, 0.48, 0.45), seed=101,
                 normal_strength=3.0, max_mb=4.2, glow=("ember",), uv_pack='CONCAVE', uv_margin=0.0028)
    FZ, UP, X_ = (0, 0, 1), (0, 1, 0), (1, 0, 0)
    RED, FBK = [1.75, 1.00, 0.72], [2.10, 1.62, 1.08]
    bolts = P.part(STEEL, atlas=AF, rust=1.6, sharp=50)
    fbolts = P.part(STEEL, atlas=AM, rust=1.6, sharp=50)
    sooty, plates, ashy = [], [], []             # baffles; door leaves (inner face sooted); surfaces carrying ash

    # ---- brick setting: front in four panels round the mouth, the two returns
    br = P.part(BRICK, atlas=AB, col=RED, sharp=30)
    face(br, (-2.5, 0, ZF), (2.5 + X0, 0, 0), (0, HT, 0))
    face(br, (X1, 0, ZF), (2.5 - X1, 0, 0), (0, HT, 0))
    face(br, (X0, 0, ZF), (X1 - X0, 0, 0), (0, Y0, 0))
    face(br, (X0, Y1, ZF), (X1 - X0, 0, 0), (0, HT - Y1, 0))
    sides = P.part(BRICK, atlas=AB, col=RED, sharp=30, uvscale=0.6)
    face(sides, (-2.5, 0, 0), (0, 0, ZF), (0, HT, 0))
    face(sides, (2.5, 0, 0), (0, HT, 0), (0, 0, ZF))
    # ---- firebrick lining of the hearth
    lin = P.part(BRICK, atlas=AB, col=FBK, sharp=30, uvscale=0.8, inward=True)
    face(lin, (X0, Y0, zb), (0, Y1 - Y0, 0), (0, 0, dz))
    face(lin, (X1, Y0, zb), (0, 0, dz), (0, Y1 - Y0, 0))
    back = P.part(BRICK, atlas=AB, col=FBK, sharp=30, uvscale=0.7, inward=True)
    face(back, (X0, Y0, zb), (X1 - X0, 0, 0), (0, Y1 - Y0, 0))
    roof = P.part(BRICK, atlas=AB, col=FBK, sharp=30, uvscale=0.5, inward=True)
    face(roof, (X0, Y1, zb), (X1 - X0, 0, 0), (0, 0, dz))

    # ---- the ember bed (node "EmberCore"): coal and clinker banked against the back wall, ash at the lip. Its edges
    #      run 12 mm into the side and back linings and its front edge tucks into the dead plate, so nothing shows.
    P.node("EmberCore", T(*FUR["ember"]))
    coal = P.part(COAL, atlas=AE, node="EmberCore", sharp=75)
    rng = random.Random(7)
    lumps = []
    for _ in range(330):
        lz = rng.uniform(zb + 0.015, ZF - 0.025)
        lr = rng.uniform(0.024, 0.064) * (1.0 - 0.40 * float(ss(0.40, 0.66, lz)))
        lumps.append((rng.uniform(X0 + 0.01, X1 - 0.01), lz, min(lr, ZF + 0.004 - lz), rng.uniform(0.45, 0.85)))
    lumphash = np.array([rng.random() for _ in lumps], np.float32)

    def base(x, z):
        b = Y0 + 0.004 + 0.135 * float(ss(0.62, 0.08, z)) + 0.020 * math.sin(x * 2.9 + 0.7) * float(ss(0.62, 0.30, z))
        return b - 0.010 * float(ss(ZF + 0.015, ZF + 0.040, z))

    def bed(u, v):
        x = X0 - 0.012 + u * (X1 - X0 + 0.024)
        z = zb - 0.012 + v * (ZF + 0.040 - zb + 0.012)
        h = base(x, z)
        for lx, lz, lr, k in lumps:
            d2 = (x - lx) ** 2 + (z - lz) ** 2
            if d2 < lr * lr:
                h = max(h, base(lx, lz) + k * math.sqrt(lr * lr - d2) - lr * 0.22)
        return (x, h, z)
    coal.grid(124, 40, bed)

    # ---- cast-iron front: lettered lintel, jambs carrying the door gudgeons, dead plate, square-headed bolts
    cast = P.part(IRON, atlas=AF, col=[0.95, 0.95, 0.95], rust=1.15, sharp=40)
    cast.box(2.60, 0.20, 0.07, m=T(0, Y1 + 0.10, ZF + 0.035), bevel=0.012, segs=2)
    jamb = P.part(IRON, atlas=AF, col=[0.95, 0.95, 0.95], rust=1.15, sharp=40)
    pins = P.part(STEEL, atlas=AF, col=[0.80, 0.80, 0.80], rust=1.3, sharp=45)
    for sx in (-1, 1):
        jamb.box(0.20, Y1 - 0.52, 0.06, m=T(sx * (X1 + 0.10), (Y1 + 0.52) / 2, ZF + 0.030), bevel=0.010)
        for by in (0.70, 1.215, 1.73):
            bolts.lathe(SQ_HEAD, segs=4, m=orient((sx * (X1 + 0.150), by, ZF + 0.060), FZ, by))
        for by in (Y1 + 0.045, Y1 + 0.155):
            bolts.lathe(SQ_HEAD, segs=4, m=orient((sx * 1.225, by, ZF + 0.070), FZ, by * 3))
        for hy in FUR["hinges"]:
            for dy in (-0.056, 0.056):
                jamb.box(0.044, 0.036, HZ - ZF - 0.050, m=T(sx * (HX + 0.012), hy + dy, (ZF + 0.055 + HZ) / 2 - 0.0025),
                         bevel=0.004)
                jamb.lathe([(0.0, -0.018), (0.022, -0.018), (0.022, 0.018), (0.0, 0.018)], segs=10,
                           m=T(sx * HX, hy + dy, HZ))
            pins.lathe([(0.0, -0.084), (0.0085, -0.084), (0.0085, 0.0738), (0.0145, 0.0742), (0.0145, 0.083),
                        (0.0, 0.087)], segs=8, m=T(sx * HX, hy, HZ))
    jamb.box(2.60, 0.08, 0.22, m=T(0, Y0 - 0.04, ZF), bevel=0.012)

    # ---- buckstays with their tie-rod ends, a top tie bar, corner angles
    stay = P.part(IRON, atlas=AM, col=[0.80, 0.80, 0.80], rust=1.5, sharp=40)
    B, Dd, tf, tw = 0.065, 0.035, 0.012, 0.014
    isec = [(-B, -Dd), (B, -Dd), (B, -Dd + tf), (tw / 2, -Dd + tf), (tw / 2, Dd - tf), (B, Dd - tf), (B, Dd), (-B, Dd),
            (-B, Dd - tf), (-tw / 2, Dd - tf), (-tw / 2, -Dd + tf), (-B, -Dd + tf)]
    for bx in (-2.30, -1.42, 1.42, 2.30):
        stay.extrude(isec, 2.56, m=T(bx, 1.32, ZF + Dd) @ R('X', -90))
        for ty in (0.26, 2.44):
            stay.box(0.115, 0.115, 0.014, m=T(bx, ty, ZF + 2 * Dd + 0.007), bevel=0.003)
            stud(fbolts, (bx, ty, ZF + 2 * Dd + 0.014), FZ, r=0.030, h=0.026, spin=bx + ty)
    stay.box(4.92, 0.070, 0.014, m=T(0, 2.585, ZF + 2 * Dd + 0.007), bevel=0.003)
    for sx in (-1, 1):
        stay.box(0.085, 2.60, 0.012, m=T(sx * 2.4575, 1.30, ZF + 0.006), bevel=0.003)
        stay.box(0.012, 2.60, 0.085, m=T(sx * 2.506, 1.30, ZF - 0.0365), bevel=0.003)
        for ry in (0.30, 0.95, 1.60, 2.25):
            fbolts.rivet((sx * 2.4575, ry, ZF + 0.012), FZ, r=0.016, segs=5)

    # ---- ash-pit doors under the hearth: spinner draught, hinge lugs, latch
    ash = P.part(IRON, atlas=AF, col=[0.90, 0.90, 0.90], rust=1.3, sharp=40)
    for ax_ in (-0.55, 0.55):
        ash.box(0.70, 0.40, 0.016, m=T(ax_, 0.275, ZF + 0.008), bevel=0.004)
        ash.box(0.60, 0.30, 0.030, m=T(ax_, 0.275, ZF + 0.030), bevel=0.008, segs=2)
        ash.lathe([(0.0, 0.0), (0.085, 0.0), (0.085, 0.010), (0.070, 0.014), (0.030, 0.014), (0.026, 0.030),
                   (0.0, 0.032)], segs=16, m=orient((ax_, 0.275, ZF + 0.045), FZ))
        for k in range(6):
            a = k * PI / 3 + 0.3
            ash.box(0.036, 0.012, 0.005, m=T(ax_ + 0.050 * math.cos(a), 0.275 + 0.050 * math.sin(a), ZF + 0.060) @
                    R('Z', math.degrees(a)))
        for hy in (0.185, 0.365):
            ash.lathe([(0.0, -0.035), (0.014, -0.035), (0.014, 0.035), (0.0, 0.035)], segs=8,
                      m=T(ax_ - 0.318, hy, ZF + 0.040))
            ash.box(0.075, 0.030, 0.010, m=T(ax_ - 0.275, hy, ZF + 0.050), bevel=0.002)
        ash.box(0.030, 0.120, 0.020, m=T(ax_ + 0.268, 0.275, ZF + 0.058) @ R('Z', 12), bevel=0.005)

    # ---- ash chute between the ash-pit doors, its hanging flap, and the ash pan under the lip
    chs = P.part(STEEL, atlas=AF, col=[0.62, 0.62, 0.62], rust=1.7, sharp=40)
    hole = P.part(SOOT, atlas=AF, col=[0.020, 0.019, 0.018], sharp=60)
    ox_, oy0, oy1 = 0.13, 0.30, 0.46
    hole.box(2 * ox_, oy1 - oy0, 0.004, m=T(0, (oy0 + oy1) / 2, ZF + 0.002))
    for cx_, cy_, w_, h_ in ((0.0, oy1 + 0.02, 2 * ox_ + 0.08, 0.04), (0.0, oy0 - 0.02, 2 * ox_ + 0.08, 0.04),
                             (-(ox_ + 0.02), (oy0 + oy1) / 2, 0.04, oy1 - oy0), (ox_ + 0.02, (oy0 + oy1) / 2, 0.04, oy1 - oy0)):
        chs.box(w_, h_, 0.012, m=T(cx_, cy_, ZF + 0.006), bevel=0.002)
    run, lip = 0.30, 0.10
    drop = oy0 - lip
    ang = math.degrees(math.atan2(drop, run))
    trough = P.part(STEEL, atlas=AF, col=[0.62, 0.62, 0.62], rust=1.5, sharp=40)
    ashy.append(trough.index)
    trough.box(2 * ox_, 0.006, math.hypot(run, drop), m=T(0, (oy0 + lip) / 2 - 0.003, ZF + run / 2) @ R('X', ang),
               bevel=0.0015)
    for sx in (-1, 1):
        poly = [(-ZF, oy1), (-ZF, oy0 - 0.006), (-(ZF + run), lip - 0.006), (-(ZF + run), lip + 0.07)]
        chs.extrude(poly, 0.005, m=T(sx * (ox_ + 0.0025), 0, 0) @ R('Y', 90), bevel=0.0012)
    chs.box(2 * ox_ - 0.012, 0.15, 0.005, m=T(0, oy1, ZF + 0.016) @ R('X', -24) @ T(0, -0.075, 0), bevel=0.0015)
    chs.lathe([(0.0, -0.14), (0.007, -0.14), (0.007, 0.14), (0.0, 0.14)], segs=6, m=orient((0, oy1, ZF + 0.016), X_))
    pan = P.part(STEEL, atlas=AF, col=[0.55, 0.55, 0.55], rust=1.8, sharp=40)
    pz = ZF + 0.37
    pan.rrloft(0.42, 0.29, 0.022, [(0.0, 0.004), (0.0, 0.074), (-0.004, 0.078), (0.003, 0.080), (0.006, 0.074),
                                   (0.006, 0.010)], n=2, m=T(0, 0, pz), caps=(True, True))
    for sx in (-1, 1):
        pan.tube([V(sx * 0.212, 0.058, pz - 0.05), V(sx * 0.245, 0.058, pz - 0.05), V(sx * 0.245, 0.058, pz + 0.05),
                  V(sx * 0.212, 0.058, pz + 0.05)], 0.005, segs=5)
    ashp = P.part(SOOT, atlas=AF, col=[0.40, 0.38, 0.35], sharp=70)

    def heap(u, v):
        x, zz = (u - 0.5) * 0.396, (v - 0.5) * 0.266
        rr = math.hypot(x / 0.20, zz / 0.135)
        return (x, 0.016 + 0.052 * max(0.0, 1.0 - rr ** 1.7) + 0.003 * math.sin(x * 70.0) * math.sin(zz * 55.0), pz + zz)
    ashp.grid(18, 12, heap)

    # ---- firebox doors (nodes DoorL / DoorR): riveted cast-iron leaves with a barred sight grate, a draught slide
    #      and a drop handle, hung on strap hinges from the jamb gudgeons; a baffle plate shields the inside face.
    #      The left leaf is shut, the right one folded back against the setting.
    wx0, wx1, wy0, wy1 = FUR["grate"]
    DX0, DX1 = 0.006, X1 + 0.020
    DY0, DY1 = Y0 + 0.006, Y1 + 0.020
    DZ0, DZ1 = ZF + 0.072, ZF + 0.097
    zc = (DZ0 + DZ1) / 2

    def leaf(node, sgn, deg):
        AJ = hinge_node(P, node, (sgn * HX, 0.0, HZ), 'Y', deg)
        d = P.part(IRON, atlas=AF, node=node, col=[0.84, 0.84, 0.87], rust=1.25, sharp=40)
        rv = P.part(IRON, atlas=AF, node=node, col=[1.0, 1.0, 1.0], rust=1.0, sharp=70)
        st = P.part(STEEL, atlas=AF, node=node, col=[0.72, 0.72, 0.72], rust=1.5, sharp=45)
        bf = P.part(IRON, atlas=AF, node=node, col=[0.75, 0.75, 0.75], rust=0.8, sharp=40)
        sl = P.part(SOOT, atlas=AF, node=node, col=[0.020, 0.019, 0.018], sharp=60)
        plates.append(d.index)
        sooty.append(bf.index)

        def slab(part, ax0, ax1, y0, y1, z0, z1, bev=0.004):
            part.box(ax1 - ax0, y1 - y0, z1 - z0, m=T(sgn * (ax0 + ax1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), bevel=bev)

        slab(d, DX0, wx0, DY0, DY1, DZ0, DZ1)              # meeting stile
        slab(d, wx1, DX1, DY0, DY1, DZ0, DZ1)              # hinge stile
        slab(d, wx0, wx1, DY0, wy0, DZ0, DZ1)              # lower panel
        slab(d, wx0, wx1, wy1, DY1, DZ0, DZ1)              # top rail
        e, f = 0.040, 0.030
        for ax0, ax1, y0, y1 in ((DX0, DX1, DY1 - e, DY1), (DX0, DX1, DY0, DY0 + e), (DX0, DX0 + e, DY0 + e, DY1 - e),
                                 (DX1 - e, DX1, DY0 + e, DY1 - e)):
            slab(d, ax0, ax1, y0, y1, DZ1 - 0.002, DZ1 + 0.010, 0.003)          # border bead
        for ax0, ax1, y0, y1 in ((wx0 - f, wx1 + f, wy1, wy1 + f), (wx0 - f, wx1 + f, wy0 - f, wy0),
                                 (wx0 - f, wx0, wy0, wy1), (wx1, wx1 + f, wy0, wy1)):
            slab(d, ax0, ax1, y0, y1, DZ1 - 0.002, DZ1 + 0.012, 0.003)          # bead round the sight grate
        for k in range(8):                                                       # the grate
            d.lathe([(0.0115, wy0 - 0.010), (0.0115, wy1 + 0.010)], segs=8,
                    m=T(sgn * (wx0 + (wx1 - wx0) * (k + 0.5) / 8), 0, zc))
        slab(d, wx0 - 0.005, wx1 + 0.005, (wy0 + wy1) / 2 - 0.011, (wy0 + wy1) / 2 + 0.011, zc - 0.009, zc + 0.009, 0.002)

        def rivrow(ax0, ax1, y0, y1, z, n, skip=()):
            for i in range(n):
                t = i / max(n - 1, 1)
                y = y0 + (y1 - y0) * t
                if any(abs(y - s) < 0.045 for s in skip):
                    continue
                rv.rivet((sgn * (ax0 + (ax1 - ax0) * t), y, z), FZ, r=0.0085, segs=6, sink=0.002)
        hm = e / 2
        rivrow(DX0 + hm, DX1 - hm, DY1 - hm, DY1 - hm, DZ1 + 0.010, 11)
        rivrow(DX0 + hm, DX1 - hm, DY0 + hm, DY0 + hm, DZ1 + 0.010, 11)
        rivrow(DX0 + hm, DX0 + hm, DY0 + hm + 0.11, DY1 - hm - 0.11, DZ1 + 0.010, 10)
        rivrow(DX1 - hm, DX1 - hm, DY0 + hm + 0.11, DY1 - hm - 0.11, DZ1 + 0.010, 10, skip=FUR["hinges"])
        rivrow(wx0 - f / 2, wx1 + f / 2, wy1 + f / 2, wy1 + f / 2, DZ1 + 0.012, 7)
        rivrow(wx0 - f / 2, wx1 + f / 2, wy0 - f / 2, wy0 - f / 2, DZ1 + 0.012, 7)
        # strap hinges: the strap swallows the bead, its knuckle turns on the pin between the gudgeon eyes
        for hy in FUR["hinges"]:
            slab(st, HX - 0.44, HX, hy - 0.028, hy + 0.028, DZ1 - 0.002, DZ1 + 0.018, 0.003)
            st.lathe([(0.0, -0.034), (0.021, -0.034), (0.021, 0.034), (0.0, 0.034)], segs=10, m=T(sgn * HX, hy, HZ))
            for ax_ in (HX - 0.10, HX - 0.22, HX - 0.36):
                rv.rivet((sgn * ax_, hy, DZ1 + 0.018), FZ, r=0.0095, segs=6, sink=0.002)
        # draught slide on the lower panel: louvres over a dark slot plate between two guides, with its knob
        sx_c, sy_c = (wx0 + wx1) / 2, (DY0 + e + wy0 - f) / 2
        slab(sl, sx_c - 0.20, sx_c + 0.20, sy_c - 0.064, sy_c + 0.064, DZ1 - 0.002, DZ1 + 0.003, 0.0)
        for k in range(6):
            yy = sy_c - 0.055 + 0.022 * k
            slab(d, sx_c - 0.20, sx_c + 0.20, yy - 0.006, yy + 0.006, DZ1 - 0.002, DZ1 + 0.010, 0.002)
        for yy in (sy_c + 0.072, sy_c - 0.072):
            slab(d, sx_c - 0.215, sx_c + 0.215, yy - 0.008, yy + 0.008, DZ1 - 0.002, DZ1 + 0.014, 0.002)
        st.lathe([(0.011, 0.0), (0.011, 0.030), (0.016, 0.034), (0.016, 0.046), (0.0, 0.050)], segs=8,
                 m=orient((sgn * (sx_c + 0.17), sy_c, DZ1 + 0.010), FZ))
        # drop handle by the meeting edge
        hx_ = sgn * (DX0 + 0.090)
        st.lathe([(0.032, 0.0), (0.032, 0.012), (0.024, 0.020), (0.0, 0.022)], segs=12, m=orient((hx_, 1.00, DZ1), FZ))
        st.box(0.022, 0.150, 0.018, m=T(hx_, 1.00 - 0.072, DZ1 + 0.030) @ R('Z', sgn * 5), bevel=0.004)
        st.lathe([(0.0, -0.016), (0.016, -0.010), (0.016, 0.010), (0.0, 0.016)], segs=8,
                 m=orient((hx_ + sgn * 0.006, 1.00 - 0.150, DZ1 + 0.030), FZ))
        # baffle plate on spacer studs behind the lower panel (the face that takes the fire)
        slab(bf, wx0 - 0.08, wx1 + 0.05, DY0 + 0.05, wy0 - 0.04, DZ0 - 0.040, DZ0 - 0.028, 0.003)
        for ax_ in (wx0 - 0.04, wx1 + 0.01):
            for yy in (DY0 + 0.09, wy0 - 0.08):
                bf.lathe([(0.012, DZ0 - 0.030), (0.012, DZ0 + 0.001)], segs=6, m=orient((sgn * ax_, yy, 0.0), FZ))
        for p_ in (d, rv, st, bf, sl):
            p_.xf(AJ)
    leaf("DoorL", -1, 0.0)
    leaf("DoorR", 1, FUR["door_open_deg"])

    # ---- cast cap, sheet hood, riveted flue with its damper, the thimble plate where it meets the ceiling
    cap = P.part(IRON, atlas=AM, col=[0.85, 0.85, 0.85], rust=1.3, sharp=40, uvscale=0.6)
    cap.box(5.10, BH - HT, ZF + 0.06, m=T(0, (HT + BH) / 2, (ZF + 0.06) / 2), bevel=0.02)
    fl = P.part(STEEL, atlas=AM, col=[0.62, 0.62, 0.62], rust=1.6, sharp=35)

    def ring(t, y, n=24):
        pts = []
        for k in range(n):
            ca, sa = math.cos(2 * PI * k / n), math.sin(2 * PI * k / n)
            s = min(0.62 / max(abs(ca), 1e-6), 0.26 / max(abs(sa), 1e-6))
            pts.append(V(FX + ca * (s + (FR - s) * t), y, 0.33 + (FLZ - 0.33) * t + sa * (s + (FR - s) * t)))
        return pts
    y_h = BH
    loft(fl, [ring(0.0, y_h), ring(0.0, y_h + 0.04), ring(0.62, y_h + 0.20), ring(1.0, y_h + 0.32)])
    fl.lathe([(FR, y_h + 0.32), (FR, FUR["flue_top"])], segs=24, m=T(FX, 0, FLZ))
    for by in (y_h + 0.35, y_h + 0.66, FUR["flue_top"] - 0.08):
        fl.lathe([(FR, by - 0.030), (FR + 0.012, by - 0.026), (FR + 0.012, by + 0.026), (FR, by + 0.030)], segs=24,
                 m=T(FX, 0, FLZ))
        for k in range(14):
            a = 2 * PI * (k + 0.5) / 14
            fbolts.rivet((FX + (FR + 0.012) * math.cos(a), by, FLZ + (FR + 0.012) * math.sin(a)),
                         (math.cos(a), 0, math.sin(a)), r=0.012, segs=5)
    for k in range(5):
        a = math.radians(64)
        fbolts.rivet((FX + FR * math.cos(a), y_h + 0.42 + 0.045 * k, FLZ + FR * math.sin(a)), (math.cos(a), 0, math.sin(a)),
                     r=0.011, segs=5)
    fl.lathe([(FR, FUR["flue_top"] - 0.015), (0.50, FUR["flue_top"] - 0.015), (0.50, FUR["flue_top"])], segs=24,
             m=T(FX, 0, FLZ))
    dy_ = y_h + 0.52
    fl.lathe([(0.0, -FR - 0.05), (0.012, -FR - 0.05), (0.012, FR + 0.11), (0.0, FR + 0.11)], segs=6,
             m=orient((FX, dy_, FLZ), X_))
    fl.box(0.014, 0.30, 0.030, m=T(FX + FR + 0.085, dy_ - 0.060, FLZ + 0.055) @ R('X', -40), bevel=0.003)
    fl.lathe([(0.0, 0.0), (0.040, 0.0), (0.048, 0.012), (0.048, 0.060), (0.040, 0.072), (0.0, 0.072)], segs=10,
             m=T(FX + FR + 0.085, dy_ - 0.215, FLZ + 0.150))

    # ---- pyrometer with its capillary into the setting; a slice bar resting on two hooks in front of the buckstays
    gauge(P, (1.95, 2.13, ZF + 0.034), FZ, 0.090, "dial_thermo", atlas=AF, depth=0.034)
    cu = P.part(COPPER, atlas=AF, sharp=50)
    pipe(cu, [V(1.95, 2.045, ZF + 0.0068), V(1.95, 1.985, ZF + 0.0068), V(1.905, 1.950, ZF + 0.0068)], 0.0055, segs=6,
         bend=0.03, n=3)
    gl = P.part(BRASS, atlas=AF, col=[0.95, 0.88, 0.72], sharp=45)
    gl.lathe([(0.016, 0.0), (0.016, 0.010), (0.011, 0.016), (0.011, 0.024), (0.0, 0.025)], segs=6,
             m=orient((1.898, 1.946, ZF), FZ, 0.3))
    tool = P.part(STEEL, atlas=AM, col=[0.75, 0.75, 0.75], rust=1.4, sharp=45)
    for hx_ in (1.30, 2.16):
        tool.box(0.030, 0.090, 0.008, m=T(hx_, 2.33, ZF + 0.004), bevel=0.002)
        tool.box(0.022, 0.012, 0.115, m=T(hx_, 2.292, ZF + 0.0575), bevel=0.002)
        tool.box(0.022, 0.034, 0.010, m=T(hx_, 2.303, ZF + 0.112), bevel=0.002)
    tool.tube([V(1.16, 2.228, ZF + 0.100), V(1.16, 2.309, ZF + 0.100), V(2.27, 2.309, ZF + 0.100)], 0.011, segs=6)
    tool.ring((2.315, 2.309, ZF + 0.100), FZ, 0.045, 0.009, segs=14, tsegs=5)

    # ---- steam-jet manifold on the left: riser off the wall, header, two blower valves into the setting, gauge, tag
    MY, MZ, MR = 2.33, ZF + 0.16, 0.042
    mx0, mx1 = -2.12, -1.34
    sp = P.part(PAINT, atlas=AF, col=[0.085, 0.085, 0.080], wear=1.4, rust=1.7, gloss=0.30, sharp=40)
    sp.lathe([(MR, 0.0), (MR, mx1 - mx0)], segs=14, m=orient((mx0, MY, MZ), X_))
    for xe, dirn in ((mx0, -1), (mx1, 1)):
        sp.lathe([(MR + 0.008, -0.03), (MR + 0.008, 0.012), (MR * 0.7, 0.026), (0.0, 0.030)], segs=12,
                 m=orient((xe, MY, MZ), (dirn, 0, 0)))
    pipe(sp, [V(-2.04, MY, MZ), V(-2.04, 3.05, MZ), V(-2.04, 3.05, 0.0)], MR, segs=14, bend=0.10, n=6, caps=False)
    sp.lathe([(MR, -0.058), (MR + 0.012, -0.048), (MR + 0.012, 0.048), (MR, 0.058)], segs=14,
             m=orient((-2.04, MY, MZ), X_))
    sp.lathe([(MR + 0.012, 0.0), (MR + 0.012, 0.084), (MR, 0.094)], segs=14, m=orient((-2.04, MY, MZ), UP))
    disc(sp, (-2.04, 3.05, 0.0), FZ, MR, 0.095, 0.014, segs=16)
    bolt_ring(bolts, (-2.04, 3.05, 0.014), FZ, 0.074, 4, r=0.010, h=0.008, phase=0.785)
    brk = P.part(STEEL, atlas=AF, col=[0.70, 0.70, 0.70], rust=1.6, sharp=45)
    brk.box(0.080, 0.070, 0.008, m=T(-2.04, 2.70, ZF + 0.064), bevel=0.002)          # clip base on the cast cap
    for bx_ in (-2.068, -2.012):
        nut(bolts, (bx_, 2.70, ZF + 0.068), FZ, r=0.008, h=0.006, spin=bx_ * 7)
    brk.box(0.044, 0.006, 0.064, m=T(-2.04, 2.70, ZF + 0.098), bevel=0.0015)
    brk.ring((-2.04, 2.70, MZ), UP, MR + 0.004, 0.005, segs=14, tsegs=4)
    for vx in (-1.96, -1.62):
        pipe(sp, [V(vx, MY, MZ), V(vx, 2.12, MZ), V(vx, 2.12, ZF - 0.02)], 0.022, segs=10, bend=0.05, caps=False)
        sp.lathe([(MR, -0.044), (MR + 0.010, -0.036), (MR + 0.010, 0.036), (MR, 0.044)], segs=12,
                 m=orient((vx, MY, MZ), X_))
        globe_valve(sp, P.part(PAINT, atlas=AF, col=[0.50, 0.060, 0.045], wear=1.8, rust=1.2, gloss=0.42, sharp=50),
                    bolts, (vx, 2.232, MZ), UP, FZ, r=0.022, wheel_r=0.058)
        disc(sp, (vx, 2.12, ZF), FZ, 0.022, 0.062, 0.012, segs=12)
        bolt_ring(bolts, (vx, 2.12, ZF + 0.012), FZ, 0.046, 4, r=0.008, h=0.007, phase=0.4)
    coil(cu, [V(-1.80, MY + MR - 0.004, MZ), V(-1.80, 2.40, MZ), V(-1.80, 2.44, MZ + 0.005)], 0.016, 0.0045, turns=1.5,
         per_turn=10, sides=6)
    gauge(P, (-1.80, 2.50, MZ + 0.018), FZ, 0.066, "dial_steam", atlas=AF, depth=0.030)
    tagm = P.part(DECAL, atlas=AF, img="w1c_tag_jets", kind="brass", w=0.064, h=0.064, uvscale=2.4, sharp=60)
    tagm.lathe([(0.0, 0.0), (0.032, 0.0), (0.032, 0.0018), (0.0, 0.0018)], segs=18, m=R('X', 90))
    tc = V(-1.45, MY - MR - 0.052, MZ + 0.010)
    tagm.xf(T(*tc) @ R('Y', 14) @ R('X', -4))
    wire = P.part(STEEL, atlas=AF, col=[0.8, 0.8, 0.8], rust=1.3, sharp=60)
    rw = MR + 0.0016
    loop = [V(-1.446 + 0.006 * k / 16, MY - rw * math.cos(2 * PI * k / 16), MZ + rw * math.sin(2 * PI * k / 16))
            for k in range(17)]
    eye = tc + V(0.0, 0.025, 0.0)
    wire.tube([eye + V(-0.002, 0, 0)] + loop + [eye + V(0.003, 0, 0)], 0.0013, segs=4)

    def hook(tx, a):
        x, y, z = tx.P[:, 0], tx.P[:, 1], tx.P[:, 2]
        n1, n2 = tx.fbm(1.3, 3, 10101), tx.fbm(6.0, 3, 10102)
        inside = (np.abs(x) < X1 + 0.001) & (y > Y0 - 0.01) & (y < Y1 + 0.01) & (z < ZF - 0.002)
        rise = ss(Y1 - 0.30, Y1 + 0.12, y) * ss(HT + 0.25, Y1 + 0.15, y)
        spread = ss(1.25 + (y - Y1) * 0.45, 0.45, np.abs(x) + (n1 - 0.5) * 0.5)
        plume = rise * spread * (0.55 + 0.6 * n2) * (z > ZF - 0.01)
        soot_in = inside * np.clip(0.62 + 0.36 * ss(Y0 + 0.15, Y1 - 0.20, y) + (n2 - 0.5) * 0.55, 0, 1)
        L, LN = tx.local()
        fire_p = np.isin(tx.part, plates) & (LN[:, 2] < -0.3)          # inside face of the door leaves
        fire_b = np.isin(tx.part, sooty)                                # the baffles take the flame
        tx.F["soot"] = np.clip(plume * 0.9 + soot_in + fire_p * (0.42 + 0.30 * n2) + fire_b * (0.70 + 0.25 * n2),
                               0, 1).astype(np.float32)
        tx.F["rust"] = (ss(0.35, 0.0, y) * 0.30 + (n1 - 0.5) * 0.30).astype(np.float32)
        tx.F["dust"] = (ss(0.5, 0.9, tx.N[:, 1]) * ss(0.75, 0.40, y) * 0.55 +
                        np.isin(tx.part, ashy) * (0.75 + 0.3 * n2)).astype(np.float32)
        tx.F["dirt"] = (ss(0.5, 0.0, y) * 0.4).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        if a == AF:
            emboss(tx, alb, rough, hgt, "w1c_cast_incin", frame((0.0, Y1 + 0.10, ZF + 0.07), FZ), 2.10, 0.128,
                   height=0.006, parts=[cast.index], depth=0.02)
        if a != AE:
            return alb, rough, metal, hgt
        # the ember bed: grey-white ash on the cold lip and the lump tops, glowing seams between the lumps deep in the
        # bank, a few lumps burning through. The glow goes to the emission map; the albedo stays charred.
        m = tx.part == coal.index
        Pp = tx.P[m]
        x, z = Pp[:, 0], Pp[:, 2]
        top = np.zeros(len(x), np.float32)
        lid = np.full(len(x), -1, np.int32)
        for i, (lx, lz, lr, k) in enumerate(lumps):
            t = (1.0 - np.hypot(x - lx, z - lz) / lr).astype(np.float32)
            better = t > top
            top = np.where(better, t, top)
            lid = np.where(better, i, lid)
        n1, n2, n3 = K.fbm(Pp * 9.0, 3, 10120), K.fbm(Pp * 31.0, 3, 10121), K.fbm(Pp * 95.0, 2, 10122)
        n4 = K.fbm(Pp * 22.0, 3, 10123)
        c1 = np.abs(K.fbm(Pp * 48.0, 3, 10124) - 0.5)            # ridged noise: cracks between the small coal
        c2 = np.abs(K.fbm(Pp * 120.0, 2, 10125) - 0.5)
        depth = ss(ZF + 0.03, zb + 0.16, z)                      # 0 at the cold lip, 1 deep in the bank
        heat = np.clip(depth * (0.55 + 0.80 * n1) - 0.05, 0, 1)
        on_lump = ss(0.0, 0.12, top)                             # 0 on the broken coal between lumps, 1 on a lump
        seam = ss(0.0, 0.05, top) * (1.0 - ss(0.05, 0.20, top))  # the hot ring where a lump sits down in the bed
        cav = ss(0.08, 0.40, tx.cav[m])
        cracks = np.maximum(1.0 - ss(0.0, 0.035, c1), (1.0 - ss(0.0, 0.022, c2)) * 0.65)
        fine = (1.0 - on_lump) * (cracks * (0.55 + 0.45 * cav) + 0.08 * n3)
        burning = (lid >= 0) & (lumphash[np.maximum(lid, 0)] < 0.22)
        veins = (1.0 - ss(0.0, 0.035, np.abs(n4 - 0.5))) * ss(0.05, 0.35, top)   # cracks burning through a lump
        glow = np.clip((fine * 1.15 + seam * (0.55 + 0.45 * cav) * 1.1 + burning * veins * 1.25 +
                        cav * on_lump * 0.22) * heat, 0, 1)
        ashm = np.clip(ss(0.30, 0.85, 1.0 - depth + (n1 - 0.5) * 0.40) * (0.45 + 0.55 * ss(0.25, 0.90, top)) +
                       ss(0.66, 0.86, n2) * 0.35 * ss(0.30, 0.90, top), 0, 1)
        glow = glow * (1.0 - ashm * 0.90) * (0.80 + 0.40 * n3)
        a_ = mix(alb[m] * 0.42, C(0.46, 0.44, 0.41) * (0.75 + 0.40 * n3[:, None]), ashm * 0.85)
        alb[m] = mix(a_, C(0.045, 0.032, 0.026), ss(0.10, 0.50, glow) * 0.85)
        rough[m] = mix(rough[m], 0.97, ashm)
        hgt[m] = hgt[m] * 0.30
        g = glow
        # emissive ramp (sRGB): deep red in the dull seams, orange in the open cracks, yellow only at the hottest
        col = np.stack([ss(0.02, 0.35, g), ss(0.10, 0.75, g) * 0.50 + ss(0.75, 1.0, g) * 0.30,
                        ss(0.55, 1.0, g) * 0.22], 1)
        em = np.zeros_like(alb)
        em[m] = np.clip(col, 0, 1)
        P.glow_texels = em
        P.info["ember_glow_mean"] = round(float(g.mean()), 3)
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


# =====================================================================================================================
# 1. Hydro-electric turbine generator set: spiral-cased Francis turbine with its draft tube and penstock gate valve,
#    bearing pedestal, flywheel + coupling (node "Rotor"), finned alternator and exciter, on a steel skid
# =====================================================================================================================
def build_turbine():
    AY, XS, R0, RI = TURB["axis_y"], TURB["casing_x"], TURB["r0"], TURB["r_in"]
    XF, XC = TURB["fly_x"], TURB["coupling_x"]
    BX0, BX1 = TURB["bearing_x"]
    GX0, GX1 = TURB["gen_x"]
    GR = TURB["gen_r"]
    SX0, SX1, SZ, SH = TURB["skid"]
    ZI = -(R0 + 0.80 * RI)                       # penstock axis (x = XS, z = ZI)
    XM = (BX0 + BX1) / 2                         # bearing pedestal centre
    AC, AG, AR, AK = range(4)                    # atlases: turbine casing, generator, rotor, skid
    P = K.Prop("prop_campaign_turbine", ["casing", "gen", "rotor", "skid"], edge_r=0.010, ao_dist=0.8,
               cav_dist=0.045, voxel=0.02, streak_len=0.40, dust=0.42, dust_col=(0.52, 0.50, 0.46), seed=113,
               normal_strength=3.0, max_mb=4.2, uv_pack='CONCAVE', uv_margin=0.0028)
    X_, UP, FZ = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    GREEN, GEN, BLACK = [0.20, 0.30, 0.24], [0.17, 0.26, 0.215], [0.075, 0.075, 0.072]
    XAX = orient((0.0, AY, 0.0), X_)             # lathe frame on the shaft axis: profile h = world x
    LZ = T(XS, 0.0, ZI)                          # lathe frame on the penstock axis: profile h = world y

    def paint(atlas, col, node=None, **kw):
        for k_, v_ in (("wear", 1.0), ("rust", 1.0), ("gloss", 0.40), ("sharp", 40)):
            kw.setdefault(k_, v_)
        return P.part(PAINT, atlas=atlas, node=node, col=col, **kw)

    # hardware islands at reduced texel density: hundreds of nuts would otherwise starve the big castings
    cb = P.part(STEEL, atlas=AC, rust=1.5, sharp=50, uvscale=0.5)            # casing bolts
    gb = P.part(STEEL, atlas=AG, rust=1.4, sharp=50, uvscale=0.5)            # generator / pedestal bolts
    sb = P.part(STEEL, atlas=AK, rust=1.8, sharp=50, uvscale=0.5)            # skid bolts
    brs = P.part(BRASS, atlas=AC, col=[0.95, 0.88, 0.72], sharp=45, uvscale=0.7)

    # ---- spiral (scroll) case: section shrinks round the stay ring; vertical lead-in from the penstock
    cas = paint(AC, GREEN)

    def rr(th):
        return RI * math.sqrt(max(1.0 - 0.88 * th / (2 * PI), 0.05))

    def spiral(th, out=0.0):
        r = rr(th)
        Rc = R0 + 0.80 * r + out * r
        return V(XS, AY - Rc * math.sin(th), -Rc * math.cos(th)), r
    path, sc = [], []
    for y in (1.64, 1.52, 1.40, 1.30):
        path.append(V(XS, y, ZI))
        sc.append(RI)
    for k in range(26):
        p_, r_ = spiral(math.radians(14.0 * k))
        path.append(p_)
        sc.append(r_)
    cas.tube(path, 1.0, segs=28, scales=sc, up=X_)
    # cast parting rib round the outside of the scroll, bolted every other station
    rib = [V(XS, 1.60, ZI - RI), V(XS, 1.42, ZI - RI)] + [spiral(math.radians(14.0 * k), 1.0)[0] for k in range(26)]
    band(cas, rib, 0.055, 0.050, up=X_)
    for k in range(1, 26, 2):
        th = math.radians(14.0 * k)
        r_ = rr(th)
        Rc = R0 + 1.80 * r_ + 0.011
        p_ = V(XS, AY - Rc * math.sin(th), -Rc * math.cos(th))
        for s in (-1, 1):
            nut(cb, p_ + V(s * 0.0275, 0, 0), (s, 0, 0), r=0.010, h=0.008, spin=k * 0.7)
    # air cock on the upper front of the scroll
    th = math.radians(225.0)
    pc, r_ = spiral(th)
    u = V(0, -math.sin(th), -math.cos(th))
    base = pc + u * math.sqrt(r_ * r_ - 0.07 * 0.07) + V(0.07, 0, 0)
    cas.lathe([(0.026, -0.05), (0.026, 0.010), (0.017, 0.018), (0.017, 0.050), (0.0, 0.052)], segs=10, m=T(*base))
    brs.lathe([(0.0, 0.046), (0.014, 0.046), (0.016, 0.060), (0.016, 0.092), (0.010, 0.098), (0.0, 0.100)], segs=10,
              m=T(*base))
    brs.box(0.012, 0.010, 0.075, m=T(base.x, base.y + 0.080, base.z + 0.040), bevel=0.002)

    # ---- stay ring drum, head cover with its 20-bolt flange, stuffing box and gland
    hc = paint(AC, GREEN)
    hc.lathe([(0.30, XS - 0.10), (0.44, XS - 0.10), (0.44, XS + 0.085), (0.455, XS + 0.087), (0.455, XS + 0.115),
              (0.36, XS + 0.115), (0.35, XS + 0.120), (0.22, XS + 0.150), (0.17, XS + 0.158), (0.125, XS + 0.162),
              (0.125, XS + 0.250), (0.150, XS + 0.250), (0.150, XS + 0.285), (0.110, XS + 0.285), (0.110, XS + 0.300),
              (0.0855, XS + 0.300)], segs=48, m=XAX)
    bolt_ring(cb, (XS + 0.115, AY, 0), X_, 0.41, 20, r=0.013, h=0.011, phase=0.157, cheap=False)
    bolt_ring(cb, (XS + 0.285, AY, 0), X_, 0.132, 4, r=0.010, h=0.010, phase=0.785, studs=True)

    # ---- draft tube: discharge flange, cone, elbow down into the tailrace, floor ring, inspection door
    dt = paint(AC, GREEN)
    xa, xb, Rb = XS - 0.10, XS - TURB["draft_dx"], TURB["draft_rb"]
    xd = xb - Rb
    path, sc = [], []
    for k in range(3):
        t = k / 2.0
        path.append(V(xa + (xb - xa) * t, AY, 0.0))
        sc.append(0.30 + 0.02 * t)
    for k in range(1, 13):
        a = 0.5 * PI * k / 12
        path.append(V(xb - Rb * math.sin(a), AY - Rb + Rb * math.cos(a), 0.0))
        sc.append(0.32 + 0.04 * k / 12)
    for y, s_ in ((AY - Rb - 0.30, 0.375), (AY - Rb - 0.55, 0.390), (-0.02, 0.400)):
        path.append(V(xd, y, 0.0))
        sc.append(s_)
    dt.tube(path, 1.0, segs=30, scales=sc, up=FZ, caps=False)
    flange_pair(dt, cb, (xa, AY, 0), (-1, 0, 0), 0.30, 0.40, t=0.022, gap=0.004, n=16, bolt_r=0.012, segs=40)
    flange_pair(dt, cb, (xb + 0.024, AY, 0), (-1, 0, 0), 0.32, 0.42, t=0.020, gap=0.004, n=16, bolt_r=0.011, segs=40)
    flange_pair(dt, cb, (xd, AY - Rb + 0.022, 0), (0, -1, 0), 0.36, 0.46, t=0.020, gap=0.004, n=16, bolt_r=0.011,
                segs=40)
    disc(dt, (xd, 0.0, 0.0), UP, 0.40, 0.54, 0.028, segs=40)
    bolt_ring(cb, (xd, 0.028, 0.0), UP, 0.47, 12, r=0.014, h=0.012, studs=True)
    # curved inspection door on the tailrace side, bolted round, with a grab handle
    hatch = paint(AC, GREEN)
    rt, hy0 = 0.382, 0.30
    arc = [V(xd + rt * math.cos(math.radians(a)), hy0, rt * math.sin(math.radians(a))) for a in range(154, 207, 4)]
    hatch.sweep(arc, [(-0.10, -0.016), (0.10, -0.016), (0.10, 0.010), (-0.10, 0.010)], up=UP)
    for a, y in [(a, hy0 + s * 0.083) for a in (160, 170, 180, 190, 200) for s in (-1, 1)] + [(157, hy0), (203, hy0)]:
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        nut(cb, (xd + (rt + 0.016) * ca, y, (rt + 0.016) * sa), (ca, 0, sa), r=0.011, h=0.009, spin=a * 0.1)
    hd = [V(xd + (rt + 0.016 + o) * math.cos(math.radians(a)), hy0, (rt + 0.016 + o) * math.sin(math.radians(a)))
          for a, o in ((172, -0.002), (173, 0.035), (187, 0.035), (188, -0.002))]
    pipe(cb, hd, 0.008, segs=6, bend=0.012, n=3)
    # vacuum gauge on the elbow
    a45 = 0.25 * PI
    ge = V(xb - Rb * math.sin(a45), AY - Rb + Rb * math.cos(a45), 0.0)
    pipe(brs, [ge + V(0, 0, 0.30), ge + V(0, 0, 0.405)], 0.010, segs=8)
    nut(brs, ge + V(0, 0, 0.338), FZ, r=0.017, h=0.014)
    gauge(P, tuple(ge + V(0, 0, 0.434)), FZ, 0.066, "w1c_dial_vacuum", atlas=AC, depth=0.029)

    # ---- penstock stack: reducer, flanges, wedge gate valve (bonnet + yoke + red hand wheel), top flange, gauge
    inl = paint(AC, GREEN)
    inl.lathe([(RI, 1.64), (0.195, 1.66), (0.158, 1.755), (0.150, 1.78)], segs=28, m=LZ)
    flange_pair(inl, cb, (XS, 1.78, ZI), UP, 0.150, 0.250, t=0.022, gap=0.004, n=8, bolt_r=0.013, segs=32)
    inl.lathe([(0.150, 1.828), (0.150, 1.930)], segs=28, m=LZ)
    flange_pair(inl, cb, (XS, 1.928, ZI), UP, 0.150, 0.250, t=0.022, gap=0.004, n=8, bolt_r=0.013, segs=32)
    inl.lathe([(0.170, 1.976), (0.188, 1.995), (0.205, 2.050), (0.205, 2.130), (0.188, 2.185), (0.170, 2.204)],
              segs=28, m=LZ)
    flange_pair(inl, cb, (XS, 2.204, ZI), UP, 0.150, 0.250, t=0.022, gap=0.004, n=8, bolt_r=0.013, segs=32)
    inl.lathe([(0.150, 2.250), (0.150, 2.420)], segs=28, m=LZ)
    disc(inl, (XS, 2.420, ZI), UP, 0.150, 0.262, 0.050, segs=32)
    bolt_ring(cb, (XS, 2.470, ZI), UP, 0.215, 8, r=0.013, h=0.012, phase=0.39, studs=True)
    bore = P.part(SOOT, atlas=AC, col=[0.025, 0.024, 0.022], sharp=60)
    bore.lathe([(0.150, 2.470), (0.150, 2.461), (0.0, 2.461)], segs=28, m=LZ)
    zb_ = ZI + 0.214                              # bonnet flange face
    BM = orient((XS, 2.09, zb_), FZ)
    disc(inl, (XS, 2.09, ZI + 0.192), FZ, 0.0, 0.098, 0.022, segs=24)
    bolt_ring(cb, (XS, 2.09, zb_), FZ, 0.078, 6, r=0.010, h=0.009, phase=0.5)
    inl.lathe([(0.072, 0.0), (0.072, 0.080), (0.058, 0.100), (0.058, 0.150), (0.040, 0.160), (0.0165, 0.165)],
              segs=16, m=BM)
    for s in (-1, 1):
        inl.box(0.024, 0.016, 0.170, m=T(XS, 2.09 + s * 0.046, zb_ + 0.185), bevel=0.004)
    inl.box(0.050, 0.124, 0.024, m=T(XS, 2.09, zb_ + 0.266), bevel=0.005)
    stem = P.part(STEEL, atlas=AC, col=[1.0, 1.0, 1.0], rust=0.8, sharp=50)
    stem.lathe([(0.016, 0.10), (0.016, 0.352), (0.010, 0.360), (0.0, 0.362)], segs=10, m=BM)
    stem.lathe([(0.024, 0.274), (0.024, 0.287), (0.016, 0.290)], segs=10, m=BM)          # yoke bushing
    handwheel(P.part(PAINT, atlas=AC, col=[0.52, 0.060, 0.045], wear=1.6, rust=1.2, gloss=0.42, sharp=50),
              (XS, 2.09, ZI + 0.50), FZ, 0.17, r=0.014, spokes=5, hub_r=0.036, hub_h=0.030, dish=0.018, segs=36, tsegs=7)
    gz = ZI + 0.150
    nut(brs, (XS, 2.33, gz - 0.002), FZ, r=0.018, h=0.016)
    pipe(brs, [V(XS, 2.33, gz - 0.02), V(XS, 2.33, gz + 0.120)], 0.011, segs=8)
    nut(brs, (XS, 2.33, gz + 0.060), FZ, r=0.016, h=0.014, spin=0.4)
    gauge(P, (XS, 2.33, gz + 0.150), FZ, 0.070, "dial_steam", atlas=AC, depth=0.030)

    # ---- cast support under the scroll, standing on the casing cross member
    cs = paint(AC, GREEN)
    cs.box(0.16, 0.22, 0.24, m=T(XS, SH + 0.11, 0), bevel=0.012)
    cs.box(0.26, 0.022, 0.36, m=T(XS, SH + 0.011, 0), bevel=0.004)
    for sx_ in (-1, 1):
        for sz_ in (-1, 1):
            stud(sb, (XS + sx_ * 0.105, SH + 0.022, sz_ * 0.15), UP, r=0.013, h=0.012, spin=sx_ + sz_)

    # ---- bearing pedestal: tapered cast stand, split housing with oil cup and sight glass
    ped = paint(AG, GREEN)
    ped.extrude([(-0.30, SH + 0.025), (0.30, SH + 0.025), (0.17, AY - 0.12), (-0.17, AY - 0.12)], BX1 - BX0,
                m=T(XM, 0, 0) @ R('Y', 90), bevel=0.010)
    ped.box(0.32, 0.025, 0.72, m=T(XM, SH + 0.0125, 0), bevel=0.004)
    ped.lathe([(0.0855, BX0), (0.125, BX0), (0.160, BX0 + 0.030), (0.160, BX1 - 0.030), (0.125, BX1), (0.0855, BX1)],
              segs=28, m=XAX)
    for s in (-1, 1):
        ped.box(BX1 - BX0 - 0.02, 0.040, 0.10, m=T(XM, AY, s * 0.19), bevel=0.005)
        for dx_ in (-0.06, 0.06):
            stud(gb, (XM + dx_, AY + 0.020, s * 0.205), UP, r=0.012, h=0.011, spin=dx_ * 9 + s)
            nut(gb, (XM + dx_, AY - 0.020, s * 0.205), (0, -1, 0), r=0.012, h=0.010, spin=dx_ * 5)
        for dx_ in (-0.12, 0.12):
            stud(sb, (XM + dx_, SH + 0.025, s * 0.31), UP, r=0.016, h=0.014, spin=dx_ * 7 + s)
    pbr = P.part(BRASS, atlas=AG, col=[0.95, 0.88, 0.72], sharp=45)
    pbr.lathe([(0.0, 0.0), (0.024, 0.0), (0.024, 0.016), (0.030, 0.020), (0.030, 0.060), (0.034, 0.064),
               (0.034, 0.078), (0.012, 0.082), (0.012, 0.094), (0.0, 0.096)], segs=14, m=T(XM, AY + 0.155, 0))
    sgz = math.sqrt(0.16 ** 2 - 0.05 ** 2)
    pbr.lathe([(0.0, -0.010), (0.030, -0.010), (0.030, 0.008), (0.022, 0.012)], segs=16,
              m=orient((XM, AY - 0.05, sgz), FZ))
    lens = P.part(LAMP, atlas=AG, col=[0.50, 0.30, 0.06], sharp=60)
    lens.lathe([(0.022, 0.010), (0.022, 0.012), (0.0, 0.016)], segs=16, m=orient((XM, AY - 0.05, sgz), FZ))

    # ---- alternator: barrel with end rings, dished vented end shields, exciter; cooling fins, feet, plate, box
    gen = paint(AG, GEN, wear=0.8, rust=0.8, gloss=0.46)
    g0, g1 = GX0, GX1
    gen.lathe([(0.086, g0 - 0.02), (0.140, g0 - 0.02), (0.150, g0 - 0.01), (0.150, g0 + 0.03), (0.240, g0 + 0.03),
               (0.300, g0 + 0.055), (0.560, g0 + 0.135), (0.660, g0 + 0.170), (GR, g0 + 0.180), (GR + 0.04, g0 + 0.185),
               (GR + 0.04, g0 + 0.225), (GR, g0 + 0.230), (GR, g1 - 0.230), (GR + 0.04, g1 - 0.225),
               (GR + 0.04, g1 - 0.185), (GR, g1 - 0.180), (0.660, g1 - 0.170), (0.560, g1 - 0.135), (0.300, g1 - 0.055),
               (0.240, g1 - 0.030), (0.240, g1), (0.300, g1 + 0.010), (0.300, g1 + 0.270), (0.285, g1 + 0.285),
               (0.0, g1 + 0.292)], segs=56, m=XAX)
    bolt_ring(gb, (g0 + 0.183, AY, 0), (-1, 0, 0), 0.722, 24, r=0.011, h=0.009, phase=0.13)
    bolt_ring(gb, (g1 - 0.183, AY, 0), X_, 0.722, 24, r=0.011, h=0.009, phase=0.13)
    bolt_ring(gb, (g1 + 0.2865, AY, 0), X_, 0.20, 6, r=0.010, h=0.007, phase=0.2)
    # end-shield ventilation openings: dark port, cast lip round it, a guard of two arc bars and one radial bar
    vent = P.part(SOOT, atlas=AG, col=[0.030, 0.029, 0.028], sharp=60)
    grl = paint(AG, GEN, wear=1.1, rust=1.1, gloss=0.42, sharp=50)
    kd = 0.08 / 0.26
    cn_ = math.hypot(1.0, kd)

    def shield(r, a, side, lift=0.0):
        """Point and outward normal on an end-shield cone; a in radians (0 = top, 90 deg = back), side -1 / +1."""
        h = (g0 + 0.055 + (r - 0.30) * kd) if side < 0 else (g1 - 0.055 - (r - 0.30) * kd)
        rho = V(0.0, math.cos(a), -math.sin(a))
        n = (rho * kd + V(side, 0.0, 0.0)) / cn_
        return V(h, AY, 0.0) + rho * r + n * lift, n

    def port_outline(a0, a1, r0, r1, rc=0.022, na=6):
        """Annular sector with filleted corners, as (u, v) = (r cos a, r sin a) points; corners are right angles."""
        uv = lambda r, a: Vector((r * math.cos(a), r * math.sin(a)))
        rad = lambda a: Vector((math.cos(a), math.sin(a)))
        tng = lambda a: Vector((-math.sin(a), math.cos(a)))
        out = []

        def corner(c, d1, d2):
            o = c - d1 * rc + d2 * rc
            for j in range(3):
                f = 0.25 * PI * j
                out.append(o - d2 * (rc * math.cos(f)) + d1 * (rc * math.sin(f)))
        # arc interiors only: the fillets supply the tangent points, and a near-duplicate point there would cross
        # the swept rings and fold the lip inside out
        e0, e1 = rc / r0, rc / r1
        for j in range(1, na - 1):
            out.append(uv(r0, a0 + e0 + (a1 - a0 - 2 * e0) * j / (na - 1)))
        corner(uv(r0, a1), tng(a1), rad(a1))
        corner(uv(r1, a1), rad(a1), -tng(a1))
        for j in range(1, na - 1):
            out.append(uv(r1, a1 - e1 - (a1 - a0 - 2 * e1) * j / (na - 1)))
        corner(uv(r1, a0), -tng(a0), -rad(a0))
        corner(uv(r0, a0), -rad(a0), tng(a0))
        return out
    lip_sec = [(-0.002, -0.007), (0.009, -0.007), (0.0125, -0.0035), (0.0125, 0.0035), (0.009, 0.007), (-0.002, 0.007)]
    for side in (-1, 1):
        for k in range(8):
            a0, a1 = math.radians(45.0 * k + 9.0), math.radians(45.0 * k + 36.0)
            prof = [(0.345, 0.0), (0.515, 0.0)]
            prof = [(r_ + 0.0008 * kd / cn_, (g0 + 0.055 + (r_ - 0.30) * kd - 0.0008 / cn_) if side < 0 else
                     (g1 - 0.055 - (r_ - 0.30) * kd + 0.0008 / cn_)) for r_, _ in prof]
            if side > 0:
                prof.reverse()
            vent.lathe(prof, segs=4, arc=(math.degrees(a0) + 0.6, math.degrees(a1) - 0.6), m=XAX)
            pts, ups_ = [], []
            for q in port_outline(a0, a1, 0.34, 0.52):
                pp_, nn_ = shield(q.length, math.atan2(q.y, q.x), side)
                pts.append(pp_)
                ups_.append(nn_)
            grl.sweep(pts, lip_sec, closed=True, ups=ups_)
            for rr_ in (0.40, 0.46):
                da = 0.0035 / rr_
                grl.tube([shield(rr_, a0 + da + (a1 - a0 - 2 * da) * j / 3, side, 0.0065)[0] for j in range(4)], 0.0042,
                         segs=6)
            am = 0.5 * (a0 + a1)
            grl.tube([shield(0.3435, am, side, 0.0065)[0], shield(0.5165, am, side, 0.0065)[0]], 0.0042, segs=6)
    fin = paint(AG, GEN, wear=1.2, rust=1.0, gloss=0.46, sharp=50)
    fx0, fx1 = g0 + 0.235, g1 - 0.235
    for k in range(30):
        ph = 6.0 + 12.0 * k
        ph = ph - 360.0 if ph > 180.0 else ph
        if abs(ph) < 20.0 or abs(ph) > 145.0 or 72.0 < ph < 108.0 or 94.0 < abs(ph) < 125.0:
            continue
        a_, b_ = (0.64, 1.40) if abs(ph) > 125.0 else (fx0, fx1)        # low fins run between the feet
        fin.box(b_ - a_, 0.045, 0.014, m=T((a_ + b_) / 2, AY, 0) @ R('X', ph) @ T(0, GR + 0.0185, 0), bevel=0.003)
    for k in range(12):
        fin.box(0.24, 0.026, 0.008, m=T(g1 + 0.14, AY, 0) @ R('X', 15.0 + 30.0 * k) @ T(0, 0.310, 0), bevel=0.002)
    # cast feet on the skid beams, with sole plates and hold-down studs
    for fx_ in (0.52, 1.52):
        for s in (-1, 1):
            poly = [(0.63, SH + 0.025), (0.77, SH + 0.025), (0.77, SH + 0.058), (0.66, 1.00), (0.50, 1.00), (0.50, 0.75)]
            gen.extrude([(-s * z, y) for z, y in poly], 0.22, m=T(fx_, 0, 0) @ R('Y', 90), bevel=0.006)
            gen.box(0.34, 0.025, 0.14, m=T(fx_, SH + 0.0125, s * 0.70), bevel=0.003)
            for dx_ in (-0.145, 0.145):
                stud(sb, (fx_ + dx_, SH + 0.025, s * 0.70), UP, r=0.015, h=0.013, spin=dx_ * 11 + s)
    # nameplate boss and the brass maker's plate
    gen.box(0.42, 0.22, 0.036, m=T(1.02, AY, GR + 0.006), bevel=0.006)
    plate(P, "w1c_plate_turbine", 0.36, 0.18, frame((1.02, AY, GR + 0.0242), FZ), kind="brass", atlas=AG, uvscale=2.4,
          r=0.006)
    # terminal box on top with its conduit run down the back to the floor
    tb = paint(AG, GEN, wear=1.0, rust=0.9, gloss=0.46)
    tb.box(0.30, 0.22, 0.26, m=T(1.30, 1.97, 0), bevel=0.010)
    tb.box(0.32, 0.020, 0.28, m=T(1.30, 2.09, 0), bevel=0.006)
    for sx_ in (-1, 1):
        for sz_ in (-1, 1):
            nut(gb, (1.30 + sx_ * 0.135, 2.100, sz_ * 0.115), UP, r=0.009, h=0.006, spin=sx_ * 0.3 + sz_)
    cond = P.part(GALV, atlas=AG, rust=1.2, sharp=40)
    pipe(cond, [V(1.30, 1.98, -0.12), V(1.30, 1.98, -0.84), V(1.30, -0.01, -0.84)], 0.026, segs=10, bend=0.16, n=6)
    cond.lathe([(0.0262, -0.006), (0.040, -0.006), (0.040, 0.012), (0.0262, 0.016)], segs=6,
               m=orient((1.30, 1.98, -0.130), (0, 0, -1)))
    cond.lathe([(0.0262, -0.022), (0.031, -0.018), (0.031, 0.018), (0.0262, 0.022)], segs=10,
               m=T(1.30, 1.05, -0.84))
    disc(cond, (1.30, 0.0, -0.84), UP, 0.0262, 0.058, 0.012, segs=12)
    cond.ring((1.30, 0.31, -0.84), UP, 0.0295, 0.004, segs=10, tsegs=4)
    cond.box(0.040, 0.006, 0.050, m=T(1.30, 0.303, -0.795), bevel=0.0015)
    # lifting eyes
    for ex_ in (0.62, 1.66):
        gen.lathe([(0.045, 1.885), (0.045, 1.912), (0.034, 1.922), (0.0, 1.924)], segs=12, m=T(ex_, 0, 0))
        gen.ring((ex_, 1.975, 0.0), FZ, 0.042, 0.013, segs=16, tsegs=6)

    # ---- the rotor (node "Rotor"): flywheel with elliptical spokes, keyed hub, shaft, collars, flange coupling
    P.node("Rotor", T(XF, AY, 0))
    rim = paint(AR, GREEN, node="Rotor", wear=1.1, rust=0.9, gloss=0.42)
    rim.lathe([(0.640, XF - 0.090), (0.650, XF - 0.100), (0.730, XF - 0.100), (0.740, XF - 0.090), (0.740, XF + 0.090),
               (0.730, XF + 0.100), (0.650, XF + 0.100), (0.640, XF + 0.090), (0.640, XF - 0.090)], segs=72, m=XAX)
    spk = paint(AR, GREEN, node="Rotor", wear=1.0, rust=0.9, gloss=0.42)
    sec = [(0.050 * math.cos(2 * PI * j / 12), 0.026 * math.sin(2 * PI * j / 12)) for j in range(12)]
    for k in range(6):
        a = math.radians(30.0 + 60.0 * k)
        spk.sweep([V(XF, AY + d_ * math.cos(a), d_ * math.sin(a)) for d_ in (0.13, 0.25, 0.40, 0.55, 0.665)], sec,
                  up=X_, scales=[1.18, 1.05, 0.95, 0.88, 0.86])
    hub = paint(AR, BLACK, node="Rotor", wear=0.8, rust=1.2, gloss=0.35)
    hub.lathe([(0.0855, XF - 0.130), (0.130, XF - 0.130), (0.160, XF - 0.100), (0.160, XF + 0.100), (0.130, XF + 0.130),
               (0.0855, XF + 0.130)], segs=28, m=XAX)
    rb = P.part(STEEL, atlas=AR, node="Rotor", rust=1.3, sharp=50, uvscale=0.6)
    bolt_ring(rb, (XF + 0.130, AY, 0), X_, 0.108, 6, r=0.014, h=0.012, phase=0.26, back=0.26, cheap=False)
    rb.box(0.050, 0.022, 0.028, m=T(XF + 0.150, AY + 0.0855 + 0.008, 0), bevel=0.003)
    sh = P.part(STEEL, atlas=AR, node="Rotor", col=[1.05, 1.05, 1.05], rust=0.5, sharp=50)
    sh.lathe([(0.0, XS + 0.20), (0.085, XS + 0.20), (0.085, GX0 + 0.04), (0.0, GX0 + 0.04)], segs=24, m=XAX)
    for c0 in (BX0 - 0.026, BX1 + 0.006):
        sh.lathe([(0.0855, c0), (0.112, c0), (0.112, c0 + 0.020), (0.0855, c0 + 0.020)], segs=24, m=XAX)
    cpl = P.part(STEEL, atlas=AR, node="Rotor", col=[0.85, 0.85, 0.85], rust=1.0, sharp=40)
    cpl.lathe([(0.0855, XC - 0.100), (0.130, XC - 0.100), (0.130, XC - 0.046), (0.200, XC - 0.046), (0.200, XC - 0.002),
               (0.0855, XC - 0.002)], segs=36, m=XAX)
    cpl.lathe([(0.0855, XC + 0.002), (0.200, XC + 0.002), (0.200, XC + 0.046), (0.130, XC + 0.046), (0.130, XC + 0.100),
               (0.0855, XC + 0.100)], segs=36, m=XAX)
    bolt_ring(rb, (XC + 0.046, AY, 0), X_, 0.165, 8, r=0.016, h=0.014, phase=0.39, back=0.092, cheap=False)

    # ---- skid: two I-beams with end plates, coped cross members, anchor studs
    sk = paint(AK, BLACK, wear=1.4, rust=1.5, gloss=0.30)
    Bf, tf, tw = 0.075, 0.016, 0.012
    isec = [(-Bf, 0.0), (Bf, 0.0), (Bf, tf), (tw / 2, tf), (tw / 2, SH - tf), (Bf, SH - tf), (Bf, SH), (-Bf, SH),
            (-Bf, SH - tf), (-tw / 2, SH - tf), (-tw / 2, tf), (-Bf, tf)]
    for s in (-1, 1):
        sk.extrude(isec, SX1 - SX0, m=T((SX0 + SX1) / 2, 0, s * SZ) @ R('Y', 90))
        for xe in (SX0 - 0.006, SX1 + 0.006):
            sk.box(0.012, SH, 2 * Bf, m=T(xe, SH / 2, s * SZ), bevel=0.002)
        for ax_ in (-1.70, -1.10, -0.25, 0.95, 1.95):
            for o in (-1, 1):
                stud(sb, (ax_, tf, s * (SZ + o * 0.047)), UP, r=0.016, h=0.014, spin=ax_ * 3 + o)
    zc_ = SZ - Bf - 0.005                         # cross member flanges stop short of the beam flanges

    def xmember(xc, bw, h=0.24):
        y0 = SH - h
        sec_ = [(-bw, y0), (bw, y0), (bw, y0 + tf), (tw / 2, y0 + tf), (tw / 2, SH - tf), (bw, SH - tf), (bw, SH),
                (-bw, SH), (-bw, SH - tf), (-tw / 2, SH - tf), (-tw / 2, y0 + tf), (-bw, y0 + tf)]
        sk.extrude(sec_, 2 * zc_, m=T(xc, 0, 0))
        for s in (-1, 1):
            sk.box(tw, SH - 2 * tf - 0.006, SZ - zc_, m=T(xc, SH / 2, s * (SZ + zc_) / 2))
            sk.box(0.010, 0.16, 0.070, m=T(xc + tw / 2 + 0.005, SH / 2, s * (SZ - tw / 2 - 0.035)), bevel=0.002)
    for xc, bw in ((XS, 0.15), (XM, 0.165), (0.52, 0.06), (1.52, 0.06), (2.12, 0.06)):
        xmember(xc, bw)

    def hook(tx, a):
        x, y, z = tx.P[:, 0], tx.P[:, 1], tx.P[:, 2]
        n1, n2 = tx.fbm(1.1, 3, 11301), tx.fbm(7.0, 3, 11302)
        tx.F["rust"] = (ss(0.45, 0.0, y) * 0.35 + (n1 - 0.5) * 0.25 - 0.10).astype(np.float32)
        oil = ss(0.32, 0.0, np.hypot(x - XM, (y - AY) * 0.6)) * ss(0.45, 0.75, n2 + 0.2)
        tx.F["dirt"] = (ss(0.6, 0.0, y) * 0.45 + oil * 0.9).astype(np.float32)
        if a != AR:
            streaky = tx.fbm(1.0, 3, 11303, stretch=(40.0, 1.5, 40.0))
            below = ss(AY + 0.02, AY - 0.12, y)
            lane = ss(0.09 + (AY - y) * 0.10, 0.015, np.abs(z + 0.025 * np.sin(y * 9.0)))
            zone = ((x > XS - 0.25) & (x < XS + 0.31)).astype(np.float32)
            tx.F["lime"] = np.clip(below * lane * zone * (0.15 + 0.9 * streaky) * ss(0.25, 0.65, n2 + 0.25),
                                   0, 0.8).astype(np.float32)
    P.hook = hook

    def post(tx, a, alb, rough, metal, hgt):
        if a == AC:
            # tube radius is 0.381 m here: a plane at z = 0.362 stays within 35 mm of the surface over +-30 degrees
            stencil(tx, alb, rough, metal, "w1c_st_unit", frame((xd, 0.30, 0.362), FZ), 0.38, 0.084,
                    [0.84, 0.82, 0.74], parts=[dt.index], wear=0.40, seed=11310, depth=0.035)
        if a != AR:
            return alb, rough, metal, hgt
        brighten(tx, alb, rough, metal, [sh.index], [0.62, 0.62, 0.60], r0=0.28, k=0.80)
        brighten(tx, alb, rough, metal, [cpl.index], [0.50, 0.50, 0.48], r0=0.36, k=0.55)
        m = tx.part == rim.index
        if m.any():
            Pp, Nn = tx.P[m], tx.N[m]
            dy, dz = Pp[:, 1] - AY, Pp[:, 2]
            rad = np.hypot(dy, dz)
            radial = (Nn[:, 1] * dy + Nn[:, 2] * dz) / np.maximum(rad, 1e-6)
            n3 = K.fbm(Pp * 60.0, 2, 11320)
            ang = np.arctan2(dz, dy)                                      # 0 on top
            face = ss(0.80, 0.95, radial) * ss(0.72, 0.735, rad)        # machined outer face of the rim
            keep = face * (1 - np.clip(tx.cav[m] * 1.2, 0, 1) * 0.6) * (0.75 + 0.3 * n3)
            # turned steel gone dull: concentric tool marks across the face, oily edges, rust bloom from the damp
            turn = K.fbm(np.stack([(Pp[:, 0] - XF) * 520.0, ang * 1.2, rad * 2.0], 1).astype(np.float32), 2, 11322)
            edge = ss(0.060, 0.088, np.abs(Pp[:, 0] - XF))
            n5 = K.fbm(Pp * 30.0, 3, 11323)
            steel_ = C(0.40, 0.40, 0.385) * (0.80 + 0.22 * n3[:, None] + 0.18 * (turn[:, None] - 0.5))
            steel_ = steel_ * (1.0 - 0.40 * edge[:, None])
            alb[m] = mix(alb[m], steel_, keep)
            rough[m] = mix(rough[m], 0.30 + 0.22 * turn + 0.18 * edge, keep)
            metal[m] = np.maximum(metal[m], 0.9 * keep)
            bloom = np.clip(ss(0.60, 0.76, n5) * 0.85 + ss(0.72, 0.86, n3) * 0.30, 0, 1) * keep
            alb[m] = mix(alb[m], C(0.19, 0.095, 0.050) * (0.70 + 0.45 * n3[:, None]), bloom * 0.80)
            rough[m] = mix(rough[m], 0.84, bloom)
            metal[m] = metal[m] * (1.0 - 0.9 * bloom)
            side = np.abs(Nn[:, 0]) > 0.7
            mark = ss(0.034, 0.026, np.abs(ang)) * np.where(side, ss(0.69, 0.71, rad), 1.0)
            mark = mark * (1 - ss(0.55, 0.80, K.fbm(Pp * 40.0, 3, 11321)) * 0.6)
            alb[m] = mix(alb[m], C(0.86, 0.85, 0.80), mark)
            rough[m] = mix(rough[m], 0.55, mark)
            metal[m] = metal[m] * (1 - mark)
        return alb, rough, metal, hgt
    P.opts["post"] = post
    return P


BUILDERS = {"turbine": build_turbine, "furnace": build_furnace, "tape_deck": build_tape_deck,
            "valve_wheel": build_valve_wheel, "gun_rack": build_gun_rack, "flare_crate": build_flare_crate,
            "breaker_box": build_breaker_box}


# =====================================================================================================================
# Stage: build (Blender)
# =====================================================================================================================
def _opt(argv, key, default=None):
    return argv[argv.index(key) + 1] if key in argv else default


def stage_build(names, argv):
    out_dir = _opt(argv, "--out", MODELS)
    for d in (out_dir, TEX_DIR, CACHE_DIR):
        os.makedirs(d, exist_ok=True)
    K.TEX_DIRS.insert(0, DECAL_DIR)
    _install_guard()
    for name in names:
        if name not in BUILDERS:
            print("SKIP", name, "(no builder)")
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(1234)
        GUARD["flipped"], GUARD["open_warn"] = 0, []
        prop = BUILDERS[name]()
        finish(prop, out_dir, "--nocache" not in argv)
        for w in GUARD["open_warn"]:
            print("  !! open primitive faces its own centre: part %d, lines %s, score %s" % (w[1], w[2], w[3]))
        print("SUMMARY", prop.name, prop.info, "flipped=%d open_warn=%d" % (GUARD["flipped"], len(GUARD["open_warn"])))


# =====================================================================================================================
# Stage: verify (Blender) - re-import every GLB into an empty scene and render studio + flashlight views
# =====================================================================================================================
def _plain_mat(name, col, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    return m


def _slab(name, lo, hi, mat):
    """Axis-aligned box in Blender coordinates."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    size = Vector(hi) - Vector(lo)
    ctr = (Vector(hi) + Vector(lo)) * 0.5
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.translate(bm, vec=ctr, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _light(name, kind, loc, aim, **kw):
    L = bpy.data.lights.new(name, kind)
    for k, v in kw.items():
        setattr(L, k, v)
    ob = bpy.data.objects.new(name, L)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (Vector(aim) - Vector(loc)).normalized().to_track_quat('-Z', 'Y').to_euler()
    return ob


def _world(col, strength):
    sc = bpy.context.scene
    w = sc.world or bpy.data.worlds.new("world")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (col[0], col[1], col[2], 1.0)
    bg.inputs[1].default_value = strength


def _render(path, res, samples, transform, exposure=0.0):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.02
    sc.cycles.max_bounces = 6
    try:
        sc.cycles.use_denoising = samples > 8
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.render.film_transparent = False
    sc.view_settings.view_transform = transform
    sc.view_settings.look = 'None'
    sc.view_settings.exposure = exposure
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _cam_at(cam, loc, aim):
    cam.location = loc
    cam.rotation_euler = (Vector(aim) - Vector(loc)).normalized().to_track_quat('-Z', 'Y').to_euler()


def stage_verify(names, argv):
    folder = _opt(argv, "--models", MODELS)
    res = (int(_opt(argv, "--w", 1280)), int(_opt(argv, "--h", 960)))
    spp = int(_opt(argv, "--spp", 96))
    os.makedirs(RENDER_DIR, exist_ok=True)
    report = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            print("MISSING", path)
            continue
        view = NOTES[name]["view"]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = bpy.context.scene
        bpy.ops.import_scene.gltf(filepath=path)
        meshes = [o for o in sc.objects if o.type == 'MESH']
        lift = float(view.get("lift", 0.0))
        for o in sc.objects:
            if o.parent is None:
                o.location.z += lift
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        ctr, rad = (lo + hi) * 0.5, (hi - lo).length * 0.5
        tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
        untex = [m.name for o in meshes for m in o.data.materials
                 if m is None or not any(n.type == 'TEX_IMAGE' and n.image for n in m.node_tree.nodes)]

        # ---- backdrop: floor, wall for wall props, a plinth under table-top props (Blender: +Z up, front = -Y)
        grey = _plain_mat("backdrop", (0.36, 0.36, 0.37), 0.92)
        backdrop = [_slab("floor", (-30, -30, -0.02), (30, 30, 0.0), grey)]
        if view.get("wall"):
            backdrop.append(_slab("wall", (-30, 0.0, 0.0), (30, 0.3, 12.0), grey))
        if view.get("plinth"):
            pw, pd = view["plinth"]
            backdrop.append(_slab("plinth", (-pw / 2, -pd / 2, 0.0), (pw / 2, pd / 2, lift), grey))
        cam_d = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_d)
        sc.collection.objects.link(cam)
        sc.camera = cam
        aspect = res[0] / res[1]

        # ---- 1. bright neutral studio 3/4
        az, el = [math.radians(a) for a in view["studio"]]
        cam_d.lens, cam_d.sensor_width = 50.0, 36.0
        tx_, ty_ = 18.0 / 50.0, 18.0 / aspect / 50.0
        d3 = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
        corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]

        def fits(dd, D, fill):
            q = dd.to_track_quat('Z', 'Y').to_matrix()          # camera looks along -dd
            for p in corners:
                v = q.inverted() @ (p - (ctr + dd * D))
                if v.z > -0.05 or abs(v.x / -v.z) > tx_ * fill or abs(v.y / -v.z) > ty_ * fill:
                    return False
            return True

        def fit(dd, fill=0.90):
            a_, b_ = rad * 0.6, rad * 12.0
            for _ in range(28):
                mid = (a_ + b_) * 0.5
                if fits(dd, mid, fill):
                    b_ = mid
                else:
                    a_ = mid
            return b_
        dist = fit(d3)
        _cam_at(cam, ctr + d3 * dist, ctr)
        _world((0.80, 0.82, 0.86), 0.55)
        lights = [
            _light("key", 'SUN', ctr + Vector((-2.2, -3.0, 3.6)), ctr, energy=3.4, angle=0.35),
            _light("fill", 'SUN', ctr + Vector((3.4, -2.2, 1.2)), ctr, energy=1.0, angle=0.8),
            _light("rim", 'SUN', ctr + Vector((1.5, 3.0, 3.2)), ctr, energy=1.3, angle=0.5),
        ]
        _render(os.path.join(RENDER_DIR, name + "_studio.png"), res, spp, 'Standard')

        # ---- 2. inside-out check from the same camera and from the far side
        chk = bpy.data.materials.new("facing")
        chk.use_nodes = True
        nt = chk.node_tree
        nt.nodes.clear()
        o_ = nt.nodes.new("ShaderNodeOutputMaterial")
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        mixn = nt.nodes.new("ShaderNodeMixShader")
        for slot, col in ((1, (0.0, 1.0, 0.0, 1.0)), (2, (1.0, 0.0, 0.0, 1.0))):
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs[0].default_value = col
            nt.links.new(em.outputs[0], mixn.inputs[slot])
        nt.links.new(geo.outputs["Backfacing"], mixn.inputs[0])
        nt.links.new(mixn.outputs[0], o_.inputs[0])
        for b_ in backdrop:
            b_.hide_render = True
        for l_ in lights:
            l_.hide_render = True
        _world((0, 0, 0), 0.0)
        bpy.context.view_layer.material_override = chk
        back = front = 0
        sides = [d3, Vector((-d3.x, d3.y, d3.z))] + ([] if view.get("wall") else [Vector((-d3.x, -d3.y, d3.z))])
        for i, dd in enumerate(sides):
            _cam_at(cam, ctr + dd * dist, ctr)
            p_ = os.path.join(RENDER_DIR, "_facing_%s_%d.png" % (name, i))
            _render(p_, (480, 360), 4, 'Standard')
            im = bpy.data.images.load(p_, check_existing=False)
            a_ = np.empty(480 * 360 * 4, np.float32)
            im.pixels.foreach_get(a_)
            bpy.data.images.remove(im)
            a_ = a_.reshape(-1, 4)
            back += int(((a_[:, 0] > 0.5) & (a_[:, 1] < 0.4)).sum())
            front += int(((a_[:, 1] > 0.5) & (a_[:, 0] < 0.4)).sum())
        bpy.context.view_layer.material_override = None
        for b_ in backdrop:
            b_.hide_render = False
        for l_ in lights:
            bpy.data.objects.remove(l_, do_unlink=True)

        # ---- 3. dark room, bodycam flashlight: a hot spot and a weak spill from just under the lens
        dark = backdrop[0].data.materials[0]
        dark.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (0.11, 0.105, 0.10, 1.0)
        baz, bdist, beye = view["beam"]
        baz = math.radians(baz)
        aim = Vector((ctr.x, ctr.y, ctr.z))
        if view.get("aim"):                      # game (x, y, z) -> Blender (x, -z, y)
            ga = view["aim"]
            aim = Vector((ga[0], -ga[2], ga[1] + lift))
        eye = Vector((aim.x + math.sin(baz) * bdist, aim.y - math.cos(baz) * bdist, beye))
        cam_d.lens = 30.0
        _cam_at(cam, eye, aim)
        lamp = eye + Vector((0.10, 0.0, -0.20))
        d2 = (aim - lamp).length ** 2
        _world((0.010, 0.012, 0.016), 1.0)
        _light("beam", 'SPOT', lamp, aim, energy=260.0 * d2, spot_size=math.radians(38), spot_blend=0.55,
               shadow_soft_size=0.02, color=(1.0, 0.88, 0.70))
        _light("spill", 'SPOT', lamp, aim, energy=38.0 * d2, spot_size=math.radians(78), spot_blend=0.8,
               shadow_soft_size=0.02, color=(0.92, 0.95, 1.0))
        _render(os.path.join(RENDER_DIR, name + "_beam.png"), res, spp + 32, 'AgX')

        gsize = [round(hi.x - lo.x, 4), round(hi.z - lo.z, 4), round(hi.y - lo.y, 4)]
        report[name] = dict(tris=tris, size_game=gsize, backfacing_px=back, frontfacing_px=front, untextured=untex,
                            meshes=[o.name for o in meshes])
        print("VERIFY %s tris=%d size(x,y,z)=%s backfacing=%d/%d untextured=%s nodes=%s" % (
            name, tris, gsize, back, back + front, untex, [o.name for o in meshes]))
    rp = os.path.join(RENDER_DIR, "verify_report.json")
    old = json.load(open(rp)) if os.path.isfile(rp) else {}
    old.update(report)
    json.dump(old, open(rp, "w"), indent=1)


# =====================================================================================================================
# Stage: inspect (Blender) - re-import each GLB into an empty scene and check what Godot will be handed
# =====================================================================================================================
def _img_of(sock, depth=0):
    """Image feeding a shader socket, following Separate Color / Normal Map / group nodes back to a texture."""
    if depth > 6 or not sock.is_linked:
        return None
    n = sock.links[0].from_node
    if n.type == 'TEX_IMAGE':
        return n.image
    for s in n.inputs:
        im = _img_of(s, depth + 1)
        if im is not None:
            return im
    return None


def stage_inspect(names, argv):
    folder = _opt(argv, "--models", MODELS)
    report = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            report[name] = dict(ok=False, errors=["missing " + path])
            print("INSPECT %s MISSING" % name)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        sc = bpy.context.scene
        errs, warns = [], []
        size_b = os.path.getsize(path)
        if not (0.2 * 1048576 <= size_b <= 4.5 * 1048576):
            errs.append("file size %.2f MB outside 0.2-4.5 MB" % (size_b / 1048576.0))
        meshes = [o for o in sc.objects if o.type == 'MESH']
        nodes, tris = {}, 0
        for o in meshes:
            me = o.data
            t = sum(len(p.vertices) - 2 for p in me.polygons)
            tris += t
            loc = o.matrix_world.translation
            q = o.matrix_world.to_quaternion()
            ax, ang = q.to_axis_angle()
            info = dict(tris=t, verts=len(me.vertices), polygons=len(me.polygons),
                        pivot_game=[round(loc.x, 4), round(loc.z, 4), round(-loc.y, 4)],
                        rotation_axis_game=[round(ax.x, 4), round(ax.z, 4), round(-ax.y, 4)],
                        rotation_deg=round(math.degrees(ang), 2), materials=[m.name if m else None for m in me.materials])
            if t == 0:
                errs.append("%s: no triangles" % o.name)
            # UVs: present, inside the atlas, no collapsed triangles
            if not me.uv_layers:
                errs.append("%s: no UV layer" % o.name)
            else:
                uv = np.empty(len(me.loops) * 2, np.float32)
                me.uv_layers.active.data.foreach_get("uv", uv)
                uv = uv.reshape(-1, 2)
                me.calc_loop_triangles()
                lt = np.empty(len(me.loop_triangles) * 3, np.int32)
                me.loop_triangles.foreach_get("loops", lt)
                tri_uv = uv[lt.reshape(-1, 3)]
                a2 = np.abs((tri_uv[:, 1, 0] - tri_uv[:, 0, 0]) * (tri_uv[:, 2, 1] - tri_uv[:, 0, 1]) -
                            (tri_uv[:, 2, 0] - tri_uv[:, 0, 0]) * (tri_uv[:, 1, 1] - tri_uv[:, 0, 1]))
                degen = int((a2 < 1e-12).sum())
                info.update(uv_layers=len(me.uv_layers), uv_min=[round(float(v), 4) for v in uv.min(0)],
                            uv_max=[round(float(v), 4) for v in uv.max(0)], uv_degenerate_tris=degen)
                if uv.min() < -0.001 or uv.max() > 1.001:
                    errs.append("%s: UVs outside 0..1 (%s .. %s)" % (o.name, info["uv_min"], info["uv_max"]))
                if degen > max(4, 0.002 * len(a2)):
                    warns.append("%s: %d zero-area UV triangles" % (o.name, degen))
            # tangents (Godot builds MikkTSpace tangents on import from exactly these normals and UVs)
            try:
                me.calc_tangents()
                tg = np.empty(len(me.loops) * 3, np.float32)
                me.loops.foreach_get("tangent", tg)
                tg = tg.reshape(-1, 3)
                bad = int((~np.isfinite(tg).all(1)).sum() + (np.linalg.norm(tg, axis=1) < 0.5).sum())
                info["tangents_bad"] = bad
                if bad > max(4, 0.001 * len(tg)):
                    errs.append("%s: %d corners without a valid tangent" % (o.name, bad))
                me.free_tangents()
            except Exception as ex:
                errs.append("%s: calc_tangents failed (%s)" % (o.name, ex))
            # stored normals against the face winding: inverted shading shows up here
            try:
                cn = np.empty(len(me.loops) * 3, np.float32)
                me.corner_normals.foreach_get("vector", cn)
            except Exception:
                cn = np.empty(len(me.loops) * 3, np.float32)
                me.loops.foreach_get("normal", cn)
            cn = cn.reshape(-1, 3)
            pn = np.empty(len(me.polygons) * 3, np.float32)
            me.polygons.foreach_get("normal", pn)
            pn = pn.reshape(-1, 3)
            ls = np.empty(len(me.polygons), np.int32)
            me.polygons.foreach_get("loop_start", ls)
            lc = np.empty(len(me.polygons), np.int32)
            me.polygons.foreach_get("loop_total", lc)
            face_of = np.repeat(np.arange(len(me.polygons)), lc)
            dots = (cn * pn[face_of]).sum(1)
            flipped = int((dots < -0.2).sum())
            info["normals_against_winding"] = flipped
            if flipped > max(8, 0.002 * len(dots)):
                errs.append("%s: %d corner normals point against their face" % (o.name, flipped))
            nodes[o.name] = info
        expected = ["Body"] + list(NOTES[name]["nodes"].keys())
        for nn in expected:
            if nn not in nodes:
                errs.append("node %s missing" % nn)
        # materials: every one textured with albedo + normal + ORM, all embedded
        mats = {}
        for o in meshes:
            for m in o.data.materials:
                if m is None:
                    errs.append("%s: empty material slot" % o.name)
                    continue
                if m.name in mats:
                    continue
                b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
                if b is None:
                    errs.append("%s: no Principled BSDF" % m.name)
                    continue
                ent = {k: (_img_of(b.inputs[s]).name if _img_of(b.inputs[s]) else None)
                       for k, s in (("albedo", "Base Color"), ("roughness", "Roughness"), ("metallic", "Metallic"),
                                    ("normal", "Normal"), ("emission", "Emission Color"))}
                occ = [n.image.name for n in m.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image and
                       n.image.name.endswith("_orm")]
                ent["occlusion"] = occ[0] if occ else None
                for k in ("albedo", "roughness", "metallic", "normal"):
                    if ent[k] is None:
                        errs.append("%s: no %s map" % (m.name, k))
                mats[m.name] = ent
        imgs = {}
        for im in bpy.data.images:
            if im.size[0] == 0 or im.name in ("Render Result", "Viewer Node"):
                continue
            w, h = im.size
            px = np.empty(w * h * im.channels, np.float32)
            im.pixels.foreach_get(px)
            px = px.reshape(h, w, im.channels)[..., :3]
            mean = px.reshape(-1, 3).mean(0)
            std = float(px.reshape(-1, 3).std(0).mean())
            imgs[im.name] = dict(w=w, h=h, packed=im.packed_file is not None, mean=[round(float(v), 3) for v in mean],
                                 std=round(std, 4))
            if max(w, h) > 1024:
                errs.append("%s: %dx%d exceeds 1024" % (im.name, w, h))
            if im.packed_file is None:
                errs.append("%s: not embedded" % im.name)
            if std < 0.004:
                errs.append("%s: blank / flat image" % im.name)
            if im.name.endswith("_normal") and not (mean[2] > 0.80 and abs(mean[0] - 0.5) < 0.08 and
                                                    abs(mean[1] - 0.5) < 0.08):
                errs.append("%s: not a tangent-space normal map (mean %s)" % (im.name, imgs[im.name]["mean"]))
            if im.name.endswith("_albedo") and not (0.015 < float(mean.mean()) < 0.85):
                errs.append("%s: albedo mean %.3f looks black or white" % (im.name, float(mean.mean())))
        ok = not errs
        report[name] = dict(ok=ok, file=os.path.relpath(path, REPO).replace("\\", "/"), file_bytes=size_b,
                            file_mb=round(size_b / 1048576.0, 3), triangles=tris, nodes=nodes, materials=mats,
                            images=imgs, errors=errs, warnings=warns)
        print("INSPECT %s ok=%s %.2f MB tris=%d nodes=%s images=%d (max %d px) errors=%s warnings=%s" % (
            name, ok, size_b / 1048576.0, tris, list(nodes), len(imgs),
            max([max(v["w"], v["h"]) for v in imgs.values()] or [0]), errs, warns))
    rp = os.path.join(WORK, "integrity_report.json")
    old = json.load(open(rp)) if os.path.isfile(rp) else {}
    old.update(report)
    json.dump(old, open(rp, "w"), indent=1)


# =====================================================================================================================
# System Python side: decals, JPEG packing, contact sheet, manifest
# =====================================================================================================================
def _font(file, size):
    from PIL import ImageFont
    return ImageFont.truetype(os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts", file), size)


def _save_decal(im, name, blur=1.0, shrink=2):
    from PIL import Image, ImageFilter
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    if shrink > 1:
        im = im.resize((im.width // shrink, im.height // shrink), Image.LANCZOS)
    im.save(os.path.join(DECAL_DIR, name + ".png"))


def _lines(d, lines, w, y0, y1, fill, font_file="georgiab.ttf"):
    n = len(lines)
    for i, (s, px) in enumerate(lines):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        d.text((w / 2, y), s, font=_font(font_file, px), fill=fill, anchor="mm")


def stage_decals():
    from PIL import Image, ImageDraw
    os.makedirs(DECAL_DIR, exist_ok=True)
    BRASS_FG, BRASS_BG = (200, 164, 96), (24, 22, 20)
    # stamped brass valve tag (luminance = raised lettering)
    S = 512
    im = Image.new("RGB", (S, S), BRASS_BG)
    d = ImageDraw.Draw(im)
    d.ellipse([18, 18, S - 18, S - 18], outline=BRASS_FG, width=14)
    d.ellipse([S / 2 - 78, 44, S / 2 - 34, 88], fill=(0, 0, 0))
    _lines(d, [("ASYLUM  PLANT", 44), ("STEAM", 132), ("MAIN  STOP", 54)], S, 110, 430, BRASS_FG)
    _save_decal(im, "w1c_tag_valve")

    def brass_plate(name, lines, size):
        im = Image.new("RGB", size, BRASS_BG)
        d = ImageDraw.Draw(im)
        d.rectangle([12, 12, size[0] - 12, size[1] - 12], outline=BRASS_FG, width=9)
        _lines(d, lines, size[0], 34, size[1] - 34, BRASS_FG)
        _save_decal(im, name)

    def mask(name, lines, size, font="STENCIL.TTF", blur=1.2):
        im = Image.new("RGB", size, (0, 0, 0))
        _lines(ImageDraw.Draw(im), lines, size[0], 10, size[1] - 10, (255, 255, 255), font)
        _save_decal(im, name, blur=blur)

    brass_plate("w1c_plate_switch", [("SAFETY  SWITCH", 66), ("3 POLE    600 V.    200 AMP.", 40),
                                     ("FUSIBLE  ·  TYPE A", 38), ("CAT. No. 88354", 34)], (640, 384))
    mask("w1c_on", [("ON", 100)], (256, 128), "arialbd.ttf", 1.6)
    mask("w1c_off", [("OFF", 100)], (256, 128), "arialbd.ttf", 1.6)
    # typed circuit directory card for the inside of the switch door
    W_, H_ = 800, 1048
    ink = (38, 34, 30)
    im = Image.new("RGB", (W_, H_), (226, 214, 180))
    d = ImageDraw.Draw(im)
    d.rectangle([20, 20, W_ - 20, H_ - 20], outline=ink, width=6)
    d.text((W_ / 2, 92), "CIRCUIT  DIRECTORY", font=_font("georgiab.ttf", 62), fill=ink, anchor="mm")
    d.line([50, 150, W_ - 50, 150], fill=ink, width=5)
    rows = ["LIGHTING  MAIN", "LIGHTING  EMERGENCY", "COMPRESSORS", "AIRLOCK DOORS", "PUMP FEEDER", "SPARE"]
    for i, s in enumerate(rows):
        y = 220 + i * 118
        d.text((84, y), str(i + 1), font=_font("courbd.ttf", 58), fill=ink, anchor="mm")
        d.text((150, y), s, font=_font("courbd.ttf", 46), fill=ink, anchor="lm")
        d.line([50, y + 58, W_ - 50, y + 58], fill=ink, width=3)
    d.line([118, 150, 118, 220 + 5 * 118 + 58], fill=ink, width=3)
    d.text((W_ / 2, H_ - 96), "OPEN SWITCH BEFORE", font=_font("arialbd.ttf", 44), fill=(150, 26, 20), anchor="mm")
    d.text((W_ / 2, H_ - 46), "REPLACING FUSES", font=_font("arialbd.ttf", 44), fill=(150, 26, 20), anchor="mm")
    _save_decal(im, "w1c_card_circuit")

    # ---- tape deck
    # VU meter card: warm lit face, dB arc with the red zone, needle resting low
    W_, H_ = 872, 552
    im = Image.new("RGB", (W_, H_), (236, 214, 150))
    d = ImageDraw.Draw(im)
    cx, cy, r_ = W_ / 2, H_ * 1.18, H_ * 0.92
    marks = [(-20, 0.0), (-10, 0.20), (-7, 0.32), (-5, 0.42), (-3, 0.54), (-1, 0.66), (0, 0.72), (1, 0.80), (2, 0.89), (3, 1.0)]

    def va(t):
        return math.radians(132.0 - 84.0 * t)
    a0, a1 = 132 - 84 * 0.72, 132 - 84
    d.arc([cx - r_, cy - r_, cx + r_, cy + r_], -132, -a0, fill=(30, 26, 22), width=7)
    d.arc([cx - r_ + 4, cy - r_ + 4, cx + r_ - 4, cy + r_ - 4], -a0, -a1, fill=(170, 30, 22), width=16)
    for v, t in marks:
        a = va(t)
        col = (170, 30, 22) if v > 0 else (30, 26, 22)
        d.line([cx + math.cos(a) * (r_ - 34), cy - math.sin(a) * (r_ - 34), cx + math.cos(a) * (r_ + 12),
                cy - math.sin(a) * (r_ + 12)], fill=col, width=6)
        d.text((cx + math.cos(a) * (r_ + 46), cy - math.sin(a) * (r_ + 46)), str(abs(v)), font=_font("arialbd.ttf", 40),
               fill=col, anchor="mm")
    d.text((cx, H_ * 0.66), "VU", font=_font("georgiab.ttf", 96), fill=(30, 26, 22), anchor="mm")
    d.text((W_ * 0.14, H_ * 0.86), "—", font=_font("arialbd.ttf", 60), fill=(30, 26, 22), anchor="mm")
    d.text((W_ * 0.86, H_ * 0.86), "+", font=_font("arialbd.ttf", 60), fill=(170, 30, 22), anchor="mm")
    a = va(0.13)
    d.line([cx + math.cos(a) * r_ * 0.30, cy - math.sin(a) * r_ * 0.30, cx + math.cos(a) * (r_ + 4),
            cy - math.sin(a) * (r_ + 4)], fill=(16, 14, 12), width=7)
    d.rectangle([0, H_ - 54, W_, H_], fill=(34, 30, 26))
    _save_decal(im, "w1c_vu")
    # tape counter wheels
    im = Image.new("RGB", (640, 240), (14, 14, 15))
    d = ImageDraw.Draw(im)
    for i, ch in enumerate("0417"):
        x0 = 20 + i * 152
        d.rectangle([x0, 22, x0 + 136, 218], fill=(232, 228, 214) if i < 3 else (176, 34, 26))
        d.text((x0 + 68, 120), ch, font=_font("arialbd.ttf", 170), fill=(18, 18, 20) if i < 3 else (240, 236, 222), anchor="mm")
    _save_decal(im, "w1c_counter")
    # engraved legend strip under the controls (u positions match the control x coordinates)
    W_, H_ = 2136, 120
    im = Image.new("RGB", (W_, H_), (20, 20, 21))
    d = ImageDraw.Draw(im)
    for u, s in ((0.098, "FUNCTION"), (0.268, "REC"), (0.370, "PLAY"), (0.472, "MON"), (0.600, "VOLUME"), (0.719, "PWR"),
                 (0.821, "MIC"), (0.923, "PHONES")):
        d.text((u * W_, H_ / 2), s, font=_font("arialbd.ttf", 62), fill=(226, 222, 206), anchor="mm")
    _save_decal(im, "w1c_legend_deck", blur=0.8)
    # data plate
    im = Image.new("RGB", (840, 270), (18, 18, 19))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, 830, 260], outline=(214, 210, 196), width=6)
    _lines(d, [("RECORDER - REPRODUCER,  SOUND", 46), ("RD - 9 / CID", 74), ("SER. No. 0417     24 V DC / 115 V AC", 34)],
           840, 26, 244, (214, 210, 196), "arialbd.ttf")
    _save_decal(im, "w1c_plate_deck")
    # manila evidence tag
    W_, H_ = 440, 800
    im = Image.new("RGB", (W_, H_), (206, 172, 112))
    d = ImageDraw.Draw(im)
    d.ellipse([W_ / 2 - 30, 34, W_ / 2 + 30, 94], fill=(40, 32, 22))
    d.rectangle([24, 130, W_ - 24, 250], fill=(150, 26, 20))
    d.text((W_ / 2, 190), "EVIDENCE", font=_font("arialbd.ttf", 74), fill=(236, 226, 200), anchor="mm")
    ink = (40, 36, 34)
    for i, (lab, val) in enumerate((("CASE No.", "77-0413"), ("ITEM", "6  TAPE"), ("DATE", "11 NOV"), ("AGENT", "REYES"))):
        y = 330 + i * 112
        d.text((34, y - 26), lab, font=_font("arialbd.ttf", 30), fill=ink, anchor="lm")
        d.text((44, y + 22), val, font=_font("courbd.ttf", 54), fill=(28, 34, 92), anchor="lm")
        d.line([30, y + 56, W_ - 30, y + 56], fill=ink, width=3)
    _save_decal(im, "w1c_tag_evidence")
    # instruction card in the lid
    W_, H_ = 1200, 720
    im = Image.new("RGB", (W_, H_), (222, 212, 180))
    d = ImageDraw.Draw(im)
    d.rectangle([16, 16, W_ - 16, H_ - 16], outline=ink, width=6)
    d.text((W_ / 2, 70), "OPERATING  INSTRUCTIONS", font=_font("arialbd.ttf", 56), fill=ink, anchor="mm")
    d.line([40, 118, W_ - 40, 118], fill=ink, width=4)
    steps = ["1.  SEAT SUPPLY REEL ON LEFT SPINDLE.", "2.  THREAD TAPE PAST HEADS, OXIDE IN.", "3.  FUNCTION TO PLAY.  SET VOLUME.",
             "4.  LOG COUNTER READING ON TAG.", "5.  REWIND BEFORE STOWING."]
    for i, s in enumerate(steps):
        d.text((56, 178 + i * 74), s, font=_font("arialbd.ttf", 38), fill=ink, anchor="lm")
    for ccx in (860, 1070):
        d.ellipse([ccx - 78, 250, ccx + 78, 406], outline=ink, width=6)
        d.ellipse([ccx - 16, 312, ccx + 16, 344], fill=ink)
    d.line([782, 328, 800, 470, 1130, 470, 1148, 328], fill=ink, width=5)
    d.rectangle([900, 440, 1030, 476], outline=ink, width=5)
    d.rectangle([40, 568, W_ - 40, 676], outline=(150, 26, 20), width=6)
    d.text((W_ / 2, 622), "EVIDENCE  —  DO NOT ERASE.  RECORD LOCKOUT IS WIRED.", font=_font("arialbd.ttf", 36),
           fill=(150, 26, 20), anchor="mm")
    _save_decal(im, "w1c_card_deck")
    mask("w1c_st_cid", [("C I D", 250), ("EVIDENCE", 124)], (1200, 464))

    # ---- gun rack
    mask("w1c_st_rack", [("RACK  SMALL  ARMS   M12", 110)], (1700, 160))
    W_, H_ = 560, 800
    im = Image.new("RGB", (W_, H_), (224, 214, 182))
    d = ImageDraw.Draw(im)
    d.rectangle([14, 14, W_ - 14, H_ - 14], outline=ink, width=6)
    d.text((W_ / 2, 66), "ARMS  ROOM", font=_font("arialbd.ttf", 58), fill=ink, anchor="mm")
    d.text((W_ / 2, 128), "WEAPONS CARD", font=_font("arialbd.ttf", 36), fill=ink, anchor="mm")
    d.line([34, 164, W_ - 34, 164], fill=ink, width=4)
    for i in range(6):
        y = 222 + i * 84
        d.text((60, y), str(i + 1), font=_font("courbd.ttf", 50), fill=ink, anchor="mm")
        d.line([34, y + 42, W_ - 34, y + 42], fill=ink, width=3)
        if i in (0, 2, 3):
            d.text((120, y), ("M870  12 GA", "", "M16A2  5.56", "M1  .30")[i], font=_font("courbd.ttf", 40),
                   fill=(28, 34, 92), anchor="lm")
    d.line([92, 164, 92, 222 + 5 * 84 + 42], fill=ink, width=3)
    d.text((W_ / 2, H_ - 62), "LOCK BAR AFTER ISSUE", font=_font("arialbd.ttf", 36), fill=(150, 26, 20), anchor="mm")
    _save_decal(im, "w1c_card_rack")

    # ---- flare chest
    mask("w1c_st_flare", [("SIGNAL KIT  LZ MARKING", 118), ("FLARE  SURFACE  RED   12 EA", 86)], (1860, 400))
    im = Image.new("RGB", (960, 256), (228, 222, 204))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 959, 34], fill=(26, 24, 24))
    d.rectangle([0, 222, 959, 255], fill=(26, 24, 24))
    d.text((480, 96), "FUSEE   RED   15 MIN", font=_font("arialbd.ttf", 78), fill=(26, 24, 24), anchor="mm")
    d.text((480, 176), "STRIKE CAP ON END  -  POINT AWAY FROM FACE", font=_font("arialbd.ttf", 34), fill=(150, 26, 20), anchor="mm")
    _save_decal(im.rotate(90, expand=True), "w1c_flare_label")
    W_, H_ = 1360, 920
    im = Image.new("RGB", (W_, H_), (222, 212, 180))
    d = ImageDraw.Draw(im)
    d.rectangle([18, 18, W_ - 18, H_ - 18], outline=ink, width=7)
    d.text((W_ / 2, 84), "SIGNAL KIT,  LANDING ZONE MARKING", font=_font("arialbd.ttf", 62), fill=ink, anchor="mm")
    d.line([44, 138, W_ - 44, 138], fill=ink, width=5)
    for i, (q, s_) in enumerate((("12 EA", "FUSEE, SURFACE, RED, 15 MIN"), ("1 EA", "LIGHT, MARKER, STROBE"),
                                 ("1 EA", "HANDSET, RADIO, WITH CORD"), ("1 EA", "IGNITER TIN, SPARE CAPS"))):
        y = 212 + i * 92
        d.text((70, y), q, font=_font("courbd.ttf", 50), fill=ink, anchor="lm")
        d.text((290, y), s_, font=_font("courbd.ttf", 50), fill=ink, anchor="lm")
    d.line([44, 568, W_ - 44, 568], fill=ink, width=5)
    d.text((70, 630), "1.  STAND ONE FUSEE IN THE SOCKET, CAP UP.", font=_font("arialbd.ttf", 40), fill=ink, anchor="lm")
    d.text((70, 690), "2.  TWIST OFF CAP.  STRIKE HEAD ON CAP FACE.", font=_font("arialbd.ttf", 40), fill=ink, anchor="lm")
    d.text((70, 750), "3.  STROBE ON.  CALL THE AIRCRAFT IN.", font=_font("arialbd.ttf", 40), fill=ink, anchor="lm")
    d.rectangle([44, 800, W_ - 44, 884], outline=(150, 26, 20), width=6)
    d.text((W_ / 2, 842), "BURNS AT 1600 DEG  -  KEEP CLEAR OF FUEL AND SNOW MELT", font=_font("arialbd.ttf", 36),
           fill=(150, 26, 20), anchor="mm")
    _save_decal(im, "w1c_card_flare")

    def fit_lines(d, lines, w, y0, y1, fill, font_file="georgiab.ttf", margin=60):
        for i, (s_, px) in enumerate(lines):
            while px > 10 and d.textlength(s_, font=_font(font_file, px)) > w - 2 * margin:
                px -= 2
            d.text((w / 2, y0 + (y1 - y0) * (i + 0.5) / len(lines)), s_, font=_font(font_file, px), fill=fill,
                   anchor="mm")

    # ---- incinerator: cast lettering on the lintel (white = raised), brass tag on the steam-jet header
    W_, H_ = 3280, 200
    im = Image.new("RGB", (W_, H_), (0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([12, 12, W_ - 12, H_ - 12], outline=(255, 255, 255), width=12)
    fit_lines(d, [("REFUSE  DESTRUCTOR    ·    No. 2    ·    ASYLUM  PLANT    1931", 120)], W_, 20, H_ - 14,
              (255, 255, 255), margin=70)
    _save_decal(im, "w1c_cast_incin", blur=1.6)
    S = 512
    im = Image.new("RGB", (S, S), BRASS_BG)
    d = ImageDraw.Draw(im)
    d.ellipse([18, 18, S - 18, S - 18], outline=BRASS_FG, width=14)
    d.ellipse([S / 2 - 22, 40, S / 2 + 22, 84], fill=(0, 0, 0))
    fit_lines(d, [("ASYLUM  PLANT", 40), ("JETS", 140), ("BLOWER  STEAM", 42)], S, 120, 410, BRASS_FG, margin=100)
    _save_decal(im, "w1c_tag_jets")

    # ---- turbine: maker's plate, draft-tube vacuum gauge dial, unit stencil
    im = Image.new("RGB", (880, 440), BRASS_BG)
    d = ImageDraw.Draw(im)
    d.rectangle([12, 12, 868, 428], outline=BRASS_FG, width=9)
    d.rectangle([30, 30, 850, 410], outline=BRASS_FG, width=3)
    fit_lines(d, [("MERIDIAN  ELECTRIC  MFG.  CO.", 60), ("HYDRO - ELECTRIC  GENERATOR", 46),
                  ("UNIT  No. 1      600 KW      2300 V", 42), ("3 PH      60 CY      514 R.P.M.      1931", 42)],
              880, 44, 396, BRASS_FG, margin=64)
    _save_decal(im, "w1c_plate_turbine")
    S2, c = 1024, 512
    im = Image.new("RGB", (S2, S2), (228, 220, 196))
    d = ImageDraw.Draw(im)
    d.ellipse([10, 10, S2 - 10, S2 - 10], outline=(26, 24, 22), width=16)
    d.ellipse([46, 46, S2 - 46, S2 - 46], outline=(26, 24, 22), width=5)
    R_ = 392

    def ang(v):
        return math.radians(225.0 - 270.0 * v / 30.0)
    d.arc([c - R_, c - R_, c + R_, c + R_], 135, 405, fill=(26, 24, 22), width=6)
    d.arc([c - R_ + 8, c - R_ + 8, c + R_ - 8, c + R_ - 8], 0, 45, fill=(160, 28, 22), width=20)
    for v in range(31):
        a = ang(v)
        big = v % 5 == 0
        r0 = R_ - (64 if big else 34)
        col = (160, 28, 22) if v >= 25 else (26, 24, 22)
        d.line([c + math.cos(a) * r0, c - math.sin(a) * r0, c + math.cos(a) * (R_ + 4), c - math.sin(a) * (R_ + 4)],
               fill=col, width=12 if big else 5)
        if big:
            d.text((c + math.cos(a) * (R_ - 120), c - math.sin(a) * (R_ - 120)), str(v),
                   font=_font("georgiab.ttf", 78 if v % 10 == 0 else 56), fill=col, anchor="mm")
    d.text((c, 610), "HARTWELL & SONS  ENGINEERS", font=_font("georgia.ttf", 32), fill=(60, 54, 48), anchor="mm")
    d.text((c, 790), "VACUUM", font=_font("georgiab.ttf", 80), fill=(26, 24, 22), anchor="mm")
    d.text((c, 858), "INCHES OF MERCURY", font=_font("georgia.ttf", 40), fill=(26, 24, 22), anchor="mm")
    a = ang(21.0)
    d.line([c - math.cos(a) * 70, c + math.sin(a) * 70, c + math.cos(a) * (R_ - 18), c - math.sin(a) * (R_ - 18)],
           fill=(16, 14, 12), width=16)
    d.ellipse([c - 40, c - 40, c + 40, c + 40], fill=(70, 52, 34), outline=(16, 14, 12), width=6)
    _save_decal(im, "w1c_dial_vacuum", blur=0.8)
    mask("w1c_st_unit", [("UNIT   No. 1", 132)], (1000, 220))
    print("decals written to", DECAL_DIR)


def _glb_read(path):
    raw = open(path, "rb").read()
    jl = struct.unpack_from("<I", raw, 12)[0]
    js = json.loads(raw[20:20 + jl])
    b0 = 20 + jl + 8
    return js, raw[b0:b0 + struct.unpack_from("<I", raw, 20 + jl)[0]]


def _glb_write(path, js, blobs):
    out = bytearray()
    for i, bv in enumerate(js["bufferViews"]):
        while len(out) % 4:
            out += b"\0"
        bv["byteOffset"] = len(out)
        bv["byteLength"] = len(blobs[i])
        out += blobs[i]
    while len(out) % 4:
        out += b"\0"
    js["buffers"][0]["byteLength"] = len(out)
    jb = json.dumps(js, separators=(",", ":")).encode("utf-8")
    jb += b" " * ((4 - len(jb) % 4) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(jb) + 8 + len(out)))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A) + jb)
        f.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def stage_pack(names, argv):
    """Replace the exporter's JPEGs with ones encoded from the lossless bakes, stepping quality down to the budget.
    Normal and ORM maps keep full chroma: their channels are data, not colour."""
    import io
    from PIL import Image
    folder = _opt(argv, "--models", MODELS)
    ladder = [(90, 92, 88), (88, 90, 85), (86, 88, 82), (84, 86, 80), (82, 84, 78), (80, 82, 75), (76, 80, 72),
              (72, 76, 68), (68, 72, 64)]
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            continue
        js, bin_ = _glb_read(path)
        blobs = [bin_[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in js["bufferViews"]]
        srcs = {}
        for img in js.get("images", []):
            png = os.path.join(TEX_DIR, img["name"] + ".png")
            if os.path.isfile(png) and "bufferView" in img:
                srcs[img["bufferView"]] = (img["name"], Image.open(png).convert("RGB"))
        budget = NOTES[name].get("max_kb", 1500) * 1024
        for qa, qn, qo in ladder:
            for bv, (nm, im) in srcs.items():
                buf = io.BytesIO()
                if nm.endswith(("_albedo", "_emissive")):
                    im.save(buf, "JPEG", quality=qa, optimize=True)
                else:
                    im.save(buf, "JPEG", quality=qn if nm.endswith("_normal") else qo, optimize=True, subsampling=0)
                blobs[bv] = buf.getvalue()
            total = sum(len(b) for b in blobs) + 4096
            if total <= budget:
                break
        for img in js.get("images", []):
            if img.get("bufferView") in srcs:
                img["mimeType"] = "image/jpeg"
        _glb_write(path, js, blobs)
        print("PACK %s %.2f MB (albedo q%d, normal q%d, orm q%d, %d maps)" % (
            name, os.path.getsize(path) / 1048576.0, qa, qn, qo, len(srcs)))


def _quat_apply(q, v):
    """Rotate the (n, 3) array v by the glTF quaternion q = [x, y, z, w]."""
    import numpy as np
    x, y, z, w = q
    u = np.array([x, y, z], np.float64)
    t = 2.0 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def _glb_survey(path):
    """Measure a GLB from its own JSON and buffers: per-node pivot, rotation, triangles and the exact bbox."""
    import io
    import numpy as np
    from PIL import Image
    js, bin_ = _glb_read(path)
    nodes, lo, hi, tris_all, verts_all = [], np.full(3, 1e9), np.full(3, -1e9), 0, 0
    for nd in js.get("nodes", []):
        if "mesh" not in nd:
            continue
        t = np.array(nd.get("translation", [0, 0, 0]), np.float64)
        q = nd.get("rotation", [0, 0, 0, 1])
        tris = verts = 0
        nlo, nhi = np.full(3, 1e9), np.full(3, -1e9)
        for prim in js["meshes"][nd["mesh"]]["primitives"]:
            acc = js["accessors"][prim["attributes"]["POSITION"]]
            bv = js["bufferViews"][acc["bufferView"]]
            off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            pos = np.frombuffer(bin_, np.float32, acc["count"] * 3, off).reshape(-1, 3).astype(np.float64)
            w = _quat_apply(q, pos) + t
            nlo, nhi = np.minimum(nlo, w.min(0)), np.maximum(nhi, w.max(0))
            verts += acc["count"]
            tris += (js["accessors"][prim["indices"]]["count"] if "indices" in prim else acc["count"]) // 3
        lo, hi = np.minimum(lo, nlo), np.maximum(hi, nhi)
        tris_all += tris
        verts_all += verts
        s = math.sqrt(max(0.0, 1.0 - min(1.0, q[3] * q[3])))
        ang = 2.0 * math.degrees(math.acos(max(-1.0, min(1.0, q[3]))))
        axis = [round(q[i] / s, 4) for i in range(3)] if s > 1e-6 else [0.0, 1.0, 0.0]
        nodes.append(dict(name=nd.get("name", "?"), pivot=[round(float(v), 4) for v in t],
                          rotation_quat_xyzw=[round(float(v), 5) for v in q], rotation_axis=axis,
                          rotation_deg=round(ang if ang <= 180.0 else ang - 360.0, 2), triangles=tris, vertices=verts,
                          bbox_min=[round(float(v), 4) for v in nlo], bbox_max=[round(float(v), 4) for v in nhi]))
    images = []
    for im in js.get("images", []):
        bv = js["bufferViews"][im["bufferView"]]
        blob = bin_[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        w, h = Image.open(io.BytesIO(blob)).size
        images.append(dict(name=im.get("name", "?"), mime=im.get("mimeType"), w=w, h=h, bytes=len(blob)))
    mats = []
    for m in js.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        mats.append(dict(name=m.get("name"), albedo="baseColorTexture" in pbr, orm="metallicRoughnessTexture" in pbr,
                         normal="normalTexture" in m, occlusion="occlusionTexture" in m,
                         emission="emissiveTexture" in m))
    return dict(nodes=nodes, triangles=tris_all, vertices=verts_all, bbox_min=[round(float(v), 4) for v in lo],
                bbox_max=[round(float(v), 4) for v in hi], size_xyz=[round(float(v), 4) for v in hi - lo],
                images=images, materials=mats)


def stage_sheet(names, argv):
    """hero_props_preview.jpg (studio 3/4 + warm torch close-up of every prop) and props_manifest.json."""
    import datetime
    from PIL import Image, ImageDraw
    folder = _opt(argv, "--models", MODELS)
    rp = os.path.join(WORK, "integrity_report.json")
    integ = json.load(open(rp)) if os.path.isfile(rp) else {}
    vp = os.path.join(RENDER_DIR, "verify_report.json")
    ver = json.load(open(vp)) if os.path.isfile(vp) else {}
    man = dict(generated=datetime.datetime.now().isoformat(timespec="seconds"),
               generator="tools/overnight_blender_props.py (Blender 5.3 + env_props_kit)",
               convention="glTF / Godot: metres, +Y up, front faces +Z. Node pivots are the node origins; animate "
                          "rotation only. bbox / triangles / node pivots are measured from each GLB.",
               preview=PREVIEW, props={})
    survey = {}
    for name in names:
        path = glb_path(name, folder)
        if not os.path.isfile(path):
            continue
        sv = _glb_survey(path)
        survey[name] = sv
        nt = NOTES[name]
        nodes = []
        for n in sv["nodes"]:
            d = dict(n)
            d["animated"] = n["name"] in nt["nodes"]
            if d["animated"]:
                d["notes"] = nt["nodes"][n["name"]]
            nodes.append(d)
        ch = nt.get("collider_hint")
        if ch and ch.get("fit") == "bbox":
            ch = {k: v for k, v in ch.items() if k != "fit"}
            ch["center"] = [round((lo_ + hi_) / 2, 3) for lo_, hi_ in zip(sv["bbox_min"], sv["bbox_max"])]
            ch["size"] = [round(hi_ - lo_, 3) for lo_, hi_ in zip(sv["bbox_min"], sv["bbox_max"])]
        ent = dict(title=nt["title"], path=os.path.relpath(path, REPO).replace("\\", "/"),
                   file_bytes=os.path.getsize(path), file_mb=round(os.path.getsize(path) / 1048576.0, 3),
                   triangles=sv["triangles"], vertices=sv["vertices"], bbox_min=sv["bbox_min"], bbox_max=sv["bbox_max"],
                   size_xyz=sv["size_xyz"], origin=nt.get("origin", ""), pivot=nt["pivot"],
                   animated_nodes=list(nt["nodes"].keys()), nodes=nodes, materials=sv["materials"], textures=sv["images"],
                   anchors=nt["anchors"], placement=nt["placement"], collider_hint=ch,
                   renders=dict(studio=os.path.join(RENDER_DIR, name + "_studio.png"),
                                beam=os.path.join(RENDER_DIR, name + "_beam.png")))
        if name in integ:
            ent["integrity"] = {k: integ[name][k] for k in ("ok", "errors", "warnings") if k in integ[name]}
        if name in ver:
            ent["render_check"] = {k: ver[name][k] for k in ("backfacing_px", "frontfacing_px", "untextured")
                                   if k in ver[name]}
        man["props"][name] = ent
    json.dump(man, open(MANIFEST, "w"), indent=1)
    print("manifest:", MANIFEST)

    # ---- contact sheet: two props per row, each as a studio cell + a torch cell
    cw, ch, head = 640, 480, 70
    rows = (len(names) + 1) // 2
    sheet = Image.new("RGB", (4 * cw, head + rows * ch), (24, 24, 26))
    d = ImageDraw.Draw(sheet)
    d.text((24, head / 2), "DEADCAM: BLACKOUT  -  Wave 1C campaign hero props   |   left: bright studio 3/4   right: "
           "warm bodycam torch in the dark   |   Blender 5.3 Cycles, re-imported GLBs", font=_font("arialbd.ttf", 26),
           fill=(232, 228, 216), anchor="lm")
    for i, name in enumerate(names):
        r, c = divmod(i, 2)
        for j, kind in enumerate(("studio", "beam")):
            p = os.path.join(RENDER_DIR, "%s_%s.png" % (name, kind))
            x0, y0 = (2 * c + j) * cw, head + r * ch
            if os.path.isfile(p):
                sheet.paste(Image.open(p).convert("RGB").resize((cw, ch), Image.LANCZOS), (x0, y0))
            else:
                d.text((x0 + cw / 2, y0 + ch / 2), "missing " + kind, font=_font("arialbd.ttf", 30), fill=(200, 60, 50),
                       anchor="mm")
        if name in survey:
            sv = survey[name]
            lab = "%s   %.2f MB   %s tris   %.2f x %.2f x %.2f m   nodes: %s" % (
                "prop_campaign_%s.glb" % name, os.path.getsize(glb_path(name, folder)) / 1048576.0,
                format(sv["triangles"], ","), sv["size_xyz"][0], sv["size_xyz"][1], sv["size_xyz"][2],
                ", ".join(NOTES[name]["nodes"].keys()))
            x0, y0 = 2 * c * cw, head + r * ch + ch - 34
            ov = Image.new("RGBA", (2 * cw, 34), (0, 0, 0, 150))
            sheet.paste(ov, (x0, y0), ov)
            d.text((x0 + 14, y0 + 17), lab, font=_font("arialbd.ttf", 19), fill=(240, 236, 224), anchor="lm")
    if len(names) % 2:
        x0, y0 = 2 * cw, head + (rows - 1) * ch
        lines = ["Every prop: baked albedo + normal + ORM (<= 1024 px, JPEG, embedded),",
                 "one GLB per prop, named child nodes on their pivots (props_manifest.json).",
                 "Re-import integrity check: integrity_report.json.", "",
                 "Furnace EmberCore also carries an emission map (glTF emissiveTexture)."]
        for k, s_ in enumerate(lines):
            d.text((x0 + 40, y0 + 150 + k * 40), s_, font=_font("arial.ttf", 24), fill=(200, 196, 186), anchor="lm")
    sheet.save(PREVIEW, "JPEG", quality=90, optimize=True)
    print("preview:", PREVIEW, sheet.size)


def stage_all(names, argv):
    """decals -> build -> pack -> verify renders -> re-import inspection -> contact sheet + manifest."""
    py, me = sys.executable, os.path.abspath(__file__)
    out = _opt(argv, "--out", MODELS)
    extra = [a for a in ("--nocache",) if a in argv]
    blender = [BLENDER, "-b", "--factory-startup", "-P", me, "--"]
    for cmd in ([py, me, "decals"], blender + ["build"] + names + ["--out", out] + extra,
                [py, me, "pack"] + names + ["--models", out], blender + ["verify"] + names + ["--models", out],
                blender + ["inspect"] + names + ["--models", out], [py, me, "sheet"] + names + ["--models", out]):
        print(">>", " ".join(cmd[-6:]))
        subprocess.run(cmd, check=True)


def main():
    if IN_BLENDER:
        argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    else:
        argv = sys.argv[1:]
    try:
        sys.stdout.reconfigure(line_buffering=True)
    except Exception:
        pass
    stage = argv[0] if argv else ("build" if IN_BLENDER else "all")
    names = [a for a in argv[1:] if a in PROPS] or list(PROPS)
    if IN_BLENDER:
        {"build": stage_build, "verify": stage_verify, "inspect": stage_inspect}[stage](names, argv)
    elif stage == "decals":
        stage_decals()
    elif stage == "pack":
        stage_pack(names, argv)
    elif stage == "sheet":
        stage_sheet(names, argv)
    elif stage == "all":
        stage_all(names, argv)
    else:
        raise SystemExit("unknown stage: " + stage)


# @@TAIL@@
main()
