extends SceneTree
## Bakes one navigation mesh per story-campaign chapter into assets/baked/campaign/ (each chapter names its own file).
## The Horde mesh (assets/baked/navmesh.res) is never touched. Re-run after any change to a chapter's collision:
##   godot --path . --script tools/bake_campaign_nav.gd                          every registered chapter
##   godot --path . --script tools/bake_campaign_nav.gd -- --chapter ch2_cellblock    only the named one(s)


## The chapter ids named with --chapter (repeatable, or comma separated), else every registered chapter.
func _wanted() -> Array:
	var args := OS.get_cmdline_user_args()
	var out: Array = []
	for i in args.size():
		var a := str(args[i])
		if a == "--chapter" and i + 1 < args.size():
			out.append_array(str(args[i + 1]).split(",", false))
		elif a.begins_with("--chapter="):
			out.append_array(a.trim_prefix("--chapter=").split(",", false))
	return out if not out.is_empty() else ChapterDef.ids()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	GameManager.boot_mode = "campaign"
	var gm: GameManager = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	gm.deterministic_mode = true
	root.add_child(gm)
	current_scene = gm
	for _i in range(6):
		await process_frame
	var booted := gm.world as CampaignWorld
	if booted == null:
		push_error("Campaign world failed to build")
		quit(1)
		return
	var failed := 0
	for chapter_id: String in _wanted():
		if not ChapterDef.has(chapter_id):
			push_error("Unknown chapter %s (registered: %s)" % [chapter_id, ", ".join(ChapterDef.ids())])
			failed += 1
			continue
		var w := booted
		if chapter_id != booted.chapter_id:
			# Any other chapter than the booted one: build its geometry off to the side, bake, and drop it again
			w = CampaignWorld.new()
			w.chapter_id = chapter_id
			gm.add_child(w)
			w.build_world()
			await process_frame
		var path := w.chapter.nav_path()
		var t0 := Time.get_ticks_msec()
		var nm := w.bake_navigation_mesh()
		var ms := Time.get_ticks_msec() - t0
		var polys := nm.get_polygon_count()
		print("CAMPAIGN_NAV_BAKE chapter=", chapter_id, " polygons=", polys, " vertices=", nm.get_vertices().size(), " ms=", ms,
				" sig=", nm.get_meta("geo_sig", 0))
		if polys == 0 or path == "":
			push_error("Navigation bake produced nothing usable for %s" % chapter_id)
			failed += 1
		else:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
			var err := ResourceSaver.save(nm, path, ResourceSaver.FLAG_COMPRESS)
			print("CAMPAIGN_NAV_SAVED ", path, " err=", err, " bytes=", FileAccess.get_file_as_bytes(path).size())
			if err != OK:
				failed += 1
		if w != booted:
			w.queue_free()
	quit(0 if failed == 0 else 3)
