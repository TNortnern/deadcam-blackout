extends RefCounted
## Chapter 3 (Cold Storage) spoken lines. Owned by the Chapter 3 author. Ids start with "c3_".

const MARLOW := "MARLOW"
const HALLORAN := "HALLORAN // RADIO"
const FACILITY := "FACILITY // PA"
const LAB_LOG := "LAB // LOG"

## id: {speaker, text, dur, cue: "breath" | "radio" | "tape"}
const LINES := {
	"c3_arrive": {"speaker": MARLOW, "cue": "breath", "dur": 2.8, "text": "Cold. They kept the dead cold down here."},
	"c3_halloran_issue": {"speaker": HALLORAN, "cue": "radio", "dur": 5.2,
			"text": "Escort team went down with restraint kit. Shock grenades. For the patients, they said."},
	"c3_escort": {"speaker": MARLOW, "cue": "breath", "dur": 4.6,
			"text": "CBRN escort. Mask still on. He never even got the gate open."},
	"c3_mp5": {"speaker": MARLOW, "cue": "breath", "dur": 3.4,
			"text": "No suppressor. Fire this and the whole floor hears it."},
	"c3_ward_first": {"speaker": MARLOW, "cue": "breath", "dur": 4.4,
			"text": "Bags. Rows of them. And the ones sitting up have sheets over their heads."},
	"c3_airlock_dead": {"speaker": MARLOW, "cue": "breath", "dur": 4.8,
			"text": "Airlock is dead. Two breakers feed it: autopsy to the west, bio lab to the east."},
	"c3_tape_1887": {"speaker": LAB_LOG, "cue": "tape", "dur": 7.4,
			"text": "Eighteen eighty-seven. Sleeping sickness. The prison sealed them in the vaults still breathing."},
	"c3_tape_power": {"speaker": LAB_LOG, "cue": "tape", "dur": 6.8,
			"text": "Light wakes them. Noise wakes them. So Command cut the power to B-two and called it treatment."},
	"c3_spitter": {"speaker": MARLOW, "cue": "breath", "dur": 3.6,
			"text": "Something in the washbay. It's breathing wet."},
	"c3_pa_morning": {"speaker": FACILITY, "cue": "radio", "dur": 6.0,
			"text": "Good morning, Ward Two. Lights on. Please remain in your beds."},
	"c3_tubes": {"speaker": MARLOW, "cue": "breath", "dur": 4.0,
			"text": "They're getting up. The tubes. Shoot the tubes!"},
	"c3_dark_again": {"speaker": MARLOW, "cue": "breath", "dur": 4.2,
			"text": "Dark again. Stand still. Let them forget you're here."},
	"c3_biolab_first": {"speaker": MARLOW, "cue": "breath", "dur": 4.8,
			"text": "Tanks. Whatever they grew in these, some of it got out."},
	"c3_exploder": {"speaker": HALLORAN, "cue": "radio", "dur": 5.0,
			"text": "The swollen ones burst. Drop them from range, never at your feet."},
	"c3_breaker_b": {"speaker": FACILITY, "cue": "radio", "dur": 4.6,
			"text": "Decontamination circuit restored. Thank you for your cooperation."},
	"c3_need_b": {"speaker": MARLOW, "cue": "breath", "dur": 4.2,
			"text": "Half the board. The airlock still wants the bio lab breaker."},
	"c3_purge_start": {"speaker": FACILITY, "cue": "radio", "dur": 5.8,
			"text": "Purge cycle initiated. Forty-five seconds. The outer door is now sealed."},
	"c3_purge_hold": {"speaker": HALLORAN, "cue": "radio", "dur": 4.8,
			"text": "You've got company in there with you. Shock them and keep moving."},
	"c3_purge_half": {"speaker": FACILITY, "cue": "radio", "dur": 4.8,
			"text": "Halfway. Subjects are reminded not to leave the chamber."},
	"c3_purge_done": {"speaker": FACILITY, "cue": "radio", "dur": 4.4,
			"text": "Subject is clean. You may proceed to Generator Plant."},
	"c3_chute": {"speaker": MARLOW, "cue": "breath", "dur": 4.4,
			"text": "Heat. Something big is still turning down there."},
	"c3_lift_down": {"speaker": HALLORAN, "cue": "radio", "dur": 5.6,
			"text": "B-one is the plant. If those turbines are running, somebody left them running."},
}
