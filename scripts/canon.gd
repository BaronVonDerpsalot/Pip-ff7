class_name Canon
extends RefCounted
## What the player decides about the world without being told so: a character asks Pip a question, and the answer she picks is
## kept (docs/recipes/canon-questions.md). In a lines file a choice ends in its tag, `> "Words" -> next | canon:crate=all`.
## The pick is the story flag canon:crate = "all", so it is in the save; QuestLog checks it with canon:crate=all (that answer)
## or canon:crate (any); and {canon:crate} in a line is the words she picked. A line whose question hasn't been answered is left out.
##
## Every pick is also written down in plain English, for the maker to read: user://the_minutes.txt, on the player's own
## computer. It is only ever added to, so it outlives a new game or a deleted save. A copy that has been set up for it also posts
## the pick to the user's private sheet, and knows what was picked on her other devices (AnswerPost).

const LINES := "res://lines/canon.txt"
const MINUTES := "user://the_minutes.txt"
const HEADER := "What Pip was asked, and what he said. The newest answers are at the bottom.\n"

## Where picks are written down; "" for nowhere (probes, and the tests that don't look at it).
static var minutes := "" if DisplayServer.get_name() == "headless" else MINUTES
static var _words := {}   # "crate=all" -> the words on that choice


## Keeps the answer in `tag` ("crate=all") and writes it down with who asked what.
static func pick(tag: String, asker: String, question: String, said: String) -> void:
	GameState.set_flag("canon:" + tag.get_slice("=", 0), tag.get_slice("=", 1))
	note(tag, asker, question, said)


## Writes an answer down, whichever way it is kept (`tag` is the flag for the ones picked in a cutscene, as in Nanny Thrupp's story).
static func note(tag: String, asker: String, question: String, said: String) -> void:
	if minutes == "":
		return
	var now := Time.get_datetime_string_from_system(false, true).left(16)
	AnswerPost.add(tag, asker, question, said, now)
	var fresh := not FileAccess.file_exists(minutes)
	var file := FileAccess.open(minutes, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		push_warning("Canon: can't write %s" % minutes)
		return
	if fresh:
		file.store_string(HEADER)
	file.seek_end()
	file.store_string("\n%s\n%s: %s\nPip: %s\n(%s)\n" % [now, asker, question, said, tag])


## The answer picked for `question`, or "" if nobody has asked yet.
static func answer(question: String) -> String:
	return str(GameState.get_flag("canon:" + question, ""))


## The answer to go by: this save's, else the newest from her other devices, else "".
static func known(question: String) -> String:
	var said := answer(question)
	return said if said != "" else AnswerPost.answer(question)


## Does "crate=all" (that answer, here or on another of her devices) hold? "crate" is any answer in this save only: it is what
## decides whether to ask. "tale_tidesend_crab" is an answer picked in a cutscene, here or on another device.
static func holds(tag: String) -> bool:
	if tag.begins_with("tale_"):
		return GameState.get_flag(tag) == true or (not GameState.flags.has(tag) and AnswerPost.told(tag))
	if tag.contains("="):
		return known(tag.get_slice("=", 0)) == tag.get_slice("=", 1)
	return answer(tag) != ""


## `text` with each {canon:id} as the words picked, or "" if one of them hasn't been.
static func fill(text: String) -> String:
	var at := text.find("{canon:")
	while at >= 0:
		var end := text.find("}", at)
		var id := text.substr(at + 7, end - at - 7)
		var said: String = words().get("%s=%s" % [id, known(id)], "")
		if said == "":
			return ""
		text = text.left(at) + said + text.substr(end + 1)
		at = text.find("{canon:", at + said.length())
	return text


## Every answer in lines/canon.txt: "crate=all" to its words.
static func words() -> Dictionary:
	if _words.is_empty():
		for line in FileAccess.get_file_as_string(LINES).split("\n"):
			if line.begins_with(">"):
				var c := DialogueBox.parse_choice(line)
				if c.canon != "":
					_words[c.canon] = c.text
	return _words
