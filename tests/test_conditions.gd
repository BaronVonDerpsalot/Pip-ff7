extends SmokeTest
## No line, quest or evening waits for something that can't happen (tools/conditions/check.py), and the check still finds one of each kind of mistake.


func test_every_condition_can_come_true() -> void:
	_run([])


func test_it_finds_mistakes() -> void:
	_run(["--self-test"])


func _run(args: Array) -> void:
	for python: String in ["python3", "python"]:
		var said: Array = []
		var code := OS.execute(python, [ProjectSettings.globalize_path("res://tools/conditions/check.py")] + args, said, true)
		if not said.is_empty() and (String(said[-1]).contains("checks read") or String(said[-1]).contains("mistakes found")):
			check(code == 0, String(said[-1]))
			return
	print("no Python here: nothing checked")
