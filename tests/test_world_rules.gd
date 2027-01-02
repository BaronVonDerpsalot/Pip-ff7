extends SmokeTest
## What is always true in Pip's world (tools/world_rules/check.py: he never sleeps, reads or counts, the sea is where they say it is, liveries match),
## and that the check still finds one of each kind of mistake. docs/recipes/world-rules.md.


func test_nothing_breaks_the_worlds_rules() -> void:
	_run([])


func test_it_finds_mistakes() -> void:
	_run(["--self-test"])


func _run(args: Array) -> void:
	for python: String in ["python3", "python"]:
		var said: Array = []
		var code := OS.execute(python, [ProjectSettings.globalize_path("res://tools/world_rules/check.py")] + args, said, true)
		if code >= 0 and not said.is_empty() and not String(said[-1]).contains("not found"):
			check(code == 0, String(said[-1]))
			return
	print("no Python here: nothing checked")
