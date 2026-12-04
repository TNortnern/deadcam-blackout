extends RefCounted
class_name CampaignCheckpoint
## The campaign's one save file (user://campaign_save.json): the last checkpoint reached. Death and an app restart both
## resume from it; finishing a chapter marks it completed (with the kit carried out of it), so the next deploy starts the
## following chapter with that kit.

const PATH := "user://campaign_save.json"
const VERSION := 1


static func write(data: Dictionary) -> bool:
	var out := data.duplicate(true)
	out["version"] = VERSION
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Campaign save could not be written (%s)" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	return true


## The raw save, or {} when there is none or it is unreadable.
static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var txt := FileAccess.get_file_as_string(PATH)
	var json := JSON.new()
	if json.parse(txt) != OK or not (json.data is Dictionary):
		return {}
	var d: Dictionary = json.data
	if int(d.get("version", 0)) != VERSION:
		return {}
	return d


## A resumable checkpoint of `chapter_id`, or {}.
static func resumable(chapter_id: String) -> Dictionary:
	var d := read()
	if d.is_empty() or str(d.get("chapter", "")) != chapter_id or bool(d.get("completed", false)):
		return {}
	if not (d.get("pos") is Array) or (d["pos"] as Array).size() != 3 or not (d.get("loadout") is Dictionary):
		return {}
	return d


## The chapter the next deploy belongs to: the saved one while it is unfinished, the one after it once it is finished
## (the first again after the last), and `fallback` (or the first) with no save at all.
static func boot_chapter(fallback := "") -> String:
	var d := read()
	var id := str(d.get("chapter", ""))
	if not ChapterDef.has(id):
		return fallback if fallback != "" else ChapterDef.first_id()
	if not bool(d.get("completed", false)):
		return id
	var next := ChapterDef.create(id).next_chapter()
	return next if ChapterDef.has(next) else ChapterDef.first_id()


## The kit carried into `chapter_id` by finishing the one before it, or {}.
static func carry_into(chapter_id: String) -> Dictionary:
	var d := read()
	if not bool(d.get("completed", false)) or not ChapterDef.has(str(d.get("chapter", ""))):
		return {}
	if ChapterDef.create(str(d["chapter"])).next_chapter() != chapter_id or not (d.get("carry") is Dictionary):
		return {}
	return d["carry"]


static func clear() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
