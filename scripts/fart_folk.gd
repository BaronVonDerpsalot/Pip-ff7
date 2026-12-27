class_name FartFolk
extends Node
## What people make of Pip's farts, besides being sick (THE-333; docs/recipes/hello.md, "Farts"). NpcReact owns one, and tells it who is near.
##
## On the floor: a loud hello knocks them flat (`fall`), and there they lie for a few seconds. The user, 25 Dec: "Christine finds
## it funny to fart on them while they're down". Each one keeps them there longer, and the third (NEVER_AFTER) is the end of
## standing: they are never getting up again, and they don't. That is saved, and by the time he is back somebody has put a sign up.
## A shopkeeper, or anyone with a story, says it too and then has to.
##
## On their feet: mostly sick, but one in a crowd may judge it, send one back, hold their breath, keel over, lose their temper or blame
## whoever is next to them. A Mega flattens everybody. If he holds one in beside them they see it coming, and they remember it after.
## Words: lines/fart_folk.txt.

const FILE := "res://lines/fart_folk.txt"
const NEVER := "never_up"      ## flag: who never gets up again, "square#slot" joined with |
const NEVER_MOST := 12         ## more than this and the first of them gives in, so the town doesn't run out
const NEVER_AFTER := 3         ## farts on one who is down
const LIE_S := 3.4             ## seconds on the floor, long enough to get there and squat
const LIE_MORE := 4.2          ## and after each fart
const SULK_S := 11.0           ## for those who can't stay
const DOWN_MOST := 3           ## how many on the floor speak up at one fart
const GRUDGE_S := 50.0
const SIGN_FROM := 24.0        ## metres: nobody sees the sign go up
const DREAD_AT := 0.5          ## seconds he has held it when they notice
const DREAD_LONG := 5.0
const MEGA := 2.0              ## from this size nobody is left standing
const LABEL_UP := 1.4         ## a floored one's words are this far over the ground
const PURPLE := Color(0.5, 0.12, 0.55)

static var _never_text := ""
static var _never := {}
static var _words := {}
static var _said := {}          # line -> times said

var force := ""                 ## tests and probes: everyone who speaks takes it this way
var _react: NpcReact
var _host: Node3D
var _clock := 0.0
var _look_in := 0.0
var _dreaded := 0               # 0 not yet, 1 they have seen his face, 2 and it has gone on too long
var _last_take := ""


func setup(react: NpcReact, host: Node3D) -> void:
	name = "FartFolk"
	_react = react
	_host = host


# --- Who is down --------------------------------------------------------------------------------------------------------

static func never_list() -> PackedStringArray:
	return String(GameState.get_flag(NEVER, "")).split("|", false)


static func key(n: Dictionary) -> String:
	return "%s#%d" % [String(n.get("sq", "")).replace("|", "/"), int(n.get("slot", -1))]


## Whether this is somebody who is never getting up again (NpcRoutines gives them nothing to do).
static func stays_down(n: Dictionary) -> bool:
	var now := String(GameState.get_flag(NEVER, ""))
	if now != _never_text:
		_never_text = now
		_never.clear()
		for k in never_list():
			_never[k] = true
	return not _never.is_empty() and _can_stay(n) and _never.has(key(n))


static func is_down(n: Dictionary) -> bool:
	return n.has("floor") or n.has("stays")


## Passers-by only: a stall needs its keeper, and a story its people.
static func _can_stay(n: Dictionary) -> bool:
	return String(n.get("sq", "")) != "" and int(n.get("slot", -1)) >= 0 and n.get("node") != null and not n.has("stall") \
			and String(n.get("story", "")) == ""


# --- Words --------------------------------------------------------------------------------------------------------------

static func lines(when: String) -> Array:
	if _words.is_empty():
		var at := ""
		for l in FileAccess.get_file_as_string(FILE).split("\n"):
			l = l.strip_edges()
			if l.begins_with("== "):
				at = l.substr(3)
				_words[at] = []
			elif l != "" and not l.begins_with("#"):
				(_words[at] as Array).append(l)
	return _words.get(when, [])


## One of them, the least said first.
func word(when: String) -> String:
	var from := lines(when)
	if from.is_empty():
		return ""
	var least: int = from.map(func(l: String) -> int: return int(_said.get(l, 0))).min()
	var fresh := from.filter(func(l: String) -> bool: return int(_said.get(l, 0)) == least)
	var line := String(fresh[_react.rng.randi() % fresh.size()])
	_said[line] = least + 1
	return line


## Says one aloud. How long it is up for, in seconds.
func _say(body: Node3D, when: String, on_floor := false, size := 1.0, most := 3.4) -> float:
	var line := word(when)
	var secs := clampf(0.9 + line.length() * 0.045, 1.4, most)
	_react._label(body, line, secs, size, LABEL_UP if on_floor else 0.0)
	if not line.begins_with("("):
		_react._babble.say(_react._voice(body), line)
	return secs


# --- On the floor -------------------------------------------------------------------------------------------------------

## Over they go, and up again after a while. True when they are up and ready to go on with whatever it was (nobody farted on them).
func fall(n: Dictionary, body: Node3D, turn: int, words := "down") -> bool:
	var f := {"due": 0, "hits": 0, "until": INF, "next": 0.0, "never": false}
	n["floor"] = f
	var takes := _react._clip(body, NpcReact.FALL)
	if takes <= 0.0:   # no bones to fall with: tipped over whole
		takes = 0.35
		_react.lean(body, -1.45, takes)
	await _react._wait(takes)
	if not _react._still(n, body, turn):
		return false
	f["y"] = body.position.y
	_shadow(body, true)
	f["until"] = _clock + LIE_S
	if int(f["due"]) == 0 and words != "":
		_say(body, words, true)
	while int(f["due"]) > 0 or _clock < float(f["until"]):
		if int(f["due"]) > 0 and _clock >= float(f["next"]):
			f["due"] = int(f["due"]) - 1
			f["hits"] = int(f["hits"]) + 1
			f["next"] = _clock + 0.8
			_in_the_face(body, float(f["y"]))
			if int(f["hits"]) == NEVER_AFTER:
				_say(body, "never", true, 1.15)
				if _can_stay(n):
					n.erase("floor")
					_stay(n, body, float(f["y"]))
					return false
				f["never"] = true
				f["until"] = _clock + SULK_S
			else:
				_say(body, "never_farted" if f["never"] else "lying_%d" % int(f["hits"]), true)
				f["until"] = maxf(float(f["until"]), _clock + LIE_MORE)
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		if not _react._still(n, body, turn):
			return false
	await _rise(body)
	n.erase("floor")
	if not _react._still(n, body, turn):
		return false
	if int(f["hits"]) == 0:
		return true
	_hold_it_against(n)
	n["hello"] = 1
	var secs := _say(body, "sulk_over" if f["never"] else "up_after")
	await _react._wait(secs)
	_react._done(n, body, turn)
	return false


func _rise(body: Node3D) -> void:
	if not is_instance_valid(body):
		return
	_shadow(body, false)
	var up := _react._clip(body, NpcReact.FALL, true)
	if up <= 0.0:
		await _react.lean(body, 0.0, 0.4)
	else:
		await _react._wait(up * 0.95)


## Where the middle of them is: they fall well clear of where their feet were.
static func _middle(body: Node3D) -> Vector3:
	var skel := SharedClips._skeleton(body)
	var hips := skel.find_bone("Hips") if skel != null else -1
	if hips < 0:
		return body.global_position + body.global_basis.y.normalized() * NpcReact._tall(body) * 0.4
	return (skel.global_transform * skel.get_bone_global_pose(hips)).origin


## The round shadow at their feet goes under them where they lie, and back when they get up.
func _shadow(body: Node3D, down: bool) -> void:
	var blob: Variant = body.get_meta(&"blob") if body.has_meta(&"blob") else null
	if not is_instance_valid(blob):
		return
	var to := _middle(body) if down else body.global_position
	(blob as Node3D).global_position = Vector3(to.x, (blob as Node3D).global_position.y, to.z)


## Pip has farted, and these were lying near enough: [metres, entry, body], nearest first.
func lying_near(down: Array) -> void:
	for i in down.size():
		var n: Dictionary = down[i][1]
		var after := 0.25 + float(down[i][0]) * 0.08 + 0.35 * i
		if n.has("floor"):
			get_tree().create_timer(after).timeout.connect(func() -> void:
				if n.has("floor"):
					n["floor"]["due"] = int(n["floor"]["due"]) + 1)
		else:
			_never_minds(n, down[i][2], after, i < DOWN_MOST)


func _never_minds(n: Dictionary, body: Node3D, after: float, speaks: bool) -> void:
	await _react._wait(after)
	if not n.has("stays") or not is_instance_valid(body) or not body.is_visible_in_tree():
		return
	_in_the_face(body, float(n["stays"]["y"]))
	n["stays"]["idle_at"] = _clock + _react.rng.randf_range(9.0, 16.0)
	if speaks:
		_say(body, "never_farted", true)


## A jolt all over, and up it comes like a fountain.
func _in_the_face(body: Node3D, y: float) -> void:
	_react.sick += 1
	NpcSick.start(body, NpcReact._tall(body), false, true)
	var yaw := body.rotation.y
	var tw := body.create_tween()
	for hop: float in [0.2, 0.09]:
		tw.tween_property(body, "position:y", y + hop, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(body, "rotation:y", yaw + hop * _react.rng.randf_range(-0.9, 0.9), 0.09)
		tw.tween_property(body, "position:y", y, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body, "rotation:y", yaw, 0.1)


## Talk, to somebody on the floor. True: that was the hello.
func greeted(n: Dictionary) -> bool:
	var body := NpcReact.body_of(n)
	if body == null or _clock < float(n.get("floor_said", 0.0)):
		return false
	var secs := _react._say_hello(n, 1)
	n["floor_said"] = _clock + secs + 1.8
	if n.has("floor"):
		n["floor"]["until"] = maxf(float(n["floor"]["until"]), _clock + secs + 2.0)
	_react.hellos += 1
	_hello_back(n, body, clampf(secs, 0.5, 2.0))
	return true


func _hello_back(n: Dictionary, body: Node3D, after: float) -> void:
	await _react._wait(after)
	if is_down(n) and is_instance_valid(body) and body.is_visible_in_tree():
		_say(body, "never_hello" if n.has("stays") else "hello_floor", true)


# --- Never getting up again ---------------------------------------------------------------------------------------------

func _stay(n: Dictionary, body: Node3D, y: float) -> void:
	var list := never_list()
	if not list.has(key(n)):
		list.append(key(n))
	while list.size() > NEVER_MOST:
		_give_in(list[0])
		list.remove_at(0)
	GameState.set_flag(NEVER, "|".join(list))
	n["at_it"] = "stays"
	n["stays"] = {"y": y, "idle_at": _clock + 9.0}
	_retire(n)
	var told := mini(list.size(), 3)
	await _react._wait(3.2)
	if is_inside_tree() and is_instance_valid(body) and _host.has_method("free_to_chat") and _host.call("free_to_chat"):
		var firefly: Variant = _host.get("_firefly")
		if firefly != null:
			firefly.chat.call_chat("never_up_%d" % told)


func _retire(n: Dictionary) -> void:
	var routines: Variant = _host.get("_routines")
	if routines is NpcRoutines:
		(routines as NpcRoutines).retire(n)


## Too many of them down: this one has been there longest, and thinks better of it.
func _give_in(who: String) -> void:
	for n: Dictionary in _host.get("_active_npcs"):
		if not n.has("stays") or key(n) != who:
			continue
		var body := NpcReact.body_of(n)
		if n["stays"].has("sign") and is_instance_valid(n["stays"]["sign"]):
			(n["stays"]["sign"] as Node3D).queue_free()
		n.erase("stays")
		var turn := _react._begin(n, "up")
		if body == null:
			_react._done(n, n.get("node"), turn)
			return
		await _rise(body)
		if _react._still(n, body, turn):
			await _react._wait(_say(body, "sulk_over"))
		_react._done(n, body, turn)
		return


## Down on the ground there and then, with nobody looking: their square has only just been built, or a dance made them forget.
func _lay(n: Dictionary) -> void:
	var body := n["node"] as Node3D
	_retire(n)
	if not n.has("stays"):
		_react._begin(n, "stays")
		n["stays"] = {"y": body.position.y, "idle_at": _clock + _react.rng.randf_range(3.0, 9.0)}
	if _react._clip(body, NpcReact.FALL) > 0.0:
		var anim := NpcReact._anim(body)
		anim.seek(anim.current_animation_length, true)
	else:
		body.rotation.x = -1.45
	_shadow(body, true)


## Somebody has put a board up beside them.
func _put_sign(n: Dictionary) -> void:
	var body := n["node"] as Node3D
	var boards := lines("sign")
	var board := Node3D.new()
	board.name = "NeverSign"
	body.get_parent().add_child(board)
	n["stays"]["sign"] = board
	# facing the way he'll come, behind them and a little to one side, so it can be read over them
	var pip: Node3D = _host.get("_pip")
	var mid := _middle(body)
	var way := (pip.global_position - mid) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	board.global_position = Vector3(mid.x, body.global_position.y, mid.z) - way * 0.7 + way.cross(Vector3.UP) * 0.5
	board.rotation = Vector3(0.0, atan2(way.x, way.z), 0.05)
	_plank(board, Vector3(0.07, 0.75, 0.05), Vector3(0, 0.37, 0), Color("6b4a30"))
	_plank(board, Vector3(1.0, 0.46, 0.05), Vector3(0, 0.82, 0.03), Color("a97c50"))
	for face: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = String(boards[absi(hash(key(n) + "sign")) % boards.size()])
		l.font = preload("res://assets/fonts/patrickhand/PatrickHand-Regular.ttf")
		l.font_size = 84 if l.text.length() < 13 else (66 if l.text.length() < 24 else 52)
		l.pixel_size = 0.0026
		l.width = 350.0
		l.line_spacing = -18.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color("2e1c10")
		l.outline_size = 0
		l.double_sided = false
		l.position = Vector3(0, 0.82, 0.03 + 0.03 * face)
		l.rotation.y = 0.0 if face > 0.0 else PI
		board.add_child(l)


func _plank(to: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	m.material_override = mat
	m.position = at
	to.add_child(m)


func _process(delta: float) -> void:
	_clock += delta
	_dread()
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.4
	var pip: Node3D = _host.get("_pip")
	if pip == null:
		return
	var at := Vector2(pip.global_position.x, pip.global_position.z)
	for n: Dictionary in _host.get("_active_npcs"):
		if n.has("fled") or not stays_down(n) or not is_instance_valid(n["node"]):
			continue
		var body := n["node"] as Node3D
		var far := at.distance_to(Vector2(n["pos"].x, n["pos"].z))
		if not n.has("stays"):
			if n.has("reacting"):
				continue
			_lay(n)
			_put_sign(n)   # he has been away, or their square wouldn't be new
		var anim := NpcReact._anim(body)
		if anim != null and not anim.has_meta("dancing") and anim.assigned_animation != SharedClips.LIB + "/" + NpcReact.FALL \
				and SharedClips.ensure(body, anim, NpcReact.FALL) != "":
			_lay(n)
		var stays: Dictionary = n["stays"]
		if far > SIGN_FROM and not stays.has("sign"):
			_put_sign(n)
		if far < 5.0 and _clock > float(stays["idle_at"]):
			stays["idle_at"] = _clock + _react.rng.randf_range(10.0, 20.0)
			if not _host.has_method("free_to_chat") or _host.call("free_to_chat") and not _host.call("road_chatting"):
				_say(body, "never_idle", true)


# --- They see it coming -------------------------------------------------------------------------------------------------

func _dread() -> void:
	var town: Variant = _host.get("_town_fart")
	if town == null:
		return
	var held := (town as TownFart).held if (town as TownFart).charging else 0.0
	if held < DREAD_AT:
		_dreaded = 0
	elif _dreaded == 0 or (_dreaded == 1 and held > DREAD_LONG):
		_dreaded += 1
		_brace(_dreaded == 2)


## The nearest one says so, and the two beside them turn to look.
func _brace(long: bool) -> void:
	var pip: Node3D = _host.get("_pip")
	var near: Array = []
	for n: Dictionary in _host.get("_active_npcs"):
		var body := NpcReact.body_of(n)
		if body == null or not (n.get("party", []) as Array).is_empty() or n.has("swirl_node") \
				or (n.has("reacting") and not is_down(n) and n.get("at_it", "") != "dread"):
			continue
		var d := pip.global_position.distance_to(body.global_position)
		if d < NpcReact.SICK_RANGE:
			near.append([d, n, body])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(near.size(), 3):
		var n: Dictionary = near[i][1]
		if i == 0:
			_say(near[i][2], "dread_long" if long else ("dread_floor" if is_down(n) else "dread"), is_down(n))
		if not is_down(n) and not n.has("reacting"):
			_watch_him(n, near[i][2])


func _watch_him(n: Dictionary, body: Node3D) -> void:
	var turn := _react._begin(n, "dread")
	_react._face_pip(body)
	_react._startle(body)
	var town := _host.get("_town_fart") as TownFart
	while town.charging:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not _react._still(n, body, turn):
			return
	await _react._wait(1.4)   # by now it has got to them, or it never will
	_react._done(n, body, turn)


# --- On their feet ------------------------------------------------------------------------------------------------------

## One of those near enough takes it, `after` seconds from now. `no` is which fart this is: a group shares one turn at it.
func takes_it(n: Dictionary, body: Node3D, no: int, speaks: bool, after: float, size: float) -> void:
	if n.get("fart_no", 0) == no and (n.get("party", []) as Array).is_empty():
		return   # somebody beside them is already blaming them for it
	var was := String(n.get("at_it", ""))
	var turn: int = n["turn"] if n.get("fart_no", 0) == no else _react._begin(n, "sick")
	n["fart_no"] = no
	_hold_it_against(n)
	var how := _way(n, body, size) if speaks else "sick"
	if was == "sick" and _alone(n):
		how = "second"
	elif size >= MEGA and _alone(n) and not n.has("stall"):
		how = "blown"
	var other := _beside(n, body) if how == "blame" else {}
	var other_turn := 0
	if not other.is_empty():
		other_turn = _react._begin(other, "sick")
		other["fart_no"] = no
	await _react._wait(after)
	if not _react._still(n, body, turn):
		if not other.is_empty():
			_react._done(other, NpcReact.body_of(other), other_turn)
		return
	match how:
		"second", "keel", "blown":
			await _over(n, body, turn, how, speaks)
		"judge":
			await _judge(n, body, turn, size)
		"back":
			await _one_back(n, body, turn)
		"breath":
			await _hold_breath(n, body, turn)
		"fury":
			_say(body, "fury", false, 1.15)
			await _react._wait(clampf(_react._clip(body, "tantrum"), 1.6, 3.6))
			_react._done(n, body, turn)
		"blame":
			await _blame(n, body, turn, other, other_turn)
		_:
			var words := ""
			if speaks:
				words = word("shop") if n.has("stall") and _react.rng.randf() < 0.7 else word("sick")
			await _react.be_sick(n, body, turn, words, speaks)


## A named person who hasn't given their own line yet: they are sick and say it, whoever else is nearer, so nobody misses what
## Bulratha makes of it.
func own_line_unsaid(n: Dictionary) -> bool:
	var own := lines("after_" + String(n.get("story", "")))
	return not own.is_empty() and not _said.has(own[0])


## They have finished being sick, and this is what they made of it. How long it is up for, in seconds.
func breath_back(n: Dictionary, body: Node3D) -> float:
	return _say(body, after_words(n, body), false, 1.0, 4.4)


## Which list that comes from: a named person has their own line, children and geese only sound like themselves, and a frog or a
## squirrel is one about half the time.
func after_words(n: Dictionary, body: Node3D) -> String:
	var own := "after_" + String(n.get("story", ""))
	if not lines(own).is_empty():
		return own
	var kind := NpcReact._kind(body)
	if n.get("folk", "") == "child" or kind.begins_with("goose"):
		return "after_goose" if kind.begins_with("goose") else "after_child"
	for k: String in ["frog", "squirrel"]:
		if (n.get("folk", "") == k or kind.begins_with(k)) and _react.rng.randf() < 0.5:
			return "after_" + k
	return "after"


func _alone(n: Dictionary) -> bool:
	return (n.get("party", []) as Array).is_empty() and not n.has("swirl_node")


## How this one takes it. Mostly sick: the others are only funny now and then, and never the same one twice running.
func _way(n: Dictionary, body: Node3D, size: float) -> String:
	if force != "":
		return force
	if own_line_unsaid(n):
		return "sick"
	if not _alone(n) or _react.rng.randf() < 0.45:
		return "sick"
	var ways: Array[String] = ["judge", "back", "breath"]
	if n.has("stall"):
		ways = ["judge"]
	elif size < MEGA:
		ways.append("keel")
	if _react._is_biped(body):
		ways.append("fury")
	if not n.has("stall") and not _beside(n, body).is_empty():
		ways.append("blame")
	ways.erase(_last_take)
	if ways.is_empty():
		return "sick"
	_last_take = ways[_react.rng.randi() % ways.size()]
	return _last_take


func _over(n: Dictionary, body: Node3D, turn: int, how: String, speaks: bool) -> void:
	_react._face_pip(body)
	if speaks or how != "blown":
		_say(body, how, false, 1.2 if how == "blown" else 1.0)
	if how != "blown":
		await _react._wait(0.5)
	n["at_it"] = "fall"
	if _react._still(n, body, turn) and await fall(n, body, turn, "down" if speaks else ""):
		_react._done(n, body, turn)


func _judge(n: Dictionary, body: Node3D, turn: int, size: float) -> void:
	_react._face_pip(body)
	_react._clip(body, "scratch")
	await _react._wait(_say(body, "judge_sniff") + 0.2)
	if not _react._still(n, body, turn):
		return
	var secs := _say(body, "judge_big" if size > 1.0 else "judge")
	_react._clip(body, "cheer" if size > 1.0 else "agree")
	await _react._wait(secs)
	_react._done(n, body, turn)


## Turns their back on him, takes aim, and sends one back.
func _one_back(n: Dictionary, body: Node3D, turn: int) -> void:
	var goose := NpcReact._kind(body).begins_with("goose")
	_react._face_pip(body)
	await _react._wait(_say(body, "back_warn") * 0.8)
	if not _react._still(n, body, turn):
		return
	var yaw := body.rotation.y
	body.create_tween().tween_property(body, "rotation:y", yaw + PI, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _react._wait(0.45)
	if not _react._still(n, body, turn):
		return
	_react.lean(body, 0.38, 0.3)
	await _react._wait(0.55)
	if not _react._still(n, body, turn):
		return
	var tall := NpcReact._tall(body)
	var behind := body.global_position - body.global_basis.z.normalized() * 0.3 + Vector3.UP * tall * 0.4
	_parp(behind, _react.rng.randf_range(0.6, 0.85) if not goose else 1.5)
	puff(body.get_parent(), behind, 2.6)
	var y := body.position.y
	var hop := body.create_tween()
	hop.tween_property(body, "position:y", y + 0.18, 0.08).set_ease(Tween.EASE_OUT)
	hop.tween_property(body, "position:y", y, 0.12).set_ease(Tween.EASE_IN)
	await _react._wait(0.5)
	if not _react._still(n, body, turn):
		_react.lean(body, 0.0, 0.2)
		return
	_react.lean(body, 0.0, 0.25)
	body.create_tween().tween_property(body, "rotation:y", yaw, 0.3)
	var secs := _say(body, "back_goose" if goose else "back")
	_react._clip(body, "victory")
	await _react._wait(secs)
	_react._done(n, body, turn)


func _parp(at: Vector3, pitch: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = PipSounds.fart_stream()
	p.pitch_scale = pitch
	p.unit_size = 6.0
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## Fuller and fuller, and purple, until it all has to come out and the next breath go in.
func _hold_breath(n: Dictionary, body: Node3D, turn: int) -> void:
	var was := body.scale
	var paint := ShaderMaterial.new()
	paint.shader = NpcSick.GREEN
	paint.set_shader_parameter("colour", PURPLE)
	paint.set_shader_parameter("tall", NpcReact._tall(body))
	paint.set_shader_parameter("feet_y", body.global_position.y)
	var painted: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mi.material_overlay == null:
			mi.material_overlay = paint
			painted.append(mi)
	_react._face_pip(body)
	_say(body, "breath")
	var swell := body.create_tween()
	swell.tween_property(body, "scale", was * Vector3(1.16, 1.03, 1.16), 3.0)
	swell.parallel().tween_method(func(k: float) -> void: paint.set_shader_parameter("amount", k), 0.0, 1.0, 3.0)
	await _react._wait(1.8)
	if _react._still(n, body, turn):
		_say(body, "breath_still")
		await _react._wait(1.5)
	swell.kill()
	if is_instance_valid(body):
		for mi in painted:
			if is_instance_valid(mi) and mi.material_overlay == paint:
				mi.material_overlay = null
		body.create_tween().tween_property(body, "scale", was, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _react._still(n, body, turn):
		_say(body, "breath_out", false, 1.1)
		await _react._wait(0.9)
		if _react._still(n, body, turn):
			await _react.be_sick(n, body, turn, "")


## Somebody free, right next to them, or {}.
func _beside(n: Dictionary, body: Node3D) -> Dictionary:
	for o: Dictionary in _host.get("_active_npcs"):
		if is_same(o, n) or o.has("reacting") or o.has("stall") or String(o.get("story", "")) != "" or not _alone(o):
			continue
		var them := NpcReact.body_of(o)
		if them != null and them.global_position.distance_to(body.global_position) < 3.2:
			return o
	return {}


func _blame(n: Dictionary, body: Node3D, turn: int, other: Dictionary, other_turn: int) -> void:
	var them := NpcReact.body_of(other) if not other.is_empty() else null
	if them == null:
		await _react.be_sick(n, body, turn, word("sick"), true)
		return
	_look_at(body, them)
	_look_at(them, body)
	_react._clip(body, "argue")
	await _react._wait(_say(body, "blame") + 0.1)
	if _react._still(n, body, turn) and _react._still(other, them, other_turn):
		_react._clip(them, "argue")
		await _react._wait(_say(them, "blame_deny") + 0.1)
		if _react._still(n, body, turn) and _react._still(other, them, other_turn):
			_react._face_pip(body)
			_react._face_pip(them)
			await _react._wait(_say(body, "blame_end"))
	_react._done(n, body, turn)
	_react._done(other, them, other_turn)


func _look_at(body: Node3D, at: Node3D) -> void:
	var to := at.global_position - body.global_position
	var yaw := body.rotation.y + angle_difference(body.rotation.y, atan2(to.x, to.z))
	body.create_tween().tween_property(body, "rotation:y", yaw, 0.2)


# --- Later --------------------------------------------------------------------------------------------------------------

func _hold_it_against(n: Dictionary) -> void:
	n["farted_on"] = int(n.get("farted_on", 0)) + 1
	n["grudge"] = ["", _clock + GRUDGE_S]


## What somebody he has farted on says when he comes back, in place of their own words. "" once it has blown over.
func grudge(n: Dictionary) -> String:
	if not n.has("grudge"):
		return ""
	if _clock > float(n["grudge"][1]):
		n.erase("grudge")
		return ""
	if n["grudge"][0] == "":
		n["grudge"][0] = word("grudge_3" if int(n["farted_on"]) >= 3 else "grudge")
	return n["grudge"][0]


## A little green puff from somebody who isn't Pip (Goslings too). `size` 1 is a gosling's.
static func puff(to: Node, at: Vector3, size := 1.0) -> void:
	var m := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.2
	m.mesh = ball
	var gas := StandardMaterial3D.new()
	gas.albedo_color = Color(0.72, 0.86, 0.42, 0.75)
	gas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = gas
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * size
	var tween := m.create_tween().set_parallel()
	tween.tween_property(m, "scale", Vector3.ONE * 2.6 * size, 0.9)
	tween.tween_property(m, "position:y", m.position.y + 0.35 * size, 0.9)
	tween.tween_property(gas, "albedo_color:a", 0.0, 0.9)
	tween.chain().tween_callback(m.queue_free)
