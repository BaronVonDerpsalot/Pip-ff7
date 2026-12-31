extends "res://scratch/divide_quest/scenes.gd"
## The talks in the cave and on the bench for real, a picture on every line. As scratch/divide_quest/scenes.gd. Parts: wilf flask meet view after
func _at_wilf() -> void:
	pip.put(folk.cave._spot + folk.cave._in * 1.5 + Vector3(0.6, 0.05, 0))
	_follow(1.0, true)
	await _wait_frames(20)
func wilf() -> void:
	await _at_wilf(); await _shot("wilf_there")
	folk.talk(folk.who("wilf"))
	await _play("wilf")
	if folk.cave.game != null:
		await _wait_frames(30); await _shot("wilf_dig")
		folk.cave.game.rules.found = true; folk.cave.game.rules.got = 2; MinigameLink.leave()
		await _play("flask")
func meet() -> void:
	for k in ["cave_wilf", "cave_flask", "cave_sandwich"]: folk.heard[k] = 1
	await _at_wilf()
	folk.cave._back(2, 3)
	await _play("meet")
	await _wait_frames(60); await _shot("meet_after")
func view() -> void:
	for k in ["cave_wilf", "cave_flask", "cave_sandwich", "cave_found"]: folk.heard[k] = 1
	folk.cave.stand()
	pip.put(folk.cave.bench() + Vector3(0.6, 0.1, 1.2)); _follow(1.0, true); await _wait_frames(20)
	await _shot("view_before")
	_sit()
	await _play("view")
	await _shot("view_after")
