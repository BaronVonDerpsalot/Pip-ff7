class_name TownWaypoint
extends RefCounted
## The place Pip has said he is going, picked from the list on a town's big map (TownMapPanel), and the list itself: every district's named
## buildings and places, and the people and things of The Divide that stay put. It is kept in the save (GameState.towns) until he gets there.

const KEY := "waypoint"
## Pins of a map that are worth going to.
const KINDS: Array[String] = ["building", "place"]


## Places the list leaves out until he has been there: "district/pin" -> the flag that says so.
const SECRET := {"strand/cove": "found_strand_cove"}


static func secret(id: String, pin: String) -> bool:
	var flag := String(SECRET.get("%s/%s" % [id, pin], ""))
	return flag != "" and GameState.get_flag(flag) != true


static func current() -> Dictionary:
	return GameState.towns.get(KEY, {})


static func pick(place: Dictionary) -> void:
	GameState.towns[KEY] = {"district": place["district"], "name": place["name"], "at": place["at"]}


static func clear() -> void:
	GameState.towns.erase(KEY)


static func is_current(place: Dictionary) -> bool:
	var now := current()
	return not now.is_empty() and now["district"] == place["district"] and now["name"] == place["name"]


static var _joined := {}


static func _joins() -> Dictionary:
	if _joined.is_empty():
		_joined = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	return _joined


static func district_name(id: String) -> String:
	return String((_joins()["districts"] as Dictionary).get(id, {}).get("name", id.capitalize()))


## Everywhere on the list, `here`'s first: {district, name, at: [x, z]}.
static func places(here: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in WildRoads.order_from(here):
		var found: Array[Dictionary] = []
		var map: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id))
		if map is Dictionary:
			for p: Dictionary in map.get("pins", []):
				if KINDS.has(String(p["kind"])) and String(p["name"]) != "" and not secret(id, String(p["id"])):   # with no name it is a plain house, and there are a thousand of those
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
