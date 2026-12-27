class_name KartParts
extends RefCounted
## The garage's parts (THE-361): which there are (data/kart/parts.json), which Pip owns, the kart he has built, and what it does to the
## driving. What he owns and has built are flags in GameState, so they go in the save and a new game starts with the red kart.

const FILE := "res://data/kart/parts.json"
const BUILT := "kart_build"          ## the flag for the kart he last built: {body, wheels, exhaust, top, colour}
const OWNS := "kart_part_"           ## and one for each part: kart_part_teapot
## The red kart, the middle of everything.
const RED := {"body": "red", "wheels": "plain", "exhaust": "plain", "top": "none", "colour": "red"}

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data


static func kinds() -> Array:
	return data()["kinds"]


## Every part of one kind, or the colours.
static func all_of(kind: String) -> Array:
	if kind == "colour":
		return data()["colours"]
	for k: Dictionary in kinds():
		if k["id"] == kind:
			return k["parts"]
	return []


## One part, or the first of its kind if there is none called that (an old save, say).
static func part(kind: String, id: String) -> Dictionary:
	var parts := all_of(kind)
	for p: Dictionary in parts:
		if p["id"] == id:
			return p
	return parts[0]


static func owns(p: Dictionary) -> bool:
	return not p.has("from") or GameState.get_flag(OWNS + String(p["id"])) == true


static func give(p: Dictionary) -> void:
	GameState.set_flag(OWNS + String(p["id"]))


## The kart he last built, with anything he doesn't own put back to the red kart's.
static func build() -> Dictionary:
	var kept: Variant = GameState.get_flag(BUILT)
	var out := RED.duplicate()
	if kept is Dictionary:
		for kind: String in RED:
			var p := part(kind, String((kept as Dictionary).get(kind, RED[kind])))
			if owns(p):
				out[kind] = p["id"]
	return out


static func keep(b: Dictionary) -> void:
	GameState.set_flag(BUILT, b.duplicate())


static func colour(b: Dictionary) -> Color:
	return Color(String(part("colour", b.get("colour", "red"))["colour"]))


## Puts a build's shares on a kart. The red kart's are all exactly 1.
static func fit(body: KartBody, b: Dictionary) -> void:
	var share := {"pace": 1.0, "grip": 1.0, "turn": 1.0, "push": 1.0, "weight": 1.0, "long": 1.0, "hard": 1.0}
	for k: Dictionary in kinds():
		var drive: Dictionary = part(k["id"], b.get(k["id"], RED[k["id"]])).get("drive", {})
		for what: String in drive:
			share[what] *= float(drive[what])
	body.own_pace = share["pace"]
	body.own_grip = share["grip"]
	body.own_turn = share["turn"]
	body.own_push = share["push"]
	body.weight = share["weight"]
	body.boost_long = share["long"]
	body.boost_hard = share["hard"]


# --- Coming by them ---------------------------------------------------------------------------------------------------------------------

## What Pip is given for talking to people: `heard` is conversation -> times (TownFolk). Returns the new parts, which are his now.
static func from_talk(heard: Dictionary) -> Array[Dictionary]:
	return _earn(func(from: Dictionary) -> bool:
		if not from.has("talk"):
			return false
		var times := 0
		for id: String in heard:
			if id == from["talk"] or id.begins_with(String(from["talk"]) + "_"):
				times += int(heard[id])
		return times >= int(from["times"]))


## What he wins in a race: `behind` is the ids of everybody he finished ahead of. One thing a race from each rival.
static func from_race(won: bool, behind: Array) -> Array[Dictionary]:
	var had := {}
	for k: Dictionary in kinds():
		for p: Dictionary in k["parts"]:
			had[p["id"]] = owns(p)
	return _earn(func(from: Dictionary) -> bool:
		if from.has("after") and not had[from["after"]]:
			return false
		return won if from.has("win") else behind.has(from.get("beat", "")))


static func _earn(by: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: Dictionary in kinds():
		for p: Dictionary in k["parts"]:
			if not owns(p) and by.call(p["from"]):
				give(p)
				out.append(p)
	return out


## "Bartle's tall hat and the boat on wheels", for telling him.
static func names(parts: Array[Dictionary]) -> String:
	var words := PackedStringArray()
	for p in parts:
		words.append(String(p["got"]))
	if words.size() < 2:
		return "".join(words)
	return ", ".join(words.slice(0, -1)) + " and " + words[-1]


# --- Sounds made in code --------------------------------------------------------------------------------------------------------------------

## What the exhaust adds to a fart: a whistle from the spout, or a low note from the tuba. {pitch, wave} (wave null for the plain pipe).
static func voice(exhaust: String) -> Dictionary:
	match exhaust:
		"teapot": return {"pitch": 1.35, "wave": wave([[1500.0, 0.35], [2250.0, 0.12]], 0.45, 0.10)}
		"tuba": return {"pitch": 0.72, "wave": wave([[87.3, 0.5], [174.6, 0.3], [261.9, 0.16], [349.2, 0.08]], 0.9, 0.06)}
	return {"pitch": 1.0, "wave": null}


static func bell() -> AudioStreamWAV:
	return wave([[880.0, 0.4], [1760.0 * 1.19, 0.2], [2640.0, 0.14], [4180.0, 0.07]], 1.1, 0.002)


## Pure notes ([hz, loudness]) that swell for `rise` seconds and die away.
static func wave(notes: Array, seconds: float, rise: float) -> AudioStreamWAV:
	var n := int(22050 * seconds)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := i / 22050.0
		var v := 0.0
		for note: Array in notes:
			v += sin(TAU * float(note[0]) * t) * float(note[1])
		var k := 1.0 - t / seconds
		bytes.encode_s16(i * 2, int(clampf(v * minf(t / rise, 1.0) * k * k, -1.0, 1.0) * 26000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = bytes
	return wav
