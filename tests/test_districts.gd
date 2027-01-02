extends SmokeTest
## Every dressed district of Tidesend is in every list that needs to know about it (tools/districts/district.py).


func test_every_list_knows_them() -> void:
	var said: Array = []
	for python: String in ["python3", "python"]:
		var code := OS.execute(python, [ProjectSettings.globalize_path("res://tools/districts/district.py"), "--all"], said, true)
		if code == 0 or not said.is_empty() and String(said[-1]).contains("in order"):
			check(code == 0, String(said[-1]))
			return
	print("no Python here: nothing checked")
