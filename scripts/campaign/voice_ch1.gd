extends RefCounted
## Chapter 1 (The Oubliette) spoken lines. Format and playback: see voice_manifest.gd.

const MARLOW := "MARLOW"
const HALLORAN := "HALLORAN // RADIO"
const REYES := "REYES // CAM"
const TURNKEY := "TURNKEY // LOG"

## id: {speaker, text, dur, cue: "breath" | "radio" | "tape"}
const LINES := {
	"c1_record": {"speaker": MARLOW, "cue": "breath", "dur": 5.6, "text": "Camera's recording. The name on it isn't mine. He won't need it."},
	"c1_reyes": {"speaker": MARLOW, "cue": "breath", "dur": 4.8, "text": "Reyes. He fired six. I count four holes in the wall."},
	"c1_breathing": {"speaker": MARLOW, "cue": "breath", "dur": 2.4, "text": "...That one's breathing."},
	"c1_gallery": {"speaker": MARLOW, "cue": "breath", "dur": 4.4, "text": "Burial niches. Some of them were never buried."},
	"c1_latch": {"speaker": MARLOW, "cue": "breath", "dur": 3.6, "text": "Latch is rusted solid. I need something to lever it."},
	"c1_count": {"speaker": MARLOW, "cue": "breath", "dur": 3.0, "text": "Five of them along the wall."},
	"c1_cistern": {"speaker": MARLOW, "cue": "breath", "dur": 3.4, "text": "Water's up. Somebody never made it to the stairs."},
	"c1_takedown": {"speaker": MARLOW, "cue": "breath", "dur": 4.2, "text": "It can't hear me this low. The knife, and it never wakes."},
	"c1_spindle": {"speaker": MARLOW, "cue": "breath", "dur": 4.6, "text": "No handle. The turnkey would have it. His drain runs off the cistern."},
	"c1_lodge": {"speaker": MARLOW, "cue": "breath", "dur": 3.2, "text": "He kept the watch. He's still keeping it."},
	"c1_niche": {"speaker": MARLOW, "cue": "breath", "dur": 3.6, "text": "That's the cell block. Through the back of a grave."},
	"c1_crowbar": {"speaker": MARLOW, "cue": "breath", "dur": 3.8, "text": "Somebody wedged this iron bar in the frame. Enough leverage to pry a rusted latch."},
	"c1_scare": {"speaker": MARLOW, "cue": "breath", "dur": 3.4, "text": "That one was by the door when I came in."},
	"c1_pried": {"speaker": MARLOW, "cue": "breath", "dur": 2.6, "text": "Everything down here heard that."},
	"c1_gate": {"speaker": MARLOW, "cue": "breath", "dur": 4.6, "text": "Lift's past the gate. Counterweighted. I'll have to crank it."},
	"c1_behind": {"speaker": MARLOW, "cue": "breath", "dur": 2.0, "text": "Behind me."},
	"c1_open": {"speaker": MARLOW, "cue": "breath", "dur": 2.2, "text": "It's up. Go. Go."},
	"c1_halloran": {"speaker": HALLORAN, "cue": "radio", "dur": 7.4, "text": "You're doing fine. Two more levels. Don't look in the rooms, just the stairs."},
	# Optional recorded clips
	"c1_clip_a": {"speaker": REYES, "cue": "tape", "dur": 7.0, "text": "Unit four, log. Cell block's quiet. They sleep sitting up down here, under sheets."},
	"c1_clip_b": {"speaker": REYES, "cue": "tape", "dur": 6.8, "text": "Don't keep the light on them. Sweep it and move. Hold it, and they get up."},
	"c1_clip_c": {"speaker": TURNKEY, "cue": "tape", "dur": 9.6, "text": "Command sealed B-two at oh-three hundred. Welded it from above. They said the sheets would keep them quiet. They left us down here with them."},
}
