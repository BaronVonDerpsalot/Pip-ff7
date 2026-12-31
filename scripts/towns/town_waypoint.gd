class_name TownWaypoint
extends RefCounted
## The place Pip has said he is going, picked from the list on a town's big map (TownMapPanel), and the list itself: every district's named
## buildings and places, and the people and things of The Divide that stay put. It is kept in the save (GameState.towns) until he gets there.

const KEY := "waypoint"
## Pins of a map that are worth going to.
const KINDS: Array[String] = ["building", "place"]


static func current() -> Dictionary:
	return GameState.towns.get(KEY, {})


static func pick(place: Dictionary) -> void:
	GameState.towns[KEY] = {"district": place["district"], "name": place["name"], "at": place["at"]}


static func clear() -> void:
	GameState.towns.erase(KEY)


static func is_current(place: Dictionary) -> bool:
	var now := current()
	return not now.is_empty() and now["district"] == place["district"] and now["name"] == place["name"]


static func _joins() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))


static func district_name(id: String) -> String:
	return String((_joins()["districts"] as Dictionary).get(id, {}).get("name", id.capitalize()))


## The districts in the order they are reached from `here`, `here` first.
static func order_from(here: String) -> Array[String]:
	var maps := _joins()
	var out: Array[String] = [here]
	var i := 0
	while i < out.size():
		for j: Dictionary in maps["joins"]:
			for side: Array in [["a", "b"], ["b", "a"]]:
				if String(j[side[0]][0]) == out[i] and not out.has(String(j[side[1]][0])):
					out.append(String(j[side[1]][0]))
		i += 1
	return out


## The ways out of `here` that lead to `there`, the fewest districts first.
static func exits_towards(here: String, there: String) -> Array[String]:
	var maps := _joins()
	var hops := {there: 0}
	var round_ := [there]
	while not round_.is_empty():
		var at: String = round_.pop_front()
		for j: Dictionary in maps["joins"]:
			for side: Array in [["a", "b"], ["b", "a"]]:
				var other := String(j[side[1]][0])
				if String(j[side[0]][0]) == at and not hops.has(other) and other != here:
					hops[other] = int(hops[at]) + 1
					round_.append(other)
	var found: Array[Array] = []
	for j: Dictionary in maps["joins"]:
		for side: Array in [["a", "b"], ["b", "a"]]:
			var next := String(j[side[1]][0])
			if String(j[side[0]][0]) == here and hops.has(next):
				found.append([hops[next], String(j[side[0]][1])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[String] = []
	for f in found:
		out.append(f[1])
	return out


## Everywhere on the list, `here`'s first: {district, name, at: [x, z]}.
static func places(here: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in order_from(here):
		var found: Array[Dictionary] = []
		var map: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id))
		if map is Dictionary:
			for p: Dictionary in map.get("pins", []):
				if KINDS.has(String(p["kind"])):
					found.append({"district": id, "name": String(p["name"]), "at": [float(p["x"]), float(p["y"])]})
		if id == "divide":
			var garage := KartTown.garage("divide")
			found.append({"district": id, "name": "Tad's garage", "at": [float(garage["at"][0]), float(garage["at"][1])]})
			found.append({"district": id, "name": "Dilly's ferry", "at": [80.0, 188.0]})
			found.append({"district": id, "name": "Posy's cart", "at": [DivideFolk.POSY_AT.x, DivideFolk.POSY_AT.y]})
			for stall: String in DivideFolk.STALLS:
				var at: Vector2 = DivideFolk.STALLS[stall][0]
				found.append({"district": id, "name": "%s's stall" % stall.capitalize(), "at": [at.x, at.y]})
		if found.is_empty():   # the Strand road: somewhere along it
			continue
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]) < String(b["name"]))
		out.append_array(found)
	return out
