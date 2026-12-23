extends SmokeTest
## The running gags meeting each other (GagMeets, THE-308): nothing until Pip knows both halves, each once, the well's parcel in
## order, and none of it moves anybody's own story on.

const FLAGS := {
	"meet_goose_bath": {"dustin": 5, "goslings_mother_met": true},
	"meet_statue_knees": {"statue_met": true, "well_talks": 3},
	"meet_statue_dance": {"statue_met": true, "clock_jigs": 1},
	"meet_snail_goslings": {"goslings": 2, "parcel_talks": 1},
	"meet_bin_goslings": {"goslings": 1, "bin_home_sits": 1},
}


func _exit_tree() -> void:
	GameState.reset()


func _who(conv: String) -> String:
	for who: String in GagMeets.WHO:
		if conv in GagMeets.WHO[who]:
			return who
	return ""


func test_nothing_until_he_knows_both() -> void:
	GameState.reset()
	for who: String in GagMeets.WHO:
		check(GagMeets.take(who) == "", "%s has something to say in a new game" % who)
	for conv: String in FLAGS:
		for only: String in FLAGS[conv]:
			GameState.reset()
			GameState.set_flag(only, FLAGS[conv][only])
			check(GagMeets.take(_who(conv)) == "", "%s with only %s" % [conv, only])


func test_each_once() -> void:
	for conv: String in FLAGS:
		GameState.reset()
		for flag: String in FLAGS[conv]:
			GameState.set_flag(flag, FLAGS[conv][flag])
		check(GagMeets.take(_who(conv)) == conv, "%s doesn't come up" % conv)
		check(GagMeets.take(_who(conv)) == "", "%s comes up twice" % conv)


func test_the_wells_parcel() -> void:
	GameState.reset()
	GameState.set_flag("parcel_talks", 1)
	GameState.set_flag("parcel_seen", ParcelSnail.place_now())
	GameState.set_flag("well_talks", 3)
	check(ParcelSnail.conversation() == "parcel_again_1", "the snail brings it up first")
	check(WishingWell.conversation("well:a") == "meet_well_parcel", "the well isn't waiting in")
	check(WishingWell.conversation("well:a") == "well_spoon", "the well doesn't go back to its spoon")
	check(ParcelSnail.conversation() == "meet_snail_well", "the snail has nothing to say for himself")
	check(ParcelSnail.conversation() == "parcel_again_2", "the snail doesn't go back to his own")
	check(WishingWell.conversation("well:b") == "meet_well_delivered", "the well doesn't get its parcel")
	check(int(GameState.get_flag("well_talks", 0)) == 3 and int(GameState.get_flag("parcel_talks", 0)) == 1, "it moved their own story on")


func test_the_words_are_there() -> void:
	for who: String in GagMeets.WHO:
		for conv: String in GagMeets.WHO[who]:
			check(not DialogueBox.load_conversation(conv, GagMeets.file_of(conv, "")).is_empty(), "%s has no lines" % conv)
