class_name GameState
extends RefCounted
## What a run remembers, for SaveGame to write and read back: story flags, Pip's inventory, the screens he has
## been to, the villagers woken so far, how long it has been played, and the party and pebbles the pause menu
## shows (GameMenu; what they start at and mean: Inventory). All static, so any script can ask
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

static var _played_before := 0.0
static var _since_msec := Time.get_ticks_msec()


static func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


static func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


static func clear_flag(flag: String) -> void:
	flags.erase(flag)


static func add_item(item: String, count := 1) -> void:
	inventory[item] = item_count(item) + count


## Takes `count` of an item away. Returns false (and takes nothing) when Pip has fewer than that.
static func remove_item(item: String, count := 1) -> bool:
	var have := item_count(item)
	if have < count:
		return false
	if have == count:
		inventory.erase(item)
	else:
		inventory[item] = have - count
	return true


static func item_count(item: String) -> int:
	return int(inventory.get(item, 0))


static func has_item(item: String) -> bool:
	return item_count(item) > 0


static func mark_visited(screen_path: String) -> void:
	visited[screen_path] = true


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
	_played_before = float(data.get("play_seconds", 0.0))
	pebbles = int(data.get("pebbles", 0))
	party.assign(data.get("party", []))
	party_stats = (data.get("party_stats", {}) as Dictionary).duplicate(true)
	_since_msec = Time.get_ticks_msec()
