class_name RopeWalk
extends Node3D
## Hold the other end (THE-224): the rope seller in the Market Square keeps one end of a rope and Pip walks the other to the
## foot of the big steps. The rope is always in the picture, from the stall to his paw, and it sags towards the ground when he
## stops, runs, turns back or walks through a puddle. All the way down and it jumps out of his hands: it slithers home, and he
## can run after it. At the steps it comes tight, the seller counts forty-one Pips, and winds him all the way back in.
## The words are in lines/lantern_market.txt (`lm_rope_*`), who says what in lines/story_3d.txt (rope_seller, rope_stake), and
## where the stall, the puddles and the stake stand in tools/district3d/lantern_market_hand.json. Recipe: docs/recipes/rope-walk.md.

enum State { OFF, LOOSE, HELD, TAUT, REEL }

const ASKED := "rope_asked"
const HOLDING := "rope_in_hand"     ## the map points at the stake while this is set, at the stall while it isn't
const MEASURED := "rope_measured"
const TOLD := "rope_told"
const SELLER := "rope_seller"
const STAKE := "rope_stake"
const QUEST := "hold_the_other_end"
const PIPS := 41                    ## the market counts everything to forty-one

# --- How it feels: all per second, out of 1 (the rope is on the ground) ---
const STOPPED := 0.40
const RUNNING := 0.75
const PUDDLED := 0.62
const BACKWARDS := 0.35
const FART := 0.22                  ## all at once, and he has to stand still for it too
const TIGHTENS := 0.55
const STOP_GRACE := 0.3             ## seconds he may stand before it starts to sag
const EASY := 0.5                   ## of all of those, in easy mode
const OFFER_AFTER := 3              ## drops before easy mode and the skip are offered

const GRAB := 1.3                   ## metres from the loose end
const GRAB_STALL := 2.4             ## and from the stall, when it is back there
const PING := 9.0                   ## metres a second as it jumps out of his hands
const PING_S := 0.45
const SLITHER := 2.3
const SLITHER_MORE := 0.35          ## faster by this every second, up to SLITHER_MAX: quicker than his walk, slower than his run
const SLITHER_MAX := 4.6
const GOAL := 2.2                   ## metres from the stake
const TAUT_S := 1.5
const REEL_MAX := 15.0
const SPARE := 3.0                  ## metres of rope past the forty-one

const SEGMENTS := 72
const THICK := 0.05
const PAVED := 0.12                 ## the tops of the paving stones stand this far above the ground Pip walks on
const STALL_H := 0.95
const HAND_H := 0.42
const CLEAR := 0.75                 ## only what is at least this wide bends the rope: people and posts don't
const BERTH := 0.12                 ## and it keeps this far off them, so Pip clears them on the way back too
const ROPE := Color("d9c08c")
const RIBBON := Color("d2453a")

const COUNTS := {10: "Ten!", 20: "Twenty! Still a rope!", 30: "Thirty! That's a record!", 40: "Forty! Steady!"}
const DROPPED: Array[String] = ["You let GO!", "That's my rope, coming home!", "It's off! After it!"]
const FELT := "...I felt that. Through the rope."
const TIGHT := "FORTY-ONE! Hang on!"

var state := State.OFF
var dip := 0.0
var drops := 0
var why := ""                       ## what is making it sag: "stop", "run", "puddle", "back" or ""
var _host: Node3D
var _bends: Array[Vector2] = []     # the rope's corners, the stall first; Pip (or its loose end) comes after the last
var _end := Vector2.ZERO
var _length := 0.0
var _count := 0
var _solid: Array[Dictionary] = []
var _was := Vector2.ZERO
var _still := 0.0
var _t := 0.0
var _farts := 0
var _pulse := -1.0                  # metres a fart has travelled down the rope from his hand
var _offer := false
var _wound := 0.0
var _hand := -1
var _skeleton: Skeleton3D
var _mesh: MultiMeshInstance3D
var _ribbons: MultiMeshInstance3D
var _label: Label3D
var _label_left := 0.0
var _label_rides := false
var _panel: RopePanel
var _points := PackedVector3Array()


static func attach(host: Node3D) -> RopeWalk:
	var r := RopeWalk.new()
	r.name = "RopeWalk"
	r._host = host
	host.add_child(r)
	return r


## How long a Pip is, by the seller's reckoning: from the stall to the stake is forty-one of them, whatever the streets do.
var pip_length := 1.06


func _ready() -> void:
	_mesh = _many(_segment(), _host.call("_mat", 0, ROPE) as Material, SEGMENTS)
	_ribbons = _many(_ribbon(), _host.call("_mat", 0, RIBBON) as Material, PIPS)
	_label = Label3D.new()
	_label.add_to_group(&"speech")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.pixel_size = 0.0042
	_label.outline_size = 18
	_label.modulate = Color("fff1d0")
	_label.outline_modulate = Color("2b2033")
	_label.visible = false
	add_child(_label)
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_panel = RopePanel.new()
	_panel.position = Vector2(20, 80)
	_panel.visible = false
	layer.add_child(_panel)
	_show(false)
	GameState.set_flag(HOLDING, false)


# --- What the district asks ---------------------------------------------------------------------------------------

## The rope has Pip: he is being wound in, or stands holding on.
func holds_pip() -> bool:
	return state == State.TAUT or state == State.REEL


## Pip has the rope, or is after it.
func busy() -> bool:
	return state != State.OFF and not (state == State.LOOSE and _length <= 0.0)


func speaking() -> bool:
	return _label_left > 0.0


# --- The walk -----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var pip := _host.get("_pip") as Node3D
	var story := _host.get("_story") as Story3D
	if pip == null or story == null:
		return
	_say_tick(delta)
	var here := Vector2(pip.position.x, pip.position.z)
	var seller: Dictionary = _host.call("npc_entry", SELLER)
	var wanted := bool(GameState.get_flag(ASKED, false)) and not bool(GameState.get_flag(MEASURED, false))
	if seller.is_empty() or not (wanted or holds_pip()):
		if state != State.OFF:
			_put_away()
		return
	_t += delta
	match state:
		State.OFF:
			_lay_out(seller)
		State.LOOSE:
			if not story.busy:
				_loose(delta, here)
		State.HELD:
			if story.busy:
				_was = here
			elif _host.get("place_game") != null or bool(_host.get("_interior_open")):
				_send_home()
			else:
				_held(delta, here, pip)
		State.TAUT:
			_wound += delta
			if _wound >= TAUT_S:
				_start_reel()
		State.REEL:
			_reel(delta, pip, story)
	_farts = int(_host.get("farts_let"))


## The rope's end waits at the stall. Whoever has just been talking to the seller has it in his hands at once.
func _lay_out(seller: Dictionary) -> void:
	var stand: Vector3 = seller["stand"]
	var at := Vector2(stand.x, stand.z)
	_bends = [at]
	_end = at
	_length = 0.0
	dip = 0.0
	_solid.clear()
	for b: Dictionary in _host.get("_active_blockers"):
		var c: Vector2 = b["c"]
		var wide := float(b["r"]) if b.has("r") else maxf(float(b["hx"]), float(b["hz"]))
		if wide >= CLEAR and c.distance_to(at) < 70.0 and c.distance_to(at) > wide + BERTH:
			_solid.append(b)
	var stake: Dictionary = _host.call("npc_entry", STAKE)
	if not stake.is_empty():
		pip_length = _way_to(Vector2(stake["pos"].x, stake["pos"].z)) / (PIPS + 0.2)
	state = State.LOOSE


## The shortest a rope can lie from the stall to `to`: straight, or round one corner at the mouth of the street.
func _way_to(to: Vector2) -> float:
	var from := _bends[0]
	if _clear(from, to):
		return from.distance_to(to)
	var best := INF
	for x in range(-6, 21, 2):
		for z in range(-40, -3, 2):
			var by := Vector2(x, z)
			var far := from.distance_to(by) + by.distance_to(to)
			if far < best and _clear(from, by) and _clear(by, to):
				best = far
	return best if best < INF else from.distance_to(to) * 1.05


func _loose(delta: float, here: Vector2) -> void:
	_still += delta
	why = "home" if _length <= 0.0 else "loose"
	if _length > 0.0:
		var pace := PING if _still < PING_S else minf(SLITHER + SLITHER_MORE * (_still - PING_S), SLITHER_MAX)
		_shorten(pace * delta)
	dip = move_toward(dip, 1.0, delta * 6.0)
	var near := here.distance_to(_end)
	if near < (GRAB if _length > 0.0 else GRAB_STALL) and _still > (PING_S if _length > 0.0 else 0.0):
		_take(here)
		return
	_draw(_end)
	_tell(near < 30.0)


func _take(here: Vector2) -> void:
	state = State.HELD
	GameState.set_flag(HOLDING)
	if QuestNudge.chosen() == "":   # the corner of the screen says where the rope goes, not where the story does; it goes back by itself when he is done
		QuestNudge.choose(QUEST)
	dip = 0.3 if _length > 0.0 else 0.0
	_still = 0.0
	_was = here
	_count = 0
	_farts = int(_host.get("farts_let"))
	Feel.rumble(&"tick")


func _held(delta: float, here: Vector2, pip: Node3D) -> void:
	_wrap(here)
	var before := _length
	_length = _along(here)
	var most := (PIPS * pip_length) + SPARE
	if _length > most and _length > before:   # that's all the rope there is
		pip.position.x = _was.x
		pip.position.z = _was.y
		here = _was
		_length = _along(here)
	var moved := here.distance_to(_was) / maxf(delta, 0.0001)
	_still = _still + delta if moved < 0.4 else 0.0
	var rate := -TIGHTENS
	why = ""
	if in_puddle(here):
		rate = PUDDLED
		why = "puddle"
	elif moved > 5.0:
		rate = RUNNING
		why = "run"
	elif _still > STOP_GRACE:
		rate = STOPPED
		why = "stop"
	elif _length < before - 0.6 * delta:
		rate = BACKWARDS
		why = "back"
	elif _still > 0.0:
		rate = 0.0
	if rate > 0.0 and MinigameAssist.easy():
		rate *= EASY
	dip = clampf(dip + rate * delta, 0.0, 1.0)
	if int(_host.get("farts_let")) != _farts:
		_pulse = 0.0
		dip = minf(dip + FART * (EASY if MinigameAssist.easy() else 1.0), 0.97)
	if _pulse >= 0.0:
		_pulse += 26.0 * delta
		if _pulse > _length:
			_pulse = -1.0
			_shout(FELT, true)
	_was = here
	_end = here
	_draw(here)
	_tally()
	_tell(true)
	if dip >= 1.0:
		_drop()
		return
	var stake: Dictionary = _host.call("npc_entry", STAKE)
	if not stake.is_empty() and here.distance_to(Vector2(stake["pos"].x, stake["pos"].z)) < GOAL:
		_arrive(pip)


## Counts the Pips as they pay out, with a tick in the pad for each.
func _tally() -> void:
	var n := clampi(int(_length / pip_length), 0, PIPS - 1)
	if n > _count:
		Feel.rumble(&"footstep")
		for mark: int in COUNTS:
			if _count < mark and n >= mark:
				_shout(COUNTS[mark], true)
	_count = n


func _drop() -> void:
	drops += 1
	state = State.LOOSE
	GameState.set_flag(HOLDING, false)
	_still = 0.0
	_pulse = -1.0
	_shout(DROPPED[(drops - 1) % DROPPED.size()], true)
	Feel.rumble(&"skid")
	_look(&"worried", 1.4)
	if drops % OFFER_AFTER == 0:
		MinigameAssist.open(get_tree(), "Slippery rope?", "Try again", "Skip this bit", skip)


## The rest of the walk is taken as done. Pip goes back to the stall by himself.
func skip() -> void:
	_put_away()
	GameState.set_flag(MEASURED)


## He has gone indoors, or into a game: the seller has wound it in by the time he is back.
func _send_home() -> void:
	_bends.resize(1)
	_end = _bends[0]
	_length = 0.0
	_count = 0
	dip = 0.0
	_pulse = -1.0
	state = State.LOOSE
	GameState.set_flag(HOLDING, false)
	_tell(false)


func _arrive(pip: Node3D) -> void:
	state = State.TAUT
	_wound = 0.0
	_count = PIPS
	dip = 0.0
	why = "tight"
	_pulse = -1.0
	GameState.set_flag(MEASURED)
	GameState.set_flag(HOLDING, false)
	_shout(TIGHT, true)
	_label_left = 3.4
	Feel.rumble(&"heavy")
	_look(&"happy", TAUT_S)
	var back := _bends.back() as Vector2
	pip.rotation.y = atan2(back.x - pip.position.x, back.y - pip.position.z)
	_play("pip_idle", 1.0)
	_tell(true)


# --- Wound in -----------------------------------------------------------------------------------------------------

func _start_reel() -> void:
	state = State.REEL
	_wound = 0.0
	_look(&"surprised", 5.0)
	_host.set("_run", false)


func _reel(delta: float, pip: Node3D, story: Story3D) -> void:
	_wound += delta
	var pace := minf(2.0 + _wound * 9.0, minf(REEL_MAX, 2.5 + _length * 2.2))
	_shorten(pace * delta)
	_count = mini(_count, ceili(_length / pip_length))
	var ground := float(_host.call("_ground_y", _end.x, _end.y))
	var hop := absf(sin(_wound * 9.0)) * 0.22 * clampf(pace / REEL_MAX, 0.0, 1.0)   # his feet hardly touch it
	pip.position = Vector3(_end.x, ground + hop, _end.y)
	var to := _bends.back() as Vector2
	if to.distance_to(_end) > 0.1:
		pip.rotation.y = lerp_angle(pip.rotation.y, atan2(to.x - _end.x, to.y - _end.y), minf(1.0, delta * 14.0))
	_play("pip_run", 2.6)
	_was = _end
	_draw(_end)
	_tell(true)
	if _length > 0.05:
		return
	_put_away()
	pip.position.y = ground
	_play("pip_idle", 1.0)
	_host.set("_pip_moving", false)
	Feel.rumble(&"skid")
	if not story.busy:
		story.talk(SELLER)


## Takes `by` metres off the rope at Pip's end, back along its corners.
func _shorten(by: float) -> void:
	while by > 0.0:
		var last := _bends.back() as Vector2
		var far := last.distance_to(_end)
		if far > by:
			_end = _end.move_toward(last, by)
			break
		_end = last
		by -= far
		if _bends.size() == 1:
			break
		_bends.pop_back()
	_length = _along(_end)


func _put_away() -> void:
	state = State.OFF
	dip = 0.0
	why = ""
	_pulse = -1.0
	if GameState.get_flag(HOLDING, false):
		GameState.set_flag(HOLDING, false)
	_show(false)


# --- Where the rope lies ------------------------------------------------------------------------------------------

## A new corner where something has come between Pip and the last one; an old one goes once he has a clear line past it.
func _wrap(here: Vector2) -> void:
	if not _clear(_bends.back(), here) and _was.distance_to(_bends.back()) > 0.3:
		_bends.append(_was)
	while _bends.size() > 1 and _clear(_bends[-2], here) and _clear_between(_bends[-2], _bends[-1], here):
		_bends.pop_back()


## Nothing solid inside the corner either, so the rope doesn't jump across a stall.
func _clear_between(a: Vector2, corner: Vector2, b: Vector2) -> bool:
	for f: float in [0.34, 0.67]:
		if not _clear(a.lerp(corner, f), b.lerp(corner, f)):
			return false
	return true


func _clear(a: Vector2, b: Vector2) -> bool:
	for s: Dictionary in _solid:
		var c: Vector2 = s["c"]
		if s.has("r"):
			if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < float(s["r"]) + BERTH:
				return false
		else:
			var turn := deg_to_rad(float(s["yaw"]))
			if _crosses((a - c).rotated(turn), (b - c).rotated(turn), Vector2(float(s["hx"]), float(s["hz"])) + Vector2(BERTH, BERTH)):
				return false
	return true


## Whether the line from `a` to `b` goes through a box `half` wide each way round the origin.
static func _crosses(a: Vector2, b: Vector2, half: Vector2) -> bool:
	var from := 0.0
	var to := 1.0
	var d := b - a
	for axis in 2:
		if absf(d[axis]) < 0.00001:
			if absf(a[axis]) >= half[axis]:
				return false
			continue
		var t0 := (-half[axis] - a[axis]) / d[axis]
		var t1 := (half[axis] - a[axis]) / d[axis]
		from = maxf(from, minf(t0, t1))
		to = minf(to, maxf(t0, t1))
	return from < to


func _along(end: Vector2) -> float:
	var total := 0.0
	for i in range(1, _bends.size()):
		total += _bends[i - 1].distance_to(_bends[i])
	return total + (_bends.back() as Vector2).distance_to(end)


## The puddles stand in the hand file ("t": "puddle").
func in_puddle(at: Vector2) -> bool:
	for p: Node3D in get_tree().get_nodes_in_group(&"rope_puddles"):
		if at.distance_to(Vector2(p.global_position.x, p.global_position.z)) < float(p.get_meta(&"r")):
			return true
	return false


# --- Drawing it ---------------------------------------------------------------------------------------------------

func _draw(end: Vector2) -> void:
	_show(_length > 0.3)
	if _length <= 0.3:
		return
	var corners: Array[Vector2] = _bends.duplicate()
	corners.append(end)
	var held := state != State.LOOSE
	var last := _hand_at() if held else Vector3(end.x, _floor(end) + THICK, end.y)
	var first := Vector3(_bends[0].x, _floor(_bends[0]) - PAVED + STALL_H, _bends[0].y)
	_points.resize(SEGMENTS + 1)
	var leg := 0
	var gone := 0.0
	var leg_len := corners[0].distance_to(corners[1])
	var shiver := 0.05 * dip + (0.07 if why == "run" else 0.0) + (0.03 if state == State.TAUT else 0.0)
	var low := smoothstep(0.0, 1.0, dip)
	for i in SEGMENTS + 1:
		var s := _length * i / SEGMENTS
		while leg < corners.size() - 2 and s > gone + leg_len:
			gone += leg_len
			leg += 1
			leg_len = corners[leg].distance_to(corners[leg + 1])
		var at := corners[leg].lerp(corners[leg + 1], clampf((s - gone) / maxf(leg_len, 0.001), 0.0, 1.0))
		var f := s / _length
		var ground := _floor(at) + THICK
		var y := lerpf(first.y, last.y, f)
		var hang := pow(sin(PI * f), 0.55) if held else minf(1.0, s * 0.8)   # loose, it is on the ground all the way to the stall
		y = lerpf(y - minf(_length * 0.006, 0.14) * sin(PI * f), ground, low * hang)
		var side := Vector2.ZERO
		if shiver > 0.001 and held:
			y += sin(s * 2.3 - _t * 23.0) * shiver * sin(PI * f)
		if not held:   # it wriggles home
			side = (corners[leg + 1] - corners[leg]).normalized().orthogonal() * sin(s * 1.7 + _t * 11.0) * 0.16 * clampf((_length - s) * 0.5, 0.0, 1.0) * clampf(s, 0.0, 1.0)
		if _pulse >= 0.0:
			var off := (_length - s - _pulse) / 0.9
			y += exp(-off * off) * 0.5
		_points[i] = Vector3(at.x + side.x, maxf(y, ground), at.y + side.y)
	if held:   # his paw is in front of him, not where he stands
		var by := last - _points[SEGMENTS]
		for i in 5:
			_points[SEGMENTS - i] += by * (1.0 - i / 5.0)
	var mm := _mesh.multimesh
	for i in SEGMENTS:
		mm.set_instance_transform(i, _between(_points[i], _points[i + 1]))
	# a ribbon every Pip, tied to the rope: they come out of the stall with it
	var step := _length / SEGMENTS
	for n in PIPS:
		var s := _length - (n + 1) * pip_length
		if s <= 0.2:
			_ribbons.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ZERO), first))
			continue
		var k := mini(int(s / step), SEGMENTS - 1)
		var t := _between(_points[k], _points[k + 1])
		_ribbons.multimesh.set_instance_transform(n, Transform3D(t.basis.orthonormalized(), _points[k].lerp(_points[k + 1], s / step - k)))


func _floor(at: Vector2) -> float:
	return float(_host.call("_ground_y", at.x, at.y)) + PAVED


## A one-metre rod along +Z from `a` to `b`, a little long so the joins don't show.
static func _between(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := way.length()
	if far < 0.0001:
		return Transform3D(Basis.from_scale(Vector3.ZERO), a)
	var z := way / far
	var x := (Vector3.UP.cross(z) if absf(z.y) < 0.99 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, z.cross(x), z * (far + 0.03)), (a + b) * 0.5)


func _hand_at() -> Vector3:
	var pip := _host.get("_pip") as Node3D
	if _skeleton == null or not is_instance_valid(_skeleton):
		var all := pip.find_children("*", "Skeleton3D", true, false)
		_skeleton = all[0] as Skeleton3D if not all.is_empty() else null
		_hand = _skeleton.find_bone("hand.R") if _skeleton != null else -1
	if _hand < 0:
		return pip.global_position + Vector3(0, HAND_H, 0)
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_hand).origin


func _many(mesh: Mesh, mat: Material, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = mat
	out.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 30, 180))   # it is rebuilt every step: don't measure it too
	add_child(out)
	return out


static func _segment() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = THICK
	c.bottom_radius = THICK
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	return _turned(c, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))


## A bow: a knot and two tails.
static func _ribbon() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var knot := BoxMesh.new()
	knot.size = Vector3(0.11, 0.11, 0.09)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.05, 0.22, 0.03)
	st.append_from(knot, 0, Transform3D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		st.append_from(tail, 0, Transform3D(Basis(Vector3.BACK, side * 0.45), Vector3(side * 0.06, -0.12, 0)))
	return st.commit()


static func _turned(mesh: PrimitiveMesh, by: Transform3D) -> Mesh:
	var st := SurfaceTool.new()
	st.append_from(mesh, 0, by)
	return st.commit()


func _show(on: bool) -> void:
	_mesh.visible = on
	_ribbons.visible = on
	if not on and state == State.OFF and _panel != null:
		_panel.visible = false


# --- Pip, the seller's voice and the corner of the screen ---------------------------------------------------------------

func _play(clip: String, pace: float) -> void:
	var anim := _host.get("_pip_anim") as AnimationPlayer
	if anim == null:
		return
	if anim.current_animation != clip:
		anim.play(clip)
	anim.speed_scale = pace


func _look(mood: StringName, seconds: float) -> void:
	var face := PipFace.of(_host.get("_pip") as Node3D)
	if face != null:
		face.flash(mood, seconds)


## What the seller calls out comes down the rope and rides along it behind Pip, because the stall is soon out of sight.
func _shout(words: String, rides: bool) -> void:
	_label.text = Babble.shown(words)
	_label_left = 2.4
	_label_rides = rides
	_say_tick(0.0)


func _say_tick(delta: float) -> void:
	_label_left = maxf(_label_left - delta, 0.0)
	_label.visible = _label_left > 0.0
	if not _label.visible:
		return
	var seller: Vector3 = _host.call("npc_position", SELLER)
	var pip := (_host.get("_pip") as Node3D).position
	if seller != Vector3.INF and seller.distance_to(pip) < 9.0:
		_label.position = seller + Vector3(0, 2.0, 0)
	elif _label_rides:
		var to := (_bends.back() if not _bends.is_empty() else _end) as Vector2
		var on := Vector2(pip.x, pip.z).move_toward(to, 2.2)
		_label.position = Vector3(on.x, pip.y + 1.9, on.y)


func _tell(on: bool) -> void:
	_panel.visible = on and state != State.OFF
	if _panel.visible:
		_panel.tell(_count if state != State.LOOSE else -1, PIPS, dip, why)


# --- What stands in the market -------------------------------------------------------------------------------------------

## A coil of rope, `wide` across, lying at `at` (a stall's counter, or the ground beside it).
static func coil(host: Node3D, at: Vector3, wide := 0.5, turns := 3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := wide * 0.13
	for i in turns:
		var ring := TorusMesh.new()
		ring.outer_radius = wide * 0.5 - (i % 2) * thick * 0.35
		ring.inner_radius = ring.outer_radius - thick
		ring.rings = 18
		ring.ring_segments = 6
		st.append_from(ring, 0, Transform3D(Basis.IDENTITY, Vector3(0, thick * (0.5 + i * 0.85), 0)))
	host.call("_shape", st.commit(), host.call("_mat", 0, ROPE), at, 0.0, null, true, 0.018)


## The stake at the foot of the steps, with a ribbon round it.
static func stake(host: Node3D, at: Vector3) -> void:
	host.call("_cyl", 0.16, 1.25, host.call("_mat", 0, Color("8a5f3c")), at, null, true, 8)
	host.call("_cyl", 0.21, 0.16, host.call("_mat", 0, RIBBON), at + Vector3(0, 0.92, 0), null, false, 8)
	var flag := PrismMesh.new()
	flag.size = Vector3(0.42, 0.62, 0.03)
	var f := host.call("_shape", flag, host.call("_mat", 0, RIBBON), at + Vector3(0.34, 1.12, 0), 0.0, null, true, 0.02) as MeshInstance3D
	f.rotation_degrees.z = -90.0


## A puddle on the paving, `r` metres across the middle, with an uneven edge.
static func puddle(host: Node3D, at: Vector3, r: float, seed_: int) -> void:
	const SIDES := 40
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var a := rng.randf() * TAU
	var b := rng.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in SIDES:
		var tri: Array[Vector3] = [Vector3.ZERO]
		for k: int in [i, i + 1]:
			var t := TAU * (k % SIDES) / SIDES
			var far := r * (1.02 + 0.1 * sin(t * 2.0 + a) + 0.06 * sin(t * 5.0 + b))
			tri.append(Vector3(cos(t) * far, 0, sin(t) * far))
		for v in tri:
			st.add_vertex(v)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/rec_puddle.gdshader")
	mat.set_shader_parameter("deep", Color("3f6f86"))
	mat.set_shader_parameter("shallow", Color("5f97a8"))
	mat.set_shader_parameter("sheen", Color("cfe6ea"))
	var water := host.call("_shape", st.commit(), mat, at + Vector3(0, PAVED, 0), 0.0, null, false) as MeshInstance3D
	water.name = "RopePuddle"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.set_meta(&"r", r * 0.95)
	water.add_to_group(&"rope_puddles")
