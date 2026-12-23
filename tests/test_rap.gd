extends SmokeTest
## Pip's freestyle (docs/recipes/rap.md): his ready-written raps, and how the words are timed.


func test_every_word_has_a_verse_with_it_in() -> void:
	check(RapBook.words().size() >= 9, "too few words to pick three goes of three cards")
	for word in RapBook.words():
		var verse := RapBook.lines(word)
		check(verse.size() == RapBook.VERSE, "%s has %d lines" % [word, verse.size()])
		check(" ".join(verse).contains(word.to_upper()), "%s isn't in its own verse in capitals" % word)
	for part in ["lost", "end_1", "end_2"]:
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
		check(rap.size() == 16 and not " ".join(rap).contains("{"), "the rap isn't sixteen whole lines")


func test_the_rhyme_lands_on_the_beat() -> void:
	for line in ["One.", "I waved at the MOON and it didn't wave back.", "Go on. Run."]:
		var t := RapWords.times(line.split(" ", false))
		check(t[0] == 0.0, "'%s' starts late" % line)
		check(t.size() == 1 or is_equal_approx(t[-1], RapWords.RHYME), "'%s' ends off the beat" % line)
		for i in range(1, t.size()):
			check(t[i] > t[i - 1], "two words at once in '%s'" % line)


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
