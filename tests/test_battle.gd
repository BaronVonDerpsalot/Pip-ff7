extends SmokeTest
## The battle (THE-148): its data files check out against docs/recipes/battle-data.md, its plain-number rules hold,
## the input actions it reads exist, and every group of foes can be fought: the fight scene builds, and one fight
## played by its autopilot (Combat.autopilot) runs to the end.


## Every test starts from a fresh lab run with the autopilot on; the runner has no setup step, so each calls this.
func _reset() -> void:
	Combat.lab = true
	Combat.lab_firefly = true
	Combat.autopilot = true
	Combat.return_to = ""
	Combat.reset_lab()


## The runner frees this node after the file: put the battle's switches back.
func _exit_tree() -> void:
	Combat.autopilot = false
	Combat.lab = false
	Combat.reset_lab()
	Engine.time_scale = 1.0


func test_data_files_are_valid() -> void:
	_reset()
	for line in BattleData.problems():
		fail(line)
	check(not BattleData.foe_ids().is_empty(), "no foes were read")
	check(not BattleData.group_ids().is_empty(), "no groups were read")
	check(not BattleData.farts().is_empty(), "no farts were read")
	check(not BattleData.firefly_moves().is_empty(), "no Firefly moves were read")


## A foe's move that readies another names a move that exists, and every foe has a way to be picked.
func test_every_foe_can_pick_a_move() -> void:
	_reset()
	for id: String in BattleData.foe_ids():
		var f := BattleFoe.new(id)
		for i in 20:
			check(not f.pick_move().is_empty(), "%s picked no move" % id)
		f.angry = true
		check(not f.pick_move().is_empty(), "%s picked no move once angry" % id)


func test_run_chance() -> void:
	_reset()
	var slow := Combat.run_chance(6.0)
	var fast := Combat.run_chance(2.0)
	check(slow > fast, "running should be easier from slow foes")
	check(Combat.run_chance(2.0, 3) > fast, "each failed try should help the next")
	for c: float in [Combat.run_chance(0.1), Combat.run_chance(99.0), Combat.run_chance(2.0, 50)]:
		check(c >= Combat.RUN_MIN and c <= Combat.RUN_MAX, "run chance %f is out of bounds" % c)


func test_light_and_feeding() -> void:
	_reset()
	check(Combat.light_drain(10, 40) == 6, "10 damage should cost 6 Light")
	check(Combat.light_drain(100, 4) == 4, "a hit can't drain more Light than she has")
	check(Combat.light_drain(1, 40) == 1, "any hit drains at least 1")
	check(Combat.feed_gain(0, 40) == Combat.FEED_LIGHT, "a feed should give its full Light")
	check(Combat.feed_gain(35, 40) == 5, "a feed can't pass the top")
	check(Combat.feed_gain(40, 40) == 0, "a full Firefly gets nothing")


func test_glow_hurts_murk_more() -> void:
	_reset()
	var glow := {}
	for m: Dictionary in BattleData.firefly_moves():
		if m["id"] == "glow":
			glow = m
	var murk := Combat.firefly_damage(glow, ["murk"])
	var plain := Combat.firefly_damage(glow, [])
	check(murk.x > plain.y, "Glow should do far more to murk (%s) than to others (%s)" % [murk, plain])


func test_timing_grades() -> void:
	_reset()
	check(Combat.graded(20, "good") == 20, "a good fart is normal damage")
	check(Combat.graded(20, "perfect") > 20, "a perfect fart does more")
	check(Combat.graded(20, "miss") == 10, "a missed one does half")
	check(Combat.graded(1, "miss") == 1, "a hit never does 0")
	check(Combat.graded(0, "perfect") == 0, "no damage stays none")


func test_levelling_in_the_lab() -> void:
	_reset()
	var gained := Combat.add_rewards(Combat.exp_for(1) + 5, 10)
	check(gained == 1, "EXP for a level should give one")
	check(Combat.level() == 2 and Combat.pebbles() == 10, "level and pebbles should carry")
	check(Combat.max_hp() > Combat.PIP_HP and Combat.light_max() > Combat.LIGHT_MAX, "a level adds health and Light")
	Combat.add_rewards(999999, 0)
	check(Combat.level() == Combat.LEVEL_CAP, "levels stop at the cap")


func test_lab_progress_leaves_the_run_alone() -> void:
	_reset()
	var before := GameState.pebbles
	Combat.add_rewards(10, 50)
	Combat.add_item("berry")
	check(GameState.pebbles == before, "a lab win must not touch the run's pebbles")
	check(not GameState.has_item("berry"), "a lab item must not go in the run's bag")


func test_unlearned_farts_stay_hidden() -> void:
	_reset()
	Combat.lab = false
	var known := Combat.farts().size()
	for f: Dictionary in BattleData.farts():
		if f["learned"] != "start":
			check(not Combat.farts().has(f), "%s isn't learned yet" % f["id"])
	check(known >= 1, "the starting farts should be known")


func test_input_actions() -> void:
	_reset()
	for action: String in ["battle_feed", "battle_run", "cancel", "talk"]:
		check(InputMap.has_action(action), "no input action %s" % action)
		var key := false
		var pad := false
		for e in InputMap.action_get_events(action):
			key = key or e is InputEventKey
			pad = pad or e is InputEventJoypadButton
		check(key and pad, "%s needs a key and a pad button" % action)


## Every group's fight scene builds and ticks a few frames.
func test_every_group_builds() -> void:
	_reset()
	for id: String in BattleData.group_ids():
		Combat.group = id
		var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
		add_child(fight)
		await frames(3)
		check(fight.foes.size() == (BattleData.group(id)["foes"] as Array).size(), "%s: wrong number of foes" % id)
		fight.queue_free()
		await frames(2)


func _fight(group: String) -> TurnFight:
	Combat.group = group
	var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	fight.set_process(false)
	add_child(fight)
	return fight


## Pip going down isn't the end while Firefly is lit: she fights on, and is the only one who can revive him. It's
## game over when he's down and she's dim, or he's down alone.
func test_pip_down_and_game_over() -> void:
	_reset()
	var fight := _fight("murk_blob")
	await frames(2)
	check(fight.firefly and fight.light > 0, "Firefly should be in the fight and lit")
	fight._hurt_pip(9999)
	check(fight.pip_down and fight.pip_hp == 0, "Pip should be down")
	check(not fight._party_out(), "Firefly is lit, so it isn't game over")
	var rows := fight._firefly_rows()
	var salts := false
	for r: Dictionary in rows:
		salts = salts or r["effect"] == "revive"
	check(salts, "Firefly's list should offer Pong salts while Pip is down")
	fight._pip_revives(0.25)
	check(not fight.pip_down and fight.pip_hp == ceili(fight.pip_max * 0.25), "Pong salts bring back a quarter of his health")
	fight._hurt_pip(9999)
	fight.light = 0
	check(fight._party_out(), "Pip down and Firefly dim is game over")
	fight.queue_free()
	await frames(2)
	Combat.lab_firefly = false
	var solo := _fight("murk_blob")
	await frames(2)
	solo._hurt_pip(9999)
	check(solo._party_out(), "Pip down with no Firefly is game over")
	solo.queue_free()
	await frames(2)


## Treat effects come from items.json: buffs, cures and a relight, without a line of code per treat.
func test_treats() -> void:
	_reset()
	var fight := _fight("murk_blob")
	await frames(2)
	fight._give_buffs({"haste": 20, "protect": 20, "regen": 20, "power": true})
	check(fight.haste > 0.0 and fight.protect > 0.0 and fight.regen > 0.0 and fight.power_up, "buffs should all start")
	fight.pip_stinky = 5.0
	fight.murky = 5.0
	fight._cure_pip(["stinky", "murky"])
	check(fight.pip_stinky == 0.0 and fight.murky == 0.0, "a cure should clear what it names")
	fight.light = 0
	fight._give_light(20)
	check(fight.light == 20, "a relight should light a dim Firefly")
	var found := {}
	for it: Dictionary in Combat.items():
		found[it["id"]] = true
	for id in ["ice_lolly", "ice_cream", "pong_salts", "sherbet_spark", "pond_mint"]:
		check(found.has(id), "the treat %s should exist" % id)
	fight.queue_free()
	await frames(2)


## One whole fight against three foes, with Firefly, played by the autopilot at high speed.
func test_a_fight_runs_to_the_end() -> void:
	_reset()
	Combat.group = "murk_mix"
	Engine.time_scale = 8.0
	var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	add_child(fight)
	var result := [""]
	fight.fight_over.connect(func(r: String) -> void: result[0] = r)
	# Headless frames are quick and short, so give it real time rather than a number of frames.
	var started := Time.get_ticks_msec()
	while result[0] == "" and Time.get_ticks_msec() - started < 120000:
		await get_tree().process_frame
		# A hit's pause puts the speed back to 1 when it ends.
		if Engine.time_scale == 1.0:
			Engine.time_scale = 8.0
	check(result[0] in ["won", "lost", "ran", "freed"], "the fight never ended (menu %s, busy %s, queue %d, pip %d, foes %s)" % [
			fight.menu, fight._busy, fight._queue.size(), fight.pip_hp, fight.foes.map(func(f: BattleFoe) -> int: return f.hp)])
	if result[0] == "won":
		check(Combat.exp_total() > 0, "a win should give EXP")
	fight.queue_free()
	await frames(2)


## Foes wait for as long as a window is open, unless Options says otherwise.
func test_foes_wait_for_the_player() -> void:
	_reset()
	Combat.autopilot = false
	var pace: int = GameSettings.value("battle_pace")
	var fight := _fight("murk_blob")
	await frames(2)
	for menu: TurnFight.Menu in [TurnFight.Menu.COMMANDS, TurnFight.Menu.FIREFLY]:
		fight.menu = menu
		GameSettings.set_value("battle_pace", 0)
		check(fight._choosing(), "foes should wait at the first window")
		GameSettings.set_value("battle_pace", 1)
		check(fight._choosing() == (menu == TurnFight.Menu.FIREFLY), "'Wait in lists' should wait for Firefly's list, not Pip's first window")
	fight.menu = TurnFight.Menu.TARGET
	check(fight._choosing(), "'Wait in lists' should wait once a target is being picked")
	GameSettings.set_value("battle_pace", 2)
	check(not fight._choosing(), "'Never wait' waited")
	GameSettings.set_value("battle_pace", pace)
	fight.queue_free()
	await frames(2)


## Everything that can land on Pip has its words, and is told on a card only once.
func test_statuses_are_explained() -> void:
	_reset()
	for id: String in ["murky", "stinky", "sleepy", "hypno"]:
		var s := BattleData.status(id)
		check(not s.is_empty() and String(s.get("short", "")) != "", "%s has no words" % id)
		for key: String in ["what", "out"]:
			check(not BattleData.status_words(s, key).contains("{"), "%s's %s has a gap left in it" % [id, key])
	Combat.forget_cards()
	check(Combat.first_time("murky"), "the first murky should get its card")
	check(not Combat.first_time("murky"), "the second murky should not")
	GameState.flags.erase("battle_told")
	SaveGame.new_game()
	check(not Combat.first_time("murky"), "a run that starts over should not bring the card back")
	Combat.forget_cards()


## The music follows the fight, and doesn't flicker when the health sits on a line.
func test_fight_music_follows() -> void:
	for want: Array in [[1.0, 1.0, "even"], [0.9, 0.4, "well"], [0.4, 0.9, "badly"], [0.25, 0.4, "badly"], [0.2, 0.2, "wire"], [0.8, 0.1, "well"]]:
		check(FightMusic.how(want[0], want[1]) == want[2], "Pip %.2f, foes %.2f is %s" % [want[0], want[1], FightMusic.how(want[0], want[1])])
	check(FightMusic.how(0.33, 0.2) != "wire" and FightMusic.how(0.33, 0.2, "wire") == "wire", "one small heal shouldn't leave the wire")
	var t := MusicTrack.load_json(FightMusic.STAND_IN)
	check(t.errors.is_empty(), "the stand-in: %s" % [t.errors])
	for state: String in FightMusic.PARTS:
		check(t.mood_index(state) >= 0, "the stand-in has no %s" % state)
	for path: String in t.stem_files:
		check(absf((load(path) as AudioStream).get_length() - t.loop_seconds()) < 0.01, "%s isn't one loop long" % path)


## With too little Light for any move Firefly gets no window, so she can't hold the fight up.
func test_only_the_road_has_the_new_fight_music() -> void:
	check(FightMusic.road_track() != "", "there is always something to play")
	var music := Music.new()
	add_child(music)
	var before := Combat.on_top
	Combat.on_top = false
	check(FightMusic.new(music)._path == FightMusic.track(), "a fight that isn't on the road keeps the old music")
	Combat.on_top = before
	music.free()
	for pool: Array in ScreenMusic.data()["pools"].values():
		for id: String in pool:
			check((ScreenMusic.data()["tracks"] as Dictionary).has(id), "%s is in a pool and has no track" % id)


func test_dim_firefly_lets_pip_act() -> void:
	_reset()
	var fight := _fight("murk_blob")
	await frames(2)
	fight.light = 1
	check(not fight._firefly_can_act(), "1 Light should buy nothing")
	fight.light = 40
	check(fight._firefly_can_act(), "a full Firefly should act")
	fight.queue_free()
	await frames(2)


func test_the_fart_tap() -> void:
	for go: Array in [[0.0, "perfect", "perfect"], [0.07, "perfect", "perfect"], [0.11, "good", "perfect"], [0.18, "good", "good"], [0.25, "miss", "good"], [0.4, "miss", "miss"]]:
		for side in [-1.0, 1.0]:
			var t: float = FartRing.MEETS + side * float(go[0])
			check(FartRing.graded_at(t) == go[1], "%.2f s off is %s" % [side * go[0], FartRing.graded_at(t)])
			check(FartRing.graded_at(t, true) == go[2], "%.2f s off is %s when roomier" % [side * go[0], FartRing.graded_at(t, true)])
	Engine.time_scale = 1.0   # the fights before ran fast, and the ring goes by real time
	await get_tree().process_frame
	var got: Array[String] = []
	for press in [true, false]:
		var ring := FartRing.new()
		ring.done.connect(func(how: String) -> void: got.append(how))
		get_tree().root.add_child(ring)
		ring.set_process(false)
		if press:
			ring._process(FartRing.MEETS)
			ring.tap()
			ring.tap()
		else:
			ring._process(FartRing.TIME)
		ring.queue_free()
	check(got == ["perfect", "miss"], "one press counts, and none is a miss: %s" % [got])
	check(BattleData.status("tap").has("what"), "the card that explains it")


## What a fart asks for before its ring closes.
func test_the_fart_combos() -> void:
	Engine.time_scale = 1.0
	await get_tree().process_frame
	var long: Array = BattleData.farts().map(func(f: Dictionary) -> int: return String(f["combo"]).count(" "))
	check(long.min() == 1 and long.max() == 9, "from two presses to ten: %s" % [long])
	var ring := func(combo: String) -> FartRing:
		var it := FartRing.new()
		it.steps = FartRing.steps_of(combo)
		get_tree().root.add_child(it)
		it.set_process(false)
		return it
	var clean: FartRing = ring.call("left right talk")
	clean._process(0.5)
	check(not clean.closing() and clean._t == 0.0, "the ring waits for the combo")
	for way: Vector2 in [Vector2(-0.4, 0.0), Vector2(-1.0, 0.1), Vector2(-0.8, 0.3), Vector2(0.1, 0.0), Vector2(0.9, 0.0)]:   # a stick, wobbles and all
		clean.stick(way)
	check(clean.closing() and clean.slips == 0, "the stick counts once each way")
	clean._process(FartRing.MEETS)
	clean.press(&"talk")
	check(clean.grade == "perfect", "in and on time is %s" % clean.grade)
	var slip: FartRing = ring.call("left right talk")
	for what: StringName in [&"left", &"up", &"right"]:
		slip.press(what)
	slip._process(FartRing.MEETS)
	slip.press(&"talk")
	check(slip.slips == 1 and slip.grade == "good", "a slip is never perfect: %s" % slip.grade)
	var late: FartRing = ring.call("left right talk")
	late._process(late.left + 0.01)
	check(late.grade == "miss", "too slow is a miss")
	var turn: FartRing = ring.call("left up right down left talk")
	for i in 80:   # once round and a bit, without letting go
		turn.stick(Vector2.LEFT.rotated(TAU * 1.05 * i / 79.0))
	check(turn.closing() and turn.slips == 0, "round in a circle does Tide-turner's (%d in, %d slips)" % [turn.at_step, turn.slips])
	for it: FartRing in [clean, slip, late, turn]:
		it.queue_free()


## Everybody's words: each fart and each scene has some before, some for whoever got it and some after, and they fit.
func test_fight_talk() -> void:
	var lines := FightTalk.lines()
	var wanted: Array[String] = ["hit", "hit miss", "after miss", "after perfect", "sick", "burst", "start", "waiting", "won"]
	for f: Dictionary in BattleData.farts():
		if f["id"] == "compost":
			for scene in CompostShows.ALL:
				wanted.append_array(["compost " + scene, "hit compost " + scene, "after compost " + scene])
		else:
			wanted.append_array([f["id"], "after " + String(f["id"])])
			if f["target"] != "self":
				wanted.append("hit " + String(f["id"]))
	for cue in wanted:
		check(not (lines.get(cue, []) as Array).is_empty(), "nobody has anything to say for \"%s\"" % cue)
	for cue: String in lines:
		for entry: Array in lines[cue]:
			for l: Dictionary in entry:
				check(l["who"] in ["Pip", "Firefly", "Blob", "Blobling", "Brute", "Swirly", "Foe"], "%s: who is %s?" % [cue, l["who"]])
				check(String(l["text"]).length() in range(2, 67), "%s: \"%s\" is %d letters" % [cue, l["text"], String(l["text"]).length()])
				check(l["who"] == "Pip" or not "peach" in String(l["text"]).to_lower(), "%s: only strangers say that" % cue)
	for row: Array in FightTalk.FOES.values():
		check(Babble.has_voice(row[1]), "%s has no voice" % row[0])


func test_compost_takes_turns() -> void:
	CompostShows.bag = []
	for lap in 3:
		var seen := {}
		var last := CompostShows._last
		for i in CompostShows.ALL.size():
			var now := CompostShows.draw()
			check(now != last, "%s twice running" % now)
			last = now
			seen[now] = true
		check(seen.size() == CompostShows.ALL.size(), "all of them before any comes again: %s" % [seen.keys()])
