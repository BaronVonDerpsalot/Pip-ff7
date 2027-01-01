class_name DialogueBox
extends CanvasLayer
## A conversation's window along the bottom of the screen (or the top), in the game's FF7-style window
## (UIWindow): a portrait slot on the left, the speaker's name, the line typed out letter by letter, and a
## bobbing arrow once it's all there. The Options menu's Text speed sets how fast it types (GameSettings). Each press of `talk` finishes the line, then shows the next; after the last
## one it closes and emits `finished`. Lines come from res://lines/slice.txt (never from code).
##
## A line can end in choices: lines starting ">" straight after it. move_up / move_down pick one and `talk`
## takes it: the first press only marks it "press again" and the second takes it, so someone pressing through the talk
## can't answer by accident. "> Text -> other_conversation" goes on with that conversation; "> Text" alone carries on with the
## next line. Either way `chose` is emitted with the choice's index and its conversation ("" for none).
## "-> reply + next" goes on with both, one after the other. "| canon:crate=all" after it keeps the answer for good (Canon).
##
## A speaker can carry a tag: "Mole [worried, scared]: ..." is the speaker Mole with the portrait expression
## `worried` and the babble mood `scared`. "Pip [happy]: ..." gives only an expression. Both are optional.
##
## Portraits: a speaker's picture is res://assets/portraits/<speaker in snake_case>_<expression>.png
## (mole_worried.png), else <speaker>.png (mole.png). Until one exists the slot shows a placeholder with the
## speaker's initial. Narration has no portrait.
## Font, colours and window: the UI theme (UIStyle). Alegreya here; menus use Alegreya Sans (UIStyle.menu_theme).

signal finished
## Line `index` has just come up.
signal line_shown(index: int)
signal chose(index: int, conversation: String)

const LINES_FILE := "res://lines/slice.txt"
const PORTRAITS := "res://assets/portraits/%s.png"
const PORTRAIT_SIZE := 200.0
## How long a speaker's mouth moves on a line: at least this many seconds, and this much a letter (about as long as the babble).
const TALK_LEAST := 0.6
const TALK_A_LETTER := 0.045
## No answer can be marked or taken this soon after the question comes up, in milliseconds.
const THINK_MS := 500


## Line number -> an async Callable played just before that line, with the window out of the way: a look with no words.
var beats := {}

## The line on show in any box: {"speaker", "expression", "talking"}, or empty when no box is open. PipFace reads it.
static var on_show := {}

var _lines: Array[Dictionary] = []
var _file := LINES_FILE
var _id := ""  # the conversation's name
var _at := 0
var _at_top := false
var _shown := 0.0  # letters typed so far on this line
var _talk_left := 0.0  # seconds the speaker's mouth goes on moving
var _choice := 0
var _choices: Array[Dictionary] = []
var _asked_at := 0  # when the choices came up, in ticks
var _armed := -1  # the choice pressed once, waiting for the second press (-1: none)
var _window: UIWindow
var _portrait: Control
var _portrait_image: TextureRect
var _portrait_initial: Label
var _name: Label
var _plate: PanelContainer
var _text: Label
var _choice_list: VBoxContainer
var _choice_labels: Array[Label] = []
var _arm: LitArm
var _more: UICursor
var _pip: PipPortrait  # his living portrait, in a talk he has a line in
var _babble: Babble  # the speaker's gibberish voice, if they have one (Babble)


## Opens a box on the current scene for the conversation `id`. Returns null if the file has no such conversation.
## at_top puts it along the top of the screen, for when the speakers stand low enough for it to cover them.
## file is the lines file to read it from (the slice's by default).
static func open(tree: SceneTree, id: String, at_top := false, file := LINES_FILE) -> DialogueBox:
	var lines := load_conversation(id, file)
	if lines.is_empty():
		push_warning("No conversation '%s' in %s" % [id, file])
		return null
	var box := DialogueBox.new()
	box._lines = lines
	box._at_top = at_top
	box._file = file
	box._id = id
	tree.current_scene.add_child(box)
	return box


## Who says line `index`, "" for narration.
func speaker_at(index: int) -> String:
	return String(_lines[index].get("speaker", "")) if index >= 0 and index < _lines.size() else ""


## More lines on the end of the conversation.
func add_lines(more: Array[Dictionary]) -> void:
	_lines.append_array(more)


## What line `index` of the conversation says.
func text_at(index: int) -> String:
	return String(_lines[index].get("text", "")) if index >= 0 and index < _lines.size() else ""


## The number of the line up now, and of the first line with `words` in it (-1 for none).
func at_line() -> int:
	return _at


func line_with(words: String) -> int:
	for i in _lines.size():
		if text_at(i).contains(words):
			return i
	return -1


## Whether anybody by this name has a line in the conversation this box is showing.
func has_speaker(speaker: String) -> bool:
	return _lines.any(func(l: Dictionary) -> bool: return String(l.get("speaker", "")) == speaker)


## Whether a conversation box is open anywhere (the pause menu stays shut while one is).
static func is_open(tree: SceneTree) -> bool:
	return tree.get_first_node_in_group(&"dialogue_box") != null


## What {score} in a minigame host's words stands for (ScoreWords), -1 for nothing.
static var score := -1


## The lines of conversation `id`, as {"speaker", "expression", "mood", "text", "choices"}; narration has
## speaker "". Each choice is {"text", "goto", "canon", "file"}: goto "" for "carry on", file the one its goto is in.
## "one + two" is both, one after the other.
static func load_conversation(id: String, path := LINES_FILE, name_buttons := true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if id.contains("+"):
		for part in id.split("+", false):
			out.append_array(load_conversation(part.strip_edges(), path, name_buttons))
		return out
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Can't read %s" % path)
		return out
	var inside := false
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			inside = line.trim_prefix("==").strip_edges() == id
			continue
		if not inside:
			continue
		if line.begins_with(">"):
			if out.is_empty():
				push_warning("A choice before any line in '%s' (%s): %s" % [id, path, line])
				continue
			var choice := parse_choice(line)
			choice["file"] = path
			out[-1].choices.append(choice)
		elif line.begins_with("("):
			out.append({"speaker": "", "text": line, "choices": []})
		else:
			var colon := line.find(":")
			if colon > 0:
				var who := parse_speaker(line.left(colon))
				who["text"] = line.substr(colon + 1).strip_edges()
				who["choices"] = []
				out.append(who)
			else:
				out.append({"speaker": "", "text": line, "choices": []})
	for l: Dictionary in out.duplicate():
		if l["text"].contains("{canon:"):
			l["text"] = Canon.fill(l["text"])
			if l["text"] == "":  # nobody has asked him that yet
				out.erase(l)
	if score >= 0:
		for l in out:
			l["text"] = ScoreWords.fill(l["text"], score)
	for l in (out if name_buttons else []):
		l["text"] = ButtonHints.fill(l["text"])  # "press {run_toggle}" names the key or button in use
	return out


## "Mole [worried, scared]" as {"speaker": "Mole", "expression": "worried", "mood": "scared"}.
static func parse_speaker(label: String) -> Dictionary:
	var out := {"speaker": label.strip_edges(), "expression": "", "mood": ""}
	var open := label.find("[")
	if open < 0 or not label.strip_edges().ends_with("]"):
		return out
	out.speaker = label.left(open).strip_edges()
	var tags := label.strip_edges().trim_suffix("]").substr(open + 1).split(",")
	out.expression = tags[0].strip_edges().to_lower()
	if tags.size() > 1:
		out.mood = tags[1].strip_edges().to_lower()
	return out


## "> Text -> conversation | canon:question=answer" as {"text", "goto", "canon"}, "" for what isn't there.
static func parse_choice(line: String) -> Dictionary:
	var body := line.trim_prefix(">").strip_edges()
	var canon := ""
	var tag := body.rfind("| canon:")
	if tag >= 0:
		canon = body.substr(tag + 8).strip_edges()
		body = body.left(tag).strip_edges()
	var arrow := body.rfind("->")
	if arrow < 0:
		return {"text": body, "goto": "", "canon": canon}
	return {"text": body.left(arrow).strip_edges(), "goto": body.substr(arrow + 2).strip_edges(), "canon": canon}


## Stops the babble of the line on show, for a line said some other way (a real take of Pip's).
func hush() -> void:
	_babble.stop()


func _ready() -> void:
	layer = 50
	add_to_group(&"dialogue_box")
	_build()
	_babble = Babble.new()
	_babble.rank = SoundMix.Rank.TALK
	add_child(_babble)
	_show()


func _exit_tree() -> void:
	if on_show.get("box", 0) == get_instance_id():
		on_show = {}


func _build() -> void:
	_window = UIWindow.new()
	_window.anchor_left = 0.1
	_window.anchor_right = 0.9
	if _at_top:
		_window.anchor_top = 0.04
		_window.anchor_bottom = 0.04
		_window.grow_vertical = Control.GROW_DIRECTION_END
	else:
		_window.anchor_top = 0.96
		_window.anchor_bottom = 0.96
		_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_window.custom_minimum_size.y = PORTRAIT_SIZE + UIStyle.window_padding() * UIStyle.PAD_TALL * 2.0
	add_child(_window)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	_window.add_child(row)

	_portrait = _build_portrait()
	row.add_child(_portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	_name = UIStyle.label("", 46, "name")
	_plate = LanternBits.name_plate(_name)
	column.add_child(_plate)
	_text = UIStyle.label("", 0, "text")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 400
	column.add_child(_text)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 76)
	column.add_child(indent)
	_choice_list = VBoxContainer.new()
	_choice_list.add_theme_constant_override("separation", 6)
	indent.add_child(_choice_list)

	_arm = LitArm.new()
	_arm.visible = false
	_arm.hand.clicks = true   # the only sound its choices make
	add_child(_arm)
	_more = UICursor.new()
	_more.shape = UICursor.Shape.MORE
	_more.visible = false
	add_child(_more)


func _build_portrait() -> Control:
	var frame := LanternBits.portrait(PORTRAIT_SIZE)
	_portrait_image = frame.get_node("Picture") as TextureRect
	_portrait_initial = UIStyle.label("", 120, "dim")
	_portrait_initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(_portrait_initial)
	return frame


## Who has swirl eyes just now, by the name they speak under: their picture is the one with swirls, if there is one.
static var swirled := {}


## The picture for `speaker`, or null when it hasn't been painted yet. Several people can share a name (nine are called Visitor):
## then the number in the conversation's name says which, so wk_visitor_3_wake shows visitor_3.png.
static func portrait_for(speaker: String, expression := "", conversation := "") -> Texture2D:
	if speaker.is_empty():
		return null
	if speaker == "A voice":  # nobody to be seen yet, only light
		return (DriftLight.glow(1.0, Color.WHITE).material_override as StandardMaterial3D).albedo_texture
	var base := speaker.to_snake_case()
	var names: Array[String] = [base]
	if expression != "":
		names.push_front("%s_%s" % [base, expression])
	if swirled.has(speaker):
		names.push_front("%s_swirl" % base)
	var after := conversation.get_slice("_%s_" % base, 1) if conversation.contains("_%s_" % base) else ""
	if after.get_slice("_", 0).is_valid_int():
		names.push_front("%s_%s" % [base, after.get_slice("_", 0)])
	for n in names:
		var path := PORTRAITS % n
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


func _process(delta: float) -> void:
	SoundMix.hold(self, SoundMix.Rank.TALK)
	_talk_left -= delta
	if on_show.get("box", 0) == get_instance_id():
		on_show["talking"] = _talk_left > 0.0
	if _revealing():
		_shown += delta * GameSettings.chars_per_second() if GameSettings.chars_per_second() > 0.0 else 1.0e6
		_text.visible_characters = int(_shown)
		if not _revealing():
			_line_done()
	if _arm.visible:
		_place_arm()  # every frame: the window grows upwards as its choices arrive, a frame or two after they're added
	if _more.visible:
		var r := _window.get_global_rect()
		_more.position = Vector2(r.end.x - 58, r.end.y - 46 + sin(Time.get_ticks_msec() / 160.0) * 5.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if not _choices.is_empty() and not _revealing():
		if event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
			get_viewport().set_input_as_handled()
			_choice = wrapi(_choice + (1 if event.is_action_pressed("move_down") else -1), 0, _choices.size())
			_armed = -1
			_show_choices()
			return
	if not event.is_action_pressed("talk"):
		return
	get_viewport().set_input_as_handled()
	if _revealing():
		_shown = _text.get_total_character_count()
		_text.visible_characters = -1
		_line_done()
		return
	if not _choices.is_empty():
		if Time.get_ticks_msec() - _asked_at < THINK_MS:
			return   # the press that hurried the question along mustn't answer it as well
		if _choices.size() > 1 and _armed != _choice:
			_armed = _choice
			_show_choices()
			return
		_take_choice()
		return
	_next()


func _revealing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.get_total_character_count()


func _next() -> void:
	_at += 1
	if _at >= _lines.size():
		finished.emit()
		queue_free()
		return
	if beats.has(_at):
		visible = false
		set_process_unhandled_input(false)
		_babble.stop()
		on_show = {}
		await (beats[_at] as Callable).call()
		if not is_inside_tree():
			return
		visible = true
		set_process_unhandled_input(true)
	_show()


func _take_choice() -> void:
	var picked: Dictionary = _choices[_choice]
	if picked.get("canon", "") != "":
		Canon.pick(picked.canon, _lines[_at].speaker, _lines[_at].text, picked.text)
	chose.emit(_choice, picked.goto)
	if picked.goto == "":
		_next()
		return
	var from: String = picked.get("file", _file)
	var lines := load_conversation(picked.goto, from)
	if lines.is_empty():
		push_warning("No conversation '%s' in %s" % [picked.goto, from])
		_next()
		return
	_lines = lines
	_at = 0
	_show()


func _show() -> void:
	var line: Dictionary = _lines[_at]
	_name.text = line.speaker
	_plate.visible = line.speaker != ""
	_portrait.visible = line.speaker != ""
	var picture := portrait_for(line.speaker, line.get("expression", ""), _id)
	if _pip == null and line.speaker == "Pip":
		_pip = PipPortrait.new()
		add_child(_pip)
	if _pip != null:
		_pip.show_him(line.speaker == "Pip")
		if line.speaker == "Pip":
			picture = _pip.texture()
	_portrait_image.texture = picture
	_portrait_initial.text = line.speaker.left(1) if picture == null else ""
	_text.text = Babble.shown(line.text)
	_shown = 0.0
	_text.visible_characters = 0 if GameSettings.chars_per_second() > 0.0 else -1
	_choices.assign(line.get("choices", []))
	_choice = 0
	_armed = -1
	for l in _choice_labels:
		l.queue_free()
	_choice_labels.clear()
	_arm.visible = false
	_more.visible = false
	if Babble.has_voice(line.speaker):
		_babble.say(line.speaker, line.text, line.get("mood", ""))
	else:
		_babble.stop()
	if line.speaker == "":
		LineSounds.play(self, line.text)
	_talk_left = maxf(TALK_LEAST, line.text.length() * TALK_A_LETTER)
	var speed := GameSettings.chars_per_second()
	var heard: int = maxi(line.text.findn("peach"), 0)
	PeachRetort.hear(self, line.speaker, line.text, 0.35 + (heard / speed if speed > 0.0 else 0.4))
	on_show = {"speaker": line.speaker, "expression": line.get("expression", ""), "talking": true, "box": get_instance_id()}
	line_shown.emit(_at)
	if not _revealing():
		_line_done()


## The line is all there: show its choices, or the arrow that says there's more.
func _line_done() -> void:
	if _choices.is_empty():
		_more.visible = true
		return
	_asked_at = Time.get_ticks_msec()
	for c: Dictionary in _choices:
		var l := UIStyle.label(Babble.shown(c.text), 0, "text")
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN   # the arm is as long as the words
		l.custom_minimum_size.x = 340
		_choice_list.add_child(l)
		_choice_labels.append(l)
	_show_choices()


func _show_choices() -> void:
	for i in _choice_labels.size():
		_choice_labels[i].add_theme_color_override("font_color", UIStyle.colour("text" if i == _choice else "dim"))
		_choice_labels[i].text = Babble.shown(_choices[i].text) + ("   (press again)" if i == _armed else "")
	_arm.visible = true


func _place_arm() -> void:
	if _choice >= _choice_labels.size() or not is_instance_valid(_choice_labels[_choice]):
		return
	var r := _choice_labels[_choice].get_global_rect()
	_arm.lay(Rect2(r.position - Vector2(48, 1), r.size + Vector2(62, 2)))
