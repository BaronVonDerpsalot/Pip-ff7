extends SmokeTest
## Pip's walk, face and living portrait (THE-297): the loops fit his speed, and his face follows what he says.


func _pip() -> Node3D:
	var pip := (load(PipLoops.MODEL) as PackedScene).instantiate() as Node3D
	add_child(pip)
	return pip


func test_the_loop_fits_his_speed() -> void:
	var pip := _pip()
	check(PipFace.wake(pip) != null, "he gets a face")
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	for clip: String in ["pip_idle", "pip_walk", "pip_trot", "pip_run", "pip_creep", "pip_fart"]:
		check(anim.has_animation(clip), "he knows " + clip)
	check(PipLoops.gait(3.0, false)[0] == "pip_walk", "slow is a walk")
	check(PipLoops.gait(14.7, false)[0] == "pip_trot", "the town's walk is a trot")
	check(PipLoops.gait(29.4, true)[0] == "pip_run", "the town's run is a run")
	check(PipLoops.gait(42.0, true, true)[0] == "pip_sprint", "flat out is a sprint")
	check(PipLoops.gait(42.0, true, true)[1] < PipLoops.gait(42.0, true)[1], "and longer leaps, not faster legs")
	check(PipLoops.gait(16.0, false)[1] > PipLoops.gait(12.0, false)[1], "faster ground, faster feet")
	pip.queue_free()
	await frames(2)


func test_hills_have_their_own_loops() -> void:
	check(PipLoops.hill(0.05) == 0 and PipLoops.hill(0.3) == 1 and PipLoops.hill(1.0) == 3, "the steeper, the harder he climbs")
	check(PipLoops.hill(-0.3) == -1 and PipLoops.hill(-0.9) == -2, "and he brakes on the way down")
	check(PipLoops.hill(0.12, 1) == 1 and PipLoops.hill(0.12, 0) == 0, "no flicking back and forth where it changes")
	var pip := _pip()
	PipFace.wake(pip)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	for hill in range(-2, 4):
		for how: Array in [[5.0, false, false], [15.0, false, false], [29.0, true, false], [42.0, true, true]]:
			var clip: String = PipLoops.gait(how[0], how[1], how[2], hill)[0]
			check(anim.has_animation(clip) and not PipLoops.numbers(clip).is_empty(), "he knows " + clip)
	anim.play("pip_run")
	anim.seek(anim.current_animation_length * 0.5, true)
	PipLoops.play(anim, "pip_climb")
	check(absf(anim.current_animation_position / anim.current_animation_length - 0.5) < 0.01, "a new loop carries on with the same step")
	pip.queue_free()
	await frames(2)


func test_his_face_follows_his_lines() -> void:
	var pip := _pip()
	var face := PipFace.wake(pip)
	(pip.get_node("AnimationPlayer") as AnimationPlayer).play("pip_idle")
	var box := DialogueBox.new()
	var lines: Array[Dictionary] = [
		{"speaker": "Pip", "expression": "sad", "mood": "", "text": "Oh.", "choices": []},
		{"speaker": "Mole", "expression": "", "mood": "", "text": "What?", "choices": []}]
	box.add_lines(lines)
	add_child(box)
	await frames(30)
	check(float(face._now["brow_turn"]) < -1.0, "a sad line pulls his brows")
	check(box.find_children("*", "PipPortrait", true, false).size() == 1, "his picture in the box is alive")
	box.queue_free()
	await frames(2)
	check(DialogueBox.on_show.is_empty(), "and it is over when the box shuts")
	pip.queue_free()
	await frames(2)
