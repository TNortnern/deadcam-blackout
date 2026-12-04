extends RefCounted
class_name VoiceManifest
## Every spoken line of the campaign, merged from one module per chapter (voice_chN.gd, owned by that chapter): who says
## it, the subtitle, how long it stays up without audio, and the one short OGG (10 s or less) that voices it. Dropping a
## file at `ogg` is all it takes: CampaignVoice plays it and times the subtitle to its length; until then a radio click /
## breath placeholder plays. Radio filtering is baked into the files (web sample playback gets no bus effects).
##
## A module is a script with `const LINES := {id: {speaker, text, dur, cue}}`. Line ids start with the chapter's prefix
## ("c2_"), so modules never collide.

const DIR := "res://assets/audio/campaign/vo/"
const MARLOW := "MARLOW"
const HALLORAN := "HALLORAN // RADIO"
const REYES := "REYES // CAM"
const TURNKEY := "TURNKEY // LOG"

## Chapter number -> its module. A new chapter adds one line here.
const MODULES := {
	1: preload("res://scripts/campaign/voice_ch1.gd"),
	2: preload("res://scripts/campaign/voice_ch2.gd"),
	3: preload("res://scripts/campaign/voice_ch3.gd"),
	4: preload("res://scripts/campaign/voice_ch4.gd"),
	5: preload("res://scripts/campaign/voice_ch5.gd"),
}

static var LINES: Dictionary = _merged()


static func _merged() -> Dictionary:
	var out := {}
	for number: int in MODULES:
		var lines: Dictionary = (MODULES[number] as GDScript).get_script_constant_map().get("LINES", {})
		for id: String in lines:
			if out.has(id):
				push_warning("Voice line %s is defined twice" % id)
			out[id] = lines[id]
	return out


## The line ids of one chapter's module (what the loader registers behind that chapter's black screen).
static func ids_of(chapter_number: int) -> Array:
	if not MODULES.has(chapter_number):
		return []
	return ((MODULES[chapter_number] as GDScript).get_script_constant_map().get("LINES", {}) as Dictionary).keys()


static func ogg_path(line_id: String) -> String:
	return DIR + line_id + ".ogg"
