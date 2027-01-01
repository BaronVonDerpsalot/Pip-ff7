class_name InsultMarket
extends StageGame3D
## The Floating Market's insult game, in grey (THE-428, docs/recipes/insult-market.md): seven boats along a pontoon, where an insult is a
## compliment and being nice puts the price up, and Mortlake the heron at the far end. Dolores teaches it once, in three (look, like,
## land), and after that the player builds Pip's insults out of three bits, so the terrible ones are the player's own fault. When a stall
## gives in Pip goes off on one by himself, longer the more he has beaten. InsultRound has the rules, InsultPicker the window,
## data/minigames/insult_bank.json the bits, lines/insult_market.txt everything else that is said.
##   godot --headless --path . res://tests/run_tests.tscn -- only=insult
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://scenes/grey/insult_market.tscn -- --shot=<dir>

const LINES := "res://lines/insult_market.txt"
const TRY_MORTLAKE := "insults_try_mortlake"   ## story flag the review list sets: everybody else beaten
const TRY_OWN := "insults_try_own"             ## the same: the lesson done, standing by the next boat
const APART := 7.5                 ## metres from boat to boat
const BOAT_Z := -2.7
const SHORE_X := -6.0
const HERON_X := 7 * APART + 5.0
const WALK := Rect2(-7.0, 0.35, HERON_X + 9.0, 2.5)
const PACE := 5.6
const REACH := 2.4                 ## how near a counter Talk works
const FOR_MORTLAKE := 5            ## stalls to beat before she'll look at him
const PRICE := 8                   ## pebbles
const WATER := Color(0.33, 0.47, 0.52)
const PLANK := Color(0.6, 0.58, 0.55)
const HULL_GREY := Color(0.47, 0.48, 0.5)
## Who stands in for whom, out of the models there are: [creature, skin, height, width, hue turn, how bright]. None of them is the real thing.
const LOOKS := {
	"dolores": [["frog", "toad_grump", 1.75, 1.6, 0.0, 1.0]],
	"clement": [["otter", "", 1.35, 1.0, 0.0, 1.0]],
	"perpetua": [["frog_granny", "", 1.05, 1.1, 0.0, 0.85]],
	"quillon": [["old_mole", "", 1.0, 0.8, 0.0, 1.25]],
	"haddows": [["rabbit", "", 1.35, 0.9, 0.0, 1.0], ["rabbit", "", 1.35, 0.9, 0.0, 1.0]],
	"florian": [["squirrel_gent", "", 1.3, 0.75, 0.0, 1.0]],
	"griselda": [["badger", "", 1.5, 1.25, 0.0, 1.0]],
	"mortlake": [["teeterlow", "", 2.4, 1.0, 0.0, 0.55]],
}
const SHOPPERS := [["newt", 5.0], ["goat", 19.5], ["beetle", 33.5], ["mouse_child", 41.5]]
const LAUGHS := ["", "heh.", "HA!", "HAAAA!"]   ## by how good it was
const NICE := "(say something nice instead)"
## Dolores's lesson: what she says about herself, then for each part its conversation, the insult so far, the bits to pick from, and the
## conversation each bit leads to ("" is the right one).
const LESSON_SAYS := "I look WONDERFUL today."
const LESSON := [
	["lesson_look", "", ["You smell like ...", "You look like ...", "You look LOVELY"], ["lesson_look_smell", "", "lesson_look_nice"]],
	["lesson_like", "You look like", ["someone's sat on a goose ...", "a very nice lady", "you were put together in the dark ..."],
			["lesson_like_goose", "lesson_like_nice", ""]],
	["lesson_land", "You look like you were put together in the dark", ["by two people who weren't speaking", "and it wants its things back",
			"and I'm SO sorry"], ["", "lesson_land_things", "lesson_land_sorry"]],
]
const LESSON_SAID := "You look like you were put together in the dark by two people who weren't speaking."

var stalls: Array[Dictionary] = []      ## the bank's, with `x`, `bodies`, `boat`, `beaten`, `met`, `price`
var round_now: InsultRound
var cue_now := {}
var worst := ""                         ## the worst thing he has said, for Firefly to bring up
var offered: Array[String] = []         ## the ids behind the rows showing
var met := false                        ## Dolores has told him the custom
var gulled := false
var finished_her := false
## Tests: words are looked up but not shown, and `answer` picks instead of the player: (round, cue, slot, offered) -> id, "" for something
## nice. `slot` is look, like or land.
var quick := false
var answer := Callable()

var _busy := false
var _with := -1                         ## the stall he is up against
var _near := -1
var _bubble_left := 0.0
var _bubble_over := Vector3.ZERO
var _bubble_box: PanelContainer
var _bubble_text: Label
var _had_own := false
var _worst_laughs := 2
var _firefly: Firefly3D
var _shore: KitCreature
var _shoppers: Array[KitCreature] = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _fov := 42.0
var _stand := Vector3.ZERO              ## where he goes while he is at it
var _picker: InsultPicker
var _bot_to := INF                      ## the picture run: walk here


func _build() -> void:
	_done_flag = "insult_market_done"
	var water := PlaneMesh.new()
	water.size = Vector2(320, 220)
	_part(self, water, Vector3(HERON_X * 0.5, -0.01, -20.0), _flat(WATER))
	_part(self, _slab(Vector3(WALK.size.x + 1.0, 0.3, 3.4)), Vector3(WALK.get_center().x, 0.02, 1.55), _flat(PLANK))
	for k in int(WALK.size.x / 2.0):
		_box(self, Vector3(0.05, 0.02, 3.4), Vector3(WALK.position.x + k * 2.0, 0.18, 1.55), _flat(PLANK.darkened(0.25)))
	_box(self, Vector3(9.0, 1.0, 9.0), Vector3(SHORE_X - 5.2, -0.3, 1.0), _flat(Color(0.6, 0.62, 0.5)))
	var bank := InsultRound.bank()
	for i in (bank.stalls as Array).size():
		_build_stall((bank.stalls[i] as Dictionary).duplicate(), i)
	for s: Array in SHOPPERS:
		var kc := _creature(s[0], "", 1.0, Vector3(s[1], DECK, 2.7), 2.6, func(c: KitCreature) -> void: c.walking = true)
		kc.play_clip("idle")
		_shoppers.append(kc)
	_shore = _creature("hedgehog", "", 1.0, Vector3(SHORE_X, DECK, 0.6), 0.9, func(c: KitCreature) -> void: c.walking = true)
	_shore.play_clip("idle")
	_firefly = Firefly3D.new()
	add_child(_firefly)
	_firefly.glow = FireflyFollower.GLOW_DIM
	_build_bubble()
	pip_at = Vector3(-4.6, DECK, 1.6)
	pip_yaw = PI * 0.5
	for flag: String in [TRY_OWN, TRY_MORTLAKE]:
		if GameState.get_flag(flag):
			_start_late(flag == TRY_MORTLAKE)
			GameState.clear_flag(flag)   # for this visit only
	_murmur_level = 0.3
	_aim_camera(1.0)
	_refresh()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shots.call_deferred(a.trim_prefix("--shot="))


const DECK := 0.17


func _slab(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _build_stall(s: Dictionary, i: int) -> void:
	var heron: bool = s.id == "mortlake"
	s.x = HERON_X if heron else i * APART
	s.beaten = false
	s.met = false
	s.price = PRICE
	s.bodies = [] as Array[KitCreature]
	var boat := Node3D.new()
	add_child(boat)
	boat.position = Vector3(s.x, 0.0, BOAT_Z)
	s.boat = boat
	_box(boat, Vector3(5.4, 0.55, 3.0), Vector3(0, -0.05, 0), _flat(HULL_GREY))
	_box(boat, Vector3(5.8, 0.18, 3.3), Vector3(0, 0.2, 0), _flat(HULL_GREY.lightened(0.15)))
	if not heron:
		_box(boat, Vector3(3.2, 0.7, 0.6), Vector3(0, 0.62, 1.1), _flat(PLANK.darkened(0.1)))
		for side: float in [-1.9, 1.9]:
			_box(boat, Vector3(0.12, 2.7, 0.12), Vector3(side, 1.6, 0.9), _flat(HULL_GREY.darkened(0.2)))
		_box(boat, Vector3(4.2, 0.6, 0.1), Vector3(0, 2.9, 0.92), _flat(PLANK.lightened(0.2)))
		var sign_text := Label3D.new()
		sign_text.text = s.sign
		sign_text.font_size = 96
		sign_text.pixel_size = 0.0055
		sign_text.outline_size = 0
		sign_text.modulate = INK
		UIStyle.paint_sign(sign_text)
		boat.add_child(sign_text)
		sign_text.position = Vector3(0, 2.9, 0.98)
	var looks: Array = LOOKS[s.id]
	for k in looks.size():
		var l: Array = looks[k]
		var kc := KitCreature.new()
		kc.creature = l[0]
		kc.skin = l[1]
		kc.height = l[2]
		kc.width = l[3]
		kc.hue_turn = l[4]
		kc.brightness = l[5]
		kc.walking = true
		kc.position = Vector3((k - (looks.size() - 1) * 0.5) * 1.3, 0.29 + maxf(0.0, 1.45 - float(l[2])) * 0.9, 0.25 if not heron else 0.5)
		boat.add_child(kc)
		_shadow(kc, 0.6)
		_act(kc, "idle")
		(s.bodies as Array[KitCreature]).append(kc)
	if s.id == "perpetua":   # a terrapin, if you squint
		var shell := SphereMesh.new()
		shell.radius = 0.3
		shell.height = 0.56
		_part(s.bodies[0], shell, Vector3(0, 0.5, -0.36), _flat(Color(0.42, 0.44, 0.36)))
	stalls.append(s)


func _build_bubble() -> void:
	_bubble_box = PanelContainer.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.06, 0.05, 0.1, 0.8)
	plate.set_corner_radius_all(22)
	plate.set_content_margin_all(18)
	_bubble_box.add_theme_stylebox_override("panel", plate)
	_bubble_text = UIStyle.menu_font_on(Label.new())
	_bubble_text.add_theme_font_size_override("font_size", 36)
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_text.custom_minimum_size.x = 720
	_bubble_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_box.add_child(_bubble_text)
	_bubble_box.visible = false
	_hud_layer.add_child(_bubble_box)


## For looking at the later parts: the lesson done, and everybody but the heron beaten if it's her he has come to see.
func _start_late(all: bool) -> void:
	met = true
	for s in stalls:
		s.beaten = s.id == "dolores" or (all and s.id != "mortlake")
		s.met = s.beaten
	_had_own = all
	pip_at.x = HERON_X - 6.5 if all else float(stalls[1].x) - 3.5


## Nothing leads here but the review list and the debug menu, so the pause menu is the way out.
func opens_menu() -> bool:
	return true


# --- How far he has got ---------------------------------------------------------------------------------------------------------

func beaten() -> int:
	return stalls.filter(func(s: Dictionary) -> bool: return s.beaten).size()


## 0 mortified, 1 warming up, 2 unbearable.
func stage() -> int:
	var n := beaten()
	return 0 if n < 2 else (1 if n < 5 else 2)


func stage_name() -> String:
	return ["cautious", "warm", "brilliant"][stage()]


# --- Walking about --------------------------------------------------------------------------------------------------------------

func _talk() -> void:
	match _state:
		"idle":
			_state = "playing"
			_say("")
		"won":
			_state = "playing"
			_say("")
		"playing":
			if _busy:
				_bubble_left = 0.0   # on with it
				return
			if _near >= 0:
				duel(_near)
			elif absf(pip_at.x - SHORE_X) < 1.8:
				_at_the_shore()


func _press_event(event: InputEvent) -> void:
	if event.is_action_pressed("fart") and _state == "playing" and not _busy:
		pip_fart_again()
		_fart_sound()
		_puff(pip_at + Vector3(0, 0.5, 0.3), Vector3(0, 0, 1), 0.4)
		_busy_fart = 0.8
		if _near >= 0 and stalls[_near].id == "quillon":
			_popup("Honeysuckle.", _over(3), Color.WHITE, 2.4)


var _busy_fart := 0.0


func _words() -> String:
	match _state:
		"idle":
			return ("In this market an insult is a compliment. Being nice puts the price up.\n"
					+ "You build Pip's insults, a bit at a time. The good ones get laughs. The bad ones are your fault.\n"
					+ "Move with %s. %s: talk, and pick.\n%s: start%s") \
					% ["the left stick" if _pad else "the arrows or WASD", _button(&"talk"), _button(&"talk"), _leave_words()]
		"won":
			return "Mortlake is beaten, and the whole market is rude to her every morning. She's very happy.\n%s: carry on%s" % [_button(&"talk"), _leave_words()]
	if _busy:
		return ""
	if _near >= 0:
		var s := stalls[_near]
		return "%s: %s %s" % [_button(&"talk"), "insult" if not s.beaten else "insult, again,", s.name]
	if absf(pip_at.x - SHORE_X) < 1.8:
		return "%s: talk" % _button(&"talk")
	return ""


func _step(delta: float) -> void:
	delta = minf(delta, 0.1)
	for i in stalls.size():
		(stalls[i].boat as Node3D).position.y = sin(_clock * 0.9 + i * 1.7) * 0.045
	_busy_fart = maxf(0.0, _busy_fart - delta)
	var push := Vector2.ZERO
	if _state == "playing" and not _busy:
		push = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if _bot_to != INF:
			push = Vector2(signf(_bot_to - pip_at.x), 0) if absf(_bot_to - pip_at.x) > 0.15 else Vector2.ZERO
	if _with >= 0:
		_stand_up_to(delta)
	elif push.length() > 0.15:
		var by := push.limit_length(1.0) * PACE * delta
		pip_at.x = clampf(pip_at.x + by.x, WALK.position.x, WALK.end.x)
		pip_at.z = clampf(pip_at.z + by.y, WALK.position.y, WALK.end.y)
		pip_yaw = atan2(push.x, push.y)
		if _busy_fart <= 0.0:
			pip_play("pip_creep" if push.length() < 0.6 else "pip_run", 1.0)
	elif _busy_fart <= 0.0:
		pip_play("pip_idle")
	pip_at.y = DECK
	if _with < 0:
		pip_tall = move_toward(pip_tall, 1.0, delta)
	for kc in _shoppers:
		kc.visible = _with < 0   # the camera comes round to where they stand
	_firefly.position = _firefly.position.lerp(pip_at + Vector3(-0.75, 1.55 + sin(_clock * 2.1) * 0.08, 0.35), 1.0 - exp(-4.0 * delta))
	if _state == "playing" and not _busy:
		_look_for_near()
	_show_bubble(delta)
	_aim_camera(1.0 - exp(-3.2 * delta))


func _look_for_near() -> void:
	var now := -1
	for i in stalls.size():
		if absf(stalls[i].x - pip_at.x) < REACH:
			now = i
	if now != _near or _hint.text != _words():
		_near = now
		_refresh()
	if not met and _near == 0:
		duel(0)


## Something said over somebody's head, which goes by itself; talk hurries it along. For what would be a slog a box at a time.
func _aloud(speaker: String, words: String, over: Vector3) -> void:
	if quick:
		await get_tree().process_frame
		return
	_bubble_text.text = words
	_bubble_over = over
	_bubble_left = 0.9 + words.length() * 0.035
	if Babble.has_voice(speaker):
		_voice.say(speaker, words)
	while _bubble_left > 0.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return


func _show_bubble(delta: float) -> void:
	_bubble_left -= delta
	_bubble_box.visible = _bubble_left > 0.0
	if _bubble_box.visible:
		_bubble_box.reset_size()
		var at := on_screen(_bubble_over) if _bubble_over != Vector3.INF else Vector2(960, 1000)
		var room := SIZE - _bubble_box.size - Vector2(30, 30)
		_bubble_box.position = (at - Vector2(_bubble_box.size.x * 0.5, _bubble_box.size.y)).clamp(Vector2(30, 30), room)


## Over a stallholder's sign. Pip's own go along the bottom, where the player has just been building them.
func _over(i: int) -> Vector3:
	return Vector3(stalls[i].x, 3.55, BOAT_Z)


func _over_pip() -> Vector3:
	return Vector3.INF


func _at_the_shore() -> void:
	_busy = true
	_refresh()
	pip_yaw = PI
	await _chat("shore")
	_act(_shore, "cheer")
	_free()


func _free() -> void:
	_busy = false
	_with = -1
	_refresh()


# --- Camera, and how he holds himself -------------------------------------------------------------------------------------------

func _view() -> Dictionary:
	return {"position": _eye, "look_at": _look, "fov": _fov, "glide": 1.2}


func _aim_camera(k: float) -> void:
	var eye := Vector3(pip_at.x + 0.6, 4.6, 10.5)
	var look := Vector3(pip_at.x + 0.6, 1.0, -1.2)
	var fov := 42.0
	if _with >= 0:   # round to the side of them both, and low in the frame's top half: the words take the bottom
		var x: float = stalls[_with].x
		eye = Vector3(x + 5.3, 3.0, 3.3)
		look = Vector3(x + 0.35, -0.75, -0.9)
		fov = 48.0
		if stalls[_with].id == "mortlake":
			eye += Vector3(0.6, 0.5, 1.2)
			look.y += 0.3
	_eye = _eye.lerp(eye, k)
	_look = _look.lerp(look, k)
	_fov = lerpf(_fov, fov, k)


## Cautious he keeps his distance, half turned to go. By the end he is up at the counter, taller than he is, turned to the crowd.
func _stand_up_to(delta: float) -> void:
	var x: float = stalls[_with].x
	var how := stage()
	var to := Vector3(x + [1.0, 0.8, 0.6][how], DECK, [1.0, 0.65, 0.35][how])
	var gap := Vector2(to.x - pip_at.x, to.z - pip_at.z)
	if gap.length() > 0.12:
		var by := gap.normalized() * minf(4.2 * delta, gap.length())
		pip_at += Vector3(by.x, 0, by.y)
		pip_yaw = atan2(gap.x, gap.y)
		pip_play("pip_walk" if how > 0 else "pip_creep", 1.4)
	else:
		pip_yaw = PI + [-0.75, 0.25, 0.95][how]
		pip_play("pip_idle", [1.5, 1.0, 0.8][how])
	pip_tall = move_toward(pip_tall, [0.9, 1.0, 1.08][how], delta * 0.5)


## A clip on a stallholder. The heron has only her own two.
func _act(kc: KitCreature, clip: String) -> void:
	if kc.creature == "teeterlow":
		kc.play_clip("own", 1.0)
	else:
		kc.play_clip(clip)


func _act_all(i: int, clip: String) -> void:
	for kc: KitCreature in stalls[i].bodies:
		_act(kc, clip)


# --- Words ----------------------------------------------------------------------------------------------------------------------

## A conversation of insult_market.txt, with {who}, {line} and {stall} filled in. `only` picks one line of it.
func lines_of(id: String, fill := {}, only := -1) -> Array[Dictionary]:
	var out := DialogueBox.load_conversation(id, LINES)
	if out.is_empty():
		push_error("No conversation '%s' in %s" % [id, LINES])
	if only >= 0 and not out.is_empty():
		out = [out[only % out.size()]]
	for l in out:
		for key: String in fill:
			l["speaker"] = String(l["speaker"]).replace("{%s}" % key, fill[key])
			l["text"] = String(l["text"]).replace("{%s}" % key, fill[key])
	return out


func _chat(id: String, fill := {}) -> void:
	await _show_lines(lines_of(id, fill), id)


func _show_lines(lines: Array[Dictionary], id := "") -> void:
	if quick or lines.is_empty():
		await get_tree().process_frame
		return
	var box := DialogueBox.new()
	box.add_lines(lines)
	box._file = LINES   # for a note on the line (dialogue-notes.md)
	box._id = id
	add_child(box)
	await box.finished


func _wait(seconds: float) -> void:
	if quick:
		await get_tree().process_frame
	else:
		await create_tween().tween_interval(seconds).finished


# --- At a stall -----------------------------------------------------------------------------------------------------------------

func duel(i: int) -> void:
	var s := stalls[i]
	var heron: bool = s.id == "mortlake"
	_busy = true
	_refresh()
	if heron and s.beaten:
		_with = i
		await _chat("mortlake_after")
		_free()
		return
	if heron and beaten() < FOR_MORTLAKE:
		_murmur_level = 0.0
		await _chat("mortlake_early")
		_murmur_level = 0.3
		pip_at.x = HERON_X - REACH - 0.6
		_free()
		return
	_with = i
	await _wait(0.6)
	if not met:
		await _lesson(i)
		return
	if not s.met and not lines_first(s).is_empty():
		await _show_lines(lines_first(s))
	s.met = true
	s.price = PRICE
	round_now = InsultRound.new(s, _rng)
	if not heron:
		var madam: bool = stage() == 2 and s.id in ["dolores", "perpetua", "griselda"]
		await _say_lines(lines_of("brilliant_before_madam") if madam else lines_of("%s_before" % stage_name(), {}, beaten()), i)
	while not round_now.won() and not round_now.lost():
		cue_now = round_now.next()
		await _exchange(i)
		if not is_inside_tree():
			return
	if round_now.lost():
		await _lose(i)
	elif heron:
		await _beat_mortlake(i)
	else:
		await _win(i)
	round_now = null


## The custom, and then the one lesson there is. He can't fail it, only be told off.
func _lesson(i: int) -> void:
	var s := stalls[i]
	met = true
	s.met = true
	_act_all(i, "talk_big")
	await _chat("intro")
	for part: Array in LESSON:
		await _chat(part[0])
		for told: String in part[3]:
			if quick and told != "":
				await _chat(told)
		while not quick:
			_open_picker(s, [LESSON_SAYS])
			var bits: Array[String] = []
			bits.assign(part[2])
			var row: int = await _picker.choose(part[1], bits)
			_picker.queue_free()
			if part[3][row] == "":
				_play(preload("res://assets/audio/pokes/ting.ogg"), 1.0, -6.0)
				break
			_act_all(i, "headache")
			await _chat(part[3][row])
	await _aloud("Pip", LESSON_SAID, _over_pip())
	_laugh(i, 3)
	await _chat("lesson_right")
	_act_all(i, "victory")
	await _chat("dolores_win")
	await _chat("lesson_done")
	s.beaten = true
	_act_all(i, "idle")
	_free()


func lines_first(s: Dictionary) -> Array[Dictionary]:
	return lines_of("%s_first" % s.id) if s.id == "haddows" else ([lines_of("mortlake_start")[0], lines_of("mortlake_start")[1]] as Array[Dictionary] if s.id == "mortlake" else [] as Array[Dictionary])


func _exchange(i: int) -> void:
	var s := stalls[i]
	var heron: bool = s.id == "mortlake"
	_boast_clip(i, String(cue_now.get("does", "talk_big")))
	var built := await _build_insult(s)
	if built.is_empty():
		s.price += 4
		round_now.be_polite()
		_act_all(i, "headache")
		await _chat("%s_polite" % s.id)
		return
	var words := round_now.said(built[0], built[1], built[2])
	await _aloud("Pip", words, _over_pip())
	var was := round_now.laughs
	var came := round_now.judge(cue_now, built[0], built[1], built[2])
	var n: int = came.laughs
	s.price = maxi(1, s.price - n)
	_laugh(i, n)
	await _wait(0.5)
	var new_worst: bool = n < _worst_laughs
	if new_worst:
		worst = words
		_worst_laughs = n
	if heron:
		if n <= InsultRound.DUD and not round_now.lost():
			await _chat("mortlake_slip")
		for at: int in [3, 6, 9]:
			if was < at and round_now.laughs >= at:
				if at == 6:
					_act_all(0, "sit")
				await _chat("mortlake_%d" % at)
	elif n < 3:
		await _bad(i, built, came)
		if new_worst:
			await _say_lines(lines_of("worst_kept"), i)
	elif not _had_own:
		_had_own = true
		await _chat("own_first")
	elif was == 0 and stage() < 2:
		await _say_lines(lines_of("%s_after" % stage_name(), {}, beaten()), i)


## What the stallholder makes of one that wasn't right: about the first bit that went wrong.
func _bad(i: int, built: Array[String], came: Dictionary) -> void:
	var id := "bad_all"
	if came.laughs > 0:
		id = "bad_look" if not came.look else ("bad_like" if not came.like else "bad_land")
	_act_all(i, "headache" if came.laughs <= InsultRound.DUD else "agree")
	var fill := {"who": stalls[i].who, "thing": InsultRound.bank().pictures[built[1]].thing, "doing": String(cue_now.about).to_upper()}
	await _say_lines(lines_of(id, fill, _rng.randi_range(0, 2)), i)


## Lines said over heads rather than in the box.
func _say_lines(lines: Array[Dictionary], i: int) -> void:
	for l in lines:
		var over := _over(i)
		if l.speaker == "Pip":
			over = _over_pip()
		elif l.speaker == "Firefly":
			over = _firefly.position + Vector3(0, 0.4, 0)
		await _aloud(l.speaker, l.text, over)


func _open_picker(s: Dictionary, says: Array) -> void:
	_picker = InsultPicker.new()
	_picker.who = s.name
	_picker.says = says
	_picker.speakers = [s.who, s.get("who2", s.who)]
	add_child(_picker)


## The three bits he picked, [] for something nice.
func _build_insult(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not answer.is_valid():
		_open_picker(s, cue_now.says if cue_now.says is Array else [cue_now.says])
	for slot: String in ["look", "like", "land"]:
		var rows: Array[String] = []
		var so_far := ""
		match slot:
			"look":
				offered = round_now.openings(cue_now)
				for id in offered:
					rows.append(round_now.opening_text(id) + " ...")
				rows.append(NICE)
			"like":
				offered = round_now.pictures(out[0])
				so_far = round_now.opening_text(out[0])
				for id in offered:
					rows.append(InsultRound.picture_text(id) + " ...")
			"land":
				offered = round_now.tails(out[1])
				so_far = "%s %s" % [round_now.opening_text(out[0]), InsultRound.picture_text(out[1])]
				for id in offered:
					rows.append(InsultRound.tail_text(id))
		var got := ""
		if answer.is_valid():
			await get_tree().process_frame
			got = answer.call(round_now, cue_now, slot, offered)
		else:
			var row: int = await _picker.choose(so_far, rows)
			got = offered[row] if row < offered.size() else ""
		if got == "":
			out.clear()
			break
		out.append(got)
	if is_instance_valid(_picker):
		_picker.queue_free()
	return out


func _boast_clip(i: int, does: String) -> void:
	var kc: KitCreature = stalls[i].bodies[0]
	_act_all(i, "talk_big" if does == "pop" else does)
	if does == "pop":   # Griselda, up from under the counter
		var up := kc.position.y
		kc.position.y = up - 1.9
		var tw := kc.create_tween()
		tw.tween_interval(0.45)
		tw.tween_property(kc, "position:y", up, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## How it went down, 0 to 3.
func _laugh(i: int, n: int) -> void:
	if n <= InsultRound.DUD:
		_play(preload("res://assets/audio/pokes/pop.ogg"), 0.5, -8.0)
		return
	if stalls[i].id == "mortlake":
		_murmur_level = 0.0
		_shockwave(pip_at + Vector3(0, 0.1, 0), GOLD, 1.0 + n)
		return
	_act_all(i, "cheer" if n == 3 else "agree")
	_popup(LAUGHS[n], _over(i), GOLD, 1.3)
	_burst(_over(i), GOLD, 6 * n, 3.0)
	_play(preload("res://assets/audio/pokes/ting.ogg"), 0.7 + 0.2 * n, -6.0)


## They have given in, and he can't stop: they say things, and he has answered before anybody picks anything. These are the lines the user
## has passed whole. One when he's cautious, three by the end.
func _off_on_one(i: int, many: int) -> void:
	var s := stalls[i]
	var k := 0
	for b in round_now.run_of(many):
		var says: Array = b.says if b.says is Array else [b.says]
		_act_all(i, "talk_big")
		for n in says.size():
			await _aloud(s.who if n == 0 else s.get("who2", s.who), says[n], _over(i))
		await _aloud("Pip", b.reply, _over_pip())
		if s.id == "mortlake":
			_shockwave(pip_at + Vector3(0, 0.1, 0), GOLD, 3.0 + k)
		else:
			_act_all(i, "cheer")
			_popup(LAUGHS[3], _over(i), GOLD, 1.0)
			_burst(_over(i), GOLD, 18 + 8 * k, 3.0 + k)
		_play(preload("res://assets/audio/pokes/ting.ogg"), 1.3 + 0.2 * k, -6.0)
		k += 1
		if b.get("gull", false) and not gulled:
			_gull(i)
		await _wait(0.5)
	if s.id in ["dolores", "florian"]:
		await _say_lines(lines_of("%s_more" % s.id), i)


func _win(i: int) -> void:
	var s := stalls[i]
	var was := stage_name()
	var first_time: bool = not s.beaten
	await _off_on_one(i, stage() + 1)
	s.beaten = true
	_act_all(i, "victory")
	await _chat("%s_win" % s.id)
	if first_time:
		await _chat("%s_win" % was)
		if stage_name() != was:   # she has noticed the change in him
			await _chat("%s_firefly" % stage_name())
	_popup_flat("%s: beaten" % s.name, Vector2(960, 420), GOLD, 2.4)
	_act_all(i, "idle")
	_free()


func _lose(i: int) -> void:
	var s := stalls[i]
	_act_all(i, "shrug")
	await _chat("%s_lose" % s.id)
	if s.id == "mortlake":
		_murmur_level = 0.3
		_send_back()
		return
	if stage() > 0:
		await _chat("%s_lose" % stage_name())
	_act_all(i, "idle")
	_free()


## She hasn't moved. He's somehow back at the other end.
func _send_back() -> void:
	_free()
	pip_at.x = -4.0
	pip_at.z = 1.6


func _beat_mortlake(i: int) -> void:
	await _off_on_one(i, 3)
	await _chat("mortlake_last")
	var last: Array = stalls[i]["last"]
	var k := 0
	if not answer.is_valid():
		_open_picker({"name": stalls[i].name, "who": "nobody at all"}, ["Not one of them has ever told me I was ugly."])   # she has said it already
		var rows: Array[String] = []
		rows.assign(last)
		k = await _picker.choose("", rows)
		_picker.queue_free()
	await _show_lines([{"speaker": "Pip", "expression": "cheeky", "mood": "", "text": last[k], "choices": []}] as Array[Dictionary])
	await _wait(2.6)
	await _chat("mortlake_end")
	if worst != "":
		await _chat("worst_back", {"line": worst})
	stalls[i].beaten = true
	finished_her = true
	GameState.set_flag(_done_flag)
	_murmur_level = 0.5
	_free()
	_state = "won"
	_say("The rudest boy in Tidesend")
	finished.emit({"won": true})


## The first time the gulls line lands, one flies over and craps on somebody's head. Once, and nobody mentions it. (The user's idea.)
func _gull(i: int) -> void:
	gulled = true
	var gull := Node3D.new()
	add_child(gull)
	var white := _glow(Color(0.96, 0.96, 0.94))
	_box(gull, Vector3(0.5, 0.18, 0.2), Vector3.ZERO, white)
	_box(gull, Vector3(0.14, 0.06, 0.06), Vector3(0.31, 0, 0), _glow(Color(0.95, 0.7, 0.2)))
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		gull.add_child(wing)
		_box(wing, Vector3(0.26, 0.04, 0.75), Vector3(0, 0, side * 0.42), white)
		var flap := wing.create_tween().set_loops()
		flap.tween_property(wing, "rotation:x", 0.5 * side, 0.16)
		flap.tween_property(wing, "rotation:x", -0.5 * side, 0.16)
	var head: Node3D = stalls[i].bodies[0] if stalls[i].id != "mortlake" else pip
	var over := to_local(head.global_position) + Vector3(0, 3.0, 0)
	gull.position = over + Vector3(-7, 1.2, 0)
	var tw := gull.create_tween()
	tw.tween_property(gull, "position", over, 1.0)
	tw.tween_callback(func() -> void: _drop(head, over))
	tw.tween_property(gull, "position", over + Vector3(8, 2.0, -1), 1.1)
	tw.tween_callback(gull.queue_free)


func _drop(head: Node3D, from: Vector3) -> void:
	var blob := SphereMesh.new()
	blob.radius = 0.13
	blob.height = 0.16
	var mess := _part(self, blob, from, _glow(Color(0.97, 0.97, 0.93)))
	var tall := 1.45 if head == pip else float((head as KitCreature).height)
	var to := to_local(head.global_position) + Vector3(0, tall, 0.05)
	var tw := mess.create_tween()
	tw.tween_property(mess, "position", to, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_play(preload("res://assets/audio/pokes/pop.ogg"), 0.7, -4.0)
		mess.scale = Vector3(1.7, 0.6, 1.7)
		mess.reparent(head))


# --- The picture over the top ---------------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _state != "playing":
		return
	if _with < 0:
		_draw_plate(Rect2(26, 24, 420, 72))
		_draw_left("Beaten: %d of 7" % stalls.slice(0, -1).filter(func(s: Dictionary) -> bool: return s.beaten).size(), Vector2(48, 74), 38)
		for i in stalls.size():
			if stalls[i].beaten:
				_draw_words("beaten", on_screen(_over(i)), 34, GOLD)
		return
	if round_now == null:
		return
	var s := stalls[_with]
	_draw_plate(Rect2(26, 24, 660, 206))
	_draw_left(s.name, Vector2(48, 78), 46)
	for k in round_now.need:
		_draw_face(Vector2(72 + k * 62, 130), k < round_now.laughs)
	for k in round_now.strikes:
		var on := k < round_now.duds
		_draw_left("x", Vector2(54 + k * 40, 212), 46, Color(1.0, 0.45, 0.4) if on else Color(1, 1, 1, 0.35))
	if s.id != "mortlake":
		_draw_left("Price: %s" % _count(s.price, "pebble"), Vector2(200, 208), 38, GOLD)


## A laugh had, or still to get.
func _draw_face(at: Vector2, on: bool) -> void:
	_hud.draw_circle(at, 26.0, INK)
	_hud.draw_circle(at, 22.0, GOLD if on else Color(0.45, 0.42, 0.42))
	if on:
		for side: float in [-8.0, 8.0]:
			_hud.draw_circle(at + Vector2(side, -6), 3.2, INK)
		_hud.draw_arc(at + Vector2(0, 1), 11.0, 0.15, PI - 0.15, 12, INK, 5.0)


# --- Pictures, for looking at it without playing ----------------------------------------------------------------------------------

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.6).timeout
	await _snap(dir, "0_card")
	_talk()
	_start_late(false)
	for n: int in [0, 2, 7]:
		pip_at.x = stalls[n].x - 1.0
		await get_tree().create_timer(1.6).timeout
		await _snap(dir, "1_walk_%d" % n)
	# One insult at each stage, good or bad, and what comes after it.
	for p: Array in [[1, 1, true], [4, 3, false], [5, 5, true], [7, 7, true]]:
		for k in stalls.size():
			stalls[k].beaten = k < p[1]
			stalls[k].met = true
		pip_at = Vector3(stalls[p[0]].x - 1.0, DECK, 1.6)
		duel(p[0])
		var built: Array[String] = []
		for slot: String in ["look", "like", "land"]:
			await _until_picker()
			if not is_inside_tree():
				return
			await get_tree().create_timer(1.3 if slot == "look" else 0.3).timeout
			await _snap(dir, "2_%s_%s" % [stalls[p[0]].id, slot])
			var row := 0
			for k in offered.size():
				if _right(slot, offered[k], built) == p[2]:
					row = k
			built.append(offered[row])
			_picker.pick(row)
		await get_tree().create_timer(0.6).timeout
		await _snap(dir, "3_%s_said" % stalls[p[0]].id)
		_bubble_left = 0.0
		await get_tree().create_timer(0.9).timeout
		await _snap(dir, "4_%s_after" % stalls[p[0]].id)
		if p[0] == 7:
			break
		answer = func(now: InsultRound, _c: Dictionary, _s: String, ids: Array[String]) -> String:   # the rest of it, in a hurry
			now.laughs = now.need
			return ids[0]
		while _busy:
			_hurry()
			if is_instance_valid(_picker) and _picker._asking:
				_picker.pick(0)
			await get_tree().process_frame
			if not is_inside_tree():
				return
		answer = Callable()
	get_tree().quit()


func _right(slot: String, id: String, built: Array[String]) -> bool:
	match slot:
		"look":
			return id == cue_now.about
		"like":
			return (InsultRound.bank().pictures[id].suits as Array).has(built[0])
	return InsultRound.bank().pictures[built[1]].tail == id


func _hurry() -> void:
	_bubble_left = 0.0
	for b in get_tree().get_nodes_in_group(&"dialogue_box"):
		if b is DialogueBox and not b.is_queued_for_deletion():
			(b as DialogueBox).finished.emit()
			b.queue_free()


func _until_picker() -> void:
	while not is_instance_valid(_picker) or not _picker._asking:
		_hurry()
		await get_tree().process_frame
		if not is_inside_tree():
			return


func _snap(dir: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, title])
