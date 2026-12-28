class_name GameState
extends RefCounted
## What a run remembers, for SaveGame to write and read back: story flags, Pip's inventory, the screens he has
## been to, the villagers woken so far, each villager's own flags (npc flags), the quest log, how long it has
## been played, and the party and pebbles the pause menu shows (GameMenu; what they start at and mean:
## Inventory). All static, so any script can ask
## (`GameState.get_flag("mole_awake")`) without an autoload. A new game or a loaded save replaces all of it.

## Story flags by name. A flag is usually true/false, but any value ConfigFile can store works (a count, a name).
static var flags := {}
## Items Pip carries: item id -> how many.
static var inventory := {}
## Screens Pip has stood on this run, by scene path.
static var visited := {}
## Pebbles, the money (the pause menu shows them).
static var pebbles := 0
## The party, in order, and how each member is doing: id -> {"hp": int, "wind": int} (Inventory, GameMenu).
static var party: Array[String] = []
static var party_stats := {}
## Each villager's own flags: npc id -> {flag: value}. Villager sets "seen" (a swirl-eyed one on screen), "met"
## (Pip came close enough to talk), "talked" (how many conversations) and "woken". Story code can add its own.
static var npcs := {}
## What each town built on the map tool remembers of its own: name -> plain data (DivideQuest, KartMemory, tidesend.gd).
static var towns := {}

static var _played_before := 0.0
static var _since_msec := Time.get_ticks_msec()


static func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	QuestLog.refresh()


static func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


static func clear_flag(flag: String) -> void:
	flags.erase(flag)
	QuestLog.refresh()


static func set_npc_flag(npc: String, flag: String, value: Variant = true) -> void:
	if not npcs.has(npc):
		npcs[npc] = {}
	npcs[npc][flag] = value
	QuestLog.refresh()


static func get_npc_flag(npc: String, flag: String, default: Variant = false) -> Variant:
	return (npcs.get(npc, {}) as Dictionary).get(flag, default)


## All of one villager's flags (a copy).
static func npc_flags(npc: String) -> Dictionary:
	return (npcs.get(npc, {}) as Dictionary).duplicate()


static func add_item(item: String, count := 1) -> void:
	inventory[item] = item_count(item) + count
	QuestLog.refresh()


## Takes `count` of an item away. Returns false (and takes nothing) when Pip has fewer than that.
static func remove_item(item: String, count := 1) -> bool:
	var have := item_count(item)
	if have < count:
		return false
	if have == count:
		inventory.erase(item)
	else:
		inventory[item] = have - count
	QuestLog.refresh()
	return true


static func item_count(item: String) -> int:
	return int(inventory.get(item, 0))


static func has_item(item: String) -> bool:
	return item_count(item) > 0


static func mark_visited(screen_path: String) -> void:
	if not visited.has(screen_path):
		visited[screen_path] = true
		QuestLog.refresh()


static func has_visited(screen_path: String) -> bool:
	return visited.has(screen_path)


## Seconds played this run, across saves and loads.
static func play_seconds() -> float:
	return _played_before + (Time.get_ticks_msec() - _since_msec) / 1000.0


## Forgets everything: a new game.
static func reset() -> void:
	from_dict({})


## The run as plain data, for SaveGame.
static func to_dict() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"inventory": inventory.duplicate(),
		"visited": visited.keys(),
		"woken": Villager._woken.keys(),
		"npcs": npcs.duplicate(true),
		"towns": towns.duplicate(true),
		"quests": QuestLog.to_dict(),
		"play_seconds": play_seconds(),
		"pebbles": pebbles,
		"party": party.duplicate(),
		"party_stats": party_stats.duplicate(true),
	}


## Puts back a run from `to_dict`'s data. Missing keys start empty, so an older save still loads.
static func from_dict(data: Dictionary) -> void:
	flags = (data.get("flags", {}) as Dictionary).duplicate(true)
	inventory = (data.get("inventory", {}) as Dictionary).duplicate()
	visited = {}
	for path: String in data.get("visited", []):
		visited[path] = true
	Villager._woken = {}
	for key: String in data.get("woken", []):
		Villager._woken[key] = true
	npcs = (data.get("npcs", {}) as Dictionary).duplicate(true)
	towns = (data.get("towns", {}) as Dictionary).duplicate(true)
	QuestLog.from_dict(data.get("quests", {}) as Dictionary)
	QuestLog.refresh(true)
	_played_before = float(data.get("play_seconds", 0.0))
	pebbles = int(data.get("pebbles", 0))
	party.assign(data.get("party", []))
	party_stats = (data.get("party_stats", {}) as Dictionary).duplicate(true)
	_since_msec = Time.get_ticks_msec()
