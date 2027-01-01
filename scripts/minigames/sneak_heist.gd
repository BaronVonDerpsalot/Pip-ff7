class_name SneakHeist
extends SneakHouse
## The third grey test of the Cypress Banks sneak (THE-415, docs/plans/cypress-heist.md): the laundry, the kitchen, the long gallery and
## the study, with bigger rooms and a camera that goes along with him (SneakHeistRooms has the layouts). SneakHouse's rules, and:
##   - In a maid's cap nobody looks twice from further off than CLOSE. A fart blows it off. The butler knows his own staff.
##   - With the tea tray close up is fine too, but whoever he passes wants a cup. Kept waiting, they look properly.
##   - The butler goes to each kind of noise once (`wise`). The nervous one faints at a fart, but screams first.
##   - The newt can't see him. It goes after smells: a fart, and Pip himself for a while after one (`stink`). Soapy water washes it off.
##   - A fart into a pipe is only heard and smelt where the pipe comes out, in this room or another (`_piped`).
##   - A portrait is joined to another behind the wall; Croaksworth, met in a cap, wants to dance (SneakWaltz), and the letters are on his desk.
##   - Caught, he is locked in the wash house, and comes out at the start of the room he was caught in, in his cap if he had it.
##   godot --headless --path . res://tests/run_tests.tscn -- only=heist
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://scenes/grey/cypress_heist.tscn -- --shot=<dir>

const CLOSE := 2.4                 ## metres at which a cap doesn't fool anybody
const ASK := 2.2                   ## metres at which somebody asks for their tea
const PATIENCE := 6.0              ## seconds they wait for it
const TA_SECONDS := 4.0       ## how long whoever has just had a cup is too busy with it to look at him
const CUPS := 3
const WON_HOLD := 1.0   # seconds the ending card stays before Talk starts again
const OUT := 12.0                  ## seconds the nervous one lies there
const SCREAM := 9.0
const SQUEAK := 7.0
const HONK := 14.0
const STINKS := 9.0                ## seconds he smells for after a fart
const SMELL_LASTS := 9.0
const NOSE := 7.5                  ## metres the newt smells
const NEWT_PACE := 3.6
const PIPE_WAITS := 40.0           ## seconds they go on standing about at the other end of a pipe
const KIND_NAMES := {"fart": "farts", "pebble": "pebbles", "whistle": "whistling", "squeak": "squeaks", "pipe": "the pipes", "scream": "screams"}
const CLEAN := Color(0.94, 0.94, 1.0)
const BRASS := Color(0.8, 0.58, 0.25)
const SMELL := Color(0.68, 0.8, 0.35)
const ASK_WORDS := ["Ooh, tea. Here, please.", "Is that for me?", "Two sugars, love.", "At LAST."]
const TA_WORDS := ["Ta.", "Lovely. Bit ribbity.", "You're new. Good tea."]
const CROSS_WORDS := ["Hang on. You're not Mabel.", "Mabel's TALLER."]
const NOT_TWICE := ["Not twice, sir.", "We've had that one, sir.", "Really, sir. Again?"]
const SCREAM_WORDS := ["AAAAAH! ...oh.", "EEEEEK!", "It's in my MOUTH!"]

var capped := false
var _had_cap := false              ## when he was last caught
var cups := 0                      ## on the tray he has, 0: no tray
var stink := 0.0                   ## seconds he'll still smell
var wise := {}                     ## kinds of noise the butler won't go to again
var newts: Array[Dictionary] = []
var crumbs: Array[Dictionary] = [] ## smells left about: {at, t (seconds left)}
var dance: SneakWaltz
var taught := false                ## he has had the dancing lesson
var _close := 0.0                  ## how far the camera has gone in on the dance
var _close_view := {}
var letters := false
var _cap: Node3D                   ## on his head
var _tray: Node3D                  ## in his hands
var _cap_lies: Node3D              ## where a fart blew it to
var _piped := {}                   ## place: {at, until}: what came out of a pipe there
var _boards: Array[Dictionary] = []
var _cam_x := 0.0
var _slipping := false
var _slip: Tween
var _won_at := 0.0
var _gossip_i := 0
var _gossip_t := 3.0
var _tea := false                  ## the autopilot is doing the rounds with the tray


func _flag() -> String:
	return "cypress_heist_done"


func _title() -> String:
	return "The heist"


func _levels() -> Array[Dictionary]:
	return SneakHeistRooms.PLACES


func _view() -> Dictionary:
	if in_cell:
		return super()
	var v: Dictionary = _spec.get("view", SneakHeistRooms.PLACES[0].view)
	var along := Vector3(_cam_x, 0, 0)
	var wide := {"position": v.from + along, "look_at": v.at + along, "fov": v.fov, "glide": 1.2}
	if _close > 0.0:
		var k := smoothstep(0.0, 1.0, _close)
		for what: String in ["position", "look_at", "fov"]:
			wide[what] = lerp(wide[what], _close_view[what], k)
	return wide


func _card(move: String) -> String:
	return ("Spawnbury's letters are on Croaksworth's desk, and he's in there practising his dancing.\nMove with %s. %s: hide, put on, pick up, hand over.\n"
			+ "In a maid's cap nobody looks twice, unless you're right beside them. Farting blows it off.\n"
			+ "Running is heard: %s to creep. If they half see you, they come looking.\nFart beside a brass pipe and it comes out somewhere else.\n"
			+ "%s: fart. %s: whistle. Hold %s: throw a pebble. The butler falls for each one once.\n%s: start%s") \
			% [move, _button(&"talk"), _how_to_creep(), _button(&"fart"), _button(WHISTLE), _button(PEBBLE), _button(&"talk"), _leave_words()]


# --- The set ------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	_region = Rect2i(-48, -20, 97, 41)
	bot_way = "maid"
	super()
	_cap = _on_head(_make_cap())
	_tray = _make_tray()
	pip.add_child(_tray)
	_tray.scale = Vector3.ONE / PIP_SCALE
	_tray.position = Vector3(0, 0.62, 0.52) / PIP_SCALE


func _make_cap() -> Node3D:
	var cap := Node3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.34
	_part(cap, puff, Vector3(0, 0.1, 0), _glow(CLEAN))
	_part(cap, _ring_mesh(0.27, 0.09), Vector3.ZERO, _glow(CLEAN.darkened(0.14)))
	return cap


## Hangs `what` (in metres, its underside on his crown) on his head bone, as PipHat does.
func _on_head(what: Node3D) -> Node3D:
	var skeleton := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bone := BoneAttachment3D.new()
	bone.bone_name = "head"
	var to_model := Transform3D.IDENTITY
	var up: Node = skeleton
	while up != pip and up is Node3D:
		to_model = (up as Node3D).transform * to_model
		up = up.get_parent()
	what.transform = (to_model * skeleton.get_bone_global_rest(skeleton.find_bone("head"))).affine_inverse() \
			* Transform3D(Basis.from_scale(Vector3.ONE / PIP_SCALE), Vector3(0, PipHat.BRIM_Y, 0))
	bone.add_child(what)
	skeleton.add_child(bone)
	return what


func _make_tray() -> Node3D:
	var tray := Node3D.new()
	_box(tray, Vector3(0.62, 0.04, 0.4), Vector3.ZERO, _glow(Color(0.75, 0.77, 0.85)))
	for k in CUPS:
		var cup := CylinderMesh.new()
		cup.top_radius = 0.075
		cup.bottom_radius = 0.05
		cup.height = 0.12
		_part(tray, cup, Vector3((k - 1) * 0.19, 0.08, 0), _glow(CLEAN)).name = "Cup%d" % k
	return tray


func _open_spec(spec: Dictionary) -> void:
	for n in newts:
		(n.body as Node).queue_free()
	newts.clear()
	_popups.clear()   # what somebody said in the last room
	crumbs.clear()
	_boards.clear()
	_cap_lies = null
	_stop_slip()
	closet = -1
	_gossip_i = 0
	_gossip_t = 3.0
	super(spec)
	for n: Dictionary in _spec.get("newts", []):
		_add_newt(n)
	_cam_x = _cam_to()
	if not in_cell and _piped.has(level):
		_gather(_piped[level])


func _build_place() -> void:
	super()
	if in_cell:
		return
	for p: Array in _spec.pegs:
		_box(_set, Vector3(0.12, 1.1, 0.12), Vector3(p[0], 0.55, p[1]), _lit(Color(0.45, 0.33, 0.25)))
		var cap := _make_cap()
		_set.add_child(cap)
		cap.position = Vector3(p[0], 1.1, p[1])
	if _spec.has("tray"):
		_box(_set, Vector3(1.8, 0.9, 0.8), Vector3(_spec.tray[0], 0.45, _spec.tray[1]), _lit(Color(0.45, 0.33, 0.25)))
		_solids.append(Rect2(float(_spec.tray[0]) - 0.9, float(_spec.tray[1]) - 0.4, 1.8, 0.8))
		var tray := _make_tray()
		_set.add_child(tray)
		tray.position = Vector3(_spec.tray[0], 0.95, _spec.tray[1])
	for t: Array in _spec.tubs:
		var tub := CylinderMesh.new()
		tub.top_radius = 0.6
		tub.bottom_radius = 0.45
		tub.height = 0.6
		_part(_set, tub, Vector3(t[0], 0.3, t[1]), _lit(Color(0.55, 0.42, 0.33)))
		var suds := SphereMesh.new()
		suds.radius = 0.5
		suds.height = 0.4
		_part(_set, suds, Vector3(t[0], 0.6, t[1]), _glow(CLEAN))
		_solids.append(Rect2(float(t[0]) - 0.45, float(t[1]) - 0.45, 0.9, 0.9))
	for p: Dictionary in _spec.pipes:
		_build_pipe(p.at)
		if p.to == level:
			_build_pipe(p.out)
	for n in _levels().size():
		for p: Dictionary in _levels()[n].pipes:
			if p.to == level and n != level:
				_build_pipe(p.out)
	for b: Array in _spec.get("boards", []):
		var on := Node3D.new()
		_set.add_child(on)
		on.position = Vector3(b[0], 0.0, b[1])
		var planks := maxi(1, roundi(float(b[3]) / 0.5))
		for k in planks:
			_box(on, Vector3(b[2], 0.05, float(b[3]) / planks - 0.07), Vector3(0, 0.03, (k + 0.5) * float(b[3]) / planks - float(b[3]) * 0.5), _lit(Color(0.68, 0.47, 0.32)))
		_boards.append({"rect": Rect2(float(b[0]) - float(b[2]) * 0.5, float(b[1]) - float(b[3]) * 0.5, b[2], b[3]), "node": on, "on": false})
	if level == SneakHeistRooms.STUDY:
		_build_study()


func _build_pipe(at: Array) -> void:
	var horn := CylinderMesh.new()
	horn.top_radius = 0.42
	horn.bottom_radius = 0.13
	horn.height = 0.6
	var stem := CylinderMesh.new()
	stem.top_radius = 0.13
	stem.bottom_radius = 0.13
	stem.height = 0.7
	_part(_set, stem, Vector3(at[0], 0.35, at[1]), _lit(BRASS))
	_part(_set, horn, Vector3(at[0], 0.95, at[1]), _glow(BRASS))
	_part(_set, _ring_mesh(0.42, 0.08), Vector3(at[0], 1.25, at[1]), _glow(GOLD))


func _build_study() -> void:
	for t in SneakHeistRooms.FURNITURE + [SneakHeistRooms.DESK]:
		var at := SneakWaltz.tile_at(t)
		var desk: bool = t == SneakHeistRooms.DESK
		_solids.append(Rect2(at.x - 0.55, at.z - 0.55, 1.1, 1.1))
		_box(_set, Vector3(1.2, 1.0 if desk else 0.7, 1.2), at + Vector3(0, 0.5 if desk else 0.35, 0), _lit(Color(0.5, 0.32, 0.22) if desk else Color(0.5, 0.45, 0.42)))
		if desk:
			_box(_set, Vector3(0.5, 0.16, 0.34), at + Vector3(0, 1.09, 0), _glow(Color(1.0, 0.75, 0.82))).name = "Letters"


func _build_closet(c: Array) -> void:
	var x: float = c[0]
	var z: float = c[1]
	match String(c[3]):
		"portrait":   # flat on the wall, and big enough to climb into
			_box(_set, Vector3(1.7, 2.3, 0.12), Vector3(x, 1.35, z - 0.12), _lit(BRASS))
			_box(_set, Vector3(1.4, 2.0, 0.06), Vector3(x, 1.35, z - 0.05), _lit(Color(0.3, 0.42, 0.36)))
			var face := SphereMesh.new()
			face.radius = 0.4
			face.height = 0.7
			_part(_set, face, Vector3(x, 1.6, z - 0.06), _lit(Color(0.45, 0.62, 0.35)))
			for side: float in [-0.16, 0.16]:
				_box(_set, Vector3(0.13, 0.16, 0.04), Vector3(x + side, 1.72, z + 0.34), _glow(DARK)).name = "Eye%d%s" % [_spec.closets.find(c), "a" if side < 0.0 else "b"]
		"armour":
			var steel := _lit(Color(0.62, 0.66, 0.74))
			_box(_set, Vector3(0.9, 0.2, 0.7), Vector3(x, 0.1, z), _lit(HOUSE))
			_box(_set, Vector3(0.62, 1.1, 0.42), Vector3(x, 0.95, z), steel)
			var helm := SphereMesh.new()
			helm.radius = 0.3
			helm.height = 0.62
			_part(_set, helm, Vector3(x, 1.8, z), steel)
			_box(_set, Vector3(0.4, 0.07, 0.05), Vector3(x, 1.83, z + 0.28), _glow(DARK))
			_solids.append(Rect2(x - 0.45, z - 0.35, 0.9, 0.7))
		_:
			super(c)


## The newt's and everybody's way round the squeaky boards.
func _make_grid() -> void:
	super()
	for b: Array in _spec.get("boards", []):
		for x in range(_region.position.x, _region.end.x):
			for z in range(_region.position.y, _region.end.y):
				if absf(x * 0.5 - b[0]) < b[2] * 0.5 + 0.3 and absf(z * 0.5 - b[1]) < b[3] * 0.5 + 0.3:
					_grid.set_point_weight_scale(Vector2i(x, z), 30.0)


# --- Getting about, and what Talk does ----------------------------------------------------------------------------------------

func beside() -> Dictionary:
	if in_cell or dance != null:
		return {}
	if closet < 0:
		if cups > 0:
			for g in guards:
				if g.state == "ask" and (g.at as Vector3).distance_to(pip_at) < ASK + 0.8:
					return {"what": "tea", "who": g, "say": "hand it over"}
		if stink > 0.0:
			for t: Array in _spec.tubs:
				if _near(t, 1.5):
					return {"what": "wash", "say": "wash"}
		if not capped:
			for p: Array in _spec.pegs:
				if _near(p, 1.1):
					return {"what": "cap", "say": "put on the cap"}
			if _cap_lies != null and _near([_cap_lies.position.x, _cap_lies.position.z], 1.2):
				return {"what": "cap", "say": "put it back on"}
		if _spec.has("tray") and _near(_spec.tray, 1.6) and cups < CUPS:
			return {"what": "tray", "say": "take the tray" if capped else "a tray (a maid could carry it)"}
	var it := super()
	if it.get("what", "") == "closet":
		it.say = {"portrait": "climb in behind it", "armour": "get in the armour"}.get(_spec.closets[it.i][3], "hide in the cupboard")
	elif it.get("what", "") == "out" and int(_spec.closets[closet][4]) >= 0:
		it.say = "step out   (left or right: along behind the wall)"
	return it


func _use() -> void:
	if _aiming or _charging or _slipping:
		return
	if dance != null:
		dance.grab()
		return
	var it := beside()
	match String(it.get("what", "")):
		"tea":
			cups -= 1
			it.who.state = "beat"
			it.who.served = true
			it.who.ta = _time + TA_SECONDS
			_popup(TA_WORDS[_rng.randi() % TA_WORDS.size()], it.who.at + Vector3(0, 2.2, 0), CLEAN, 1.6)
			_play(preload("res://assets/audio/pokes/ting.ogg"), 1.3, -8.0)
			if cups == 0:
				_popup("tray's empty", over_pip(1.9), HID, 1.4)
		"wash":
			stink = 0.0
			crumbs.clear()
			_burst(over_pip(0.8), CLEAN, 30, 3.0)
			_play(preload("res://assets/audio/rooms/bubbles.ogg"), 1.1, -4.0, 0.0, 1.2)
		"cap":
			capped = true
			if _cap_lies != null:
				_cap_lies.queue_free()
				_cap_lies = null
			_popup("Maid.", over_pip(1.9), CLEAN)
			_play(preload("res://assets/audio/pokes/rustle.ogg"), 1.3, -6.0)
		"tray":
			if not capped:
				_popup("Not looking like that.", over_pip(1.8), HID, 1.4)
				return
			cups = CUPS
			_play(preload("res://assets/audio/pokes/ting.ogg"), 1.0, -8.0)
		"closet":
			if cups > 0:
				_popup("not with a tray", over_pip(1.8), HID, 1.2)
				return
			super()
		_:
			super()


func _talk() -> void:
	if _state == "won" and _clock - _won_at < WON_HOLD:
		return   # a second press at the desk mustn't skip the ending
	if _state in ["won", "idle"]:
		wise.clear()
		_piped.clear()
		capped = false
		letters = false
		cups = 0
		stink = 0.0
	super()


## Also "dance": in the study with a cap on, about to be asked. Past the laundry, he has the cap he would have by then.
func _begin(at: String) -> void:
	if at == "dance":
		open_level(SneakHeistRooms.STUDY)
		taught = false
		capped = true
		pip_at = Vector3(-0.2, 0, 1.6)
		return
	await super(at)
	capped = at != "" and level > 0 and not in_cell


## In a portrait, a push along the wall goes to the one it is joined to.
func slip(way: float) -> bool:
	if closet < 0 or _slipping or int(_spec.closets[closet][4]) < 0:
		return false
	var other: int = _spec.closets[closet][4]
	var to := Vector3(_spec.closets[other][0], 0, float(_spec.closets[other][1]) + 0.8)
	if signf(to.x - pip_at.x) != signf(way):
		return false
	_slipping = true
	_play(preload("res://assets/audio/pokes/rustle.ogg"), 0.8, -8.0)
	_slip = _set.create_tween()
	var tw := _slip
	tw.tween_property(self, "pip_at", to, absf(to.x - pip_at.x) / 7.0)
	tw.tween_callback(func() -> void:
		closet = other
		_slipping = false)
	return true


## Caught or moved on mid-slide, he must not end up in the other portrait afterwards.
func _stop_slip() -> void:
	if _slip != null:
		_slip.kill()
		_slip = null
	_slipping = false


func _go(to: int, land: Array, by_lid: bool) -> void:
	cups = 0   # the tray stays in the kitchen
	super(to, land, by_lid)


func _put_away() -> void:
	capped = false
	cups = 0
	stink = 0.0


func _cell_spec() -> Dictionary:
	return SneakLevels.CELL


## His cap was on the line with the rest of the washing.
func _up() -> void:
	var out := in_cell
	await super()
	if out and _state != "leaving" and _had_cap:
		capped = true


func _caught() -> void:
	if dance != null:
		dance.stop()
		dance = null
		_music.rest(false)
	_stop_slip()
	_had_cap = capped or (in_cell and _had_cap)
	super()
	_put_away()


func _can_move() -> bool:
	return super() and not _slipping


func _press_event(event: InputEvent) -> void:
	if dance != null:
		return
	if cups > 0 and (event.is_action_pressed(PEBBLE) or event.is_action_pressed(WHISTLE)):
		_popup("both hands full", over_pip(1.8), HID)
		return
	super(event)


# --- Noises and smells --------------------------------------------------------------------------------------------------------

func _pipe_here() -> Dictionary:
	for p: Dictionary in _spec.get("pipes", []):
		if _near(p.at, 1.4):
			return p
	return {}


func _fart_heard(how: FartMoves.Level) -> void:
	var pipe := _pipe_here()
	if not pipe.is_empty():
		_down_the_pipe(pipe, how)
		return
	if not in_cell:
		stink = STINKS
		crumbs.append({"at": pip_at, "t": SMELL_LASTS})
		if capped and not boxed:
			_blow_cap_off()
	super(how)


func _down_the_pipe(pipe: Dictionary, how: FartMoves.Level) -> void:
	var out := Vector3(pipe.out[0], 0, pipe.out[1])
	_popup("...into the pipe", Vector3(pipe.at[0], 1.9, pipe.at[1]), BRASS.lightened(0.3), 1.4)
	if pipe.to != level:
		_piped[pipe.to] = {"at": out, "until": _time + PIPE_WAITS, "reach": HEAR[how] + 3.0}
		_popup("(%s: \"WHAT is that SMELL?\")" % String(_levels()[pipe.to].name).capitalize(), over_pip(2.6), SMELL, 2.6)
		return
	_play(preload("res://assets/audio/pokes/deflate.ogg"), 0.7, -4.0)
	_puff(out + Vector3(0, 1.2, 0), Vector3.UP, 0.5)
	_shockwave(out + Vector3(0, 0.12, 0), SMELL, HEAR[how], 0.5)
	_popup("PARP", out + Vector3(0, 1.9, 0), SMELL, 1.4)
	crumbs.append({"at": out, "t": SMELL_LASTS})
	_heard(noise(out, HEAR[how], lights, guards, "pipe"))


## Everybody who'd have heard it is still stood round the pipe when he comes in.
func _gather(what: Dictionary) -> void:
	_piped.erase(level)
	if _time > what.until:
		return
	var k := 0
	for g in guards:
		if g.who == "master" or (g.at as Vector3).distance_to(what.at) > what.reach or (g.who == "butler" and wise.has("pipe")):
			continue
		if g.who == "butler":
			wise["pipe"] = true
		k += 1
		var at: Vector3 = what.at + Vector3(sin(k * 2.1), 0, cos(k * 2.1)) * 1.3
		if can_stand(at.x, at.z):
			g.at = at
			g.yaw = atan2(what.at.x - at.x, what.at.z - at.z)
		g.state = "look"
		g.t = -5.0
		g.to = what.at
		g.what = "pipe"
	crumbs.append({"at": what.at, "t": SMELL_LASTS})


func _blow_cap_off() -> void:
	capped = false
	var to := pip_at
	for turn in 8:   # somewhere he can get to
		var a := _rng.randf() * TAU
		if can_stand(pip_at.x + sin(a) * 1.8, pip_at.z + cos(a) * 1.8):
			to = pip_at + Vector3(sin(a), 0, cos(a)) * 1.8
			break
	var cap := _make_cap()
	_set.add_child(cap)
	_cap_lies = cap
	var from := pip_at + Vector3(0, 1.1, 0)
	cap.position = from
	var tw := cap.create_tween()
	tw.tween_method(func(k: float) -> void: cap.position = from.lerp(to + Vector3(0, 0.1, 0), k) + Vector3(0, sin(PI * k) * 1.8, 0), 0.0, 1.0, 0.7)
	_popup("There goes the cap.", over_pip(2.4), CLEAN, 1.8)


## The butler won't go to the same sort of noise twice, and the nervous one goes down at a smell, screaming.
func noise(at: Vector3, reach: float, of_lights: Array[Dictionary], of_guards: Array[Dictionary], what := "fart") -> int:
	var who: Array[Dictionary] = []
	var screams: Array[Dictionary] = []
	for g in of_guards:
		var near := (g.at as Vector3).distance_to(at) <= reach
		if g.state == "out" or g.who == "master":
			continue
		if near and g.who == "butler" and KIND_NAMES.has(what):
			if wise.has(what):
				_popup(NOT_TWICE[_rng.randi() % NOT_TWICE.size()], g.at + Vector3(0, 2.5, 0), WATCH.lightened(0.5), 1.8)
				continue
			wise[what] = true
		if near and g.who == "nervous" and what in ["fart", "pipe"]:
			screams.append(g)
			continue
		who.append(g)
	var heard := super(at, reach, of_lights, who, what)
	for g in screams:
		g.state = "out"
		g.t = 0.0
		_popup(SCREAM_WORDS[_rng.randi() % SCREAM_WORDS.size()], g.at + Vector3(0, 2.0, 0), WATCH.lightened(0.5), 1.8)
		_shockwave(g.at + Vector3(0, 0.12, 0), WATCH, SCREAM, 0.5)
		_voice.say("frog", "Aaaaaaah")
		heard += 1 + noise(g.at, SCREAM, [], who.filter(func(o: Dictionary) -> bool: return o.state == "beat"), "scream")
	return heard


func _tick_guard(g: Dictionary, delta: float) -> void:
	if g.state == "out":
		g.t += delta
		if g.t >= OUT:
			g.state = "beat"
			g.wait = 1.0
			g.way = PackedVector2Array()
		return
	super(g, delta)


## Asking for tea, one at a time, and being cross about it.
func _tick_tea(delta: float) -> void:
	for g in guards:
		if g.state == "ask":
			g.ask -= delta
			_turn(g, pip_at, delta)
			if cups <= 0 or (g.at as Vector3).distance_to(pip_at) > 7.0:
				g.state = "beat"
			elif g.ask <= 0.0:
				g.state = "beat"
				g.cross = true
				_popup(CROSS_WORDS[_rng.randi() % CROSS_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.8)
			continue
		if cups > 0 and g.state == "beat" and g.who not in ["butler", "master"] and not g.get("served", false) and not g.get("cross", false) \
				and (g.at as Vector3).distance_to(pip_at) < ASK:
			g.state = "ask"
			g.ask = PATIENCE
			_popup(ASK_WORDS[_rng.randi() % ASK_WORDS.size()], g.at + Vector3(0, 2.2, 0), CLEAN, 2.2)


# --- The newt -----------------------------------------------------------------------------------------------------------------

func _add_newt(n: Dictionary) -> void:
	var at := _on_walk(n.path[0])
	var body := _creature("newt", "", 0.8, at, 0.0, func(f: KitCreature) -> void:
		f.action = "walk"
		f.walking = true)
	newts.append({"path": n.path, "i": 0, "step": 1, "wait": 0.0, "hold": 1.0, "speed": NEWT_PACE * 0.5, "at": at, "yaw": 0.0, "state": "roam", "t": 9.0,
			"think": 0.0, "way": PackedVector2Array(), "body": body, "clip": ""})


func _tick_newt(n: Dictionary, delta: float) -> void:
	n.t += delta
	n.think -= delta
	var to := _smells_best(n.at)
	if to == Vector3.INF:
		if n.state == "track":
			n.state = "roam"
			n.way = PackedVector2Array()
		n.speed = NEWT_PACE * 0.5
		var next := _on_walk(n.path[n.i])
		if Vector2(n.at.x - next.x, n.at.z - next.z).length() < 0.4:
			n.wait -= delta
			if n.wait <= 0.0:
				_next_point(n)
				n.way = PackedVector2Array()
			return
		if (n.way as PackedVector2Array).is_empty():
			n.way = route(n.at, next)
		_walk(n, delta)
		return
	if n.state != "track":
		n.state = "track"
		_popup("sniff?", n.at + Vector3(0, 1.3, 0), SMELL, 1.2)
	n.speed = NEWT_PACE
	if n.think <= 0.0:
		n.think = 0.3
		n.way = route(n.at, to)
	var gap := (n.at as Vector3).distance_to(pip_at)
	if stink > 0.0 and gap < 1.5:
		_turn(n, pip_at, delta)
		if n.t > 4.0:
			n.t = 0.0
			_popup("HONK!", n.at + Vector3(0, 1.5, 0), GOLD, 1.4)
			_play(preload("res://assets/audio/pokes/boing.ogg"), 0.5, 0.0)
			_shockwave(n.at + Vector3(0, 0.12, 0), GOLD, HONK, 0.5)
			_heard(noise(pip_at, HONK, lights, guards, "newt"))
	elif gap > 1.1:
		_walk(n, delta)


## The freshest smell in reach, him first if he reeks; INF when there's nothing.
func _smells_best(from: Vector3) -> Vector3:
	if stink > 0.0 and from.distance_to(pip_at) < NOSE:
		return pip_at
	var best := Vector3.INF
	var fresh := 0.0
	for c in crumbs:
		if c.t > fresh and from.distance_to(c.at) < NOSE and from.distance_to(c.at) > 0.5:
			fresh = c.t
			best = c.at
	return best


# --- Being seen, or not -------------------------------------------------------------------------------------------------------

func _fooled(g: Dictionary, at: Vector3) -> bool:
	if not capped or g.who == "butler" or g.get("cross", false):
		return false
	if float(g.get("ta", 0.0)) > _time:   # busy with the cup he has just handed them, the last one too
		return true
	return g.who == "master" or cups > 0 or (g.at as Vector3).distance_to(at) > CLOSE


func sight_of(at: Vector3, of_lights: Array[Dictionary], of_guards: Array[Dictionary]) -> float:
	return super(at, of_lights, of_guards.filter(func(g: Dictionary) -> bool: return g.state != "out" and not _fooled(g, at)))


func _step(delta: float) -> void:
	delta = minf(delta, 0.1)
	_cam_x = lerpf(_cam_x, _cam_to(), 1.0 - exp(-4.0 * delta))
	if dance != null:
		_close_view = dance.view()
	_close = move_toward(_close, 1.0 if dance != null else 0.0, delta / 0.9) if level == SneakHeistRooms.STUDY and not in_cell else 0.0
	if dance != null:
		_dark = move_toward(_dark, 0.0, delta * 2.5)
		_time += delta
		_here += delta
		_fart_time += delta
		dance.step(delta)
		_show(delta)
		return
	super(delta)
	if _state != "playing" or _busy or in_cell:
		return
	_tick_tea(delta)
	stink = maxf(0.0, stink - delta)
	if stink > 0.0 and (crumbs.is_empty() or (crumbs[-1].at as Vector3).distance_to(pip_at) > 1.0):
		crumbs.append({"at": pip_at, "t": stink})
	for c in crumbs:
		c.t -= delta
	crumbs = crumbs.filter(func(c: Dictionary) -> bool: return c.t > 0.0)
	for n in newts:
		_tick_newt(n, delta)
	if closet >= 0 and not _slipping:
		var push := Input.get_axis("move_left", "move_right")
		if absf(push) > 0.5:
			slip(push)
		for g in guards:   # it's sat there honking at the cupboard door
			if g.state == "look" and g.t > 0.8 and g.what == "newt" and (g.at as Vector3).distance_to(pip_at) < 2.6:
				_found(g, CLOSET_WORDS)
				return
	_gossip(delta)
	if level == SneakHeistRooms.STUDY and capped and not letters and (guards[0].at as Vector3).distance_to(pip_at) < 3.0:
		_ask_to_dance()


func _cam_to() -> float:
	var reach: float = _spec.get("view", {}).get("follow", 0.0)
	return clampf(pip_at.x, -reach, reach)


func _touch_things() -> void:
	super()
	if closet >= 0:
		return
	for b in _boards:
		var on: bool = (b.rect as Rect2).has_point(Vector2(pip_at.x, pip_at.z))
		if on and not b.on:
			_play(preload("res://assets/audio/rooms/creak.ogg"), 1.5, -2.0)
			_popup("CREEEAK", over_pip(1.7), GOLD)
			_shockwave(pip_at + Vector3(0, 0.12, 0), GOLD, SQUEAK, 0.4)
			_heard(noise(pip_at, SQUEAK, lights, guards, "squeak"))
		b.on = on


func _gossip(delta: float) -> void:
	var lines: Array = _spec.get("gossip", [])
	_gossip_t -= delta
	if _gossip_t > 0.0 or _gossip_i >= lines.size() or seen > 0.0:
		return
	var near := guards.filter(func(g: Dictionary) -> bool: return g.state == "beat" and g.who != "butler" and (g.at as Vector3).distance_to(pip_at) < 10.0)
	if near.is_empty():
		return
	var g: Dictionary = near[_gossip_i % near.size()]
	_popup(lines[_gossip_i], g.at + Vector3(0, 2.3, 0), Color(0.85, 0.9, 1.0), 3.2)
	_voice.say("frog", lines[_gossip_i])
	_gossip_i += 1
	_gossip_t = 3.6


# --- The dance ----------------------------------------------------------------------------------------------------------------

func _ask_to_dance() -> void:
	seen = 0.0
	_charging = false
	_aiming = false
	_gauge.preview_cost = 0.0
	_here = 0.0
	guards[0].taken = true
	_music.rest(true)
	dance = SneakWaltz.new(self, taught)


## SneakWaltz: he has lifted them off the desk.
func got_letters() -> void:
	letters = true
	_popups.clear()
	dance.stop()
	dance = null
	_music.rest(false)
	_music.sting("ghost")
	var lies := _set.get_node_or_null(^"Letters") as Node3D
	if lies != null:
		lies.visible = false
	_state = "won"
	_won_at = _clock
	GameState.set_flag(_done_flag)
	_burst(over_pip(1.0), Color(1.0, 0.75, 0.82), 40, 6.0)
	_say("The letters!")


func _words() -> String:
	if dance != null:
		return dance.words()
	if _state == "won":
		return "Every letter Spawnbury ever sent him, worn soft from rereading. Pip puts them back.\n%d:%02d, caught %s, half seen %s, %d of %d shiny things.\n%s: again%s" \
				% [int(_time) / 60, int(_time) % 60, "once" if carried_down == 1 else _count(carried_down, "time"), _times_seen(), loot_got.size(), _all_loot(), _button(&"talk"), _leave_words()]
	return super()


# --- What is seen -------------------------------------------------------------------------------------------------------------

func _clip_for(g: Dictionary, moved: bool) -> String:
	if g.state == "out":
		return "faint"
	if g.who == "master" and _state != "won":
		return "dance_swing"
	return super(g, moved)


func _show(delta: float) -> void:
	super(delta)
	if _cap == null:
		return
	_cap.visible = capped
	_tray.visible = cups > 0
	for k in CUPS:
		(_tray.get_node("Cup%d" % k) as Node3D).visible = k < cups
	for n in newts:
		var body: KitCreature = n.body
		var moved := body.position.distance_to(n.at) > 0.002
		body.position = n.at
		body.rotation = Vector3(0.25 if n.state == "track" else 0.0, n.yaw, 0)
		var clip := "walk" if moved else "idle"
		if clip != n.clip:
			n.clip = clip
			body.play_clip(clip)
	for i in (_spec.get("closets", []) as Array).size():
		for side: String in ["a", "b"]:
			var eye := _set.get_node_or_null("Eye%d%s" % [i, side]) as MeshInstance3D
			if eye != null:
				(eye.material_override as StandardMaterial3D).albedo_color = Color.WHITE if i == closet and not _slipping else DARK
	if stink > 0.0 and int(_clock * 5.0) != int((_clock - delta) * 5.0) and closet < 0:
		_puff(pip_at + Vector3(0, 0.5, 0), Vector3.UP, 0.05)


func _draw_hud() -> void:
	super()
	if not wise.is_empty() and dance == null and guards.any(func(g: Dictionary) -> bool: return g.who == "butler"):
		_draw_plate(Rect2(24.0, 168.0, 640.0, 54.0))
		_hud.draw_string(_font, Vector2(48.0, 206.0), "Butler's wise to: %s" % ", ".join(wise.keys().map(func(k: String) -> String: return KIND_NAMES[k])),
				HORIZONTAL_ALIGNMENT_LEFT, 600, 30, WATCH.lightened(0.5))
	if dance != null:
		dance.draw(_hud)
	elif _state == "playing" and not _busy and _charging and not _pipe_here().is_empty():
		_draw_words("into the pipe", on_screen(over_pip(2.5)), 34, GOLD)


# --- The autopilot ------------------------------------------------------------------------------------------------------------

func _bot(delta: float) -> Vector2:
	if _slipping:
		return Vector2.ZERO
	if _tea and beside().get("what", "") == "tea":
		_use()
	if _bot_path.is_empty() and _bot_wait <= delta and _bot_i < _stops().size():
		var stop: Array = _stops()[_bot_i]
		if stop[0] is String and stop[0] == "slip":
			slip(1.0)
			_bot_i += 1
			return Vector2.ZERO
		if stop[0] is String and stop[0] == "tea":
			_tea = true
			_bot_path = route(pip_at, Vector3(stop[1], 0, stop[2]))
			_bot_i += 1
			return Vector2.ZERO
	return super(delta)


# --- Pictures -----------------------------------------------------------------------------------------------------------------

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.0).timeout
	await _snap(dir, "card")
	_talk()
	for n in _levels().size():
		open_level(n)
		_safe = 9.0
		await get_tree().create_timer(0.7).timeout
		await _snap(dir, "place_%d" % n)
	open_level(SneakHeistRooms.KITCHEN)
	capped = true
	cups = 3
	pip_at = Vector3(-6.0, 0, 3.6)
	pip_yaw = 0.5
	guards[0].at = Vector3(-4.6, 0, 2.6)
	await get_tree().create_timer(0.6).timeout
	await _snap(dir, "tea")
	cups = 0
	capped = false
	open_level(SneakHeistRooms.GALLERY)
	_safe = 20.0
	pip_at = Vector3(-8.0, 0, 3.0)
	_cam_x = -8.0
	wise = {"fart": true, "pebble": true}
	newts[0].at = Vector3(-5.6, 0, 3.0)
	stink = 9.0
	await get_tree().create_timer(0.6).timeout
	await _snap(dir, "newt")
	stink = 0.0
	crumbs.clear()
	pip_at = Vector3(4.6, 0, -4.0)
	_use()
	_cam_x = 4.6
	await get_tree().create_timer(0.3).timeout
	await _snap(dir, "portrait")
	open_level(SneakHeistRooms.STUDY)
	capped = true
	pip_at = Vector3(-0.2, 0, 1.6)
	autopilot = true
	await get_tree().create_timer(6.3).timeout
	await _snap(dir, "lesson")
	while dance != null and (dance.learning() or dance.asked() <= dance._from_bar):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await get_tree().create_timer(0.5).timeout
	await _snap(dir, "dance")
	while dance != null and not dance.by_desk():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await get_tree().create_timer(0.3).timeout
	await _snap(dir, "desk")
	while _state != "won" and _clock < 90.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await get_tree().create_timer(0.3).timeout
	await _snap(dir, "won")
	get_tree().quit()
