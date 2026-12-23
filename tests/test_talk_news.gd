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
