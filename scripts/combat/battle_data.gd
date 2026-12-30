class_name BattleData
extends RefCounted
## The battle's data files (THE-148), read once and cached: foes, groups of foes, Pip's farts, his items and
## Firefly's moves, under `res://data/battle/`. Adding a foe, a group, a fart or a move is a new file or a new
## entry there and never touches code (the effect ids a move can use are the ones TurnFight knows, listed in
## `docs/recipes/battle-data.md`). `problems()` checks every file against that recipe and is run by
## tests/test_battle.gd, so a typo in a data file fails the tests instead of a fight.

const ROOT := "res://data/battle/"
## At most this many foes in a group (FF7's limit).
const MAX_FOES := 3

const MOVE_KINDS := ["lunge", "cast", "spit", "swell"]
const FOE_EFFECTS := ["sleepy", "hypno", "stinky", "fp", "murky"]
const FART_EFFECTS := ["damage", "stink", "squeak", "bubble", "snooze"]
const FART_TARGETS := ["one", "all", "self"]
const ITEM_EFFECTS := ["heal", "fp", "light", "relight", "cure", "revive", "everything", "buff", "throw"]
const ITEM_BUFFS := ["haste", "protect", "regen", "power"]
const ITEM_THROWS := ["slow", "stop"]
const STATUS_KINDS := ["pip", "foe", "good", "basics"]
## The statuses TurnFight explains as they land.
const STATUS_TOLD := ["murky", "stinky", "sleepy", "hypno", "swelling", "angry", "foe_stinky", "foe_sleepy", "foe_hypno",
		"slow", "stopped", "bubble", "limit"]
const FIREFLY_EFFECTS := ["light", "flash", "heal"]
const FIREFLY_TARGETS := ["one", "all", "pip"]

static var _foes := {}
static var _groups := {}
static var _farts: Array = []
static var _items: Array = []
static var _firefly: Array = []
static var _statuses: Array = []
static var _loaded := false


## Reads everything again (a test or a tool that edits a file calls this).
static func reload() -> void:
	_loaded = false
	_load()


static func foe(id: String) -> Dictionary:
	_load()
	return _foes.get(id, {})


static func foe_ids() -> Array:
	_load()
	var ids := _foes.keys()
	ids.sort()
	return ids


static func group(id: String) -> Dictionary:
	_load()
	return _groups.get(id, {})


static func group_ids() -> Array:
	_load()
	var ids := _groups.keys()
	ids.sort()
	return ids


## Pip's fart abilities, in the order they're listed in farts.json.
static func farts() -> Array:
	_load()
	return _farts


static func items() -> Array:
	_load()
	return _items


static func firefly_moves() -> Array:
	_load()
	return _firefly


## What each status and gauge means, for the card, the line at the top and the fight notes (statuses.json).
static func statuses() -> Array:
	_load()
	return _statuses


static func status(id: String) -> Dictionary:
	for s: Dictionary in statuses():
		if s["id"] == id:
			return s
	return {}


## A status's "what", "out" or "short" with how long it lasts filled in, in Pip's turns.
static func status_words(s: Dictionary, key: String) -> String:
	return String(s.get(key, "")).replace("{turns}", str(Combat.turns_of(String(s.get("id", "")))))


static func item(id: String) -> Dictionary:
	for it: Dictionary in items():
		if it["id"] == id:
			return it
	return {}


## A damage range from a data file's [low, high] pair.
static func range_of(pair: Variant) -> Vector2i:
	if pair is Array and (pair as Array).size() == 2:
		return Vector2i(int(pair[0]), int(pair[1]))
	return Vector2i.ZERO


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_foes = _read_folder("foes")
	_groups = _read_folder("groups")
	_farts = _read_list("farts.json", "farts")
	_items = _read_list("items.json", "items")
	_firefly = _read_list("firefly_moves.json", "moves")
	_statuses = _read_list("statuses.json", "statuses")


static func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Battle data: can't open %s" % path)
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_warning("Battle data: %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


## One entry per `<id>.json` in a folder, the file's name as its id.
static func _read_folder(folder: String) -> Dictionary:
	var out := {}
	var dir := ROOT + folder + "/"
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() != "json":
			continue
		var data: Variant = _read_json(dir + file)
		if data is Dictionary:
			out[file.get_basename()] = data
	return out


static func _read_list(file: String, key: String) -> Array:
	var data: Variant = _read_json(ROOT + file)
	if data is Dictionary and (data as Dictionary).get(key) is Array:
		return data[key]
	return []


# --- Checking the files ---

## Everything wrong with the data files, one line each (empty when all is well).
static func problems() -> Array[String]:
	reload()
	var out: Array[String] = []
	for id: String in _foes:
		_check_foe(id, _foes[id], out)
	for id: String in _groups:
		_check_group(id, _groups[id], out)
	_check_list(_farts, "farts.json", ["id", "name", "cost", "target", "effect", "dmg", "help", "learned"],
			FART_EFFECTS, FART_TARGETS, out)
	for f: Dictionary in _farts:   # what FartRing can ask for, the last of it timed
		var presses := String(f.get("combo", "")).split(" ")
		if presses[-1] != "talk" or Array(presses).any(func(p: String) -> bool: return p not in ["left", "right", "up", "down", "talk", "fart", "cancel"]):
			out.append("farts.json: %s has a combo that can't be pressed: \"%s\"" % [f.get("id", "?"), " ".join(presses)])
	_check_list(_firefly, "firefly_moves.json", ["id", "name", "cost", "target", "effect", "help", "learned"],
			FIREFLY_EFFECTS, FIREFLY_TARGETS, out)
	for s: Dictionary in _statuses:
		for key in ["id", "name", "kind", "what", "out"]:
			if not s.has(key):
				out.append("statuses.json: %s has no \"%s\"" % [s.get("id", "?"), key])
		if s.get("kind") not in STATUS_KINDS:
			out.append("statuses.json: %s has unknown kind %s" % [s.get("id", "?"), s.get("kind")])
		if "{turns}" in JSON.stringify(s) and Combat.turns_of(String(s.get("id", ""))) <= 0:
			out.append("statuses.json: %s says {turns}, but Combat.turns_of doesn't know how long it lasts" % s.get("id", "?"))
	for id: String in STATUS_TOLD:
		if not status(id).has("short"):
			out.append("statuses.json: %s needs a \"short\" line, the fight shows it" % id)
	var seen := {}
	for it: Dictionary in _items:
		for key in ["id", "name", "count", "help"]:
			if not it.has(key):
				out.append("items.json: item %s has no \"%s\"" % [it.get("id", "?"), key])
		var does := false
		for key in ITEM_EFFECTS:
			does = does or it.has(key)
		if not does:
			out.append("items.json: %s does nothing (needs one of %s)" % [it.get("id", "?"), ", ".join(ITEM_EFFECTS)])
		if it.has("throw") and it.get("target") != "foe":
			out.append("items.json: %s is thrown, so its \"target\" must be \"foe\"" % it.get("id", "?"))
		for key in it.get("buff", {}):
			if key not in ITEM_BUFFS:
				out.append("items.json: %s has unknown buff %s" % [it.get("id", "?"), key])
		for key in it.get("throw", {}):
			if key not in ITEM_THROWS:
				out.append("items.json: %s has unknown throw effect %s" % [it.get("id", "?"), key])
		if seen.has(it.get("id", "")):
			out.append("items.json: %s is listed twice" % it.get("id", "?"))
		seen[it.get("id", "")] = true
	return out


static func _check_foe(id: String, f: Dictionary, out: Array[String]) -> void:
	var at := "foes/%s.json: " % id
	for key in ["name", "look", "size", "hp", "atb", "atb_angry", "angry_at", "moves", "rewards", "intro", "blurb"]:
		if not f.has(key):
			out.append(at + "no \"%s\"" % key)
	if not f.has("look") or not f.has("moves") or not f.has("rewards"):
		return
	var look: Dictionary = f["look"]
	if look.has("model"):
		if not ResourceLoader.exists(look["model"]):
			out.append(at + "model %s is missing" % look["model"])
	elif not look.has("kit"):
		out.append(at + "look needs a \"model\" or a \"kit\"")
	var names := {}
	for m: Dictionary in f["moves"]:
		for key in ["name", "dmg", "hit", "weight", "kind"]:
			if not m.has(key):
				out.append(at + "a move has no \"%s\"" % key)
		names[m.get("name", "")] = true
		if m.get("kind", "lunge") not in MOVE_KINDS:
			out.append(at + "move %s: unknown kind %s" % [m.get("name", "?"), m.get("kind")])
		if m.has("effect") and m["effect"] not in FOE_EFFECTS:
			out.append(at + "move %s: unknown effect %s" % [m.get("name", "?"), m["effect"]])
	var total := 0.0
	for m: Dictionary in f["moves"]:
		total += float(m.get("weight", 0))
		if m.get("kind") == "swell" and not names.has(m.get("next", "")):
			out.append(at + "Swell's \"next\" move %s isn't in the list" % m.get("next", ""))
	if total <= 0.0:
		out.append(at + "every move has weight 0, so it never acts")
	var r: Dictionary = f["rewards"]
	for key in ["exp", "pebbles", "drops"]:
		if not r.has(key):
			out.append(at + "rewards has no \"%s\"" % key)
	for d: Variant in r.get("drops", []):
		if not (d is Array and (d as Array).size() == 2):
			out.append(at + "a drop should be [name, chance]")


static func _check_group(id: String, g: Dictionary, out: Array[String]) -> void:
	var at := "groups/%s.json: " % id
	if not g.has("name") or not g.has("foes"):
		out.append(at + "needs \"name\" and \"foes\"")
		return
	var foes: Array = g["foes"]
	if foes.is_empty() or foes.size() > MAX_FOES:
		out.append(at + "needs one to %d foes" % MAX_FOES)
	for fid: Variant in foes:
		if not _foes.has(fid):
			out.append(at + "foe %s has no file in foes/" % fid)


static func _check_list(list: Array, file: String, keys: Array, effects: Array, targets: Array,
		out: Array[String]) -> void:
	var seen := {}
	for e: Dictionary in list:
		for key in keys:
			if not e.has(key):
				out.append("%s: %s has no \"%s\"" % [file, e.get("id", "?"), key])
		if e.has("effect") and e["effect"] not in effects:
			out.append("%s: %s has unknown effect %s" % [file, e.get("id", "?"), e["effect"]])
		if e.has("target") and e["target"] not in targets:
			out.append("%s: %s has unknown target %s" % [file, e.get("id", "?"), e["target"]])
		if seen.has(e.get("id", "")):
			out.append("%s: %s is listed twice" % [file, e.get("id", "?")])
		seen[e.get("id", "")] = true
