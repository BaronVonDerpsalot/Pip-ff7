class_name MurkFightRules
extends RefCounted
## The murk fight's sums, with nothing drawn (docs/recipes/murk-fight.md): a ring of people whose energy runs down, blobs of murk
## that creep in and knock them flat, and a tune in verses that only climbs while enough of them are awake. Pip's fart fills up
## whoever is in reach and bursts the blobs near them. MurkFight draws it; tests/test_murk_fight.gd plays it with bots.

signal happened(what: StringName, who: int)   ## woke, down, strike, hit, burst, verse, surge, won

const VERSES := 3
const REACH := 5.0            ## metres from Pip's fart
const DROWSY := 0.35          ## energy below this: nodding off
const HIT := 0.6              ## energy a blob takes
const CREEP := 3.4            ## seconds a blob takes from the wall to its person
const SURGE_AT := 2           ## this few awake, once the tune is going, and the murk surges
const AFTER_SURGE := 0.6      ## the energy Firefly's flash gives everybody then
const SLIP := 0.03            ## of a verse lost a second while too few are awake
const VERSE_S := 21.0         ## seconds a verse takes with everyone awake
## By verse: seconds from full to asleep, and seconds between blobs.
const LASTS: Array[float] = [30.0, 26.0, 22.0]
const EVERY: Array[float] = [6.2, 4.7, 3.5]
## Easy mode (MinigameAssist): they last longer, the blobs come slower, and fewer need to be awake.
const EASY := 1.5
const EASY_FEWER := 1

var spots: Array[Vector2] = []
var energy: Array[float] = []
var blobs: Array[Dictionary] = []   ## {who, t (0 at the wall, 1 there), from (radians)}
var song := 0.0                     ## 0 to VERSES
var going := false                  ## enough of them have been awake at once: the tune has started
var surges := 0
var won := false
var easy := false
var rng := RandomNumberGenerator.new()
var _next := 4.0
var _last := -1


func setup(at: Array[Vector2], verses_done := 0) -> void:
	spots = at
	energy.clear()
	for i in at.size():
		energy.append(0.0)
	song = float(clampi(verses_done, 0, VERSES - 1))


## How many have to be awake for the tune to climb: two in three.
func need() -> int:
	return ceili(spots.size() * 2.0 / 3.0) - (EASY_FEWER if easy else 0)


func awake() -> int:
	return energy.reduce(func(k: int, e: float) -> int: return k + (1 if e > 0.0 else 0), 0)


func verse() -> int:
	return mini(int(song), VERSES - 1)


func step(delta: float) -> void:
	if won:
		return
	var v := verse()
	var slow := EASY if easy else 1.0
	for i in energy.size():
		if energy[i] > 0.0:
			_take(i, delta / (LASTS[v] * slow))
	_step_blobs(delta, EVERY[v] * slow)
	var up := awake()
	if up >= need():
		going = true
	if not going:
		return
	if up >= need():
		song += delta / VERSE_S * lerpf(0.6, 1.0, float(up - need()) / maxf(spots.size() - need(), 1.0))
		if int(song) > v:
			if song >= VERSES:
				song = VERSES
				won = true
				blobs.clear()
				happened.emit(&"won", -1)
				return
			happened.emit(&"verse", int(song))
	else:
		song = maxf(song - SLIP * delta, float(v))
	if up <= SURGE_AT:
		_surge(v)


## Too many went down: this verse is lost, the ones before it are kept, and everybody gets a start.
func _surge(v: int) -> void:
	surges += 1
	song = float(v)
	blobs.clear()
	_next = 5.0
	for i in energy.size():
		energy[i] = maxf(energy[i], AFTER_SURGE)
	happened.emit(&"surge", -1)


func _step_blobs(delta: float, every: float) -> void:
	for b: Dictionary in blobs.duplicate():
		b["t"] += delta / CREEP
		if b["t"] >= 1.0:
			blobs.erase(b)
			var was: float = energy[b["who"]]
			if was > 0.0:
				_take(b["who"], HIT)
				if energy[b["who"]] > 0.0:
					happened.emit(&"hit", b["who"])
	if awake() < mini(4, spots.size()) and not going:
		return   # nothing comes until he has the hang of waking them
	_next -= delta
	if _next > 0.0:
		return
	_next = every * rng.randf_range(0.8, 1.2)
	var picks: Array[int] = []
	for i in energy.size():
		if energy[i] > 0.0 and i != _last and not blobs.any(func(b: Dictionary) -> bool: return b["who"] == i):
			picks.append(i)
	if picks.is_empty():
		return
	_last = picks[rng.randi() % picks.size()]
	blobs.append({"who": _last, "t": 0.0})
	happened.emit(&"strike", _last)


func _take(i: int, much: float) -> void:
	energy[i] = maxf(energy[i] - much, 0.0)
	if energy[i] <= 0.0:
		happened.emit(&"down", i)


## Pip lets one off at `at`. How many people it reached.
func fart(at: Vector2) -> int:
	var n := 0
	for i in spots.size():
		if spots[i].distance_to(at) > REACH:
			continue
		n += 1
		var was := energy[i]
		energy[i] = 1.0
		if was <= 0.0:
			happened.emit(&"woke", i)
		for b: Dictionary in blobs.duplicate():
			if b["who"] == i:
				blobs.erase(b)
				happened.emit(&"burst", i)
	return n
