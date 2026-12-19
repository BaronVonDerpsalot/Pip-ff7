class_name Prologue
extends RefCounted
## The Prologue's story scenes (Christmas goal, DECISIONS 2026-12-18): the opening marsh's beats, each played once
## where lines/prologue_map.txt puts it, with the wording in lines/prologue.txt. Switched on by the story flag
## "prologue", which the title's Start sets in a build with a release switch (release.json). Same idea as the
## Rough run's Playthrough, but with the final-wording lines, and no overworld jumps.

const LINES := "res://lines/prologue.txt"
const MAP := "res://lines/prologue_map.txt"
const FLAG := "prologue"

static var _order: Array[String] = []
static var _where := {}


static func active() -> bool:
	return GameState.get_flag(FLAG)


static func _load() -> void:
	if not _order.is_empty():
		return
	var f := FileAccess.open(MAP, FileAccess.READ)
	if f == null:
		push_warning("No %s" % MAP)
		return
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split("|")
		if parts.size() < 2:
			continue
		var id := parts[0].strip_edges()
		_where[id] = parts[1].strip_edges()
		_order.append(id)


## Scene ids that play at the screen with this id, in order.
static func scenes_at(screen_id: String) -> Array[String]:
	_load()
	var out: Array[String] = []
	for id in _order:
		if _where[id] == screen_id:
			out.append(id)
	return out


static func done(id: String) -> bool:
	return GameState.get_flag("beat:" + id)


## Called by a Screen as it loads: plays the scenes placed on it.
static func on_screen(screen: Screen) -> void:
	if not active():
		return
	if GameState.get_flag(FireflyFollower.FLAG):
		FireflyFollower.attach(screen)  # she stays with Pip from the lily pad on (THE-157)
	var ids := scenes_at(screen.scene_file_path.get_file().get_basename())
	if ids.is_empty():
		return
	var tree := screen.get_tree()
	# Let the arrival fade, the first-visit lines and any cutscene finish first.
	await tree.create_timer(0.8).timeout
	while ScreenChanger.busy or Cutscene.running or DialogueBox.is_open(tree):
		await tree.process_frame
	for id in ids:
		if done(id) or not is_instance_valid(screen):
			continue
		if id == "pr_firefly_arrives":
			# She catches up: flies in from the left edge, and is Pip's company from here on.
			GameState.set_flag(FireflyFollower.FLAG)
			FireflyFollower.attach(screen, true)
			await tree.create_timer(1.4).timeout
			if not is_instance_valid(screen):
				return
		var box := DialogueBox.open(tree, id, screen.pip.global_position.y > Screen.VIEW.y * 0.5, LINES)
		if box == null:
			continue
		GameState.set_flag("beat:" + id)
		screen.pip.talking = true
		await box.finished
		if is_instance_valid(screen):
			screen.pip.talking = false
	if is_instance_valid(screen):
		SaveGame.autosave(screen)  # the beats are part of the run: keep them in the autosave
