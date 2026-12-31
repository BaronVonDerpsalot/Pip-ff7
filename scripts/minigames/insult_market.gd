class_name InsultMarket
extends StageGame3D
## The Floating Market's insult game, a first grey go (THE-428, docs/recipes/insult-market.md): seven boats along a pontoon, where an insult
## is a compliment and being nice puts the price up, and Mortlake the heron at the far end. InsultRound has the rules, InsultPicker the
## window, data/minigames/insult_bank.json the boasts and comebacks, lines/insult_market.txt everything else that is said.
## Walking by a boat he overhears lines; the ones he has are what he is offered. How he says them goes by how many he has beaten (`stage`).
##   godot --headless --path . res://tests/run_tests.tscn -- only=insult
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://scenes/grey/insult_market.tscn -- --shot=<dir>

const LINES := "res://lines/insult_market.txt"
const TRY_MORTLAKE := "insults_try_mortlake"   ## story flag the review list sets: everybody else beaten, every line heard
const APART := 7.5                 ## metres from boat to boat
const BOAT_Z := -2.7
const SHORE_X := -6.0
const HERON_X := 7 * APART + 5.0
const WALK := Rect2(-7.0, 0.35, HERON_X + 9.0, 2.5)
const PACE := 5.6
const EARSHOT := 4.4
const REACH := 2.4                 ## how near a counter Talk works
const OVERHEARD := 4               ## lines a stall shouts before it is beaten; the rest after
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
const LAUGHS := ["HA!", "OOH!", "OH!", "HAAA!"]

var stalls: Array[Dictionary] = []      ## the bank's, with `x`, `bodies`, `boat`, `beaten`, `met`, `price`
var owned: Array[String] = []
var round_now: InsultRound
var boast_now := {}
var met := false                        ## Dolores has told him the custom
var gulled := false
var finished_her := false
## Tests: words are looked up but not shown, and `answer` picks instead of the player: (round, boast, offered) -> id, "" for something nice.
var quick := false
var answer := Callable()

var _busy := false
var _with := -1                         ## the stall he is up against
var _near := -1
var _heard_in := 1.2
var _shout_left := 0.0
var _shout_from := -1
var _shout_box: PanelContainer
var _shout_text: Label
var _firefly: Firefly3D
var _shore: KitCreature
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _fov := 42.0
var _stand := Vector3.ZERO              ## where he goes while he is at it
var _picker: InsultPicker
var _said_before := 0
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
	_shore = _creature("hedgehog", "", 1.0, Vector3(SHORE_X, DECK, 0.6), 0.9, func(c: KitCreature) -> void: c.walking = true)
	_shore.play_clip("idle")
	_firefly = Firefly3D.new()
	add_child(_firefly)
	_firefly.glow = FireflyFollower.GLOW_DIM
	_build_shout()
	pip_at = Vector3(-4.6, DECK, 1.6)
	pip_yaw = PI * 0.5
	for id: String in bank.lines:
		if bank.lines[id].at == "start":
			owned.append(id)
	if GameState.get_flag(TRY_MORTLAKE):
		_ready_for_mortlake()
		GameState.clear_flag(TRY_MORTLAKE)   # for this visit only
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
		shell.radius = 0.42
		shell.height = 0.8
		_part(s.bodies[0], shell, Vector3(0, 0.5, -0.36), _flat(Color(0.42, 0.44, 0.36)))
	stalls.append(s)


func _build_shout() -> void:
	_shout_box = PanelContainer.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.06, 0.05, 0.1, 0.8)
	plate.set_corner_radius_all(22)
	plate.set_content_margin_all(18)
	_shout_box.add_theme_stylebox_override("panel", plate)
	_shout_text = UIStyle.menu_font_on(Label.new())
	_shout_text.add_theme_font_size_override("font_size", 36)
	_shout_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shout_text.custom_minimum_size.x = 720
	_shout_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout_box.add_child(_shout_text)
	_shout_box.visible = false
	_hud_layer.add_child(_shout_box)


## Everybody but the heron beaten, for looking at the end of it.
func _ready_for_mortlake() -> void:
	met = true
	for s in stalls:
		s.met = true
		s.beaten = s.id != "mortlake"
	for id: String in InsultRound.bank().lines:
		if not owned.has(id):
			owned.append(id)
	pip_at.x = HERON_X - 6.5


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


func learn(id: String) -> bool:
	if owned.has(id):
		return false
	owned.append(id)
	return true


## The lines Mortlake needs that he hasn't got.
func missing() -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in stalls[-1].boasts:
		if not owned.has(b.win):
			out.append(b.win)
	return out


## The next line he'd overhear by a stall, "" when it has no more for him.
func next_shout(i: int) -> String:
	if i < 0 or stalls[i].id == "mortlake":
		return ""
	var all := InsultRound.heard_at(stalls[i].id)
	for id in (all if stalls[i].beaten else all.slice(0, OVERHEARD)):
		if not owned.has(id):
			return id
	return ""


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
					+ "They say something about themselves. Pick the insult that answers it: all of them are good, but only one fits.\n"
					+ "Pip only knows what he's heard, so stand by the boats and listen.\n"
					+ "Move with %s. %s: talk, and say it. Beat a few, then try the far end.\n%s: start%s") \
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
	_firefly.position = _firefly.position.lerp(pip_at + Vector3(-0.75, 1.55 + sin(_clock * 2.1) * 0.08, 0.35), 1.0 - exp(-4.0 * delta))
	if _state == "playing" and not _busy:
		_look_for_near()
		_listen(delta)
	_show_shout(delta)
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


## Standing by a boat he hears what it shouts across the water, one after another.
func _listen(delta: float) -> void:
	_heard_in -= delta
	if _heard_in > 0.0 or not met:
		return
	for i in stalls.size():
		if absf(stalls[i].x - pip_at.x) > EARSHOT:
			continue
		var id := next_shout(i)
		if id != "":
			_shout(i, id)
			return


func _shout(i: int, id: String) -> void:
	learn(id)
	var t := InsultRound.text_of(id)
	_shout_text.text = "\"%s\"" % t
	_shout_from = i
	_shout_left = 1.8 + t.length() * 0.035
	_heard_in = _shout_left + 0.5
	_act(stalls[i].bodies[0], "wave_help")
	_say_aloud(stalls[i].who, t)
	_popup_flat("Firefly keeps that one", Vector2(960, 930), GOLD, 1.8)


func _say_aloud(speaker: String, words: String) -> void:
	if Babble.has_voice(speaker) and not quick:
		_voice.say(speaker, words)


func _show_shout(delta: float) -> void:
	_shout_left -= delta
	var on := _shout_left > 0.0 and not _busy
	if _shout_from >= 0 and _shout_left <= 0.0:
		_act(stalls[_shout_from].bodies[0], "idle")
		_shout_from = -1
	_shout_box.visible = on
	if on:
		_shout_box.reset_size()
		var at := on_screen(_over(_shout_from))
		var room := SIZE - _shout_box.size - Vector2(30, 30)
		_shout_box.position = (at - Vector2(_shout_box.size.x * 0.5, _shout_box.size.y)).clamp(Vector2(30, 30), room)


## Over a stallholder's sign, so the shout doesn't sit on it.
func _over(i: int) -> Vector3:
	return Vector3(stalls[i].x, 3.55, BOAT_Z)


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
	_heard_in = 0.8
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
	_shout_left = 0.0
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
	if heron and not missing().is_empty():
		var at: String = InsultRound.bank().lines[missing()[0]].at
		for o in stalls:
			if o.id == at:
				await _chat("mortlake_missing", {"stall": o.name})
		_send_back()
		return
	_with = i
	var opening := ""
	await _wait(0.8)
	if not met:
		met = true
		_act_all(i, "talk_big")
		await _chat("intro")
		learn("boat")
		opening = "boat"
	elif not s.met and not lines_first(s).is_empty():
		await _show_lines(lines_first(s))
	s.met = true
	if not s.beaten:
		s.price = PRICE
	round_now = InsultRound.new(s, owned, _rng, opening)
	_said_before = 0
	while not round_now.won() and not round_now.lost():
		boast_now = round_now.next()
		if boast_now.is_empty():
			break
		await _exchange(i)
	if round_now.lost():
		await _lose(i)
	elif heron:
		await _beat_mortlake(i)
	else:
		await _win(i)
	round_now = null


func lines_first(s: Dictionary) -> Array[Dictionary]:
	return lines_of("%s_first" % s.id) if s.id == "haddows" else ([lines_of("mortlake_start")[0], lines_of("mortlake_start")[1]] as Array[Dictionary] if s.id == "mortlake" else [] as Array[Dictionary])


func _exchange(i: int) -> void:
	var s := stalls[i]
	var heron: bool = s.id == "mortlake"
	_boast_clip(i, String(boast_now.get("does", "talk_big")))
	var offered := round_now.offer(boast_now)
	var id := await _pick(s, offered)
	if id == "":
		s.price += 4
		round_now.be_polite(boast_now)
		_act_all(i, "headache")
		await _chat("%s_polite" % s.id)
		return
	var says := InsultRound.text_of(id, s)
	var out: Array[Dictionary] = []
	if not heron and (_said_before == 0 or (stage() == 0 and _said_before == 1)):
		out.append_array(_before(s))
	_said_before += 1
	out.append({"speaker": "Pip", "expression": ["worried", "happy", "cheeky"][stage()], "mood": "", "text": says, "choices": []})
	await _show_lines(out)
	var came := round_now.say(boast_now, id)
	if came == "win":
		await _landed(i, id)
		return
	var fill := {"who": s.who}
	if heron:
		_act_all(i, "idle")
		if not round_now.lost():
			await _chat("mortlake_slip")
		return
	_act_all(i, "headache" if came == "one" else "agree")
	match came:
		"taught":
			await _chat("taught", {"who": s.who, "line": InsultRound.text_of(boast_now.win, s)})
		"heard":
			await _chat("miss_heard", fill)
		"spare":
			await _chat("miss_spare", fill)
		"one":
			await _chat("haddows_one")
		"not_said":
			await _chat("miss_not_said", fill)
		_:
			await _chat("miss_not_me", fill)


func _pick(s: Dictionary, offered: Array[String]) -> String:
	if answer.is_valid():
		await get_tree().process_frame
		return answer.call(round_now, boast_now, offered)
	_picker = InsultPicker.new()
	_picker.who = s.name
	_picker.says = boast_now.says if boast_now.says is Array else [boast_now.says]
	_picker.speakers = [s.who, s.get("who2", s.who)]
	_picker.ids = offered
	for id in offered:
		_picker.texts.append(InsultRound.text_of(id, s))
	add_child(_picker)
	return await _picker.picked


## What he says to himself first, by how far he has come.
func _before(s: Dictionary) -> Array[Dictionary]:
	if stage() == 2 and s.id in ["dolores", "perpetua", "griselda"]:
		return lines_of("brilliant_before_madam")
	return lines_of("%s_before" % stage_name(), {}, _said_before)


func _boast_clip(i: int, does: String) -> void:
	var kc: KitCreature = stalls[i].bodies[0]
	_act_all(i, "talk_big" if does == "pop" else does)
	if does == "pop":   # Griselda, up from under the counter
		var up := kc.position.y
		kc.position.y = up - 1.9
		var tw := kc.create_tween()
		tw.tween_interval(0.45)
		tw.tween_property(kc, "position:y", up, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _landed(i: int, id: String) -> void:
	var s := stalls[i]
	var heron: bool = s.id == "mortlake"
	s.price = maxi(1, s.price - 2)
	if heron:
		_murmur_level = 0.0
		_shockwave(pip_at + Vector3(0, 0.1, 0), GOLD, 3.0)
	else:
		_act_all(i, "cheer")
		_popup(LAUGHS[_rng.randi() % LAUGHS.size()], _over(i), GOLD, 1.3)
		_burst(_over(i), GOLD, 18, 3.0)
		_play(preload("res://assets/audio/pokes/ting.ogg"), 0.9 + 0.15 * round_now.points, -6.0)
	if id == "gulls" and not gulled:
		_gull(i)
	await _wait(0.9)
	if heron:
		if round_now.points in [1, 3, 5]:
			if round_now.points == 3:
				_act_all(0, "sit")
			await _chat("mortlake_%d" % round_now.points)
		return
	if stage() == 0 and round_now.points < round_now.need:
		await _show_lines(lines_of("cautious_after", {}, round_now.points - 1))
	elif stage() == 1 and round_now.points == 1:
		await _show_lines(lines_of("warm_after", {}, beaten()))
	elif stage() > 0 and round_now.points == 2 and s.id in ["dolores", "florian"]:
		await _chat("%s_more" % s.id)


func _win(i: int) -> void:
	var s := stalls[i]
	var was := stage_name()
	var first_time: bool = not s.beaten
	s.beaten = true
	_act_all(i, "victory")
	await _chat("%s_win" % s.id)
	if first_time:
		for id in InsultRound.heard_at(s.id):
			if learn(id):
				await _chat("win_gift", {"who": s.who, "line": InsultRound.text_of(id)})
				break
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
	var right := round_now.fit(boast_now)
	if right != "":
		await _chat("lose_tell", {"who": s.who, "line": InsultRound.text_of(right, s)})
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
	await _chat("mortlake_last")
	var last: Array = stalls[i]["last"]
	var k := 0
	if not answer.is_valid():
		_picker = InsultPicker.new()
		_picker.who = stalls[i].name
		_picker.says = ["Not one of them has ever told me I was ugly."]
		_picker.speakers = ["nobody at all"]   # she has said it already
		_picker.nice = ""
		for n in last.size():
			_picker.ids.append(str(n))
			_picker.texts.append(last[n])
		add_child(_picker)
		k = int(await _picker.picked)
	await _show_lines([{"speaker": "Pip", "expression": "cheeky", "mood": "", "text": last[k], "choices": []}] as Array[Dictionary])
	await _wait(2.6)
	await _chat("mortlake_end")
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
		_draw_plate(Rect2(26, 24, 420, 122))
		_draw_left("Firefly's list: %s" % _count(owned.size(), "insult"), Vector2(48, 74), 38)
		_draw_left("Beaten: %d of 7" % stalls.slice(0, -1).filter(func(s: Dictionary) -> bool: return s.beaten).size(), Vector2(48, 124), 38)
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
		_draw_face(Vector2(72 + k * 62, 130), k < round_now.points)
	for k in round_now.strikes:
		var on := k < round_now.misses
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
	met = true
	stalls[0].met = true
	learn("boat")
	for n in stalls.size():
		pip_at.x = stalls[n].x - 1.0
		await get_tree().create_timer(1.6 if n == 0 else 0.5).timeout
		await _snap(dir, "1_walk_%d" % n)
	for id: String in InsultRound.bank().lines:
		learn(id)
	# One boast at each stage, and what comes after it.
	var plan := [[0, 0, "win"], [4, 0, "miss"], [5, 3, "win"], [6, 6, "win"], [7, 7, "win"]]
	for p: Array in plan:
		for k in stalls.size():
			stalls[k].beaten = k < p[1]
			stalls[k].met = true
		pip_at = Vector3(stalls[p[0]].x - 1.0, DECK, 1.6)
		duel(p[0])
		await _until_picker()
		if not is_inside_tree():
			return
		await get_tree().create_timer(1.0).timeout
		await _snap(dir, "2_%s_pick" % stalls[p[0]].id)
		var right := round_now.fit(boast_now)
		var row := _picker.ids.find(right)
		_picker.pick(row if p[2] == "win" else (row + 1) % 4)
		await get_tree().create_timer(1.2).timeout
		await _snap(dir, "3_%s_said" % stalls[p[0]].id)
		get_tree().call_group(&"dialogue_box", "queue_free")   # the round is left hanging: only the pictures are wanted
		round_now = null
		_free()
		await get_tree().create_timer(0.3).timeout
	_gull(6)
	pip_at.x = stalls[6].x
	await get_tree().create_timer(1.15).timeout
	await _snap(dir, "4_gull")
	get_tree().quit()


func _until_picker() -> void:
	while not is_instance_valid(_picker) or not _picker.is_inside_tree() or _picker.is_queued_for_deletion():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		for b in get_tree().get_nodes_in_group(&"dialogue_box"):
			if b is DialogueBox:
				(b as DialogueBox).finished.emit()
				b.queue_free()


func _snap(dir: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, title])
