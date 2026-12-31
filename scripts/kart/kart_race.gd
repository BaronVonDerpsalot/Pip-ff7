class_name KartRace
extends KartGame
## A whole race (THE-357): the test drive's three laps with three rivals on the road, a short cut over the harbour floor,
## and the tide coming in over it when the first kart starts the last lap. Who races and what they say is
## data/kart/<course>_race.json; how a rival thinks is KartDriver; what they remember is KartMemory. The driving is still
## KartBody's, untouched, apart from the held drift (`trick`), which is a switch. The host (KartTown) lends the town.

const GRID := 3.4            ## metres between one kart on the grid and the next
const HOLD_BACK := 2.4       ## seconds on the grid before the lights, for somebody to say something
const WIDE := 1.25           ## two karts nearer than this are touching
const HARD := 1.6            ## metres a second into each other that counts as a hit
const WASH := 1.7            ## seconds to be carried back to the road
const DEEP := 0.34           ## metres of water over the short cut that floats a kart
const SWAP_WORDS := 5.6      ## seconds of the long line on the grid
const QUIET := 3.2           ## seconds between one remark and the next

class Racer:
	var id := ""
	var called := ""
	var side := ""            ## "archduke" or "duchess"
	var colour := Color.WHITE
	var who := {}
	var body: KartBody
	var model: KartModel
	var driver: KartDriver    ## nobody, for the player
	var gone := 0.0           ## metres round since the lights
	var ended := 0.0          ## the time it finished in
	var washing := 0.0
	var from := Vector3.ZERO
	var to_s := 0.0
	var sore := 0.0           ## seconds until another hit counts
	var engine: AudioStreamPlayer3D
	var dust: CPUParticles3D
	var place := 0

## Set before `enter`.
var town_ground := Callable()       ## (x, z) -> height, with the tide out and the gate down
var tide := Callable()              ## (delta) -> how high the water is now
var turn_tide := Callable()         ## (to, at once): "low" or "high"
var cut_paint: Material
var plan := "turn"                  ## "low" and "high" keep the tide where it is, for tests
var auto_who := {}                  ## how the autopilot drives, for tests
var memory: KartMemory
var build := {}                     ## the kart Pip drives (KartParts); {} is the one he last built

signal finished_race       ## the card is up and somebody has won
var cast := {}
var racers: Array[Racer] = []       ## Pip first
var level := -0.9
var rung := false                   ## the bell has gone
var washed := 0                     ## how often anybody has been, this race
var order: Array[Racer] = []
var _rng := RandomNumberGenerator.new()
var _quiet := 0.0
var _hits := {}
var _tide_due := 0.0
var _place_label: Label
var _map: KartMap
var _talk: Label
var _won_label: Label         ## what he has won for the garage
var _talk_left := 0.0
## The rivals' share of their pace as the racing opens up (docs/plans/tidesend-racing.md).
const FOR_FUN := 0.86        ## a race for fun, for good: steering alone wins it
const IT_COUNTS := 0.94      ## for a cousin, before the hop
const PRACTISED := 0.98      ## for a cousin, once he can hop: his own side's driver
const HOPELESS := 1.35       ## and the other side's: they have practised, and only Tad can help now
const NEVER_LET := 1.2       ## times that again while Pip is anywhere near them, so that no good driving gets him past (the user, 2026-12-31)
const NEAR := 14.0           ## metres in front of him that counts as near
var tad_home := false        ## there is a Tad at home to have watched
const NO_SIDE := Color(0.73, 0.70, 0.64)   ## the flag of somebody racing for nobody
var _charge_fill: ColorRect
var _charge_was := 0


func _lay() -> void:
	cast = JSON.parse_string(FileAccess.get_file_as_string(KartCourse.FOLDER + course_id + "_race.json"))
	if memory == null:
		memory = KartMemory.recall()
	if build.is_empty():
		build = KartParts.build()
	kart.build = build
	KartParts.fit(body, build)
	racers[0].colour = Color(String(cast["pip_colour"]))
	racers[0].side = memory.side if cast["sides"].has(memory.side) else ""   # "": racing for fun
	course.lay(town_ground)
	course.cut.lay(town_ground)


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	_rng.randomize()
	var pip := Racer.new()
	pip.id = "pip"
	pip.called = "Pip"
	pip.body = body
	pip.model = kart
	racers.append(pip)
	super(p_host, p_anchor)
	kart.fly(side_colour(pip.side))
	add_child(KartMusic.new(self))


func side_colour(side: String) -> Color:
	return Color(String(cast["sides"][side]["colour"])) if cast["sides"].has(side) else NO_SIDE


## On the same side. In a race for fun Pip has none, and nor has whoever makes up the numbers.
static func mates(a: String, b: String) -> bool:
	return a != "" and a == b


## The side a rival drives for: its own, or whichever one Pip turned down.
func _side_of(who: Dictionary) -> String:
	if who["side"] != "other":
		return who["side"]
	if racers[0].side == "":
		return ""
	for side: String in cast["sides"]:
		if side != racers[0].side:
			return side
	return ""


func _add_rivals() -> void:
	for who: Dictionary in cast["rivals"]:
		var r := Racer.new()
		r.id = who["id"]
		r.called = who["name"]
		r.side = _side_of(who)
		r.colour = side_colour(r.side)
		r.who = who
		r.body = KartBody.new()
		r.body.trick = who.get("drifts", false)
		r.model = KartModel.new()
		r.model.colour = r.colour
		r.model.driver = who
		r.model.hat = cast["sides"][r.side]["hat"] if r.side != "" else ""
		r.model.build = _parts_of(who)
		KartParts.fit(r.body, r.model.build)
		add_child(r.model)
		r.model.fly(r.colour)
		r.driver = KartDriver.new(r.body, who, _rng.randi())
		r.body.bumped.connect(r.model.thump)
		r.engine = AudioStreamPlayer3D.new()
		r.engine.stream = _engine.stream
		r.engine.bus = _engine.bus
		r.engine.unit_size = 5.0
		r.engine.max_distance = 38.0
		r.engine.volume_db = -5.0
		r.model.add_child(r.engine)
		r.dust = dust()
		r.model.add_child(r.dust)
		r.engine.play(_rng.randf() * 0.4)
		racers.append(r)


## What a rival's kart is built from: the red kart's parts but for its own ("kart"), until Pip has won them. No colour: that is its side's.
func _parts_of(who: Dictionary) -> Dictionary:
	var out := KartParts.RED.duplicate()
	out.erase("colour")
	var own: Dictionary = who.get("kart", {})
	for kind: String in own:
		if not KartParts.owns(KartParts.part(kind, own[kind])):
			out[kind] = own[kind]
	return out


func begin() -> void:
	if racers.size() == 1:
		_add_rivals()
		_stage.cut_floor(cut_paint)
		body.let_go.connect(_let_go)
		_build_more_hud()
	super()
	rung = false
	washed = 0
	_hits = {}
	_quiet = 0.0
	order.clear()
	_talk.position.y = 312.0
	body.trick = memory.trick and not MinigameAssist.easy() and drifts
	body.holds_line = body.trick
	body.builds = farts
	body.can_drift = drifts
	for r in racers:
		if r.driver != null:
			r.body.can_drift = drifts
	turn_tide.call("high" if plan == "high" else "low", true)
	level = tide.call(0.0)
	_mouth()
	# Pip starts at the back: there is somebody to catch from the first bend
	for i in racers.size():
		var r := racers[(i + 1) % racers.size()]
		var back := 2.5 + GRID * i
		r.body.course = course
		r.body.place(course.start - back, 1.7 if i % 2 == 0 else -1.7)
		r.body.tank = 0.5
		r.gone = -back
		r.ended = 0.0
		r.washing = 0.0
		r.sore = 0.0
		if r.driver != null:
			r.driver.grudge = mini(int(memory.hits.get(r.id, 0)), 3) if not mates(r.side, racers[0].side) else 0
			if r.who.get("side", "") == "other" and racers[0].side != "":
				r.model.change_hat(cast["sides"][racers[0].side]["hat"], 2.6)
			r.driver.aim = r.body.u
			r.driver.slipping = 0.0
		_show(r, 0.0)
	_gone = racers[0].gone
	_count = COUNT_SECONDS + HOLD_BACK
	_cam_yaw = body.heading
	_places()
	_film(0.0)
	_first_words()


func _bot_boost() -> String:
	return String(auto_who.get("boost", "small"))


func rival_share() -> float:
	if racers[0].side == "":
		return FOR_FUN
	return IT_COUNTS if not drifts else PRACTISED if not farts else 1.0


## His cousin's opponents once they've practised and before Tad fits the engine (the user, 2026-12-29: that race
## should be hopeless): flat out, never easing off for him, on easy too.
func pace_of(r: Racer, lead: float, easy: bool) -> float:
	if hopeless_for(r):
		return float(r.who.get("pace", 1.0)) * HOPELESS * (NEVER_LET if lead < NEAR else 1.0)
	return r.driver.pace(lead, easy) * rival_share()


func hopeless_for(r: Racer) -> bool:
	return racers[0].side != "" and drifts and not farts and not mates(r.side, racers[0].side)


## On the grid: whoever changes sides explains himself when Pip has, or else somebody with a score to settle, or anybody.
func _first_words() -> void:
	var me := racers[0]
	if me.side != "" and memory.told != me.side:
		for r: Racer in racers.slice(1):
			if r.who["lines"].has("swaps"):
				_quiet = SWAP_WORDS
				var words := String(r.who["lines"]["swaps"]).format({"his": cast["sides"][me.side]["name"], "theirs": cast["sides"][r.side]["name"]})
				_note("%s: %s" % [r.called, words], r.colour.lightened(0.45))
				_talk_left = SWAP_WORDS
				return
	var sorest: Racer = null
	for r: Racer in racers.slice(1):
		if r.driver.grudge > 0 and (sorest == null or r.driver.grudge > sorest.driver.grudge):
			sorest = r
	if sorest != null:
		_remark(sorest, "grudge", true)
		return
	var any: Racer = racers[1 + _rng.randi() % (racers.size() - 1)]
	var called := "grid_fun" if me.side == "" else "grid_fart" if farts else "grid_hop" if drifts else "grid"
	_remark(any, "mate_grid" if mates(any.side, me.side) else called, true)


func _process(delta: float) -> void:
	super(delta)
	if state == State.DONE:
		var left := minf(delta, 0.25)
		while left > 0.0:
			var dt := minf(left, 1.0 / 60.0)
			_others(dt)
			left -= dt
	for r: Racer in racers.slice(1):
		_show(r, delta)
	if racers[0].washing > 0.0:
		_carry(racers[0])
	for r: Racer in racers.slice(1):
		r.engine.pitch_scale = 0.55 + absf(r.body.speed) / KartBody.TOP * 1.05
		r.dust.emitting = absf(r.body.speed) > 2.0 and r.washing <= 0.0 and not r.body.airborne
	_talk_left -= delta
	_talk.modulate.a = clampf(_talk_left * 3.0, 0.0, 1.0)


func _hands() -> Dictionary:
	if autopilot:
		var me := racers[0]
		if me.driver == null:
			me.driver = KartDriver.new(body, auto_who, 5)
		me.driver.takes_cut = auto_who.get("cut", "never") == "always"
		var asked: Dictionary = me.driver.think(1.0 / 60.0, _seen_by(me), 0.0)
		asked["hold"] = _bot_holds()
		return asked
	var h := super()
	if MinigameAssist.easy() and state == State.RACE:   # a hand on the wheel, towards the road
		h["steer"] = clampf(lerpf(float(h["steer"]), float(body.bot()["steer"]), 0.4), -1.0, 1.0)
	return h


func _race(dt: float, hands: Dictionary) -> void:
	var me := racers[0]
	_wet(me)
	if me.washing > 0.0:
		_wash(me, dt)
		time += dt
		lap_time += dt
		_say_left -= dt
		if _say_left <= 0.0:
			_hud_big.text = ""
	else:
		super(dt, hands)
		if state != State.RACE:
			return   # that was the line
	me.gone = _gone
	_others(dt)
	if state != State.RACE:
		return
	_charge()
	_places()


## Everybody but Pip, then who has run into whom, then the water.
func _others(dt: float) -> void:
	_quiet -= dt
	var easy := MinigameAssist.easy()
	var best_gone := racers[0].gone
	for r: Racer in racers.slice(1):
		r.sore -= dt
		_wet(r)
		if r.washing > 0.0:
			_wash(r, dt)
			continue
		var lead := r.gone - racers[0].gone
		r.driver.takes_cut = _would_cut(r, lead) and not hopeless_for(r)   # no ducking, and no washing, when they mustn't lose
		r.driver.careful = hopeless_for(r)
		var h := r.driver.think(dt, _seen_by(r), lead)
		if r.driver.just_slipped and absf(lead) < 30.0:
			_remark(r, "slips")
		r.driver.steer = move_toward(r.driver.steer, h["steer"], dt * 7.0)
		if h["fart"] and farts:
			r.body.fart()
		r.body.pace *= pace_of(r, lead, easy) if r.ended <= 0.0 else 0.6
		var before := r.body.course.round_at(r.body.s)
		r.body.step(dt, h["go"], h["brake"], r.driver.steer, h["drift"])
		r.gone += wrapf(r.body.course.round_at(r.body.s) - before, -course.length * 0.5, course.length * 0.5)
		if r.ended <= 0.0 and r.gone >= course.length * course.laps:
			r.ended = time
			order.append(r)
		best_gone = maxf(best_gone, r.gone)
	_bangs()
	if plan == "turn" and not rung and state == State.RACE and best_gone >= course.length * (course.laps - 1):
		_ring()
	_tide_due += dt
	if _tide_due >= 1.0 / 30.0:
		level = tide.call(_tide_due)
		_tide_due = 0.0
		_mouth()


func _seen_by(r: Racer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in racers:
		if o != r and o.washing <= 0.0:
			var gap := wrapf(o.body.course.round_at(o.body.s) - r.body.course.round_at(r.body.s), -course.length * 0.5, course.length * 0.5)
			if absf(gap) < 14.0:
				out.append({"body": o.body, "ahead": gap, "pip": o == racers[0], "mate": mates(o.side, r.side)})
	return out


func _would_cut(r: Racer, lead: float) -> bool:
	match String(r.who.get("cut", "never")):
		"always": return true
		"behind": return lead < -4.0 and not rung
	return false


# --- The tide ---------------------------------------------------------------------------------------------------------------

func _ring() -> void:
	rung = true
	turn_tide.call("high", false)
	_say("The bell!")
	_note(String(cast["say"]["bell"]).trim_prefix("The bell! "), Color("ffe9b0"))


## The short cut is boarded up once the water is over it. Whoever is already on it may still make it.
func _mouth() -> void:
	var lane := course.cut
	var now := level < lane.surface(lane.length * 0.55, 0.0) + 0.05
	if now != lane.open or _stage._shut.visible == now:
		lane.open = now
		_stage.shut_cut(not now)


func _depth(r: Racer) -> float:
	if r.body.course.main == null:
		return -1.0
	return level - r.body.course.surface(r.body.s, r.body.u)


## What the floor under it does to a kart, and the water taking it.
func _wet(r: Racer) -> void:
	r.body.pace = 1.0
	r.body.hold = 1.0
	if r.washing > 0.0 or r.body.course.main == null:
		return
	if r.body.course.surface(r.body.s, r.body.u) < TownGround.LAND - 0.7:
		r.body.pace = float(cast["mud"]["pace"])
		r.body.hold = float(cast["mud"]["hold"])
	var deep := _depth(r)
	if deep > 0.0:
		r.body.pace *= lerpf(1.0, 0.72, clampf(deep / DEEP, 0.0, 1.0))
	if deep > DEEP:
		washed += 1
		r.washing = WASH
		r.from = Vector3(r.body.pos.x, r.body.y, r.body.pos.y)
		r.to_s = r.body.course.main_s(r.body.s)
		if r == racers[0]:
			_say("Washed out!")
			_sound(_loop_noise(), -8.0, 0.8)
			Feel.rumble(&"hurt")
		else:
			_remark(r, "wet")


## Carried over the water to the road beside where it was, and set down going the right way.
func _wash(r: Racer, dt: float) -> void:
	r.washing -= dt
	if r.washing > 0.0:
		return
	r.washing = 0.0
	r.body.course = course
	r.body.place(r.to_s, 0.0)
	r.body.speed = 7.0
	var at := r.body.course.from_start(r.to_s)
	var laps_done := floorf((r.gone + course.length * 0.5 - at) / course.length)
	r.gone = laps_done * course.length + at
	if r == racers[0]:
		_gone = r.gone
	else:
		r.driver.aim = 0.0


func _carry(r: Racer) -> void:
	var k := 1.0 - r.washing / WASH
	var to := course.point(r.to_s)
	var at := r.from.lerp(Vector3(to.x, course.surface(r.to_s, 0.0), to.y), smoothstep(0.1, 1.0, k))
	at.y = maxf(maxf(at.y, level + 0.05), lerpf(level, at.y, k)) + sin(k * PI) * 1.1
	r.model.position = at
	r.model.rotation = Vector3(sin(k * 14.0) * 0.2, k * TAU, cos(k * 11.0) * 0.2)
	if r == racers[0]:
		body.pos = Vector2(at.x, at.z)   # the camera goes with him
		body.y = at.y


# --- Bumping ------------------------------------------------------------------------------------------------------------------

func _bangs() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			if a.washing > 0.0 or b.washing > 0.0:
				continue
			var apart := b.body.pos - a.body.pos
			var d := apart.length()
			if d > WIDE or d < 0.001 or absf(a.body.y - b.body.y) > 1.0:
				continue
			var way := apart / d
			var va := Vector2(sin(a.body.slide), cos(a.body.slide)) * a.body.speed + a.body.shove
			var vb := Vector2(sin(b.body.slide), cos(b.body.slide)) * b.body.speed + b.body.shove
			var into := va.dot(way)
			var back := -vb.dot(way)
			var hard := into + back
			# the heavier one is moved less: a half each when they weigh the same
			var gives := b.body.weight / (a.body.weight + b.body.weight)
			a.body.pos -= way * (WIDE - d) * gives
			b.body.pos += way * (WIDE - d) * (1.0 - gives)
			if hard > 0.0:
				# sideways it pushes them apart; along the road the one behind gives some of its speed to the one in front
				_knock(a.body, -way, hard, 2.0 * gives)
				_knock(b.body, way, hard, 2.0 * (1.0 - gives))
			a.body.find()
			b.body.find()
			if hard > HARD and maxf(a.sore, b.sore) <= 0.0:
				_hit(a, b, into >= back, clampf(hard / 6.0, 0.15, 1.0))


func _knock(k: KartBody, way: Vector2, hard: float, share: float) -> void:
	var fore := Vector2(sin(k.slide), cos(k.slide))
	var along := way.dot(fore)
	k.speed += along * hard * 0.45 * share
	k.shove += (way - fore * along) * minf(hard, 6.0) * 0.75 * share
	k.shove = k.shove.limit_length(5.0)


func _hit(a: Racer, b: Racer, a_did: bool, hard: float) -> void:
	a.sore = 1.2
	b.sore = 1.2
	a.model.thump(hard)
	b.model.thump(hard)
	if a != racers[0]:
		return
	_shake = maxf(_shake, hard * 0.18)
	_sound(_tone(120.0, 0.14), linear_to_db(hard) - 4.0)
	Feel.rumble(&"hit", clampf(hard + 0.2, 0.3, 1.0))
	if a_did:
		_hits[b.id] = int(_hits.get(b.id, 0)) + 1
		if not mates(a.side, b.side):
			b.driver.grudge = mini(b.driver.grudge + 1, 3)
		_remark(b, "mate_hit" if mates(a.side, b.side) else "hit")
	else:
		b.driver.grudge = maxi(b.driver.grudge - 1, 0)   # that's one back
		if not mates(a.side, b.side):
			_remark(b, "hits")


# --- The held drift -------------------------------------------------------------------------------------------------------------

func _charge() -> void:
	var now := body.charge_level() if body.trick and body.drift != 0 else 0
	if now > _charge_was:
		_sound(_tone(520.0 if now == 1 else 780.0, 0.16), -12.0)
		Feel.rumble(&"tick")
	_charge_was = now
	var colour: Color = [Color(0.93, 0.9, 0.84, 0.6), Color(1.0, 0.8, 0.2, 0.8), Color(0.45, 0.85, 0.25, 0.9)][now]
	for p in _smoke:
		((p.mesh as SphereMesh).material as StandardMaterial3D).albedo_color = colour
	_scrub.pitch_scale = 1.0 + body.charge * 0.45
	_charge_fill.size.x = 396.0 * clampf(body.charge / KartBody.FULL_AT, 0.0, 1.0) if body.drift != 0 and body.trick else 0.0
	_charge_fill.color = Color(colour, 1.0)


func _let_go(push: int) -> void:
	if farts:
		_parp()
	else:
		_sound(_tone(300.0 + 120.0 * push, 0.15), -10.0)
	if push == 2:
		_say("Big one!")


# --- Who is where, and what they say ----------------------------------------------------------------------------------------------

func _places() -> void:
	var by := racers.duplicate()
	by.sort_custom(func(a: Racer, b: Racer) -> bool:
		if (a.ended > 0.0) != (b.ended > 0.0):
			return a.ended > 0.0
		return a.ended < b.ended if a.ended > 0.0 else a.gone > b.gone)
	var me := racers[0]
	for i in by.size():
		var r: Racer = by[i]
		if r != me and me.place > 0 and r.place > 0 and state == State.RACE and time > 5.0 and absf(r.gone - me.gone) < 6.0:
			var was_ahead := r.place < me.place
			var is_ahead := i < by.find(me)
			if was_ahead != is_ahead and (is_ahead or not mates(r.side, me.side)):
				_remark(r, "passes" if is_ahead else "passed")
	for i in by.size():
		by[i].place = i + 1
	_place_label.text = BarrowRace.ordinal(me.place)
	_map.queue_redraw()


func _remark(r: Racer, what: String, at_once := false) -> void:
	if _quiet > 0.0 and not at_once:
		return
	_quiet = QUIET + 1.4
	_note("%s: %s" % [r.called, r.who["lines"][what]], r.colour.lightened(0.45))


func _note(words: String, colour: Color) -> void:
	_talk.text = words
	_talk.add_theme_color_override("font_color", colour)
	_talk_left = QUIET


func _show(r: Racer, delta: float) -> void:
	if r.washing > 0.0:
		_carry(r)
		return
	var b := r.body
	var tilt := atan2(_under(b, 0.7) - _under(b, -0.7), 1.4)
	r.model.follow(b, r.driver.steer if r.driver != null else _steer, _under(b, 0.0), tilt, delta)


func _under(b: KartBody, ahead: float) -> float:
	var here := b.course.locate(b.pos + b.forward() * ahead, b.s)
	return b.course.surface(here.x, here.y)


func _finish() -> void:
	var me := racers[0]
	me.ended = time
	me.gone = _gone
	_places()
	super()
	_place_label.text = ""
	_talk_left = 0.0
	if me.side != "":   # a race for fun puts nobody's flag up
		memory.champion = "pip" if me.place == 1 else order[0].id
		memory.flags = (racers.filter(func(r: Racer) -> bool: return r.place == 1)[0] as Racer).side
		memory.told = me.side   # here, since the grid is laid out twice before the first race
	memory.races += 1
	memory.sided += 1 if me.side != "" else 0
	memory.wins += 1 if me.place == 1 else 0
	memory.hits = _hits.duplicate()
	var quick: float = lap_times.min()
	var record := memory.best_lap <= 0.0 or quick < memory.best_lap
	if record:
		memory.best_lap = quick
	memory.keep()
	Levels.earn_once("race_first", "xp_race")
	if me.place == 1:
		Levels.earn_once("race_first_win", "xp_race_won")
	var beaten := racers.slice(1).filter(func(r: Racer) -> bool: return r.place > me.place).map(func(r: Racer) -> String: return r.id)
	var won := KartParts.from_race(me.place == 1, beaten)
	_won_label.text = "For the garage: %s" % KartParts.names(won) if not won.is_empty() and KartTown.garage_known() else ""
	finished_race.emit()
	_card_title.text = "You won!" if me.place == 1 else "You came %s" % BarrowRace.ordinal(me.place)
	var rows := PackedStringArray()
	var by := racers.duplicate()
	by.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
	for r: Racer in by:
		rows.append("%s  %s%s" % [BarrowRace.ordinal(r.place), r.called, "   " + clock(r.ended) if r.ended > 0.0 else ""])
	_card_body.text = "%s\n%s\n\nBest lap %s%s\n%s" % ["\n".join(rows), cast["sides"][memory.flags]["wins"] if me.side != "" else String(cast["say"]["fun_done"]), clock(quick), ", your quickest yet" if record else "", frame_words(frames, draws)]
	if tad_home and KartGarage.lesson_due(memory) != "":
		_card_body.text = "%s\n%s" % [cast["say"]["tad_watching"], _card_body.text]
	_card_body.add_theme_font_size_override("font_size", 30)
	var winner: Racer = by[0]
	if winner != me:
		_note("%s: %s" % [winner.called, winner.who["lines"]["mate_wins" if mates(winner.side, me.side) else "wins"]], winner.colour.lightened(0.45))
		_talk.position.y = 860.0   # under the card
		_talk_left = 8.0


func exit() -> Dictionary:
	if course != null and course.cut != null:
		course.cut.main = null   # they hold each other
	return super()


func _build_more_hud() -> void:
	_place_label = _label(_hud, 110, Rect2(80, 110, 400, 140), HORIZONTAL_ALIGNMENT_LEFT)
	_talk = _label(_hud.get_parent() as Control if _hud.get_parent() is Control else _hud, 42, Rect2(260, 312, 1400, 110))
	if _talk.get_parent() == _hud:   # it is still wanted beside the card at the end
		_talk.reparent(_hud.get_parent(), false)
	_map = KartMap.new()
	_map.position = Vector2(1590, 420)
	_map.size = Vector2(270, 270)
	_map.race = self
	_hud.add_child(_map)
	_won_label = _label(_card, 44, Rect2(260, 120, 1400, 70))
	_won_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.45))
	_charge_fill = ColorRect.new()
	_charge_fill.position = Vector2(762, 950)
	_charge_fill.size = Vector2(0, 14)
	_hud.add_child(_charge_fill)


func _keys() -> void:
	super()
	if not (memory.trick and not MinigameAssist.easy()):
		return
	_hud_keys.text += "\nLet go of a drift for a push: the longer, the stronger."


func _loop_noise() -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	var last := 0.0
	for i in 15000:
		last = lerpf(last, _rng.randf_range(-1.0, 1.0), 0.18)
		wave.append(last * (1.0 - i / 15000.0) * 1.6)
	return _wav(wave)
