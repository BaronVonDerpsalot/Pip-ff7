class_name DialogueNotes
extends CanvasLayer
## A note on a line, from inside the game: RB on the pad (K on the keyboard) while somebody is talking, or just after,
## stops everything, shows the last lines heard, and takes a verdict on one of them with one more press. Typed words are
## optional. Each note carries where the line is written, who said it, the lines around it, the place, the story and a
## picture of the screen, in `game-notes/` in the companion's format, so "go through the notes" reads it.
## Only where the debug menu exists, so never in Christine's copy. On the pad it needs the debug things unlocked
## (L3 + R3) or the playtest helper on, like RB's mark, which it takes over while there is a line to note.
## ScreenChanger starts it. Recipe: docs/recipes/dialogue-notes.md.

## The verdicts, in the order shown. The first is under the hand when it opens.
const VERDICTS: Array[String] = [
	"Doesn't make sense",
	"Needs a set-up or a follow-up",
	"Doesn't sound like them",
	"Joke falls flat",
	"Too long",
	"Timing or pace",
	"Voice sound",
	"Face, pose or camera",
	"Love it",
	"Something else",
]
const TYPE_ROW := "Type a few words..."
## A line can still be noted this long after it went.
const RECENT_MS := 20000
const KEPT := 12
const BUBBLE_EVERY := 0.2
const STREET_FILES: Array[String] = ["res://data/lantern_market/barks.json"]
const LINE_DIRS: Array[String] = ["res://lines", "res://lines/road_chat"]
const BOLD := Color(1.0, 0.86, 0.4)
const DIM := Color(0.72, 0.76, 0.86)

static var _current: DialogueNotes

var _heard: Array[Dictionary] = []  # oldest first: {who, text, kind, conversation, hint, mood, expression, seen}
var _bubbles := {}  # a bubble's instance id -> the words on it
var _box_key := ""
var _wait := 0.0

var _open := false
var _list: Array[Dictionary] = []  # what was heard, as it was when the note was opened
var _pick := 0
var _row := 0
var _leaning := Vector2i.ZERO  ## which way the stick or keys were pushed last frame
var _verdict := ""  # the last verdict the hand was on, for typed words
var _moment := {}
var _picture: Image
var _file: FileAccess
var _dir := ""
var _stamp := ""
var _count := 0

var _veil: ColorRect
var _which: Label
var _around: Label
var _line: Label
var _rows: Array[Label] = []
var _words: LineEdit
var _toast: Label


static func install(host: Node) -> void:
	if is_instance_valid(_current):
		return
	_current = DialogueNotes.new()
	_current.name = "DialogueNotes"
	host.add_child(_current)


static func current() -> DialogueNotes:
	return _current if is_instance_valid(_current) else null


static func is_open() -> bool:
	return is_instance_valid(_current) and _current._open


## Whether this press of the mark button is for a line (the playtest helper leaves it alone if so).
static func takes(event: InputEvent) -> bool:
	return is_instance_valid(_current) and _current._takes(event)


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


## Whether there is a line to note just now (the phone's Note button shows while there is).
static func can_note() -> bool:
	return is_instance_valid(_current) and _current._has_line()


func _takes(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and not (PlaytestHelper.on or DebugMenu.shown()):
		return false
	return _has_line()


func _has_line() -> bool:
	if _open or get_tree().paused or MinigameLink.active() or DebugMenu.is_open():
		return false
	return not _heard.is_empty() and Time.get_ticks_msec() - int(_heard.back()["seen"]) <= RECENT_MS


# --- Listening -----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _open:
		_drive()
		return
	if get_tree().paused:
		return
	_hear_box()
	_wait += delta
	if _wait >= BUBBLE_EVERY:
		_wait = 0.0
		_hear_bubbles()


func _hear_box() -> void:
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	if box == null or box.is_queued_for_deletion():
		_box_key = ""
		return
	var at := box.at_line()
	var text := box.text_at(at)
	var key := "%d/%d/%s" % [box.get_instance_id(), at, text]
	if key == _box_key:
		(_heard.back() as Dictionary)["seen"] = Time.get_ticks_msec()
		return
	_box_key = key
	var line: Dictionary = box._lines[at]
	_add({"who": box.speaker_at(at), "text": Babble.shown(text), "kind": "talk", "conversation": box._id,
			"hint": box._file, "mood": line.get("mood", ""), "expression": line.get("expression", "")})


## Words over heads (group "speech") and Firefly's "what now?" bubble, as long as they are on the screen.
func _hear_bubbles() -> void:
	var camera := get_viewport().get_camera_3d()
	var view := get_viewport().get_visible_rect()
	var up := {}
	for node in get_tree().get_nodes_in_group(&"speech"):
		var label := node as Label3D
		if label == null or not label.is_visible_in_tree() or label.text == "" or camera == null:
			continue
		if camera.is_position_behind(label.global_position) \
				or not view.has_point(camera.unproject_position(label.global_position)):
			continue
		up[label.get_instance_id()] = label.text
	for node in get_tree().get_nodes_in_group(&"firefly_speaks"):
		for label: Label in node.find_children("*", "Label", true, false):
			up[label.get_instance_id()] = label.text
	for id: int in up:
		var text: String = up[id]
		var known := -1
		for i in range(_heard.size() - 1, -1, -1):
			if _heard[i]["kind"] == "bubble" and _heard[i]["text"] == text and _bubbles.get(id, "") == text:
				known = i
				break
		if known < 0:
			_add({"who": "", "text": text, "kind": "bubble", "conversation": "", "hint": "", "mood": "", "expression": ""})
		else:
			_heard[known]["seen"] = Time.get_ticks_msec()
	_bubbles = up
	# the one heard last goes to the end, so it is the one offered
	_heard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seen"]) < int(b["seen"]))


func _add(said: Dictionary) -> void:
	said["seen"] = Time.get_ticks_msec()
	_heard.append(said)
	while _heard.size() > KEPT:
		_heard.pop_front()


# --- Taking the note -------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed(PlaytestHelper.KEY_ACTION_MARK) and not event.is_echo() and _takes(event):
			get_viewport().set_input_as_handled()
			open()
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if _words.has_focus():
		if key != null and key.pressed and key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_words.release_focus()
		elif pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			_words.release_focus()
		return  # the rest is typing
	get_viewport().set_input_as_handled()
	if (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B):
		close()
	elif key != null and key.pressed and key.keycode == KEY_TAB:
		_type()


## Into the box for words, which on a phone brings up its keyboard.
func _type() -> void:
	_words.grab_focus()
	_words.edit()


## The way the stick or the keys are pushed, one direction at a time: a thumb going sideways is never quite level.
static func _lean() -> Vector2i:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() < 0.5:
		return Vector2i.ZERO
	return Vector2i(0, int(signf(v.y))) if absf(v.y) >= absf(v.x) else Vector2i(int(signf(v.x)), 0)


func _drive() -> void:
	if _words.has_focus():
		return
	var rows := VERDICTS.size() + 1
	var was := _leaning
	_leaning = _lean()
	if _leaning != Vector2i.ZERO and _leaning != was:
		if _leaning.y != 0:
			if _leaning.y < 0 and _row == 0:
				_verdict = ""  # straight up to the words: they aren't tagged with the verdict jumped over
			_row = wrapi(_row + _leaning.y, 0, rows)
		else:
			_pick = clampi(_pick + _leaning.x, 0, _list.size() - 1)
	elif Input.is_action_just_pressed("talk"):
		if _row == VERDICTS.size():
			_type()
		else:
			save(VERDICTS[_row], _words.text)
		return
	else:
		return
	_show()


func open() -> void:
	if _open or _heard.is_empty():
		return
	_picture = null
	if DisplayServer.get_name() != "headless":
		_picture = get_viewport().get_texture().get_image()  # before the panel is over it
	_moment = _where()
	_list = _heard.duplicate(true)
	_pick = _list.size() - 1
	_row = 0
	_verdict = ""
	_words.text = ""
	_leaning = _lean()  # a stick still held from walking moves nothing
	_open = true
	get_tree().paused = true
	_veil.visible = true
	_toast.visible = false
	_show()


func close() -> void:
	if not _open:
		return
	_words.release_focus()
	_veil.visible = false
	_resume.call_deferred()  # next frame, so the press that closed this doesn't reach the game too


func _resume() -> void:
	_open = false
	get_tree().paused = false


## Writes the note on the line picked. `tag` is the verdict ("" for typed words alone).
func save(tag: String, text: String) -> void:
	if not _open:
		return
	var said: Dictionary = _list[_pick].duplicate()
	var written := source_of(said["text"], said["hint"])
	said.erase("seen")
	said.erase("hint")
	said.merge(written, true)
	var around: Array = []
	for i in range(maxi(_pick - 4, 0), mini(_pick + 3, _list.size())):
		around.append({"who": _list[i]["who"], "text": _list[i]["text"], "noted": i == _pick})
	var moment := _moment.duplicate()
	moment["line"] = said
	moment["talk"] = around
	if _file == null:
		_open_file()
	_count += 1
	moment["shot"] = ""
	if _picture != null and not _picture.is_empty():
		moment["shot"] = "%s/%03d.jpg" % [_stamp, _count]
		Companion._save_shot(_picture, _dir.path_join(moment["shot"]))
	_store({"type": "note", "time": moment["time"], "tag": tag, "text": text.strip_edges(), "about": "line",
			"moment": moment})
	close()
	_say("Noted (%d so far)" % _count if _file != null else "Couldn't write the note")


func _where() -> Dictionary:
	var scene := get_tree().current_scene
	var id := "" if scene == null else scene.scene_file_path.get_file().get_basename()
	var out := {"time": Time.get_time_string_from_system(), "scene": id, "place": Companion.place_of(scene),
			"chapter": String(StorySpine.current().get("title", "")), "aim": QuestNudge.log_line()}
	var pip: Node = null if scene == null else scene.get("_pip")
	if pip is Node3D:
		var p := (pip as Node3D).position
		out["pos"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]
	var quests: Array[String] = []
	for q in QuestLog.active_quests():
		var step := QuestLog.current_step(q)
		quests.append("%s: %s" % [QuestLog.quest(q).get("title", q), step.get("text", "")])
	out["quests"] = quests
	return out


## Where the words are written: {file, line, conversation}, or {} when they are made up as the game runs.
## `hint` is the file to look in first.
static func source_of(text: String, hint := "") -> Dictionary:
	var files: Array[String] = []
	if hint != "":
		files.append(hint)
	for folder in LINE_DIRS:
		for name_ in DirAccess.get_files_at(folder):
			if name_.ends_with(".txt") and not folder.path_join(name_) in files:
				files.append(folder.path_join(name_))
	files.append_array(STREET_FILES)
	var quoted := JSON.stringify(text)
	for path in files:
		var json := path.ends_with(".json")
		var conversation := ""
		var number := 0
		for raw in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			var line := raw.strip_edges()
			if json:
				if line.ends_with(": {"):
					conversation = line.get_slice("\"", 1)
				elif line.contains(quoted):
					return {"file": path.trim_prefix("res://"), "line": number, "conversation": conversation}
				continue
			if line.begins_with("=="):
				conversation = line.trim_prefix("==").strip_edges()
				continue
			if line.begins_with("#"):
				continue
			var body := Babble.shown(line)
			# "Speaker [tag]: words", or the words alone
			if body == text or (body.ends_with(text) and body.left(body.length() - text.length()).ends_with(": ")):
				var out := {"file": path.trim_prefix("res://"), "line": number, "conversation": conversation}
				var colon := body.find(": ")
				if body != text and colon > 0:
					out["who"] = String(DialogueBox.parse_speaker(body.left(colon)).speaker)
				return out
	return {}


func _open_file() -> void:
	_stamp = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_") + "-lines"
	_dir = Companion.folder()
	DirAccess.make_dir_recursive_absolute(_dir.path_join(_stamp))
	_file = FileAccess.open(_dir.path_join(_stamp + ".jsonl"), FileAccess.WRITE)
	_store({"type": "session", "time": _stamp, "build": PlaytestHelper.git_info()})


func _store(entry: Dictionary) -> void:
	if _file:
		_file.store_line(JSON.stringify(entry))
		_file.flush()


## The file the notes of this run are going to, "" before the first.
func notes_path() -> String:
	return "" if _file == null else _file.get_path_absolute()


# --- The panel -------------------------------------------------------------------------------------------------

func _build() -> void:
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0.35)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.visible = false
	add_child(_veil)
	var window := UIWindow.new()
	window.position = Vector2(360, 60)
	window.custom_minimum_size = Vector2(1200, 0)
	_veil.add_child(window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	window.add_child(column)
	_which = _label(column, 30, BOLD)
	_around = _label(column, 26, DIM)
	_line = _label(column, 36, Color.WHITE)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	column.add_child(gap)
	for i in VERDICTS.size() + 1:
		_rows.append(_label(column, 30, Color.WHITE))
	_words = LineEdit.new()
	_words.placeholder_text = "Words, if you like (Tab). Enter saves."
	_words.add_theme_font_size_override("font_size", 30)
	_words.text_submitted.connect(func(typed: String) -> void: save(_verdict, typed))
	column.add_child(_words)
	# A phone's keyboard covers the lower half: while typing, the verdicts make way and the box comes up.
	_words.focus_entered.connect(_make_room.bind(true))
	_words.focus_exited.connect(_make_room.bind(false))
	_label(column, 24, DIM).text = "Up / down: what's wrong.   Left / right: which line.   Talk: save.   B or Esc: never mind."
	_toast = Label.new()
	_toast.position = Vector2(820, 40)
	_toast.add_theme_font_size_override("font_size", 40)
	_toast.add_theme_color_override("font_color", BOLD)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.visible = false
	add_child(_toast)


func _make_room(typing: bool) -> void:
	for row in _rows:
		row.visible = not typing


static func _label(parent: Control, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1140
	parent.add_child(l)
	return l


func _show() -> void:
	var said: Dictionary = _list[_pick]
	_which.text = "A note on this line   (%d of %d heard)" % [_pick + 1, _list.size()]
	_around.text = "" if _pick == 0 else "before: " + _full(_list[_pick - 1])
	_around.visible = _pick > 0
	_line.text = _full(said)
	for i in _rows.size():
		var words: String = TYPE_ROW if i == VERDICTS.size() else VERDICTS[i]
		_rows[i].text = ("▶  " if i == _row else "     ") + words
		_rows[i].add_theme_color_override("font_color", BOLD if i == _row else Color.WHITE)
	if _row < VERDICTS.size():
		_verdict = VERDICTS[_row]


static func _full(said: Dictionary) -> String:
	return "%s: %s" % [said["who"], said["text"]] if said["who"] != "" else String(said["text"])


func _say(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	var mine := text
	get_tree().create_timer(2.2, true, false, true).timeout.connect(func() -> void:
		if _toast.text == mine:
			_toast.visible = false)
