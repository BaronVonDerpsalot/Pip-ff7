extends "res://scratch/tad_day/evening.gd"
## The day moving on with its main quest, in the whole of Tidesend (scratch).
##   xvfb-run ... --fixed-fps 60 res://scratch/day_moves/shots.tscn -- --pics=<dir>


func _go() -> void:
	GameState.reset()
	GameState.set_flag("firefly_joined")
	var all := await open("divide")
	var here: Node3D = all.get("here")
	var quest := here.get("quest") as DivideQuest
	quest.folk.heard["dv_arrive"] = 1
	quest.folk.heard["dv_arrive_after"] = 1
	here.call("put_pip", Vector2(38, 226))
	here.call("_follow", 1.0, true)
	await frames(100)
	for i in 900:   # the talks on arriving, read through
		var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
		if box != null and box.is_processing_unhandled_input():
			box._shown = 9999
			box._next()
		elif box == null and bool(here.call("at_ease")):
			break
		await frames(8)
	print("at ease: ", here.call("at_ease"))
	for stage: Array in [["morning", []], ["day", ["has_drain", "has_flood"]], ["golden", ["has_hold", "drained"]]]:
		for k: String in stage[1]:
			quest.set(k, true)
		var kept: Dictionary = GameState.towns.get("divide", {})
		for k: String in stage[1]:
			kept[k] = true
		GameState.towns["divide"] = kept
		var faded := false
		for i in 600:
			faded = faded or bool(all.get("_fading"))
			if quest.tad.dusk.look == stage[0] and not bool(all.get("_fading")):
				break
			await get_tree().process_frame
		await frames(30)
		ok(quest.tad.dusk.look == stage[0] and faded == (stage[0] != "morning") and not bool(here.get("held")),
				"%s: the light is %s, faded %s, held %s" % [stage[0], quest.tad.dusk.look, faded, here.get("held")])
		await snap(stage[0])
	get_tree().quit()
