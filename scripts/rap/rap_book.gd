class_name RapBook
extends RefCounted
## Pip's ready-written raps and what he says round them (lines/raps.txt), for when none can be written live.

const FILE := "res://lines/raps.txt"
const VERSE := 4          # lines to a verse of the music
const EACH := 8           # lines he has on each of his words
const LONG := 40          # lines in the whole thing
const NOT_WORDS: Array[String] = ["rap_", "end_", "open_", "hook", "lost"]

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
		if not NOT_WORDS.any(func(start: String) -> bool: return part.begins_with(start)):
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


## The whole rap from words he has verses for: an opening, the three with the hook between them, an ending.
static func rap(three: Array[String]) -> Array[String]:
	var out: Array[String] = []
	out.append_array(lines(["open_1", "open_2"].pick_random()))
	for i in three.size():
		out.append_array(lines(three[i]))
		if i < three.size() - 1:
			out.append_array(lines("hook"))
	for line in lines(["end_1", "end_2"].pick_random()):
		out.append(line.format({"a": three[0].to_upper(), "b": three[1].to_upper(), "c": three[2].to_upper()}))
	return out
