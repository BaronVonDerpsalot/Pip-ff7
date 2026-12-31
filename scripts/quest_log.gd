class_name QuestLog
extends RefCounted
## The quest log: which quests Pip has taken on, which of their steps are done, and which are finished. Quests
## and their text are in lines/quests.txt (format at the top of that file); how they move on is checks against
## the run (story flags, items, villager npc flags, other quests, the wake-the-villagers tracker), so most
## quests need no code at all. Static like GameState, and saved inside it (`GameState.to_dict`).
##
## For a menu (a pause menu's Quests page): `QuestLogPanel.open(get_tree())` shows the log over the game, or put
## a `QuestLogView` on your own page. To listen: `QuestLog.events.started / step_done / finished / changed`.
## From story code: `QuestLog.start("id")`, `QuestLog.complete_step("id", "step")`, `QuestLog.is_done("id")`.

enum Status { NOT_STARTED, ACTIVE, DONE }

## Where the quests are read from. Tests point it at their own file, then call `reread()`.
static var file := "res://lines/quests.txt"

## Signals for anything that shows quests: a toast, a page in a menu.
class Events extends RefCounted:
	signal started(quest: String)
	signal step_done(quest: String, step: String)
	signal finished(quest: String)
	## Anything changed, including a load or a new game.
	signal changed

static var events := Events.new()

## Quest id -> {"status": Status, "steps": {step id: true}, "order": int (when it started)}.
static var _state := {}
static var _next_order := 0
static var _defs: Array[Dictionary] = []
static var _by_id := {}
static var _villagers: Array[Dictionary] = []
static var _loaded := false
static var _refreshing := false
## True while the `changed` from a quiet refresh (a load or new game) is going out, so listeners don't treat it
## as something Pip just did.
static var quiet_change := false


# --- Reading lines/quests.txt ---------------------------------------------------------------------------------

## Every quest, in file order: {"id", "title", "from", "area", "about", "starts", "done", "steps": [{"id",
## "optional", "check", "text"}]}.
static func quests() -> Array[Dictionary]:
	_load()
	return _defs


## One quest's definition, or {} when there's none by that id.
static func quest(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


## The swirl-eyed villagers listed in the file: {"npc", "name", "area", "screen", "node", "counted"}. VillagerTracker uses it.
static func villager_roster() -> Array[Dictionary]:
	_load()
	return _villagers


## Reads the file again (tests, or after editing it while the game runs). Keeps the run's progress.
static func reread() -> void:
	_loaded = false
	_load()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_defs = []
	_by_id = {}
	_villagers = []
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		push_error("QuestLog: can't read %s" % file)
		return
	var current: Dictionary = {}
	var in_villagers := false
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			var id := line.trim_prefix("==").strip_edges()
			in_villagers = id == "@villagers"
			current = {}
			if not in_villagers:
				current = {"id": id, "title": id, "from": "", "area": "", "about": "", "starts": "", "done": "", "kind": "side",
						"chapter": "", "town": "", "later": "",
						"steps": [] as Array[Dictionary]}
				_defs.append(current)
				_by_id[id] = current
			continue
		if in_villagers:
			var parts := line.split("|")
			if parts.size() < 4:
				push_warning("QuestLog: villager line needs 4 parts: %s" % line)
				continue
			var where := parts[3].strip_edges()
			var colon := where.rfind(":")
			_villagers.append({"npc": parts[0].strip_edges(), "name": parts[1].strip_edges(),
					"area": parts[2].strip_edges(), "screen": where.left(colon), "node": where.substr(colon + 1),
					"counted": parts.size() < 5 or parts[4].strip_edges() != "not counted"})
			continue
		if current.is_empty():
			continue
		if line.begins_with("step "):
			var parts := line.trim_prefix("step ").split("|", true, 2)
			if parts.size() < 3:
				push_warning("QuestLog: step line needs 3 parts: %s" % line)
				continue
			var sid := parts[0].strip_edges()
			(current["steps"] as Array[Dictionary]).append({"id": sid.trim_suffix("?"), "optional": sid.ends_with("?"),
					"check": parts[1].strip_edges(), "text": parts[2].strip_edges()})
			continue
		var at := line.find(":")
		if at > 0:
			var key := line.left(at).strip_edges()
			if current.has(key) and key != "steps" and key != "id":
				current[key] = line.substr(at + 1).strip_edges()


# --- Progress -------------------------------------------------------------------------------------------------

static func status(id: String) -> Status:
	return (_state.get(id, {}) as Dictionary).get("status", Status.NOT_STARTED)


static func is_active(id: String) -> bool:
	return status(id) == Status.ACTIVE


static func is_done(id: String) -> bool:
	return status(id) == Status.DONE


static func is_step_done(id: String, step: String) -> bool:
	return ((_state.get(id, {}) as Dictionary).get("steps", {}) as Dictionary).has(step)


## Quests under way, newest first.
static func active_quests() -> Array[String]:
	return _with_status(Status.ACTIVE)


## Finished quests, newest first.
static func done_quests() -> Array[String]:
	return _with_status(Status.DONE)


## The first needed step not done yet ({} when the quest is finished or unknown).
static func current_step(id: String) -> Dictionary:
	if is_done(id):
		return {}
	for step: Dictionary in quest(id).get("steps", []):
		if not step["optional"] and not is_step_done(id, step["id"]):
			return step
	return {}


## How far a step's check has got, as (have, need): (1, 3) for one of three tadpoles. A step already done
## reads as (need, need). A check that can't count reads (0, 1) or (1, 1).
static func step_progress(id: String, step: String) -> Vector2i:
	for s: Dictionary in quest(id).get("steps", []):
		if s["id"] == step:
			var p := check_progress(s["check"])
			if is_step_done(id, step):
				p.x = p.y
			return p
	return Vector2i(0, 1)


## Starts a quest (no-op when it's already started or done). Returns false for an unknown id.
static func start(id: String) -> bool:
	if quest(id).is_empty():
		push_warning("QuestLog: no quest '%s' in %s" % [id, file])
		return false
	if status(id) != Status.NOT_STARTED:
		return true
	if not StorySpine.allows(quest(id)):
		return false  # its chapter hasn't opened (lines/story.txt)
	_state[id] = {"status": Status.ACTIVE, "steps": {}, "order": _next_order}
	_next_order += 1
	events.started.emit(id)
	refresh()
	return true


## Marks a step done from code (for steps with no check). Starts the quest if it hadn't started.
static func complete_step(id: String, step: String) -> void:
	if not start(id) or is_done(id):
		return
	var steps: Dictionary = _state[id]["steps"]
	if not steps.has(step):
		steps[step] = true
		events.step_done.emit(id, step)
	refresh()


## Finishes a quest outright, every step with it.
static func complete(id: String) -> void:
	if not start(id) or is_done(id):
		return
	for step: Dictionary in quest(id)["steps"]:
		_state[id]["steps"][step["id"]] = true
	_finish(id)
	refresh()


## Puts a quest down as finished without telling anyone: no toast, no reward (the review list, setting up a later chapter).
static func settle(id: String) -> void:
	var steps := {}
	for step: Dictionary in quest(id).get("steps", []):
		steps[step["id"]] = true
	_state[id] = {"status": Status.DONE, "steps": steps, "order": _next_order}
	_next_order += 1


## Looks again at every quest's checks: starts quests whose `starts` passes, ticks steps whose check passes,
## finishes quests with every step done. GameState calls it whenever the run changes, so callers rarely need
## to. `quiet` sends only `changed` (used after a load, so nothing toasts).
static func refresh(quiet := false) -> void:
	if _refreshing:
		return
	_refreshing = true
	var again := true
	var guard := 0
	while again and guard < 16:  # finishing one quest can start or move another
		again = false
		guard += 1
		for q in quests():
			var id: String = q["id"]
			var st: Dictionary = _state.get(id, {})
			if st.is_empty():
				if q["starts"] != "" and passes(q["starts"]) and StorySpine.allows(q):
					_state[id] = {"status": Status.ACTIVE, "steps": {}, "order": _next_order}
					_next_order += 1
					if not quiet:
						events.started.emit(id)
					again = true
				continue
			if st["status"] == Status.DONE:
				continue
			var steps: Dictionary = st["steps"]
			for step: Dictionary in q["steps"]:
				if not steps.has(step["id"]) and step["check"] != "" and passes(step["check"]):
					steps[step["id"]] = true
					if not quiet:
						events.step_done.emit(id, step["id"])
			if _all_needed_done(q, steps):
				_finish(id, quiet)
				again = true
		if StorySpine.refresh():  # chapters open and finish as quests do; a new chapter can start a quest
			again = true
	_refreshing = false
	quiet_change = quiet
	events.changed.emit()
	quiet_change = false


## Whether a check from lines/quests.txt passes now.
static func passes(check: String) -> bool:
	if check.begins_with("!"):  # "!ch:wk_tutorial" is true until that chapter has opened
		return not passes(check.substr(1))
	var p := check_progress(check)
	return p.x >= p.y


## A check's (have, need). Unknown checks warn and never pass.
static func check_progress(check: String) -> Vector2i:
	var parts := check.split(":")
	var kind := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	var n := int(parts[2]) if parts.size() > 2 else 1
	match kind:
		"flag":
			# A third part that isn't a number belongs to the name, as in flag:linked:wk_arrive.
			var counted := parts.size() > 2 and parts[2].is_valid_int()
			var v: Variant = GameState.get_flag(arg if counted else check.substr(5))
			if counted:
				return Vector2i(clampi(int(v) if v is int or v is float else 0, 0, n), n)
			return Vector2i(1 if _truthy(v) else 0, 1)
		"item":
			return Vector2i(mini(GameState.item_count(arg), n), n)
		"pebbles":  # pebbles:20, he can pay that much
			return Vector2i(mini(GameState.pebbles, int(arg)), int(arg))
		"met", "talked", "woken":
			return Vector2i(1 if _truthy(GameState.get_npc_flag(arg, kind)) else 0, 1)
		"npc":
			return Vector2i(1 if parts.size() > 2 and _truthy(GameState.get_npc_flag(arg, parts[2])) else 0, 1)
		"visited":
			return Vector2i(1 if GameState.has_visited(check.substr(8)) else 0, 1)
		"quest":
			return Vector2i(1 if is_done(arg) else 0, 1)
		"town":  # town:divide:has_drain+has_flood, what a town of Tidesend remembers (GameState.towns)
			return _town_progress(arg, parts[2] if parts.size() > 2 else "")
		"canon":  # canon:crate=all, she picked that answer; canon:crate, she picked any (Canon)
			return Vector2i(1 if Canon.holds(arg) else 0, 1)
		"ch":  # a story chapter from lines/story.txt: ch:<id> is open, ch:<id>_done is finished
			return Vector2i(1 if GameState.get_flag("ch:" + arg) == true else 0, 1)
		"wake_all":
			var area := "" if arg == "*" else arg
			return Vector2i(VillagerTracker.woken_count(area), maxi(VillagerTracker.total(area), 1))
	push_warning("QuestLog: unknown check '%s'" % check)
	return Vector2i(0, 1)


## How many of `keys` a town remembers. "a+b" wants both and counts them; "a/b" is one that either will do for. A key is something
## the town keeps ("drained") or a talk Pip has heard there ("dv_winch_empty").
static func _town_progress(town: String, keys: String) -> Vector2i:
	var kept: Dictionary = GameState.towns.get(town, {})
	var heard: Dictionary = kept.get("heard", {})
	var all := keys.split("+")
	var have := 0
	for one in all:
		for key in one.split("/"):
			if _truthy(kept.get(key)) or _truthy(heard.get(key)):
				have += 1
				break
	return Vector2i(have, all.size())


## The quests under way in one town of Tidesend, newest first.
static func active_in(town: String) -> Array[String]:
	return active_quests().filter(func(id: String) -> bool: return quest(id).get("town", "") == town)


## A town is being started again from nothing: its quests go too.
static func forget_town(town: String) -> void:
	for q in quests():
		if q["town"] == town:
			_state.erase(q["id"])
	events.changed.emit()


static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return true


## Every step that isn't optional is done (a quest with no needed steps finishes only from code).
static func _all_needed_done(q: Dictionary, steps: Dictionary) -> bool:
	var needed := 0
	for step: Dictionary in q["steps"]:
		if step["optional"]:
			continue
		needed += 1
		if not steps.has(step["id"]):
			return false
	return needed > 0


static func _finish(id: String, quiet := false) -> void:
	_state[id]["status"] = Status.DONE
	_state[id]["order"] = _next_order  # finished most recently: top of the Done list
	_next_order += 1
	if not quiet:
		Levels.earn("quest_main" if String(quest(id).get("kind", "")) == "main" else "quest_side")
		events.finished.emit(id)


static func _with_status(s: Status) -> Array[String]:
	var ids: Array[String] = []
	for id: String in _state:
		if _state[id]["status"] == s:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return _state[a]["order"] > _state[b]["order"])
	return ids


# --- Saving (GameState calls these) ---------------------------------------------------------------------------

static func to_dict() -> Dictionary:
	var out := {}
	for id: String in _state:
		var st: Dictionary = _state[id]
		out[id] = {"status": "done" if st["status"] == Status.DONE else "active",
				"steps": (st["steps"] as Dictionary).keys(), "order": st["order"]}
	return out


## Puts back `to_dict`'s data ({} for a new game). Quests no longer in the file are kept, so a save made with
## a quest that's later renamed doesn't lose the others.
static func from_dict(data: Dictionary) -> void:
	_state = {}
	_next_order = 0
	for id: String in data:
		var d: Dictionary = data[id]
		var steps := {}
		for s: String in d.get("steps", []):
			steps[s] = true
		var order := int(d.get("order", 0))
		_state[id] = {"status": Status.DONE if d.get("status") == "done" else Status.ACTIVE, "steps": steps,
				"order": order}
		_next_order = maxi(_next_order, order + 1)
