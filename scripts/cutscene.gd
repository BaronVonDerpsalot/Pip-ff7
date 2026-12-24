class_name Cutscene
extends Node
## A cutscene on a screen, played from a plain-text script: camera moves, dialogue lines and characters walking.
## Scripts live in res://lines/cutscenes.txt (never in code); the top of that file explains the steps.
##
## Drop a Cutscene node anywhere under a screen, set `cutscene`, and it plays when the screen loads (`autoplay`),
## once per run if `once` is ticked. Or call play() yourself, e.g. from a trigger. While it plays, Pip ignores the
## pad (Pip.scripted) and villagers won't start their own conversations (Cutscene.running).
##
## Dialogue goes through the game's own DialogueBox, so it looks, types and babbles like any conversation.
## Positions are screen pixels, the same numbers the 2D editor shows for the painting (x,y with no spaces).

signal finished

const FILE := "res://lines/cutscenes.txt"
## How long the camera takes to settle back on Pip when a cutscene ends with it still moved.
const HANDBACK_TIME := 0.8
## A walk that gets no closer for this long (stuck on the walk area's edge) gives up where it is.
const STUCK_AFTER := 1.5

## The cutscene to play (a "== name" block in `file`).
@export var cutscene := ""
## The file it's read from.
@export_file("*.txt") var file := FILE
## Play as soon as the screen is ready.
@export var autoplay := true
## Play only once per run: a GameState flag "cutscene:<name>" remembers it (and saves with the game).
@export var once := false

## True while any cutscene plays.
static var running := false

var screen: Screen
var _playing := false
var _steps: Array[Dictionary] = []
var _cam: Camera2D
var _fade: ColorRect
var _fade_layer: CanvasLayer


func _ready() -> void:
	screen = _find_screen()
	if autoplay and cutscene != "":
		# Wait for the screen to place Pip and its camera first, and for its first-visit lines to end.
		await get_tree().process_frame
		while _box_open():
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
		play()


## Taken off the tree halfway (the screen was left): nothing else should think a cutscene still plays.
func _exit_tree() -> void:
	if _playing:
		running = false


## Plays `cutscene` (or `id`, if given) and returns when it ends.
func play(id := "") -> void:
	if id != "":
		cutscene = id
	var flag := "cutscene:" + cutscene
	if once and GameState.get_flag(flag):
		return
	_steps = load_script(cutscene, file)
	if _steps.is_empty():
		push_warning("No cutscene '%s' in %s" % [cutscene, file])
		return
	if screen == null:
		push_warning("Cutscene '%s' isn't under a screen." % cutscene)
		return
	if once:
		GameState.set_flag(flag)
	running = true
	_playing = true
	screen.pip.scripted = true
	screen.pip.scripted_input = Vector2.ZERO
	var at := 0
	while at < _steps.size():
		var step := _steps[at]
		# Spoken lines next to each other share one box.
		if step.verb == "line":
			var lines: Array[Dictionary] = []
			while at < _steps.size() and _steps[at].verb == "line":
				var said := _steps[at]
				lines.append({"speaker": said.speaker, "expression": said.expression, "mood": said.mood,
					"text": said.text, "choices": []})
				at += 1
			await _say_lines(lines)
			if not is_inside_tree():
				return  # the screen was left meanwhile (_exit_tree tidied up)
			continue
		if step.together:
			_run(step)  # starts it and goes straight on
		else:
			await _run(step)
			if not is_inside_tree():
				return
		at += 1
	await _wind_down()
	screen.pip.scripted = false
	screen.pip.scripted_input = Vector2.ZERO
	running = false
	_playing = false
	finished.emit()


## The steps of cutscene `id` in `path`. Each is {"verb": String, "args": PackedStringArray, "together": bool},
## or for a spoken line {"verb": "line", "speaker", "expression", "mood", "text"} (all String). Unknown verbs are warned about here.
static func load_script(id: String, path := FILE) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Can't read %s" % path)
		return out
	var inside := false
	var number := 0
	while not f.eof_reached():
		var line := f.get_line()
		number += 1
		var hash_at := line.find(" #")
		if hash_at >= 0 and not line.strip_edges().begins_with("(") and line.find(":") < 0:
			line = line.left(hash_at)  # a comment after a step (not inside a spoken line)
		line = line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			inside = line.trim_prefix("==").strip_edges() == id
			continue
		if not inside:
			continue
		if line.begins_with(">"):   # an answer to the line above, and the flag it sets
			if out.is_empty() or out[-1].verb != "line":
				push_warning("%s:%d: an answer with no line before it: %s" % [path, number, line])
			else:
				if not out[-1].has("choices"):
					out[-1]["choices"] = []
				(out[-1]["choices"] as Array).append(DialogueBox.parse_choice(line))
			continue
		var step := parse_step(line)
		if step.is_empty():
			push_warning("%s:%d: can't read cutscene step '%s'" % [path, number, line])
			continue
		out.append(step)
	return out


const VERBS := ["camera", "zoom", "shake", "walk", "face", "say", "fart", "wait", "fade", "box", "flag", "quest", "light", "wake", "mark",
		"cue", "prop", "firefly", "wipe", "view",
		# 3D only (Cinema3D)
		"bars", "shot", "music", "beat", "ready", "lamps", "cast", "uncast", "leave", "keep", "place", "move", "march", "dance", "act", "aside", "stomp", "murk", "drink",
		"glow", "spot", "track", "festoon", "crowd", "behind", "skylanterns", "fireworks", "piano", "dream", "rest", "lair", "item", "room", "bend", "tap", "lean",
		"hold", "sound", "breathe", "if", "end", "sky"]
## Things a `prop` step can stand on a painted screen.
const PROPS := {
	"tub": "res://assets/props/story/ice_cream_tub.png",
	"footprint": "res://assets/props/story/footprint.png",
	"letter": "res://assets/props/story/letter.png",
}


## One step from its line: "verb args... [&]", "Speaker: text" or "(narration)". Empty if it can't be read.
static func parse_step(line: String) -> Dictionary:
	if line.begins_with("("):
		return {"verb": "line", "speaker": "", "expression": "", "mood": "", "text": line, "together": false}
	var first := line.get_slice(" ", 0)
	if first.to_lower() == first and first in VERBS:
		var together := line.ends_with("&")
		var body := line.trim_suffix("&").strip_edges()
		var args := body.split(" ", false)
		args.remove_at(0)
		return {"verb": first, "args": args, "together": together}
	var colon := line.find(":")
	if colon > 0:
		var who := DialogueBox.parse_speaker(line.left(colon))
		return {"verb": "line", "speaker": who.speaker, "expression": who.expression, "mood": who.mood,
			"text": line.substr(colon + 1).strip_edges(), "together": false}
	return {}


func _run(step: Dictionary) -> void:
	var args: PackedStringArray = step.args
	match step.verb:
		"camera":
			await _camera(args)
		"zoom":
			await _zoom(args)
		"shake":
			await _shake(_num(args, 0, 12.0), _num(args, 1, 0.5))
		"walk":
			await _walk(args)
		"face":
			_face(args)
		"say":
			await _say(args)
		"fart":
			if args.size() > 0 and args[0] == "player":
				await _player_fart(args[1] if args.size() > 1 else "", _num(args, 2, 0.0))
			else:
				await screen.pip.fart()
		"wait":
			await get_tree().create_timer(_num(args, 0, 1.0)).timeout
		"fade":
			await _fade_to(1.0 if args.size() > 0 and args[0] == "out" else 0.0, _num(args, 1, 0.6))
		"box":
			_box_at = args[0] if args.size() > 0 else "auto"
		"flag":
			if args.size() > 0:
				GameState.set_flag(args[0])
		"quest":
			if args.size() > 0:
				QuestLog.start(args[0])
		"prop":
			await _prop(args)
		"wipe":
			await screen.pip.wipe_feet(int(_num(args, 0, 8.0)))
		"view":
			screen.set_meta(&"view_ahead", args.size() > 0 and args[0] == "ahead")
		"firefly":
			var firefly := _who(FireflyFollower.NAME) as FireflyFollower
			if firefly != null:
				firefly.dim()


## fart player [hint] [seconds]: the scene stops until the player farts, with the line `hint` of this file as the prompt.
## With `seconds`, he can't hold it any longer than that and does it by himself.
func _player_fart(hint: String, seconds := 0.0) -> void:
	var pip := screen.pip
	var layer := prompt(screen, hint, file) if hint != "" else null
	pip.rooted = true
	pip.scripted = false
	var done := [false]
	pip.farted.connect(func(_at: Vector2) -> void: done[0] = true, CONNECT_ONE_SHOT)
	while not done[0]:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		if seconds > 0.0:
			seconds -= get_process_delta_time()
			if seconds <= 0.0 and not pip.farting:
				pip.fart()
	pip.scripted = true
	pip.rooted = false
	if layer != null:
		layer.queue_free()
	while pip.farting:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile


## An on-screen prompt along the top of `on`: the line `id` of `path`, with {action} drawn as the button or key. Null if
## there is no such line. Whoever asked for it frees it.
static func prompt(on: Screen, id: String, path: String) -> CanvasLayer:
	var lines := DialogueBox.load_conversation(id, path, false)   # WorldPrompt draws the {action}s
	if lines.is_empty():
		return null
	var text: String = lines[0].text
	var layer := CanvasLayer.new()
	layer.name = "Hint"
	layer.layer = 40  # under the dialogue box
	var label := UIStyle.label("", 40, "text")
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 14)
	var words := WorldPrompt.new(label, false)
	words.set_anchors_preset(Control.PRESET_TOP_WIDE)
	words.offset_top = 56.0
	words.say(text)
	layer.add_child(words)
	on.add_child(layer)
	return layer


# --- Props ----------------------------------------------------------------------------------------------------

## prop <name> <x,y> [height] | prop <name> held <who> [height] | prop <name> pocket <who> | prop <name> gone
func _prop(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	if args[1] == "gone":
		var old := screen.get_node_or_null("World/" + args[0])
		if old != null:
			old.queue_free()
		return
	if args[1] == "pocket":
		await _carry(screen.get_node_or_null("World/" + args[0]) as Sprite2D, _who(args[2] if args.size() > 2 else "Pip"), true)
		return
	if args[1] == "held":
		var holder := _who(args[2] if args.size() > 2 else "Pip")
		if holder != null:
			stand_prop(screen, args[0], holder.global_position + Vector2(0.0, 2.0), _num(args, 3, 0.3))
			var held := screen.get_node("World/" + args[0]) as Sprite2D
			held.offset.y -= screen.height_at(holder.position.y) * 0.32 / held.scale.y
			held.set_meta(&"holder", holder)
			await _carry(held, holder, false)
		return
	var at: Variant = _point(args[1], false)
	if at != null:
		stand_prop(screen, args[0], at, _num(args, 2, 0.4))


## The prop hops up, shrinks and goes into `who`'s pocket (Pip's hand follows it down), or with `away` false comes out
## of it the same way, a little too big at first. MarshView3D reads the metas.
func _carry(prop: Sprite2D, who: Node2D, away: bool) -> void:
	if prop == null or who == null:
		return
	const SECONDS := 0.9
	var from := prop.position
	var size := prop.scale
	var up := screen.height_at(who.position.y)
	prop.set_meta(&"from", from)
	prop.set_meta(&"into", who)
	prop.set_meta(&"size", size.y)  # its real size, for whoever draws it while it is still tiny
	if away and who is Pip:
		(who as Pip).pocket(SECONDS)
	var move := func(k: float) -> void:
		if not is_instance_valid(prop):
			return
		prop.set_meta(&"pocketing", k)
		prop.scale = size * pocket_scale(k, away)
		prop.position = from.lerp(who.position + Vector2(0.0, 2.0 - up * 0.3), smoothstep(0.15, 1.0, k)) - Vector2(0.0, sin(k * PI) * up * 0.35)
	prop.set_meta(&"pocketed", away)
	move.call(0.0 if away else 1.0)
	var tween := create_tween()
	tween.tween_method(move, 0.0 if away else 1.0, 1.0 if away else 0.0, SECONDS)
	await tween.finished
	if not is_instance_valid(prop):
		return
	if away:
		prop.queue_free()
	else:
		prop.remove_meta(&"pocketing")
		prop.remove_meta(&"from")


## How big a prop is `k` of the way into a pocket. Coming out, it swells past its size before it settles.
static func pocket_scale(k: float, away: bool) -> float:
	var plain := maxf(1.0 - smoothstep(0.1, 1.0, k), 0.02)
	return plain if away else plain * (1.0 + 0.45 * sin(clampf((1.0 - k) * 1.15, 0.0, 1.0) * PI))


## Stands a prop from PROPS on `on`, its foot at `at` and `height` Pip-heights tall for that depth.
static func stand_prop(on: Screen, prop: String, at: Vector2, height: float) -> void:
	if not PROPS.has(prop):
		push_warning("Cutscene: no prop '%s'." % prop)
		return
	var art := load(PROPS[prop]) as Texture2D
	var sprite := Sprite2D.new()
	sprite.name = prop
	sprite.texture = art
	sprite.offset.y = -art.get_height() * 0.5
	sprite.position = at
	sprite.scale = Vector2.ONE * on.height_at(at.y) * height / art.get_height()
	on.get_node("World").add_child(sprite)


# --- Camera ---------------------------------------------------------------------------------------------------

## camera x,y [seconds] | camera <who> [seconds] | camera follow [seconds]
func _camera(args: PackedStringArray) -> void:
	if args.is_empty():
		return
	if args[0] == "follow":
		await _hand_back(_num(args, 1, HANDBACK_TIME))
		return
	var target: Variant = _point(args[0], true)
	if target == null:
		return
	var cam := _take_camera()
	var time := _num(args, 1, 1.0)
	var to: Vector2 = target
	if time <= 0.0:
		cam.global_position = to
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(cam, "global_position", to, time)
	await tween.finished


## zoom <amount> [seconds]: 1 is the normal view, 1.5 is closer.
func _zoom(args: PackedStringArray) -> void:
	var cam := _take_camera()
	var z := maxf(_num(args, 0, 1.0), 0.1)
	var time := _num(args, 1, 1.0)
	if time <= 0.0:
		cam.zoom = Vector2(z, z)
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(cam, "zoom", Vector2(z, z), time)
	await tween.finished


## shake [pixels] [seconds]
func _shake(strength: float, time: float) -> void:
	var cam := _take_camera()
	var left := time
	while left > 0.0:
		var fall := left / time
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fall
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		left -= get_process_delta_time()
	cam.offset = Vector2.ZERO


## The cutscene's own camera, made the first time a step moves the view. It starts where the view is.
func _take_camera() -> Camera2D:
	if _cam != null:
		return _cam
	_cam = Camera2D.new()
	_cam.name = "CutsceneCamera"
	var size := screen.painting_size()
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(size.x)
	_cam.limit_bottom = int(size.y)
	screen.add_child(_cam)
	_cam.global_position = _view_centre()
	_cam.make_current()
	return _cam


## Where the view is centred now: the screen's following camera, or the middle of a screen that has none.
func _view_centre() -> Vector2:
	if screen.camera != null:
		return screen.camera.get_screen_center_position()
	return Screen.VIEW * 0.5


## Glides back to the screen's own view (following Pip on a wide screen) and hands the camera back.
func _hand_back(time: float) -> void:
	if _cam == null:
		return
	var home := _view_centre()
	if screen.camera != null:
		# Where the following camera wants to be once Pip is centred (it smooths towards him).
		var height := screen.height_at(screen.pip.global_position.y)
		var size := screen.painting_size()
		var want := screen.pip.global_position - Vector2(0, height * 0.5)
		home = want.clamp(Screen.VIEW * 0.5, size - Screen.VIEW * 0.5)
	# Start from where the view really is (a camera past its limits shows the limit).
	_cam.global_position = _cam.get_screen_center_position()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cam, "global_position", home, maxf(time, 0.01))
	tween.tween_property(_cam, "zoom", Vector2.ONE, maxf(time, 0.01))
	await tween.finished
	if screen.camera != null:
		# The screen's camera kept its dead-zone centre from before the cutscene, so made current as it was it
		# jumped back there and then drifted to Pip. With dragging off for a moment its centre lands on `home`.
		var cam := screen.camera
		var drag_h := cam.drag_horizontal_enabled
		var drag_v := cam.drag_vertical_enabled
		cam.drag_horizontal_enabled = false
		cam.drag_vertical_enabled = false
		cam.global_position = home
		cam.make_current()
		cam.force_update_scroll()
		cam.reset_smoothing()
		cam.drag_horizontal_enabled = drag_h
		cam.drag_vertical_enabled = drag_v
	_cam.queue_free()
	_cam = null


# --- Characters -----------------------------------------------------------------------------------------------

## walk <who> <x,y | marker> [walk|run|creep]
func _walk(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	var who := _who(args[0])
	var target: Variant = _point(args[1], false)
	if who == null or target == null:
		return
	var to: Vector2 = (who.get_parent() as Node2D).to_local(target)
	if who is Pip:
		await _walk_pip(who as Pip, to, args[2] if args.size() > 2 else "walk")
	elif who.has_method("walk_to"):
		who.call("walk_to", to)
		await who.arrived
	else:
		push_warning("Cutscene: %s can't walk." % who.name)


## Walks Pip by pushing his stick for him, so he animates, turns and keeps to the walk area as if played.
func _walk_pip(pip: Pip, to: Vector2, gait: String) -> void:
	var push := 1.0
	if gait == "creep":
		push = pip.creep_below * 0.6
	pip.running = gait == "run"
	var best := INF
	var since_better := 0.0
	while true:
		await get_tree().physics_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
		var off := to - pip.position
		var dist := off.length()
		var step := screen.height_at(pip.position.y) * pip.run_speed * get_physics_process_delta_time()
		if dist <= maxf(step, 3.0):
			pip.position = to if screen.is_walkable(to) else pip.position
			break
		if dist < best - 0.5:
			best = dist
			since_better = 0.0
		else:
			since_better += get_physics_process_delta_time()
			if since_better > STUCK_AFTER:
				push_warning("Cutscene: Pip couldn't reach %s (stopped %d px short)." % [to, dist])
				break
		pip.scripted_input = Vector2(off.x, off.y / pip.vertical_factor).normalized() * push
		pip.running = gait == "run"
	pip.scripted_input = Vector2.ZERO
	pip.running = false


## face <who> <x,y | who>: only Pip turns on cue; villagers turn to Pip by themselves.
func _face(args: PackedStringArray) -> void:
	if args.size() < 2:
		return
	var who := _who(args[0])
	var target: Variant = _point(args[1], false)
	if who == null or target == null:
		return
	if who.has_method("face_point"):
		who.call("face_point", (who.get_parent() as Node2D).to_local(target))
	else:
		push_warning("Cutscene: %s can't be turned." % who.name)


# --- Dialogue -------------------------------------------------------------------------------------------------

## Where the box goes: "top", "bottom" or "auto" (away from whoever speaks), set by the `box` step.
var _box_at := "auto"


## say <conversation> [file]: plays a conversation from a lines file (the slice's by default).
func _say(args: PackedStringArray) -> void:
	if args.is_empty():
		return
	var path := args[1] if args.size() > 1 else DialogueBox.LINES_FILE
	var box := DialogueBox.open(get_tree(), args[0], _box_on_top(""), path)
	if box != null:
		await box.finished


## Lines written in the cutscene itself, shown in one DialogueBox.
func _say_lines(lines: Array[Dictionary]) -> void:
	var box := make_box(lines, _box_on_top(lines[0].speaker))
	get_tree().current_scene.add_child(box)
	await box.finished


## A DialogueBox holding lines that aren't in a lines file. DialogueBox only opens conversations by name, so this
## sets its lines directly: the one place the cutscene reaches inside it.
static func make_box(lines: Array[Dictionary], at_top: bool) -> DialogueBox:
	var box := DialogueBox.new()
	box._lines = lines
	box._at_top = at_top
	return box


## The box goes along the top when the speaker (or Pip, for narration) stands in the lower half of the view.
func _box_on_top(speaker: String) -> bool:
	if _box_at != "auto":
		return _box_at == "top"
	var who: Node2D = screen.pip
	if speaker != "":
		var found := _who(speaker, false)
		if found != null:
			who = found
	var on_view := who.get_global_transform_with_canvas().origin
	return on_view.y > get_viewport().get_visible_rect().size.y * 0.5


# --- Fades and wind-down --------------------------------------------------------------------------------------

## fade out|in [seconds]: to black and back.
func _fade_to(alpha: float, time: float) -> void:
	if _fade == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 95  # over the dialogue box (50), under ScreenChanger's own fade (100)
		add_child(_fade_layer)
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 1.0 - alpha)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(_fade)
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, maxf(time, 0.01))
	await tween.finished


## Puts things back if the script didn't: fades in, and hands the camera back to the screen.
func _wind_down() -> void:
	if _fade != null:
		if _fade.color.a > 0.0:
			await _fade_to(0.0, 0.6)
		_fade_layer.queue_free()
		_fade = null
	if _cam != null:
		await _hand_back(HANDBACK_TIME)


# --- Reading arguments ----------------------------------------------------------------------------------------

## A character by name: a node under the screen's World (Pip, Mole), or any node of the screen by name.
func _who(name_: String, warn := true) -> Node2D:
	var found := screen.get_node_or_null("World/" + name_) as Node2D
	if found == null:
		found = screen.find_child(name_, true, false) as Node2D
	if found == null and warn:
		push_warning("Cutscene: no '%s' on %s." % [name_, screen.name])
	return found


## A point on the screen: "x,y" in painting pixels, or a node's name (a character, or a marker under Entries).
## For the camera a character means their middle rather than their feet.
func _point(text: String, middle: bool) -> Variant:
	if "," in text:
		var parts := text.split(",")
		return Vector2(parts[0].to_float(), parts[1].to_float())
	var node := screen.get_node_or_null("Entries/" + text) as Node2D
	if node == null:
		node = _who(text)
	if node == null:
		return null
	var at := node.global_position
	if middle and (node is Pip or node.has_method("walk_to")):
		var lift := screen.height_at(at.y) * (1.25 if node.has_method("walk_to") else 1.0) * 0.5
		at.y -= lift
	return at


static func _num(args: PackedStringArray, index: int, fallback: float) -> float:
	return args[index].to_float() if args.size() > index and args[index].is_valid_float() else fallback


func _box_open() -> bool:
	for child in get_tree().current_scene.get_children():
		if child is DialogueBox:
			return true
	return false


func _find_screen() -> Screen:
	var node := get_parent()
	while node != null and not node is Screen:
		node = node.get_parent()
	return node as Screen
