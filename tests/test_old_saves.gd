extends SmokeTest
## A game saved on the version the player was given (tools/world_rules/given.json) opens in this one, with everything still in it, and the story
## goes on from where it was or further, never back. docs/recipes/world-rules.md, "Before an update".
## Real saves are tried as well wherever a copy of one is kept: ../kept-assets/old-saves/, which is outside the public repo.

const GIVEN := "res://tools/world_rules/given.json"
const TRY := "user://old_saves_test/"
const REAL := "../kept-assets/old-saves/"
const WICKWATER := "res://scenes/wickwater_3d.tscn"

var _folder_was := ""


func _enter_tree() -> void:
	_folder_was = SaveGame.folder
	SaveGame.folder = TRY
	DirAccess.make_dir_recursive_absolute(TRY)


func _exit_tree() -> void:
	SaveGame.clear_all()
	SaveGame.folder = _folder_was
	GameState.reset()


func test_a_save_from_every_chapter_she_has() -> void:
	var given: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GIVEN))
	var chapters: Array = given["chapters"]
	check(chapters.size() > 5, "given.json has no chapters")
	for at in chapters.size():
		_write(given, at)
		check(SaveGame.restore(1) == WICKWATER, "a save in %s doesn't load" % chapters[at])
		var now := String(StorySpine.current().get("id", ""))
		var behind: Array = chapters.slice(0, at)
		check(not behind.has(now) and now != "", "a save in %s opens in %s" % [chapters[at], now if now != "" else "no chapter at all"])
		for c in StorySpine.chapters():   # nothing new has opened behind her
			if c["id"] == chapters[at]:
				break
			check(StorySpine.is_done(c["id"]), "a save in %s has %s still to do" % [chapters[at], c["id"]])
		for item: String in given["items"]:
			check(GameState.item_count(item) == 1, "a save in %s lost %s" % [chapters[at], item])
		for q: String in _mains(behind):
			check(QuestLog.is_done(q), "a save in %s has to do %s again" % [chapters[at], q])


func test_her_own_saves() -> void:
	var folder := ProjectSettings.globalize_path("res://").path_join(REAL)
	var found := DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
	for file in found:
		if file.get_extension() != "cfg":
			continue
		SaveGame.clear_all()
		DirAccess.copy_absolute(folder.path_join(file), SaveGame.path(1))
		var was := ConfigFile.new()
		was.load(folder.path_join(file))
		check(SaveGame.restore(1) != "", "%s doesn't load" % file)
		var had: Dictionary = was.get_value("run", "inventory", {})
		for item: String in had:
			check(GameState.item_count(item) == int(had[item]), "%s lost %s" % [file, item])
		check(GameState.pebbles == int(was.get_value("run", "pebbles", 0)), "%s has other pebbles" % file)
		var flags: Dictionary = was.get_value("run", "flags", {})
		for c in StorySpine.chapters():
			if flags.get("ch:" + String(c["id"])) == true and flags.get("ch:%s_done" % c["id"]) != true:
				break   # where she was
			if flags.get("ch:%s_done" % c["id"]) != true:
				check(not StorySpine.is_open(c["id"]), "%s is pulled back to %s" % [file, c["id"]])


func _mains(chapters: Array) -> Array:
	var out := []
	for id: String in chapters:
		out.append_array(StorySpine.chapter(id).get("main", []))
	return out


## As the Christmas game wrote it: no `towns`, which came later.
func _write(given: Dictionary, at: int) -> void:
	var flags := {"lm_welcomed": true, "firefly_joined": true}
	var quests := {}
	for i in at:
		var id: String = given["chapters"][i]
		flags["ch:" + id] = true
		flags["ch:%s_done" % id] = true
		for q: String in _mains([id]):
			quests[q] = {"status": "done", "steps": [], "order": quests.size()}
	flags["ch:" + String(given["chapters"][at])] = true
	var inventory := {}
	for item: String in given["items"]:
		inventory[item] = 1
	var run := {"flags": flags, "inventory": inventory, "visited": [WICKWATER], "woken": [], "npcs": {}, "quests": quests, "play_seconds": 5400.0,
			"pebbles": 120, "party": ["pip"], "party_stats": {}}
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", 1)
	cfg.set_value("save", "screen", WICKWATER)
	cfg.set_value("save", "run_keys", run.size())
	cfg.set_value("pip", "position", Vector3(1, 0, 1))
	cfg.set_value("pip", "heading", 0.0)
	for key: String in run:
		cfg.set_value("run", key, run[key])
	SaveGame.clear_all()
	DirAccess.make_dir_recursive_absolute(TRY)
	cfg.save(SaveGame.path(1))
