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
const TURN_DRIFT_MIN := 0.75
const TURN_DRIFT_MAX := 2.45
const GRIP := 9.0
const GRIP_DRIFT := 3.6
const DRIFT_FROM := 8.0     ## slower than this there is no drift
const DRIFT_DRAG := 1.6
## The tank, 0 to 1.
const TANK_DRIFT := 0.42    ## a second of drifting
const TANK_TRICKLE := 0.035
const BOOST_COST := 0.34
const BOOST_SECONDS := 1.15
const GRAVITY := 22.0
const SIDE := 0.62          ## from the middle of the kart to the barrier

signal bumped(hard: float)
signal landed(fall: float)

var course: KartCourse
## (x, z) -> height, for the town; unset, the course's own.
var ground := Callable()
var pos := Vector2.ZERO
var y := 0.0
var heading := 0.0
var slide := 0.0            ## the way it is moving
var speed := 0.0
var drift := 0              ## -1 left, 1 right, 0 not
var tank := 0.5
var boost := 0.0            ## seconds left
var s := 0.0
var u := 0.0
var airborne := false
var bumps := 0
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
	boost = 0.0
	airborne = false
	_fall = 0.0
	s = fposmod(at_s, course.length)
	u = at_u
	y = _ground()
	_last_y = y


func _ground() -> float:
	return float(ground.call(pos.x, pos.y)) if ground.is_valid() else course.height(s)


func forward() -> Vector2:
	return Vector2(sin(heading), cos(heading))


## Spends some of the tank. False if there isn't enough.
func fart() -> bool:
	if tank < BOOST_COST or boost > 0.25:
		return false
	tank -= BOOST_COST
	boost = BOOST_SECONDS
	return true


## `go` and `brake` are 0 to 1, `steer` -1 (left) to 1 (right).
func step(delta: float, go: float, brake: float, steer: float, wants_drift: bool) -> void:
	boost = maxf(boost - delta, 0.0)
	tank = minf(tank + TANK_TRICKLE * delta, 1.0)
	_push(delta, go, brake)
	if not wants_drift or speed < DRIFT_FROM * 0.8 or airborne:
		drift = 0
	elif drift == 0 and speed > DRIFT_FROM and absf(steer) > 0.35:
		drift = int(signf(steer))
	var rate := 0.0
	if drift != 0:
		# leaning into it tightens the drift and leaning out opens it, but it never comes straight
		rate = drift * lerpf(TURN_DRIFT_MIN, TURN_DRIFT_MAX, (steer * drift + 1.0) * 0.5)
		tank = minf(tank + TANK_DRIFT * delta, 1.0)
		speed = maxf(speed - DRIFT_DRAG * delta, 0.0)
	else:
		# it can't turn on the spot, and is a little calmer flat out
		rate = steer * TURN * smoothstep(0.0, 5.0, absf(speed)) * lerpf(1.25, 1.0, clampf(speed / TOP, 0.0, 1.0)) * signf(speed)
	if airborne:
		rate *= 0.4
	heading = wrapf(heading - rate * delta, -PI, PI)
	var grip := 0.0 if airborne else GRIP if drift == 0 else GRIP_DRIFT
	slide = lerp_angle(slide, heading, 1.0 - exp(-grip * delta))
	pos += Vector2(sin(slide), cos(slide)) * speed * delta
	var here := course.locate(pos, s)
	s = here.x
	u = here.y
	_walls()
	_heights(delta)


func _push(delta: float, go: float, brake: float) -> void:
	if airborne:
		return
	var top := TOP_BOOST if boost > 0.0 else TOP
	if brake > 0.1:
		speed = move_toward(speed, -TOP_BACK * brake, (BRAKE if speed > 0.0 else PUSH * 0.6) * brake * delta)
	elif boost > 0.0:
		speed = move_toward(speed, top, PUSH_BOOST * delta)
	elif speed > top:
		speed = move_toward(speed, top, COAST * delta)
	elif go > 0.05 and speed < TOP * go:
		speed = minf(speed + PUSH * go * (1.12 - speed / TOP) * delta, TOP * go)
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
	elif ground.is_valid():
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
	var to := course.point(s + ahead) - pos
	var off := wrapf(atan2(to.x, to.y) - heading, -PI, PI)
	var steer := clampf(-off * 3.2, -1.0, 1.0)
	var bend := course.bend_ahead(s, 5.0 + speed * 0.55)
	var safe := clampf(TURN * 0.98 / maxf(bend, 0.01), 7.5, 40.0)
	var tight := course.bend_ahead(s, 6.0) > 0.095
	return {"go": 1.0, "brake": 1.0 if speed > safe + 2.5 else 0.0, "steer": steer, "drift": tight and absf(steer) > 0.4}
