class_name BattleNotes
extends Control
## The fight notes (THE-390): press Y in a fight and everything stops while Pip reads what the words on the screen
## mean. What is on someone now comes first. The top row sets whether foes wait while the player chooses, the same
## setting as Options > In fights. The words are data/battle/statuses.json; TurnFight opens this, feeds it the pad
## and frees it.

signal closed
## While reviewing: make this status happen now.
signal wanted(id: String)

const ROWS := 11
const ROW := 62.0
const LIST_AT := Vector2(74, 136)
const WHITE := Color(0.97, 0.97, 1.0)
const GOLD := Color(1.0, 0.86, 0.35)
const PALE := Color(0.6, 0.8, 1.0)
const GREY := Color(0.62, 0.65, 0.78)
const HEADS := {"pip": "Bad for Pip", "foe": "On foes", "good": "Good for Pip", "basics": "The basics", "show": "Farts, to look at"}

## One a row: a status from the file, plus "on" ("On Pip now" or ""). The first is the pace row.
var _entries: Array[Dictionary] = []
var _at := 0
var _top := 0
var _labels: Array[Label] = []
var _cursor: LitArm
var _head: Label
var _title: Label
var _what: Label
var _out: Label
var _hints: ButtonHints
## The statuses that can be made to happen, while reviewing.
var _can: Array


## `now` says what is on somebody: status id -> the words for it ("On Pip now").
func _init(now: Dictionary, can: Array = []) -> void:
	_can = can
	_entries.append({"id": "pace"})
	for first: bool in [true, false]:
		for kind: String in ["pip", "foe", "good", "basics"]:
			for s: Dictionary in BattleData.statuses():
				if s["kind"] == kind and now.has(s["id"]) == first:
					var row := s.duplicate()
					row["on"] = now.get(s["id"], "")
					_entries.append(row)
	for id: String in can:   # every fart's show, while reviewing
		if id.begins_with(TurnFight.SHOW):
			var f := BattleData.farts().filter(func(g: Dictionary) -> bool: return TurnFight.SHOW + String(g["id"]) == id)[0] as Dictionary
			_entries.append({"id": id, "name": f["name"], "kind": "show", "on": "", "what": f["help"], "out": "Play its show now. It costs nothing and the foes get their health back first."})
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.6)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var list := BattleWindow.make(Vector2(100, 70), Vector2(620, 860))
	add_child(list)
	var top := BattleWindow.text(list, Vector2(40, 26), "Fight notes", 48)
	top.add_theme_color_override("font_color", GOLD)
	top.add_theme_font_override("font", UIStyle.sign_font("place"))
	for i in ROWS:
		_labels.append(BattleWindow.text(list, LIST_AT + Vector2(0, i * ROW), "", 38))
	_cursor = LitArm.new()
	list.add_child(_cursor)
	var page := BattleWindow.make(Vector2(740, 70), Vector2(1080, 860))
	add_child(page)
	_head = BattleWindow.text(page, Vector2(56, 36), "", 32)
	_head.add_theme_color_override("font_color", PALE)
	_title = BattleWindow.text(page, Vector2(56, 84), "", 64)
	_title.add_theme_color_override("font_color", GOLD)
	_what = _paragraph(page, 210, 44)
	_out = _paragraph(page, 560, 40)
	_out.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
	_hints = ButtonHints.new()
	_hints.at_foot(1820.0)
	add_child(_hints)
	# Open on what is on somebody now, if anything is.
	_at = 1 if _entries.size() > 1 and _entries[1]["on"] != "" else 0
	_show()


func _paragraph(page: Control, y: float, font_size: int) -> Label:
	var label := BattleWindow.text(page, Vector2(56, y), "", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(968, 300)
	return label


## One press, passed on by the fight.
func feed(event: InputEvent) -> void:
	if event.is_action_pressed("move_up"):
		_step(-1)
	elif event.is_action_pressed("move_down"):
		_step(1)
	elif _at == 0 and event.is_action_pressed("move_left"):
		_pace(-1)
	elif _at == 0 and event.is_action_pressed("move_right"):
		_pace(1)
	elif _at == 0 and event.is_action_pressed("talk"):
		_pace(1, true)
	elif event.is_action_pressed("talk") and _entries[_at]["id"] in _can:
		wanted.emit(String(_entries[_at]["id"]))
	elif event.is_action_pressed("cancel") or event.is_action_pressed("talk") or opens(event):
		MenuSound.play(MenuSound.Kind.BACK)
		closed.emit()


## The buttons that open the notes, and shut them again.
static func opens(event: InputEvent) -> bool:
	for action: StringName in [&"what_now", &"menu", GameSettings.OPTIONS_ACTION]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false


func _step(by: int) -> void:
	_at = wrapi(_at + by, 0, _entries.size())
	_top = clampi(_top, maxi(_at - ROWS + 1, 0), _at)
	MenuSound.play(MenuSound.Kind.MOVE)
	_show()


func _pace(by: int, round_again := false) -> void:
	var n := GameSettings.PACE_NAMES.size()
	var was: int = GameSettings.value("battle_pace")
	GameSettings.set_value("battle_pace", wrapi(was + by, 0, n) if round_again else clampi(was + by, 0, n - 1))
	GameSettings.save()
	MenuSound.play(MenuSound.Kind.MOVE)
	_show()


func _show() -> void:
	var hints := [[ButtonHints.SIDES, "Change the first row"], [ButtonHints.BACK, "Back to the fight"]]
	if _entries[_at]["id"] in _can:
		hints.push_front([ButtonHints.PICK, "Make it happen now (review)"])
	_hints.show_hints(hints)
	for i in ROWS:
		var idx := _top + i
		_labels[i].visible = idx < _entries.size()
		if idx >= _entries.size():
			continue
		var row := _entries[idx]
		_labels[i].text = "Do foes wait?" if idx == 0 else String(row["name"])
		var colour := WHITE
		if idx > 0 and row["on"] != "":
			colour = GOLD
		elif idx != _at:
			colour = GREY
		_labels[i].add_theme_color_override("font_color", colour)
	_cursor.lay(Rect2(LIST_AT + Vector2(-44, (_at - _top) * ROW - 4.0), Vector2(572, 56)))
	if _at == 0:
		var pace: int = GameSettings.value("battle_pace")
		_head.text = "How the fight runs"
		_title.text = "◀  %s  ▶" % GameSettings.PACE_NAMES[pace]
		_what.text = GameSettings.PACE_HELP[pace]
		_out.text = "Left and right change it. It's in Options too."
		return
	var s := _entries[_at]
	_head.text = String(s["on"]) if s["on"] != "" else String(HEADS[s["kind"]])
	_title.text = s["name"]
	_what.text = BattleData.status_words(s, "what")
	_out.text = BattleData.status_words(s, "out")
