extends Node
## Makes the game fail on purpose, to check the crash log (docs/recipes/crash-logs.md). In a window, or under xvfb-run:
##   godot --path . res://tools/crash_log_probe/probe.tscn -- --fail=error --crash-log-dir=<folder>
## --fail= none, error (a script error every frame), thread, shader, freeze (10 s) or crash.


func _ready() -> void:
	print("probe: about to fail")
	await get_tree().create_timer(1.0).timeout
	var how := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fail="):
			how = arg.trim_prefix("--fail=")
	match how:
		"error":
			for i in 5:
				_fail()
				await get_tree().process_frame
		"thread":
			var thread := Thread.new()
			thread.start(_fail)
			while thread.is_alive():
				await get_tree().process_frame
			thread.wait_to_finish()
		"shader":
			var shader := Shader.new()
			shader.code = "shader_type canvas_item;\nvoid fragment() { COLOR = nonsense; }"
			var rect := ColorRect.new()
			rect.material = ShaderMaterial.new()
			(rect.material as ShaderMaterial).shader = shader
			add_child(rect)
		"freeze":
			OS.delay_msec(10000)
		"crash":
			OS.crash("probe crash")
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _fail() -> void:
	var nobody: Variant = null
	nobody.wave()
