extends Room3D
## The Minutes Room: an owl who writes down everything said and done, as it is said and done, on a great roll of paper. All
## Pip is ever told to do is attend; the toy is finding out what else will be minuted. After a dozen minutes there is a motion,
## and one way to say aye.

const PAPER := Vector3(0.55, 1.98, 0.0)   # its middle; z is the wall
const PAPER_SIZE := Vector2(4.5, 2.2)
const DESK := Vector3(-2.75, 0, -1.35)
const LINES_UP := 6
const LETTERS_A_SECOND := 34.0
const QUORUM := 10            # minutes taken before there is a motion
const MOTIONS := 3
const PASSED := "room_motions"

var _written: Array[String] = []
var _queue: Array[String] = []
var _typing := ""
var _typed := 0.0
var _number := 0
var _paper: Label3D
var _owl: KitCreature
var _quill: Node3D
var _pools := {}              # conversation -> its lines still unused
var _still := 0.0
var _walked := 0.0
var _ran := 0.0
var _bump := 0.0
var _spin := 0.0
var _last_yaw := PI
var _last_at := Vector3.ZERO
var _said := {}               # things minuted once a visit
var _voting := false
var _vote := &""


func _init() -> void:
	ambient = Color(0.58, 0.58, 0.56)
	ambient_strength = 0.62


func _furnish() -> void:
	var wood := Color("5e3d2c")
	shell(Color("8fa283"), wood, Color("8a6446"))
	var z := -size.y / 2.0
	var roll := KitForms.paint(Color("8a5a3c"), INK_LINE)
	box(Vector3(PAPER_SIZE.x, PAPER_SIZE.y, 0.03), KitForms.paint(Color("f7edd4"), 0.01), Vector3(PAPER.x, PAPER.y - PAPER_SIZE.y / 2.0, z + 0.07))
	for sy: float in [-1.0, 1.0]:
		KitForms.tube(_set, 0.1, 0.1, PAPER_SIZE.x + 0.3, roll, Vector3(PAPER.x + PAPER_SIZE.x / 2.0 + 0.15, PAPER.y + sy * PAPER_SIZE.y / 2.0, z + 0.14), Vector3(0, 0, PI / 2.0))
	words_on("MINUTES", Vector3(PAPER.x, PAPER.y + 0.88, z + 0.1), 0.0034, Color("a02c24"))
	_paper = words_on("", Vector3(PAPER.x - PAPER_SIZE.x / 2.0 + 0.2, PAPER.y + 0.66, z + 0.1), 0.0036)
	_paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_paper.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_paper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_paper.width = (PAPER_SIZE.x - 0.4) / _paper.pixel_size
	_owl_desk()
	furniture("bookcaseClosed", Vector3(3.55, 0, -1.2), -90.0)
	furniture("bookcaseClosed", Vector3(3.55, 0, 0.2), -90.0)
	furniture("chairCushion", Vector3(1.3, 0, -1.3), 0.0, 1.15)   # the chair, who is in the chair
	box(Vector3(0.62, 0.2, 0.03), KitForms.paint(Color("f3dfb8"), 0.01), Vector3(1.3, 0.06, -0.72), 0.0, self)
	words_on("CHAIR", Vector3(1.3, 0.16, -0.7), 0.002)
	furniture("rugRectangle", Vector3(0.4, 0, 0.55), 0.0, 1.15, false)
	furniture("pottedPlant", Vector3(-3.5, 0, 1.3))
	for i in 5:   # what the shelves wouldn't hold
		furniture("books", Vector3(2.55 + 0.1 * sin(i * 2.0), 0.24 * i, -2.45), i * 37.0, 1.1, i == 0)
	model("res://assets/rooms/clock.glb", 2.3, Vector3(-3.6, 0, -0.1), 90.0)
	hide_lost(Vector3(3.15, 0, 1.25), -20.0, 0.95)
	lamp(Vector3(-2.2, 2.5, -0.6), Color(1.0, 0.8, 0.5), 2.0, 5.5, true)
	lamp(Vector3(1.4, 2.6, 0.2), Color(1.0, 0.86, 0.66), 1.5, 5.5)
	spots.append({"at": DESK + Vector3(0.35, 0, 1.25), "r": 1.0, "words": _owl_words, "call": _at_owl})
	spots.append({"at": Vector3(1.3, 0, -0.6), "r": 0.7, "words": "address the chair", "call": _to_the_chair})
	book(Vector3(2.5, 0, -0.75), -22.0, "read the very fat book", "book_garden_rules")
	_minute("minutes_enter")


func _owl_desk() -> void:
	var front := KitForms.paint(Color("6f4732"), INK_LINE)
	var top := KitForms.paint(Color("a8764c"), INK_LINE)
	box(Vector3(1.7, 1.05, 0.62), front, DESK)
	box(Vector3(1.86, 0.08, 0.8), top, DESK + Vector3(0, 1.05, 0))
	for i in 3:
		box(Vector3(0.44, 0.7, 0.04), KitForms.paint(Color("85573d"), 0.01), DESK + Vector3(-0.54 + i * 0.54, 0.16, 0.32))
	block(Rect2(DESK.x - 0.93, -size.y / 2.0, 1.86, DESK.z + 0.4 + size.y / 2.0))
	box(Vector3(0.9, 0.3, 0.6), front, DESK + Vector3(0, 0, -0.75))
	_owl = creature("owl", "", 1.3, DESK + Vector3(0, 0.45, -0.75), 22.0, "idle_2")
	box(Vector3(0.6, 0.02, 0.4), KitForms.paint(Color("f7edd4"), 0.008), DESK + Vector3(0, 1.13, 0.05), -8.0)
	_quill = Node3D.new()
	_quill.position = DESK + Vector3(0.1, 1.15, 0.05)
	add_child(_quill)
	KitForms.tube(_quill, 0.008, 0.012, 0.42, KitForms.paint(Color("fbf3dc"), 0.006), Vector3.ZERO, Vector3(0.2, 0, -0.5), 6)
	KitForms.ball(_quill, 0.1, KitForms.paint(Color("e4eef4"), 0.008), Vector3(0.15, 0.31, 0.05), Vector3(0.5, 1.9, 0.12)).rotation.z = -0.5


# --- Taking the minutes ---

## The next line of a pool in lines/rooms.txt goes in the queue. Each is used once before any comes round again.
func _minute(pool: String, fills := {}) -> void:
	if _queue.size() > 1:   # she can only write so fast
		return
	if not _pools.has(pool) or (_pools[pool] as Array).is_empty():
		_pools[pool] = DialogueBox.load_conversation(pool, LINES).map(func(l: Dictionary) -> String: return l["text"])
	if (_pools[pool] as Array).is_empty():
		return
	write((String((_pools[pool] as Array).pop_front())).format(fills))


func write(words: String) -> void:
	_number += 1
	_queue.append("%d. %s" % [_number, punctuate(words)])


## She lost her comma some time ago, and has managed without until somebody hands it in.
static func punctuate(words: String) -> String:
	return words if LostThings.home("comma") else words.replace(",", "")


func _once(pool: String) -> void:
	if not _said.has(pool):
		_said[pool] = true
		_minute(pool)


func _type(delta: float) -> void:
	if _typing == "" and not _queue.is_empty():
		_typing = _queue.pop_front()
		_typed = 0.0
	loop("quill.ogg", 0.5 if _typing != "" else 0.0)
	var wag := sin(clock * 31.0) * 0.05 if _typing != "" else 0.0
	_quill.position.x = DESK.x + 0.1 + wag + (fmod(_typed, 24.0) / 24.0 * 0.2 if _typing != "" else 0.0)
	_quill.rotation.z = wag * 2.0
	if _typing == "":
		return
	_typed += delta * LETTERS_A_SECOND
	_paper.text = "\n".join(_fitting(_typing.left(int(_typed))))
	if _typed >= _typing.length() + 12:   # a breath after each
		_written.append(_typing)
		_typing = ""


## The newest minutes that fit on the paper, the one being written last: a long one takes two rows or more.
func _fitting(last: String) -> Array[String]:
	var up: Array[String] = [last]
	var rows := _rows(_typing)   # the whole of it, so nothing jumps as it is written
	for i in range(_written.size() - 1, -1, -1):
		rows += _rows(_written[i])
		if rows > LINES_UP:
			break
		up.push_front(_written[i])
	return up


func _rows(words: String) -> int:
	var one := _paper.font.get_height(_paper.font_size)
	var all := _paper.font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, _paper.width, _paper.font_size)
	return maxi(1, roundi(all.y / one))


func _step(delta: float) -> void:
	_type(delta)
	var moved := pip.position.distance_to(_last_at) if _last_at != Vector3.ZERO else 0.0
	_last_at = pip.position
	if busy or _voting:
		_still = 0.0
		return
	var pushing := Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3
	if moved > 0.001 and moved < 0.5:
		if _still > 9.0:
			_minute("minutes_up")
		_still = 0.0
		_walked += moved
		_ran = _ran + delta if _run else 0.0
		_spin += angle_difference(_last_yaw, pip_yaw)
	else:
		_still += delta
		_spin = move_toward(_spin, 0.0, delta * 2.0)
	_last_yaw = pip_yaw
	_bump = _bump + delta if pushing and moved < 0.001 else 0.0
	if _walked > 5.0:
		_walked = 0.0
		_minute("minutes_walk")
	if _ran > 1.2:
		_ran = -8.0
		_minute("minutes_run")
	if _bump > 0.5:
		_bump = -4.0
		_minute("minutes_bump")
	if absf(_spin) > TAU * 1.6:
		_spin = 0.0
		_minute("minutes_spin")
	if _still > 5.0 and _still - delta <= 5.0:
		_minute("minutes_still")
	if rester.pose.sit > 0.5 and rester.pose.lie <= 0.0:
		_once("minutes_sit")
	if rester.pose.lie > 0.6:
		_once("minutes_lie")
	if rester.pose.doze > 0.8:
		_once("minutes_doze")
	if moved > 0.0 and _number > 4 and pip.position.z > size.y / 2.0 - 0.7 and absf(pip.position.x) < 0.8:
		_once("minutes_door")
	if pip.position.distance_to(Vector3(-3.5, 0, 1.3)) < 0.95:
		_once("minutes_plant")
	if pip.position.x > 2.6 and pip.position.z < 0.8:
		_once("minutes_books")


func _farted() -> void:
	if _voting:
		return
	_owl.play_clip("shrug")
	await wait(0.4)
	_minute("minutes_fart", {"n": str(PlayStats.count(PlayStats.FARTS))})


# --- The owl, the chair and the motion ---

func _owl_words() -> String:
	return "hear the motion" if _number >= QUORUM and GameState.get_flag("room_minutes_met") else "talk to the owl"


func _at_owl() -> void:
	if not GameState.get_flag("room_minutes_met"):
		GameState.set_flag("room_minutes_met")
		await say("minutes_hello")
		_minute("minutes_talk")
		return
	if LostThings.home("comma") and not GameState.get_flag("room_minutes_comma"):
		GameState.set_flag("room_minutes_comma")
		await say("minutes_comma")
		return
	if _number < QUORUM:
		await say("minutes_quorum", {"n": str(QUORUM - _number)})
		_minute("minutes_talk")
		return
	await _motion()


func _to_the_chair() -> void:
	await say("minutes_chair")
	_minute("minutes_chair_said")


func _motion() -> void:
	var which := int(GameState.get_flag(PASSED, 0)) % MOTIONS + 1
	await say("minutes_motion_%d" % which)
	captive = true
	_voting = true
	_vote = &""
	put(Vector3(-0.6, 0, 0.5), 0.0)
	clip("pip_idle")
	shot = {"at": Vector3(-0.2, 2.6, 5.4), "look": Vector3(-0.2, 1.3, -1.0), "fov": 40.0}
	hint("{fart}: aye     {cancel}: say nothing")
	while _vote == &"":
		await get_tree().process_frame
		if not is_inside_tree():
			return
	hint("")
	if _vote == &"fart":
		let_fart()
		await wait(1.1)
		_number += 1
		_queue.append("%d. %s" % [_number, punctuate("The ayes have it. So does the rest of the room.")])
		_owl.play_clip("agree")
		play("res://assets/audio/stack/clear_3.ogg", -6.0)
		for i in 5:
			burst(Vector3(-2.0 + i, 2.9, -1.0), KitForms.FLAVOURS[i], 14, 2.0, 0.04)
		if int(GameState.get_flag(PASSED, 0)) < MOTIONS:
			GameState.pebbles += 10
		GameState.set_flag(PASSED, int(GameState.get_flag(PASSED, 0)) + 1)
		await wait(1.6)
		await say("minutes_carried_%d" % which)
	else:
		write("Pip said nothing, loudly.")
		await wait(1.0)
	_number = 0   # a new sheet
	_written.clear()
	shot = {}
	_voting = false
	captive = false


func _press(action: StringName) -> void:
	if _voting and _vote == &"" and action in [&"fart", &"cancel"]:
		_vote = action
