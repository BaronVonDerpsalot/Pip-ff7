class_name DigRules
extends RefCounted
## The digging under the cliff (THE-437), with nothing to look at: DigGame draws it, and `bot` plays it for the check. One cell is one metre, x to the
## right and y down. Pip digs any way he likes; a rock drops once there is nothing under it; murk blobs come down the tunnels after him, or through
## the earth if there is no way round; a fart fills the tunnel behind him, and a blob that breathes it swells up and pops. Being caught only sends
## him back to where he came in, with his tunnels as he left them.

const COLS := 15
const ROWS := 9
## `.` earth, `_` open, `#` hard stone, `O` a rock that falls, `b` a blob in its own hole, `p` pebbles, `P` where Pip comes in, and `1`, `2`, `3` where the tapping
## is: she moves on when he gets there, until the last of them.
const DIGS: Array[Array] = [
	[
		"...............",
		"....p.....#..1.",
		".......O..#....",
		"P__....p..#..O.",
		"....#....._b...",
		"..O.#..........",
		"....p...O...p..",
		"..2.......#....",
		"......p........",
	], [
		"......p.....#..",
		"...O..2.....#..",
		"........_b..#p.",
		"....##......O..",
		"..p.......p..3.",
		"P__..O...###...",
		".........p.....",
		"...._b..O......",
		"..........1.p..",
	], [
		"P__...O.....p..",
		".....p...#.....",
		"..##.....#.b_1.",
		".....O.......O.",
		".b_.......O..p.",
		"......###......",
		"..p......O.....",
		".2...._b.......",
		"...p........3..",
	],
]
const RUN := 3.2            ## metres a second down a tunnel
const DIG := 1.9            ## and through earth
const CHASE := 1.6         ## a blob in a tunnel
const SEEP := 0.9           ## and in the earth
const WAITS := 3.5          ## seconds a blob that can't get at him sits before it seeps
const SHAKES := 0.55        ## a rock, before it goes
const DROPS := 7.0
const GAS_REACH := 3        ## cells back down the tunnel
const GAS_LASTS := 3.2
const GAS_REST := 2.4       ## seconds before there is another one in him
const SWELLS := 0.95
const TOUCH := 0.55
const DAZED := 1.1
const TAP_EVERY := 1.5
const EASY := 0.65          ## the blobs' speed, in easy mode

var pip := Vector2.ZERO
var heading := Vector2i.RIGHT
var start := Vector2i.ZERO
var end := Vector2i.ZERO
var ends: Array[Vector2i] = []   ## where she'll be tapping after that
var open := {}              ## Vector2i -> true
var hard := {}
var pebbles := {}
var rocks: Array[Dictionary] = []   ## {at: Vector2, state: still / shake / fall, t, id}
var blobs: Array[Dictionary] = []   ## {at: Vector2, home, state: sit / chase / seep / swell, t, id}
var gas := {}               ## Vector2i -> seconds left
var rest := 0.0
var dazed := 0.0
var tap := 0.6              ## seconds to the next tap
var got := 0
var bonks := 0
var found := false
var digging := false        ## through earth, this step
var moving := false
var events: Array[Dictionary] = []   ## {what, at}, for whoever is drawing; they empty it
var easy := false


func _init(which: int, gentle := false) -> void:
	easy = gentle
	var rows: Array = DIGS[which]
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			match (rows[y] as String)[x]:
				"_": open[c] = true
				"#": hard[c] = true
				"p": pebbles[c] = true
				"1", "2", "3":
					ends.append(c)
				"O": rocks.append({"at": Vector2(c), "state": "still", "t": 0.0, "id": rocks.size()})
				"b":
					open[c] = true
					blobs.append({"at": Vector2(c), "home": Vector2(c), "state": "sit", "t": 0.0, "id": blobs.size()})
				"P":
					start = c
					open[c] = true
	pip = Vector2(start)
	ends.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (rows[a.y] as String)[a.x] < (rows[b.y] as String)[b.x])
	end = ends.pop_front()


static func cell(at: Vector2) -> Vector2i:
	return Vector2i(at.round())


static func on_map(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func rock_at(c: Vector2i) -> bool:
	for r in rocks:
		if cell(r["at"]) == c:
			return true
	return false


func shut(c: Vector2i) -> bool:
	return not on_map(c) or hard.has(c) or rock_at(c)


## 1 beside the tapping, 0 a whole dig away.
func near() -> float:
	return clampf(1.0 - pip.distance_to(Vector2(end)) / 13.0, 0.0, 1.0)


func step(stick: Vector2, fart: bool, delta: float) -> void:
	if found:
		return
	tap -= delta
	if tap <= 0.0:
		tap += TAP_EVERY
		_tell("tap", Vector2(end))
	rest = maxf(0.0, rest - delta)
	for c: Vector2i in gas.keys():
		gas[c] -= delta
		if gas[c] <= 0.0:
			gas.erase(c)
	moving = false
	digging = false
	if dazed > 0.0:
		dazed -= delta
		if dazed <= 0.0:
			_back_to_the_start()
	else:
		_go(stick, delta)
		if fart:
			_fart()
	_rocks(delta)
	_blobs(delta)
	if dazed <= 0.0 and pip.distance_to(Vector2(end)) < 0.6:
		found = ends.is_empty()
		_tell("found" if found else "moved", Vector2(end))
		if not found:
			end = ends.pop_front()
			tap = 0.9


func _tell(what: String, at: Vector2) -> void:
	events.append({"what": what, "at": at})


## He keeps to the middle of a row or a column, and lines himself up before he turns.
func _go(stick: Vector2, delta: float) -> void:
	if stick.length() < 0.35:
		return
	var d := Vector2i(int(signf(stick.x)), 0) if absf(stick.x) >= absf(stick.y) else Vector2i(0, int(signf(stick.y)))
	heading = d
	var along := 0 if d.x != 0 else 1
	var left := RUN * delta
	var off := roundf(pip[1 - along]) - pip[1 - along]
	if absf(off) > 0.001:
		var by := clampf(off, -left, left)
		pip[1 - along] += by
		left -= absf(by)
		moving = true
		if left <= 0.0:
			return
	pip[1 - along] = roundf(pip[1 - along])
	var way := d[along]
	var line := int(floorf(pip[along] + 0.001)) + 1 if way > 0 else int(ceilf(pip[along] - 0.001)) - 1
	var next := cell(pip)
	next[along] = line
	if shut(next):
		var stop := float(line - way)
		if (stop - pip[along]) * way > 0.0:
			pip[along] = move_toward(pip[along], stop, left)
			moving = true
		return
	digging = not open.has(next)
	pip[along] += way * left * (DIG / RUN if digging else 1.0)
	moving = true
	if digging and absf(pip[along] - line) < 0.6:
		open[next] = true
		_tell("dug", Vector2(next))
	var on := cell(pip)
	if pebbles.has(on):
		pebbles.erase(on)
		got += 1
		_tell("pebble", Vector2(on))


func _fart() -> void:
	if rest > 0.0:
		_tell("nothing", pip)
		return
	rest = GAS_REST
	_tell("fart", pip)
	var here := cell(pip)
	var far := reach(here, GAS_REACH, here + heading)
	for c: Vector2i in far:
		gas[c] = GAS_LASTS


## Cells along open tunnel from `from`, and how far each is. Not by way of `never`.
func reach(from: Vector2i, most := 999, never := Vector2i(-9, -9)) -> Dictionary:
	var far := {from: 0}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		if far[c] >= most:
			continue
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := c + d
			if n != never and open.has(n) and not far.has(n) and not rock_at(n):
				far[n] = far[c] + 1
				todo.append(n)
	return far


func _rocks(delta: float) -> void:
	for r: Dictionary in rocks.duplicate():
		var c := cell(r["at"])
		match r["state"]:
			"still":
				if open.has(c + Vector2i.DOWN) and not rock_at(c + Vector2i.DOWN) and cell(pip) != c + Vector2i.DOWN:
					r["state"] = "shake"
					r["t"] = SHAKES
					_tell("shake", r["at"])
			"shake":
				r["t"] -= delta
				if r["t"] <= 0.0:
					r["state"] = "fall"
			"fall":
				r["at"].y += DROPS * delta
				open[c] = true
				for b: Dictionary in blobs.duplicate():
					if b["state"] != "seep" and (b["at"] as Vector2).distance_to(r["at"]) < 0.8:
						blobs.erase(b)
						_tell("squash", b["at"])
				if dazed <= 0.0 and pip.distance_to(r["at"]) < 0.75 and pip.y > r["at"].y - 0.2:
					_bonk()
				var under := Vector2i(c.x, int(floorf(r["at"].y + 0.001)) + 1)
				if not open.has(under) or rocks.any(func(o: Dictionary) -> bool: return o["id"] != r["id"] and cell(o["at"]) == under):
					rocks.erase(r)
					_tell("smash", Vector2(c.x, under.y - 1))


func _blobs(delta: float) -> void:
	var far := reach(cell(pip))
	var slow := EASY if easy else 1.0
	for b: Dictionary in blobs.duplicate():
		var at: Vector2 = b["at"]
		var c := cell(at)
		if b["state"] == "swell":
			b["t"] -= delta
			if b["t"] <= 0.0:
				blobs.erase(b)
				_tell("pop", at)
				gas[c] = maxf(gas.get(c, 0.0), 0.8)   # there is some of it left in there
			continue
		if b["state"] != "seep" and gas.has(c):
			b["state"] = "swell"
			b["t"] = SWELLS
			_tell("swell", at)
			continue
		b["t"] += delta
		match b["state"]:
			"sit":
				if far.has(c):
					b["state"] = "chase"
				elif b["t"] > WAITS / slow and dazed <= 0.0:
					b["state"] = "seep"
					_tell("seep", at)
			"seep":
				b["at"] = at.move_toward(pip, SEEP * slow * delta)
				if far.has(cell(b["at"])) and (b["at"] as Vector2).distance_to(Vector2(cell(b["at"]))) < 0.3 and at.distance_to(pip) > 1.6:
					b["at"] = Vector2(cell(b["at"]))
					b["state"] = "chase"
			"chase":
				if not far.has(c):
					b["state"] = "sit"
					b["t"] = 0.0
				else:
					b["at"] = _after(at, c, far, CHASE * slow * delta)
		if dazed <= 0.0 and b["state"] != "seep" and (b["at"] as Vector2).distance_to(pip) < TOUCH:
			_bonk()


## One step down the tunnels towards Pip.
func _after(at: Vector2, c: Vector2i, far: Dictionary, by: float) -> Vector2:
	var to := pip if far[c] <= 1 else at
	var best: int = far[c]
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if far.get(c + d, 999) < best:
			best = far[c + d]
			to = Vector2(c + d)
	var way := to - at
	if absf(way.x) > 0.02 and absf(way.y) > 0.02:   # back to the middle of the tunnel before the corner
		to = Vector2(c)
	return at.move_toward(to, by)


func _bonk() -> void:
	bonks += 1
	dazed = DAZED
	_tell("bonk", pip)


func _back_to_the_start() -> void:
	pip = Vector2(start)
	heading = Vector2i.RIGHT
	gas.clear()
	rest = 0.0
	for b in blobs:
		b["at"] = b["home"]
		b["state"] = "sit"
		b["t"] = 0.0
	_tell("again", pip)


# --- For the check -------------------------------------------------------------------------------------------------------------------------

## Digs to the tapping by the shortest way that isn't through a stone, farting at whatever is behind. The seconds it took, or -1.
static func bot(which: int, farts := true, most := 120.0) -> Dictionary:
	var g := DigRules.new(which)
	var t := 0.0
	while not g.found and t < most:
		var fart := false
		for b in g.blobs:
			fart = fart or (farts and b["state"] == "chase" and (b["at"] as Vector2).distance_to(g.pip) < 2.6)
		g.step(Vector2(g._way_on()), fart and g.rest <= 0.0, 1.0 / 60.0)
		t += 1.0 / 60.0
	return {"secs": t if g.found else -1.0, "bonks": g.bonks, "got": g.got, "blobs": g.blobs.size()}


func _way_on() -> Vector2i:
	var from := cell(pip)
	var came := {end: end}
	var todo: Array[Vector2i] = [end]
	while not todo.is_empty() and not came.has(from):
		var c: Vector2i = todo.pop_front()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]:
			var n := c + d
			if not came.has(n) and not shut(n):
				came[n] = c
				todo.append(n)
	if not came.has(from):
		return Vector2i.ZERO
	return came[from] - from
