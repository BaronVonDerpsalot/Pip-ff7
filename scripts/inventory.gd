class_name Inventory
extends RefCounted
## What the pause menu (GameMenu) knows about items, fart abilities and the party: their words and numbers,
## read from res://lines/menu.cfg, on top of the run state in GameState (items carried, pebbles, each member's
## hit points and wind, time played), which SaveGame saves. A new run is given the file's [start] things the
## first time anything asks (`ensure_started`).

const DATA := "res://lines/menu.cfg"
## The GameState flag that says this run has had its starting things.
const STARTED_FLAG := "run_started"

static var _cfg: ConfigFile


## The menu data file, loaded once.
static func data() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		var err := _cfg.load(DATA)
		if err != OK:
			push_error("Can't read %s: %s" % [DATA, error_string(err)])
	return _cfg


## Gives a new run its starting items, pebbles and party, once (a loaded save already has them).
static func ensure_started() -> void:
	if GameState.get_flag(STARTED_FLAG):
		return
	GameState.set_flag(STARTED_FLAG)
	var d := data()
	var start: Dictionary = d.get_value("start", "items", {})
	for id: String in start:
		GameState.add_item(id, int(start[id]))
	GameState.pebbles += int(d.get_value("start", "pebbles", 0))
	GameState.party.assign(d.get_value("start", "party", ["pip"]))
	for id in GameState.party:
		GameState.party_stats[id] = {"hp": int(member(id, "hp", 1)), "wind": int(member(id, "wind", 0))}


## A value from party member `id`'s sheet.
static func member(id: String, key: String, fallback: Variant = null) -> Variant:
	return data().get_value("party." + id, key, fallback)


## Member `id`'s hit points and wind now: {"hp": int, "wind": int}.
static func stats(id: String) -> Dictionary:
	if not GameState.party_stats.has(id):
		GameState.party_stats[id] = {"hp": int(member(id, "hp", 1)), "wind": int(member(id, "wind", 0))}
	return GameState.party_stats[id]


static func item(id: String, key: String, fallback: Variant = null) -> Variant:
	return data().get_value("item." + id, key, fallback)


static func fart(id: String, key: String, fallback: Variant = null) -> Variant:
	return data().get_value("fart." + id, key, fallback)


## Whether anything in this game fights yet ([start] fights): without it the menu leaves out levels, hit points and battle farts.
static func fights() -> bool:
	return bool(data().get_value("start", "fights", false))


## The ids of every fart ability the menu shows, in file order: only those that work out walking while nothing fights.
static func fart_ids() -> Array[String]:
	var out: Array[String] = []
	for section in data().get_sections():
		if section.begins_with("fart.") and (fights() or String(data().get_value(section, "where", "battle")) == "field"):
			out.append(section.trim_prefix("fart."))
	return out


## The ids of the items Pip has at least one of: those in the data file in its order, then any others.
static func held_items() -> Array[String]:
	var out: Array[String] = []
	for section in data().get_sections():
		var id := section.trim_prefix("item.")
		if section.begins_with("item.") and GameState.has_item(id) and Gear.slot_of(id) == "":   # gear has a page of its own
			out.append(id)
	for id: String in GameState.inventory:
		if not out.has(id) and GameState.has_item(id) and Gear.slot_of(id) == "":
			out.append(id)
	return out


## Uses one of item `id` on party member `who`. Returns what the menu should say, or "" if it can't be used.
static func use_item(id: String, who := "pip") -> String:
	if not GameState.has_item(id):
		return ""
	match String(item(id, "use", "")):
		"wear":
			var where := PipWear.place_of(id)
			if PipWear.on(where) == id:
				PipWear.take_off(where)
				return "%s off." % item(id, "name", id)
			PipWear.put_on(id)
			return "%s on." % item(id, "name", id)
		"hat":
			if PipWear.on("head") != "":   # it was under something else
				PipWear.take_off("head")
				GameState.set_flag(PipHat.OFF_FLAG, false)
				return "Hat on."
			var off: bool = not GameState.get_flag(PipHat.OFF_FLAG, false)
			GameState.set_flag(PipHat.OFF_FLAG, off)
			return "Hat off." if off else "Hat on."
		"wind":
			var s := stats(who)
			var top := int(member(who, "wind_max", 0))
			if s.wind >= top:
				return ""
			s.wind = mini(top, s.wind + int(item(id, "amount", 0)))
			GameState.remove_item(id)
			return "%s: wind %d/%d" % [member(who, "name", who), s.wind, top]
	return ""


## What a fart of `level` (FartMoves.Level) on a screen takes off Pip's wind ([wind] in the data file).
static func wind_cost(level: int) -> int:
	match level:
		FartMoves.Level.TOOT:
			return int(data().get_value("wind", "toot", 1))
		FartMoves.Level.BLAST:
			return int(data().get_value("wind", "blast", 3))
		FartMoves.Level.MEGA:
			return int(data().get_value("wind", "mega", 5))
	return 0


## The strongest fart up to `wanted` that Pip's wind allows. A toot is always allowed: with too little wind
## it's free, so he's never stuck unable to fart past something.
static func wind_allows(wanted: int, who := "pip") -> int:
	var level := wanted
	while level > FartMoves.Level.TOOT and stats(who).wind < wind_cost(level):
		level -= 1
	return level


## Takes a fart of `level` off member `who`'s wind, down to 0 at most (a toot with no wind left is free).
static func spend_wind_on(level: int, who := "pip") -> void:
	ensure_started()
	var s := stats(who)
	s.wind = maxi(0, s.wind - wind_cost(level))


## Fills member `who`'s wind back up (resting at a save point).
static func refill_wind(who := "pip") -> void:
	ensure_started()
	stats(who).wind = int(member(who, "wind_max", 0))


## Spends `cost` wind of member `who`. Returns whether there was enough.
static func spend_wind(who: String, cost: int) -> bool:
	var s := stats(who)
	if s.wind < cost:
		return false
	s.wind -= cost
	return true
