extends SmokeTest
## The lore glossary (lines/glossary.txt): every entry is whole, has its still if it says so, opens on something the game really
## sets, and fits its page. A new run knows only Pip and where he came from, and meeting somebody opens their entry.

const TALKS := "res://lines/story_3d.txt"
## Shelves whose entries are people, so each needs a still. The woman's face is never shown.
const NO_STILL := ["the_woman"]
## The second answer to each of Nanny Thrupp's questions (docs/recipes/her-canon.md)
const OTHER_ANSWERS := ["tale_king_villain", "tale_folk_us", "tale_moth_hill", "tale_tidesend_crab"]


func _exit_tree() -> void:
	GameState.reset()
	PrivateFilm.hers = null


func test_entries_are_whole() -> void:
	var ids := {}
	for e in Glossary.entries():
		var id: String = e["id"]
		check(not ids.has(id), "%s is there twice" % id)
		ids[id] = true
		check(e["name"] != "" and e["who"] != "" and e["group"] != "" and e["source"] != "", "%s lacks a name, who, group or source" % id)
		check(e["shelf"] in Glossary.SHELVES, "%s is on no shelf: '%s'" % [id, e["shelf"]])
		check(not (e["text"] as Array).is_empty() and e["text"][0]["when"] == "", "%s has nothing to say when it opens" % id)
		check(e["picture"] == "" or Glossary.picture_of(e) != null, "%s's picture '%s' isn't there" % [id, e["picture"]])
		check(e["shelf"] != "people" or e["picture"] != "" or id in NO_STILL, "%s is somebody and has no still" % id)
		check(e["shelf"] != Glossary.EXTRAS or (e["when"] as Array).is_empty(), "%s is an extra with a when:" % id)
	check(ids.size() > 50, "only %d entries" % ids.size())


func test_checks_are_real() -> void:
	var said := _all_words()
	for e in Glossary.entries():
		var checks: Array[String] = []
		for way: String in e["when"]:
			checks.append(way)
		for part: Dictionary in e["text"]:
			checks.append(part["when"])
		for joined in checks:
			for one in joined.split("+", false):
				_check_one(e["id"], one.strip_edges().trim_prefix("!"), said)


func test_met_people_open() -> void:
	GameState.reset()
	check(Glossary.on_shelf("people").filter(Glossary.is_open).map(_id) == ["pip"], "a new run knows more people than Pip")
	GameState.set_npc_flag("fennick_glissade", "met")
	var fennick := _entry("fennick")
	check(Glossary.is_open(fennick), "meeting Fennick didn't open him")
	check(Glossary.is_open(_entry("king_mothrag")), "Fennick's symphony didn't open King Mothrag")
	var before := Glossary.text_of(fennick).size()
	GameState.set_flag("band_tuned", true)
	check(Glossary.text_of(fennick).size() == before + 1, "tuning the band added nothing to Fennick")
	GameState.set_flag("beat:pr_fairy_and_frog", true)
	check(Glossary.is_open(_entry("mistle")), "a Prologue scene didn't open Mistle")
	GameState.set_flag("cutscene:general_glimpse", true)
	check(Glossary.is_open(_entry("the_general")), "the cutaway didn't open the general")


func test_extras_wait() -> void:
	PrivateFilm.hers = true
	check((Glossary.EXTRAS in Glossary.shelves()) == PrivateFilm.extras_open(), "the extras shelf doesn't go with the title's Extras")
	PrivateFilm.hers = false
	check(Glossary.EXTRAS in Glossary.shelves(), "the extras shelf is shut in our own copy")


func test_panel() -> void:
	GameState.reset()
	PrivateFilm.hers = false
	var panel := GlossaryPanel.open(get_tree())
	await get_tree().process_frame
	check(get_tree().paused, "the game goes on behind the glossary")
	check(panel.shown.size() == 1 + Glossary.UNKNOWNS, "a new run's list is %d long" % panel.shown.size())
	panel.choose(1)
	panel._on_moved(Vector2i.LEFT, false)
	check(panel.shelf == Glossary.EXTRAS, "left from the first shelf doesn't go round to the last")
	panel.choose(panel.shown.size() - 1)
	await get_tree().process_frame
	panel.close()
	check(not get_tree().paused, "closing the glossary left the game paused")


## With everything he could ever learn in it, no entry runs off the bottom of its page.
func test_entries_fit() -> void:
	for e in Glossary.entries():
		var full := e.duplicate(true)
		for part: Dictionary in full["text"]:
			if part["when"].get_slice(":", 1) in OTHER_ANSWERS:   # never there together with the answer before it, which is as long
				part["text"] = ""
			part["when"] = ""
		full["text"] = (full["text"] as Array).filter(func(part: Dictionary) -> bool: return part["text"] != "")
		var box := VBoxContainer.new()
		box.theme = UIStyle.menu_theme()
		box.add_theme_constant_override("separation", 16)
		box.size.x = GlossaryPanel.TEXT_WIDTH
		add_child(box)
		GlossaryPanel.fill(box, full)
		await get_tree().process_frame
		await get_tree().process_frame
		var tall := box.get_combined_minimum_size().y
		check(tall <= GlossaryPanel.DETAIL_HEIGHT, "%s is %d px too long for its page" % [e["id"], tall - GlossaryPanel.DETAIL_HEIGHT])
		box.queue_free()


func _check_one(id: String, one: String, said: String) -> void:
	var kind := one.get_slice(":", 0)
	var arg := one.get_slice(":", 1)
	match kind:
		"":
			pass
		"flag", "item":
			check(RegEx.create_from_string("\\b%s\\b" % arg).search(said) != null, "%s waits for the %s '%s', which nothing sets" % [id, kind, arg])
		"met", "talked", "woken":
			check(said.contains("== npc %s\n" % arg), "%s waits for '%s', who isn't in %s" % [id, arg, TALKS])
		"ch", "beat", "seen", "quest":
			check(said.contains("== %s\n" % arg.trim_suffix("_done")), "%s waits for %s '%s', which there isn't" % [id, kind, arg])
		_:
			check(false, "%s has a check nobody knows: '%s'" % [id, one])


## Every lines file but this one, and every script: where a flag would have to be named.
func _all_words() -> String:
	var out := PackedStringArray()
	for folder: String in ["res://lines", "res://scripts", "res://scripts/rooms"]:
		for f in DirAccess.get_files_at(folder):
			if (f.ends_with(".txt") or f.ends_with(".gd")) and f != "glossary.txt":
				out.append(FileAccess.get_file_as_string(folder.path_join(f)))
	return "\n".join(out)


func _entry(id: String) -> Dictionary:
	for e in Glossary.entries():
		if e["id"] == id:
			return e
	check(false, "no entry called %s" % id)
	return {}


func _id(e: Dictionary) -> String:
	return e["id"]
