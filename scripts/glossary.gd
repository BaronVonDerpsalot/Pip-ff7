class_name Glossary
extends RefCounted
## The lore glossary: who Pip has met and what he has heard about, read from one file, lines/glossary.txt (its own top says
## how an entry is written; docs/recipes/glossary.md is the how-to). What is unlocked is worked out from the run's flags each
## time, so nothing here is saved and an old save opens with everything it has already earned.

const SHELVES := {"people": "People", "factions": "Factions", "world": "The world", "extras": "Extras"}
## The shelf of lore the game never tells. Every entry on it is open, but the shelf waits for the title's Extras.
const EXTRAS := "extras"
## How many "???" a shelf shows for what is still to find.
const UNKNOWNS := 3
const PICTURES: Array[String] = ["res://assets/portraits/%s.png", "res://assets/portraits/glossary/%s.png"]
const FIELDS: Array[String] = ["name", "shelf", "group", "who", "picture", "when", "source"]

static var file := "res://lines/glossary.txt"

static var _entries: Array[Dictionary] = []


## Every entry in file order: id, name, shelf, group, who, picture, source, when (each one alone is enough), text (paragraphs:
## {when, text}).
static func entries() -> Array[Dictionary]:
	if _entries.is_empty():
		_entries = parse(FileAccess.get_file_as_string(file))
	return _entries


static func reread() -> void:
	_entries.clear()


static func parse(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			out.append({"id": line.substr(3).strip_edges(), "name": "", "shelf": "", "group": "", "who": "", "picture": "",
					"source": "", "when": [], "text": []})
			continue
		if out.is_empty():
			push_warning("Glossary: a line before the first entry: %s" % line)
			continue
		var entry := out[-1]
		var key := line.get_slice(":", 0)
		var value := line.substr(key.length() + 1).strip_edges()
		if key == "when":
			(entry["when"] as Array).append(value)
		elif key == "more":
			(entry["text"] as Array).append({"when": value.get_slice("|", 0).strip_edges(), "text": value.substr(value.find("|") + 1).strip_edges()})
		elif key in FIELDS:
			entry[key] = value
		else:
			(entry["text"] as Array).append({"when": "", "text": line})
	return out


## The shelves to show now, in order.
static func shelves() -> Array[String]:
	var out: Array[String] = []
	for shelf: String in SHELVES:
		if shelf != EXTRAS or PrivateFilm.ending_watched():
			out.append(shelf)
	return out


static func on_shelf(shelf: String) -> Array[Dictionary]:
	return entries().filter(func(e: Dictionary) -> bool: return e["shelf"] == shelf)


## Whether Pip has come across it: any one of its `when:` lines passing is enough, and with none it is always open.
static func is_open(entry: Dictionary) -> bool:
	var ways: Array = entry["when"]
	if ways.is_empty():
		return true
	for way: String in ways:
		if passes(way):
			return true
	return false


## The paragraphs he knows so far.
static func text_of(entry: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for part: Dictionary in entry["text"]:
		if passes(part["when"]):
			out.append(part["text"])
	return out


## Checks joined with " + ", all of which must pass. The same ones as in lines/quests.txt, and two for flags with a colon in
## their name: `beat:<id>` (a Prologue scene has played) and `seen:<cutscene>`.
static func passes(checks: String) -> bool:
	for part in checks.split("+", false):
		var check := part.strip_edges()
		var ok: bool
		if check.begins_with("beat:"):
			ok = GameState.get_flag(check, false) == true
		elif check.begins_with("seen:"):
			ok = GameState.get_flag("cutscene:" + check.trim_prefix("seen:"), false) == true
		else:
			ok = QuestLog.passes(check)
		if not ok:
			return false
	return true


static func picture_of(entry: Dictionary) -> Texture2D:
	for place in PICTURES:
		var path := place % entry["picture"]
		if entry["picture"] != "" and ResourceLoader.exists(path):
			return load(path)
	return null
