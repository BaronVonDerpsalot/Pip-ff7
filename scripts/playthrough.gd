class_name Playthrough
extends RefCounted
## The rough start-to-end run (M8, THE-71): each placeholder scene plays once where lines/playthrough_map.txt
## puts it, and a few scenes send Pip on to the overworld. Switched on by the title's "Rough run" (story flag
## "rough_run"); the slice's own game is untouched without it. Lines: lines/playthrough.txt, both files made by
## tools/story/make_playthrough.py from the placeholder-lines return. Brainstorm wording, not canon.

const LINES := "res://lines/playthrough.txt"
const MAP := "res://lines/playthrough_map.txt"
const FLAG := "rough_run"

## The overworld marker Pip appears at next (set before changing to the overworld).
static var arrive_marker := "H1"
## Debug menu: which overworld the Rough run uses. "" is the one in the map file; "flat" and "map" are the fallbacks.
static var overworld_override := ""
const OVERWORLDS := {"flat": "res://scenes/overworld_flat.tscn", "map": "res://scenes/overworld_3d.tscn"}
static var _map := {}


static func active() -> bool:
	return GameState.get_flag(FLAG)


static func _load() -> void:
	if not _map.is_empty():
		return
	_map = {"where": {}, "after": {}, "hub": {}, "overworld_scene": "", "start": "", "order": []}
	var f := FileAccess.open(MAP, FileAccess.READ)
	if f == null:
		push_warning("No %s" % MAP)
		return
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := Array(line.split("|")).map(func(s: String) -> String: return s.strip_edges())
		var head: String = parts[0]
		if head.begins_with("after "):
			_map.after[head.substr(6)] = parts.slice(1)
		elif head.begins_with("hub "):
			_map.hub[head.substr(4)] = parts[1]
		elif head == "overworld_scene" or head == "start":
			_map[head] = parts[1]
		else:
			_map.where[head] = parts[1]
			_map.order.append(head)


static func overworld_scene() -> String:
	_load()
	return OVERWORLDS.get(overworld_override, _map.overworld_scene)


static func start_screen() -> String:
	_load()
	return "res://scenes/screens/%s.tscn" % _map.start


static func hub_screen(marker: String) -> String:
	_load()
	return "res://scenes/screens/%s.tscn" % _map.hub.get(marker, "")


## Scene ids that play at `where` (a screen id or a zone name), in run order.
static func scenes_at(where: String) -> Array[String]:
	_load()
	var out: Array[String] = []
	for id: String in _map.order:
		if _map.where[id] == where:
			out.append(id)
	return out


static func done(id: String) -> bool:
	return GameState.get_flag("beat:" + id)


## Plays one scene's box and waits for it to end; remembers it. Returns false if it had already played.
static func play(tree: SceneTree, id: String, at_top := false) -> bool:
	if done(id):
		return false
	var box := DialogueBox.open(tree, id, at_top, LINES)
	if box == null:
		return false
	GameState.set_flag("beat:" + id)
	await box.finished
	return true


## Called by a Screen as it loads: plays the scenes placed on it, then follows an "after" if one fired.
static func on_screen(screen: Screen) -> void:
	if not active():
		return
	var tree := screen.get_tree()
	var id_here := screen.scene_file_path.get_file().get_basename()
	var ids := scenes_at(id_here)
	if ids.is_empty():
		return
	# Let the arrival fade, the first-visit lines and any cutscene finish first.
	await tree.create_timer(0.8).timeout
	while ScreenChanger.busy or Cutscene.running or DialogueBox.is_open(tree):
		await tree.process_frame
	for id in ids:
		if done(id):
			continue
		screen.pip.talking = true
		await play(tree, id, screen.pip.global_position.y > Screen.VIEW.y * 0.5)
		screen.pip.talking = false
		if _map.after.has(id):
			var go: Array = _map.after[id]
			arrive_marker = go[1]
			ScreenChanger.go(overworld_scene(), &"")
			return
