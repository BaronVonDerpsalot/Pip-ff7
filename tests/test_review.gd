extends SmokeTest
## The review list (ReviewList, data/review/): every item points somewhere real, verdicts are remembered, and a
## jump never touches the real run or its saves.

const STORE := "user://test_review/"
const REAL := "user://test_saves_review/"


func _enter_tree() -> void:
	ReviewList.store = ProjectSettings.globalize_path(STORE)
	SaveGame.folder = REAL


func _exit_tree() -> void:
	ReviewList.store = ""
	var dir := DirAccess.open(STORE)
	if dir != null:
		for file in dir.get_files():
			dir.remove(file)
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	GameState.reset()


func test_items_point_somewhere_real() -> void:
	var chapters := StorySpine.chapters().map(func(c: Dictionary) -> String: return c["id"])
	var items := ReviewList.items()
	check(not items.is_empty(), "no review items found")
	for it in items:
		var id: String = it["id"]
		check(it.get("title", "") != "" and not (it.get("look", []) as Array).is_empty(), "%s: no title or look" % id)
		var j: Dictionary = it.get("jump", {})
		if j.has("game"):
			check(MinigameSpots.minigames().has(j["game"]), "%s: no minigame %s" % [id, j["game"]])
		else:
			check(ResourceLoader.exists(j.get("scene", ReviewList.WORLD)), "%s: no scene" % id)
		if j.has("chapter"):
			check(j["chapter"] in chapters, "%s: no chapter %s" % [id, j["chapter"]])


func test_verdicts_are_remembered() -> void:
	var items := ReviewList.items()
	var first := items[0]
	var second := items[1]
	var before := ReviewList.pending().size()
	ReviewList.record(first, "good")
	ReviewList.record(second, "skip")
	var left := ReviewList.pending()
	check(left.size() == before - 1, "a good verdict didn't take its item off the list")
	check(left[-1]["id"] == second["id"], "a skipped item didn't go to the bottom")
	var again := first.duplicate()
	again["rev"] = 2
	check(ReviewList.verdict_of(again, ReviewList.results()) == "", "a new rev didn't ask again")
	check(FileAccess.get_file_as_string(STORE + "results.md").contains(first["id"]), "results.md doesn't name the item")


func test_jump_keeps_the_real_run() -> void:
	GameState.reset()
	GameState.set_flag("real_run_marker")
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	list._keep()
	SaveGame.new_game()
	ReviewList._set_up({"chapter": "wk_tutorial", "flags": {"tadpoles_asked": true}})
	check(SaveGame.folder == ReviewList.SANDBOX, "saves aren't sent to the sandbox")
	check(GameState.get_flag("tadpoles_asked") and not GameState.get_flag("real_run_marker"), "the scratch run isn't set up")
	ReviewList.on_title()
	check(SaveGame.folder == REAL, "the real save folder didn't come back")
	check(GameState.get_flag("real_run_marker") and not GameState.get_flag("tadpoles_asked"), "the real run didn't come back")
