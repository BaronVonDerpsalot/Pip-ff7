extends Node
## The blob's own fight as its review item sets it up: its first move must blind Pip, and the music must follow the
## health. `--own` tries it with a made-up pack where the real fight music will go (and takes it away again).
## Not with --fixed-fps: the music keeps its own time, so the game has to run at the same speed.
##   godot --headless --path . res://scratch/battle/how_it_goes.tscn [-- --own]

const FOLDER := "res://local_music/tracks/fight/"

var bad := 0


func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func _ready() -> void:
	var own := "--own" in OS.get_cmdline_user_args()
	if own and FileAccess.file_exists(FightMusic.OWN):
		print("There is real fight music here already; not touching it.")
		get_tree().quit(1)
		return
	if own:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
		var up := "../../../assets/music/olympus/olympus_"
		var f := FileAccess.open(FightMusic.OWN, FileAccess.WRITE)
		f.store_string(JSON.stringify({"name": "pretend pack", "bpm": 62, "loop_beats": 64,
				"stems": {"drums": up + "full.ogg", "bass": up + "alert.ogg", "guitar": up + "uneasy.ogg", "other": up + "ambient.ogg"},
				"parts": {"beat": ["drums"], "low": ["bass"], "body": ["guitar"], "tune": ["other"]},
				"moods": [{"name": "battle", "mix": {"drums": 1, "bass": 1, "guitar": 1, "other": 1}}]}))
		f.close()
	GameState.flags.clear()
	Combat.forget_cards()
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/murk_blob_fight.json"))
	for flag: String in item["jump"]["flags"]:
		GameState.set_flag(flag, item["jump"]["flags"][flag])
	Combat.lab = false
	GameSettings.set_value("battle_pace", 2)
	var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	add_child(fight)
	var t := 0
	while fight.murky <= 0.0 and t < 3000:
		if fight._waiting_for_a:
			fight._confirmed.emit()
		t += 1
		await get_tree().process_frame
	ok(fight.murky > 0.0 and fight.pip_hp < fight.pip_max, "the blob's first move blinds him, %.0f s in" % (fight._time))
	var mixes := {}
	fight._busy = true   # nobody moves from here on
	for want: Array in [[1.0, 1.0, "even"], [0.9, 0.3, "well"], [0.2, 0.9, "badly"], [0.2, 0.2, "wire"], [0.6, 0.6, "even"]]:
		fight.pip_hp = roundi(fight.pip_max * float(want[0]))
		fight.foes[0].hp = roundi(fight.foes[0].max_hp * float(want[1]))
		await get_tree().create_timer(4.0).timeout
		var shares := {}
		var heard := fight._music._shares()
		for i in heard.size():
			shares[fight._music.track.stems[i]] = snappedf(heard[i], 0.01)
		ok(not mixes.has(want[2]) or mixes[want[2]] == shares, "and the same each time")
		mixes[want[2]] = shares
		ok(fight._fight_music.state == want[2], "Pip %.1f, foe %.1f: %s, playing %s" % [want[0], want[1], fight._fight_music.state, shares])
	ok(mixes["even"] != mixes["well"] and mixes["well"] != mixes["badly"] and mixes["badly"] != mixes["wire"], "each sounds different")
	if own:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FightMusic.OWN))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(bad)
