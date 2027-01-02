class_name MapFinds
extends RefCounted
## The purple "?" on the maps: everything worth a visit that Pip hasn't been to (docs/recipes/map.md). What he has walked up to is
## kept with the run in GameState.flags, so a loaded save remembers. WorldMapData (Wickwater) and TownMapData (Tidesend) say what
## there is; most of it comes from data they already have, so a new place, quest or person in trouble shows with nothing to add.

const COLOUR := Color("9b4fd0")
const PREFIX := "found_"


static func been(key: String) -> bool:
	return GameState.flags.has(PREFIX + key)


## No QuestLog.refresh: nothing in a quest asks about the map.
static func mark(key: String) -> void:
	GameState.flags[PREFIX + key] = true


## Marks every entry `p` is within reach of. Entries: {key, pos, r}.
static func walk(entries: Array[Dictionary], p: Vector2) -> void:
	for e in entries:
		if e.has("r") and p.distance_to(e["pos"]) <= float(e["r"]):
			mark(e["key"])


## Where the "?"s go: what he hasn't been to, less anything a quest mark already points at.
static func left(entries: Array[Dictionary], markers: Array[Dictionary]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e in entries:
		if e.has("r") and been(e["key"]):
			continue
		if markers.any(func(m: Dictionary) -> bool: return (m["pos"] as Vector2).distance_to(e["pos"]) < 2.0):
			continue
		out.append(e["pos"])
	return out
