class_name KartDriver
extends RefCounted
## Whoever drives a kart that isn't the player (THE-357). It only turns the wheel and works the pedals of a KartBody, the
## same one Pip has, so a rival can do nothing he couldn't: it brakes for bends, slides, hits barriers and runs out of puff.
## Who it is (`who`) comes from data/kart/<race>.json. The race stays close because a rival that is well ahead gets
## careless (its own mistake, more often) and eases off a little, and one that is behind takes more chances.

const LOOK := 11.0           ## metres ahead it looks for somebody to pass
const BEHIND := 9.0          ## and behind, for somebody to block
const SWERVE := 5.0          ## metres a second it moves across the road
const SLIP_EVERY := Vector2(15.0, 27.0)

var who := {}
var body: KartBody
var aim := 0.0               ## metres right of the middle it wants to be
var grudge := 0              ## how often Pip has hit it, last race and this one: 0 to 3
var takes_cut := false
var steer := 0.0
var slipping := 0.0          ## seconds of the mistake it is making
var careful := false        ## makes no mistakes: a race that is meant to be lost
var just_slipped := false
var _slip_in := 20.0
var _wide := 1.0
var _hold := 0.0             ## how long it means to hold this drift
var _rng := RandomNumberGenerator.new()


func _init(p_body: KartBody, p_who: Dictionary, seed_: int) -> void:
	body = p_body
	who = p_who
	_rng.seed = seed_
	_slip_in = _rng.randf_range(SLIP_EVERY.x, SLIP_EVERY.y)


## `others`: every other kart as {body, ahead (metres further round than this one), pip, mate (on its own side)}. `lead`: metres in front of Pip.
## Returns {go, brake, steer, drift, fart}, as KartBody.bot does.
func think(delta: float, others: Array[Dictionary], lead: float) -> Dictionary:
	var lane := body.course
	var ahead := 4.5 + maxf(body.speed, 0.0) * 0.32
	var room := maxf(lane.half_width(body.s + ahead) - 1.1, 0.4)
	var bend := 0.0
	for k in 5:
		bend += lane.bends[lane._at(body.s + ahead + k * 3.0)] / 5.0
	var want := clampf(bend * 26.0, -1.0, 1.0) * room * 0.75   # the inside of what is coming
	want = _among(want, room, others)
	_slip(delta, lead, absf(bend))
	if slipping > 0.0 and who.get("slip", "") == "wide":
		want = _wide * (room + 2.0)
	aim = move_toward(aim, clampf(want, -room - 2.0, room + 2.0), SWERVE * delta)
	var to := lane.spot(body.s + ahead, aim)
	if takes_cut and lane.cut != null and lane.cut.open:   # through its mouth
		var past := fposmod(body.s + ahead - lane.cut.leaves, lane.length)
		if past < 45.0:
			var on := lane.cut.locate(body.pos).x
			to = lane.cut.spot(on + ahead + 3.0)
	var off := wrapf(atan2(to.x - body.pos.x, to.y - body.pos.y) - body.heading, -PI, PI)
	var turn := clampf(-off * 3.2, -1.0, 1.0)
	var worst := lane.bend_ahead(body.s, 5.0 + body.speed * 0.55)
	var safe := clampf(KartBody.TURN * 0.98 / maxf(worst, 0.01), 7.5, 40.0)
	var tight := lane.bend_ahead(body.s, 6.0) > (0.05 if who.get("drifts", false) else 0.095)
	var drift := tight and absf(turn) > 0.35
	if body.trick:   # it lets go while the push is good
		if body.drift == 0:
			_hold = _rng.randf_range(0.7, 1.6)
		drift = body.charge < _hold and (drift or (body.drift != 0 and body.charge > 0.25 and body.charge < 0.62))
	var gawps: bool = slipping > 0.0 and who.get("slip", "") == "gawp"
	return {
		"go": 0.45 if gawps else float(who.get("effort", 1.0)),
		"brake": 1.0 if body.speed > (6.0 if absf(off) > 1.1 else safe + 2.5) else 0.0,   # slowly, if it is facing the wrong way
		"steer": turn,
		"drift": drift,
		"fart": slipping <= 0.0 and body.boost <= 0.0 and body.tank > (0.6 if lead < 6.0 else 0.92) and lane.bend_ahead(body.s, 24.0) < 0.045,
	}


## Round whoever is in the way, across whoever is behind if it is that sort, and into Pip if it has a score to settle.
func _among(want: float, room: float, others: Array[Dictionary]) -> float:
	for o in others:
		var b: KartBody = o["body"]
		if b.course != body.course:
			continue
		var gap: float = o["ahead"]
		if o["pip"] and not o["mate"] and absf(gap) < 2.2 and absf(b.u - body.u) < 3.2 and grudge > 0 and _nerve(0.3 + 0.35 * grudge):
			return b.u   # leans on him
		if gap > 0.6 and gap < LOOK and body.speed > b.speed - 1.5 and absf(b.u - want) < 1.7:
			var side := 1.0 if b.u < 0.0 else -1.0   # the side with more road
			if absf(body.u - b.u) > 0.9:
				side = signf(body.u - b.u)           # or the one it is half way past on
			want = clampf(b.u + side * 2.1, -room, room)
		elif not o["mate"] and gap < -1.0 and gap > -BEHIND and b.speed > body.speed - 0.5 and _nerve(float(who.get("blocks", 0.0))):
			want = lerpf(want, clampf(b.u, -room, room), 0.8)
	return want


## Steady for a second at a time, so it doesn't dither.
func _nerve(chance: float) -> bool:
	return float(hash(Vector2i(int(body.course.round_at(body.s) / 25.0), int(chance * 100.0) + _rng.seed % 97)) % 100) < chance * 100.0


func _slip(delta: float, lead: float, bend: float) -> void:
	just_slipped = false
	slipping = maxf(slipping - delta, 0.0)
	if careful or lead < -25.0:
		return   # nobody would see it, and it is losing already
	_slip_in -= delta * float(who.get("slips", 1.0)) * (1.8 if lead > 18.0 else 1.0)
	if _slip_in > 0.0 or bend < 0.012 or body.speed < 9.0:
		return
	_slip_in = _rng.randf_range(SLIP_EVERY.x, SLIP_EVERY.y)
	just_slipped = true
	slipping = 1.5
	_wide = signf(-body.course.bends[body.course._at(body.s + 9.0)])
	if who.get("slip", "") == "spin":
		body.spin()


## The share of the top speed it drives at, `lead` metres in front of Pip.
func pace(lead: float, easy: bool) -> float:
	return float(who.get("pace", 1.0)) * clampf(1.0 - lead * 0.0022, 0.9, 1.09) * (0.9 if easy else 1.0)
