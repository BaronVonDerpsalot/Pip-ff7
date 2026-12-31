extends SmokeTest
## The Floating Market's insult game (THE-428): the bank holds together, a round is worth what the plan says, and somebody who listens can
## beat all seven stalls and Mortlake, while somebody who doesn't gets nowhere.

const SCENE := "res://scenes/grey/insult_market.tscn"

var _arena: MinigameArena
var _game: InsultMarket
var _rng := RandomNumberGenerator.new()


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as InsultMarket
	_game.quick = true
	await frames(2)
	_game._talk()


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("insult_market_done")
	GameState.clear_flag(InsultMarket.TRY_MORTLAKE)


func test_bank() -> void:
	var bank := InsultRound.bank()
	var lines: Dictionary = bank.lines
	var places: Array = (bank.stalls as Array).map(func(s: Dictionary) -> String: return s.id)
	check(places.size() == 8 and places[-1] == "mortlake", "seven stalls, then Mortlake: %s" % [places])
	var answered := {}
	for s: Dictionary in bank.stalls:
		for b: Dictionary in s.boasts:
			answered[b.win] = true
			for id: String in InsultRound.answers(b) + (b.get("never", []) as Array):
				check(lines.has(id), "%s: no line called %s" % [s.id, id])
			for id: String in b.get("never", []):
				check(not InsultRound.answers(b).has(id), "%s: %s is both right and never offered" % [s.id, id])
	for id: String in lines:
		check(lines[id].by == "" or answered.has(id), "%s answers nothing" % id)
		check(lines[id].at in places + ["start", ""], "%s is heard nowhere: %s" % [id, lines[id].at])


func _round(stall: int, owned: Array[String]) -> InsultRound:
	return InsultRound.new(InsultRound.bank().stalls[stall], owned, _rng)


func _all() -> Array[String]:
	var out: Array[String] = []
	out.assign(InsultRound.bank().lines.keys())
	return out


func test_offers() -> void:
	for n in 60:
		for stall in 8:
			var r := _round(stall, _all())
			for k in 3:
				var b := r.next()
				var offered := r.offer(b)
				check(offered.size() == 4, "four choices, not %d" % offered.size())
				var right := offered.filter(func(id: String) -> bool: return InsultRound.answers(b).has(id) and not r.used.has(id))
				check(right.size() == 1, "one of them right, not %s, to %s" % [right, b.says])
				check(r.say(b, right[0]) == "win", "and it wins")
			check(r.won() == (stall < 7), "three wins beat a stall, not Mortlake")


func test_what_a_line_is_worth() -> void:
	var r := _round(0, _all())
	var b: Dictionary = r.stall.boasts[1]   # the weddings
	check(r.say(b, "ducks") == "spare" and r.misses == 0, "a line for anybody costs nothing")
	check(r.say(b, "ducks") == "heard" and r.misses == 1, "but not twice")
	check(r.say(b, "left") == "not_said" and r.misses == 2, "about her, but not what she said")
	check(not r.used.has("left"), "and he can still use it when it fits")
	check(r.say(b, "thief") == "not_me" and r.lost(), "about somebody else, and that is three")
	var h := _round(4, _all())
	h.say(h.stall.boasts[0], "same_ears")
	check(h.say(h.stall.boasts[5], "church") == "one" and h.points == 0, "only one of the Haddows: a point lost")
	var few: Array[String] = ["ducks", "dark"]
	var t := _round(1, few)
	check(t.say(t.stall.boasts[6], "ducks") == "taught" and few.has("thief") and t.misses == 0, "nothing for it: he is given it, free")


## Walks by every boat first, or not, then takes them on in order. `skill` picks.
func _play(listen: bool, skill: Callable) -> void:
	await _open()
	_game.answer = skill
	await _game.duel(0)
	if listen:
		for i in 7:
			for k in InsultMarket.OVERHEARD:
				var id := _game.next_shout(i)
				if id != "":
					_game.learn(id)


func test_a_listener_beats_everybody() -> void:
	var stages := []
	await _play(true, func(r: InsultRound, b: Dictionary, offered: Array[String]) -> String:
		var right := r.fit(b)
		return right if right != "" else offered[0])
	check(_game.met and _game.stalls[0].beaten, "Dolores is beaten first, with what she teaches him")
	for i in range(1, 7):
		stages.append(_game.stage())
		await _game.duel(i)
		check(_game.stalls[i].beaten, "%s can be beaten" % _game.stalls[i].name)
	check(stages[0] == 0 and stages[-1] == 2, "he goes from mortified to unbearable: %s" % [stages])
	check(_game.missing().is_empty(), "he has everything Mortlake needs: %s" % [_game.missing()])
	await _game.duel(7)
	check(_game.finished_her and _game._state == "won" and _game.gulled, "Mortlake is beaten, and there was a gull")
	await _close()


func test_guessing_and_manners_get_nowhere() -> void:
	await _play(true, func(_r: InsultRound, _b: Dictionary, _o: Array[String]) -> String: return "")
	check(not _game.stalls[0].beaten and int(_game.stalls[0].price) > InsultMarket.PRICE, "nice puts the price up")
	_game.duel(7)
	await frames(6)
	check(not _game.stalls[7].met and not _game._busy, "Mortlake won't look at him yet")
	await _close()
	var won := 0
	for n in 400:
		var r := _round(n % 7, _all())
		while not r.won() and not r.lost():
			var b := r.next()
			r.say(b, r.offer(b)[0])
		won += int(r.won())
	print("insult: guessing beats a stall %d times in 100" % roundi(won / 4.0))
	check(won < 120, "guessing shouldn't win often: %d in 400" % won)


func test_words_are_all_there() -> void:
	await _open()
	var ids := ["intro", "shore", "taught", "lose_tell", "win_gift", "miss_not_said", "miss_not_me", "miss_spare", "miss_heard", "haddows_first", "haddows_one",
			"dolores_more", "florian_more", "warm_lose", "brilliant_lose", "warm_firefly", "brilliant_firefly", "brilliant_before_madam"]
	for s: Dictionary in _game.stalls:
		ids.append_array(["%s_lose" % s.id, "%s_polite" % s.id])
		if s.id != "mortlake":
			ids.append("%s_win" % s.id)
	for how: String in ["cautious", "warm", "brilliant"]:
		ids.append_array([how + "_before", how + "_win"])
	for k: String in ["early", "missing", "start", "1", "3", "5", "slip", "last", "end", "after"]:
		ids.append("mortlake_" + k)
	for id: String in ids:
		check(not _game.lines_of(id).is_empty(), "no %s" % id)
	for l in _game.lines_of("taught", {"who": "Dolores", "line": "X"}):
		check(l.speaker == "Dolores" and "\"X\"" in l.text and not "{" in l.text, "filled in: %s" % l)
	await _close()
