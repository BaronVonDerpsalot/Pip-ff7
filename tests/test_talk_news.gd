extends SmokeTest
## The small speech bubble over somebody worth talking to (QuestGuide): Story3D.has_news says who has something to say that Pip
## hasn't heard. Not again straight after a talk, not for a thing to pick up, and once more when the story gives them a new line.

func _exit_tree() -> void:
	GameState.reset()


func test_news_comes_and_goes() -> void:
	GameState.reset()
	var story := Story3D.new()
	story._npcs = {
		"baker": {"id": "baker", "talk": "hello lines.txt", "again": "again lines.txt", "sets": "baker_met", "cases": ["flag:dawn | morning lines.txt"]},
		"twin_a": {"id": "twin_a", "talk": "same lines.txt"},
		"twin_b": {"id": "twin_b", "talk": "same lines.txt"},
		"ribbon": {"id": "ribbon", "talk": "a_ribbon lines.txt", "sets": "ribbon_found"},
	}
	check(story.has_news("baker"), "somebody Pip has never spoken to has news")
	check(not story.has_news("ribbon"), "a thing to pick up doesn't: that would give away where it is")
	check(not story.has_news("nobody"), "nor does somebody who isn't there")
	_told(story, "baker", "hello")
	check(not story.has_news("baker"), "nothing new straight after a talk, though they have an `again`")
	GameState.set_flag("dawn")
	check(story.has_news("baker"), "the story gave them a new line")
	_told(story, "baker", "morning")
	check(not story.has_news("baker"), "and now Pip has heard it")
	_told(story, "twin_a", "same")
	check(not story.has_news("twin_b"), "the same line from somebody else isn't news")
	story.free()


## What Story3D.talk leaves behind.
func _told(story: Story3D, id: String, conv: String) -> void:
	GameState.set_npc_flag(id, Story3D.HEARD + conv, true)
	var flag := String(story._npcs[id].get("sets", ""))
	if flag != "":
		GameState.set_flag(flag)
	GameState.set_npc_flag(id, "last", String(Story3D.pick_talk(story._npcs[id])[0]).get_slice(" ", 0))


## Somebody with small talk (THE-330) has a new one on each visit, says none of them twice while one is left, and comes back to
## what they usually say.
func test_small_talk_goes_round() -> void:
	GameState.reset()
	var def := {"id": "gideon_tread", "chats": "wk_gideon_again"}
	var n := Story3D.chat_count("gideon_tread")
	check(n >= 3, "Gideon has %d small talks" % n)
	check(Story3D.next_chat(def, "wk_gideon_again") == "", "small talk before what he usually says")
	GameState.set_npc_flag("gideon_tread", Story3D.HEARD + "wk_gideon_again", true)
	check(Story3D.next_chat(def, "wk_gideon_murk") == "", "small talk instead of a talk that isn't in `chats:`")
	for lap in 2:
		for i in n:
			check(Story3D.next_chat(def, "wk_gideon_again") == "gideon_tread_%d" % (i + 1), "visit %d isn't small talk %d" % [i, i + 1])
		check(Story3D.next_chat(def, "wk_gideon_again") == "", "his usual line never comes round again")
	GameState.set_flag("ch:wk_murk")
	check(Story3D.next_chat(def, "wk_gideon_again") == "", "small talk in the murk")
	GameState.set_flag("wickwater_done")
	check(Story3D.next_chat(def, "wk_gideon_again") != "", "no small talk after the finale")


## Every `chats:` key leads somewhere, and every small talk in lines/chats.txt belongs to somebody and can be reached.
func test_small_talk_is_wired() -> void:
	var reached := {}
	for block: Dictionary in Story3D.read_blocks():
		if not block.has("chats"):
			continue
		var talks: Array[String] = [String(block.get("talk", "")).get_slice(" ", 0), String(block.get("again", "")).get_slice(" ", 0)]
		for c: String in block.get("cases", []):
			talks.append(c.get_slice("|", 1).strip_edges().get_slice(" ", 0))
		for conv in String(block["chats"]).split(" ", false):
			check(talks.has(conv), "%s: `chats:` names %s, which they never say" % [block["id"], conv])
		var n := Story3D.chat_count(block["id"])
		check(n > 0, "%s has `chats:` and no small talk" % block["id"])
		for i in n:
			reached["%s_%d" % [block["id"], i + 1]] = true
	for line in FileAccess.get_file_as_string(Story3D.CHATS_FILE).split("\n"):
		if line.begins_with("== "):
			check(reached.has(line.trim_prefix("== ").strip_edges()), "nobody says %s" % line)


## People know when it is over, and nobody says the festival is tonight once it has been.
func test_people_keep_up_with_the_story() -> void:
	var said := {
		"mistle": "wk_mistle_after_all", "organ_1": "wk_organ_after", "toad_stomper": "wk_toad_after",
		"mr_teeterlow": "wk_teeterlow_hello_late", "her_moistness_bulratha": "wk_bulratha_hello_late", "berry_seller": "lm_berries_ripe_ask_late",
	}
	var defs := {}
	for block: Dictionary in Story3D.read_blocks():
		defs[block["id"]] = block
	GameState.reset()
	check(not NpcTurns.is_here(defs["second_drummer"]), "the swirl-eyed drummer is on the Bandstand before his chapter")
	check(NpcTurns.is_here(defs["toad_who_wont"]), "the toad isn't at home")
	StorySpine.jump("wk_murk")
	check(NpcTurns.is_here(defs["second_drummer"]), "the drummer never turns up")
	check(not NpcTurns.is_here(defs["toad_who_wont"]), "the toad is at home and by the Organ at once")
	GameState.reset()
	StorySpine.jump("wk_road")
	for flag: String in ["festival_over", "wickwater_done", "visitors_woken"]:
		GameState.set_flag(flag)
	for flag: String in ["bunting_asked", "bunting_returned", "tadpoles_asked", "tadpoles_returned", "ripe_asked", "ripe_told"]:
		GameState.flags.erase(flag)
	GameState.set_npc_flag("organ_1", "woken", true)
	for id: String in said:
		var got := String(Story3D.pick_talk(defs[id])[0]).get_slice(" ", 0)
		check(got == said[id], "%s says %s after the finale, not %s" % [id, got, said[id]])


## The sash is offered, then bought by asking again, and only with the pebbles for it.
func test_pebbles_buy_a_sash() -> void:
	GameState.reset()
	Inventory.ensure_started()   # a new run's own pebbles would land on top
	var def := {}
	for block: Dictionary in Story3D.read_blocks():
		if block["id"] == "cloth_seller":
			def = block
	for flag: String in ["flannel_asked", "flannel_given", "flannel_told"]:
		GameState.set_flag(flag)
	check(Story3D.pick_talk(def)[1] == "sash_offered", "the sash isn't offered")
	GameState.set_flag("sash_offered")
	GameState.pebbles = 19
	check(String(Story3D.pick_talk(def)[0]).begins_with("lm_cloth_sash_short"), "19 pebbles buy a sash that costs 20")
	GameState.pebbles = 21
	check(Story3D.pick_talk(def)[1] == "sash_bought", "21 pebbles don't buy it")
	GameState.set_flag("sash_bought")
	Story3D.apply_on_set(def, "sash_bought")
	check(GameState.pebbles == 1 and GameState.item_count("marshals_sash") == 1, "the sash cost the wrong amount, or never came")
	check(String(Story3D.pick_talk(def)[0]).begins_with("lm_cloth_again"), "he sells it twice")


## Nutley can send Pip to her at any time, so her answer has to come before anything she says about the pots.
func test_pellicott_answers_the_treaty_after_the_pots() -> void:
	GameState.reset()
	var def := {}
	for block: Dictionary in Story3D.read_blocks():
		if block["id"] == "hazel_pellicott":
			def = block
	for flag: String in ["tiptoe_given", "tiptoe_paid"]:
		GameState.set_flag(flag)
		GameState.flags.erase("treaty_pellicott")
		GameState.set_flag("treaty_asked")
		check(Story3D.pick_talk(def)[1] == "treaty_pellicott", "she won't say who won once %s" % flag)
		GameState.set_flag("treaty_pellicott")
		check(String(Story3D.pick_talk(def)[0]).begins_with("wk_pellicott_tiptoe"), "her pots talk is gone once %s" % flag)
