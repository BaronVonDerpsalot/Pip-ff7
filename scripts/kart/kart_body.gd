class_name KartBody
extends RefCounted
## How the kart drives (THE-336): a heading, a speed, and a way it is really sliding. No scene and no physics engine, so
## the bot can drive a lap in a test. Steering turns the heading; the slide follows it quickly when gripping and slowly in
## a drift. Drifting fills the tank and a boost spends it. All the feel is in the numbers at the top.

## Metres a second. Pip runs at 6.9.
const TOP := 17.0
const TOP_BOOST := 22.5
const TOP_BACK := 5.0
const PUSH := 11.0          ## off the line, easing to nothing at top speed
const PUSH_BOOST := 26.0
const BRAKE := 24.0
const COAST := 4.5
## Radians a second.
const TURN := 1.55
const TURN_DRIFT_MIN := 0.2    ## steering out of a drift: nearly straight
const TURN_DRIFT_MAX := 2.6    ## steering into it
const TURN_HELD_MIN := 0.0     ## steering out of a held line (`holds_line`): straight on, never the other way
const GRIP := 9.0
const GRIP_DRIFT := 3.6
const DRIFT_FROM := 8.0     ## slower than this there is no drift
const DRIFT_DRAG := 1.6
const HELD_FROM := 3.0      ## a held line is only lost this near to stopped
const HOP_SECONDS := 0.26    ## the little jump a drift begins with; the way it goes is picked as he lands
const HOP_HEIGHT := 0.22
## The tank, 0 to 1.
const TANK_DRIFT := 0.42    ## a second of drifting
const TANK_TRICKLE := 0.035
const BOOST_COST := 0.34
const BOOST_SECONDS := 1.15
const GRAVITY := 22.0
const SIDE := 0.62          ## from the middle of the kart to the barrier

## The drift trick (THE-357), only while `trick` is on: let go of a drift and it farts by itself, longer for a longer
## drift. Holding on never spins the kart; it is simply full at FULL_AT.
const CHARGED: Array[float] = [0.6, 1.25]        ## seconds of drift for a small push and a big one
const CHARGE_BOOST: Array[float] = [0.5, 1.05]   ## seconds of boost each gives
const FULL_AT := 1.6
const SPIN_SECONDS := 1.0

## Holding one in (`builds`, Pip in The Divide): hold Fart and it builds, let go and it boosts. A bigger one takes more
## of the tank but goes much further for it, and he can hardly steer while he holds it in.
const WIND_SECONDS := 1.9    ## to the biggest
const WIND_COST := [0.2, 1.0]    ## of the tank, smallest and biggest: a full one spends all three sections
const WIND_BOOST := [0.45, 4.25]  ## seconds: 2.25 a tankful for the smallest, 4.25 for the biggest
const WIND_STEER := [0.65, 0.2]  ## the share of the stick left, as it starts and at its biggest
const SHOVE_FADE := 5.0

signal bumped(hard: float)
signal let_go(level: int)   ## a drift ended with a push: 1 small, 2 big
signal spun
signal landed(fall: float)
signal hopped            ## the jump a drift begins with
signal blown(size: float) ## a held one let go, 0 the smallest to 1

var course: KartCourse
## (x, z) -> height, for the town; unset, the course's own.
var ground := Callable()
var pos := Vector2.ZERO
var y := 0.0
var heading := 0.0
var slide := 0.0            ## the way it is moving
var speed := 0.0
var drift := 0              ## -1 left, 1 right, 0 not
var hop := 0.0              ## seconds of the drift's jump left
var _held := false          ## the drift button, last step
var tank := 0.5
var boost := 0.0            ## seconds left
var s := 0.0
var u := 0.0
var airborne := false
var bumps := 0
var trick := false
## Pip's kart in the race, as in Mario Kart 8: the side picked is kept until the button is let go, over bumps and after
## a wall too. Off (the rivals, the test drive), a drift drops in the air or when slow and may start again the other way.
var holds_line := false
var builds := false        ## the fart is held and let go, not pressed
var winding := false
var windup := 0.0          ## 0 to 1 while winding
var can_drift := true      ## no jump and no drift at all until somebody has taught it (The Divide's first races)
var charge := 0.0           ## seconds this drift has been held
var spinning := 0.0         ## seconds of a spin left
var shove := Vector2.ZERO   ## metres a second sideways from being hit by another kart
## What the road and the driver do to it: a share of the top speed and of the grip. 1 for Pip on a dry road.
var pace := 1.0
var hold := 1.0
## What it is built from does to it (KartParts.fit), as shares of the red kart's numbers. All 1, it is the red kart exactly.
var own_pace := 1.0
var own_grip := 1.0
var own_turn := 1.0
var own_push := 1.0
var weight := 1.0           ## against another kart: KartRace._bangs
var boost_long := 1.0
var boost_hard := 1.0       ## how much faster than TOP a boost goes, and how hard it gets there
var _fall := 0.0
var _last_y := 0.0


## On the course at `at_s`, standing still and facing the right way.
func place(at_s: float, at_u := 0.0) -> void:
	var t := course.tangent(at_s)
	pos = course.point(at_s) + course.right(at_s) * at_u
	heading = atan2(t.x, t.y)
	slide = heading
	speed = 0.0
	drift = 0
	hop = 0.0
	_held = false
	winding = false
	windup = 0.0
	boost = 0.0
	airborne = false
	charge = 0.0
	spinning = 0.0
	shove = Vector2.ZERO
	_fall = 0.0
	s = fposmod(at_s, course.length)
	u = at_u
	y = _ground()
	_last_y = y


func _ground() -> float:
	if course.laid:
		return course.surface(s, u)
	return float(ground.call(pos.x, pos.y)) if ground.is_valid() else course.height(s)


func forward() -> Vector2:
	return Vector2(sin(heading), cos(heading))


## How far off the road the drift's jump has it, for the picture.
func lift() -> float:
	return sin(PI * (1.0 - hop / HOP_SECONDS)) * HOP_HEIGHT if hop > 0.0 else 0.0


## Spends some of the tank. False if there isn't enough.
func fart() -> bool:
	if tank < BOOST_COST or boost > 0.25:
		return false
	tank -= BOOST_COST
	boost = BOOST_SECONDS * boost_long
	return true


## The Fart button while `builds`: held, it winds up as far as the tank allows; let go, it goes.
func wind(delta: float, held: bool) -> void:
	if not builds:
		return
	if spinning > 0.0:
		winding = false
		windup = 0.0
	elif held and (winding or (tank >= WIND_COST[0] and boost <= 0.25)):
		winding = true
		var room := clampf((tank - WIND_COST[0]) / (WIND_COST[1] - WIND_COST[0]), 0.0, 1.0)
		windup = minf(windup + delta / WIND_SECONDS, room)
	elif winding:
		var size := windup
		tank = maxf(tank - wind_cost(), 0.0)
		boost = maxf(boost, lerpf(WIND_BOOST[0], WIND_BOOST[1], size) * boost_long)
		winding = false
		windup = 0.0
		blown.emit(size)


## What the one being held would take from the tank.
func wind_cost() -> float:
	return lerpf(WIND_COST[0], WIND_COST[1], windup)


## `go` and `brake` are 0 to 1, `steer` -1 (left) to 1 (right).
func step(delta: float, go: float, brake: float, steer: float, wants_drift: bool) -> void:
	wants_drift = wants_drift and can_drift
	if spinning > 0.0:
		spinning = maxf(spinning - delta, 0.0)
		go = 0.0
		brake = 0.0
		steer = 0.0
		wants_drift = false
		speed = move_toward(speed, 3.0, 13.0 * delta)
	var was := drift
	boost = maxf(boost - delta, 0.0)
	tank = minf(tank + TANK_TRICKLE * delta, 1.0)
	_push(delta, go, brake)
	hop = maxf(hop - delta, 0.0)
	if wants_drift and not _held and speed > DRIFT_FROM and not airborne:
		hop = HOP_SECONDS
		hopped.emit()
	_held = wants_drift
	var kept := holds_line and drift != 0
	if not wants_drift or speed < (HELD_FROM if kept else DRIFT_FROM * 0.8) or (airborne and not kept):
		drift = 0
	elif drift == 0 and hop <= 0.0 and speed > DRIFT_FROM and absf(steer) > 0.35:
		drift = int(signf(steer))
	if trick:
		_trick(delta, was, wants_drift)
	if winding:   # concentrating: a drift keeps its arc, and the stick does less and less
		steer *= lerpf(WIND_STEER[0], WIND_STEER[1], windup)
	var rate := 0.0
	if drift != 0:
		# the stick draws the arc: into the drift tightens it, away from it opens it nearly straight
		rate = drift * lerpf(TURN_HELD_MIN if holds_line else TURN_DRIFT_MIN, TURN_DRIFT_MAX, (steer * drift + 1.0) * 0.5)
		tank = minf(tank + TANK_DRIFT * delta, 1.0)
		speed = maxf(speed - DRIFT_DRAG * delta, 0.0)
	else:
		# it can't turn on the spot, and is a little calmer flat out
		rate = steer * TURN * smoothstep(0.0, 5.0, absf(speed)) * lerpf(1.25, 1.0, clampf(speed / TOP, 0.0, 1.0)) * signf(speed)
	rate *= own_turn
	if airborne:
		rate *= 0.4
	heading = wrapf(heading - rate * delta, -PI, PI)
	var grip := 0.0 if airborne else (GRIP if drift == 0 else GRIP_DRIFT) * hold * own_grip
	slide = lerp_angle(slide, heading, 1.0 - exp(-grip * delta))
	pos += Vector2(sin(slide), cos(slide)) * speed * delta
	if shove != Vector2.ZERO:
		pos += shove * delta
		shove = shove.move_toward(Vector2.ZERO, (SHOVE_FADE + shove.length() * 3.0) * delta)
	find()
	_walls()
	_heights(delta)


## Where it is on the lap, or on the short cut if it has just driven through the mouth of one.
func find() -> void:
	var here := course.locate(pos, s)
	if course.cut != null or course.main != null:
		var lane := course.lane_for(pos, here.y, here.x)
		if lane != course:
			course = lane
			here = course.locate(pos)
	s = here.x
	u = here.y


func _trick(delta: float, was: int, wants_drift: bool) -> void:
	if drift != 0:
		charge = minf(charge + delta, FULL_AT) if was == drift else 0.0
		return
	if was != 0 and not wants_drift and charge_level() > 0:
		var level := charge_level()
		boost = maxf(boost, CHARGE_BOOST[level - 1] * boost_long)
		let_go.emit(level)
	charge = 0.0


## 0, 1 or 2: the push it would get for letting go now.
func charge_level() -> int:
	return 0 if charge < CHARGED[0] else 1 if charge < CHARGED[1] else 2


func spin() -> void:
	drift = 0
	charge = 0.0
	boost = 0.0
	spinning = SPIN_SECONDS
	slide = heading
	spun.emit()


func _push(delta: float, go: float, brake: float) -> void:
	if airborne:
		return
	var most := TOP * pace * own_pace
	var top := TOP + (TOP_BOOST - TOP) * boost_hard if boost > 0.0 else most
	if brake > 0.1:
		speed = move_toward(speed, -TOP_BACK * brake, (BRAKE if speed > 0.0 else PUSH * 0.6) * brake * delta)
	elif boost > 0.0:
		speed = move_toward(speed, top, PUSH_BOOST * boost_hard * delta)
	elif speed > top:
		speed = move_toward(speed, top, COAST * delta)
	elif go > 0.05 and speed < most * go:
		speed = minf(speed + PUSH * own_push * go * (1.12 - speed / most) * delta, most * go)
	else:
		speed = move_toward(speed, 0.0, COAST * delta)


## The barriers: the kart slides along them, and loses speed for how squarely it hit.
func _walls() -> void:
	var limit := course.half_width(s) - SIDE
	if absf(u) <= limit:
		return
	var side := signf(u)
	var t := course.tangent(s)
	var out := Vector2(-t.y, t.x) * side
	pos -= out * (absf(u) - limit)
	u = side * limit
	var moving := Vector2(sin(slide), cos(slide)) * speed
	var into := moving.dot(out)
	if into <= 0.0:
		return
	var back := speed < 0.0
	moving -= out * into * 1.25
	var hard := clampf(into / 9.0, 0.0, 1.0)
	moving *= 1.0 - 0.5 * hard
	speed = moving.length() * (-1.0 if back else 1.0)
	if moving.length() > 0.2:
		slide = atan2(moving.x, moving.y) + (PI if back else 0.0)
	# the nose is turned along the barrier, so holding the wheel wrong scrapes and never sticks
	var along := t if forward().dot(t) >= 0.0 else -t
	heading = lerp_angle(heading, atan2(along.x, along.y), 0.12 + 0.4 * hard)
	if hard > 0.12:
		if not holds_line:   # a held line keeps its side over a wall too, or counter-steering would turn it the other way
			drift = 0
		bumps += 1
		bumped.emit(hard)


func _heights(delta: float) -> void:
	var floor_y := _ground()
	if airborne:
		_fall -= GRAVITY * delta
		y += _fall * delta
		if y <= floor_y:
			y = floor_y
			airborne = false
			landed.emit(-_fall)
			_fall = 0.0
	elif ground.is_valid() or course.laid:
		y = lerpf(y, floor_y, 1.0 - exp(-14.0 * delta))   # the town's ground has steps and kerbs in it
	else:
		var rise := (y - _last_y) / maxf(delta, 0.001)
		if floor_y < y - 0.35 and speed > 5.0:
			airborne = true
			_fall = clampf(rise, 0.0, 6.0)
			_last_y = y
			return
		_last_y = y
		y = floor_y


## A driver for tests and pictures: looks ahead along the middle, brakes for what it can't take, drifts the tight ones.
## Returns {go, brake, steer, drift}.
func bot() -> Dictionary:
	var ahead := 4.5 + speed * 0.32
	var to := course.spot(s + ahead) - pos
	var off := wrapf(atan2(to.x, to.y) - heading, -PI, PI)
	var steer := clampf(-off * 3.2, -1.0, 1.0)
	var bend := course.bend_ahead(s, 5.0 + speed * 0.55)
	var safe := clampf(TURN * 0.98 / maxf(bend, 0.01), 7.5, 40.0)
	var tight := course.bend_ahead(s, 6.0) > 0.095
	return {"go": 1.0, "brake": 1.0 if speed > safe + 2.5 else 0.0, "steer": steer, "drift": tight and absf(steer) > 0.4}
