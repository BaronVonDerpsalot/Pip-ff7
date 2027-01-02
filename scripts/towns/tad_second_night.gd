class_name TadSecondNight
extends TadBedtime
## Home again (THE-456; lines/tad.txt, Day 2): the first morning indoors, the second night, when Pip tries the bed, and the morning after that.
## The room, the lamp and how people move are TadBedtime's. `scene` is which of them plays: add it, await `happens`, free it.

const EVENING: Array[String] = ["dv_tad_shelf", "dv_tad_supper", "dv_tad_ceiling", "dv_tad_bell", "dv_tad_reeds", "dv_tad_night_2"]
const MORNING: Array[String] = ["dv_tad_rested"]
const BED_TOP := 0.52                               ## where its mattress is
const ON_BED := Vector3(-3.60, BED_TOP, -4.02)      ## lying on it, as FLOOR_SPOT is for the floor
const EDGE := Vector3(-3.30, 0, -4.05)              ## sitting on the very edge
const KNEELS := Vector3(-2.25, 0, -3.85)            ## Tad, so that they are the same height
const PIPS_FACE := Vector3(-3.25, 1.14, -4.05)      ## there
const RUG := Vector3(-2.35, 0, -0.55)               ## Pip at supper, and
const TO_THE_RUG := 0.62                            ## the way the chair is turned for it
const CUSHION := Vector3(-3.92, 1.58, -3.49)
const ON_CUSHION := 0.42                            ## how big she is there
const LOW_GLOW := 0.10

var scene: Callable
var _perched := Vector3.INF                         ## where Firefly keeps, when it isn't by Pip


func _ready() -> void:
	super()
	home.make_bed(TadHome.Bed.MADE)


func _process(delta: float) -> void:
	if _perched == Vector3.INF:
		super(delta)
		return
	var by := _by
	_by = _perched - pip.position
	super(delta)
	_by = by


func happens(day: TadDay) -> void:
	_day = day
	await scene.call(self)


func _play(id: String, act: Callable, beats := {}) -> void:
	await _day._say(id, func(text: String) -> void:
		for who: Node in _steps:
			(_steps[who] as Tween).kill()
		_steps.clear()
		act.call(text), func(box: DialogueBox) -> void:
			var talks := func(i: int) -> void:
				if tad._clip_now != "kneel":
					tad.play_clip("talk" if box.speaker_at(i) == "Tad" else "idle")
			box.line_shown.connect(talks)
			talks.call(0)
			for from: String in beats:
				box.beats[box.line_with(from)] = beats[from])


## Stands or lies him there at once.
func _put_pip(at: Vector3, turn: float, sit := 0.0, lie := 0.0, doze := 0.0, perch := 0.0) -> void:
	pip.position = at
	pip.rotation.y = turn
	_rest.pose.sit = sit
	_rest.pose.lie = lie
	_rest.pose.doze = doze
	_rest.pose.perch = perch
	_rest.pose.seat = (BED_TOP + 0.02) / KartPip.SIZE
	_rest.leaf.on = doze > 0.5
	_face.fidgets = false


func _put_tad(at: Vector3, to: Vector3, clip := "idle") -> void:
	tad.sit(Tad.Seat.NONE)
	tad.position = at
	tad.rotation = Vector3(0, atan2(to.x - at.x, to.z - at.z), 0)
	tad.play_clip(clip)


## Down on one knee, and he stays there: the shared clip is somebody getting up from it. No
## `sigh` while he is stopped there: his breath is added to the pose of the frame before, over and over, and he folds up.
func _kneels(at: Vector3, to: Vector3) -> void:
	_put_tad(at, to)
	tad.play_clip("kneel", 0.0, 0.0, 0.0)


func _in_his_chair(turn := TadHome.CHAIR_TURN) -> void:
	home.chair.rotation.y = turn
	tad.play_clip("idle")
	tad.transform = home.chair_seat()
	tad.sit(Tad.Seat.CHAIR)


## The blanket over him where he lies. Call it once he is down.
func _quilt(top: float, falls := false) -> void:
	if _over != null:
		_over.queue_free()
	home.make_bed(TadHome.Bed.BARE)
	var skeleton := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_over = Node3D.new()
	home.add_child(_over)
	await skeleton.skeleton_updated
	if is_inside_tree():
		_over.add_child(QuiltDrape.over(skeleton, top))
		if falls:
			_over.position = Vector3(0.2, 0.5, -0.1)
			_over.create_tween().tween_property(_over, "position", Vector3.ZERO, 1.2).set_trans(Tween.TRANS_SINE)


func _no_quilt() -> void:
	if _over != null:
		_over.queue_free()
		_over = null


## Tad's face, in his chair.
func _tad_seated(turn := 0.35, far := 1.9) -> void:
	var face := tad.position + Vector3(0, 0.66, 0)
	var way := home.chair.rotation.y + turn
	_shot(face + Vector3(sin(way), 0.02, cos(way)) * far, face)


# --- The first morning ------------------------------------------------------------------------------------------------------------------

## How was the floor? And there is a shelf.
static func first_morning(room: TadSecondNight) -> void:
	room.home.night(false)
	room._daylight()
	room._put_pip(TadHome.FLOOR_SPOT, 0.0, 1.0, 1.0, 1.0)
	room._put_tad(Vector3(-1.85, 0, -5.55), TadHome.FLOOR_SPOT)
	room._by = Vector3(-0.85, 0.9, -0.45)
	room._shot(Vector3(-0.45, 1.5, -2.45), Vector3(-2.55, 0.7, -4.45))
	room.tad.look_at_spot(TadHome.FLOOR_SPOT + Vector3.UP * 0.3, 0.8)
	await room._quilt(0.0)
	await room._linger(2.2, 0.03)
	await room._play("dv_tad_floor", func(text: String) -> void:
		if text.begins_with("How was"):
			room._on_tad(-0.35)
		elif text.begins_with("It's the best"):   # up, while nobody was looking
			room._no_quilt()
			room.home.make_bed(TadHome.Bed.MADE)
			room._put_pip(TadHome.FLOOR_SPOT, 0.35, 1.0)
			room._on_pip_sat()
		elif text.begins_with("Thank you"):
			room._on_tad(-0.35))
	await room._a_shelf()


## There is a real shelf, and it is hers.
func _a_shelf() -> void:
	var at := TadHome.SHELF_AT + Vector3(0.1, 0.1, 0)
	tad.look(Vector3.ZERO, 0.3)
	_put_pip(Vector3(-2.7, 0, -4.7), -0.9)
	_put_tad(Vector3(-2.3, 0, -3.0), at)
	_perched = at + Vector3(0.45, 0.1, 0.95)
	firefly.jump_to(_perched)
	await _play("dv_tad_shelf", func(text: String) -> void:
		if text.begins_with("(There's a real"):
			_shot(Vector3(-1.5, 1.9, -4.6), at + Vector3(0.2, 0, 0))
		elif text.begins_with("Now that one"):
			_on_tad(-0.6)
		elif text.begins_with("(There's a cushion"):
			_shot(at + Vector3(0.95, 0.42, 0.35), at)
			_fly(at + Vector3(0.3, 0.3, -0.85))
		elif text.begins_with("(Firefly glows"):
			_shot(Vector3(-0.9, 1.75, -4.4), Vector3(-3.1, 1.2, -3.4))
			firefly.create_tween().tween_property(firefly, "glow", FireflyFollower.GLOW_FLARE * 1.5, 0.9).set_trans(Tween.TRANS_SINE)
			tad.look(Vector3(0.9, 0.05, 0.35), 0.7)
		elif text.begins_with("...It's a good"):
			firefly.scale = Vector3.ONE * ON_CUSHION
			_fly(CUSHION + Vector3(0.1, 0.10, 0))
			_shot(at + Vector3(1.25, 0.25, 0.3), at + Vector3(0, 0.15, 0))
			firefly.create_tween().tween_property(firefly, "glow", FireflyFollower.GLOW_REST, 1.6))
	tad.look(Vector3.ZERO, 0.3)


## Firefly is there already when the picture changes.
func _fly(to: Vector3) -> void:
	_perched = to
	firefly.jump_to(to)


## By day they are painted as they are, with no lamp on them.
func _daylight() -> void:
	for m in _mats:
		m.set_shader_parameter("ambient_mix", 0.0)


# --- The second night -------------------------------------------------------------------------------------------------------------------

static func second_night(room: TadSecondNight) -> void:
	if not room._day.heard("dv_tad_shelf"):   # a game that had its first night before there were mornings
		await room._a_shelf()
		await room._day.quest.fade(1.0, 0.4)
		room.firefly.scale = Vector3.ONE * SMALL_FIREFLY
	room._supper_laid()
	await room._day.quest.fade(0.0, 0.5)
	await room._wait(1.0)
	await room._eats()
	await room._day.quest.fade(1.0, 0.5)
	room._hushed = true
	room.home.make_bed(TadHome.Bed.BARE)
	room._put_pip(Vector3(-2.45, 0, -4.25), -PI * 0.5)
	room._put_tad(Vector3(-2.3, 0, -3.1), TadHome.BED_AT)
	room.home.chair.rotation.y = TadHome.CHAIR_TURN
	room._by = Vector3(0.1, 1.35, -0.75)
	room._shot(Vector3(-0.85, 1.55, -5.55), Vector3(-2.85, 0.95, -3.75))
	await room._day.quest.fade(0.0, 0.5)
	if GameState.get_flag("room_visitor_bonked") == true:
		await room._play("dv_tad_ceiling", func(text: String) -> void:
			if text.begins_with("Then I'm"):
				room._on_tad(-0.75, 1.9))
	await room._tries_the_bed()
	await room._late()


## Him in his chair, turned to the stove, and Pip on the rug with his own bowl.
func _supper_laid() -> void:
	_in_his_chair(TO_THE_RUG)
	_put_pip(RUG, TO_THE_RUG + PI, 1.0)
	_by = Vector3(0.75, 0.95, 0.35)
	_perched = Vector3.INF
	firefly.jump_to(pip.position + _by)
	for b: Array in [[Vector3(-1.85, 0, -0.75), true], [Vector3(-2.95, 0, -0.95), false]]:
		_bowl(b[0], b[1])
	_shot(Vector3(0.15, 1.35, -1.75), Vector3(-2.75, 0.7, -1.05))


## Pip's has gherkins in it, which are what he likes.
func _bowl(at: Vector3, pips: bool) -> void:
	var n := Node3D.new()
	n.position = at
	home.add_child(n)
	KartModel._drum(n, 0.13, 0.09, Vector3(0, 0.06, 0), Color("d98b6a") if pips else Color("eadfc4"))
	KartModel._drum(n, 0.11, 0.02, Vector3(0, 0.105, 0), Color("6b4a35"))
	if pips:
		for g: Array in [[Vector3(-0.03, 0.14, 0.02), 0.045], [Vector3(0.04, 0.14, 0.0), 0.05], [Vector3(0.0, 0.145, -0.05), 0.04]]:
			KartModel._ball(n, g[1], g[0], Color("6f8f3a"))
	KartModel._melt(n)


func _eats() -> void:
	await _play("dv_tad_supper", func(text: String) -> void:
		if text.begins_with("First time"):
			tad.look_at_spot(pip.position + Vector3.UP * 0.6, 0.6)
		elif text.begins_with("What did"):
			_on_pip_sat()
		elif text.begins_with("He saluted"):
			_tad_seated(0.35)
		elif text.begins_with("How did"):
			_face.mood = &"surprised"
			_on_pip_sat()
		elif text.begins_with("The flagpole"):
			_shot(Vector3(0.15, 1.35, -1.75), Vector3(-2.75, 0.7, -1.05)))
	_face.mood = &"happy"
	await _linger(1.8)


func _on_pip_sat(turn := 0.45, far := 1.7) -> void:
	var mid := pip.position + Vector3(0, 0.52, 0)
	_shot(mid + Vector3(sin(pip.rotation.y + turn), 0.12, cos(pip.rotation.y + turn)) * far, mid)


## The edge of the bed. He has never been anywhere that he could stay until he was done.
func _tries_the_bed() -> void:
	var both := func() -> void: _shot(Vector3(-1.35, 1.35, -2.1), Vector3(-2.95, 0.85, -4.0))
	var pips := func(far := 1.9) -> void:
		_shot(PIPS_FACE + Vector3(0.80, 0.02, -0.62).normalized() * far, PIPS_FACE)
	await _play("dv_tad_bell", func(text: String) -> void:
		if text.begins_with("(Pip climbs"):
			_put_pip(EDGE, PI * 0.5, 0.0, 0.0, 0.0, 1.0)
			_face.mood = &"neutral"
			_by = Vector3(-0.45, 1.25, -0.85)
			_put_tad(Vector3(-1.5, 0, -6.1), EDGE)
			both.call()
		elif text.begins_with("What time's"):
			_face.mood = &"worried"
			pips.call()
		elif text.begins_with("What bell"):
			_kneels(KNEELS, EDGE)
			_on_tad_low()
		elif text.begins_with("The getting-up"):
			pips.call(1.6)
		elif text.begins_with("(Tad takes"):
			_on_tad_low(0.8, 1.35)
		elif text.begins_with("There's no bell"):
			tad.look_at_spot(PIPS_FACE, 0.8)
			_on_tad_low(0.8, 1.5)
		elif text.begins_with("Done with"):
			_face.mood = &"neutral"
			pips.call(1.6)
		elif text.begins_with("Restin'"):
			both.call()
		elif text.begins_with("(Pip lies"):
			_lies_on_it(), {"(Tad takes": _moment, "There's no bell": _linger.bind(1.4, 0.03)})
	_on_it_now()


## Kneeling, seen past the lamp and not past Pip, who is right in front of him.
func _on_tad_low(turn := 0.85, far := 1.55) -> void:
	var mid := tad.position + Vector3(0, 1.10, 0)
	_shot(mid + Vector3(sin(tad.rotation.y + turn), 0.02, cos(tad.rotation.y + turn)) * far, mid)


## He looks at Pip, and then at the floor, and it is a little while before he can answer.
func _moment() -> void:
	_on_tad_low(0.8, 1.45)
	tad.look_at_spot(PIPS_FACE, 0.7)
	if not await _linger(2.0, 0.05):
		return
	tad.gulp()
	if not await _linger(1.3, 0.02):
		return
	tad.look(Vector3(0.25, -0.6, 0.8), 0.9)
	if await _linger(1.4, 0.03):
		_day._breath_out()
		tad.blink(1.3)
		await _linger(3.0, 0.06)


func _lies_on_it() -> void:
	_shot(Vector3(-1.0, 1.75, -2.5), Vector3(-3.45, 0.62, -4.1))
	_put_tad(Vector3(-2.15, 0, -5.35), ON_BED)
	_put_pip(ON_BED, 0.0, 1.0)
	_by = Vector3(0.85, 1.05, 0.5)
	var p := _rest.pose
	var t := create_tween().set_parallel()
	_steps[self] = t
	t.tween_property(p, "lie", 1.0, 1.0).set_delay(0.3)
	t.tween_property(p, "doze", 1.0, 0.8).set_delay(1.4)
	t.chain().tween_callback(func() -> void: _rest.leaf.on = true)


func _on_it_now() -> void:
	_put_pip(ON_BED, 0.0, 1.0, 1.0, 1.0)


## His eyes are shut, and they think he can't hear them.
func _late() -> void:
	_quilt(BED_TOP, true)
	_shot(Vector3(-1.0, 1.75, -2.5), Vector3(-3.3, 0.7, -4.2))
	_put_tad(Vector3(-2.45, 0, -4.75), ON_BED)
	tad.look_at_spot(ON_BED + Vector3(0, 0.3, -0.6), 0.6)
	await _linger(2.6, 0.04)
	create_tween().tween_property(home, "lamp", TadHome.LOW, 2.0).set_trans(Tween.TRANS_SINE)
	_in_his_chair()
	_perched = Vector3(-3.35, 1.62, -3.15)
	firefly.jump_to(_perched)
	_shot(Vector3(-0.75, 1.45, -4.1), Vector3(-3.3, 0.95, -3.1))
	await _linger(1.8)
	await _play("dv_tad_reeds", func(text: String) -> void:
		if text.begins_with("I was an egg"):
			_tad_seated(-0.3, 1.9), {"I was an egg": _looks_at_the_bed})
	await _linger(2.2, 0.06)
	var near := func() -> void: _shot(Vector3(-2.35, 1.72, -4.0), Vector3(-3.75, 1.5, -3.4))
	near.call()
	await _play("dv_tad_night_2", func(text: String) -> void:
		if text.begins_with("There's a lamp"):
			tad.look_at_spot(firefly.global_position, 0.8)
			_tad_seated(-0.3, 2.0)
		elif text.begins_with("...I've never"):
			near.call()
		elif text.begins_with("(She sits"):
			_sits_down())
	await _linger(3.5, 0.04)
	_shot(Vector3(-0.55, 1.55, -4.5), Vector3(-3.5, 0.95, -3.4))
	tad.look_at_spot(ON_BED + Vector3(0, 0.3, 0), 1.2)
	if await _linger(4.0, 0.05):
		_shot(Vector3(-1.5, 1.35, -2.75), Vector3(-3.6, 0.85, -4.1))   # and the last of it is the leaf, going up and down
		await _linger(4.0, 0.04)


func _looks_at_the_bed() -> void:
	_tad_seated(-0.3, 1.9)
	tad.look_at_spot(ON_BED + Vector3(0, 0.3, 0), 0.9)
	await _linger(2.4, 0.05)


## On to her cushion, and down goes her light. She has never done it before.
func _sits_down() -> void:
	_shot(Vector3(-2.55, 1.75, -3.85), CUSHION + Vector3(0, 0.02, 0))
	_perched = CUSHION
	firefly.watches = Vector3(-2.2, 1.5, -3.9)
	var t := create_tween().set_parallel()
	t.tween_property(firefly, "scale", Vector3.ONE * ON_CUSHION, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(firefly, "glow", LOW_GLOW, 5.0).set_delay(1.0).set_trans(Tween.TRANS_SINE)


# --- The second morning ----------------------------------------------------------------------------------------------------------------

## Nobody rang anything.
static func second_morning(room: TadSecondNight) -> void:
	room.home.night(false)
	room._daylight()
	room._on_it_now()
	room._put_tad(Vector3(-1.85, 0, -5.55), ON_BED)
	room._perched = CUSHION
	room.firefly.scale = Vector3.ONE * ON_CUSHION
	room.firefly.jump_to(CUSHION)
	room._shot(Vector3(-0.6, 1.6, -2.3), Vector3(-3.1, 0.8, -4.3))
	await room._quilt(BED_TOP)
	await room._linger(1.5)
	await room._play("dv_tad_rested", func(text: String) -> void:
		if text.begins_with("Nobody rang"):
			room._no_quilt()
			room._put_pip(EDGE, PI * 0.5, 0.0, 0.0, 0.0, 1.0)
			room._face.mood = &"surprised"
			room.tad.look_at_spot(PIPS_FACE, 0.5)
			room._shot(PIPS_FACE + Vector3(1.55, 0.05, 1.0), PIPS_FACE)
		elif text.begins_with("How did"):
			room._on_tad(-0.35)
		elif text.begins_with("I didn't"):
			room._face.mood = &"happy"
			room._shot(Vector3(-0.6, 1.6, -2.3), Vector3(-2.75, 0.95, -4.4))
		elif text.begins_with("I never"):
			room._on_tad(-0.3, 1.9))
	room.tad.play_clip("idle")
	await room._linger(1.6, 0.05)


# --- A rest, whenever he likes --------------------------------------------------------------------------------------------------------

## His eyes shut and the leaf up until the light has changed (KartTown.rest): on the bed once he has tried it, on the floor beside it before.
## `to_morning`: it is night as he lies down. Called before the picture comes up, so that he is never seen stood there first.
func lie_down(to_morning: bool) -> void:
	var tried := TidesendDays.tried_the_bed()
	var at := ON_BED if tried else TadHome.FLOOR_SPOT
	home.make_bed(TadHome.Bed.BARE)
	home.night(to_morning)
	if not to_morning:
		_daylight()
	_put_pip(at, 0.0, 1.0, 1.0, 1.0)
	_by = Vector3(0.85, 1.05, 0.5) if tried else Vector3(-0.85, 0.9, -0.45)
	firefly.jump_to(at + _by)
	home.chair.rotation.y = TadHome.CHAIR_TURN
	_put_tad(Vector3(-1.85, 0, -5.55), at)
	_shot(Vector3(-1.0, 1.75, -2.5), Vector3(-3.2, 0.5, -4.1))
	_quilt(BED_TOP if tried else 0.0)


## Nobody says anything, and a press of Talk cuts it short.
func stay() -> void:
	await _linger(3.0, 0.05)


# --- Any night after that ----------------------------------------------------------------------------------------------------------------

## Supper, if there is something to say over it, and then bed. What Tad and Firefly say afterwards is heard from outside (TadDay._outside).
static func later_night(room: TadSecondNight, supper: String) -> void:
	if supper != "":
		room._supper_laid()
		await room._wait(1.0)
		await room._over_supper(supper)
		await room._day.quest.fade(1.0, 0.5)
	room._hushed = true
	room.home.make_bed(TadHome.Bed.BARE)
	room.home.chair.rotation.y = TadHome.CHAIR_TURN
	room._put_pip(EDGE, PI * 0.5, 0.0, 0.0, 0.0, 1.0)
	room._face.mood = &"happy"
	room._by = Vector3(-0.45, 1.25, -0.85)
	room._put_tad(Vector3(-2.15, 0, -5.35), EDGE)
	room._shot(Vector3(-1.35, 1.35, -2.1), Vector3(-2.95, 0.85, -4.0))
	if supper != "":
		await room._day.quest.fade(0.0, 0.5)
	await room._linger(1.2, 0.03)
	await room._play("dv_tad_checking", func(text: String) -> void:
		if text.begins_with("(Pip gets in"):
			room._lies_on_it())
	room._on_it_now()
	await room._quilt(BED_TOP, true)
	await room._linger(2.6, 0.04)
	room.create_tween().tween_property(room.home, "lamp", TadHome.LOW, 1.6).set_trans(Tween.TRANS_SINE)
	await room._linger(1.8, 0.03)


## The camera on whoever is talking, and back on the two of them for what happens.
func _over_supper(id: String) -> void:
	await _day._say(id, Callable(), func(box: DialogueBox) -> void:
		var see := func(i: int) -> void:
			var who := box.speaker_at(i)
			tad.play_clip("talk" if who == "Tad" else "idle")
			tad.look_at_spot(pip.position + Vector3.UP * 0.6, 0.6)
			_face.mood = &"happy" if who == "Pip" else &"neutral"
			if who == "Tad":
				_tad_seated(0.35)
			elif who == "":
				_shot(Vector3(0.15, 1.35, -1.75), Vector3(-2.75, 0.7, -1.05))
			else:
				_on_pip_sat()
		box.line_shown.connect(see)
		see.call(0))
	await _linger(1.4)
