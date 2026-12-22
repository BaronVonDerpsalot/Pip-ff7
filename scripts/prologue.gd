class_name Prologue
extends RefCounted
## The Prologue's story scenes (Christmas goal, DECISIONS 2026-12-18): the opening marsh's beats, each played once
## where lines/prologue_map.txt puts it, with the wording in lines/prologue.txt. Switched on by the story flag
## "prologue", which the title's Start sets in a build with a release switch (release.json). Same idea as the
## Rough run's Playthrough, but with the final-wording lines, and no overworld jumps.

const LINES := "res://lines/prologue.txt"
const MAP := "res://lines/prologue_map.txt"
const FLAG := "prologue"
## Mistle's glow, and her own shade while it is out.
const MISTLE_LIGHT := Color(1.0, 0.97, 0.72, 0.85)
const MISTLE_OUT := Color(0.92, 0.97, 1.05)
## Out isn't quite out: an ember of glow is left, so she never sinks into the dark water behind her.
const MISTLE_EMBER := 0.42

static var _order: Array[String] = []
static var _where := {}
## Extras per scene id (the map's third column, space-separated); the top of the map file says what each does.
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


## Whether this run still has story scenes to play on `screen` (the minigames stand back until it hasn't).
static func story_waits(screen: Screen) -> bool:
	if not active():
		return false
	for id in scenes_at(screen.scene_file_path.get_file().get_basename()):
		if not done(id):
			return true
	return false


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
	_mistle_light(screen)
	var ids := scenes_at(screen.scene_file_path.get_file().get_basename())
	if ids.is_empty():
		return
	var tree := screen.get_tree()
	for id in ids:
		var standing := extra(id, "stand:").split("@")
		if standing.size() == 3 and not done(id):
			var at := standing[1].split(",")
			Cutscene.stand_prop(screen, standing[0], Vector2(at[0].to_float(), at[1].to_float()), standing[2].to_float())
	# Let the arrival fade, the first-visit lines and any cutscene finish first.
	await tree.create_timer(0.8).timeout
	while ScreenChanger.busy or Cutscene.running or DialogueBox.is_open(tree):
		await tree.process_frame
	for id in ids:
		if done(id) or not is_instance_valid(screen):
			continue
		var wait := extra(id, "after:woken:")
		if wait != "":
			# The scene waits for a villager to be woken (the frog drummer, before Firefly arrives), and starts as soon as
			# his waking lines are said. Pip is held from the moment he wakes: left free, he could wander back to the
			# sign with Firefly half arrived, and not hear who she is until he came back (LPR-38).
			var calm := 0
			while calm < 6:
				if not is_instance_valid(screen) or not screen.is_inside_tree():
					return
				if GameState.get_npc_flag(wait, "woken"):  # from the fart itself: he's sick for three seconds first
					screen.pip.scripted = true
					screen.pip.scripted_input = Vector2.ZERO
				calm = calm + 1 if _settled(screen, wait) else 0
				await tree.process_frame
			GameState.set_flag("drummer_woken")  # the fart that taught Pip a good deed (data/battle/farts.json)
			if not is_instance_valid(screen):
				return
		if id == "pr_firefly_arrives":
			# She catches up: flies in from the left edge, and is Pip's company from here on.
			FireflyFollower.attach(screen, true)
			await tree.create_timer(0.7).timeout
			if not is_instance_valid(screen):
				return
		var flight := extra(id, "flight:")
		var runner := _squirrel(screen) if flight != "" else null  # she's there to be seen while she shouts
		await _play(screen, id, LINES)
		if not is_instance_valid(screen):
			return
		var item := extra(id, "give:")
		if item != "":
			GameState.add_item(item)
		if flight != "":
			await _play(screen, flight, Cutscene.FILE)
			if is_instance_valid(screen):
				screen.remove_meta(&"view_ahead")  # the 3D camera's side (the step `view`) lasts across the two scenes
			if is_instance_valid(runner):
				runner.queue_free()
			if not is_instance_valid(screen):
				return
		if id == "pr_firefly_arrives":
			GameState.set_flag(FireflyFollower.FLAG)  # only now that she has said hello
		GameState.set_flag("beat:" + id)  # last, so a scene left halfway plays again
		if extra(id, "hint:") != "":
			_hint(screen, extra(id, "hint:"))
	if is_instance_valid(screen):
		SaveGame.autosave(screen)  # the beats are part of the run: keep them in the autosave


## Whether villager `npc` has been woken and is himself again.
static func _awake(screen: Screen, npc: String) -> bool:
	if not GameState.get_npc_flag(npc, "woken"):
		return false
	for villager: Villager in screen.get_tree().get_nodes_in_group(&"villagers"):
		if villager.npc() == npc and villager.state != Villager.State.AWAKE:
			return false
	return true


## The same, with his waking lines said and nothing else going on. He may still be walking aside.
static func _settled(screen: Screen, npc: String) -> bool:
	if not _awake(screen, npc) or DialogueBox.is_open(screen.get_tree()) or Cutscene.running:
		return false
	for villager: Villager in screen.get_tree().get_nodes_in_group(&"villagers"):
		if villager.npc() == npc and villager.is_talking():
			return false
	return true


## The post-runner for the chase (THE-214), stood just off the bottom of the screen. She runs on at Pip as the scene
## plays, and `flight:<id>` (a cutscene in lines/cutscenes.txt) is the run itself and her giving up.
static func _squirrel(screen: Screen) -> Villager:
	var runner := (load("res://scenes/creature.tscn") as PackedScene).instantiate() as Villager
	runner.name = "Squirrel"
	runner.creature = "squirrel"
	runner.height_factor = 0.7
	runner.position = Vector2(965, 1130)
	runner.block_radius = 0.0
	runner.walk_speed = 1.7  # a post-runner: faster than a villager's stroll
	var satchel := KitProp.new()
	satchel.prop = "letter_satchel"
	runner.props = [satchel]
	screen.get_node("World").add_child(runner)
	return runner


## Plays scene `id` of a lines file as a cutscene on `screen`, so its lines and its staging sit together in the file.
static func _play(screen: Screen, id: String, file: String) -> void:
	var cut := Cutscene.new()
	cut.name = "PrologueScene"
	cut.file = file
	cut.autoplay = false
	screen.add_child(cut)
	await cut.play(id)
	if is_instance_valid(cut):
		cut.queue_free()


## An on-screen prompt (the line `id`, with {action} as the button or key) until the frog drummer is woken.
static func _hint(screen: Screen, id: String) -> void:
	if GameState.get_npc_flag("frog_drummer", "woken"):
		return
	var layer := Cutscene.prompt(screen, id, LINES)
	if layer == null:
		return
	while is_instance_valid(screen) and screen.is_inside_tree() and not GameState.get_npc_flag("frog_drummer", "woken"):
		layer.visible = not DialogueBox.is_open(screen.get_tree())
		await screen.get_tree().process_frame
	if is_instance_valid(layer):
		layer.queue_free()


## Mistle's light, if she is on this screen: it stutters while the drummer is off the beat, and holds steady once he
## is woken (THE-214). A glow drawn round her, and she darkens with it.
static func _mistle_light(screen: Screen) -> void:
	var mistle := screen.get_node_or_null("World/Mistle") as Villager
	if mistle == null:
		return
	var tall := screen.height_at(mistle.position.y) * mistle.height_factor
	var glow := Sprite2D.new()
	glow.name = "MistleGlow"
	glow.texture = FireflyFollower.glow_texture()
	glow.modulate = MISTLE_LIGHT
	glow.scale = Vector2.ONE * tall * 2.6 / glow.texture.get_width()
	glow.position = mistle.position + Vector2(0, 1)
	glow.offset.y = -tall * 0.55 / glow.scale.y
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	mistle.get_parent().add_child(glow)
	var level := 1.0
	var fit: Array = []
	var left := 0.0
	var from := 1.0
	var tree := screen.get_tree()
	while is_instance_valid(mistle) and not GameState.get_npc_flag("frog_drummer", "woken"):
		if left <= 0.0:
			if fit.is_empty():
				fit = _light_fit()
			left = fit[0][1]
			from = level
		left -= tree.root.get_process_delta_time()
		var step: Array = fit[0]
		level = lerpf(step[0], from, clampf(left / step[1], 0.0, 1.0)) if step[2] else float(step[0])
		if left <= 0.0:
			fit.pop_front()
		_light(mistle, glow, level * randf_range(0.9, 1.0))
		await tree.process_frame
	if is_instance_valid(mistle):
		_light(mistle, glow, 1.0)


static func _light(mistle: Villager, glow: Sprite2D, level: float) -> void:
	glow.set_meta(&"level", level)  # MarshView3D's Mistle sinks and darkens with it
	glow.modulate.a = lerpf(MISTLE_EMBER * 0.35, MISTLE_LIGHT.a, level)
	mistle.modulate = MISTLE_OUT.lerp(Color.WHITE, level)


## What her light does next, as steps of [level, seconds, glide]: never the same twice, and never a rhythm. A bad bulb: it
## holds, trembles, stutters, browns out, dies, thinks better of it.
static func _light_fit() -> Array:
	var out: Array = []
	var quick := 0.16 if GameSettings.reduce_flashing else 0.05  # the fastest a stutter goes
	match [0, 1, 1, 1, 2, 2, 3, 3, 4].pick_random():
		0:  # nearly all right, for a bit
			out.append([randf_range(0.85, 1.0), randf_range(0.3, 1.1), false])
		1:  # a stutter
			for i in randi_range(3, 7):
				out.append([randf_range(0.6, 1.0) if i % 2 == 0 else randf_range(0.0, 0.45), randf_range(quick, quick * 3.0), false])
		2:  # sinks slowly, clings on, and snaps back too bright
			out.append([randf_range(0.12, 0.3), randf_range(0.5, 1.2), true])
			out.append([randf_range(0.05, 0.2), randf_range(0.1, 0.5), false])
			out.append([1.0, randf_range(0.1, 0.3), false])
		3:  # out. A blink that comes to nothing. Out again
			out.append([0.0, randf_range(0.5, 1.5), false])
			out.append([randf_range(0.4, 0.8), randf_range(quick, quick * 2.0), false])
			out.append([0.0, randf_range(0.2, 0.9), false])
		4:  # tries to catch, a bit brighter each time
			for i in randi_range(3, 5):
				out.append([0.2 + i * 0.18, quick * 1.6, true])
				out.append([0.05, randf_range(quick, quick * 4.0), false])
	return out
