extends Node
## The played game shows no developer text in Wickwater's corner, and the debug menu's "FPS and info" brings it back
## (THE-247). `godot --headless --path . res://tools/first_sight_probe/dev_text.tscn`, then read the PASS and FAIL lines.

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null   # so the scene change doesn't free this probe
	get_tree().change_scene_to_file("res://scenes/wickwater_3d.tscn")
	await get_tree().scene_changed
	var w := get_tree().current_scene
	w.get("_story").set("links_on", false)
	for i in 60:
		await get_tree().process_frame
	w.call("_update_hud")
	_check(not (w.get("_label") as Label).visible, "no developer line while playing")
	_check(_raw(w) == "", "no maker's notes in the names of places: '%s'" % _raw(w))
	DebugMenu.show_fps = true
	w.call("_update_hud")
	var l := w.get("_label") as Label
	_check(l.visible and l.text.contains("chunks"), "the debug menu's FPS and info shows it: '%s'" % l.text)
	print("PROBE RESULT ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(mini(_fails, 1))


## The first place name that still carries a note for the makers, or "".
func _raw(w: Node) -> String:
	var text := JSON.stringify(w.get("layout"))
	for bit: String in ["(npc:", "(quest:", "(the way", "overworld ("]:
		if text.contains(bit):
			return bit
	return ""


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	if not ok:
		_fails += 1
