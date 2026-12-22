extends SmokeTest
## Firefly's two forms (THE-279): a light at Pip's side, and the beetle whenever a talk has a line of hers in it.


func _enter_tree() -> void:
	GameState.reset()


func _exit_tree() -> void:
	GameState.reset()


func _until(done: Callable) -> bool:
	for i in 400:
		if done.call():
			return true
		await frames(1)
	return done.call()


func test_she_comes_out_for_her_own_lines_only() -> void:
	var her := Firefly3D.new()
	add_child(her)
	her.settle()
	await frames(3)
	check(her.form == 0.0 and not her._body.visible, "she has a body with nobody talking")
	var box := DialogueBox.open(get_tree(), "marsh_bin", false, "res://lines/bins.txt")
	await frames(20)
	check(her.form == 0.0, "she came out for a talk she isn't in")
	box.free()
	box = DialogueBox.open(get_tree(), "marsh_dead_end", false, "res://lines/bins.txt")
	check(await _until(func() -> bool: return her.form >= 1.0), "she stayed a light in her own talk")
	check(her._body.visible, "her body isn't shown")
	box.free()
	check(await _until(func() -> bool: return her.form <= 0.0), "she never went back to being a light")
	her.stay = true
	check(await _until(func() -> bool: return her.form >= 1.0), "she doesn't show herself while she waits at her game")
	her.queue_free()
	await frames(2)


func test_nobody_wears_her_old_body() -> void:
	for sp: Dictionary in MinigameSpots.spots():
		check(String(sp.get("creature", "")) != "firefly", "%s is hosted by the old Firefly" % sp.get("id", ""))
	var lullaby: Dictionary = MinigameSpots.spots().filter(func(s: Dictionary) -> bool: return s.get("id", "") == "pond_lullaby")[0]
	check(not FireflyCompanion.hosts(lullaby), "the lullaby has no host before she has joined")
	GameState.set_flag(FireflyFollower.FLAG)
	check(FireflyCompanion.hosts(lullaby), "there would be two Fireflies at the lullaby")
