extends SmokeTest
## Pip's freestyle (docs/recipes/rap.md): his ready-written raps, and how the words are timed.


func test_every_word_has_a_verse_with_it_in() -> void:
	check(RapBook.words().size() >= 9, "too few words to pick three goes of three cards")
	for word in RapBook.words():
		var verse := RapBook.lines(word)
		check(verse.size() == RapBook.EACH, "%s has %d lines" % [word, verse.size()])
		check(" ".join(verse).contains(word.to_upper()), "%s isn't in its own verse in capitals" % word)
	for part in ["lost", "end_1", "end_2", "open_1", "open_2", "hook"]:
		check(RapBook.lines(part).size() == RapBook.VERSE, "%s isn't four lines" % part)
	for part in ["rap_ask", "rap_got", "rap_missed", "rap_misheard", "rap_stall"]:
		check(not RapBook.lines(part).is_empty(), "%s isn't written" % part)
	for id in ["tent_rap_first", "tent_rap_after"]:
		check(not DialogueBox.load_conversation(id, Room3D.LINES).is_empty(), "%s isn't written" % id)


func test_he_makes_do_with_words_he_knows() -> void:
	for n in 20:
		var three := RapBook.instead(["helicopter", "Spoons", "spoon"] as Array[String])
		check(three[1] == "spoon", "he misheard one he knew: %s" % three[1])
		check(three[0] != three[1] and three[1] != three[2] and three[0] != three[2], "the same word twice: %s" % [three])
		var rap := RapBook.rap(three)
		check(rap.size() == RapBook.LONG and not " ".join(rap).contains("{"), "the rap isn't forty whole lines")


func test_the_rhyme_lands_on_the_beat() -> void:
	for line in ["One.", "I waved at the MOON and it didn't wave back.", "Go on. Run."]:
		var t := RapWords.times(line.split(" ", false))
		check(t[0] == 0.0, "'%s' starts late" % line)
		check(t.size() == 1 or is_equal_approx(t[-1], RapWords.RHYME), "'%s' ends off the beat" % line)
		for i in range(1, t.size()):
			check(t[i] > t[i - 1], "two words at once in '%s'" % line)


func test_every_line_has_its_four_beats() -> void:
	var parts := RapBook.words()
	parts.append_array(["lost", "end_1", "end_2", "open_1", "open_2", "hook"])
	for part in parts:
		for line in RapBook.lines(part):
			var words := line.split(" ", false)
			var on := Array(words).filter(func(w: String) -> bool: return w.contains("*"))
			check(on.size() == 4 and words[-1].contains("*"), "not four beats ending on the rhyme: %s" % line)
			var t := RapWords.times(words)
			var beat := 0.0
			for i in words.size():
				check(i == 0 or t[i] > t[i - 1], "two words at once: %s" % line)
				if words[i].contains("*"):
					check(is_equal_approx(t[i], beat), "'%s' is off the beat in: %s" % [words[i], line])
					beat += 1.0
			check(t[0] > -1.0, "it starts before the line in front has ended: %s" % line)
			var before := 0
			for tick in RapWords.ticks(words, t):
				before += 1 if tick.x < -0.01 else 0
			check(before <= 2, "more than two syllables of run-up: %s" % line)


func test_syllables() -> void:
	var want := {"ice": 1, "puddle": 2, "TUESDAY,": 2, "everyone's": 3, "asked": 1, "wanted": 2, "something.": 2, "the": 1, "I": 1, "opposite.\"": 3}
	for word: String in want:
		check(RapWords.syllables(word) == want[word], "%s has %d" % [word, RapWords.syllables(word)])


func test_he_has_a_sound_for_every_syllable() -> void:
	var parts := RapBook.words()
	parts.append_array(["lost", "end_1", "end_2", "open_1", "open_2", "hook"])
	for part in parts:
		for word in " ".join(RapBook.lines(part)).split(" ", false):
			var got := RapVoice.sounds(word)
			check(got.size() == RapWords.syllables(word), "%s: %s" % [word, got])
			for sound in got:
				check(sound in RapVoice.HAS, "he has no '%s'" % sound)
	for pair: Array in [["moon,", "spoon"], ["night.", "right"], ["snail", "tail"], ["me", "sea."], ["song,", "long"]]:
		check(RapVoice.sounds(pair[0]) == RapVoice.sounds(pair[1]), "%s and %s don't rhyme" % pair)
	for note in RapVoice.NOTES:
		check(ResourceLoader.exists(RapVoice.FILE % ["hoy", note]), "note %d is missing" % note)


func test_only_her_words_are_big() -> void:
	for word in ["SPOONS", "MOON,", "\"ICE"]:
		check(RapWords.hers(word), "%s isn't one of hers" % word)
	for word in ["I", "\"D'you", "A", "Moon", "...", "I'm"]:
		check(not RapWords.hers(word), "%s is taken for one of hers" % word)


func test_no_listener_is_no_trouble() -> void:
	var ears := RapEars.new()
	add_child(ears)
	await frames(2)
	ears.listen()
	ears.rap(["a", "b", "c"] as Array[String])
	check(not ears.usable and not ears.live, "there is a cartridge in the test")
	ears.queue_free()
