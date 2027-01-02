class_name TadDay
extends Node3D
## Tad Fairweather's part in The Divide's first day (THE-362, docs/plans/pilot-mentor.md, "The seven days"; lines/tad.txt): he flies over as Pip arrives,
## lands on the harbour bottom and measures him for "a shelf", and at dusk fetches him off the bridge and gives him his bed. In between he stands by his boat.
## How far it has got is only which of his talks have been heard (`folk.heard`), so it is kept with the Jammed Gate (DivideQuest). Evening
## comes when the bridge is down, and the day is over when Pip goes home to bed, however long he takes. Nothing here runs on a clock.
## Every later day is another district's (TidesendDays, lines/days.txt). Its evening falls over the whole town (`hour_now`), and there is a lamp in
## his window and Tad by the door until Pip comes home (`supper_time`, and TadSecondNight for what happens indoors).

const LINES := "res://lines/tad.txt"
## What his garage has to know, by the talk that says so. `HIS` are talks he has indoors, which come back from there.
const FLAGS := {"dv_tad": KartGarage.MET, "dv_tad_garage": KartGarage.SHOWN_ROUND, "dv_tad_seat": KartGarage.SEAT, "dv_tad_sheet": KartGarage.LOOKED,
		"dv_tad_firefly": KartGarage.LAMPS, "dv_tad_2": KartGarage.NAMED, "dv_tad_measure": KartGarage.MEASURED, "dv_tad_bed": KartGarage.BED}
const HIS: Array[String] = ["dv_tad", "dv_tad_garage", "dv_tad_seat", "dv_tad_sheet", "dv_tad_firefly", "dv_tad_2"]
## His small talk, the most timely first. `ready_for` says what has to have happened, and he tells one new thing a visit.
const SMALL: Array[String] = ["dv_tad_1", "dv_tad_after", "dv_tad_murk", "dv_tad_5", "dv_tad_7", "dv_tad_6", "dv_tad_4", "dv_tad_3"]
const ANOTHER_VISIT := 25.0            ## metres: once Pip has been this far from him, coming back is a new visit

const OVER := 5.2                      ## seconds she takes to go over
const WINK_AT := 0.43                  ## how far along that is when everything slows
const SLOW := 1.7                      ## seconds it stays slow
const TOUCH := Vector3(99.5, 0, 142)  ## where her wheels come down on the harbour bottom, and
const STOP := Vector3(99.5, 0, 166)   ## where she stops
const HIS_PLACE := Vector2(101.9, 169.0)
const PIPS_PLACE := Vector2(103.4, 171.2)
const MIDDLE := Vector2(117.1, 206.6)  ## of the bridge
const LIE_AT := Vector2(117.1, 207.4)
const TAPE := Color("f2c230")

const HOMEWARD := "It's getting dark. Go home and tell Tad."   ## on the strip, wherever he is but The Divide

const ENGINE_DB := 5.0
const RUMBLE := 15.0   ## seconds the engine is still heard once she has gone over

var quest: DivideQuest
var town: Node3D
var folk: DivideFolk
var ground: TownGround
var dusk: TownDusk
var rest: PipRester                    ## the Pip who walks about, lying down
var plane: TadPlane
var pilot: Tad
var out := false                       ## he is home: he stands by his boat, and the garage is open
var _had_one := false                  ## he has told Pip something new this visit
var _last := ""                        ## of his small talk
var _face: PipFace
var _engine: AudioStreamPlayer3D
var _box: DialogueBox
var _indoors := false
var _tape: MeshInstance3D
var _hole: MeshInstance3D
var _lamp: MeshInstance3D              ## the light his window throws
var _waits := false                    ## he is by the door with the lamp lit, looking up the road


func _init(for_quest: DivideQuest) -> void:
	name = "TadDay"
	quest = for_quest
	town = quest.town
	folk = quest.folk
	ground = quest.ground


func _ready() -> void:
	dusk = TownDusk.new(town)
	add_child(dusk)
	folk.played.connect(_told)
	var model := (town.get("_anim") as Node).get_parent() as Node3D
	_face = PipFace.wake(model)
	rest = PipRester.give(model)
	if heard("dv_tad_measure"):
		_comes_home()
	if evening():
		_evening_falls(0.0)
	elif later_evening():
		dusk.turn("dusk")
	elif late():
		dusk.turn("night")
	else:
		dusk.turn(TidesendDays.stage())


func heard(id: String) -> bool:
	return folk.heard.has(id)


## The bridge is down and he hasn't gone home yet.
func evening() -> bool:
	return quest.done and not heard("dv_tad_bed")


## Another district's day is over (lines/days.txt), and he hasn't been to bed since. The whole town goes by it, so it is read from what is kept.
static func later_evening() -> bool:
	return not TidesendDays.due().is_empty()


## He has rested in his bed until night (KartTown.rest): night all over Tidesend until he rests again or a day is slept on.
static func late() -> bool:
	return GameState.get_flag(TidesendDays.LATE) == true


## What the light is like all over Tidesend (TownDusk.LOOKS): by what is kept, and by what has just happened here.
static func hour_now() -> String:
	var divide: Dictionary = GameState.towns.get(DivideQuest.KEY, {})
	var first: bool = divide.get("done", false) and not (divide.get("heard", {}) as Dictionary).has("dv_tad_bed")
	if first or later_evening():
		return "dusk"
	return "night" if late() else TidesendDays.stage()


func hour() -> String:
	if evening() or later_evening():
		return "dusk"
	return "night" if late() else TidesendDays.stage()


## Where the trail leads in the other districts once it is evening, as TownWaypoint has it; {} when he needn't go home.
static func homeward() -> Dictionary:
	if not later_evening():
		return {}
	var at: Array = KartTown.garage(DivideQuest.KEY)["at"]
	return {"district": DivideQuest.KEY, "name": "Tad's garage", "at": [float(at[0]), float(at[1])], "home": true}


func _told(id: String) -> void:
	if FLAGS.has(id):
		GameState.set_flag(FLAGS[id])
	if SMALL.has(id) or id == "dv_tad_evening":
		_had_one = true
		_last = id


## The garage's flags as the story has them, when the story is read back.
func recall() -> void:
	for id: String in FLAGS:
		if heard(id):
			GameState.set_flag(FLAGS[id])


func forget() -> void:
	for id: String in FLAGS:
		GameState.set_flag(FLAGS[id], false)
	TidesendDays.forget()


## What to do next, "" when it isn't his business.
func next_step() -> String:
	if later_evening():
		return "There's a light on in Tad's window."
	return "It's getting dark. The cousins are out on the bridge, and they both want a word." if evening() else ""


# --- Standing about by his boat ------------------------------------------------------------------------------------------------------

## His stops: by the wing, and out where he can see the sky.
static func stops(of: DivideFolk) -> Array[Dictionary]:
	var spot := KartTown.garage("divide")
	var way := KartHut._facing(spot)
	var mid := KartHut._middle(spot)
	var along := Vector2(way.y, -way.x)
	var by_wing := mid + along * 3.8 + way * 5.0
	var on_mud := mid + along * 3.0 + way * 7.6
	return [of._stop(by_wing, by_wing + way * 3.0 - along, TownFolk.STAND, 40.0), of._stop(on_mud, on_mud + way * 3.0 + along * 2.0, "look_about", 18.0)] as Array[Dictionary]


func him() -> Dictionary:
	return folk.who("tad")


func _process(_delta: float) -> void:
	var town_race := town.get("race") as KartTown
	var inside := town_race != null and town_race.building != null
	if _indoors and not inside:   # whatever they said in there
		for id in HIS:
			if GameState.get_flag(FLAGS[id]) == true and not heard(id):
				folk.heard[id] = 1
				_had_one = true
		quest.keep()
	_indoors = inside
	var door: Vector3 = him()["stops"][0]["at"]
	if not out and heard("dv_tad_measure") and plane == null and not folk.talking and not folk.away and not _in_sight(door):
		_comes_home()
	if later_evening() != _waits and not folk.talking and out and plane == null:
		_wait_up(later_evening())
	if _had_one and (folk._pip.global_position - door).length() > ANOTHER_VISIT:
		_had_one = false


## The lamp in the window, and him by the door, looking up the road Pip will come by.
func _wait_up(on: bool) -> void:
	_waits = on
	_window(on)
	if on:
		var hut: KartHut = (town.get("race") as KartTown)._hut
		var at := hut._at + hut._out * 1.3 + Vector2(hut._out.y, -hut._out.x) * 1.5
		_put(him(), at, at + hut._out * 3.0 + Vector2(6.0, 0.0))


## His window lit, and the light it throws.
func _window(on: bool) -> void:
	var hut: KartHut = (town.get("race") as KartTown)._hut
	hut.light_window(on)
	if _lamp == null:
		_lamp = DriftLight.glow(3.4, Color(1.0, 0.66, 0.28))
		add_child(_lamp)
	_lamp.position = hut.global_transform * KartHut.WINDOW + hut.global_basis.z * 0.35
	_lamp.visible = on


## Until he has landed, met Pip and flown back there is nobody at the boat, and its doors are shut.
func _comes_home() -> void:
	out = true
	him().erase("gone")


## Could Pip see somebody turn up there?
func _in_sight(at: Vector3) -> bool:
	var cam: Camera3D = town.get("cam")
	return at.distance_to(cam.global_position) < 60.0 and cam.is_position_in_frustum(at + Vector3.UP)


## What he says when Pip comes up to him outside. The talks that point at the plane wait until they are indoors with it.
func small_talk() -> String:
	if not heard("dv_tad") and GameState.get_flag(KartGarage.MET) != true:
		return "dv_tad"
	if evening() and not heard("dv_tad_evening"):
		return "dv_tad_evening"
	if evening():
		return "dv_tad_evening"
	var told := SMALL.filter(heard)
	if not _had_one or told.is_empty():
		for id in SMALL:
			if not heard(id) and ready_for(id):
				return id
	return _last if told.has(_last) else told[-1]   # nothing new, so the last thing again


## Has the story got to where this one belongs? The rest is kept for later.
func ready_for(id: String) -> bool:
	var over := quest.done and not evening()
	match id:
		"dv_tad_after", "dv_tad_2":
			return over
		"dv_tad_murk":
			return quest.held or quest.done    # Pip has seen it on the gate
		"dv_tad_5", "dv_tad_firefly":
			return quest.flooded or quest.done   # the sea is back over his runway
		"dv_tad_7":
			var race := town.get("race") as KartTown
			return race != null and race.memory.races > 0
		"dv_tad_6":
			return quest.sign_said != ""
		"dv_tad_4":
			return quest.washed > 0
		"dv_tad_3":   # when they know each other
			return over and heard("dv_tad_7") and heard("dv_tad_6") and heard("dv_tad_4")
	return true


## What he doesn't bring up in the garage yet.
func not_yet() -> Array[String]:
	return (["dv_tad_sheet", "dv_tad_firefly", "dv_tad_2"] as Array[String]).filter(func(id: String) -> bool: return _had_one or not ready_for(id))


# --- Making things happen --------------------------------------------------------------------------------------------------------------

## One of the talks, with his mouth going when it's his turn.
func _say(id: String, act := Callable(), change := Callable()) -> void:
	var on := func(i: int, text: String) -> void:
		if not folk.quick and _box != null:
			_moves("talk" if _box.speaker_at(i) == "Tad" else TownFolk.STAND)
		if act.is_valid():
			act.call(text)
	await folk.play(id, on, func(box: DialogueBox) -> void:
		_box = box
		if change.is_valid():
			change.call(box))
	_box = null


func _moves(clip: String) -> void:
	var n := him()
	if float(n["pace"]) == 0.0 and n["clip"] != clip:
		n["clip"] = clip
		folk._show_clip(n, clip)


## Stands somebody somewhere until they are sent home.
func _put(n: Dictionary, at: Vector2, look: Vector2, clip := TownFolk.STAND) -> void:
	quest._stand_at(n, at, look, clip)
	quest._errands.erase(n)
	n.erase("gone")
	(n["body"] as Node3D).visible = true


func _put_pip(at: Vector2, look: Vector2) -> void:
	town.call("put_pip", at)
	var pip: TownWalker = town.get("pip")
	pip.position.y = ground.stand(at, -INF)
	_turn(look)


func _turn(look: Vector2, secs := 0.0) -> void:
	var it: Node3D = folk._pip
	var to := atan2(look.x - it.global_position.x, look.y - it.global_position.z)
	if secs <= 0.0:
		it.rotation.y = to
	else:
		it.create_tween().tween_property(it, "rotation:y", it.rotation.y + angle_difference(it.rotation.y, to), secs).set_trans(Tween.TRANS_SINE)


## The camera there at once, with no flying over.
func _cut(eye: Vector3, at: Vector3) -> void:
	folk.film = []
	at += Vector3.DOWN * eye.distance_to(at) * 0.10   # clear of the words
	folk.view = [eye, at] as Array[Vector3]
	town.set("_look_in", 1.0)
	town.set("_looking", Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP))


func _film(eye: Vector3, at: Vector3, fov := 46.0) -> void:
	folk.film = [Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP), fov]


func _frame() -> float:
	await get_tree().process_frame
	return get_process_delta_time() if is_inside_tree() else 0.0


## Down on his back, or up again. `eyes`: resting them, with the leaf up.
func _lie(down: bool, secs := 0.9, eyes := false) -> void:
	_face.fidgets = not down
	var t := create_tween().set_parallel()
	t.tween_property(rest.pose, "sit", 1.0 if down else 0.0, secs * (0.5 if down else 1.0))
	t.tween_property(rest.pose, "lie", 1.0 if down else 0.0, secs)
	t.tween_property(rest.pose, "doze", 1.0 if eyes else 0.0, maxf(secs * 0.5, 0.01))
	rest.leaf.on = eyes


func _make_plane() -> void:
	plane = TadPlane.new()
	plane.parked = false
	plane.revs = TadPlane.FULL
	plane.turning = TadPlane.FULL
	add_child(plane)
	pilot = Tad.new()
	plane.body.add_child(pilot)
	pilot.position = TadPlane.BACK
	pilot.sit(Tad.Seat.PLANE)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = _wave(_drone())
	_engine.unit_size = 30.0
	_engine.volume_db = ENGINE_DB
	_engine.max_db = 6.0
	_engine.max_distance = 0.0   # it is heard for as long as it is loud enough, and never cut off
	plane.add_child(_engine)
	_engine.play()


## The plane is out of sight, but not out of hearing: the engine goes on the way it was going, lower and fainter, till nobody could say
## when it stopped.
func _rumble_away(going: Vector3) -> void:
	if _engine == null or not is_instance_valid(_engine):
		return
	fade_off(_engine, self, going)
	_engine = null


## Leaves an engine sounding under `keeper` when its plane has gone, fading, and clears it away at the end.
static func fade_off(far: AudioStreamPlayer3D, keeper: Node3D, going: Vector3) -> void:
	far.reparent(keeper)
	if not far.playing:   # moving it in the tree can stop it
		far.play()
	var from := far.position
	var tw := far.create_tween().set_parallel()
	tw.tween_method(func(s: float) -> void: far.position = from + going * s, 0.0, RUMBLE, RUMBLE)
	tw.tween_property(far, "pitch_scale", 0.62, RUMBLE * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(far, "attenuation_filter_cutoff_hz", 700.0, RUMBLE * 0.5)   # distance takes the top off it
	tw.tween_property(far, "volume_db", -50.0, RUMBLE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(far.queue_free)


## One second of an old radial engine: a steady buzz that throbs, with the air off the propeller over it. Every pitch in it
## goes a whole number of times into the second, so it loops without a click.
static func _drone() -> PackedFloat32Array:
	const RATE := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var air := PackedFloat32Array()
	var soft := 0.0
	for i in RATE * 2:   # twice round, so that the filter has settled where the loop joins
		if i % RATE == 0:
			rng.seed = 7
		soft = lerpf(soft, rng.randf_range(-1.0, 1.0), 0.07)
		if i >= RATE:
			air.append(soft)
	var out := PackedFloat32Array()
	for i in RATE:
		var t := TAU * i / float(RATE)
		var buzz := 0.0
		for h in range(1, 9):   # two sets of cylinders a little apart, which is what makes it beat
			buzz += (sin(t * 82.0 * h) + 0.7 * sin(t * 85.0 * h + h)) / h
		var throb := 0.8 + 0.2 * sin(t * 27.0)
		out.append(buzz * throb * 0.16 + air[i] * throb * 0.9)
	return out


static func _wave(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = samples.size()
	return wav


func _no_plane() -> void:
	if plane != null:
		plane.queue_free()
	plane = null
	pilot = null


## She carries on the way she was going, climbing, till she is a speck over the far end of town. Nobody sees her go out like a light.
func _fly_off(going: Vector3) -> void:
	var old := plane
	_rumble_away(going)
	plane = null
	pilot = null
	var from := old.position
	var tw := old.create_tween().set_parallel()
	tw.tween_method(func(s: float) -> void: old.position = from + going * s, 0.0, RUMBLE, RUMBLE)
	tw.tween_property(old, "roll", 0.0, 1.5)
	tw.chain().tween_callback(old.queue_free)


# --- The flypast ---------------------------------------------------------------------------------------------------------------------------

## "He waves at ducks." And then he waves at Pip.
func fly_past() -> void:
	if heard("dv_tad_flypast"):
		return
	if folk.quick:
		await _say("dv_tad_flypast")
		return
	_make_plane()
	_turn(Vector2(60, 262))
	var act := func(text: String) -> void:
		if text.begins_with("That plane"):
			folk.film = []
			folk._close_on({}, 1.2)
		elif text.begins_with("I think"):
			folk.alone = false
			folk._close_on({}, 1.5)
			folk.alone = false
	await _say("dv_tad_flypast", act, _pass_over)
	folk.film = []


## Down over the mudflats, one wing and then the other, and away over his own boat. The words wait for the wink.
func _pass_over(box: DialogueBox) -> void:
	box.set_process_unhandled_input(false)
	var y: float = (town.get("pip") as Node3D).position.y
	var t := 0.0
	var slow := 0.0
	var close := false
	while t < 1.0:
		var delta: float = await _frame()
		if not is_inside_tree() or plane == null:
			return
		close = t >= WINK_AT and slow < SLOW
		if close:
			if slow < 0.55 and slow + delta >= 0.55:
				pilot.wink(0.6)
			slow += delta
		var real := delta * (0.05 if close else 1.0)
		t += real / OVER
		var at := Vector3(lerpf(92.0, 0.0, t), y + lerpf(12.0, 3.4, sin(minf(t * 1.3, 1.0) * PI * 0.5)) + 40.0 * pow(maxf(t - 0.74, 0.0), 1.6), lerpf(288.0, 214.0, t))
		plane.position = at
		plane.rotation.y = atan2(-92.0, -74.0)
		plane.roll = 0.55 * smoothstep(0.24, WINK_AT, t) - 1.15 * smoothstep(WINK_AT + 0.06, WINK_AT + 0.24, t) + 0.60 * smoothstep(WINK_AT + 0.28, WINK_AT + 0.42, t)
		plane.pitch = -0.06 + 0.2 * t
		_engine.pitch_scale = lerpf(_engine.pitch_scale, 0.55 if close else 1.15 - 0.35 * t, minf(1.0, delta * 8.0))
		pilot.glance = Vector3(1.0, -0.22, 0.62) if t > 0.3 and t < 0.62 else Vector3.ZERO
		if close:
			var b := plane.body.global_transform
			var k := slow / SLOW
			_film(b * Vector3(lerpf(2.5, 2.1, k), 1.95, 0.25), b * Vector3(0.05, 2.02, -0.95), 34.0)
		elif box != null and is_instance_valid(box) and box.at_line() == 0:
			var look := (at + Vector3(0, 1.0, 0)).lerp(Vector3(40, y + 2.5, 229), 0.4)
			if t > 0.72:
				look = look.lerp(Vector3(24, y + 4.0, 224), smoothstep(0.72, 0.95, t))
			_film(Vector3(16.5, y + 1.5, 220.5), look, 58.0)
		if t > 0.8 and is_instance_valid(box):
			box.set_process_unhandled_input(true)
	_fly_off(Vector3(-92.0, 22.0, -74.0) / OVER)
	if is_instance_valid(box) and box.at_line() == 0:   # still reading: Pip, looking after her
		folk.film = []
		folk._close_on({}, 1.2)


# --- A runway, and a shelf -------------------------------------------------------------------------------------------------------------------

## The harbour is empty, he is down there, and Tad hasn't been yet.
func due(pip: Vector3) -> bool:
	return quest.drained and not quest.flooded and not heard("dv_tad_measure") and ground.level < -0.6 and pip.y < 0.7 and Vector2(pip.x, pip.z).distance_to(DivideQuest.MUD_SPOT) < 26.0


## What starts by itself as Pip walks about. True when something did.
func watch(pip: Vector3) -> bool:
	if not due(pip):
		return false
	lands()
	return true


func _mud(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, ground.height(at) + up, at.y)


func lands() -> void:
	folk.talking = true
	folk.hush()
	var strangers: bool = not heard("dv_tad") and GameState.get_flag(KartGarage.MET) != true
	if folk.quick:
		if strangers:
			await _say("dv_tad")
		await _say("dv_tad_runway")
		await _say("dv_tad_measure")
		await _say("dv_tad_goodbye")
		folk.talking = false
		return
	var act := func(text: String) -> void:
		if text.begins_with("(The red plane"):
			return
		if plane.parked:
			return
		_climbs_out()
	await _say("dv_tad_runway", act, func(box: DialogueBox) -> void:
		if strangers:   # she lands first, and then he says who he is
			var all: Array[Dictionary] = [box._lines[0]]
			all.append_array(DialogueBox.load_conversation("dv_tad", LINES))
			all.append_array(box._lines.slice(1))
			box._lines = all
			folk.heard["dv_tad"] = 1
			_told("dv_tad")
		_touch_down(box))
	await _measures()
	folk.view = []
	folk.talking = false
	quest.keep()


## Out of the north, over the reeds, and along the harbour bottom to Pip.
func _touch_down(box: DialogueBox) -> void:
	box.set_process_unhandled_input(false)
	_make_plane()
	_put_pip(PIPS_PLACE, Vector2(STOP.x, STOP.z - 30.0))
	town.call("_follow", 1.0, true)
	var floor_y := ground.height(Vector2(STOP.x, STOP.z))
	var spray := KartGame._puff(Color(0.36, 0.28, 0.21, 0.9), 40, 0.7, 0.10)
	plane.add_child(spray)
	spray.position = Vector3(0, 0.1, 0.6)
	var t := 0.0
	var down := false
	while t < 5.2:
		t += await _frame()
		if not is_inside_tree():
			return
		var u := clampf(t / 2.5, 0.0, 1.0)
		var r := clampf((t - 2.5) / 2.7, 0.0, 1.0)
		var z := lerpf(102.0, TOUCH.z, u) if u < 1.0 else lerpf(TOUCH.z, STOP.z, 1.0 - (1.0 - r) * (1.0 - r))
		var bump := 0.35 * absf(sin(r * 9.0)) * exp(-r * 6.0)
		plane.position = Vector3(STOP.x, floor_y + 14.0 * pow(1.0 - u, 1.7) + bump, z)
		plane.pitch = -0.10 * (1.0 - u) + 0.10 * smoothstep(0.7, 1.0, u) * (1.0 - r) + TadPlane.SIT * smoothstep(0.55, 1.0, r)
		plane.roll = 0.12 * sin(t * 3.0) * (1.0 - u)
		plane.revs = lerpf(TadPlane.FULL, TadPlane.IDLE, r)
		_engine.pitch_scale = lerpf(1.1, 0.6, r)
		_engine.volume_db = ENGINE_DB + lerpf(0.0, -8.0, r)
		if u >= 1.0 and not down:
			down = true
			quest._play("res://assets/audio/skim/plop.ogg", 0.7, 2.0)
			Feel.rumble(&"tick")
		spray.emitting = down and r < 0.7
		var eye := Vector3(PIPS_PLACE.x + 3.2, floor_y + 1.7, PIPS_PLACE.y + 4.4)
		_film(eye, plane.position.lerp(Vector3(PIPS_PLACE.x - 1.0, floor_y + 1.2, PIPS_PLACE.y - 4.0), smoothstep(0.0, 1.0, r) * 0.6) + Vector3.UP * 1.0, 50.0)
	_climbs_out()
	if is_instance_valid(box):
		box.set_process_unhandled_input(true)


## Parked, and there he stands.
func _climbs_out() -> void:
	plane.parked = true
	plane.pitch = 0.0
	plane.revs = 0.0
	plane.position = Vector3(STOP.x, ground.height(Vector2(STOP.x, STOP.z)), STOP.z)
	var stops := _engine.create_tween().set_parallel()   # it runs down, and coughs out
	stops.tween_property(_engine, "pitch_scale", 0.2, 1.6)
	stops.tween_property(_engine, "volume_db", -50.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	stops.chain().tween_callback(_engine.stop)
	pilot.visible = false
	out = true
	_put(him(), HIS_PLACE, PIPS_PLACE)
	_put_pip(PIPS_PLACE, HIS_PLACE)
	_two()


## Both of them, with the plane behind.
func _two(near := 1.0) -> void:
	folk.alone = false
	var mid := _mud((HIS_PLACE + PIPS_PLACE) * 0.5, 0.95)
	_cut(mid + Vector3(3.9, 0.55, 1.5) * near, mid)


## Somebody's face. `turn`: how far round from straight in front.
func _face_of(at: Vector3, facing: float, tall: float, turn := 0.45, far := 1.9, up := 0.05) -> void:
	folk.alone = true
	var mid := at + Vector3.UP * tall
	_cut(mid + Vector3(sin(facing + turn), up, cos(facing + turn)) * far, mid)


## `low`: how far under his face the camera is, for when he looks down.
func _on_tad(turn := 0.45, far := 2.7, tall := 1.38, low := 0.0) -> void:
	var n := him()
	_face_of(n["pos"], n["turn"], tall, turn, far, 0.05 - low / far)


# --- The quiet moments ------------------------------------------------------------------------------------------------------------------
# "I'd like the moments where tad cares for pip to be more poignant, more thoughtful, and perhaps slower burning. It's okay for the camera to
# linger on tad as he thinks" (the user, 2027-01-01). Each is a beat with the window away. Talk moves on from one.

const BEFORE_TALK := 0.8   ## seconds before Talk does anything: the last press was for the line before

## Nobody speaks for `secs`, and the camera comes in by `push` of the way. True if it ran to the end.
func _linger(secs: float, push := 0.12) -> bool:
	var eye: Vector3 = folk.view[0]
	var at: Vector3 = folk.view[1]
	var t := 0.0
	while t < secs:
		t += await _frame()
		if not is_inside_tree():
			return false
		if t > BEFORE_TALK and Input.is_action_just_pressed("talk"):
			return false
		var now := eye.lerp(at, push * smoothstep(0.0, 1.0, t / secs))
		folk.view = [now, at] as Array[Vector3]
		town.set("_looking", Transform3D(Basis.IDENTITY, now).looking_at(at, Vector3.UP))
	return true


func _tad_body() -> Tad:
	return him()["body"] as Tad


## He looks at Pip, and then at the little light beside him.
func _looks_at_them() -> void:
	var tad := _tad_body()
	_moves(TownFolk.STAND)
	_on_tad(0.32, 1.9, 1.5)
	tad.look_at_spot(folk._pip.global_position + Vector3.UP * 0.8, 1.0)
	if await _linger(1.7, 0.05):
		tad.blink()
		tad.look_at_spot(folk._pip.global_position + Vector3(0.35, 1.45, 0.2), 0.9)
		await _linger(1.5, 0.07)


func _tad_sighs(turn := 0.32) -> void:
	var tad := _tad_body()
	_moves(TownFolk.STAND)
	_on_tad(turn, 1.8, 1.5, 0.75)
	tad.look_at_spot(folk._pip.global_position + Vector3.UP * 0.3, 0.8)
	if await _linger(0.9, 0.03):
		tad.sigh()
		_breath_out()
		await _linger(3.0, 0.10)


## Only air. The voices are made of words, so they have no sigh.
func _breath_out() -> void:
	var air := AudioStreamPlayer.new()
	air.stream = _wave(_sighing())
	(air.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	air.volume_db = -14.0
	air.bus = GameSettings.bus("Voice")
	air.finished.connect(air.queue_free)
	add_child(air)
	air.play()


## In for a second, and out for longer, lower.
static func _sighing() -> PackedFloat32Array:
	const RATE := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var out := PackedFloat32Array()
	var low := 0.0
	var band := 0.0
	for i in int(RATE * 2.6):
		var t := i / float(RATE)
		var into := sin(clampf(t / 1.0, 0.0, 1.0) * PI) * 0.35
		var away := smoothstep(1.15, 1.35, t) * pow(1.0 - clampf((t - 1.35) / 1.2, 0.0, 1.0), 1.6)
		var pitch := lerpf(900.0, 1300.0, t) if t < 1.1 else lerpf(1000.0, 520.0, clampf((t - 1.1) / 1.4, 0.0, 1.0))
		var f := 2.0 * sin(PI * pitch / RATE)
		var high := rng.randf_range(-1.0, 1.0) - low - 0.55 * band
		band += f * high
		low += f * band
		out.append(clampf(band * (into + away) * 0.5, -1.0, 1.0))
	return out


func _on_pip(turn := -0.45, far := 1.9) -> void:
	_face_of(folk._pip.global_position, folk._pip.rotation.y, 0.82, turn, far)


func _measures() -> void:
	var down := PIPS_PLACE + Vector2(0.5, 0.2)
	var at := _mud(down)
	var facing := 0.0
	_make_tape()
	var act := func(text: String) -> void:
		if text.begins_with("You're a long way"):
			_two()
		elif text == "On the floor!":
			_on_pip()
		elif text == "On the floor.":
			_back_to_it()
			_turn(HIS_PLACE)
			_on_tad()
		elif text.begins_with("It's a good") or text.begins_with("Then it's a WET"):
			_on_pip()
		elif text.begins_with("And when it"):
			_on_tad(0.32, 2.2)
		elif text.begins_with("I did try") or text.begins_with("Are you all"):
			_two(0.8)
		elif text.begins_with("(Tad starts"):
			_on_tad(0.25, 1.7, 1.5)
			_moves(TownFolk.STAND)
			_tad_body().gulp()
		elif text.begins_with("Frog in my"):
			_on_tad(0.25, 1.9, 1.45)
		elif text.begins_with("(He gets out"):
			_on_tad(0.3)
			_moves(TownFolk.STAND)
			_tad_body().look(Vector3(0.45, -0.55, 0.8), 0.6)
			_tape_from(him()["pos"] + Vector3(0.42, 0.55, 0.42), him()["pos"] + Vector3(0.62, 1.25, 0.62), 1.2)
		elif text.begins_with("Young Master Pip, would"):
			_tape.visible = false
			_tad_body().look(Vector3.ZERO)
			_two()
		elif text.begins_with("(Pip lies down flat"):
			folk.alone = false
			_put_pip(down, down + Vector2(sin(facing), cos(facing)))
			_lie(true, 0.8)
			folk.firefly_at = at + Vector3(0.9, 0.95, -1.3)   # not in front of Tad
			_put(him(), down + Vector2(-1.15, -0.1), down, "kneel")
			_cut(at + Vector3(3.0, 2.2, 2.3), at + Vector3(-0.4, 0.75, -0.1))
			_tape_from(at + Vector3(-0.42, 0.06, 0.62), at + Vector3(-0.42, 0.06, -0.72), 1.6)
		elif text.begins_with("(He gets to Pip's feet"):
			folk.alone = true
			_cut(at + Vector3(0.5, 0.5, 1.75), at + Vector3(0.0, 0.10, 0.35))
			_tape_from(at + Vector3(-0.30, 0.05, 0.40), at + Vector3(-0.30, 0.05, 0.72), 1.2)
		elif text.begins_with("What's it for"):
			folk.alone = true
			_cut(at + Vector3(0.55, 1.75, -0.05), at + Vector3(0.0, 0.3, -0.35))
		elif text.begins_with("I'm puttin' up"):
			_on_tad(0.5)
		elif text.begins_with("I LOVE") or text.begins_with("I curl up"):
			folk.alone = true
			_cut(at + Vector3(0.55, 1.75, -0.05), at + Vector3(0.0, 0.3, -0.35))
		elif text.begins_with("Now, do you"):
			folk.alone = false
			_cut(at + Vector3(3.1, 1.7, 2.1), at + Vector3(-0.45, 0.9, -0.1))
		elif text.begins_with("(Pip gets up"):
			_tad_body().look(Vector3.ZERO)
			_lie(false, 0.5)
			_make_hole(at, facing)
			_put_pip(down + Vector2(1.0, -0.9), down)
			_cut(at + Vector3(1.0, 2.7, 2.3), at + Vector3(-0.15, 0.25, -0.2))
			_put(him(), down + Vector2(-1.15, -0.1), down, "kneel")
			_tape_from(at + Vector3(0.0, 0.07, 0.42), at + Vector3(0.0, 0.07, -0.95), 1.6)
	await _say("dv_tad_measure", act, func(box: DialogueBox) -> void:
		var it := folk._pip.global_position + Vector3.UP * 0.86
		box.beats[box.line_with("...Outside")] = _to_us.bind(it + Vector3(1.25, 0.04, 1.0).normalized() * 1.25, it)
		box.beats[box.line_with("And when it rains")] = func() -> void:
			_back_to_it()
			await _looks_at_them()
		box.beats[box.line_with("(Tad starts")] = _looks_at_them
		box.beats[box.line_with("I'm puttin' up")] = func() -> void:
			_moves(TownFolk.STAND)
			_on_tad(0.15, 2.0, 1.5, 0.75)
			_tad_body().look_at_spot(at + Vector3.UP * 0.2, 0.8)
			await _linger(2.4)
		box.beats[box.line_with("(Pip gets up")] = _tad_sighs.bind(0.15))
	await quest.fade(1.0, 0.5)
	rest.pose.lie = 0.0
	rest.pose.sit = 0.0
	_face.wander = true
	_face.fidgets = true
	folk.alone = false
	_tape.visible = false
	folk.firefly_at = Vector3.INF
	await _goodbye()


## Pip turns to the player: a dead straight face, one eyebrow up and his head on one side. `eye` is the camera, `at` his face. The words come after.
func _to_us(eye: Vector3, at: Vector3, turns := true) -> void:
	folk.alone = true
	_cut(eye, at)
	_face.wander = false
	_face.gaze = Vector2.ZERO
	_face.fidgets = false
	await quest._wait(0.35)
	if turns:
		_turn(Vector2(eye.x, eye.z), 0.45)
	await quest._wait(0.55)
	_face.flash(&"aside", 60.0)
	await quest._wait(1.1)


## And back to the story.
func _back_to_it() -> void:
	_face.flash(&"neutral", 0.0)
	_face.wander = true
	_face.fidgets = true


## He says where he lives, and he's off: round on the mud, away up the harbour, and back over Pip's head with a wag of his wings.
func _goodbye() -> void:
	_put(him(), HIS_PLACE, PIPS_PLACE)
	_put_pip(PIPS_PLACE, HIS_PLACE)
	_two()
	await quest.fade(0.0, 0.5)
	var act := func(text: String) -> void:
		if text.begins_with("For the SHELF") or text.begins_with("Bye, Tad"):
			_on_pip()
			if text.begins_with("Bye"):
				_face._pose.play(&"wave")
		elif text.begins_with("For the shelf"):
			_two()
		elif text.begins_with("I live by") or text.begins_with("Goodbye"):
			_on_tad()
	await _say("dv_tad_goodbye", act, func(box: DialogueBox) -> void:
		box.beats[box.line_with("Goodbye, Young")] = _looks_at_them)
	_tad_body().look(Vector3.ZERO, 0.1)
	await quest.fade(1.0, 0.35)
	him()["gone"] = true
	out = false
	folk.alone = false
	await _takes_off()
	folk.film = []
	folk.view = []
	_turn(DivideQuest.MUD_SPOT)
	# not left to wade: he is up on the winch house's boards, where the next thing to do is (THE-434)
	town.call("put_pip", Vector2(DivideQuest.DECK.x, DivideQuest.DECK.z))
	town.call("_follow", 1.0, true)
	await quest.fade(0.0, 0.6)


const ROUND := 3.4        ## metres: how tightly she turns on the mud
const TURNS := 3.4        ## seconds she takes over it, then
const RUNS := 3.0         ## to get off the ground, then
const BACK_AGAIN := 4.2   ## to come over Pip and away. Talk skips the rest

## Black at the start and black at the end.
func _takes_off() -> void:
	_put_pip(PIPS_PLACE, Vector2(STOP.x - ROUND, STOP.z))
	pilot.visible = true
	plane.parked = false
	plane.revs = TadPlane.IDLE
	_engine.play()
	_engine.pitch_scale = 0.5
	_engine.volume_db = ENGINE_DB - 10.0
	var spray := KartGame._puff(Color(0.36, 0.28, 0.21, 0.9), 40, 0.7, 0.10)
	plane.add_child(spray)
	spray.position = Vector3(0, 0.1, 0.6)
	spray.emitting = false
	var floor_y := ground.height(Vector2(STOP.x, STOP.z))
	var him_ := _mud(PIPS_PLACE)
	var t := 0.0
	var waved := false
	var over := false
	_fly_out(0.0, floor_y)
	quest.fade(0.0, 0.4)
	while t < TURNS + RUNS + BACK_AGAIN:
		var delta: float = await _frame()
		if not is_inside_tree() or plane == null:
			return
		t += delta
		if t > 0.8 and Input.is_action_just_pressed("talk"):
			break
		_fly_out(t, floor_y)
		spray.emitting = t > 0.4 and t < TURNS + RUNS * 0.7
		if t < TURNS + RUNS:   # from behind Pip, who turns to watch
			_turn(Vector2(plane.position.x, plane.position.z))
			var eye := him_ + Vector3(1.9, 1.75, 3.9)
			_film(eye, (plane.position + Vector3.UP * 1.1).lerp(him_ + Vector3.UP * 0.9, 0.35 * (1.0 - smoothstep(TURNS, TURNS + 1.0, t))), lerpf(50.0, 30.0, smoothstep(TURNS + 0.5, TURNS + RUNS, t)))
			if t > TURNS * 0.55 and not waved:
				waved = true
				_face._pose.play(&"wave")
		else:                  # and from in front of him, with her coming over the top
			if not over:
				over = true
				_turn(Vector2(him_.x, him_.z - 10.0))
				_face._pose.play(&"wave")
				_face.flash(&"happy", 3.0)
			_film(him_ + Vector3(1.5, 0.55, -4.2), him_ + Vector3(0.0, 2.1, 0.0), 58.0)
	await quest.fade(1.0, 0.4)
	_rumble_away(Vector3(-14.0, 3.0, 10.0))
	_no_plane()


## Where she is `t` seconds after he lets the brake off.
func _fly_out(t: float, floor_y: float) -> void:
	if t < TURNS:
		var a := PI * smoothstep(0.0, 1.0, clampf(t / TURNS, 0.0, 1.0))
		plane.position = Vector3(STOP.x - ROUND + ROUND * cos(a), floor_y + 0.03 * absf(sin(t * 11.0)), STOP.z + ROUND * sin(a))
		plane.rotation.y = -a
		plane.pitch = TadPlane.SIT
		plane.revs = lerpf(TadPlane.IDLE, TadPlane.FULL * 0.6, minf(t, 1.0))
		_engine.pitch_scale = lerpf(0.5, 0.8, t / TURNS)
	elif t < TURNS + RUNS:
		var s := t - TURNS
		var up := maxf(s - RUNS * 0.42, 0.0)
		plane.position = Vector3(STOP.x - ROUND * 2.0, floor_y + 9.0 * up * up + 0.04 * absf(sin(t * 14.0)) * (1.0 if up == 0.0 else 0.0), STOP.z - 5.5 * s * s)
		plane.rotation.y = PI
		plane.pitch = TadPlane.SIT * (1.0 - smoothstep(0.3, 1.2, s)) + 0.28 * smoothstep(0.0, 0.8, up)
		plane.revs = TadPlane.FULL
		_engine.pitch_scale = lerpf(0.8, 1.15, minf(s, 1.0))
		_engine.volume_db = ENGINE_DB
	else:
		var u := (t - TURNS - RUNS) / BACK_AGAIN
		var way := Vector3(-0.04, 0.0, 1.0).normalized()
		plane.position = Vector3(PIPS_PLACE.x, floor_y + 4.3 + 42.0 * maxf(u - 0.4, 0.0), PIPS_PLACE.y) + way * (u - 0.35) * 52.0
		plane.rotation.y = atan2(way.x, way.z)
		plane.pitch = 0.36 * smoothstep(0.35, 0.6, u)
		plane.roll = 0.5 * sin((u - 0.35) * 14.0) * smoothstep(0.35, 0.45, u) * (1.0 - smoothstep(0.85, 1.0, u))
		_engine.pitch_scale = 1.15 - 0.3 * smoothstep(0.3, 0.5, u)


func _make_tape() -> void:
	if _tape == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.07, 0.012, 1.0)
		_tape = folk._thing(b, TAPE, Vector3.ZERO, Vector3.ZERO, self)
		_tape.material_override = quest._wet(null)   # too thin for a line round it
		(_tape.material_override as StandardMaterial3D).albedo_color = TAPE
	_tape.visible = false


## Pulls it out from `a` to `b`.
func _tape_from(a: Vector3, b: Vector3, secs: float) -> void:
	_tape.visible = true
	var pull := func(k: float) -> void:
		var to := a.lerp(b, maxf(k, 0.02))
		_tape.basis = Basis.looking_at(to - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, a.distance_to(to)))
		_tape.position = (a + to) * 0.5
	pull.call(0.0)
	_tape.create_tween().tween_method(pull, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)


## What he leaves in the mud: two round ears, a big head, a round middle, and his arms and legs out.
func _make_hole(at: Vector3, facing: float) -> void:
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	var blobs: Array[Array] = [[0, -34, 19, 17], [-20, -46, 11, 11], [20, -46, 11, 11], [0, 2, 13, 20], [-19, -6, 10, 5], [19, -6, 10, 5], [-8, 28, 5, 15], [8, 28, 5, 15], [-9, 43, 7, 5], [9, 43, 7, 5]]
	for y in 128:
		for x in 128:
			var d := 9.0
			for b in blobs:
				d = minf(d, Vector2((x - 64 - float(b[0])) / float(b[2]), (y - 64 - float(b[1])) / float(b[3])).length())
			var rim := smoothstep(1.32, 1.12, d) * smoothstep(0.92, 1.05, d)   # pushed up round the edge
			var deep := smoothstep(1.04, 0.94, d)
			img.set_pixel(x, y, Color(0.12, 0.085, 0.06, 0.92 * deep) if deep > 0.02 else Color(0.62, 0.50, 0.36, 0.75 * rim))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.75, 1.75)
	quad.orientation = PlaneMesh.FACE_Y
	if _hole != null:
		_hole.queue_free()
	_hole = MeshInstance3D.new()
	_hole.mesh = quad
	_hole.material_override = quest._wet(ImageTexture.create_from_image(img))
	_hole.position = at + Vector3.UP * 0.04
	_hole.rotation.y = facing
	_hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hole)


# --- Evening ----------------------------------------------------------------------------------------------------------------------------------

## The light goes, and the cousins come out on the bridge to settle where he sleeps.
func _evening_falls(secs: float) -> void:
	dusk.turn("dusk", secs)
	cousins_wait()


func evening_falls() -> void:
	if not folk.quick:
		_evening_falls(9.0)


func cousins_wait() -> void:
	_put(folk.who("archduke"), MIDDLE + Vector2(-2.9, -0.7), MIDDLE + Vector2(0, -0.7), "argue")
	_put(folk.who("duchess"), MIDDLE + Vector2(2.9, -0.7), MIDDLE + Vector2(0, -0.7), "argue")


## A word with either of them settles it: he goes in the middle, and Tad comes for him. Then home, and the morning after.
func bedtime() -> void:
	folk.hush()
	if folk.quick:
		for id: String in ["dv_tad_whose_side", "dv_tad_fetches", "dv_tad_bed", "dv_tad_night_1", "dv_tad_floor", "dv_tad_shelf"]:
			await _say(id)
		_morning()
		return
	await _whose_side()
	await _fetches()
	await _bed()


func _deck(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, ground.stand(at, -INF) + up, at.y)


func _whose_side() -> void:
	var duke: Dictionary = folk.who("archduke")
	var lady: Dictionary = folk.who("duchess")
	await quest.fade(1.0, 0.35)
	cousins_wait()
	for n: Dictionary in [duke, lady]:
		n["faces"] = folk._pip
	_put_pip(LIE_AT, LIE_AT + Vector2(0, -1))
	var mid := _deck(MIDDLE, 1.0)
	_cut(mid + Vector3(0.3, 2.3, -6.2), mid + Vector3(-0.35, -0.2, 0.0))
	await quest.fade(0.0, 0.35)
	var it := _deck(LIE_AT)
	var act := func(text: String) -> void:
		if text.begins_with("My boats") or text.begins_with("I was just"):
			_cousin(duke)
		elif text.begins_with("I walked") or text.begins_with("And I've done"):
			_cousin(lady)
		elif text.begins_with("Then I thank") or text.begins_with("It's getting dark") or text.begins_with("I'll give him"):
			folk.alone = false
			_cut(mid + Vector3(0.3, 2.3, -6.2), mid + Vector3(-0.35, -0.2, 0.0))
		elif text.begins_with("You're both") or text.begins_with("I'll go in"):
			_on_pip(0.3)
		elif text.begins_with("(He lies down"):
			folk.alone = false
			_turn(LIE_AT + Vector2(0, 1))
			_lie(true, 1.0)
			_cut(it + Vector3(1.5, 2.3, -3.6), it + Vector3(0, 0.5, -0.2))
		elif text.begins_with("On the floor"):
			_cut(it + Vector3(1.7, 1.1, -1.3), it + Vector3(0.1, 0.55, -0.4))
		elif text.begins_with("...Who are"):
			_back_to_it()
			folk.alone = false
			_cut(it + Vector3(1.7, 1.1, -1.3), it + Vector3(0.1, 0.55, -0.4))
		elif text.begins_with("It's got a view"):
			folk.alone = true
			_cut(it + Vector3(0.4, 1.9, -6.3), it + Vector3(0.0, 1.6, 3.0))
	await _say("dv_tad_whose_side", act, func(box: DialogueBox) -> void:
		box.beats[box.line_with("Wherever the game")] = _to_us.bind(it + Vector3(0.12, 1.75, -0.45), it + Vector3(0.0, 0.25, -0.62), false))
	_back_to_it()
	for n: Dictionary in [duke, lady]:
		n.erase("faces")
	folk.alone = false


## One of the cousins, saying thank you.
func _cousin(n: Dictionary) -> void:
	var body: Node3D = n["body"]
	_face_of(body.position, body.rotation.y, 1.25 if n["id"] == "archduke" else 0.95, 0.35, 2.6)


func _fetches() -> void:
	await quest.fade(1.0, 0.6)
	for id: String in ["archduke", "duchess"]:
		quest._send_home(folk.who(id))
	dusk.turn("night")
	dusk.turn("dusk")
	_lie(true, 0.01, true)
	var it := _deck(LIE_AT)
	var from := LIE_AT + Vector2(-5.4, -1.0)
	var to := LIE_AT + Vector2(-1.35, -0.75)
	var n := him()
	_put(n, from, to)
	_cut(it + Vector3(2.5, 1.15, -2.4), it + Vector3(-0.9, 0.8, -0.3))
	folk.alone = false
	await quest._wait(0.5)
	await quest.fade(0.0, 0.6)
	var walk := PackedVector3Array()
	for i in 8:
		walk.append(_deck(from.lerp(to, i / 7.0)))
	n["hurry"] = true
	folk.send(n, walk, atan2(LIE_AT.x - to.x, LIE_AT.y - 0.5 - to.y), TownFolk.STAND, 1.5)
	await quest._wait(2.9)
	# he doesn't say so straight away
	_on_tad(-0.35, 2.0, 1.5)
	_tad_body().look_at_spot(it + Vector3(0.0, 0.3, -0.5), 0.9)
	if await _linger(2.6):
		_cut(it + Vector3(1.1, 1.35, -1.6), it + Vector3(0.0, 0.5, -0.45))
		await _linger(2.2, 0.06)
	_tad_body().look(Vector3.ZERO, 0.6)
	_cut(it + Vector3(2.5, 1.15, -2.4), it + Vector3(-0.9, 0.8, -0.3))
	folk.alone = false
	var act := func(text: String) -> void:
		if text.begins_with("I'm resting") or text.begins_with("Only underneath"):
			_cut(it + Vector3(1.1, 1.35, -1.6), it + Vector3(0.0, 0.5, -0.45))
		elif text.begins_with("So I see") or text.begins_with("I've finished"):
			_on_tad(-0.5)
		elif text.begins_with("Is it a good"):
			_lie(false, 0.6)
			_turn(to, 0.6)
			_tad_body().look_at_spot(it + Vector3.UP * 0.9, 0.6)
			_cut(it + Vector3(2.3, 1.3, -2.2), it + Vector3(-0.7, 0.9, -0.3))
		elif text.begins_with("I believe"):
			_on_tad(0.55, 2.0, 1.45)   # not from where Pip stands: the camera would step round him
	await _say("dv_tad_fetches", act, func(box: DialogueBox) -> void:
		box.beats[box.line_with("I've finished that")] = _tad_sighs.bind(-0.4))
	_tad_body().look(Vector3.ZERO, 0.1)
	n.erase("hurry")
	await quest.fade(1.0, 0.8)


func _bed() -> void:
	folk.alone = false
	_lie(false, 0.01)
	var room := TadBedtime.new()
	add_child(room)
	await get_tree().process_frame
	quest.fade(0.0, 0.8)
	await room.happens(self)
	await quest.fade(1.0, 1.2)
	room.queue_free()
	await _outside()
	await _indoors_with(TadSecondNight.first_morning)
	_morning()
	await _wakes()


## One of TadSecondNight's scenes, from black to black.
func _indoors_with(scene: Callable) -> void:
	var room := TadSecondNight.new()
	room.scene = scene
	add_child(room)
	await get_tree().process_frame
	quest.fade(0.0, 0.8)
	await room.happens(self)
	await quest.fade(1.0, 1.0)
	room.queue_free()


# --- The later evenings ---------------------------------------------------------------------------------------------------------------

## A word with Tad at his door, or the door itself: he hears about the day, and then it is supper whenever Pip likes.
func supper_time() -> void:
	for day in TidesendDays.days():
		if QuestLog.passes(day["over"]) and not heard(day["door"]):   # one done before he had a bed is still news
			await _say(day["door"], Callable(), func(box: DialogueBox) -> void:
				if day["door"] == "dv_tad_barge":
					box.beats[box.line_with("I was only")] = _looks_up_the_road)
	var night := TidesendDays.tonight(heard)
	folk.alone = false
	if folk.quick:
		await _say("dv_tad_supper_ready")
		for id: String in TadSecondNight.EVENING + TadSecondNight.MORNING if night["staged"] == "bed" else [TidesendDays.supper(night), "dv_tad_checking", night["late"]].filter(func(t: String) -> bool: return t != ""):
			if not (id == "dv_tad_shelf" and heard(id)) and (id != "dv_tad_ceiling" or GameState.get_flag("room_visitor_bonked") == true):
				await _say(id)
		_morning()
		return
	_tad_body().look(Vector3.ZERO, 0.3)
	folk.frame_two(him()["pos"], him())
	if not await folk.ask("dv_tad_supper_ready", "Go in", "Not yet"):
		return
	await quest.fade(1.0, 0.6)
	dusk.turn("night")
	if night["staged"] == "bed":
		await _indoors_with(TadSecondNight.second_night)
		await _indoors_with(TadSecondNight.second_morning)
	else:
		await _indoors_with(TadSecondNight.later_night.bind(TidesendDays.supper(night)))
		if night["late"] != "":
			await _outside(night["late"])
	_wait_up(false)
	_morning()
	await _wakes()


## Was he watching? He has a look at the road, and not at Pip.
func _looks_up_the_road() -> void:
	_moves(TownFolk.STAND)
	_on_tad(0.3, 2.0, 1.5)
	_tad_body().look(Vector3(-0.8, 0.12, 0.6), 0.8)
	if await _linger(1.8, 0.04):
		_tad_body().look_at_spot(folk._pip.global_position + Vector3.UP * 0.8, 0.9)
		await _linger(1.3, 0.05)


## The last picture of the day: his boat, dark mud, and one lit window. They can still be heard.
func _outside(talk := "dv_tad_night_1") -> void:
	dusk.turn("night")
	var hut: KartHut = (town.get("race") as KartTown)._hut
	_window(true)
	var pane := hut.global_transform * KartHut.WINDOW
	_put_pip(Vector2(24, 226), Vector2(0, 226))
	(town.get("pip") as Node3D).visible = false
	folk.alone = true
	him()["gone"] = true
	var out_way := hut.global_basis.z
	var eye := pane + out_way * 8.0 - hut.global_basis.x * 1.0 + Vector3.UP * 0.2
	_film(eye, pane + hut.global_basis.x * 2.0 + Vector3.DOWN * 0.1, 50.0)
	var kept_out: Array[Dictionary] = []   # a villager out for a stroll stood right in front of the lit window
	for n in folk.folk:
		if not n.has("gone") and (n["pos"] as Vector3).distance_to(pane) < 12.0:
			n["gone"] = true
			kept_out.append(n)
	folk.posy.visible = false   # and so did her cart (the user, 2026-12-31)
	var posy_there := not folk.who("posy").has("gone")
	folk.who("posy")["gone"] = true
	quest.fade(0.0, 1.6)
	await quest._wait(1.8)
	folk.view = [eye, pane] as Array[Vector3]   # for the quiet: `film` is what the camera follows
	await _say(talk, Callable(), func(box: DialogueBox) -> void:
		if talk != "dv_tad_night_1":
			return
		box.beats[box.line_with("I can't remember")] = _linger.bind(1.8, 0.0)
		box.beats[box.line_with("Then I'll sit")] = _linger.bind(3.2, 0.0))
	folk.view = []
	await quest._wait(2.6)
	await quest.fade(1.0, 1.4)
	folk.film = []
	folk.alone = false
	for n in kept_out:
		n.erase("gone")
	folk.posy.visible = true
	if posy_there:
		folk.who("posy").erase("gone")
	_window(false)
	(town.get("pip") as Node3D).visible = true


## A new day, outside Tad's door. Something has been to the winch house in the night (dv_morning_after).
func _morning() -> void:
	quest._old = true
	TidesendDays.sleep()
	if folk.quick:
		return
	dusk.turn(hour_now())
	him().erase("gone")
	quest._send_home(him())
	out = true
	var hut: KartHut = (town.get("race") as KartTown)._hut
	var way := hut._out
	_put_pip(hut._at + way * 1.4, hut._at + way * 6.0)
	folk.view = []
	town.set("_yaw", atan2(-way.y, way.x) + 0.5)   # along the hull, not from inside it
	town.call("_follow", 1.0, true)
	quest._show()
	quest.keep()


## Pip comes out of the dark doorway into the new day, and has a yawn and a stretch.
func _wakes() -> void:
	var hut: KartHut = (town.get("race") as KartTown)._hut
	var pip: TownWalker = town.get("pip")
	var anim: AnimationPlayer = town.get("_anim")
	var model := anim.get_parent() as Node3D
	var held: bool = folk.talking
	folk.talking = true   # his feet are ours until he has finished
	var end := pip.position
	var start := hut.global_transform * KartHut.DOORWAY
	start.y = end.y
	var way := end - start
	way.y = 0.0
	pip.put(start)
	_turn(Vector2(end.x + way.x, end.z + way.z))
	var dark := StandardMaterial3D.new()   # the inside of the boat, still on him
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color.BLACK
	var had := {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		had[part] = part.material_overlay
		part.material_overlay = dark
	var side := hut.global_basis.x
	_film(end + hut.global_basis.z * 4.6 + side * 1.6 + Vector3.UP * 1.7, start.lerp(end, 0.6) + Vector3.UP * 0.8, 40.0)
	quest.fade(0.0, 1.2)
	await quest._wait(0.6)
	town.set("_gait", "pip_idle")
	var pace := way.length() / 1.8
	anim.play("pip_walk")
	anim.speed_scale = PipLoops.pace("pip_walk", pace / model.global_basis.get_scale().x)
	var walk := create_tween().set_parallel()
	walk.tween_property(pip, "position", end, 1.8)
	walk.tween_property(dark, "albedo_color:a", 0.0, 1.3).set_delay(0.4)
	await walk.finished
	for part: MeshInstance3D in had:
		part.material_overlay = had[part]
	pip.put(end)
	anim.speed_scale = 1.0
	anim.play("pip_idle")
	_face.fidgets = true
	_face.wander = true
	await quest._wait(0.4)
	_face.yawn()
	await quest._wait(2.9)
	folk.film = []
	folk.talking = held
	town.call("_follow", 1.0, true)


func race_day(on: bool) -> void:
	if _hole != null:
		_hole.visible = not on
	if plane != null:
		plane.visible = not on


## Everything about him as it was before he ever came, for a check.
func wipe() -> void:
	forget()
	out = false
	_had_one = false
	_last = ""
	him()["gone"] = true
	dusk.turn("day")
	_no_plane()


## He isn't home before he has met Pip, however often Pip talks to him he only tells one new thing a visit, and nothing comes before its time.
func check(ok: Callable) -> void:
	var race := town.get("race") as KartTown
	var races := race.memory.races
	race.memory.races = 0
	quest._wipe()
	folk.heard["dv_tad_flypast"] = 1
	_process(0.0)
	ok.call(not out and him().has("gone") and not race.garage_open(), "straight after the flypast he isn't by his boat, and the garage is shut")
	folk.heard["dv_tad"] = 1
	folk.heard["dv_tad_measure"] = 1
	_comes_home()
	ok.call(race.garage_open(), "once he has landed and flown back, the garage is open")
	var steps: Array[Array] = [
			["the empty harbour", func() -> void: quest.drained = true, ["dv_tad_1"]],
			["the tide in", func() -> void: quest.flooded = true, ["dv_tad_5"]],
			["the murk", func() -> void: quest.held = true, ["dv_tad_murk"]],
			["the evening", func() -> void: quest.done = true, ["dv_tad_evening"]],
			["the morning", func() -> void: folk.heard["dv_tad_bed"] = 1, ["dv_tad_after"]],
			["the sign", func() -> void: quest.sign_said = "x", ["dv_tad_6"]],
			["the washing", func() -> void: quest.washed = 1, ["dv_tad_4"]],
			["a race", func() -> void: race.memory.races = 1, ["dv_tad_7"]],
			["nothing more", func() -> void: pass, ["dv_tad_3"]]]
	var wrong := PackedStringArray()
	for s in steps:
		(s[1] as Callable).call()
		_had_one = false
		var from := folk.said.size()
		for i in 6:   # spamming him
			await folk.talk(him())
		var got := folk.said.slice(from)
		if got.any(func(id: String) -> bool: return id != s[2][0]):
			wrong.append("%s: %s" % [s[0], got])
	ok.call(wrong.is_empty(), "six words with him at each step of the story give one new talk, the right one. %s" % ", ".join(wrong))
	race.memory.races = races
