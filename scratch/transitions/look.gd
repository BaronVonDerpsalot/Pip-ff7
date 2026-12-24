extends "res://scripts/wickwater_3d.gd"
## The two special ways a story scene can cover the picture (`fade out 2 wash`, `fade out 2 swirl`; Story3D._fade_to), on Pip's
## dream of her and on the general's cutaway: pictures part way, and is the screen clear after?
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://scratch/transitions/look.tscn -- --out=<dir>

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _snap(name_: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


## Plays one fade step out of the scene `id`, the `nth` in it, with pictures part way; it waits on the step before the next.
func _step(id: String, line: String, name_: String) -> void:
	var found := FileAccess.get_file_as_string("res://lines/cutscenes.txt").get_slice("== %s\n" % id, 1).get_slice("\n== ", 0).contains(line)
	_check(found, "%s has `%s`" % [id, line])
	var words := line.split(" ")
	var secs := float(words[2])
	_story._run({"verb": words[0], "args": words.slice(1)})
	for k: float in [0.4, 0.4]:
		await get_tree().create_timer(secs * k).timeout
		_snap("%s_%d" % [name_, 0 if k == 0.4 and not FileAccess.file_exists("%s/%s_0.png" % [_out, name_]) else 1])
	await get_tree().create_timer(secs * 0.2 + 0.4).timeout


func _go() -> void:
	_out = _arg_value("--out=")
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	_pip.position = Vector3(5.5, _ground_y(5.5, 5.5), 5.5)
	_check(await _wait_ready(["A"] as Array[String], 100.0), "the Market Square is built")
	stream_frozen = true
	await _step("general_glimpse", "fade out 1.6 swirl", "swirl_out")
	_check(_story._fade.color.a >= 1.0, "covered")
	await _step("general_glimpse", "fade in 1.8 &", "swirl_in")
	_check(_story._fade.color.a <= 0.0 and _story._fade.material == null, "clear again after the swirl")
	_apply_light("night")
	await _step("dream_of_her", "fade out 2.4 wash", "wash_out")
	_check(float((_story._fade.material as ShaderMaterial).get_shader_parameter("progress")) >= 1.0, "covered")
	await _step("dream_of_her", "fade in 3 wash", "wash_in")
	_check(_story._fade.color.a <= 0.0 and _story._fade.material == null, "clear again after the wash")
	await _step("dream_of_her", "fade out 2.6 wash", "wash_skip")
	await _story._fade_to(1.0, 0.25)   # a skip in the middle of it goes to plain black and back
	_check(_story._fade.material == null and _story._fade.color.a >= 1.0, "a skip covers it plainly")
	await _story._fade_to(0.0, 0.3)
	_check(_story._fade.color.a <= 0.0, "and lifts")
	get_tree().quit()
