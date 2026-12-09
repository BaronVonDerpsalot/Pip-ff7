class_name SmokeTest
extends Node
## Base for a smoke test: tests/test_*.gd extends this and names each check test_<something>. The runner
## (tests/run_tests.tscn) adds the test to the tree, calls each test_ function (awaiting it if it waits for
## frames) and fails it if it called fail(), or if Godot logged an error or script error while it ran.
## Kept to plain Node with test_ functions, so Ziva's run_tests finds them too (recipes/godot.md, "no GUT").

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		fail(what)


func fail(what: String) -> void:
	failures.append(what)


## Waits n process frames.
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
