extends SmokeTest
## One voice at a time, by importance, and the music making room (SoundMix): THE-381.

const LONG := "One long thing after another, and another, and then some more of it, and that is not the end."


func _voice(rank: SoundMix.Rank) -> Babble:
	var b := Babble.new()
	b.rank = rank
	add_child(b)
	return b


func test_a_call_cuts_off_a_chat() -> void:
	var chat := _voice(SoundMix.Rank.CHAT)
	var caller := _voice(SoundMix.Rank.CALL)
	await frames(3)
	chat.say("Firefly", LONG)
	check(chat.speaking() and not SoundMix.wanted(), "Firefly never started")
	caller.say("villager", LONG)
	check(SoundMix.rank_now() == SoundMix.Rank.CALL and SoundMix.wanted(), "the caller hasn't got the floor")
	chat.say("Firefly", LONG)
	await frames(12)
	check(not chat.speaking() and caller.speaking(), "Firefly talks over somebody calling")
	caller.stop()
	await frames(12)
	chat.say("Firefly", LONG)
	check(chat.speaking(), "and never gets another word in")
	chat.free()
	caller.free()
	check(SoundMix.rank_now() == SoundMix.NOBODY, "somebody who is gone still has the floor")


func test_the_beds_sink_and_come_back() -> void:
	var caller := _voice(SoundMix.Rank.CALL)
	await frames(3)
	caller.say("villager", LONG)
	await get_tree().create_timer(0.7).timeout
	var bus := AudioServer.get_bus_index(GameSettings.BEDS)
	check(AudioServer.get_bus_volume_db(bus) < -9.0, "the crowd didn't sink for a call (%.1f dB)" % AudioServer.get_bus_volume_db(bus))
	check(AudioServer.get_bus_send(bus) == &"Effects", "the Effects slider has lost the crowd")
	caller.stop()
	await get_tree().create_timer(4.0).timeout
	check(AudioServer.get_bus_volume_db(bus) > -0.5, "and never came back")
	caller.free()


func test_a_chat_leaves_off_for_a_call() -> void:
	GameState.reset()
	var caller := _voice(SoundMix.Rank.CALL)
	await frames(3)
	caller.say("villager", LONG)
	var host := Node3D.new()
	add_child(host)
	var chat := RoadChat.new()
	host.add_child(chat)
	chat.setup(host, host)
	for i in 100:
		chat.tick(0.1, true, false, "")
	check(not chat.talking(), "Pip and Firefly chat over somebody calling")
	host.free()
	caller.free()


func test_every_voice_is_levelled() -> void:
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/levels.json"))
	for who: String in DirAccess.get_directories_at("res://assets/voice"):
		for file in DirAccess.get_files_at("res://assets/voice/" + who):
			if file.ends_with(".ogg"):
				check(levels.has(who + "/" + file.get_basename()), "%s/%s has no level: run python3 tools/voice/level_banks.py" % [who, file])


func test_the_whole_is_kept_under_full() -> void:
	GameSettings.apply_volumes()
	var limiters := 0
	for i in AudioServer.get_bus_effect_count(0):
		limiters += int(AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter)
	check(limiters == 1, "%d limiters on the Master bus" % limiters)
