extends Node
## Reads every conversation in lines/divide.txt the way the game does, and says what doesn't work. Run the scene beside it.
## Lines nobody says, choices that go nowhere, and tags left in names. Drop it once the town plays these lines itself.

const FILE := "res://lines/divide.txt"


func _ready() -> void:
	var bad := 0
	var count := 0
	var lines := 0
	for m in RegEx.create_from_string("(?m)^== (\\S+)").search_all(FileAccess.get_file_as_string(FILE)):
		var id := m.get_string(1)
		var talk := DialogueBox.load_conversation(id, FILE)
		count += 1
		lines += talk.size()
		if talk.is_empty():
			bad += 1
			print("FAIL empty: ", id)
		for l: Dictionary in talk:
			if String(l.speaker).contains("[") or String(l.text).strip_edges() == "":
				bad += 1
				print("FAIL line: ", id, " ", l)
			for c: Dictionary in l.choices:
				if c.goto != "" and DialogueBox.load_conversation(c.goto, FILE).is_empty():
					bad += 1
					print("FAIL choice: ", id, " ", c)
	print("DIVIDE LINES: %d conversations, %d lines, %d bad" % [count, lines, bad])
	get_tree().quit(1 if bad else 0)
