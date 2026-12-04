extends RefCounted
## Chapter 5 (Surface) spoken lines. Owned by the Chapter 5 author. Ids start with "c5_".

const MARLOW := "MARLOW"
const HALLORAN := "HALLORAN // RADIO"
const REYES := "REYES // CAM"
const DOSSIER := "BLACKOUT // DOSSIER"
const RESCUE := "DUSTOFF 2-6 // RADIO"

## id: {speaker, text, dur, cue: "breath" | "radio" | "tape"}
const LINES := {
	# airlock: the confrontation
	"c5_arrive": {"speaker": MARLOW, "cue": "breath", "dur": 3.6,
			"text": "Surface level. Real air. I can smell snow."},
	"c5_halloran_welcome": {"speaker": HALLORAN, "cue": "radio", "dur": 5.6,
			"text": "You made it up, Marlow. Good work. Hand me that bodycam and we all go home."},
	"c5_confront": {"speaker": MARLOW, "cue": "breath", "dur": 6.8,
			"text": "I heard Reyes. You sealed the unit in with them. You gave the order, Halloran."},
	"c5_halloran_mask": {"speaker": HALLORAN, "cue": "radio", "dur": 6.6,
			"text": "Then you heard too much. Outer sally port is locked. This facility is now sealed."},
	# armory and the commanding officer's office
	"c5_armory": {"speaker": MARLOW, "cue": "breath", "dur": 4.4,
			"text": "Fort armory. Whoever left in a hurry left the good stuff."},
	"c5_m16": {"speaker": MARLOW, "cue": "breath", "dur": 3.4,
			"text": "M16. Reflex sight. Now we're talking."},
	"c5_dossier": {"speaker": DOSSIER, "cue": "tape", "dur": 7.8,
			"text": "Project Blackout, final order. No survivors, no record. The Warden holds the gate."},
	"c5_dossier_marlow": {"speaker": MARLOW, "cue": "breath", "dur": 4.8,
			"text": "No record. Too bad for you, Colonel. I'm wearing one."},
	"c5_garand": {"speaker": MARLOW, "cue": "breath", "dur": 4.2,
			"text": "Honor guard Garand. Eight rounds, and it still rings."},
	# courtyard and kennels
	"c5_outside": {"speaker": MARLOW, "cue": "breath", "dur": 4.6,
			"text": "Moonlight. Snow. Never thought I'd miss being this cold."},
	"c5_kennels": {"speaker": MARLOW, "cue": "breath", "dur": 3.8,
			"text": "Kennel gates are open. The dogs are loose!"},
	# sally port, MG nest and the override
	"c5_sally": {"speaker": MARLOW, "cue": "breath", "dur": 5.0,
			"text": "There's the sally port. Gate controls will be up in the gatehouse."},
	"c5_m249": {"speaker": MARLOW, "cue": "breath", "dur": 3.4,
			"text": "Squad automatic. A hundred in the box."},
	"c5_override": {"speaker": HALLORAN, "cue": "radio", "dur": 5.8,
			"text": "You want that gate open? Fine. Meet what's been waiting behind it."},
	"c5_brute": {"speaker": MARLOW, "cue": "breath", "dur": 3.8,
			"text": "Brute! Hit the tank on its back!"},
	# frozen landing zone: the extraction holdout
	"c5_lz": {"speaker": RESCUE, "cue": "radio", "dur": 6.8,
			"text": "Any station, Dustoff two-six. We can't land blind. Light your beacon and we'll come."},
	"c5_flare_lit": {"speaker": RESCUE, "cue": "radio", "dur": 6.2,
			"text": "Dustoff has your flare. Sixty seconds out. Hold that landing zone."},
	"c5_spitters": {"speaker": MARLOW, "cue": "breath", "dur": 3.8,
			"text": "Spitters and shooters in the tree line!"},
	"c5_warden": {"speaker": HALLORAN, "cue": "radio", "dur": 5.4,
			"text": "Warden, the gate is yours. Nobody leaves Fort Blackwood."},
	"c5_final_push": {"speaker": RESCUE, "cue": "radio", "dur": 5.0,
			"text": "Twenty seconds. We see movement all over you. Dig in!"},
	"c5_warden_down": {"speaker": MARLOW, "cue": "breath", "dur": 4.4,
			"text": "Your Warden's down, Colonel! Who holds your gate now?"},
	"c5_evac_inbound": {"speaker": RESCUE, "cue": "radio", "dur": 4.6,
			"text": "Dustoff on final. Get to the flare, we're taking you out!"},
	# over black
	"c5_finale_upload": {"speaker": REYES, "cue": "tape", "dur": 7.2,
			"text": "This is Reyes, Unit Four. If you're hearing this, someone carried it out. Tell them."},
}
