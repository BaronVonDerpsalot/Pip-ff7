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
## Extras per scene id (the map's third column, space-separated): give:<item>, after:woken:<npc>, flight:<cutscene>.
static var _extras := {}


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
		_extras[id] = parts[2].strip_edges().split(" ", false) if parts.size() > 2 else PackedStringArray()
		_order.append(id)


## Scene ids that play at the screen with this id, in order.
static func scenes_at(screen_id: String) -> Array[String]:
	_load()
	var out: Array[String] = []
	for id in _order:
		if _where[id] == screen_id:
			out.append(id)
	return out


## The extras the map gives scene `id`, e.g. ["give:ice_cream_tub"].
static func extras_of(id: String) -> PackedStringArray:
	_load()
	return _extras.get(id, PackedStringArray())


## The extra of scene `id` that starts with `prefix` ("give:"), without the prefix; "" if it has none.
static func extra(id: String, prefix: String) -> String:
	for e in extras_of(id):
		if e.begins_with(prefix):
			return e.substr(prefix.length())
	return ""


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
		var wait := extra(id, "after:woken:")
		if wait != "":
			# The scene waits for a villager to be woken (the frog drummer, before Firefly arrives).
			while not GameState.get_npc_flag(wait, "woken") or DialogueBox.is_open(tree) or Cutscene.running:
				if not is_instance_valid(screen) or not screen.is_inside_tree():
					return
				await tree.process_frame
			GameState.set_flag("drummer_woken")  # the fart that taught Pip a good deed (data/battle/farts.json)
			await tree.create_timer(0.6).timeout
			if not is_instance_valid(screen):
				return
		if id == "pr_firefly_arrives":
			# She catches up: flies in from the left edge, and is Pip's company from here on.
			GameState.set_flag(FireflyFollower.FLAG)
			FireflyFollower.attach(screen, true)
			await tree.create_timer(1.4).timeout
			if not is_instance_valid(screen):
				return
		if id == "pr_fairy_and_frog":
			_mistle_flicker(screen)
		var box := DialogueBox.open(tree, id, screen.pip.global_position.y > Screen.VIEW.y * 0.5, LINES)
		if box == null:
			continue
		GameState.set_flag("beat:" + id)
		screen.pip.talking = true
		await box.finished
		if is_instance_valid(screen):
			screen.pip.talking = false
		var item := extra(id, "give:")
		if item != "":
			GameState.add_item(item)
		var flight := extra(id, "flight:")
		if flight != "" and is_instance_valid(screen):
			await _flight(screen, flight)
	if is_instance_valid(screen):
		SaveGame.autosave(screen)  # the beats are part of the run: keep them in the autosave


## The post-runner's chase (THE-214): a squirrel runs on at Pip, Pip runs, and the squirrel gives up. Her steps are
## the cutscene `id` in lines/cutscenes.txt; she is stood just off the bottom of the screen first.
static func _flight(screen: Screen, id: String) -> void:
	var runner := (load("res://scenes/creature.tscn") as PackedScene).instantiate() as Villager
	runner.name = "Squirrel"
	runner.creature = "squirrel"
	runner.height_factor = 0.7
	runner.position = Vector2(965, 1130)
	runner.block_radius = 0.0
	runner.walk_speed = 1.7  # a post-runner: faster than a villager's stroll
	screen.get_node("World").add_child(runner)
	await screen.get_tree().process_frame
	var cut := Cutscene.new()
	cut.name = "Flight"
	cut.once = false
	cut.autoplay = false
	screen.add_child(cut)
	await cut.play(id)
	if is_instance_valid(runner):
		runner.queue_free()


## Mistle's glow stutters while the drummer is off the beat, and holds steady once he is woken (THE-214).
static func _mistle_flicker(screen: Screen) -> void:
	var mistle := screen.get_node_or_null("World/Mistle") as CanvasItem
	while mistle != null and is_instance_valid(mistle) and not GameState.get_npc_flag("frog_drummer", "woken"):
		mistle.modulate.a = 0.25 if mistle.modulate.a > 0.6 else 1.0
		await screen.get_tree().create_timer(randf_range(0.15, 0.7)).timeout
	if mistle != null and is_instance_valid(mistle):
		mistle.modulate.a = 1.0
