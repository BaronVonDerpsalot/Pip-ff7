extends SmokeTest
## The murk fight (scripts/murk/murk_fight_rules.gd), played by bots round the pond at Pip's own speed: a careful player wins
## without a surge or with one, a slack one loses ground and still gets there on easy mode, and standing still never wins.

const RUN := 6.9          ## metres a second (RUN_SPEED * START_SPEED_SCALE)
const HOLD := 1.1         ## seconds a fart holds him (FART_HOLD)
const RING_R := 10.6
## Where the nine stand, from the middle of the pond: the three villagers of the hand file, then MurkFight.EXTRAS.
const ORGAN: Array[Vector2] = [Vector2(-10.05, -7.01), Vector2(-8.54, 7.01), Vector2(-13.96, -7.99)]


func _rules(easy: bool, seed_: int) -> MurkFightRules:
	var r := MurkFightRules.new()
	var at: Array[Vector2] = ORGAN.duplicate()
	for e: Dictionary in MurkFight.EXTRAS:
		at.append(e["at"])
	r.setup(at)
	r.easy = easy
	r.rng.seed = seed_
	return r


## Plays until won or `limit` seconds. `slack` is how long he dithers before each run, `aim` whether he stands between two
## people when it pays. Returns [seconds, surges, won].
func _play(r: MurkFightRules, slack: float, aim: bool, limit := 420.0) -> Array:
	const DT := 0.05
	var a := PI * 0.5
	var t := 0.0
	var busy := 1.0
	var goal := INF
	while t < limit and not r.won:
		t += DT
		r.step(DT)
		busy -= DT
		if busy > 0.0:
			continue
		if goal == INF:
			goal = _pick(r, a, aim)
			busy = slack
			continue
		var off := angle_difference(a, goal)
		var stride := RUN / RING_R * DT
		if absf(off) > stride:
			a += signf(off) * stride
			continue
		a = goal
		goal = INF
		r.fart(Vector2.from_angle(a) * RING_R)
		busy = HOLD
	return [t, r.surges, r.won]


## Where to let the next one off: what it would put back, against how long it takes to get there.
func _pick(r: MurkFightRules, a: float, aim: bool) -> float:
	var best := a
	var top := -INF
	for k in 72:
		var to := TAU * k / 72.0
		var at := Vector2.from_angle(to) * RING_R
		var gain := 0.0
		var alone := INF
		for i in r.spots.size():
			alone = minf(alone, r.spots[i].distance_to(at))
			if r.spots[i].distance_to(at) <= MurkFightRules.REACH - 0.3:
				gain += pow(1.0 - r.energy[i], 1.5) + (0.35 if r.energy[i] < MurkFightRules.DROWSY else 0.0)
				gain += 0.7 if r.blobs.any(func(b: Dictionary) -> bool: return b["who"] == i) else 0.0
		if not aim and alone > 2.5:   # he runs up to somebody rather than between two
			continue
		var takes := absf(angle_difference(a, to)) * RING_R / RUN + HOLD
		if gain / takes > top:
			top = gain / takes
			best = to
	return best


func _series(easy: bool, slack: float, aim: bool) -> Dictionary:
	var out := {"won": 0, "surges": 0, "secs": 0.0}
	for s in 20:
		var got := _play(_rules(easy, s + 1), slack, aim)
		out["won"] += 1 if got[2] else 0
		out["surges"] += got[1]
		out["secs"] += got[0] / 20.0
	print("murk fight, easy %s, slack %.1f, aims %s: %s" % [easy, slack, aim, out])
	return out


func test_possible_but_difficult() -> void:
	var good := _series(false, 0.25, true)
	check(good["won"] == 20 and good["surges"] <= 4, "a careful player should win nearly without a surge: %s" % good)
	check(good["secs"] > 60.0 and good["secs"] < 130.0, "a clean win takes one to two minutes: %.0f s" % good["secs"])
	var fair := _series(false, 0.9, false)
	check(fair["won"] >= 18, "an ordinary player gets there: %s" % fair)
	check(fair["secs"] > good["secs"] + 4.0, "and it costs them: %.0f s against %.0f s" % [fair["secs"], good["secs"]])
	var slack := _series(false, 1.8, false)
	check(slack["surges"] >= 5 or slack["won"] < 20, "a slack player loses ground: %s" % slack)
	var easy := _series(true, 1.8, false)
	check(easy["won"] == 20, "easy mode carries a slack player through: %s" % easy)


func test_standing_still_never_wins() -> void:
	var r := _rules(false, 3)
	for k in 200:
		r.fart(r.spots[0])
		for j in 22:
			r.step(0.05)
	check(not r.won and r.song == 0.0, "farting on the spot got the tune to %.2f" % r.song)


func test_a_surge_costs_the_verse_only() -> void:
	var r := _rules(false, 1)
	r.song = 1.7
	r.going = true
	r.step(0.01)
	check(r.surges == 1 and r.song == 1.0, "a surge went back to %.2f after verse one" % r.song)
	check(r.awake() == r.spots.size(), "the flash gives everybody a start")


func test_a_fart_too_soon_is_mended() -> void:
	var was: Dictionary = GameState.flags.duplicate()
	GameState.reset()
	for id in MurkFight.ORGAN:
		GameState.set_npc_flag(id, "woken", true)
	MurkFight.mend()
	for id in MurkFight.ORGAN:
		check(GameState.get_npc_flag(id, "woken") != true, "%s goes back to sleep before the murk comes" % id)
		GameState.set_npc_flag(id, "woken", true)
	GameState.set_flag("murk_arrived")
	MurkFight.mend()
	check(GameState.get_npc_flag("organ_1", "woken") == true, "once the murk is in, whoever is awake stays awake")
	GameState.set_flag("wickwater_done")
	MurkFight.mend()
	check(int(GameState.get_flag("murk_verses", 0)) == MurkFightRules.VERSES, "a save stuck after the push ticks the step")
	GameState.reset()
	GameState.flags.merge(was)
