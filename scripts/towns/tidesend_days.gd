class_name TidesendDays
extends RefCounted
## What ends a day in Tidesend, and what each evening at Tad's holds (lines/days.txt; docs/recipes/tidesend-days.md). A district's day is over once its
## `over` check passes, and it is evening everywhere until Pip has been home to bed. Two done on one day are one evening. Day 1 is TadDay's own.

const SLEPT := "slept:"                     ## the flag, and the district whose day Pip has been to bed after
const LATE := "tidesend_late"               ## the flag: he rested until night (TadDay.late)
const STAGES: Array[String] = ["morning", "day", "golden"]
const QUIET := {"id": "quiet", "supper": "", "needs": "", "late": "", "staged": ""}

## Tests point it at their own file, then call `reread()`.
static var file := "res://lines/days.txt"
static var _days: Array[Dictionary] = []    ## {id, over, door}
static var _nights: Array[Dictionary] = []  ## {id, supper, needs, late, staged}
static var _read := false
static var _first := PackedStringArray()   ## Day 1's steps


static func days() -> Array[Dictionary]:
	_load()
	return _days


static func nights() -> Array[Dictionary]:
	_load()
	return _nights


static func reread() -> void:
	_read = false
	_days = []
	_nights = []
	_first = PackedStringArray()


static func _load() -> void:
	if _read:
		return
	_read = true
	var now := {}
	for raw in FileAccess.get_file_as_string(file).split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			var words := line.trim_prefix("==").strip_edges().split(" ", false)
			var night := words[0] == "night"
			now = QUIET.duplicate() if night else {"over": "", "door": "", "steps": ""}
			now["id"] = words[-1]
			if words[0] != "first":
				(_nights if night else _days).append(now)
			continue
		var key := line.get_slice(":", 0)
		var rest := line.substr(key.length() + 1).strip_edges()
		if not now.has(key):
			push_warning("TidesendDays: I don't know '%s'" % line)
		elif key == "supper":
			now["supper"] = rest.get_slice(" if ", 0).strip_edges()
			now["needs"] = rest.get_slice(" if ", 1).strip_edges() if rest.contains(" if ") else ""
		else:
			now[key] = rest
			if key == "steps" and not now.has("supper") and now["over"] == "" and now["door"] == "":
				_first = rest.split(" ", false)


## He has slept on it, not beside it (dv_tad_checking, or a game that had its second night before that was said).
static func tried_the_bed() -> bool:
	return _heard("dv_tad_checking") or _heard("dv_tad_night_2")


## How far today has got, by the main quest's steps (the user, 2027-01-02): "morning", "day" or "golden". Of the districts whose day
## isn't over, the one furthest along counts. An evening, and a night he rested into, are TadDay's.
static func stage() -> String:
	_load()
	if not _heard("dv_tad_bed"):
		return _stage_of(_first)
	var best := ""
	for d in days():
		if not QuestLog.passes(d["over"]) and not slept_on(d["id"]):
			var at := _stage_of(String(d["steps"]).split(" ", false))
			if best == "" or STAGES.find(at) > STAGES.find(best):
				best = at
	return best if best != "" else "day"


static func _stage_of(steps: PackedStringArray) -> String:
	if steps.is_empty():
		return "day"
	var done := Array(steps).filter(func(c: String) -> bool: return QuestLog.passes(c)).size()
	return STAGES[mini(done * 3 / steps.size(), 2)]


static func _heard(id: String) -> bool:
	return ((GameState.towns.get(DivideQuest.KEY, {}) as Dictionary).get("heard", {}) as Dictionary).has(id)


## The districts whose day is over and hasn't been slept on: it is evening while there are any. None before Pip has a bed to go home to.
static func due() -> Array[Dictionary]:
	if not _heard("dv_tad_bed"):
		return []
	return days().filter(func(d: Dictionary) -> bool: return QuestLog.passes(d["over"]) and not slept_on(d["id"]))


static func slept_on(id: String) -> bool:
	if GameState.get_flag(SLEPT + id) == true:
		return true
	# a game from before there was a list: the second night was always the Strand's
	return id == "strand" and _heard("dv_tad_night_2") and not days().any(func(d: Dictionary) -> bool: return GameState.get_flag(SLEPT + String(d["id"])) == true)


## Pip has been to bed, or has just been given one: nobody wakes up to another evening. Every day that is over is marked, and not only what is due, or an older game's Strand would be owed again after the Quay.
static func sleep() -> void:
	GameState.clear_flag(LATE)
	for d in days():
		if QuestLog.passes(d["over"]):
			GameState.set_flag(SLEPT + String(d["id"]))


static func forget() -> void:
	GameState.clear_flag(LATE)
	for d in days():
		GameState.clear_flag(SLEPT + String(d["id"]))


## The evening he has tonight: the first he hasn't had. `heard`: has he heard this talk?
static func tonight(heard: Callable) -> Dictionary:
	for n in nights():
		if not heard.call(n["late"]):
			return n
	return QUIET


## What is said over supper, "" for nothing.
static func supper(night: Dictionary) -> String:
	return night["supper"] if night["needs"] == "" or QuestLog.passes(night["needs"]) else ""


## Where to go when nothing else is under way, "" for nowhere: the first district on the list whose day isn't over. `here`: he is there already.
static func next_place(here := "") -> String:
	var id := next_id(here)
	return "" if id == "" else TownWaypoint.district_name(id)


static func next_id(here := "") -> String:
	if not _heard("dv_tad_bed") or not due().is_empty():
		return ""
	for d in days():
		if not QuestLog.passes(d["over"]):
			return "" if d["id"] == here else String(d["id"])
	return ""
