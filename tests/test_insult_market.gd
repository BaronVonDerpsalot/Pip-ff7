extends SmokeTest
## The Floating Market's insult game (THE-428): the bits fit together any way round, a good insult is worth more than a bad one, and
## somebody who has understood Dolores can beat all seven stalls and Mortlake, while somebody who guesses mostly can't.

const SCENE := "res://scenes/grey/insult_market.tscn"

var _arena: MinigameArena
var _game: InsultMarket
var _rng := RandomNumberGenerator.new()


func _open(flag := "") -> void:
	if flag != "":
		GameState.set_flag(flag)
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


func _right(about: String, slot: String, ids: Array[String], built: Array[String]) -> String:
	var b := InsultRound.bank()
	for id in ids:
		if slot == "look" and id == about or slot == "like" and (b.pictures[id].suits as Array).has(built[0]) \
				or slot == "land" and b.pictures[built[1]].tail == id:
			return id
	return ""


func test_bank() -> void:
	var b := InsultRound.bank()
	check((b.stalls as Array).size() == 8 and b.stalls[-1].id == "mortlake", "seven stalls, then Mortlake")
	for id: String in b.pictures:
		var p: Dictionary = b.pictures[id]
		check(b.tails.has(p.tail), "%s has no ending" % id)
		for o: String in p.suits:
			check(b.openings.has(o), "%s suits no such opening: %s" % [id, o])
	for id: String in b.tails:
		for p: String in b.tails[id].also:
			check(b.pictures.has(p), "%s ends no such picture: %s" % [id, p])
	for s: Dictionary in b.stalls:
		var about := {}
		for c: Dictionary in s.cues:
			about[c.about] = true
			check(b.openings.has(c.about), "%s talks about no such thing: %s" % [s.id, c.about])
		check(about.size() >= 3, "%s needs three things to talk about, for three openings" % s.id)
		check((s.run as Array).size() >= 3, "%s needs three for Pip to go off on" % s.id)


func test_bits() -> void:
	for n in 40:
		for s: Dictionary in InsultRound.bank().stalls:
			var r := InsultRound.new(s, _rng)
			var insults := 0
			while not r.won():
				var cue := r.next()
				var built: Array[String] = []
				for slot: String in ["look", "like", "land"]:
					var ids: Array[String] = r.openings(cue) if slot == "look" else (r.pictures(built[0]) if slot == "like" else r.tails(built[1]))
					check(ids.size() == 3, "three to pick from, not %s" % [ids])
					var right := _right(cue.about, slot, ids, built)
					check(right != "", "%s: nothing right among %s" % [s.id, ids])
					built.append(right)
				check(r.judge(cue, built[0], built[1], built[2]).laughs == 3, "three laughs")
				insults += 1
			check(insults == (4 if s.id == "mortlake" else 2) and not r.lost(), "two good ones beat %s, not %d" % [s.id, insults])


func test_what_it_sounds_like() -> void:
	var r := InsultRound.new(InsultRound.bank().stalls[0], _rng)
	check(r.said("walk", "step", "where") == "You walk like someone's told you there's a step and won't say where.", r.said("walk", "step", "where"))
	check(r.said("dance", "wasp", "stop") == "You dance like you've a wasp in your trousers.", "he can leave it there")
	check(r.judge({"about": "smell"}, "walk", "chin", "lost").laughs == 0 and r.duds == 1, "a terrible one is a dud")
	check(r.judge({"about": "walk"}, "walk", "step", "lost").laughs == 2 and r.duds == 1, "a near one isn't")
	check(r.judge({"about": "stand"}, "laugh", "goose", "mention").laughs == 2, "some endings do for more than their own")
	var both := InsultRound.new(InsultRound.bank().stalls[4], _rng)
	check(both.said("look", "chin", "turns").begins_with("You two look like"), "both of the Haddows")


func test_somebody_who_listened_beats_everybody() -> void:
	await _open()
	var built: Array[String] = []
	_game.answer = func(_r: InsultRound, cue: Dictionary, slot: String, ids: Array[String]) -> String:
		if slot == "look":
			built.clear()
		built.append(_right(cue.about, slot, ids, built))
		return built[-1]
	await _game.duel(0)
	check(_game.met and _game.stalls[0].beaten and _game.beaten() == 1, "Dolores gives the lesson, and that is her done")
	var stages := []
	for i in range(1, 7):
		stages.append(_game.stage())
		await _game.duel(i)
		check(_game.stalls[i].beaten and not _game._busy, "%s can be beaten" % _game.stalls[i].name)
	check(stages[0] == 0 and stages[-1] == 2, "he goes from mortified to unbearable: %s" % [stages])
	check(_game.gulled, "there was a gull")
	await _game.duel(7)
	check(_game.finished_her and _game._state == "won", "Mortlake is beaten")
	await _close()


func test_guessing_and_manners_get_nowhere() -> void:
	await _open(InsultMarket.TRY_OWN)
	check(_game.met and not GameState.get_flag(InsultMarket.TRY_OWN), "the lesson is taken as done, for this visit only")
	_game.answer = func(_r: InsultRound, _c: Dictionary, _s: String, _ids: Array[String]) -> String: return ""
	await _game.duel(1)
	check(not _game.stalls[1].beaten and int(_game.stalls[1].price) > InsultMarket.PRICE, "nice puts the price up")
	_game.answer = func(_r: InsultRound, cue: Dictionary, slot: String, ids: Array[String]) -> String:
		for id in ids:
			if slot != "look" or id != cue.about:
				return id
		return ids[0]
	await _game.duel(7)
	check(not _game.stalls[7].met and not _game._busy, "Mortlake won't look at him yet")
	await _close()
	var won := 0
	for n in 400:
		var r := InsultRound.new(InsultRound.bank().stalls[n % 7], _rng)
		while not r.won() and not r.lost():
			var cue := r.next()
			var o := r.openings(cue)[0]
			var p := r.pictures(o)[0]
			r.judge(cue, o, p, r.tails(p)[0])
		won += int(r.won())
	print("insult: guessing beats a stall %d times in 100" % roundi(won / 4.0))
	check(won < 200, "guessing shouldn't win most of the time: %d in 400" % won)


func test_words_are_all_there() -> void:
	await _open(InsultMarket.TRY_MORTLAKE)
	check(_game.beaten() == 7, "everybody but Mortlake")
	var ids := ["intro", "shore", "lesson_right", "lesson_done", "own_first", "bad_look", "bad_like", "bad_land", "bad_all", "worst_kept", "worst_back",
			"haddows_first", "dolores_more", "florian_more", "warm_lose", "brilliant_lose", "warm_firefly", "brilliant_firefly",
			"brilliant_before_madam", "cautious_after", "warm_after"]
	for part: Array in InsultMarket.LESSON:
		ids.append(part[0])
		ids.append_array((part[3] as Array).filter(func(id: String) -> bool: return id != ""))
	for s: Dictionary in _game.stalls:
		ids.append_array(["%s_lose" % s.id, "%s_polite" % s.id])
		if s.id != "mortlake":
			ids.append("%s_win" % s.id)
	for how: String in ["cautious", "warm", "brilliant"]:
		ids.append_array([how + "_before", how + "_win"])
	for k: String in ["early", "start", "3", "6", "9", "slip", "last", "end", "after"]:
		ids.append("mortlake_" + k)
	for id: String in ids:
		check(not _game.lines_of(id).is_empty(), "no %s" % id)
	for l in _game.lines_of("bad_like", {"who": "Dolores", "thing": "GOOSE"}):
		check(l.speaker == "Dolores" and "GOOSE" in l.text and not "{" in l.text, "filled in: %s" % l)
	await _close()
