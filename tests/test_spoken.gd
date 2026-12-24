extends SmokeTest
## Spoken lines (THE-326): the recording plays when there is one, and babble covers for it when there isn't.

const SPEAKER := "Fennick"
const LINE := "And... no. No. Stop. We haven't started, and already it's wrong."


func _exit_tree() -> void:
	GameSettings.spoken_voices = true


func test_the_clip_name_is_the_one_the_recording_tool_gives() -> void:
	check(Spoken.key("Firefly", "There you are.") == "1ce275fd316e", "Spoken.key no longer matches tools/voice/spoken/lines.py")


func test_a_recorded_line_speaks_and_the_switch_stops_it() -> void:
	GameSettings.spoken_voices = true
	check(Spoken.clip(SPEAKER, LINE) != null, "Fennick's first line has no recording")
	check(Spoken.seconds(SPEAKER, LINE) > 1.0, "Fennick's first line is too short to be all of it")
	check(Spoken.clip(SPEAKER, "Words nobody has recorded.") == null, "a line with no recording found one")
	var babble := Babble.new()
	add_child(babble)
	babble.say(SPEAKER, LINE)
	check(babble._line.playing, "the recording didn't play")
	babble.stop()
	check(not babble._line.playing, "the recording went on after the line was closed")
	GameSettings.spoken_voices = false
	check(Spoken.clip(SPEAKER, LINE) == null, "a recording played with Spoken voices off")
	babble.queue_free()
	await frames(1)
