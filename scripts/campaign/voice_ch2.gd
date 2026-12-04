extends RefCounted
## Chapter 2 (Cellblock B) spoken lines. Owned by the Chapter 2 author. Ids start with "c2_".
## Format and playback: see voice_manifest.gd.

const MARLOW := "MARLOW"
const HALLORAN := "HALLORAN // RADIO"
const FACILITY := "FACILITY // PA"
const INTERROGATOR := "INTERROGATOR // TAPE"
const REYES_TAPE := "REYES // TAPE"

## id: {speaker, text, dur, cue: "breath" | "radio" | "tape"}
const LINES := {
	"c2_arrive": {"speaker": MARLOW, "cue": "breath", "dur": 4.6, "text": "Cellblock B. The lamps are dead. Only the red ones still turn."},
	"c2_checkin": {"speaker": HALLORAN, "cue": "radio", "dur": 7.6, "text": "Marlow, Halloran. Down there they hunt by ear. Walk. Don't run, and don't shoot."},
	"c2_block": {"speaker": MARLOW, "cue": "breath", "dur": 4.2, "text": "Cells on both sides. Some of those sheets are breathing."},
	"c2_screamer": {"speaker": MARLOW, "cue": "breath", "dur": 4.8, "text": "One standing in the middle. If it opens its mouth, they all get up."},
	"c2_flood": {"speaker": MARLOW, "cue": "breath", "dur": 3.6, "text": "Side drain's flooded. Go slow and it stays quiet."},
	"c2_alarm": {"speaker": MARLOW, "cue": "breath", "dur": 3.0, "text": "It's screaming. The cells are opening up."},
	"c2_interrog": {"speaker": MARLOW, "cue": "breath", "dur": 4.4, "text": "Interrogation. Two rooms and a glass walk, so they could watch."},
	# The evidence tape, played in order
	"c2_tape_a": {"speaker": INTERROGATOR, "cue": "tape", "dur": 6.8, "text": "Corporal Reyes. You copied the sedation logs. Who else has seen them?"},
	"c2_tape_b": {"speaker": REYES_TAPE, "cue": "tape", "dur": 8.6, "text": "You're putting live people under those sheets. I filmed it. You won't get all the copies."},
	"c2_tape_marlow": {"speaker": MARLOW, "cue": "breath", "dur": 4.8, "text": "He wasn't running. He was getting it out. That's what this camera's for."},
	"c2_cabinet": {"speaker": MARLOW, "cue": "breath", "dur": 5.2, "text": "Fire axe behind glass. Break it and they'll hear. A latch that small has a key."},
	"c2_glass": {"speaker": MARLOW, "cue": "breath", "dur": 2.4, "text": "Glass. That carried."},
	"c2_sergeant": {"speaker": MARLOW, "cue": "breath", "dur": 5.0, "text": "Booth sergeant. Asleep on the keys. Light off before I reach for them."},
	"c2_sarge_wakes": {"speaker": MARLOW, "cue": "breath", "dur": 2.2, "text": "No, no. He's up!"},
	"c2_keys": {"speaker": MARLOW, "cue": "breath", "dur": 4.8, "text": "Got them. Gun rack, bulkhead, and a hatch for the pipe run."},
	"c2_pa_lockdown": {"speaker": FACILITY, "cue": "radio", "dur": 6.2, "text": "Attention. B-two bulkhead released. Containment breach, Cellblock B."},
	"c2_run": {"speaker": MARLOW, "cue": "breath", "dur": 2.6, "text": "So much for quiet. Move."},
	"c2_pipe": {"speaker": MARLOW, "cue": "breath", "dur": 3.8, "text": "Maintenance run. On my knees, and nobody the wiser."},
	"c2_airlock": {"speaker": MARLOW, "cue": "breath", "dur": 3.6, "text": "Lift airlock. Get in and seal it behind me."},
	"c2_halloran_end": {"speaker": HALLORAN, "cue": "radio", "dur": 8.2, "text": "Cold storage is under you, Marlow. Whatever Reyes filmed, that's where it started."},
}
