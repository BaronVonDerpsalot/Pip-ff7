class_name RapBook
extends RefCounted
## Pip's ready-written raps and what he says round them (lines/raps.txt), for when none can be written live.

const FILE := "res://lines/raps.txt"
const VERSE := 4

static var _parts := {}


static func lines(part: String) -> Array[String]:
	if _parts.is_empty():
		var now := ""
		for raw in FileAccess.get_file_as_string(FILE).split("\n"):
			var line := raw.strip_edges()
			if line.begins_with("== "):
				now = line.trim_prefix("== ")
				var none: Array[String] = []
				_parts[now] = none
			elif line != "" and not line.begins_with("#") and now != "":
				_parts[now].append(line)
	var none_written: Array[String] = []
	return _parts.get(part, none_written)


## The words he has a verse for.
static func words() -> Array[String]:
	lines("")
	var out: Array[String] = []
	for part: String in _parts:
		if not (part.begins_with("rap_") or part.begins_with("end_") or part == "lost"):
			out.append(part)
	return out


## The word of his that `said` is, or "" when it isn't one.
static func known(said: String) -> String:
	for word in words():
		for one in said.to_lower().split(" "):
			if one == word.to_lower() or one == word.to_lower() + "s":
				return word
	return ""


## Three different words of his for the three he was given: his own where he has them, anything where he hasn't.
static func instead(given: Array[String]) -> Array[String]:
	var spare := words()
	spare.shuffle()
	var out: Array[String] = []
	for said in given:
		var own := known(said)
		out.append(own if own != "" and own not in out else "")
	for word in out:
		spare.erase(word)
	for i in out.size():
		if out[i] == "":
			out[i] = spare.pop_back()
	return out


## The whole rap, a line to a line, from words he has verses for.
static func rap(three: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for word in three:
		out.append_array(lines(word))
	for line in lines(["end_1", "end_2"].pick_random()):
		out.append(line.format({"a": three[0].to_upper(), "b": three[1].to_upper(), "c": three[2].to_upper()}))
	return out
